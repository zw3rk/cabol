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
module Policy = Cabol_common.Check_policy

(** D2 (user decision 2026-11-05): a kind probe drops when fault-guards
    are off OR the D2 bit is set (default/O3 level); -O0/-O1 keep every
    named check. Every [drop_guards] use below names the builtin fault
    rule that rejects the dropped probe's inputs. *)
let drop_guards policy =
  (not (Policy.class_on policy Policy.Fault_guards)) || Policy.d2_on policy

let fresh_var = Utils.fresh_var
let fresh_cont = Utils.fresh_cont

(** Bind a primop result to a variable via a fresh identity-cont. *)
(* L11: the single implementation; the per-module copies alias this with
   their historical fresh-name prefixes so generated names are unchanged. *)
let bind_primop ?(prefix = "v3") op args result_var body =
  let k = fresh_cont prefix in
  TLetCont (k, [result_var], body, TPrimApp (op, args, k))

(** Validate a fixed-length Data constructor field list without walking an
    attacker-controlled tail.  The fixed [TailList] chain rejects short
    lists; the single lazy [NullList] check rejects surplus fields. *)
let validate_exact_list ~from_var ~expected ~reject body =
  let rec walk current remaining =
    if remaining = 0 then
      let is_null = fresh_var "v3_shape_is_null" in
      bind_primop PNullList [TVar current] is_null
        (TIf (TVar is_null, body, TError reject))
    else
      let tail = fresh_var "v3_shape_tail" in
      bind_primop PTailList [TVar current] tail
        (walk tail (remaining - 1))
  in
  walk from_var expected

(** As [validate_exact_list], but a short list also ends in the explicit
    [reject] term: every position is tested with [NullList] before it is
    stepped over, so a constructor with fewer fields than declared never
    reaches a [TailList] fault. Costs [expected] more [NullList] tests than
    [validate_exact_list]. The surplus test at the end is the same.
    [force_explicit] keeps the explicit short-list failure with
    fault-guards off; user Data always passes it. *)
let validate_exact_list_explicit ?(policy = Policy.all_on)
    ?(force_explicit = false) ~from_var ~expected ~reject body =
  if (not force_explicit) && drop_guards policy
  then validate_exact_list ~from_var ~expected ~reject body
  else
  let rec walk current remaining =
    let is_null = fresh_var "v3_shape_is_null" in
    if remaining = 0 then
      bind_primop PNullList [TVar current] is_null
        (TIf (TVar is_null, body, TError reject))
    else
      let tail = fresh_var "v3_shape_tail" in
      bind_primop PNullList [TVar current] is_null
        (TIf (TVar is_null, TError reject,
              bind_primop PTailList [TVar current] tail
                (walk tail (remaining - 1))))
  in
  walk from_var expected

(** As [validate_exact_list_explicit], while projecting selected fields
    from the same walk: a null test before every step, so a short or long
    list ends in the explicit [reject] and the heads projected afterwards
    cannot fault. [force_explicit] keeps the explicit short-list failure
    with fault-guards off; user Data always passes it. *)
let validate_exact_list_with_fields_explicit ?(policy = Policy.all_on)
    ?(force_explicit = false) ~from_var ~expected ~fields ~reject body =
  let field_at index =
    List.find_opt (fun (field_index, _) -> field_index = index) fields
  in
  let rec walk_faulting current index =
    if index = expected then
      let is_null = fresh_var "v3_shape_is_null" in
      bind_primop PNullList [TVar current] is_null
        (TIf (TVar is_null, body, TError reject))
    else
      let tail = fresh_var "v3_shape_tail" in
      let rest = walk_faulting tail (index + 1) in
      let rest =
        match field_at index with
        | None -> rest
        | Some (_, field_var) ->
            bind_primop PHeadList [TVar current] field_var rest
      in
      bind_primop PTailList [TVar current] tail rest
  in
  if (not force_explicit) && drop_guards policy
  then walk_faulting from_var 0
  else
  let rec walk current index =
    let is_null = fresh_var "v3_shape_is_null" in
    if index = expected then
      bind_primop PNullList [TVar current] is_null
        (TIf (TVar is_null, body, TError reject))
    else
      let tail = fresh_var "v3_shape_tail" in
      let rest = walk tail (index + 1) in
      let rest =
        match field_at index with
        | None -> rest
        | Some (_, field_var) ->
            bind_primop PHeadList [TVar current] field_var rest
      in
      bind_primop PNullList [TVar current] is_null
        (TIf (TVar is_null, TError reject,
              bind_primop PTailList [TVar current] tail rest))
  in
  walk from_var 0

(** Project [fields] and step [expected] places, with no null test.
    A short list faults at head or tail. Used when a ledger shape check
    is off. *)
let project_fields_unchecked ~from_var ~expected ~fields body =
  let field_at index =
    List.find_opt (fun (field_index, _) -> field_index = index) fields
  in
  let rec walk current index =
    if index = expected then body
    else
      let tail = fresh_var "v3_shape_tail" in
      let rest = walk tail (index + 1) in
      let rest =
        match field_at index with
        | None -> rest
        | Some (_, field_var) ->
            bind_primop PHeadList [ TVar current ] field_var rest
      in
      bind_primop PTailList [ TVar current ] tail rest
  in
  walk from_var 0

(** {2 Total decode: the Data kind is tested before every unwrap}

    A malformed context value ends in the script's own [error] term, never
    in a builtin fault: [UnConstrData], [UnIData], [UnBData] and
    [UnListData] are reached only after [ChooseData] has proven the kind,
    and head/tail steps only after a [NullList] test. *)

type data_kind = KConstr | KMap | KList | KInt | KBytes

(* [ChooseData] branch order: constr, map, list, int, bytes (+ string). *)
let kind_code = function
  | KConstr -> 0 | KMap -> 1 | KList -> 2 | KInt -> 3 | KBytes -> 4

let int_term n = Utils.mk_value (VInt n)

let is_filler_name name = String.uppercase_ascii name = "FILLER"

(** The strict unwrap matching a [data_kind]. Emitted with a discarded
    result when a kind probe drops: every [TPrimApp] may fail
    ([Optimize.cps_may_fail]), so dead-binding elimination keeps it, and
    the UPLC passes keep it via [Builtin_domain.may_fail]. A wrong-kind
    value therefore faults even when the continuation never reads the
    probed value. *)
let unwrap_of_kind = function
  | KConstr -> PUnConstrData
  | KMap -> PUnMapData
  | KList -> PUnListData
  | KInt -> PUnIData
  | KBytes -> PUnBData

(** Run [body] when [data_var] is Data of [kind]; otherwise reject.
    [unwraps] marks a kind test that sits immediately in front of the
    matching unwrap. With fault-guards off that test is omitted and the
    unwrap faults instead. A kind test that is not an immediate unwrap
    stays. Lane 57: with field-kinds off every kind test is omitted,
    whatever guards it; the unwrap still faults on the wrong kind, so a
    malformed value rejects and a well-formed one is unaffected.
    B1 structural rule (2026-11-05): a drop of an [~unwraps:true] probe
    (fault-guards off or the D2 bit) must not trust the caller flag. The
    helper emits the matching strict unwrap itself — discarded but
    evaluated — before the continuation, so a caller that never unwraps
    the probed value still rejects a wrong kind. *)
let require_kind ?(policy = Policy.all_on) ?(unwraps = false) ?(skip = false)
    ~kind ~reject data_var body =
  if skip || not (Policy.class_on policy Policy.Field_kinds) then body
  else if unwraps && drop_guards policy then
    let discarded = fresh_var "v3_fault_unwrap" in
    bind_primop (unwrap_of_kind kind) [ TVar data_var ] discarded body
  else
    let code = fresh_var "v3_kind" in
    let ok = fresh_var "v3_kind_ok" in
    bind_primop PChooseData (TVar data_var :: List.init 6 int_term) code
      (bind_primop PEq [ TVar code; int_term (kind_code kind) ] ok
         (TIf (TVar ok, body, TError reject)))

(** [Constr tag] with exactly [arity] fields; the fields at the listed
    positions are bound to the listed variables. Any other Data kind, tag
    or field count rejects.

    [~kind_proven:true] skips the constructor kind probe: the caller has
    already proven [Data_constr] on the same [data_var] with the same
    [reject] (a dominating [require_ledger_kind]), so the probe is dead
    code. Every other check (tag, arity, subfields) is unchanged, and the
    arity walk keeps its [~policy], so verdict and rejection kind agree
    with the probed form on every input under every policy. *)
let expect_constr_exact ?(policy = Policy.all_on) ?fields_var
    ?(kind_proven = false) ~tag ~arity ~fields ~reject data_var body =
  if kind_proven || drop_guards policy then
    let pair = fresh_var "v3_x_pair" in
    let tag_v = fresh_var "v3_x_tag" in
    let ok = fresh_var "v3_x_tag_ok" in
    let fields_v =
      match fields_var with Some v -> v | None -> fresh_var "v3_x_fields"
    in
    bind_primop PUnConstrData [ TVar data_var ] pair
      (bind_primop PFstPair [ TVar pair ] tag_v
         (bind_primop PEq [ TVar tag_v; int_term tag ] ok
            (TIf (TVar ok,
                  bind_primop PSndPair [ TVar pair ] fields_v
                    (validate_exact_list_with_fields_explicit ~policy
                       ~from_var:fields_v ~expected:arity ~fields ~reject body),
                  TError reject))))
  else
  let pair = fresh_var "v3_x_pair" in
  let tag_v = fresh_var "v3_x_tag" in
  let ok = fresh_var "v3_x_tag_ok" in
  let fields_v =
    match fields_var with Some v -> v | None -> fresh_var "v3_x_fields"
  in
  require_kind ~policy ~kind:KConstr ~reject data_var
    (bind_primop PUnConstrData [ TVar data_var ] pair
       (bind_primop PFstPair [ TVar pair ] tag_v
          (bind_primop PEq [ TVar tag_v; int_term tag ] ok
             (TIf (TVar ok,
                   bind_primop PSndPair [ TVar pair ] fields_v
                     (validate_exact_list_with_fields_explicit
                        ~from_var:fields_v ~expected:arity ~fields ~reject
                        body),
                   TError reject)))))

(** Lane 48r2 S1/S2: ledger-owned nested ScriptInfo payload checks.

    Facts (tag, arity, kinds, nested tags) come from
    [Cabol_common.Purpose_payload]; the policy treatment matches the
    gate convention used above: with ledger-context off the whole check
    is skipped (raw field projection, fault allowed); with fault-guards
    off only the kind tests drop (a kind test guards its unwrap builtin,
    which faults anyway), tag and arity still reject with the error
    term. *)

module PP = Cabol_common.Purpose_payload

let policy_ledger_on policy = Policy.class_on policy Policy.Ledger_context

let kind_of_pp : PP.kind -> data_kind = function
  | PP.Data_constr -> KConstr
  | PP.Data_map -> KMap
  | PP.Data_list -> KList
  | PP.Data_int -> KInt
  | PP.Data_bytes -> KBytes

(** Exact-constructor check owned by ledger-context: tag/arity/kind
    skipped (raw field projection, fault allowed) unless ledger checks
    are on, otherwise [expect_constr_exact] (kind drops with
    fault-guards off, tag and arity still reject). The raw projection
    still unwraps the constructor first: [project_fields_unchecked]
    walks the fields list, so projecting the [Data] value itself would
    fault even on well-formed input. *)
let expect_ledger_constr ?(policy = Policy.all_on) ?(kind_proven = false) ~tag
    ~arity ~fields ~reject data_var body =
  if not (policy_ledger_on policy) then
    let pair = fresh_var "v3_lo_pair" in
    let fields_v = fresh_var "v3_lo_fields" in
    bind_primop PUnConstrData [ TVar data_var ] pair
      (bind_primop PSndPair [ TVar pair ] fields_v
         (project_fields_unchecked ~from_var:fields_v ~expected:arity
            ~fields body))
  else
    expect_constr_exact ~policy ~kind_proven ~tag ~arity ~fields ~reject
      data_var body

(** Kind check owned by ledger-context (never a fault guard: no unwrap
    follows it here): it stays under fault-guards off and is skipped
    with ledger-context off or, lane 57, with field-kinds off. *)
let require_ledger_kind ?(policy = Policy.all_on) ~kind ~reject data_var body =
  require_kind ~policy ~unwraps:false
    ~skip:
      ((not (policy_ledger_on policy))
      || not (Policy.class_on policy Policy.Field_kinds))
    ~kind:(kind_of_pp kind) ~reject data_var body

(** Exact-constructor check against one of [tags], owned by
    ledger-context (see [expect_ledger_constr]).

    [~kind_proven:true] skips the constructor kind probe, as in
    [expect_constr_exact]: the caller dominates with a [require_ledger_kind]
    on the same [data_var] and [reject]. *)
let expect_ledger_constr_tags ?(policy = Policy.all_on) ?(kind_proven = false)
    ~tags ~arity ~fields ~reject data_var body =
  if not (policy_ledger_on policy) then
    let pair = fresh_var "v3_lo_pair" in
    let fields_v = fresh_var "v3_lo_fields" in
    bind_primop PUnConstrData [ TVar data_var ] pair
      (bind_primop PSndPair [ TVar pair ] fields_v
         (project_fields_unchecked ~from_var:fields_v ~expected:arity
            ~fields body))
  else
    let pair = fresh_var "v3_x_pair" in
    let tag_v = fresh_var "v3_x_tag" in
    let fields_v = fresh_var "v3_x_fields" in
    (* The matching-tag continuation runs [body] once: binding it here
       and cont-applying it from every matching tag keeps a multi-tag
       disjunction from splicing the whole body once per tag (the
       I-C delta convention pins one RETURNING binding per CALL, and a
       duplicated body doubles on-chain cost). *)
    let join_k = fresh_cont "v3_x_tag_join" in
    let join_app = Cps_ast.TContApp (join_k, []) in
    let pass =
      Cps_ast.TLetCont
        ( join_k,
          [],
          bind_primop PSndPair [ TVar pair ] fields_v
            (validate_exact_list_with_fields_explicit ~policy
               ~from_var:fields_v ~expected:arity ~fields ~reject body),
          let rec check_tag = function
            | [] -> TError reject
            | [ tag ] ->
                let ok = fresh_var "v3_x_tag_ok" in
                bind_primop PEq [ TVar tag_v; int_term tag ] ok
                  (TIf (TVar ok, join_app, TError reject))
            | tag :: rest ->
                let ok = fresh_var "v3_x_tag_ok" in
                bind_primop PEq [ TVar tag_v; int_term tag ] ok
                  (TIf (TVar ok, join_app, check_tag rest))
          in
          check_tag tags )
    in
    let after_kind =
      bind_primop PUnConstrData [ TVar data_var ] pair
        (bind_primop PFstPair [ TVar pair ] tag_v pass)
    in
    if (not kind_proven) && not (drop_guards policy) then
      require_kind ~policy ~unwraps:true ~kind:KConstr ~reject data_var
        after_kind
    else after_kind

(** Constructor envelope [Constr tag] with [tag < tag_bound], owned by
    ledger-context. The constructor kind is proven by the caller (or by
    a preceding [require_ledger_kind]); per-variant arities inside are
    the readers' business, the gate checks the envelope. *)
let expect_ledger_constr_bound ?(policy = Policy.all_on) ~tag_bound ~reject
    data_var body =
  if not (policy_ledger_on policy) then body
  else
    let pair = fresh_var "v3_x_pair" in
    let tag_v = fresh_var "v3_x_tag" in
    let ok = fresh_var "v3_x_tag_ok" in
    bind_primop PUnConstrData [ TVar data_var ] pair
      (bind_primop PFstPair [ TVar pair ] tag_v
         (bind_primop PLt [ TVar tag_v; int_term tag_bound ] ok
            (TIf (TVar ok, body, TError reject))))

(** One payload field value against its shared-table descriptor. *)
let rec check_nested_field ?(policy = Policy.all_on) ~reject
    (field : PP.field) data_var body =
  let kind_check next =
    require_ledger_kind ~policy ~kind:field.PP.kind ~reject data_var next
  in
  match field.PP.nested with
  | None -> kind_check body
  | Some PP.Txoutref ->
      let txid = fresh_var "v3_pay_txid" in
      let idx = fresh_var "v3_pay_idx" in
      if not (Policy.class_on policy Policy.Txoutref_walk) then
        (* Lane 57: the nested TxOutRef walk is off. Bind its fields
           raw so downstream readers resolve, exactly as the
           ledger-off projection does; the constructor unwrap still
           faults on non-constructors. *)
        let pair = fresh_var "v3_lo_pair" in
        let fields_v = fresh_var "v3_lo_fields" in
        bind_primop PUnConstrData [ TVar data_var ] pair
          (bind_primop PSndPair [ TVar pair ] fields_v
             (project_fields_unchecked ~from_var:fields_v
                ~expected:PP.txoutref_arity
                ~fields:[ (0, txid); (1, idx) ]
                body))
      else
        let sub_kinds =
          match PP.txoutref_field_kinds with
          | [ k0; k1 ] -> [ (txid, k0); (idx, k1) ]
          | _ -> [ (txid, PP.Data_bytes); (idx, PP.Data_int) ]
        in
        kind_check
          (expect_ledger_constr ~policy ~kind_proven:true
             ~tag:PP.txoutref_tag ~arity:PP.txoutref_arity
             ~fields:[ (0, txid); (1, idx) ]
             ~reject data_var
             (List.fold_right
                (fun (var, kind) acc ->
                  require_ledger_kind ~policy ~kind ~reject var acc)
                sub_kinds body))
  | Some PP.Credential ->
      let hash = fresh_var "v3_pay_cred_hash" in
      kind_check
        (expect_ledger_constr_tags ~policy ~kind_proven:true
           ~tags:PP.credential_tags ~arity:PP.credential_arity
           ~fields:[ (0, hash) ]
           ~reject data_var
           (require_ledger_kind ~policy ~kind:PP.credential_field_kind
              ~reject hash body))
  | Some PP.Maybe_datum -> kind_check body
  | Some PP.Txcert ->
      kind_check
        (expect_ledger_constr_bound ~policy ~tag_bound:PP.txcert_tag_bound
           ~reject data_var body)
  | Some PP.Voter ->
      kind_check
        (expect_ledger_constr_bound ~policy ~tag_bound:PP.voter_tag_bound
           ~reject data_var body)
  | Some PP.Proposal_procedure ->
      let deposit = fresh_var "v3_pay_pp_deposit" in
      let return_addr = fresh_var "v3_pay_pp_return" in
      let action = fresh_var "v3_pay_pp_action" in
      kind_check
        (expect_ledger_constr ~policy ~kind_proven:true
           ~tag:PP.proposal_procedure_tag
           ~arity:PP.proposal_procedure_arity
           ~fields:[ (0, deposit); (1, return_addr); (2, action) ]
           ~reject data_var
           (require_ledger_kind ~policy ~kind:PP.proposal_deposit_kind
              ~reject deposit
              (check_nested_field ~policy ~reject
                 { PP.kind = PP.Data_constr; nested = Some PP.Credential }
                 return_addr
                 (check_nested_field ~policy ~reject
                    { PP.kind = PP.Data_constr; nested = Some PP.Gov_action }
                    action body))))
  | Some PP.Gov_action ->
      kind_check
        (expect_ledger_constr_bound ~policy ~tag_bound:PP.gov_action_tag_bound
           ~reject data_var body)

(** A bytes value of exactly 28 bytes (a key hash). *)
let expect_bytes28 ?(policy = Policy.all_on) ~reject data_var body =
  if drop_guards policy then
    let bs = fresh_var "v3_x_bytes" in
    let len = fresh_var "v3_x_len" in
    let ok = fresh_var "v3_x_len_ok" in
    bind_primop PUnBData [ TVar data_var ] bs
      (bind_primop PLengthOfByteString [ TVar bs ] len
         (bind_primop PEq [ TVar len; int_term 28 ] ok
            (TIf (TVar ok, body, TError reject))))
  else
  let bs = fresh_var "v3_x_bytes" in
  let len = fresh_var "v3_x_len" in
  let ok = fresh_var "v3_x_len_ok" in
  require_kind ~policy ~kind:KBytes ~reject data_var
    (bind_primop PUnBData [ TVar data_var ] bs
       (bind_primop PLengthOfByteString [ TVar bs ] len
          (bind_primop PEq [ TVar len; int_term 28 ] ok
             (TIf (TVar ok, body, TError reject)))))

(** A list of key hashes: every element is bytes of length 28, the whole
    list is walked (an element after a match is checked too). *)
let expect_key_hash_list ?(policy = Policy.all_on) ?list_var ~reject data_var body =
  let lst =
    match list_var with Some v -> v | None -> fresh_var "v3_kh_list"
  in
  let loop = fresh_var "v3_kh_loop" in
  let self = fresh_var "v3_kh_self" in
  let xs = fresh_var "v3_kh_xs" in
  let is_null = fresh_var "v3_kh_null" in
  let hd = fresh_var "v3_kh_head" in
  let tl = fresh_var "v3_kh_tail" in
  let chk = fresh_var "v3_kh_ok" in
  (* The null test is the end of a successful walk. It stays under every
     class: dropping it turns an empty list from accept into a head fault. *)
  let step =
    bind_primop PNullList [ TVar xs ] is_null
      (TIf (TVar is_null, Utils.mk_value (VBool true),
            bind_primop PHeadList [ TVar xs ] hd
              (expect_bytes28 ~policy ~reject hd
                 (bind_primop PTailList [ TVar xs ] tl
                    (TApp (TVar self, [ TVar tl ]))))))
  in
  let lam v b = TApp (Utils.mk_value (VBuiltin "lambda"), [ TVar v; b ]) in
  let walked =
    bind_primop PUnListData [ TVar data_var ] lst
      (TLet (loop,
             TApp (Utils.mk_value (VBuiltin "fix"),
                   [ lam self (lam xs step) ]),
             TLet (chk, TApp (TVar loop, [ TVar lst ]),
                   TIf (TVar chk, body, TError reject))))
  in
  if not (drop_guards policy) then
    require_kind ~policy ~kind:KList ~reject data_var walked
  else
    walked

(** A fixed [OCCURS n TIMES] table in a positional record: one field
    holding a Data list of exactly [n] elements, each checked by
    [elem]. The kind is proven before the unwrap; every step is
    null-tested before it is taken, so a short or long list ends in
    the script's own [error] term, never in a builtin fault (the
    "total decode" rule above). [elem] is the per-element check
    selected by the item's declared kind: [expect_bytes28] for
    PAYMENT-KEY-HASH, an integer check for INTEGER / POSIX-TIME, a
    bytes check for BYTE-STRING, and no check for an untyped or group
    item (a group element is a Constr the reader destructures; an
    untyped element has no kind to prove). A fixed table is one field:
    the declared count is the list length, not extra Constr fields
    (CU-032's banner: [owner pkh (n entries)] is one entry of the
    datum Constr; the indexed reader unLists that same field). *)
let expect_fixed_occurs ?(policy = Policy.all_on) ?list_var ~n ~elem ~reject
    data_var body =
  let lst =
    match list_var with Some v -> v | None -> fresh_var "v3_fix_list"
  in
  let elem_vars = List.init n (fun _ -> fresh_var "v3_fix_elem") in
  let fields = List.mapi (fun i v -> (i, v)) elem_vars in
  let checked = List.fold_right (fun v acc -> elem v acc) elem_vars body in
  let listed =
    bind_primop PUnListData [ TVar data_var ] lst
      (validate_exact_list_with_fields_explicit ~policy ~force_explicit:true
         ~from_var:lst ~expected:n ~fields ~reject checked)
  in
  if not (drop_guards policy) then
    require_kind ~policy ~kind:KList ~reject data_var listed
  else listed

(** Variables the interval check binds for the statements that read the
    same interval later (they reuse the decomposition instead of walking
    TxInfo, interval, bound, point and closure again). *)
type interval_vars = {
  iv_lb_fields : var;   (** the lower bound's field list [Extended; Closure] *)
  iv_ext_tag : var;     (** the point's constructor tag *)
  iv_ext_fields : var;  (** the point's field list *)
  iv_clos_tag : var;    (** the closure's constructor tag (0 or 1) *)
}

let fresh_interval_vars () = {
  iv_lb_fields = fresh_var "v3_iv_lbf";
  iv_ext_tag = fresh_var "v3_iv_etag";
  iv_ext_fields = fresh_var "v3_iv_efs";
  iv_clos_tag = fresh_var "v3_iv_ctag";
}

let boundary_interval_vars = {
  iv_lb_fields = "v3_bnd_lb_fields";
  iv_ext_tag = "v3_bnd_ext_tag";
  iv_ext_fields = "v3_bnd_ext_fields";
  iv_clos_tag = "v3_bnd_clos_tag";
}

(** Bind the interval pieces a later VALIDATE reads, without the tag,
    kind, or arity tests. A closure whose tag is not 0 or 1 is left
    for the time comparison. *)
let project_interval_unchecked ?vars data_var body =
  let vars =
    match vars with Some v -> v | None -> fresh_interval_vars ()
  in
  let pair = fresh_var "v3_iv_pair" in
  let fields = fresh_var "v3_iv_fields" in
  let lower = fresh_var "v3_iv_lower" in
  let lpair = fresh_var "v3_iv_lpair" in
  let ext = fresh_var "v3_iv_ext" in
  let clos = fresh_var "v3_iv_clos" in
  let ext_pair = fresh_var "v3_iv_epair" in
  let clos_pair = fresh_var "v3_iv_cpair" in
  let tail = fresh_var "v3_iv_ltail" in
  bind_primop PUnConstrData [ TVar data_var ] pair
    (bind_primop PSndPair [ TVar pair ] fields
       (bind_primop PHeadList [ TVar fields ] lower
          (bind_primop PUnConstrData [ TVar lower ] lpair
             (bind_primop PSndPair [ TVar lpair ] vars.iv_lb_fields
                (bind_primop PHeadList [ TVar vars.iv_lb_fields ] ext
                   (bind_primop PTailList [ TVar vars.iv_lb_fields ] tail
                      (bind_primop PHeadList [ TVar tail ] clos
                         (bind_primop PUnConstrData [ TVar ext ] ext_pair
                            (bind_primop PFstPair [ TVar ext_pair ]
                               vars.iv_ext_tag
                               (bind_primop PSndPair [ TVar ext_pair ]
                                  vars.iv_ext_fields
                                  (bind_primop PUnConstrData [ TVar clos ]
                                     clos_pair
                                     (bind_primop PFstPair
                                        [ TVar clos_pair ] vars.iv_clos_tag
                                        body))))))))))))

(** The lower bound of a validity interval, as the locked surface reads
    it: [Interval = Constr 0 [Lower; Upper]], [Lower = Constr 0
    [Extended; Closure]], [Extended] is [NegInf] (tag 0) / [PosInf] (tag
    2), no field, or [Finite t] (tag 1), one integer, and [Closure] is a
    Bool (tag exactly 0 or 1, no field). Any other tag, negative ones
    included, is rejected. The upper bound is a field of the interval and
    is not inspected here. A non-finite lower bound is well formed: the
    reading statement fails it closed. The decomposition is bound to
    [vars] for the program to reuse; [body] runs once, last. *)
let expect_interval_lower ?(policy = Policy.all_on) ?(ledger_shape = false)
    ?vars ~reject data_var body =
  if ledger_shape && not (Policy.class_on policy Policy.Ledger_context) then
    project_interval_unchecked ?vars data_var body
  else
  let vars =
    match vars with Some v -> v | None -> fresh_interval_vars ()
  in
  let lower = fresh_var "v3_iv_lower" in
  let ext = fresh_var "v3_iv_ext" in
  let clos = fresh_var "v3_iv_clos" in
  let yes = Utils.mk_value (VBool true) in
  (* [tag] is exactly one of [alts] (non-negative integers), else reject;
     [then_] is reached from one place. *)
  let tag_in alts tag then_ =
    let rec go = function
      | [] -> TError reject
      | n :: rest ->
          let hit = fresh_var "v3_iv_tag_hit" in
          bind_primop PEq [ TVar tag; int_term n ] hit
            (TIf (TVar hit, then_, go rest))
    in
    go alts
  in
  let ext_pair = fresh_var "v3_iv_epair" in
  let clos_pair = fresh_var "v3_iv_cpair" in
  let clos_fields = fresh_var "v3_iv_cfields" in
  let t = fresh_var "v3_iv_time" in
  let is_fin = fresh_var "v3_iv_fin" in
  let ext_ok = fresh_var "v3_iv_ext_ok" in
  let all_ok = fresh_var "v3_iv_ok" in
  (* the point: Finite carries one integer; NegInf / PosInf none *)
  let ext_check =
    bind_primop PEq [ TVar vars.iv_ext_tag; int_term 1 ] is_fin
      (TIf (TVar is_fin,
            validate_exact_list_with_fields_explicit ~policy
              ~from_var:vars.iv_ext_fields ~expected:1 ~fields:[ (0, t) ]
              ~reject (require_kind ~policy ~kind:KInt ~reject t yes),
            tag_in [ 0; 2 ] vars.iv_ext_tag
              (validate_exact_list_with_fields_explicit ~policy
                 ~from_var:vars.iv_ext_fields ~expected:0 ~fields:[] ~reject
                 yes)))
  in
  (* the closure: a Bool. The tag test stays: it is not a fault guard. *)
  let clos_check =
    tag_in [ 0; 1 ] vars.iv_clos_tag
      (validate_exact_list_with_fields_explicit ~policy ~from_var:clos_fields
         ~expected:0 ~fields:[] ~reject yes)
  in
  expect_constr_exact ~policy ~tag:0 ~arity:2 ~fields:[ (0, lower) ] ~reject
    data_var
    (expect_constr_exact ~policy ~fields_var:vars.iv_lb_fields ~tag:0 ~arity:2
       ~fields:[ (0, ext); (1, clos) ] ~reject lower
       (require_kind ~policy ~unwraps:true ~kind:KConstr ~reject ext
          (bind_primop PUnConstrData [ TVar ext ] ext_pair
             (bind_primop PFstPair [ TVar ext_pair ] vars.iv_ext_tag
                (bind_primop PSndPair [ TVar ext_pair ] vars.iv_ext_fields
                   (TLet (ext_ok, ext_check,
                     TIf (TVar ext_ok,
                       require_kind ~policy ~unwraps:true ~kind:KConstr ~reject
                         clos
                         (bind_primop PUnConstrData [ TVar clos ] clos_pair
                            (bind_primop PFstPair [ TVar clos_pair ]
                               vars.iv_clos_tag
                               (bind_primop PSndPair [ TVar clos_pair ]
                                  clos_fields
                                  (TLet (all_ok, clos_check,
                                     TIf (TVar all_ok, body, TError reject)))))),
                       TError reject))))))))

(** Project [fields] and step [expected] places, with no null test.
    A short list faults at head or tail. Used when a ledger shape check
    is off. Moved ahead of [check_declared]: the recursive group check
    below projects nested groups the same way. *)
let project_fields_unchecked ~from_var ~expected ~fields body =
  let field_at index =
    List.find_opt (fun (field_index, _) -> field_index = index) fields
  in
  let rec walk current index =
    if index = expected then body
    else
      let tail = fresh_var "v3_shape_tail" in
      let rest = walk tail (index + 1) in
      let rest =
        match field_at index with
        | None -> rest
        | Some (_, field_var) ->
            bind_primop PHeadList [ TVar current ] field_var rest
      in
      bind_primop PTailList [ TVar current ] tail rest
  in
  walk from_var 0

(** Native kind of one OCCURS element, shared by the datum gate and
    every reader unwrap site so they cannot disagree on any
    combination: the declared USAGE decides first (BYTE-STRING /
    PAYMENT-KEY-HASH are bytes; INTEGER / POSIX-TIME are integers);
    with no typed USAGE the PIC decides (X/A are bytes, anything else
    — including a missing PIC, the documented integer fallback — is
    an integer). A POSIX-TIME-RANGE element keeps the historical
    integer answer: the datum boundary refuses that combination at
    compile time, and untagged reads keep their legacy unwrap. *)
type elem_kind = EBytes | EInt

let elem_kind_of_decl picture declared =
  match declared with
  | Some (DtByteString | DtPaymentKeyHash) -> EBytes
  | Some (DtInteger | DtPosixTime | DtPosixTimeRange) -> EInt
  | None -> (
      match picture with
      | Some pic when String.contains pic 'X' || String.contains pic 'A' ->
          EBytes
      | _ -> EInt)

(** Subordinate items of a group that occupy datum fields: every data
    description except REDEFINES overlays (they name their base's
    field) and condition names. FILLER occupies a position and
    carries no check. Mirrors the walker's [declared_children]. *)
let datum_fields (d : data_description) : data_description list =
  List.filter_map
    (fun (e : data_entry node) ->
      match e.node with
      | DataDescription k when k.redefines = None -> Some k
      | DataDescription _ | ConditionName _ -> None)
    d.subordinates

(** An ordinary nested group the boundary recurses into: no OCCURS
    (static or DYNAMIC) and no typed USAGE of its own, but at least
    one non-FILLER subordinate datum field. TAGged or untagged
    alike — the tag only decides the expected constructor. *)
let is_plain_group (d : data_description) =
  d.occurs = None && not d.occurs_dynamic && d.declared_type = None
  && List.exists
       (fun (k : data_description) -> not (is_filler_name k.name))
       (datum_fields d)

(** Expected constructor tag of a nested group value: its declared
    TAG number, else 0 for an untagged group. *)
let group_tag_number (d : data_description) =
  match d.tag with Some (TagNumber n, _) -> n | _ -> 0

(** A PIC-only subordinate field of a group element (lane 52 R3 N2): a
    scalar carrying a picture but no typed USAGE, no OCCURS (static or
    DYNAMIC), no TAG, no MAP-OF, no subordinate fields and not
    optional — exactly the fields the pre-R3 group check skipped while
    the reader unwraps them by PIC. Groups (children or TAG), dynamic
    lists (checked as whole lists when typed, never per element) and
    OPTIONAL items (whose Maybe wrapper is not a scalar) are excluded,
    so they keep their established treatment. *)
let is_pic_scalar_field (k : data_description) =
  k.declared_type = None && k.occurs = None && not k.occurs_dynamic
  && k.tag = None && k.map_of = None && not k.optional_item
  && k.picture <> None && datum_fields k = []

(** Contents check of one PIC-only subordinate field (lane 52 R3 N2):
    the field must be its PIC kind — bytes for PIC X/A, integer
    otherwise — the same rule the reader uses for such fields at any
    scope, since no USAGE can disagree with it. A malformed field
    rejects in the explicit error term; with fault-guards off the kind
    degrades to the reader's own builtin fault, like every other
    element check; under a ledger-shape walk with ledger-context off
    the value projects unchecked, like the surrounding walk. *)
let check_pic_scalar_field ?(policy = Policy.all_on) ?(ledger_shape = false)
    (k : data_description) ~reject field_var body =
  if ledger_shape && not (Policy.class_on policy Policy.Ledger_context) then
    body
  else
    let is_bytes =
      match k.picture with
      | Some pic when String.contains pic 'X' || String.contains pic 'A' ->
          true
      | _ -> false
    in
    if not (drop_guards policy) then
      require_kind ~policy
        ~kind:(if is_bytes then KBytes else KInt)
        ~reject field_var body
    else
      let discarded = fresh_var "v3_fault_unwrap" in
      bind_primop
        (if is_bytes then PUnBData else PUnIData)
        [ TVar field_var ] discarded body

(** The boundary check of a declared type: "a declared type is checked
    where the Data enters". [None] when the item declares no typed USAGE.

    - USAGE INTEGER / POSIX-TIME: an integer.
    - USAGE BYTE-STRING: bytes of any length (a transaction id's length
      is not checked).
    - USAGE PAYMENT-KEY-HASH: bytes of length 28; with OCCURS DYNAMIC a
      list of them, every element checked.
    - USAGE POSIX-TIME-RANGE: the interval and its lower bound
      ([expect_interval_lower]).
    - Any other OCCURS DYNAMIC: a list (its elements are not checked). *)
let rec check_declared ?(policy = Policy.all_on) ?(ledger_shape = false) ?list_var
    ?interval_vars (d : data_description) ~reject data_var body =
  let ledger_on = Policy.class_on policy Policy.Ledger_context in
  let fault_on = Policy.class_on policy Policy.Fault_guards && not (Policy.d2_on policy) in
  let skip_ledger = ledger_shape && not ledger_on in
  (* A scalar kind test is replaced by the unwrap it was guarding, even
     when the program reads the value later. The unwrap is not total, so
     a dead binding is kept and a bad value still rejects. *)
  let unwrap_instead op =
    let discarded = fresh_var "v3_fault_unwrap" in
    bind_primop op [ TVar data_var ] discarded body
  in
  (* A static OCCURS n TIMES item in a positional record is one field
     holding a Data list of exactly n elements (same shape the indexed
     reader unLists); the scalar arms below would demand one scalar
     element instead, which no datum satisfies together with the
     reader. FIELD-INDEX aliases keep the legacy treatment: the index
     names a ledger field whose length the ledger owns (the signatory
     scan bound), so no shape is asserted there. *)
  match d.occurs with
  | Some (n, _) when d.field_index = None ->
      if skip_ledger then
        match list_var with
        | Some v -> bind_primop PUnListData [ TVar data_var ] v body
        | None -> body
      else
        let elem_int hd cont =
          if fault_on then require_kind ~policy ~kind:KInt ~reject hd cont
          else
            let discarded = fresh_var "v3_fault_unwrap" in
            bind_primop PUnIData [ TVar hd ] discarded cont
        in
        let elem_bytes hd cont =
          if fault_on then require_kind ~policy ~kind:KBytes ~reject hd cont
          else
            let discarded = fresh_var "v3_fault_unwrap" in
            bind_primop PUnBData [ TVar hd ] discarded cont
        in
        (match d.declared_type with
         | Some DtPaymentKeyHash ->
             expect_fixed_occurs ~policy ?list_var ~n
               ~elem:(expect_bytes28 ~policy ~reject) ~reject data_var body
         | Some (DtInteger | DtPosixTime) ->
             expect_fixed_occurs ~policy ?list_var ~n ~elem:elem_int ~reject
               data_var body
         | Some DtByteString ->
             expect_fixed_occurs ~policy ?list_var ~n ~elem:elem_bytes ~reject
               data_var body
         | Some DtPosixTimeRange ->
             (* Refused at compile time by [refuse_unsupported_occurs]
                before lowering runs; reaching here means the guard was
                bypassed, so fail loudly instead of emitting a program. *)
             Transform_error.raise
               (Transform_error.UnsupportedPattern
                  (Printf.sprintf
                     "OCCURS item %s declares USAGE POSIX-TIME-RANGE, which \
                      the datum boundary cannot check" d.name))
         | None -> (
             match datum_fields d with
             | [] -> (
                 (* A scalar table: the element kind is the shared
                    gate/reader rule ([elem_kind_of_decl]) — PIC X/A
                    unwraps bytes, anything else (including a missing
                    PIC, the documented integer fallback) unwraps an
                    integer — so the gate proves exactly what the
                    reader consumes. *)
                 match elem_kind_of_decl d.picture None with
                 | EBytes ->
                     expect_fixed_occurs ~policy ?list_var ~n
                       ~elem:elem_bytes ~reject data_var body
                 | EInt ->
                     expect_fixed_occurs ~policy ?list_var ~n ~elem:elem_int
                       ~reject data_var body)
             | _ ->
                 (* A table of groups: every element is a Constr
                    carrying exactly the declared subordinate fields,
                    checked recursively. *)
                 expect_fixed_occurs ~policy ?list_var ~n
                   ~elem:
                     (check_group_value ~policy
                        ~tag:(group_tag_number d)
                        ~reject
                        ~reject_for:(fun (k : data_description) ->
                          Printf.sprintf "%s %s" reject k.name)
                        d)
                   ~reject data_var body))
  | _ -> (
      match d.declared_type, d.occurs_dynamic with
      | Some DtPaymentKeyHash, true ->
      if skip_ledger then
        let lst =
          match list_var with Some v -> v | None -> fresh_var "v3_kh_list"
        in
        bind_primop PUnListData [ TVar data_var ] lst body
      else
        expect_key_hash_list ~policy ?list_var ~reject data_var body
  | Some _, true ->
      if skip_ledger then body
      else require_kind ~policy ~kind:KList ~reject data_var body
  | Some (DtInteger | DtPosixTime), false ->
      if skip_ledger then body
      else if fault_on then require_kind ~policy ~kind:KInt ~reject data_var body
      else unwrap_instead PUnIData
  | Some DtByteString, false ->
      if skip_ledger then body
      else if fault_on then require_kind ~policy ~kind:KBytes ~reject data_var body
      else unwrap_instead PUnBData
  | Some DtPaymentKeyHash, false ->
      if skip_ledger then body
      else expect_bytes28 ~policy ~reject data_var body
  | Some DtPosixTimeRange, false ->
      expect_interval_lower ~policy ~ledger_shape ?vars:interval_vars ~reject
        data_var body
  | None, _ -> body)

(** Contents check of one nested group value: [data_var] must be
    [Constr tag] with exactly the declared subordinate fields, each
    typed, static-OCCURS or PIC-only child checked (groups recurse). Short or
    long field lists end in the explicit reject, never in a head/tail
    fault; element kinds degrade to builtin faults with fault-guards
    off, like every other element check. Under a ledger-shape walk
    with ledger-context off the value is projected unchecked, like
    the surrounding walk. *)
and check_group_value ?(policy = Policy.all_on) ?(ledger_shape = false)
    ~tag ~reject
    ~reject_for
    (d : data_description) data_var body =
  let children = datum_fields d in
  let positioned = List.mapi (fun i k -> (i, k)) children in
  let expected = List.length children in
  let typed =
    List.filter
      (fun (_, (k : data_description)) ->
        (k.declared_type <> None || k.occurs <> None || is_plain_group k
         || is_pic_scalar_field k)
        && not (is_filler_name k.name))
      positioned
  in
  let vars =
    List.fold_left
      (fun acc (pos, _) ->
        if List.mem_assoc pos acc then acc
        else acc @ [ (pos, fresh_var "v3_dt_field") ])
      [] typed
  in
  let checks =
    List.fold_right
      (fun (pos, (k : data_description)) acc ->
        let field_var = List.assoc pos vars in
        if is_plain_group k then
          check_group_value ~policy ~ledger_shape ~tag:(group_tag_number k)
            ~reject:(reject_for k) ~reject_for:reject_for k field_var acc
        else if is_pic_scalar_field k then
          check_pic_scalar_field ~policy ~ledger_shape k
            ~reject:(reject_for k) field_var acc
        else
          check_declared ~policy ~ledger_shape k ~reject:(reject_for k)
            field_var acc)
      typed body
  in
  if ledger_shape && not (Policy.class_on policy Policy.Ledger_context) then
    let pair = fresh_var "v3_grp_pair" in
    let fields_v = fresh_var "v3_grp_fields" in
    bind_primop PUnConstrData [ TVar data_var ] pair
      (bind_primop PSndPair [ TVar pair ] fields_v
         (project_fields_unchecked ~from_var:fields_v ~expected ~fields:vars
            checks))
  else
    let pair = fresh_var "v3_grp_pair" in
    let tag_v = fresh_var "v3_grp_tag" in
    let tag_ok = fresh_var "v3_grp_tag_ok" in
    let fields_v = fresh_var "v3_grp_fields" in
    let counted =
      validate_exact_list_with_fields_explicit ~policy ~force_explicit:true
        ~from_var:fields_v ~expected ~fields:vars ~reject checks
    in
    let tagged =
      bind_primop PUnConstrData [ TVar data_var ] pair
        (bind_primop PFstPair [ TVar pair ] tag_v
           (bind_primop PEq [ TVar tag_v; int_term tag ] tag_ok
              (TIf (TVar tag_ok,
                    bind_primop PSndPair [ TVar pair ] fields_v counted,
                    TError reject))))
    in
    if not (drop_guards policy) then
      require_kind ~policy ~kind:KConstr ~reject data_var tagged
    else tagged

(** As [validate_exact_list], while projecting selected fields from the same
    fixed chain.  This keeps outer constructor fields bound once and avoids
    exposing generated shape binders as semantic roles. *)
let validate_exact_list_with_fields ~from_var ~expected ~fields ~reject body =
  let field_at index =
    List.find_opt (fun (field_index, _) -> field_index = index) fields
  in
  let rec walk current index =
    if index = expected then
      let is_null = fresh_var "v3_shape_is_null" in
      bind_primop PNullList [TVar current] is_null
        (TIf (TVar is_null, body, TError reject))
    else
      let tail = fresh_var "v3_shape_tail" in
      let rest = walk tail (index + 1) in
      let rest =
        match field_at index with
        | None -> rest
        | Some (_, field_var) ->
            bind_primop PHeadList [TVar current] field_var rest
      in
      bind_primop PTailList [TVar current] tail rest
  in
  walk from_var 0

(** Access the nth element of a Data field list using HeadList /
    TailList. *)
let rec access_field_at list_var idx result_var body =
  if idx = 0 then
    bind_primop PHeadList [TVar list_var] result_var body
  else
    let tail_var = fresh_var "tl" in
    bind_primop PTailList [TVar list_var] tail_var
      (access_field_at tail_var (idx - 1) result_var body)

let bind_declared_fields ?(policy = Policy.all_on) ?(ledger = false) ~from_var
    ~expected ~fields ~reject body =
  let ledger_on = Policy.class_on policy Policy.Ledger_context in
  let fault_on = Policy.class_on policy Policy.Fault_guards in
  if ledger && not ledger_on then
    project_fields_unchecked ~from_var ~expected ~fields body
  else if (not ledger) || fault_on then
    validate_exact_list_with_fields_explicit ~force_explicit:(not ledger)
      ~from_var ~expected ~fields ~reject body
  else
    validate_exact_list_with_fields ~from_var ~expected ~fields ~reject body

(** The count proof of a record and the projections of its typed
    children in ONE walk. [positioned] pairs each child with its field
    position (FILLER occupies a position and counts for [expected], but
    carries no check). A child whose USAGE is typed is checked as its
    declared type after the count is proven, and every static-OCCURS
    child is checked as one List field of its declared count even when
    it carries no typed USAGE (the indexed reader unLists that field,
    so an unchecked child faults at read); [var_for pos child] names the
    field variable. Lane 57: [shape_on] is the fine family that owns
    this walk's arity proof (txinfo-arity for the TxInfo envelope,
    scriptinfo-payload for script-info children). With it off the walk
    is the raw projection, exactly as with ledger-context off; the
    typed-children checks still run on the projected variables. *)
let validate_exact_typed ?(policy = Policy.all_on) ?(ledger_shape = false)
    ?(shape_on = true)
    ?(var_for = fun _ _ -> fresh_var "v3_dt_field")
    ?(list_var_for = fun _ -> None) ?interval_vars_for ~from_var ~expected
    ~positioned ~reject ~reject_for body =
  let typed =
    List.filter
      (fun (_, (d : data_description)) ->
        (d.declared_type <> None || d.occurs <> None || is_plain_group d)
        && not (is_filler_name d.name))
      positioned
  in
  let vars =
    List.fold_left
      (fun acc (pos, d) ->
        if List.mem_assoc pos acc then acc else acc @ [ (pos, var_for pos d) ])
      [] typed
  in
  let checks =
    List.fold_right
      (fun (pos, (d : data_description)) acc ->
        let field_var = List.assoc pos vars in
        if is_plain_group d then
          (* An ordinary nested group: the value must be a Constr with
             exactly the declared subordinate fields, checked
             recursively — a static table buried in a group has
             exactly its declared count wherever it sits. *)
          check_group_value ~policy ~ledger_shape ~tag:(group_tag_number d)
            ~reject:(reject_for d) ~reject_for:reject_for d field_var acc
        else
          let interval_vars =
            match interval_vars_for with Some f -> f pos d | None -> None
          in
          check_declared ~policy ~ledger_shape ?list_var:(list_var_for pos)
            ?interval_vars d ~reject:(reject_for d) field_var acc)
      typed body
  in
  if
    ledger_shape
    && (not (Policy.class_on policy Policy.Ledger_context) || not shape_on)
  then project_fields_unchecked ~from_var ~expected ~fields:vars checks
  else
    validate_exact_list_with_fields_explicit ~policy
      ~force_explicit:(not ledger_shape) ~from_var ~expected ~fields:vars
      ~reject checks

(** Find the LINKAGE name bound to txInfo Data by the V3 preamble.
    That is the first 05 of the ScriptContext 01. *)
let find_txinfo_var ctx =
  (* M2 R1: a program with no paragraph and no LINKAGE context reads
     nothing; every ledger read through this choke point is a
     located error. (A paragraph-less program WITH a context is
     rejected by validation; direct transform callers keep the
     legacy binding.) *)
  if is_r1 ctx then
    Transform_error.raise_located !Utils.current_stmt_loc
      "This program declares no SCRIPT-PURPOSE and no LINKAGE context \
       (R1), so it cannot read the transaction. Add a SCRIPT-PURPOSE \
       paragraph (a purpose word, or ANY) and a LINKAGE context record \
       to read ledger data.";
  match ctx.linkage_pieces.txinfo with
  | Some name -> name
  | None -> "v3txInfo"

(** {2 The TX-INFO boundary: which declared children are typed, where}

    The physical children of the TX-INFO group, in ledger order: FILLER
    occupies a position, a REDEFINES overlay occupies none (it names the
    field of its base, as in a TAG group), an explicit FIELD-INDEX names
    the field. The typed ones (not FILLER) are checked once, in the walk
    that proves the sixteen fields. *)
let txinfo_children ctx =
  match ctx.linkage_pieces.txinfo with
  | None -> []
  | Some name -> (
      match Cabol_common.Linkage_role.find_group name ctx.linkage_records with
      | None -> []
      | Some (_, _, entries) ->
          let rec go pos acc = function
            | [] -> List.rev acc
            | (e : data_entry node) :: rest -> (
                match e.node with
                | ConditionName _ -> go pos acc rest
                | DataDescription d ->
                    if d.redefines <> None then go pos acc rest
                    else
                      go (pos + 1)
                        ((Option.value d.field_index ~default:pos,
                          d.field_index = None, d, e.loc) :: acc)
                        rest)
          in
          go 0 [] entries)

let txinfo_field_count = Cabol_common.Plutus_v3.TxInfo.treasury_donation + 1

(** The typed children (index, description) the boundary checks. *)
let txinfo_typed_children ctx =
  List.filter_map
    (fun (idx, _, (d : data_description), _) ->
      if d.declared_type <> None && not (is_filler_name d.name)
         && idx >= 0 && idx < txinfo_field_count
      then Some (idx, d)
      else None)
    (txinfo_children ctx)

(** A typed child whose implicit position lies outside the sixteen fields
    is refused at compile time, before any projection is generated. *)
let check_txinfo_positions ctx =
  List.iter
    (fun (idx, implicit, (d : data_description), loc) ->
      if implicit && d.declared_type <> None && not (is_filler_name d.name)
         && idx >= txinfo_field_count
      then
        Transform_error.raise_located (Some loc)
          (Printf.sprintf
             "TX-INFO child %s is declared at implicit position %d, but a \
              TxInfo has %d fields (0 to %d). Remove the extra item, or \
              name its field with FIELD-INDEX."
             d.name idx txinfo_field_count (txinfo_field_count - 1)))
    (txinfo_children ctx)

(** A static OCCURS item whose element kind the boundary cannot check is
    refused at compile time, at the declaration site, before any
    projection is generated: emitting a gate the reader cannot satisfy
    would compile an always-reject program. Today that is USAGE
    POSIX-TIME-RANGE (an interval element has no boundary check and an
    indexed read unwraps it as an integer and faults). The scan covers
    exactly the items the boundary checks, so every [check_declared]
    path that can raise is guarded and nothing else is refused:

    - the TX-INFO boundary always lowers ([validate_exact_typed] over
      the typed children), so those items are always in scope;
    - the script-info datum boundary only exists on tagged records
      (the M4 walker drives the preamble bindings; untagged records
      keep the legacy bind, which checks nothing), so an untagged
      record's interior is never refused;
    - within the walker, a script-info child itself is checked
      ([bind_child]'s [check_declared]), and recursion enters only a
      checked group — a TAGged group ([exact_fields]) — while an
      untagged direct child stays opaque, exactly like the boundary. *)
let refuse_unsupported_occurs ctx =
  let refuse_self (d : data_description) loc =
    match d.occurs, d.declared_type with
    | Some _, Some DtPosixTimeRange when d.field_index = None ->
        Transform_error.raise_located loc
          (Printf.sprintf
             "OCCURS item %s declares USAGE POSIX-TIME-RANGE: an \
              interval table has no datum-boundary check and an \
              indexed read would fault; remove OCCURS or change \
              the usage."
             d.name)
    | _ -> ()
  in
  (* Items inside one checked group: the item itself, then — once
     inside a checked group — every nested item. [nested] is false
     for a script-info child (only a TAGged one opens recursion) and
     true below it (the boundary recurses through ordinary and TAGged
     groups alike). FILLER carries no check; a REDEFINES overlay is
     only reached at the walker's top level, never through
     [exact_fields]. *)
  let rec refuse_nodes ~nested entries =
    List.iter
      (fun (e : data_entry node) ->
        match e.node with
        | ConditionName _ -> ()
        | DataDescription d when is_filler_name d.name -> ()
        | DataDescription d when d.redefines <> None && nested -> ()
        | DataDescription d ->
            refuse_self d (Some e.loc);
            if nested || d.tag <> None then
              refuse_nodes ~nested:true d.subordinates)
      entries
  in
  (* The transaction boundary always lowers: every typed child in the
     sixteen fields is checked by name, so it is refused here too. *)
  List.iter
    (fun (idx, _implicit, (d : data_description), loc) ->
      if idx >= 0 && idx < txinfo_field_count
         && not (is_filler_name d.name) && d.redefines = None
      then refuse_self d (Some loc))
    (txinfo_children ctx);
  (* The script-info datum boundary exists only on tagged records. *)
  if Cabol_common.Linkage_role.si_tagged ctx.linkage_records
       ctx.linkage_pieces
  then
    match
      Cabol_common.Linkage_role.script_info_desc ctx.linkage_records
        ctx.linkage_pieces
    with
    | None -> ()
    | Some si -> refuse_nodes ~nested:false si.subordinates

(** Whether an element read binding the LINKAGE chain [chain]
    (outermost first, 01-exclusive, as [linkage_result_chain] returns
    it) through the record [outer] is served by the datum-boundary
    gate (lane 52 R3 B3). Inside that scope the gate proves the
    element kind from the declared USAGE first, so the reader must
    unwrap with the same USAGE-first rule
    ([elem_kind_of_decl]); outside it no gate constrains the element,
    so the reader keeps the legacy PIC rule (X/A unwraps bytes,
    anything else — including a missing PIC — unwraps an integer),
    exactly as the pre-lane-52 compiler. The two rules agree whenever
    the declaration carries no typed USAGE (or the PIC already says
    what the USAGE says), so consulting this predicate only changes
    reads whose PIC and USAGE disagree.

    The scope mirrors the boundary exactly: TX-INFO checks only its
    typed direct children in the sixteen fields; the script-info
    datum boundary exists only on tagged records, visits every
    non-FILLER script-info child, recurses from a top-level child
    into TAGged groups and static OCCURS tables (an untagged
    non-table child stays opaque), and below that through static
    OCCURS tables and ordinary nested groups — the same walk
    [refuse_unsupported_occurs] documents, with FIELD-INDEX tables
    and REDEFINES overlays never element-checked. A declaration the
    reader cannot serve consistently there (USAGE POSIX-TIME-RANGE)
    is refused at compile time by [refuse_unsupported_occurs], so
    reaching the reader in scope always has a consistent answer. *)
let linkage_chain_in_checked_scope ctx ~outer
    (chain : Cabol_common.Ast.data_description list) =
  let same_scope_name a b =
    String.uppercase_ascii a = String.uppercase_ascii b
  in
  let pieces = ctx.linkage_pieces in
  let records = ctx.linkage_records in
  (* A group the boundary recurses through below a visited parent: a
     static OCCURS table (its elements [check_group_value] visits)
     or an ordinary nested group ([is_plain_group]). Mirrors the two
     recursion sites ([validate_exact_typed] and [check_group_value],
     which test exactly this condition). *)
  let scope_recurses (d : Cabol_common.Ast.data_description) =
    (match d.occurs with
    | Some _ -> d.field_index = None
    | None -> false)
    || is_plain_group d
  in
  (* A visited parent's subordinate the boundary visits: typed,
     static-OCCURS, nested-group or PIC-only scalar — never FILLER
     and never a REDEFINES overlay. Mirrors the
     [validate_exact_typed]/[check_group_value] filters. *)
  let scope_child_ok (k : Cabol_common.Ast.data_description) =
    (not (is_filler_name k.name)) && k.redefines = None
    && (k.declared_type <> None || k.occurs <> None || is_plain_group k
        || is_pic_scalar_field k)
  in
  (* A visited script-info child the boundary descends into: a TAGged
     group ([exact_fields]) or a static OCCURS table
     ([check_declared]'s group arm). An untagged non-table child is
     opaque. Mirrors [Transform_si_walker.bind_child]. *)
  let scope_top_recurses (d : Cabol_common.Ast.data_description) =
    d.tag <> None
    || (match d.occurs with
       | Some _ -> d.field_index = None
       | None -> false)
  in
  (* The read item itself is element-checked: overlays name their
     base's field and FILLER occupies an unchecked position, while a
     FIELD-INDEX table keeps the legacy treatment (the index names a
     ledger field whose length the ledger owns). A static OCCURS table
     is element-checked; an OCCURS DYNAMIC table is element-checked
     only for USAGE PAYMENT-KEY-HASH, whose elements the gate checks
     ([check_declared]'s key-hash-list arm) — every other DYNAMIC list
     the gate checks only as a container, so its elements keep the
     legacy rule. *)
  let leaf_ok (d : Cabol_common.Ast.data_description) =
    (not (is_filler_name d.name)) && d.redefines = None
    && (match d.occurs with
       | Some _ -> d.field_index = None
       | None ->
           (not d.occurs_dynamic)
           || (d.field_index = None
              && d.declared_type = Some DtPaymentKeyHash))
  in
  (* Descent from a visited desc [d] along [rest]: every step must be
     a visited subordinate of a recursed parent. *)
  let rec descend_top d rest =
    match rest with
    | [] -> leaf_ok d
    | next :: rest' ->
        if (not (scope_top_recurses d)) || not (scope_child_ok next) then
          false
        else descend_nested next rest'
  and descend_nested d rest =
    match rest with
    | [] -> leaf_ok d
    | next :: rest' ->
        if (not (scope_recurses d)) || not (scope_child_ok next) then
          false
        else descend_nested next rest'
  in
  (* Direct TX-INFO child index of the named leaf, when it names a
     checked datum child. Mirrors [txinfo_children]'s positions. *)
  let txinfo_child_index name =
    let rec go = function
      | [] -> None
      | (idx, _implicit, (d : Cabol_common.Ast.data_description), _loc) :: rest ->
          if same_scope_name d.name name then Some (idx, d) else go rest
    in
    go (txinfo_children ctx)
  in
  (* A one-element TX-INFO read: only a typed direct child in the
     sixteen fields is gate-checked (see [txinfo_typed_children]); a
     FIELD-INDEX table keeps the legacy treatment. *)
  let txinfo_direct (leaf : Cabol_common.Ast.data_description list) =
    match leaf with
    | [ single ] -> (
        match txinfo_child_index single.name with
        | Some (idx, _)
          when single.declared_type <> None && single.field_index = None
               && idx >= 0 && idx < txinfo_field_count ->
            leaf_ok single
        | _ -> false)
    | _ -> false
  in
  (* The script-info group is tagged, so the M4 walker drives the
     preamble bindings; untagged records keep the legacy bind, which
     checks nothing. *)
  let si_children =
    if Cabol_common.Linkage_role.si_tagged records pieces then
      Cabol_common.Linkage_role.si_child_descs records pieces
    else []
  in
  let si_child_visited name =
    List.exists
      (fun (d : Cabol_common.Ast.data_description) ->
        (not (is_filler_name d.name)) && same_scope_name d.name name)
      si_children
  in
  (* A visited script-info child subtree: the walker visits every
     non-FILLER script-info child. *)
  let si_subtree (s0 : Cabol_common.Ast.data_description) rest =
    if not (si_child_visited s0.name) then false
    else descend_top s0 rest
  in
  match chain with
  | [] -> false
  | (c0 : Cabol_common.Ast.data_description) :: rest -> (
      match pieces.context with
      | Some ctx_name when same_scope_name outer ctx_name -> (
          (* Resolved through the context 01: [c0] is the TxInfo
             group, the script-info group, or another leading field
             (only the first two are ever gate-checked). *)
          match pieces.txinfo with
          | Some tx when same_scope_name c0.name tx -> txinfo_direct rest
          | _ -> (
              match pieces.script_info with
              | Some si when same_scope_name c0.name si -> (
                  match rest with
                  | s0 :: rest' -> si_subtree s0 rest'
                  | [] -> true)
              | _ -> false))
      | _ -> (
          (* Resolved through an exploded root (a TxInfo, script-info
             or datum group as its own record): the chain continues
             below that root. Anything else (redeemer, SELECT records)
             is never gate-checked. *)
          match pieces.txinfo with
          | Some tx when same_scope_name outer tx -> txinfo_direct chain
          | _ -> (
              match pieces.script_info with
              | Some si when same_scope_name outer si -> (
                  match chain with
                  | s0 :: rest' -> si_subtree s0 rest'
                  | [] -> false)
              | _ -> (
                  match pieces.datum with
                  | Some datum when same_scope_name outer datum -> (
                      match si_child_visited outer with
                      | false -> false
                      | true -> (
                          (* The datum is itself a visited script-info
                             child: its subtree is checked exactly
                             when the walker descends into it. The
                             chain continues below it. *)
                          match
                            List.find_opt
                              (fun (d : Cabol_common.Ast.data_description) ->
                                same_scope_name d.name outer)
                              si_children
                          with
                          | None -> false
                          | Some d0 ->
                              if not (scope_top_recurses d0) then false
                              else
                                (match chain with
                                | c :: rest' when scope_child_ok c ->
                                    descend_nested c rest'
                                | _ -> false)))
                  | _ -> false))))

(** Fresh CPS temporaries for the TxInfo legacy decode ([unpack_constr_fields],
    [extract_txinfo_field]). Source identifiers must start with a letter
    (lexer [identifier]), so a leading underscore is a reserved spelling no
    accepted source name can have: the generated binder can neither capture a
    source variable nor be captured by one. Underscore-leading binders pass
    code generation through unchanged and the pinned evaluator accepts them
    with identical costs. *)
let fresh_decode_var prefix = fresh_var ("_" ^ prefix)

(** Extract the field list of a Data Constr via UnConstrData + SndPair.
    The intermediate binder uses the reserved spelling while CABOL is
    lowering ([Utils.decode_temporaries_legacy_names] cleared by its
    transform entry) and the historical ["pair"] spelling otherwise, so
    Karda's emitted programs stay byte-identical. *)
let unpack_constr_fields data_var result_var body =
  let pair_var =
    if !Utils.decode_temporaries_legacy_names then fresh_var "pair"
    else fresh_decode_var "pair"
  in
  bind_primop PUnConstrData [TVar data_var] pair_var
    (bind_primop PSndPair [TVar pair_var] result_var body)

(** Extract a specific field from txInfo by index. Same spelling rule as
    [unpack_constr_fields]: reserved under CABOL lowering, historical
    otherwise. *)
let extract_txinfo_field txinfo_var idx result_var body =
  let fields_var =
    if !Utils.decode_temporaries_legacy_names then fresh_var "txfields"
    else fresh_decode_var "txfields"
  in
  unpack_constr_fields txinfo_var fields_var
    (access_field_at fields_var idx result_var body)

(** Fixed binder the V3 preamble gives the decoded TxInfo field list
    ([generate_v3_preamble]: [UnConstrData] + [SndPair] of the TxInfo
    root, bound unconditionally on every path the preamble wraps, in
    every check mode). A later read that decodes the same root can
    project from this binding instead of decoding again: same object
    and same operations, so the same value and the same faults — the
    dominating decode already ran. See {!resolve_txinfo_sharing},
    which promotes such reads on the lowered CPS when (and only when)
    the preamble's binder is provably still in scope. *)
let preamble_txinfo_fields_var = "v3_txinfo_fields"

(** Exact CPS variable identity for the sharing pass below. Matching, binder
    counting and substitution must use the exact strings the backend uses as
    binding keys ([codegen_textual.ml]'s [Env.lookup_var] is [List.assoc_opt]):
    source-level names reach lowering only in their authored spelling (a
    case-only spelling is refused upstream as CBL-84), and
    [Transform_context.lookup_var] is the exact identity fallback on the
    production (empty) [vars] table, so two CPS variables that differ here
    are different bindings — e.g. a WS integer [TXFIELDS_28] and a generated
    field list [txfields_28]. Comparing case-insensitively rewrites one into
    the other. *)
let same_cps_var = String.equal

(** Strip leading source-location wrappers for shape matching.
    Rewrites below preserve wrappers by recursing through them. *)
let strip_loc_term t =
  let rec go = function TLocated (_, inner) -> go inner | t -> t in
  go t

(** The [lambda]-builtin parameter when [fn args] is a function
    abstraction (mirrors [Optimize.lambda_parts]). *)
let lambda_param fn args =
  match strip_loc_term fn, args with
  | TValue (VBuiltin "lambda"), [ param; body ] -> (
      match strip_loc_term param with
      | TVar name -> Some (param, name, body)
      | _ -> None)
  | _ -> None

(** Sound-by-construction TxInfo sharing (cabol-context-once).

    Every TxInfo field read lowers to the legacy decode of the TxInfo
    root at its original location ([extract_txinfo_field]). After the
    V3 preamble wraps the body, [resolve_txinfo_sharing] rewrites a
    read to project from the preamble's decoded field list
    ([v3_txinfo_fields]) only when the read provably still denotes
    the preamble's value: on the CPS path from the preamble to the
    read, both the TxInfo root name and the field-list name were
    bound exactly once — so the binder of the TxInfo name in scope
    at the read IS the preamble's own binder, and the field list in
    scope IS the preamble's. Any rebinding in between ([TLet],
    [lambda] or continuation parameters, any generated name) keeps
    the legacy decode: implicit SEARCH / SEARCH ALL indices
    ([<table>_IDX]), MOVE CORRESPONDING qualified targets
    ([<record>_q_<field>]), REDEFINES bases, paragraph and loop
    writes, CALL results, branch-local binds, and a preamble datum
    binding shadowing the root. Reads are never hoisted across
    purpose, envelope or branch checks: promotion only drops the
    reader's duplicate [UnConstrData]/[SndPair] of an object the
    dominating preamble decode already reconstructed-or-faulted on
    identically, at the read's original location.

    Karda and other non-preamble callers never run this pass (it is
    invoked only on CABOL's preamble-producing path), so they keep
    the legacy decode. *)
let resolve_txinfo_sharing ~txinfo_name body =
  let fields_name = preamble_txinfo_fields_var in
  (* Does [t] bind [name] anywhere (any binder form)? Compared by exact
     CPS string identity (see [same_cps_var]): a binder that merely matches
     case-insensitively is a different binding and must not block promotion
     or be substituted. *)
  let rec binds_name name t =
    match t with
    | TLocated (_, inner) -> binds_name name inner
    | TValue _ | TVar _ | TError _ -> false
    | TLet (x, v, b) ->
        same_cps_var x name || binds_name name v || binds_name name b
    | TLetCont (_, params, kb, ib) ->
        List.exists (fun p -> same_cps_var p name) params
        || binds_name name kb || binds_name name ib
    | TApp (fn, args) -> (
        match lambda_param fn args with
        | Some (_, p, b) -> same_cps_var p name || binds_name name b
        | None -> binds_name name fn || List.exists (binds_name name) args)
    | TContApp (_, args) | TPrimApp (_, args, _) ->
        List.exists (binds_name name) args
    | TIf (c, a, b) ->
        binds_name name c || binds_name name a || binds_name name b
    | TSelect (r, _) -> binds_name name r
    | TConstr (_, fields) -> List.exists (binds_name name) fields
    | TCase (s, branches) ->
        binds_name name s || List.exists (binds_name name) branches
    | THalt v -> binds_name name v
  in
  (* Replace free [old_var] by [repl] in [t]. Stops at binders of
     [old_var] or [repl_root] (capture); callers prove both absent
     from the rewritten middle, so the stops never trigger — they
     keep a pathological collision fail-closed instead of
     miscompiling. *)
  let rec subst_var ~old_var ~repl ~repl_root t =
    match t with
    | TLocated (loc, inner) ->
        TLocated (loc, subst_var ~old_var ~repl ~repl_root inner)
    | TVar x -> if same_cps_var x old_var then repl else t
    | TValue _ | TError _ -> t
    | TLet (x, v, b) ->
        let v = subst_var ~old_var ~repl ~repl_root v in
        if same_cps_var x old_var || same_cps_var x repl_root then
          TLet (x, v, b)
        else TLet (x, v, subst_var ~old_var ~repl ~repl_root b)
    | TLetCont (k, params, kb, ib) ->
        let ib = subst_var ~old_var ~repl ~repl_root ib in
        if
          List.exists
            (fun p ->
              same_cps_var p old_var || same_cps_var p repl_root)
            params
        then TLetCont (k, params, kb, ib)
        else TLetCont (k, params, subst_var ~old_var ~repl ~repl_root kb, ib)
    | TApp (fn, args) -> (
        match lambda_param fn args with
        | Some (_, p, _)
          when same_cps_var p old_var || same_cps_var p repl_root ->
            t
        | _ ->
            TApp
              ( subst_var ~old_var ~repl ~repl_root fn,
                List.map (subst_var ~old_var ~repl ~repl_root) args ))
    | TContApp (k, args) ->
        TContApp (k, List.map (subst_var ~old_var ~repl ~repl_root) args)
    | TPrimApp (op, args, k) ->
        TPrimApp (op, List.map (subst_var ~old_var ~repl ~repl_root) args, k)
    | TIf (c, a, b) ->
        TIf
          ( subst_var ~old_var ~repl ~repl_root c,
            subst_var ~old_var ~repl ~repl_root a,
            subst_var ~old_var ~repl ~repl_root b )
    | TSelect (r, field) -> TSelect (subst_var ~old_var ~repl ~repl_root r, field)
    | TConstr (tag, fields) ->
        TConstr (tag, List.map (subst_var ~old_var ~repl ~repl_root) fields)
    | TCase (s, branches) ->
        TCase
          ( subst_var ~old_var ~repl ~repl_root s,
            List.map (subst_var ~old_var ~repl ~repl_root) branches )
    | THalt v -> THalt (subst_var ~old_var ~repl ~repl_root v)
  in
  (* A legacy decode of the entry root: [UnConstrData] of the root
     directly feeding [SndPair]. Returns the field variable and the
     middle (the [SndPair] continuation body) for promotion. *)
  let match_entry_decode t =
    match strip_loc_term t with
    | TLetCont (k1, [ pair_var ], kb, ib) -> (
        match strip_loc_term ib with
        | TPrimApp (PUnConstrData, [ arg ], k1')
          when k1' = k1 -> (
            match strip_loc_term arg with
            | TVar root when same_cps_var root txinfo_name -> (
                match strip_loc_term kb with
                | TLetCont (k2, [ fields_var ], mid, snd) -> (
                    match strip_loc_term snd with
                    | TPrimApp (PSndPair, [ parg ], k2')
                      when k2' = k2 -> (
                        match strip_loc_term parg with
                        | TVar p when p = pair_var -> Some (fields_var, mid)
                        | _ -> None)
                    | _ -> None)
                | _ -> None)
            | _ -> None)
        | _ -> None)
    | _ -> None
  in
  let rec go ~nbinds ~fbinds t =
    match t with
    | TLocated (loc, inner) -> TLocated (loc, go ~nbinds ~fbinds inner)
    | TValue _ | TVar _ | TError _ -> t
    | TLet (x, v, b) ->
        let v = go ~nbinds ~fbinds v in
        let nbinds_b =
          if same_cps_var x txinfo_name then nbinds + 1 else nbinds
        in
        let fbinds_b =
          if same_cps_var x fields_name then fbinds + 1 else fbinds
        in
        TLet (x, v, go ~nbinds:nbinds_b ~fbinds:fbinds_b b)
    | TLetCont (k, params, kb, ib) -> (
        match match_entry_decode t with
        | Some (fields_var, mid)
          when nbinds = 1 && fbinds = 1
               && not (binds_name fields_name mid)
               && not (binds_name fields_var mid) ->
            (* The in-scope root binder is the preamble's own: project
               from its field list instead of decoding again. *)
            go ~nbinds ~fbinds
              (subst_var ~old_var:fields_var ~repl:(TVar fields_name)
                 ~repl_root:fields_name mid)
        | _ ->
            let nbinds_kb, fbinds_kb =
              List.fold_left
                (fun (n, f) p ->
                  ( (if same_cps_var p txinfo_name then n + 1 else n),
                    (if same_cps_var p fields_name then f + 1 else f) ))
                (nbinds, fbinds) params
            in
            TLetCont
              ( k,
                params,
                go ~nbinds:nbinds_kb ~fbinds:fbinds_kb kb,
                go ~nbinds ~fbinds ib ))
    | TApp (fn, args) -> (
        match strip_loc_term fn, args with
        | TValue (VBuiltin "lambda"), [ param; b ] -> (
            match strip_loc_term param with
            | TVar pname ->
                let nbinds_b =
                  if same_cps_var pname txinfo_name then nbinds + 1
                  else nbinds
                in
                let fbinds_b =
                  if same_cps_var pname fields_name then fbinds + 1
                  else fbinds
                in
                TApp
                  ( go ~nbinds ~fbinds fn,
                    [ param; go ~nbinds:nbinds_b ~fbinds:fbinds_b b ] )
            | _ ->
                TApp
                  ( go ~nbinds ~fbinds fn,
                    List.map (go ~nbinds ~fbinds) args ))
        | _ ->
            TApp
              ( go ~nbinds ~fbinds fn,
                List.map (go ~nbinds ~fbinds) args ))
    | TContApp (k, args) ->
        TContApp (k, List.map (go ~nbinds ~fbinds) args)
    | TPrimApp (op, args, k) ->
        TPrimApp (op, List.map (go ~nbinds ~fbinds) args, k)
    | TIf (c, a, b) ->
        TIf (go ~nbinds ~fbinds c, go ~nbinds ~fbinds a, go ~nbinds ~fbinds b)
    | TSelect (r, field) -> TSelect (go ~nbinds ~fbinds r, field)
    | TConstr (tag, fields) ->
        TConstr (tag, List.map (go ~nbinds ~fbinds) fields)
    | TCase (s, branches) ->
        TCase (go ~nbinds ~fbinds s, List.map (go ~nbinds ~fbinds) branches)
    | THalt v -> THalt (go ~nbinds ~fbinds v)
  in
  go ~nbinds:0 ~fbinds:0 body

let txinfo_field_data_cache_var idx =
  Printf.sprintf "v3_txinfo_field_%d_data" idx

let txinfo_field_list_cache_var idx =
  Printf.sprintf "v3_txinfo_field_%d_list" idx

let cached_txinfo_field ctx idx =
  List.find_opt
    (fun cache -> cache.txinfo_field_index = idx)
    ctx.txinfo_field_caches

let cached_txinfo_list ctx idx =
  List.find_opt
    (fun cache -> cache.txinfo_list_field_index = idx)
    ctx.txinfo_list_caches

(** The variable the boundary walk binds a typed TX-INFO child's field to:
    the cache variable when a cache exists for the field (the cache then
    reuses the projection), else a fixed boundary name. *)
let boundary_field_var ctx idx =
  match cached_txinfo_field ctx idx with
  | Some cache -> cache.txinfo_field_data_var
  | None -> Printf.sprintf "v3_bnd_field_%d" idx

let boundary_has_typed ctx idx pred =
  List.exists
    (fun (i, (d : data_description)) -> i = idx && pred d)
    (txinfo_typed_children ctx)

(** The declared validity range is the TxInfo's field 7 and was checked by
    the boundary: statements reuse its decomposition. *)
let range_boundary ctx =
  boundary_has_typed ctx Cabol_common.Plutus_v3.TxInfo.valid_range
    (fun d -> d.declared_type = Some DtPosixTimeRange && not d.occurs_dynamic)

(** The declared signatories are the TxInfo's field 8, a key-hash list the
    boundary checked: statements reuse the list. *)
let sigs_boundary ctx =
  boundary_has_typed ctx Cabol_common.Plutus_v3.TxInfo.signatories
    (fun d -> d.declared_type = Some DtPaymentKeyHash && d.occurs_dynamic)

let boundary_sig_list = "v3_bnd_sig_list"

let extract_txinfo_field_cached ctx txinfo_var idx result_var body =
  match cached_txinfo_field ctx idx with
  | Some cache ->
      TLet (result_var, TVar cache.txinfo_field_data_var, body)
  | None ->
      if boundary_has_typed ctx idx (fun _ -> true) then
        TLet (result_var, TVar (boundary_field_var ctx idx), body)
      else
        extract_txinfo_field txinfo_var idx result_var body

(** The signatory list for a statement: the boundary's checked list when
    the declaration has one, else the field unwrapped here. *)
let with_signatory_list ctx txinfo_var ~data_var ~list_var body =
  if sigs_boundary ctx then TLet (list_var, TVar boundary_sig_list, body)
  else
    extract_txinfo_field_cached ctx txinfo_var
      Cabol_common.Plutus_v3.TxInfo.signatories data_var
      (bind_primop PUnListData [ TVar data_var ] list_var body)

let cached_indexed_value_pair_list ctx txinfo_field_index position =
  List.find_opt
    (fun cache ->
       cache.value_pair_txinfo_field_index = txinfo_field_index
       && cache.value_pair_position = position)
    ctx.indexed_value_pair_caches

let cached_indexed_txout_fields ctx txinfo_field_index position =
  List.find_opt
    (fun cache ->
       cache.txout_fields_txinfo_field_index = txinfo_field_index
       && cache.txout_fields_position = position)
    ctx.indexed_txout_fields_caches

let with_txinfo_list_field ctx txinfo_var idx field_data list_var body =
  match cached_txinfo_list ctx idx with
  | Some cache ->
      TLet (list_var, TVar cache.txinfo_list_var, body)
  | None ->
      extract_txinfo_field_cached ctx txinfo_var idx field_data
        (bind_primop PUnListData [TVar field_data] list_var body)

let construct_script_credential hash_data_var result_var body =
  let tag_var = fresh_var "script_cred_tag" in
  let nil_var = fresh_var "script_cred_nil" in
  let fields_var = fresh_var "script_cred_fields" in
  TLet (tag_var, mk_value (VInt 1),
    bind_primop PMkNilData [mk_value VUnit] nil_var
      (bind_primop PMkCons [TVar hash_data_var; TVar nil_var] fields_var
        (bind_primop PConstrData [TVar tag_var; TVar fields_var]
          result_var body)))

let rec cached_script_credential ctx = function
  | TLocated (_, term) -> cached_script_credential ctx term
  | TVar hash_var ->
      List.find_opt
        (fun cache -> cache.script_credential_hash_var = hash_var)
        ctx.script_credential_caches
  | _ -> None

let rec replace_var_ref old_var new_var = function
  | TLocated (loc, term) ->
      TLocated (loc, replace_var_ref old_var new_var term)
  | TVar var when var = old_var -> TVar new_var
  | TVar _ | TValue _ | TError _ as term -> term
  | TLet (var, value, body) ->
      let value = replace_var_ref old_var new_var value in
      let body =
        if var = old_var then body else replace_var_ref old_var new_var body
      in
      TLet (var, value, body)
  | TLetCont (cont, params, cont_body, in_body) ->
      let cont_body =
        if List.mem old_var params then cont_body
        else replace_var_ref old_var new_var cont_body
      in
      TLetCont (cont, params, cont_body,
        replace_var_ref old_var new_var in_body)
  | TApp (fn, args) -> (
      let rec view = function TLocated (_, term) -> view term | term -> term in
      match view fn, args with
      | TValue (VBuiltin "lambda"), [param_term; body] -> (
          match view param_term with
          | TVar param ->
              if param = old_var then TApp (fn, args)
              else
                TApp
                  (fn,
                   [ param_term; replace_var_ref old_var new_var body ])
          | _ ->
              TApp (replace_var_ref old_var new_var fn,
                List.map (replace_var_ref old_var new_var) args))
      | _ ->
          TApp (replace_var_ref old_var new_var fn,
            List.map (replace_var_ref old_var new_var) args))
  | TContApp (cont, args) ->
      TContApp (cont, List.map (replace_var_ref old_var new_var) args)
  | TPrimApp (op, args, cont) ->
      TPrimApp (op, List.map (replace_var_ref old_var new_var) args, cont)
  | TIf (cond, then_body, else_body) ->
      TIf
        ( replace_var_ref old_var new_var cond,
          replace_var_ref old_var new_var then_body,
          replace_var_ref old_var new_var else_body )
  | TSelect (record, field) ->
      TSelect (replace_var_ref old_var new_var record, field)
  | TConstr (tag, fields) ->
      TConstr (tag, List.map (replace_var_ref old_var new_var) fields)
  | TCase (s, branches) ->
      TCase
        ( replace_var_ref old_var new_var s,
          List.map (replace_var_ref old_var new_var) branches )
  | THalt value -> THalt (replace_var_ref old_var new_var value)

let with_script_credential ctx ~hash_data_term ~hash_var ~script_cred body =
  match cached_script_credential ctx hash_data_term with
  | Some cache -> replace_var_ref script_cred cache.script_credential_var body
  | None ->
      TLet (hash_var, hash_data_term,
        construct_script_credential hash_var script_cred body)

let script_credential_equals cred_var script_cred_var result_var body =
  let k = fresh_cont "script_cred_eq" in
  TLetCont (k, [result_var], body,
    TPrimApp (PEqualsData, [TVar cred_var; TVar script_cred_var], k))

let with_ada_data ctx local_var body =
  match ctx.ada_data_cache_var with
  | Some cache_var -> replace_var_ref local_var cache_var body
  | None ->
      bind_primop PBData [ mk_value (VByteString Bytes.empty) ] local_var
        body

let txinfo_field_is_cache_candidate idx count =
  let open Cabol_common.Plutus_v3.TxInfo in
  idx = outputs
  || (idx = inputs && count = 1)

let txinfo_field_is_list_cache_candidate idx =
  let open Cabol_common.Plutus_v3.TxInfo in
  idx = outputs

(** count-signatures-in: count enabled signer/present pairs whose
    signer appears in txInfo.signatories. If a pair is enabled but the
    signer is absent, reject, matching the CALL helper semantics. *)
let count_signatures_in_lookup ctx pairs =
  let txinfo_var = find_txinfo_var ctx in
  let sig_data = fresh_var "csi_sig_data" in
  let sig_list = fresh_var "csi_sig_list" in
  let initial_count = fresh_var "csi_count" in
  let one_v = fresh_var "csi_one" in

  let signature_present_lookup sig_list_var signer_term =
    let self_name = "csi_self" in
    let sigs_param = fresh_var "csi_sigs" in
    let pkh_param = fresh_var "csi_pkh" in
    let check_fn = fresh_var "csi_check" in
    let check_body =
      let k_null = fresh_cont "csi_null" in
      let is_empty = fresh_var "csi_empty" in
      let k_head = fresh_cont "csi_head" in
      let current_sig = fresh_var "csi_current" in
      let k_cmp = fresh_cont "csi_cmp" in
      let is_match = fresh_var "csi_match" in
      let k_tail = fresh_cont "csi_tail" in
      let rest_sigs = fresh_var "csi_rest" in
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
      TApp (mk_var check_fn, [TVar sig_list_var; signer_term]))
  in

  let rec count_pairs acc_var = function
    | [] -> TVar acc_var
    | (present_term, signer_term) :: rest ->
        let present_var = fresh_var "csi_present" in
        TLet (present_var, present_term,
          let k_eq = fresh_cont "csi_present_eq" in
          let is_present = fresh_var "csi_is_present" in
          let continue_without_count = count_pairs acc_var rest in
          let count_after_validation =
            let k_add = fresh_cont "csi_add" in
            let next_acc = fresh_var "csi_count" in
            TLetCont (k_add, [next_acc],
              count_pairs next_acc rest,
              TPrimApp (PAdd, [TVar acc_var; TVar one_v], k_add))
          in
          let is_signed = fresh_var "csi_found" in
          TLetCont (k_eq, [is_present],
            TIf (TVar is_present,
              TLet (is_signed,
                signature_present_lookup sig_list signer_term,
                TIf (TVar is_signed,
                  count_after_validation,
                  TError "Signature not found")),
              continue_without_count),
            TPrimApp (PEq, [TVar present_var; TVar one_v], k_eq)))
  in

  extract_txinfo_field_cached ctx txinfo_var
    Cabol_common.Plutus_v3.TxInfo.signatories sig_data
    (bind_primop PUnListData [TVar sig_data] sig_list
      (TLet (one_v, mk_value (VInt 1),
        TLet (initial_count, mk_value (VInt 0),
          count_pairs initial_count pairs))))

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

let txinfo_occurs_bound linkage_records idx =
  let rec scan_entries entries =
    match entries with
    | [] -> None
    | entry :: rest ->
        (match entry.node with
         | DataDescription desc ->
             let here =
               match desc.field_index, desc.occurs with
               | Some field_idx, Some (count, _) when field_idx = idx ->
                   Some count
               | _ -> scan_entries desc.subordinates
             in
             (match here with Some _ -> here | None -> scan_entries rest)
         | ConditionName _ -> scan_entries rest)
  in
  let rec scan_records = function
    | [] -> None
    | (_, _, entries) :: rest ->
        (match scan_entries entries with
         | Some _ as found -> found
         | None -> scan_records rest)
  in
  scan_records linkage_records

let linkage_occurs_bound_by_name linkage_records names =
  let normalized =
    List.map String.uppercase_ascii names
  in
  let same name =
    let upper = String.uppercase_ascii name in
    List.exists
      (fun expected ->
         upper = expected || String.ends_with ~suffix:("-" ^ expected) upper)
      normalized
  in
  let rec scan_entries entries =
    match entries with
    | [] -> None
    | entry :: rest ->
        (match entry.node with
         | DataDescription desc ->
             let here =
               if same desc.name then
                 match desc.occurs with
                 | Some (count, _) -> Some count
                 | None -> None
               else
                 scan_entries desc.subordinates
             in
             (match here with Some _ -> here | None -> scan_entries rest)
         | ConditionName _ -> scan_entries rest)
  in
  let rec scan_records = function
    | [] -> None
    | (_, _, entries) :: rest ->
        (match scan_entries entries with
         | Some _ as found -> found
         | None -> scan_records rest)
  in
  scan_records linkage_records

let output_value_map_bounds linkage_records =
  match
    ( linkage_occurs_bound_by_name linkage_records
        [ "OUTPUT-VALUE-POLICIES"; "OUTPUT-ASSET-POLICIES" ],
      linkage_occurs_bound_by_name linkage_records
        [ "OUTPUT-VALUE-TOKENS"; "OUTPUT-ASSET-TOKENS" ] )
  with
  | Some policy_limit, Some token_limit ->
      Some (policy_limit, token_limit)
  | _ -> None

let input_value_map_bounds linkage_records =
  match
    ( linkage_occurs_bound_by_name linkage_records
        [ "INPUT-VALUE-POLICIES"; "INPUT-ASSET-POLICIES" ],
      linkage_occurs_bound_by_name linkage_records
        [ "INPUT-VALUE-TOKENS"; "INPUT-ASSET-TOKENS" ] )
  with
  | Some policy_limit, Some token_limit ->
      Some (policy_limit, token_limit)
  | _ -> None

let mint_value_map_bounds linkage_records =
  match
    ( linkage_occurs_bound_by_name linkage_records
        [
          "MINT-VALUE-POLICIES";
          "MINT-ASSET-POLICIES";
          "MINTED-VALUE-POLICIES";
          "MINTED-ASSET-POLICIES";
        ],
      linkage_occurs_bound_by_name linkage_records
        [
          "MINT-VALUE-TOKENS";
          "MINT-ASSET-TOKENS";
          "MINTED-VALUE-TOKENS";
          "MINTED-ASSET-TOKENS";
        ] )
  with
  | Some policy_limit, Some token_limit ->
      Some (policy_limit, token_limit)
  | _ -> None

let txinfo_field_caches_for_linkage_records linkage_records =
  let add_field idx acc =
    if List.exists (fun cache -> cache.txinfo_field_index = idx) acc then
      acc
    else
      {
        txinfo_field_index = idx;
        txinfo_field_data_var = txinfo_field_data_cache_var idx;
      } :: acc
  in
  let rec scan_entries acc entries =
    List.fold_left
      (fun acc entry ->
         match entry.node with
         | DataDescription desc ->
             let acc =
               match desc.field_index, desc.occurs with
               | Some idx, Some (count, _)
                   when txinfo_field_is_cache_candidate idx count ->
                   add_field idx acc
               | _ -> acc
             in
             scan_entries acc desc.subordinates
         | ConditionName _ -> acc)
      acc entries
  in
  let fields =
    List.fold_left
      (fun acc (_, _, entries) -> scan_entries acc entries)
      [] linkage_records
  in
  List.rev fields

let txinfo_list_caches_for_field_caches field_caches =
  field_caches
  |> List.filter_map (fun cache ->
       if txinfo_field_is_list_cache_candidate cache.txinfo_field_index then
         Some
           {
             txinfo_list_field_index = cache.txinfo_field_index;
             txinfo_list_var =
               txinfo_field_list_cache_var cache.txinfo_field_index;
           }
       else
         None)

(** The exact LINKAGE declaration [Field_resolver.find_field_hierarchical]
    selects for a resolution result: the record whose parameter is
    [result.param_name], then the first matching name at each step of
    [result.field_path] — the same first-match order [find_field_path]
    resolves bare names in, so this is the declaration the access term
    built from that resolution reads. [None] when the path no longer
    resolves; callers keep the legacy fallback then. *)
let find_selected_declaration linkage_records linkage_param_names result =
  let same a b =
    String.uppercase_ascii a = String.uppercase_ascii b
  in
  let rec find_record records params =
    match (records, params) with
    | (_, _, entries) :: rest_records, param_name :: rest_params ->
        if same param_name result.Field_resolver.param_name then Some entries
        else find_record rest_records rest_params
    | _ -> None
  in
  let rec walk entries path =
    match path with
    | [] -> None
    | step :: rest -> (
        let found =
          List.find_opt
            (fun (entry : data_entry node) ->
              match entry.node with
              | DataDescription d -> same d.name step
              | ConditionName _ -> false)
            entries
        in
        match found with
        | None -> None
        | Some entry -> (
            match entry.node with
            | DataDescription d ->
                if rest = [] then Some d else walk d.subordinates rest
            | ConditionName _ -> None))
  in
  match find_record linkage_records linkage_param_names with
  | None -> None
  | Some entries -> walk entries result.Field_resolver.field_path

(** True when the declaration the hierarchical resolution selected for
    [target] itself carries OCCURS (static or DYNAMIC). A later
    same-name OCCURS item must not activate navigation of an earlier
    non-OCCURS item: only the selected declaration's OCCURS property
    counts, so the earlier item keeps the legacy fallback. *)
let selected_declaration_has_occurs linkage_records linkage_param_names
    result =
  match find_selected_declaration linkage_records linkage_param_names result
  with
  | Some d -> d.occurs <> None || d.occurs_dynamic
  | None -> false

(** Bind a term that evaluates to the actual UPLC list iterated by
    an INSPECT / LENGTH-OF / CONTAINS on [target]. When [target] is a
    FIELD-INDEX subordinate (e.g. SCR-INPUTS over txInfo.inputs),
    extract the field's Data and UnListData before iterating. When
    [target] is a positional LINKAGE OCCURS child (e.g. the TX-INFO
    SIGNATORY list declared without FIELD-INDEX — LD-C3 bans
    FIELD-INDEX inside ordered tagged groups), navigate to the
    field's Data through the same hierarchical resolution every
    other identifier read uses, then UnListData it — but only when
    the exact declaration that resolution selects (parameter and
    full path) itself carries OCCURS. A later same-name OCCURS item
    never activates this branch for an earlier non-OCCURS item;
    that name keeps the legacy route below. For an ordinary
    identifier already a list in scope, emit its var reference. The
    continuation [k] receives the list-var name. *)
let with_iter_list ctx target k =
  match find_field_index ctx.linkage_records target with
  | Some idx ->
      let txinfo = find_txinfo_var ctx in
      let field_data = fresh_var "fld" in
      let list_var = fresh_var "fld_list" in
      with_txinfo_list_field ctx txinfo idx field_data list_var (k list_var)
  | None -> (
      let hierarchical =
        match
          Field_resolver.find_field_hierarchical ctx.linkage_records
            ctx.linkage_param_names target
        with
        | Some result when result.Field_resolver.field_path <> []
            && selected_declaration_has_occurs ctx.linkage_records
                 ctx.linkage_param_names result ->
            Some (Field_resolver.build_field_access_from_result result)
        | Some _ | None -> None
      in
      match hierarchical with
      | Some access ->
          let field_data = fresh_var "lfld" in
          let list_var = fresh_var "lfld_list" in
          TLet (field_data, access,
            bind_primop PUnListData [TVar field_data] list_var (k list_var))
      | None ->
          k (lookup_var ctx target))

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
(* Raw-term [{V3_cps_rt_core.ops}] for the legacy transformer.  The
    pair-lookup walker's historical continuation names ([k_fst]/[k_eq]
    in particular) are pre-allocated by [bind_pair_lookup] and routed
    here, so the shared kernel reproduces the exact legacy tree. *)
let legacy_lookup_ops ~is_empty ~head_p ~tail_p ~k_null ~k_head ~k_fst
    ~k_eq ~k_tail : V3_cps_rt_core.ops =
  {
    prim_bind =
      (fun op args result_var body ->
        match op with
        | PFstPair ->
            TLetCont
              (k_fst, [ result_var ], body result_var, TPrimApp (op, args, k_fst))
        | PEqualsData ->
            TLetCont
              (k_eq, [ result_var ], body result_var, TPrimApp (op, args, k_eq))
        | _ -> bind_primop op args result_var (body result_var));
    if_ = (fun c t e -> TIf (c, t, e));
    var = (fun v -> TVar v);
    var_raw = (fun v -> TVar v);
    app = (fun f args -> TApp (f, args));
    int_term;
    dispatch =
      (fun ~lst ~empty ~step ->
        TLetCont
          ( k_null,
            [ is_empty ],
            TIf
              ( TVar is_empty,
                empty (),
                TLetCont
                  ( k_head,
                    [ head_p ],
                    step head_p tail_p (fun t ->
                        TLetCont
                          ( k_tail,
                            [ tail_p ],
                            t,
                            TPrimApp (PTailList, [ TVar lst ], k_tail) )),
                    TPrimApp (PHeadList, [ TVar lst ], k_head) ) ),
            TPrimApp (PNullList, [ TVar lst ], k_null) ));
    fix_let =
      (fun ~self ~params ~body ~fn ~rest ->
        let lam v b = TApp (TValue (VBuiltin "lambda"), [ TVar v; b ]) in
        let rec wrap vs b =
          match vs with [] -> b | v :: r -> lam v (wrap r b)
        in
        TLet
          ( fn,
            TApp (TValue (VBuiltin "fix"), [ wrap (self :: params) body ]),
            rest fn ));
  }

(** Raw-term [{V3_cps_rt_core.ops}] with the default [bind_primop]
    binder (fresh continuation per bind), for the asset-quantity and
    interval combinators. *)
let legacy_rt_ops : V3_cps_rt_core.ops =
  {
    prim_bind =
      (fun op args result_var body ->
        bind_primop op args result_var (body result_var));
    if_ = (fun c t e -> TIf (c, t, e));
    var = (fun v -> TVar v);
    var_raw = (fun v -> TVar v);
    app = (fun f args -> TApp (f, args));
    int_term;
    dispatch =
      (fun ~lst:_ ~empty:_ ~step:_ ->
        failwith "legacy_rt_ops: dispatch unused (lookup owns its ops)");
    fix_let =
      (fun ~self:_ ~params:_ ~body:_ ~fn:_ ~rest:_ ->
        failwith "legacy_rt_ops: fix_let unused (lookup owns its ops)");
  }

let bind_pair_lookup pairs_var key_term match_var body_found body_default =
  let lookup_fn = fresh_var "lookup_fn" in
  (* DEF-B-09: freshen the fix-combinator self binder. *)
  let self = fresh_var "lookup_self" in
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
  let ops =
    legacy_lookup_ops ~is_empty ~head_p ~tail_p ~k_null ~k_head ~k_fst ~k_eq
      ~k_tail
  in
  let names : V3_cps_rt_core.lookup_names =
    {
      fn = (fun () -> lookup_fn);
      selfv = (fun () -> self);
      lst = (fun () -> lst);
      head_key = (fun () -> head_key);
      matched = (fun () -> matched);
    }
  in
  V3_cps_rt_core.lookup_map ops names
    ~found_var:(fun () -> match_var)
    ~pairs:pairs_var ~key:key_term
    (fun _ -> body_found)
    (fun () -> body_default)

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
  (* Historical schedule: the inner walker is built before the outer
     one (its fresh names come first).  Pre-build it via the shared
     kernel's inner level, then run the shared two-level combinator
     with a constant [inner_lookup]. *)
  let lookup pairs key found_var on_found on_absent =
    bind_pair_lookup pairs key (found_var ()) (on_found (found_var ()))
      (on_absent ())
  in
  let inner_walker =
    V3_cps_rt_core.asset_qty_inner legacy_rt_ops
      ~lookup
      ~pairs:inner_pairs
      ~name:name_data_term
      ~found_var:(fun () -> amount_data)
      ~amount:(fun () -> amount)
      ~yield:(fun a -> TVar a)
      ~yield_zero:zero_term
  in
  let outer_walker =
    V3_cps_rt_core.asset_qty legacy_rt_ops
      ~lookup
      ~outer_pairs
      ~policy:policy_data_term
      ~name:name_data_term
      ~bind_inner:(fun inner_data k ->
        bind_primop PUnMapData [ TVar inner_data ] inner_pairs
          (k inner_pairs))
      ~inner_lookup:(fun _ -> inner_walker)
      ~outer_found:(fun () -> inner_map_d)
      ~yield_zero:zero_term
  in
  TLet (outer_pairs, outer_pairs_term, outer_walker)

let bounded_value_of_asset_lookup
    ~policy_data_term ~name_data_term ~policy_limit ~token_limit
    outer_pairs_term =
  let outer_pairs = fresh_var "voab_outer_p" in
  let zero_term = TValue (Cps_ast.VInt 0) in

  let rec scan_tokens current_list remaining =
    if remaining <= 0 then zero_term
    else
      let is_empty = fresh_var "voab_tok_empty" in
      let head_p = fresh_var "voab_tok_head" in
      let token_key = fresh_var "voab_tok_key" in
      let matched = fresh_var "voab_tok_match" in
      let amount_data = fresh_var "voab_tok_amount_d" in
      let amount = fresh_var "voab_tok_amount" in
      let tail_p = fresh_var "voab_tok_tail" in
      let k_null = fresh_cont "voab_tok_null" in
      let k_head = fresh_cont "voab_tok_head" in
      let k_fst = fresh_cont "voab_tok_fst" in
      let k_eq = fresh_cont "voab_tok_eq" in
      let read_amount =
        bind_primop PSndPair [TVar head_p] amount_data
          (bind_primop PUnIData [TVar amount_data] amount (TVar amount))
      in
      let continue_tail =
        if remaining = 1 then
          zero_term
        else
          let k_tail = fresh_cont "voab_tok_tail" in
          TLetCont (k_tail, [tail_p],
            scan_tokens tail_p (remaining - 1),
            TPrimApp (PTailList, [TVar current_list], k_tail))
      in
      let inspect_head =
        TLetCont (k_head, [head_p],
          TLetCont (k_fst, [token_key],
            TLetCont (k_eq, [matched],
              TIf (TVar matched, read_amount, continue_tail),
              TPrimApp (PEqualsData,
                [TVar token_key; name_data_term], k_eq)),
            TPrimApp (PFstPair, [TVar head_p], k_fst)),
          TPrimApp (PHeadList, [TVar current_list], k_head))
      in
      TLetCont (k_null, [is_empty],
        TIf (TVar is_empty, zero_term, inspect_head),
        TPrimApp (PNullList, [TVar current_list], k_null))
  in

  let rec scan_policies current_list remaining =
    if remaining <= 0 then zero_term
    else
      let is_empty = fresh_var "voab_pol_empty" in
      let head_p = fresh_var "voab_pol_head" in
      let policy_key = fresh_var "voab_pol_key" in
      let matched = fresh_var "voab_pol_match" in
      let inner_map_d = fresh_var "voab_inner_m" in
      let inner_pairs = fresh_var "voab_inner_p" in
      let tail_p = fresh_var "voab_pol_tail" in
      let k_null = fresh_cont "voab_pol_null" in
      let k_head = fresh_cont "voab_pol_head" in
      let k_fst = fresh_cont "voab_pol_fst" in
      let k_eq = fresh_cont "voab_pol_eq" in
      let read_tokens =
        bind_primop PSndPair [TVar head_p] inner_map_d
          (bind_primop PUnMapData [TVar inner_map_d] inner_pairs
            (scan_tokens inner_pairs token_limit))
      in
      let continue_tail =
        if remaining = 1 then
          zero_term
        else
          let k_tail = fresh_cont "voab_pol_tail" in
          TLetCont (k_tail, [tail_p],
            scan_policies tail_p (remaining - 1),
            TPrimApp (PTailList, [TVar current_list], k_tail))
      in
      let inspect_head =
        TLetCont (k_head, [head_p],
          TLetCont (k_fst, [policy_key],
            TLetCont (k_eq, [matched],
              TIf (TVar matched, read_tokens, continue_tail),
              TPrimApp (PEqualsData,
                [TVar policy_key; policy_data_term], k_eq)),
            TPrimApp (PFstPair, [TVar head_p], k_fst)),
          TPrimApp (PHeadList, [TVar current_list], k_head))
      in
      TLetCont (k_null, [is_empty],
        TIf (TVar is_empty, zero_term, inspect_head),
        TPrimApp (PNullList, [TVar current_list], k_null))
  in

  TLet (outer_pairs, outer_pairs_term,
    scan_policies outer_pairs policy_limit)

let bounded_asset_lookup_key ~policy_data_term ~name_data_term
    ~policy_limit ~token_limit =
  match policy_data_term, name_data_term with
  | TVar policy_var, TVar name_var ->
      Some (policy_var, name_var, policy_limit, token_limit)
  | _ -> None

let cached_bounded_asset_lookup_fn ctx
    ~policy_data_term ~name_data_term ~policy_limit ~token_limit =
  match
    bounded_asset_lookup_key
      ~policy_data_term ~name_data_term ~policy_limit ~token_limit
  with
  | None -> None
  | Some (policy_var, name_var, policy_limit, token_limit) ->
      List.find_opt
        (fun cache ->
           cache.bounded_asset_policy_var = policy_var
           && cache.bounded_asset_name_var = name_var
           && cache.bounded_asset_policy_limit = policy_limit
           && cache.bounded_asset_token_limit = token_limit)
        ctx.bounded_asset_lookup_fn_caches

let bounded_value_of_asset_lookup_lambda
    ~policy_data_term ~name_data_term ~policy_limit ~token_limit =
  let pairs_var = fresh_var "voab_lookup_pairs" in
  TApp (TValue (VBuiltin "lambda"),
    [
      TVar pairs_var;
      bounded_value_of_asset_lookup
        ~policy_data_term
        ~name_data_term
        ~policy_limit
        ~token_limit
        (TVar pairs_var);
    ])

let bounded_or_cached_value_of_asset_lookup ctx
    ~policy_data_term ~name_data_term ~policy_limit ~token_limit
    outer_pairs_term =
  match
    cached_bounded_asset_lookup_fn ctx
      ~policy_data_term ~name_data_term ~policy_limit ~token_limit
  with
  | Some cache ->
      TApp (TVar cache.bounded_asset_lookup_fn_var, [ outer_pairs_term ])
  | None ->
      bounded_value_of_asset_lookup
        ~policy_data_term
        ~name_data_term
        ~policy_limit
        ~token_limit
        outer_pairs_term

(** Specialized ADA lookup for ledger-normalized Value maps. In valid
    ledger values, the empty currency-symbol entry (when present) is the
    first outer map key, and the empty token-name entry is the first inner
    key. Missing or non-ADA-first maps totalize to 0, matching the generic
    asset lookup's absent-key behavior without emitting recursive map
    walkers. *)
let lovelace_of_value_pairs_lookup ~ada_data_term outer_pairs_term =
  let outer_pairs = fresh_var "lov_outer_p" in
  let outer_empty = fresh_var "lov_outer_empty" in
  let outer_head = fresh_var "lov_outer_head" in
  let policy_key = fresh_var "lov_policy_key" in
  let policy_eq = fresh_var "lov_policy_eq" in
  let inner_map_d = fresh_var "lov_inner_m" in
  let inner_pairs = fresh_var "lov_inner_p" in
  let inner_empty = fresh_var "lov_inner_empty" in
  let inner_head = fresh_var "lov_inner_head" in
  let name_key = fresh_var "lov_name_key" in
  let name_eq = fresh_var "lov_name_eq" in
  let amount_data = fresh_var "lov_amount_d" in
  let amount = fresh_var "lov_amount" in

  let k_outer_empty = fresh_cont "lov_outer_emptyk" in
  let k_policy = fresh_cont "lov_policyk" in
  let k_inner_empty = fresh_cont "lov_inner_emptyk" in
  let k_name = fresh_cont "lov_namek" in
  let zero_term = TValue (Cps_ast.VInt 0) in

  let read_amount =
    bind_primop PSndPair [TVar inner_head] amount_data
      (bind_primop PUnIData [TVar amount_data] amount (TVar amount))
  in
  let inspect_inner =
    bind_primop PHeadList [TVar inner_pairs] inner_head
      (bind_primop PFstPair [TVar inner_head] name_key
        (TLetCont (k_name, [name_eq],
          TIf (TVar name_eq, read_amount, zero_term),
          TPrimApp (PEqualsData,
            [TVar name_key; ada_data_term], k_name))))
  in
  let read_inner =
    bind_primop PSndPair [TVar outer_head] inner_map_d
      (bind_primop PUnMapData [TVar inner_map_d] inner_pairs
        (TLetCont (k_inner_empty, [inner_empty],
          TIf (TVar inner_empty, zero_term, inspect_inner),
          TPrimApp (PNullList, [TVar inner_pairs], k_inner_empty))))
  in
  let inspect_outer =
    bind_primop PHeadList [TVar outer_pairs] outer_head
      (bind_primop PFstPair [TVar outer_head] policy_key
        (TLetCont (k_policy, [policy_eq],
          TIf (TVar policy_eq, read_inner, zero_term),
          TPrimApp (PEqualsData,
            [TVar policy_key; ada_data_term], k_policy))))
  in
  TLet (outer_pairs, outer_pairs_term,
    TLetCont (k_outer_empty, [outer_empty],
      TIf (TVar outer_empty, zero_term, inspect_outer),
      TPrimApp (PNullList, [TVar outer_pairs], k_outer_empty)))

(** Open-code [outputs[N]] field-list extraction. *)
let outputs_txout_fields_uncached ctx n =
  let txinfo = find_txinfo_var ctx in
  let outputs_data = fresh_var "voa_outs_d" in
  let outputs_list = fresh_var "voa_outs_l" in
  let output_data = fresh_var "voa_out" in
  let out_fields = fresh_var "voa_out_fields" in
  with_txinfo_list_field ctx txinfo
    Cabol_common.Plutus_v3.TxInfo.outputs outputs_data outputs_list
    (access_field_at outputs_list n output_data
      (unpack_constr_fields output_data out_fields (TVar out_fields)))

let outputs_txout_fields ctx n =
  match cached_indexed_txout_fields ctx
          Cabol_common.Plutus_v3.TxInfo.outputs n
  with
  | Some cache -> TVar cache.txout_fields_var
  | None -> outputs_txout_fields_uncached ctx n

(** Open-code the [outputs[N].value]-as-pair-list extraction so a
    value-lookup helper can be parameterised over the value
    source. [body_fn] receives a term that evaluates to the
    outer pair list (post-UnMapData). *)
let outputs_value_pair_list_uncached ctx n =
  let out_fields     = fresh_var "voa_out_fields" in
  let out_value_data = fresh_var "voa_out_value" in
  let unmap_result   = fresh_var "voa_outer_unmap" in
  TLet (out_fields, outputs_txout_fields ctx n,
    access_field_at out_fields
      Cabol_common.Plutus_v3.TxOut.value out_value_data (
        bind_primop PUnMapData [TVar out_value_data]
          unmap_result (TVar unmap_result)))

let outputs_value_pair_list ctx n =
  match cached_indexed_value_pair_list ctx
          Cabol_common.Plutus_v3.TxInfo.outputs n
  with
  | Some cache -> TVar cache.value_pair_list_var
  | None -> outputs_value_pair_list_uncached ctx n

let output_lovelace_value_at_index_lookup ctx n =
  let ada_data = fresh_var "voa_lov_ada_data" in
  with_ada_data ctx ada_data
    (lovelace_of_value_pairs_lookup
      ~ada_data_term:(TVar ada_data)
      (outputs_value_pair_list ctx n))

let output_asset_value_at_index_lookup ctx n
    ~policy_data_term ~name_data_term =
  let value_pairs = outputs_value_pair_list ctx n in
  match output_value_map_bounds ctx.linkage_records with
  | Some (policy_limit, token_limit) ->
      bounded_or_cached_value_of_asset_lookup ctx
        ~policy_data_term
        ~name_data_term
        ~policy_limit
        ~token_limit
        value_pairs
  | None ->
      value_of_asset_lookup
        ~policy_data_term
        ~name_data_term
        value_pairs

(** Open-code [txInfo.inputs[N].resolved] field-list extraction. *)
let inputs_txout_fields_uncached ctx n =
  let txinfo = find_txinfo_var ctx in
  let inputs_data = fresh_var "via_ins_d" in
  let inputs_list = fresh_var "via_ins_l" in
  let input_data = fresh_var "via_in" in
  let input_fields = fresh_var "via_in_fields" in
  let resolved_data = fresh_var "via_resolved" in
  let out_fields = fresh_var "via_out_fields" in
  extract_txinfo_field_cached ctx txinfo
    Cabol_common.Plutus_v3.TxInfo.inputs inputs_data (
      bind_primop PUnListData [TVar inputs_data] inputs_list (
        access_field_at inputs_list n input_data (
          unpack_constr_fields input_data input_fields (
            access_field_at input_fields 1 resolved_data (
              unpack_constr_fields resolved_data out_fields (TVar out_fields))))))

let inputs_txout_fields ctx n =
  match cached_indexed_txout_fields ctx
          Cabol_common.Plutus_v3.TxInfo.inputs n
  with
  | Some cache -> TVar cache.txout_fields_var
  | None -> inputs_txout_fields_uncached ctx n

(** Same extraction shape for [txInfo.inputs[N].resolved.value]. *)
let inputs_value_pair_list_uncached ctx n =
  let out_fields = fresh_var "via_out_fields" in
  let value_data = fresh_var "via_value" in
  let unmap_result = fresh_var "via_outer_unmap" in
  TLet (out_fields, inputs_txout_fields ctx n,
    access_field_at out_fields
      Cabol_common.Plutus_v3.TxOut.value value_data (
        bind_primop PUnMapData [TVar value_data]
          unmap_result (TVar unmap_result)))

let inputs_value_pair_list ctx n =
  match cached_indexed_value_pair_list ctx
          Cabol_common.Plutus_v3.TxInfo.inputs n
  with
  | Some cache -> TVar cache.value_pair_list_var
  | None -> inputs_value_pair_list_uncached ctx n

let indexed_value_pair_list_uncached ctx txinfo_field_index n =
  let open Cabol_common.Plutus_v3.TxInfo in
  if txinfo_field_index = outputs then
    outputs_value_pair_list_uncached ctx n
  else if txinfo_field_index = inputs then
    inputs_value_pair_list_uncached ctx n
  else
    TError "unsupported indexed value-pair cache source"

let indexed_txout_fields_uncached ctx txinfo_field_index n =
  let open Cabol_common.Plutus_v3.TxInfo in
  if txinfo_field_index = outputs then
    outputs_txout_fields_uncached ctx n
  else if txinfo_field_index = inputs then
    inputs_txout_fields_uncached ctx n
  else
    TError "unsupported indexed TxOut field cache source"

let input_lovelace_value_at_index_lookup ctx n =
  let ada_data = fresh_var "via_lov_ada_data" in
  with_ada_data ctx ada_data
    (lovelace_of_value_pairs_lookup
      ~ada_data_term:(TVar ada_data)
      (inputs_value_pair_list ctx n))

let input_asset_value_at_index_lookup ctx n
    ~policy_data_term ~name_data_term =
  let value_pairs = inputs_value_pair_list ctx n in
  match input_value_map_bounds ctx.linkage_records with
  | Some (policy_limit, token_limit) ->
      bounded_or_cached_value_of_asset_lookup ctx
        ~policy_data_term
        ~name_data_term
        ~policy_limit
        ~token_limit
        value_pairs
  | None ->
      value_of_asset_lookup
        ~policy_data_term
        ~name_data_term
        value_pairs

(** Same shape for [txInfo.mint], which is already a Map without
    the outputs[N].value navigation. *)
let mint_value_pair_list ctx =
  let txinfo = find_txinfo_var ctx in
  let mint_data    = fresh_var "vom_mint_d" in
  let unmap_result = fresh_var "vom_outer_unmap" in
  extract_txinfo_field_cached ctx txinfo
    Cabol_common.Plutus_v3.TxInfo.mint mint_data (
      bind_primop PUnMapData [TVar mint_data] unmap_result
        (TVar unmap_result))

let mint_asset_value_lookup ctx ~policy_data_term ~name_data_term =
  let value_pairs = mint_value_pair_list ctx in
  match mint_value_map_bounds ctx.linkage_records with
  | Some (policy_limit, token_limit) ->
      bounded_or_cached_value_of_asset_lookup ctx
        ~policy_data_term
        ~name_data_term
        ~policy_limit
        ~token_limit
        value_pairs
  | None ->
      value_of_asset_lookup
        ~policy_data_term
        ~name_data_term
        value_pairs

(** {2 value-paid-to-pubkey lookup}

    Sum the [(policy, name)] amount across every entry in
    [txInfo.outputs] whose address has a [PubKeyCredential]
    matching [pkh_data_term]. Unlike [value_of_asset_lookup] which
    operates on a single output's value Map, this folds over the
    whole output list with an integer accumulator.

    The function is curried at the fix-combinator level: the
    walker takes [(lst, acc)] arguments and recurses with the tail
    and (acc + this_output_contribution). Per-output:
      - If the address's payment credential is Constr 0 (PubKey)
        AND the inner hash equals [pkh_data_term], we [unMapData]
        the value field, run the two-level
        [value_of_asset_lookup] for [(policy, name)], and add the
        amount to [acc].
      - Otherwise the output contributes 0 and [acc] passes
        through.

    Returns a CPS term that evaluates to the final integer sum. *)
let value_paid_to_pubkey_lookup ctx
    ~pkh_data_term ~policy_data_term ~name_data_term =
  let txinfo_var = find_txinfo_var ctx in
  let outputs_d  = fresh_var "vpp_outs_d" in
  let outputs_l  = fresh_var "vpp_outs_l" in
  let walker_fn  = fresh_var "vpp_walker"  in
  let self_var   = fresh_var "vpp_self"    in
  let lst_var    = fresh_var "vpp_lst"     in
  let acc_var    = fresh_var "vpp_acc"     in
  let zero_v     = fresh_var "vpp_zero"    in

  (* Bind the (possibly-complex) input Data terms to fresh
     variables once, so the per-iteration walker references them
     as simple TVar rather than re-evaluating the lift chain
     N output iterations × K policy iterations. *)
  let pkh_var    = fresh_var "vpp_pkh_b"    in
  let policy_var = fresh_var "vpp_policy_b" in
  let name_var   = fresh_var "vpp_name_b"   in
  let pkh_ref    = TVar pkh_var    in
  let policy_ref = TVar policy_var in
  let name_ref   = TVar name_var   in

  (* per-iteration fresh names *)
  let head_out   = fresh_var "vpp_head"    in
  let out_flds   = fresh_var "vpp_oflds"   in
  let addr_d     = fresh_var "vpp_addr"    in
  let addr_flds  = fresh_var "vpp_aflds"   in
  let cred_d     = fresh_var "vpp_cred"    in
  let cred_pair  = fresh_var "vpp_cpair"   in
  let cred_tag   = fresh_var "vpp_ctag"    in
  let cred_flds  = fresh_var "vpp_cflds"   in
  let actual_pkh = fresh_var "vpp_apkh"    in
  let value_d    = fresh_var "vpp_val"     in
  let outer_pairs = fresh_var "vpp_outer"  in
  let amt_var    = fresh_var "vpp_amt"     in
  let new_acc    = fresh_var "vpp_acc1"    in
  let tail_lst   = fresh_var "vpp_tail"    in
  let is_empty   = fresh_var "vpp_empty"   in
  let is_pubkey  = fresh_var "vpp_ispk"    in
  let pkh_match  = fresh_var "vpp_match"   in
  let zero_int   = fresh_var "vpp_pkzero"  in

  let k_empty    = fresh_cont "vpp_empk"   in
  let k_ispk     = fresh_cont "vpp_pkk"    in
  let k_match    = fresh_cont "vpp_mtk"    in
  let k_add      = fresh_cont "vpp_addk"   in

  let recurse_with acc_term =
    bind_primop PTailList [TVar lst_var] tail_lst
      (TApp (TVar self_var, [TVar tail_lst; acc_term]))
  in
  let on_pkh_match =
    access_field_at out_flds 1 value_d
      (bind_primop PUnMapData [TVar value_d] outer_pairs
        (TLet (amt_var,
          value_of_asset_lookup
            ~policy_data_term:policy_ref ~name_data_term:name_ref
            (TVar outer_pairs),
          TLetCont (k_add, [new_acc],
            recurse_with (TVar new_acc),
            TPrimApp (PAdd, [TVar acc_var; TVar amt_var], k_add)))))
  in
  let check_pkh =
    bind_primop PSndPair [TVar cred_pair] cred_flds
      (bind_primop PHeadList [TVar cred_flds] actual_pkh
        (TLetCont (k_match, [pkh_match],
          TIf (TVar pkh_match, on_pkh_match, recurse_with (TVar acc_var)),
          TPrimApp (PEqualsData,
            [TVar actual_pkh; pkh_ref], k_match))))
  in
  let inspect_head =
    bind_primop PHeadList [TVar lst_var] head_out
      (unpack_constr_fields head_out out_flds
        (access_field_at out_flds 0 addr_d
          (unpack_constr_fields addr_d addr_flds
            (access_field_at addr_flds 0 cred_d
              (bind_primop PUnConstrData [TVar cred_d] cred_pair
                (bind_primop PFstPair [TVar cred_pair] cred_tag
                  (TLet (zero_int, mk_value (VInt 0),
                    TLetCont (k_ispk, [is_pubkey],
                      TIf (TVar is_pubkey, check_pkh,
                           recurse_with (TVar acc_var)),
                      TPrimApp (PEq,
                        [TVar cred_tag; TVar zero_int], k_ispk))))))))))
  in
  let walker_body =
    TLetCont (k_empty, [is_empty],
      TIf (TVar is_empty, TVar acc_var, inspect_head),
      TPrimApp (PNullList, [TVar lst_var], k_empty))
  in
  let fix_term =
    TApp (TValue (VBuiltin "fix"), [
      TApp (TValue (VBuiltin "lambda"), [
        TVar self_var;
        TApp (TValue (VBuiltin "lambda"), [
          TVar lst_var;
          TApp (TValue (VBuiltin "lambda"), [
            TVar acc_var;
            walker_body])])])])
  in
  TLet (pkh_var, pkh_data_term,
    TLet (policy_var, policy_data_term,
      TLet (name_var, name_data_term,
        extract_txinfo_field_cached ctx txinfo_var
          Cabol_common.Plutus_v3.TxInfo.outputs outputs_d
          (bind_primop PUnListData [TVar outputs_d] outputs_l
            (TLet (walker_fn, fix_term,
              TLet (zero_v, mk_value (VInt 0),
                TApp (TVar walker_fn,
                  [TVar outputs_l; TVar zero_v]))))))))

(** [value-geq payee expecting] — multi-asset geq of paid value against
    a datum Value (Wave 3e-1, CAP-07/CU-139). [payee] is the pubkey-hash
    Data; [expecting] is the datum's Value Data (Map policy ->
    Map name -> Integer). For every (policy, name, qty) entry of
    [expecting], the outputs whose address carries a PubKeyCredential
    equal to [payee] must hold at least qty of that asset (absent reads
    0 via [value_of_asset_lookup]; lovelace rides the (empty, empty)
    key). Returns 1 iff every entry passes, else 0 — never a bare
    failure on value shapes (a non-Map [expecting] faults [PUnMapData],
    a non-integer quantity faults [PUnIData]: fail-closed, matching the
    source's Data decode). The per-entry output scan reuses the
    [value_paid_to_pubkey_lookup] walker with the entry keys as its key
    terms (bound per iteration outside the shared walk). *)
let value_geq_lookup ctx ~payee_data_term ~expecting_data_term =
  let payee_var   = fresh_var "vg_payee_b"   in
  let exp_var     = fresh_var "vg_exp_d"     in
  let exp_pairs   = fresh_var "vg_exp_p"     in
  let entry_policy_var = fresh_var "vg_pol_b" in
  let entry_name_var   = fresh_var "vg_name_b" in
  let amt_var     = fresh_var "vg_amt"       in
  let qty_var     = fresh_var "vg_qty"       in
  let qty_d       = fresh_var "vg_qty_d"     in
  let name_d      = fresh_var "vg_name_d"    in
  let inner_d     = fresh_var "vg_inner_d"   in
  let inner_pairs = fresh_var "vg_inner_p"   in
  let policy_d    = fresh_var "vg_pol_d"     in
  let head_pair   = fresh_var "vg_head"      in
  let ihead_pair  = fresh_var "vg_ihead"     in
  let tail_lst    = fresh_var "vg_tail"      in
  let itail_lst   = fresh_var "vg_itail"     in
  let is_empty    = fresh_var "vg_empty"     in
  let iis_empty   = fresh_var "vg_iempty"    in
  let geq_ok      = fresh_var "vg_geqok"     in
  let inner_ok    = fresh_var "vg_innerok"   in
  let inner_res   = fresh_var "vg_innerres"  in
  let one_v       = fresh_var "vg_one"       in
  let o_walker    = fresh_var "vg_owalker"   in
  let o_self      = fresh_var "vg_oself"     in
  let o_lst       = fresh_var "vg_olst"      in
  let i_walker    = fresh_var "vg_iwalker"   in
  let i_self      = fresh_var "vg_iself"     in
  let i_lst       = fresh_var "vg_ilst"      in
  let k_empty     = fresh_cont "vg_empk"     in
  let k_iempty    = fresh_cont "vg_iempk"    in
  let k_ge        = fresh_cont "vg_gek"      in
  let k_inner     = fresh_cont "vg_innk"     in
  let paid_sum =
    value_paid_to_pubkey_lookup ctx
      ~pkh_data_term:(TVar payee_var)
      ~policy_data_term:(TVar entry_policy_var)
      ~name_data_term:(TVar entry_name_var)
  in
  (* Inner walk over one policy's (name, qty) entries: 1 when every
     entry's paid sum covers its quantity, else 0. The success value 1
     is bound at each application site (the [zero_v] pattern of the
     count walks); the fix term itself is built once. *)
  let inner_body =
    TLetCont (k_iempty, [iis_empty],
      TIf (TVar iis_empty, TVar one_v,
        bind_primop PHeadList [TVar i_lst] ihead_pair
          (bind_primop PFstPair [TVar ihead_pair] name_d
            (bind_primop PSndPair [TVar ihead_pair] qty_d
              (bind_primop PUnIData [TVar qty_d] qty_var
                (TLet (entry_policy_var, TVar policy_d,
                  TLet (entry_name_var, TVar name_d,
                    TLet (amt_var, paid_sum,
                      TLetCont (k_ge, [geq_ok],
                        TIf (TVar geq_ok,
                          bind_primop PTailList [TVar i_lst] itail_lst
                            (TApp (TVar i_self, [TVar itail_lst])),
                          mk_value (VInt 0)),
                        TPrimApp (PLte, [TVar qty_var; TVar amt_var], k_ge)))))))))),
      TPrimApp (PNullList, [TVar i_lst], k_iempty))
  in
  let inner_fix =
    TApp (TValue (VBuiltin "fix"), [
      TApp (TValue (VBuiltin "lambda"), [
        TVar i_self;
        TApp (TValue (VBuiltin "lambda"), [
          TVar i_lst;
          inner_body])])])
  in
  let outer_body =
    TLetCont (k_empty, [is_empty],
      TIf (TVar is_empty, TVar one_v,
        bind_primop PHeadList [TVar o_lst] head_pair
          (bind_primop PFstPair [TVar head_pair] policy_d
            (bind_primop PSndPair [TVar head_pair] inner_d
              (bind_primop PUnMapData [TVar inner_d] inner_pairs
                (TLet (i_walker, inner_fix,
                  TLet (inner_res,
                    TApp (TVar i_walker, [TVar inner_pairs]),
                    TLetCont (k_inner, [inner_ok],
                      TIf (TVar inner_ok,
                        bind_primop PTailList [TVar o_lst] tail_lst
                          (TApp (TVar o_self, [TVar tail_lst])),
                        mk_value (VInt 0)),
                      TPrimApp (PEq, [TVar inner_res; TVar one_v],
                        k_inner))))))))),
      TPrimApp (PNullList, [TVar o_lst], k_empty))
  in
  let outer_fix =
    TApp (TValue (VBuiltin "fix"), [
      TApp (TValue (VBuiltin "lambda"), [
        TVar o_self;
        TApp (TValue (VBuiltin "lambda"), [
          TVar o_lst;
          outer_body])])])
  in
  TLet (payee_var, payee_data_term,
    TLet (exp_var, expecting_data_term,
      bind_primop PUnMapData [TVar exp_var] exp_pairs
        (TLet (one_v, mk_value (VInt 1),
          TLet (o_walker, outer_fix,
            TApp (TVar o_walker, [TVar exp_pairs]))))))

(** [value-entry-count value] — Wave 3e-1 unlock (CU-130 pValueLength).
    The total number of (policy, token) entries of a Value Data
    (Map policy -> Map name -> Integer): the sum over every policy
    entry of the length of its inner token map. A fix-point walk over
    the outer pair list with a running sum; a non-Map operand (or a
    non-Map inner value) faults [PUnMapData] — fail-closed. *)
let value_entry_count_lookup ~value_data_term =
  let value_var   = fresh_var "vec_val"      in
  let outer_pairs = fresh_var "vec_outer"    in
  let walker_fn   = fresh_var "vec_walker"   in
  let self_var    = fresh_var "vec_self"     in
  let lst_var     = fresh_var "vec_lst"      in
  let acc_var     = fresh_var "vec_acc"      in
  let zero_v      = fresh_var "vec_zero"     in
  let is_empty    = fresh_var "vec_empty"    in
  let head_pair   = fresh_var "vec_head"     in
  let inner_d     = fresh_var "vec_inner_d"  in
  let inner_pairs = fresh_var "vec_inner_p"  in
  let n_var       = fresh_var "vec_n"        in
  let new_acc     = fresh_var "vec_acc1"     in
  let tail_lst    = fresh_var "vec_tail"     in
  let k_empty     = fresh_cont "vec_empk"    in
  let k_add       = fresh_cont "vec_addk"    in
  let walker_body =
    TLetCont (k_empty, [is_empty],
      TIf (TVar is_empty, TVar acc_var,
        bind_primop PHeadList [TVar lst_var] head_pair
          (bind_primop PSndPair [TVar head_pair] inner_d
            (bind_primop PUnMapData [TVar inner_d] inner_pairs
              (bind_primop PListLength [TVar inner_pairs] n_var
                (TLetCont (k_add, [new_acc],
                  bind_primop PTailList [TVar lst_var] tail_lst
                    (TApp (TVar self_var,
                           [TVar tail_lst; TVar new_acc])),
                  TPrimApp (PAdd, [TVar acc_var; TVar n_var], k_add))))))),
      TPrimApp (PNullList, [TVar lst_var], k_empty))
  in
  let fix_term =
    TApp (TValue (VBuiltin "fix"), [
      TApp (TValue (VBuiltin "lambda"), [
        TVar self_var;
        TApp (TValue (VBuiltin "lambda"), [
          TVar lst_var;
          TApp (TValue (VBuiltin "lambda"), [
            TVar acc_var;
            walker_body])])])])
  in
  TLet (value_var, value_data_term,
    bind_primop PUnMapData [TVar value_var] outer_pairs
      (TLet (walker_fn, fix_term,
        TLet (zero_v, mk_value (VInt 0),
          TApp (TVar walker_fn, [TVar outer_pairs; TVar zero_v])))))

(** [?side] names the TxInfo list field the walk reads: the spending
    inputs (field 0, the historical default) or the reference inputs
    (field 1, the R4RI reference-input census probes). The walk shape is
    identical — both fields carry TxInInfo rows whose resolved TxOut is
    field 1 of the row. *)
let bounded_count_inputs_at_script_lookup ?(side = Cabol_common.Plutus_v3.TxInfo.inputs)
    ctx ~hash_data_term limit =
  let txinfo_var = find_txinfo_var ctx in
  let inputs_d = fresh_var "cti_bound_ins_d" in
  let inputs_l = fresh_var "cti_bound_ins_l" in
  let zero_v = fresh_var "cti_bound_zero" in
  let one_v = fresh_var "cti_bound_one" in
  let hash_var = fresh_var "cti_bound_hash_b" in
  let script_cred = fresh_var "cti_bound_script_cred" in

  let rec scan current_list remaining acc_term =
    if remaining <= 0 then acc_term
    else
      let head_in = fresh_var "cti_bound_head" in
      let in_flds = fresh_var "cti_bound_iflds" in
      let txout_d = fresh_var "cti_bound_txout" in
      let to_flds = fresh_var "cti_bound_toflds" in
      let addr_d = fresh_var "cti_bound_addr" in
      let addr_flds = fresh_var "cti_bound_aflds" in
      let cred_d = fresh_var "cti_bound_cred" in
      let new_acc = fresh_var "cti_bound_acc1" in
      let tail_lst = fresh_var "cti_bound_tail" in
      let delta = fresh_var "cti_bound_delta" in
      let is_empty = fresh_var "cti_bound_empty" in
      let cred_eq = fresh_var "cti_bound_credeq" in

      let k_empty = fresh_cont "cti_bound_empk" in
      let k_add = fresh_cont "cti_bound_addk" in

      let after_add =
        if remaining = 1 then
          TVar new_acc
        else
          bind_primop PTailList [TVar current_list] tail_lst
            (scan tail_lst (remaining - 1) (TVar new_acc))
      in
      let continue_after_delta =
        TLetCont (k_add, [new_acc],
          after_add,
          TPrimApp (PAdd, [acc_term; TVar delta], k_add))
      in
      let with_delta delta_term =
        TLet (delta, delta_term, continue_after_delta)
      in
      let check_credential_delta =
        script_credential_equals cred_d script_cred cred_eq
          (TIf (TVar cred_eq, TVar one_v, TVar zero_v))
      in
      let inspect_head_delta =
        bind_primop PHeadList [TVar current_list] head_in
          (unpack_constr_fields head_in in_flds
            (access_field_at in_flds 1 txout_d
              (unpack_constr_fields txout_d to_flds
                (access_field_at to_flds 0 addr_d
                  (unpack_constr_fields addr_d addr_flds
                    (access_field_at addr_flds 0 cred_d
                      check_credential_delta))))))
      in
      let inspect_head =
        with_delta inspect_head_delta
      in
      (* Compute this element's 0/1 delta first, then continue the tail
         scan once. The older shape put the recursive tail scan in both
         match and no-match branches, duplicating bounded-scan code at
         every decision point. *)
      TLetCont (k_empty, [is_empty],
        TIf (TVar is_empty, acc_term, inspect_head),
        TPrimApp (PNullList, [TVar current_list], k_empty))
  in
  with_script_credential ctx ~hash_data_term ~hash_var ~script_cred
    (TLet (one_v, mk_value (VInt 1),
      extract_txinfo_field_cached ctx txinfo_var
        side inputs_d
        (bind_primop PUnListData [TVar inputs_d] inputs_l
          (TLet (zero_v, mk_value (VInt 0),
            scan inputs_l limit (TVar zero_v))))))

let bounded_inputs_at_script_count_is_limit_lookup ctx ~hash_data_term limit =
  let txinfo_var = find_txinfo_var ctx in
  let inputs_d = fresh_var "cti_exact_ins_d" in
  let inputs_l = fresh_var "cti_exact_ins_l" in
  let hash_var = fresh_var "cti_exact_hash_b" in
  let script_cred = fresh_var "cti_exact_script_cred" in

  let rec scan current_list remaining =
    if remaining <= 0 then mk_value (VBool true)
    else
      let head_in = fresh_var "cti_exact_head" in
      let in_flds = fresh_var "cti_exact_iflds" in
      let txout_d = fresh_var "cti_exact_txout" in
      let to_flds = fresh_var "cti_exact_toflds" in
      let addr_d = fresh_var "cti_exact_addr" in
      let addr_flds = fresh_var "cti_exact_aflds" in
      let cred_d = fresh_var "cti_exact_cred" in
      let tail_lst = fresh_var "cti_exact_tail" in
      let matched = fresh_var "cti_exact_match" in
      let is_empty = fresh_var "cti_exact_empty" in
      let cred_eq = fresh_var "cti_exact_credeq" in

      let k_empty = fresh_cont "cti_exact_empk" in

      let continue_tail =
        if remaining = 1 then
          mk_value (VBool true)
        else
          bind_primop PTailList [TVar current_list] tail_lst
            (scan tail_lst (remaining - 1))
      in
      let check_credential_match =
        script_credential_equals cred_d script_cred cred_eq (TVar cred_eq)
      in
      let inspect_head_match =
        bind_primop PHeadList [TVar current_list] head_in
          (unpack_constr_fields head_in in_flds
            (access_field_at in_flds 1 txout_d
              (unpack_constr_fields txout_d to_flds
                (access_field_at to_flds 0 addr_d
                  (unpack_constr_fields addr_d addr_flds
                    (access_field_at addr_flds 0 cred_d
                      check_credential_match))))))
      in
      TLetCont (k_empty, [is_empty],
        TIf (TVar is_empty,
          mk_value (VBool false),
          TLet (matched, inspect_head_match,
            TIf (TVar matched, continue_tail, mk_value (VBool false)))),
        TPrimApp (PNullList, [TVar current_list], k_empty))
  in
  with_script_credential ctx ~hash_data_term ~hash_var ~script_cred
    (extract_txinfo_field_cached ctx txinfo_var
      Cabol_common.Plutus_v3.TxInfo.inputs inputs_d
      (bind_primop PUnListData [TVar inputs_d] inputs_l
        (scan inputs_l limit)))

let input_zero_at_script_exact_one_guard_with_fields ctx ~hash_data_term
    ~fields_var ~success_term ~failure_term =
  let txinfo_var = find_txinfo_var ctx in
  let inputs_d = fresh_var "cti_exact1_ins_d" in
  let inputs_l = fresh_var "cti_exact1_ins_l" in
  let hash_var = fresh_var "cti_exact1_hash_b" in
  let script_cred = fresh_var "cti_exact1_script_cred" in
  let head_in = fresh_var "cti_exact1_head" in
  let in_flds = fresh_var "cti_exact1_iflds" in
  let txout_d = fresh_var "cti_exact1_txout" in
  let addr_d = fresh_var "cti_exact1_addr" in
  let addr_flds = fresh_var "cti_exact1_aflds" in
  let cred_d = fresh_var "cti_exact1_cred" in
  let is_empty = fresh_var "cti_exact1_empty" in
  let cred_eq = fresh_var "cti_exact1_credeq" in
  let k_empty = fresh_cont "cti_exact1_empk" in

  let check_head =
    bind_primop PHeadList [TVar inputs_l] head_in
      (unpack_constr_fields head_in in_flds
        (access_field_at in_flds 1 txout_d
          (unpack_constr_fields txout_d fields_var
            (access_field_at fields_var
               Cabol_common.Plutus_v3.TxOut.address addr_d
              (unpack_constr_fields addr_d addr_flds
                (access_field_at addr_flds 0 cred_d
                  (script_credential_equals cred_d script_cred cred_eq
                    (TIf (TVar cred_eq, success_term, failure_term)))))))))
  in
  with_script_credential ctx ~hash_data_term ~hash_var ~script_cred
    (with_txinfo_list_field ctx txinfo_var
      Cabol_common.Plutus_v3.TxInfo.inputs inputs_d inputs_l
      (TLetCont (k_empty, [is_empty],
        TIf (TVar is_empty, failure_term, check_head),
        TPrimApp (PNullList, [TVar inputs_l], k_empty))))

let bounded_inputs_at_script_count_equals_lookup ctx ~hash_data_term
    ~expected limit =
  if expected = limit then
    bounded_inputs_at_script_count_is_limit_lookup ctx ~hash_data_term limit
  else if expected = 0 then
    let txinfo_var = find_txinfo_var ctx in
    let inputs_d = fresh_var "cti_eq_ins_d" in
    let inputs_l = fresh_var "cti_eq_ins_l" in
    let hash_var = fresh_var "cti_eq_hash_b" in
    let script_cred = fresh_var "cti_eq_script_cred" in

    let rec scan current_list remaining =
      if remaining <= 0 then mk_value (VBool true)
      else
        let head_in = fresh_var "cti_eq_head" in
        let in_flds = fresh_var "cti_eq_iflds" in
        let txout_d = fresh_var "cti_eq_txout" in
        let to_flds = fresh_var "cti_eq_toflds" in
        let addr_d = fresh_var "cti_eq_addr" in
        let addr_flds = fresh_var "cti_eq_aflds" in
        let cred_d = fresh_var "cti_eq_cred" in
        let tail_lst = fresh_var "cti_eq_tail" in
        let matched = fresh_var "cti_eq_match" in
        let is_empty = fresh_var "cti_eq_empty" in
        let cred_eq = fresh_var "cti_eq_credeq" in

        let k_empty = fresh_cont "cti_eq_empk" in

        let continue_tail =
          if remaining = 1 then
            mk_value (VBool true)
          else
            bind_primop PTailList [TVar current_list] tail_lst
              (scan tail_lst (remaining - 1))
        in
        let check_credential_match =
          script_credential_equals cred_d script_cred cred_eq (TVar cred_eq)
        in
        let inspect_head_match =
          bind_primop PHeadList [TVar current_list] head_in
            (unpack_constr_fields head_in in_flds
              (access_field_at in_flds 1 txout_d
                (unpack_constr_fields txout_d to_flds
                  (access_field_at to_flds 0 addr_d
                    (unpack_constr_fields addr_d addr_flds
                      (access_field_at addr_flds 0 cred_d
                        check_credential_match))))))
        in
        TLetCont (k_empty, [is_empty],
          TIf (TVar is_empty,
            mk_value (VBool true),
            TLet (matched, inspect_head_match,
              TIf (TVar matched, mk_value (VBool false), continue_tail))),
          TPrimApp (PNullList, [TVar current_list], k_empty))
    in
    with_script_credential ctx ~hash_data_term ~hash_var ~script_cred
      (extract_txinfo_field_cached ctx txinfo_var
        Cabol_common.Plutus_v3.TxInfo.inputs inputs_d
        (bind_primop PUnListData [TVar inputs_d] inputs_l
          (scan inputs_l limit)))
  else if expected = 1 && limit = 2 then
    let txinfo_var = find_txinfo_var ctx in
    let inputs_d = fresh_var "cti_one2_ins_d" in
    let inputs_l = fresh_var "cti_one2_ins_l" in
    let hash_var = fresh_var "cti_one2_hash_b" in
    let script_cred = fresh_var "cti_one2_script_cred" in
    let first_empty = fresh_var "cti_one2_first_empty" in
    let first_match = fresh_var "cti_one2_first_match" in
    let tail_l = fresh_var "cti_one2_tail" in
    let second_empty = fresh_var "cti_one2_second_empty" in
    let second_match = fresh_var "cti_one2_second_match" in

    let k_first_empty = fresh_cont "cti_one2_first_empk" in
    let k_tail = fresh_cont "cti_one2_tailk" in
    let k_second_empty = fresh_cont "cti_one2_second_empk" in

    let head_matches current_list =
      let head_in = fresh_var "cti_one2_head" in
      let in_flds = fresh_var "cti_one2_iflds" in
      let txout_d = fresh_var "cti_one2_txout" in
      let to_flds = fresh_var "cti_one2_toflds" in
      let addr_d = fresh_var "cti_one2_addr" in
      let addr_flds = fresh_var "cti_one2_aflds" in
      let cred_d = fresh_var "cti_one2_cred" in
      let cred_eq = fresh_var "cti_one2_credeq" in

      let check_credential_match =
        script_credential_equals cred_d script_cred cred_eq (TVar cred_eq)
      in
      bind_primop PHeadList [TVar current_list] head_in
        (unpack_constr_fields head_in in_flds
          (access_field_at in_flds 1 txout_d
            (unpack_constr_fields txout_d to_flds
              (access_field_at to_flds 0 addr_d
                (unpack_constr_fields addr_d addr_flds
                  (access_field_at addr_flds 0 cred_d
                    check_credential_match))))))
    in
    let exactly_one =
      TLet (first_match, head_matches inputs_l,
        TLetCont (k_tail, [tail_l],
          TLetCont (k_second_empty, [second_empty],
            TIf (TVar second_empty,
              TVar first_match,
              TLet (second_match, head_matches tail_l,
                TIf (TVar first_match,
                  TIf (TVar second_match,
                    mk_value (VBool false),
                    mk_value (VBool true)),
                  TVar second_match))),
            TPrimApp (PNullList, [TVar tail_l], k_second_empty)),
          TPrimApp (PTailList, [TVar inputs_l], k_tail)))
    in
    with_script_credential ctx ~hash_data_term ~hash_var ~script_cred
      (extract_txinfo_field_cached ctx txinfo_var
        Cabol_common.Plutus_v3.TxInfo.inputs inputs_d
        (bind_primop PUnListData [TVar inputs_d] inputs_l
          (TLetCont (k_first_empty, [first_empty],
            TIf (TVar first_empty, mk_value (VBool false), exactly_one),
            TPrimApp (PNullList, [TVar inputs_l], k_first_empty)))))
  else
    let count = fresh_var "cti_eq_count" in
    let expected_var = fresh_var "cti_eq_expected" in
    let is_equal = fresh_var "cti_eq_is_equal" in
    let k_eq = fresh_cont "cti_eq_cmp" in
    TLet (count,
      bounded_count_inputs_at_script_lookup ctx ~hash_data_term limit,
      TLet (expected_var, mk_value (VInt expected),
        TLetCont (k_eq, [is_equal],
            TVar is_equal,
            TPrimApp (PEq, [TVar count; TVar expected_var], k_eq))))

let bounded_two_inputs_at_script_count_one_status_lookup ctx
    ~first_hash_data_term ~second_hash_data_term =
  let txinfo_var = find_txinfo_var ctx in
  let inputs_d = fresh_var "cti_two_one_ins_d" in
  let inputs_l = fresh_var "cti_two_one_ins_l" in
  let first_hash_var = fresh_var "cti_two_one_first_hash_b" in
  let second_hash_var = fresh_var "cti_two_one_second_hash_b" in
  let first_script_cred = fresh_var "cti_two_one_first_script_cred" in
  let second_script_cred = fresh_var "cti_two_one_second_script_cred" in
  let first_empty = fresh_var "cti_two_one_first_empty" in
  let tail_l = fresh_var "cti_two_one_tail" in
  let second_empty = fresh_var "cti_two_one_second_empty" in

  let k_first_empty = fresh_cont "cti_two_one_first_empk" in
  let k_tail = fresh_cont "cti_two_one_tailk" in
  let k_second_empty = fresh_cont "cti_two_one_second_empk" in

  let success = mk_value (VInt 0) in
  let first_failure = mk_value (VInt 1) in
  let second_failure = mk_value (VInt 2) in

  let exact_one first_match second_match =
    TIf (first_match,
      TIf (second_match, mk_value (VBool false), mk_value (VBool true)),
      second_match)
  in
  let finish first_ok second_ok =
    TIf (first_ok, TIf (second_ok, success, second_failure), first_failure)
  in
  let finish_single first_match second_match =
    finish first_match second_match
  in
  let finish_pair first_a second_a first_b second_b =
    finish
      (exact_one first_a first_b)
      (exact_one second_a second_b)
  in
  let inspect_head current_list continue =
    let head_in = fresh_var "cti_two_one_head" in
    let in_flds = fresh_var "cti_two_one_iflds" in
    let txout_d = fresh_var "cti_two_one_txout" in
    let to_flds = fresh_var "cti_two_one_toflds" in
    let addr_d = fresh_var "cti_two_one_addr" in
    let addr_flds = fresh_var "cti_two_one_aflds" in
    let cred_d = fresh_var "cti_two_one_cred" in
    let first_eq = fresh_var "cti_two_one_first_eq" in
    let second_eq = fresh_var "cti_two_one_second_eq" in

    bind_primop PHeadList [TVar current_list] head_in
      (unpack_constr_fields head_in in_flds
        (access_field_at in_flds 1 txout_d
          (unpack_constr_fields txout_d to_flds
            (access_field_at to_flds 0 addr_d
              (unpack_constr_fields addr_d addr_flds
                (access_field_at addr_flds 0 cred_d
                  (script_credential_equals cred_d first_script_cred first_eq
                    (script_credential_equals cred_d second_script_cred second_eq
                      (continue (TVar first_eq) (TVar second_eq))))))))))
  in
  let inspect_second first_a second_a =
    TLetCont (k_second_empty, [second_empty],
      TIf (TVar second_empty,
        finish_single first_a second_a,
        inspect_head tail_l (fun first_b second_b ->
          finish_pair first_a second_a first_b second_b)),
      TPrimApp (PNullList, [TVar tail_l], k_second_empty))
  in
  let inspect_first =
    inspect_head inputs_l (fun first_a second_a ->
      TLetCont (k_tail, [tail_l],
        inspect_second first_a second_a,
        TPrimApp (PTailList, [TVar inputs_l], k_tail)))
  in
  with_script_credential ctx ~hash_data_term:first_hash_data_term
    ~hash_var:first_hash_var ~script_cred:first_script_cred
    (with_script_credential ctx ~hash_data_term:second_hash_data_term
       ~hash_var:second_hash_var ~script_cred:second_script_cred
       (extract_txinfo_field_cached ctx txinfo_var
          Cabol_common.Plutus_v3.TxInfo.inputs inputs_d
          (bind_primop PUnListData [ TVar inputs_d ] inputs_l
             (TLetCont
                ( k_first_empty,
                  [ first_empty ],
                  TIf (TVar first_empty, first_failure, inspect_first),
                  TPrimApp
                    (PNullList, [ TVar inputs_l ], k_first_empty) )))))

(** Combined status for a common CTF-shaped bounded input guard
    sequence:

    {[
      count-tx-inputs-at-script(first_hash) == 1
      count-tx-inputs-at-script(second_hash) == 1
      sum-input-value-at-script(value_hash, policy, name) == expected
    ]}

    The caller may still place other guards between the count rejects and
    the value reject. Return 0 when all three checks pass, 1 for the first
    count failure, 2 for the second count failure, and 3 for the value
    failure after both count checks pass. *)
let bounded_two_inputs_at_script_count_one_value_status_lookup ctx
    ~first_hash_data_term ~second_hash_data_term ~value_for_first
    ~policy_data_term ~name_data_term ~expected =
  let txinfo_var = find_txinfo_var ctx in
  let value_bounds = input_value_map_bounds ctx.linkage_records in
  let inputs_d = fresh_var "cti_two_value_ins_d" in
  let inputs_l = fresh_var "cti_two_value_ins_l" in
  let first_hash_var = fresh_var "cti_two_value_first_hash_b" in
  let second_hash_var = fresh_var "cti_two_value_second_hash_b" in
  let first_script_cred = fresh_var "cti_two_value_first_script_cred" in
  let second_script_cred = fresh_var "cti_two_value_second_script_cred" in
  let policy_var = fresh_var "cti_two_value_policy_b" in
  let name_var = fresh_var "cti_two_value_name_b" in
  let expected_var = fresh_var "cti_two_value_expected" in
  let first_empty = fresh_var "cti_two_value_first_empty" in
  let tail_l = fresh_var "cti_two_value_tail" in
  let second_empty = fresh_var "cti_two_value_second_empty" in

  let k_first_empty = fresh_cont "cti_two_value_first_empk" in
  let k_tail = fresh_cont "cti_two_value_tailk" in
  let k_second_empty = fresh_cont "cti_two_value_second_empk" in

  let success = mk_value (VInt 0) in
  let first_failure = mk_value (VInt 1) in
  let second_failure = mk_value (VInt 2) in
  let value_failure = mk_value (VInt 3) in

  let exact_one first_match second_match =
    TIf (first_match,
      TIf (second_match, mk_value (VBool false), mk_value (VBool true)),
      second_match)
  in
  let finish first_ok second_ok total_term =
    let amount_ok = fresh_var "cti_two_value_amount_ok" in
    let k_amount = fresh_cont "cti_two_value_amountk" in
    TIf (first_ok,
      TIf (second_ok,
        TLetCont (k_amount, [amount_ok],
          TIf (TVar amount_ok, success, value_failure),
          TPrimApp (PEq, [total_term; TVar expected_var], k_amount)),
        second_failure),
      first_failure)
  in
  let finish_single first_match second_match amount =
    finish first_match second_match amount
  in
  let finish_pair first_a second_a amount_a first_b second_b amount_b =
    let target_a = if value_for_first then first_a else second_a in
    let total = TIf (target_a, amount_a, amount_b) in
    finish
      (exact_one first_a first_b)
      (exact_one second_a second_b)
      total
  in
  let inspect_head current_list continue =
    let head_in = fresh_var "cti_two_value_head" in
    let in_flds = fresh_var "cti_two_value_iflds" in
    let txout_d = fresh_var "cti_two_value_txout" in
    let to_flds = fresh_var "cti_two_value_toflds" in
    let addr_d = fresh_var "cti_two_value_addr" in
    let addr_flds = fresh_var "cti_two_value_aflds" in
    let cred_d = fresh_var "cti_two_value_cred" in
    let value_d = fresh_var "cti_two_value_val" in
    let outer_pairs = fresh_var "cti_two_value_outer" in
    let amount = fresh_var "cti_two_value_amt" in
    let first_eq = fresh_var "cti_two_value_first_eq" in
    let second_eq = fresh_var "cti_two_value_second_eq" in

    let read_amount =
      access_field_at to_flds Cabol_common.Plutus_v3.TxOut.value value_d
        (bind_primop PUnMapData [TVar value_d] outer_pairs
          (TLet (amount,
            (match value_bounds with
             | Some (policy_limit, token_limit) ->
                 bounded_value_of_asset_lookup
                   ~policy_data_term:(TVar policy_var)
                   ~name_data_term:(TVar name_var)
                   ~policy_limit ~token_limit
                   (TVar outer_pairs)
             | None ->
                 value_of_asset_lookup
                   ~policy_data_term:(TVar policy_var)
                   ~name_data_term:(TVar name_var)
                   (TVar outer_pairs)),
            TVar amount)))
    in
    bind_primop PHeadList [TVar current_list] head_in
      (unpack_constr_fields head_in in_flds
        (access_field_at in_flds 1 txout_d
          (unpack_constr_fields txout_d to_flds
            (access_field_at to_flds 0 addr_d
              (unpack_constr_fields addr_d addr_flds
                (access_field_at addr_flds 0 cred_d
                  (script_credential_equals cred_d first_script_cred first_eq
                    (script_credential_equals cred_d second_script_cred
                       second_eq
	                      (continue
	                         (TVar first_eq)
	                         (TVar second_eq)
	                         read_amount)))))))))
  in
  let inspect_second first_a second_a amount_a =
    TLetCont (k_second_empty, [second_empty],
      TIf (TVar second_empty,
        finish_single first_a second_a amount_a,
        inspect_head tail_l (fun first_b second_b amount_b ->
          finish_pair first_a second_a amount_a first_b second_b amount_b)),
      TPrimApp (PNullList, [TVar tail_l], k_second_empty))
  in
  let inspect_first =
    inspect_head inputs_l (fun first_a second_a amount_a ->
      TLetCont (k_tail, [tail_l],
        inspect_second first_a second_a amount_a,
        TPrimApp (PTailList, [TVar inputs_l], k_tail)))
  in
  with_script_credential ctx ~hash_data_term:first_hash_data_term
    ~hash_var:first_hash_var ~script_cred:first_script_cred
    (with_script_credential ctx ~hash_data_term:second_hash_data_term
       ~hash_var:second_hash_var ~script_cred:second_script_cred
       (TLet
          ( policy_var,
            policy_data_term,
            TLet
              ( name_var,
                name_data_term,
                TLet
                  ( expected_var,
                    mk_value (VInt expected),
                    extract_txinfo_field_cached ctx txinfo_var
                      Cabol_common.Plutus_v3.TxInfo.inputs inputs_d
                      (bind_primop PUnListData
                         [ TVar inputs_d ] inputs_l
                         (TLetCont
                            ( k_first_empty,
                              [ first_empty ],
                              TIf
                                ( TVar first_empty,
                                  first_failure,
                                  inspect_first ),
                              TPrimApp
                                ( PNullList,
                                  [ TVar inputs_l ],
                                  k_first_empty ) )))) ))))

(** {2 count-tx-inputs-at-script lookup}

    Folds over [txInfo.inputs] counting entries whose
    address has a [ScriptCredential] (Constr 1) whose
    inner hash matches [hash_data_term]. Returns a CPS
    term that evaluates to the integer count.

    Same walker template as [value_paid_to_pubkey_lookup]
    but with a simpler accumulator (acc + 1 on match) and
    a different per-iteration check (Script credential
    instead of PubKey credential, with hash equality). *)
let count_inputs_at_script_lookup ?(side = Cabol_common.Plutus_v3.TxInfo.inputs)
    ctx ~hash_data_term =
  match txinfo_occurs_bound ctx.linkage_records side with
  | Some limit ->
      bounded_count_inputs_at_script_lookup ctx ~hash_data_term ~side limit
  | None ->
  let txinfo_var = find_txinfo_var ctx in
  let inputs_d   = fresh_var "cti_ins_d"   in
  let inputs_l   = fresh_var "cti_ins_l"   in
  let walker_fn  = fresh_var "cti_walker"  in
  let self_var   = fresh_var "cti_self"    in
  let lst_var    = fresh_var "cti_lst"     in
  let acc_var    = fresh_var "cti_acc"     in
  let zero_v     = fresh_var "cti_zero"    in
  let one_v      = fresh_var "cti_one"     in

  let head_in    = fresh_var "cti_head"    in
  let in_flds    = fresh_var "cti_iflds"   in
  let txout_d    = fresh_var "cti_txout"   in
  let to_flds    = fresh_var "cti_toflds"  in
  let addr_d     = fresh_var "cti_addr"    in
  let addr_flds  = fresh_var "cti_aflds"   in
  let cred_d     = fresh_var "cti_cred"    in
  let cred_pair  = fresh_var "cti_cpair"   in
  let cred_tag   = fresh_var "cti_ctag"    in
  let cred_flds  = fresh_var "cti_cflds"   in
  let actual_hash = fresh_var "cti_hash"   in
  let new_acc    = fresh_var "cti_acc1"    in
  let tail_lst   = fresh_var "cti_tail"    in
  let is_empty   = fresh_var "cti_empty"   in
  let is_script  = fresh_var "cti_isscr"   in
  let hash_eq    = fresh_var "cti_hashe"   in
  let one_int    = fresh_var "cti_scrone"  in
  let hash_var   = fresh_var "cti_hash_b"  in

  let k_empty    = fresh_cont "cti_empk"   in
  let k_isscr    = fresh_cont "cti_iscr"   in
  let k_match    = fresh_cont "cti_mtk"    in
  let k_add      = fresh_cont "cti_addk"   in

  let recurse_with acc_term =
    bind_primop PTailList [TVar lst_var] tail_lst
      (TApp (TVar self_var, [TVar tail_lst; acc_term]))
  in
  let on_hash_match =
    TLetCont (k_add, [new_acc],
      recurse_with (TVar new_acc),
      TPrimApp (PAdd, [TVar acc_var; TVar one_v], k_add))
  in
  let check_hash =
    bind_primop PSndPair [TVar cred_pair] cred_flds
      (bind_primop PHeadList [TVar cred_flds] actual_hash
        (TLetCont (k_match, [hash_eq],
          TIf (TVar hash_eq, on_hash_match, recurse_with (TVar acc_var)),
          TPrimApp (PEqualsData,
            [TVar actual_hash; TVar hash_var], k_match))))
  in
  let inspect_head =
    bind_primop PHeadList [TVar lst_var] head_in
      (unpack_constr_fields head_in in_flds
        (access_field_at in_flds 1 txout_d
          (unpack_constr_fields txout_d to_flds
            (access_field_at to_flds 0 addr_d
              (unpack_constr_fields addr_d addr_flds
                (access_field_at addr_flds 0 cred_d
                  (bind_primop PUnConstrData [TVar cred_d] cred_pair
                    (bind_primop PFstPair [TVar cred_pair] cred_tag
                      (TLet (one_int, mk_value (VInt 1),
                        TLetCont (k_isscr, [is_script],
                          TIf (TVar is_script, check_hash,
                               recurse_with (TVar acc_var)),
                          TPrimApp (PEq,
                            [TVar cred_tag; TVar one_int], k_isscr))))))))))))
  in
  let walker_body =
    TLetCont (k_empty, [is_empty],
      TIf (TVar is_empty, TVar acc_var, inspect_head),
      TPrimApp (PNullList, [TVar lst_var], k_empty))
  in
  let fix_term =
    TApp (TValue (VBuiltin "fix"), [
      TApp (TValue (VBuiltin "lambda"), [
        TVar self_var;
        TApp (TValue (VBuiltin "lambda"), [
          TVar lst_var;
          TApp (TValue (VBuiltin "lambda"), [
            TVar acc_var;
            walker_body])])])])
  in
  TLet (hash_var, hash_data_term,
    TLet (one_v, mk_value (VInt 1),
      extract_txinfo_field_cached ctx txinfo_var
        side inputs_d
        (bind_primop PUnListData [TVar inputs_d] inputs_l
          (TLet (walker_fn, fix_term,
            TLet (zero_v, mk_value (VInt 0),
              TApp (TVar walker_fn, [TVar inputs_l; TVar zero_v])))))))

(** {2 count-tx-reference-inputs lookup}

    Total reference-input count: folds over [txInfo.reference_inputs]
    (field 1) counting EVERY entry — reference inputs are read, not
    spent, so no credential filter applies. A declared
    [FIELD-INDEX REFERENCE-INPUTS OCCURS n] bound makes the scan
    bounded (the same declared-bound discipline as the at-script
    count); without a declaration the walker is the complete fix-point
    traversal with no numeric cap. Returns a CPS term evaluating to
    the integer count. *)
let count_reference_inputs_lookup ctx =
  match txinfo_occurs_bound ctx.linkage_records
          Cabol_common.Plutus_v3.TxInfo.reference_inputs with
  | Some limit ->
      let txinfo_var = find_txinfo_var ctx in
      let inputs_d = fresh_var "cri_bound_ins_d" in
      let inputs_l = fresh_var "cri_bound_ins_l" in
      let zero_v = fresh_var "cri_bound_zero" in
      let one_v = fresh_var "cri_bound_one" in
      let rec scan current_list remaining acc_term =
        if remaining <= 0 then acc_term
        else
          let is_empty = fresh_var "cri_bound_empty" in
          let new_acc = fresh_var "cri_bound_acc1" in
          let tail_lst = fresh_var "cri_bound_tail" in
          let k_empty = fresh_cont "cri_bound_empk" in
          let k_add = fresh_cont "cri_bound_addk" in
          let after_add =
            if remaining = 1 then TVar new_acc
            else
              bind_primop PTailList [TVar current_list] tail_lst
                (scan tail_lst (remaining - 1) (TVar new_acc))
          in
          TLetCont (k_empty, [is_empty],
            TIf (TVar is_empty, acc_term,
              TLetCont (k_add, [new_acc], after_add,
                TPrimApp (PAdd, [acc_term; TVar one_v], k_add))),
            TPrimApp (PNullList, [TVar current_list], k_empty))
      in
      TLet (one_v, mk_value (VInt 1),
        extract_txinfo_field_cached ctx txinfo_var
          Cabol_common.Plutus_v3.TxInfo.reference_inputs inputs_d
          (bind_primop PUnListData [TVar inputs_d] inputs_l
            (TLet (zero_v, mk_value (VInt 0),
              scan inputs_l limit (TVar zero_v)))))
  | None ->
  let txinfo_var = find_txinfo_var ctx in
  let inputs_d  = fresh_var "cri_ins_d"  in
  let inputs_l  = fresh_var "cri_ins_l"  in
  let walker_fn = fresh_var "cri_walker" in
  let self_var  = fresh_var "cri_self"   in
  let lst_var   = fresh_var "cri_lst"    in
  let acc_var   = fresh_var "cri_acc"    in
  let zero_v    = fresh_var "cri_zero"   in
  let one_v     = fresh_var "cri_one"    in
  let new_acc   = fresh_var "cri_acc1"   in
  let tail_lst  = fresh_var "cri_tail"   in
  let is_empty  = fresh_var "cri_empty"  in
  let k_empty   = fresh_cont "cri_empk"  in
  let k_add     = fresh_cont "cri_addk"  in
  let walker_body =
    TLetCont (k_empty, [is_empty],
      TIf (TVar is_empty, TVar acc_var,
        TLetCont (k_add, [new_acc],
          bind_primop PTailList [TVar lst_var] tail_lst
            (TApp (TVar self_var, [TVar tail_lst; TVar new_acc])),
          TPrimApp (PAdd, [TVar acc_var; TVar one_v], k_add))),
      TPrimApp (PNullList, [TVar lst_var], k_empty))
  in
  let fix_term =
    TApp (TValue (VBuiltin "fix"), [
      TApp (TValue (VBuiltin "lambda"), [
        TVar self_var;
        TApp (TValue (VBuiltin "lambda"), [
          TVar lst_var;
          TApp (TValue (VBuiltin "lambda"), [
            TVar acc_var;
            walker_body])])])])
  in
  TLet (one_v, mk_value (VInt 1),
    extract_txinfo_field_cached ctx txinfo_var
      Cabol_common.Plutus_v3.TxInfo.reference_inputs inputs_d
      (bind_primop PUnListData [TVar inputs_d] inputs_l
        (TLet (walker_fn, fix_term,
          TLet (zero_v, mk_value (VInt 0),
            TApp (TVar walker_fn, [TVar inputs_l; TVar zero_v]))))))

(** {2 count-tx-reference-inputs-at-script lookup}

    [count_inputs_at_script_lookup ~side:reference_inputs] — counts the
    reference inputs whose resolved output's payment credential is a
    [ScriptCredential] matching [hash_data_term]. Same walker
    template, same declared-bound discipline, read side field 1. *)
let count_reference_inputs_at_script_lookup ctx ~hash_data_term =
  count_inputs_at_script_lookup ctx ~hash_data_term
    ~side:Cabol_common.Plutus_v3.TxInfo.reference_inputs

(** [count-tx-inputs-at-own-address] — the number of inputs at the
    resolved own address (Wave 3e-1, CAP-06/CAP-08, CU-094/CU-234).
    Phase 1 resolves the spending purpose's TxOutRef
    (CURRENT-SPENDING-UTXO) to the own input's full address Data (the
    [own_spending_credential_lookup] walk shape, binding the whole
    address instead of the payment credential); phase 2 counts the
    inputs whose address [PEqualsData]-matches it (whole-address
    equality, no credential destructuring — the CU-005 continuation
    idiom applied to the input side). The own input must be among
    [txInfo.inputs] (fail-closed otherwise). The CALL wrapper rejects
    non-spending purposes at compile time (no spending outref there).
    Unbounded fix walks; a declared LINKAGE OCCURS bound is not
    consulted. *)
let count_inputs_at_own_address_lookup ctx =
  let txinfo_var = find_txinfo_var ctx in
  let inputs_d   = fresh_var "cio_ins_d"   in
  let inputs_l   = fresh_var "cio_ins_l"   in
  (* Phase 1: resolve the own address. *)
  let self_var   = fresh_var "cio_self"    in
  let lst_var    = fresh_var "cio_lst"     in
  let spent_ref  = fresh_var "cio_ref"     in
  let head_in    = fresh_var "cio_head"    in
  let in_flds    = fresh_var "cio_iflds"   in
  let out_ref    = fresh_var "cio_outref"  in
  let ref_match  = fresh_var "cio_refmt"   in
  let txout_d    = fresh_var "cio_txout"    in
  let to_flds    = fresh_var "cio_toflds"  in
  let addr_d     = fresh_var "cio_addr"    in
  let tail_lst   = fresh_var "cio_tail"    in
  let is_empty   = fresh_var "cio_empty"   in
  let own_addr   = fresh_var "cio_own"     in
  let k_empty    = fresh_cont "cio_empk"    in
  let k_ref      = fresh_cont "cio_refk"    in
  (* Phase 2: count address-equal inputs. *)
  let cself_var  = fresh_var "cio_cself"   in
  let clst_var   = fresh_var "cio_clst"    in
  let acc_var    = fresh_var "cio_acc"     in
  let zero_v     = fresh_var "cio_zero"    in
  let one_v      = fresh_var "cio_one"     in
  let chead_in   = fresh_var "cio_chead"   in
  let cin_flds   = fresh_var "cio_ciflds"  in
  let ctxout_d   = fresh_var "cio_ctxout"  in
  let cto_flds   = fresh_var "cio_ctoflds" in
  let caddr_d    = fresh_var "cio_caddr"   in
  let addr_eq    = fresh_var "cio_addre"   in
  let new_acc    = fresh_var "cio_acc1"    in
  let ctail_lst  = fresh_var "cio_ctail"   in
  let cis_empty  = fresh_var "cio_cempty"  in
  let k_cempty   = fresh_cont "cio_cempk"   in
  let k_add      = fresh_cont "cio_caddk"   in
  let k_eq       = fresh_cont "cio_ceqk"    in
  let count_fix =
    TApp (TValue (VBuiltin "fix"), [
      TApp (TValue (VBuiltin "lambda"), [
        TVar cself_var;
        TApp (TValue (VBuiltin "lambda"), [
          TVar clst_var;
          TApp (TValue (VBuiltin "lambda"), [
            TVar acc_var;
            TLetCont (k_cempty, [cis_empty],
              TIf (TVar cis_empty, TVar acc_var,
                bind_primop PHeadList [TVar clst_var] chead_in
                  (unpack_constr_fields chead_in cin_flds
                    (access_field_at cin_flds 1 ctxout_d
                      (unpack_constr_fields ctxout_d cto_flds
                        (access_field_at cto_flds
                           Cabol_common.Plutus_v3.TxOut.address caddr_d
                           (TLetCont (k_eq, [addr_eq],
                              TIf (TVar addr_eq,
                                TLet (one_v, mk_value (VInt 1),
                                  TLetCont (k_add, [new_acc],
                                    bind_primop PTailList [TVar clst_var] ctail_lst
                                      (TApp (TVar cself_var, [TVar ctail_lst; TVar new_acc])),
                                    TPrimApp (PAdd, [TVar acc_var; TVar one_v], k_add))),
                                bind_primop PTailList [TVar clst_var] ctail_lst
                                  (TApp (TVar cself_var, [TVar ctail_lst; TVar acc_var]))),
                              TPrimApp (PEqualsData,
                                [TVar caddr_d; TVar own_addr], k_eq)))))))),
              TPrimApp (PNullList, [TVar clst_var], k_cempty))])])])])
  in
  let recurse_tail =
    bind_primop PTailList [TVar lst_var] tail_lst
      (TApp (TVar self_var, [TVar tail_lst]))
  in
  let resolve_body =
    TLetCont (k_empty, [is_empty],
      TIf (TVar is_empty,
        mk_error
          "count-tx-inputs-at-own-address: the spending input is not \
           among txInfo.inputs (fail-closed)",
        bind_primop PHeadList [TVar lst_var] head_in
          (unpack_constr_fields head_in in_flds
            (access_field_at in_flds 0 out_ref
              (TLetCont (k_ref, [ref_match],
                TIf (TVar ref_match,
                  access_field_at in_flds 1 txout_d
                    (unpack_constr_fields txout_d to_flds
                      (access_field_at to_flds
                         Cabol_common.Plutus_v3.TxOut.address addr_d
                         (TLet (own_addr, TVar addr_d,
                           TLet (zero_v, mk_value (VInt 0),
                             TApp (count_fix, [TVar inputs_l; TVar zero_v])))))),
                  recurse_tail),
                TPrimApp (PEqualsData,
                  [TVar out_ref; TVar spent_ref], k_ref)))))),
      TPrimApp (PNullList, [TVar lst_var], k_empty))
  in
  let resolve_fix =
    TApp (TValue (VBuiltin "fix"), [
      TApp (TValue (VBuiltin "lambda"), [
        TVar self_var;
        TApp (TValue (VBuiltin "lambda"), [
          TVar lst_var;
          resolve_body])])])
  in
  TLet (spent_ref, TVar "CURRENT-SPENDING-UTXO",
    extract_txinfo_field_cached ctx txinfo_var
      Cabol_common.Plutus_v3.TxInfo.inputs inputs_d
      (bind_primop PUnListData [TVar inputs_d] inputs_l
        (TApp (resolve_fix, [TVar inputs_l]))))

(** {2 sum-input-value-at-script lookup}

    Folds over [txInfo.inputs], summing the [(policy, name)]
    asset amount carried by every spending input whose payment
    credential is a [ScriptCredential] (Constr 1) matching
    [hash_data_term]. Composes the input-walker template from
    [count_inputs_at_script_lookup] with the two-level
    [value_of_asset_lookup] applied to each matching input's
    [resolved.value] Map.

    Returns a CPS term that evaluates to the final integer sum.
    Used by Phase 3 v5 batched_pool to aggregate per-script
    flows (e.g. "total asset-A coming in from order_listing
    UTxOs") without forcing the validator to know the exact
    set of consumed orders. *)
let sum_input_value_at_script_lookup ctx
    ~hash_data_term ~policy_data_term ~name_data_term =
  let txinfo_var = find_txinfo_var ctx in
  let inputs_d   = fresh_var "siv_ins_d"   in
  let inputs_l   = fresh_var "siv_ins_l"   in
  let walker_fn  = fresh_var "siv_walker"  in
  let self_var   = fresh_var "siv_self"    in
  let lst_var    = fresh_var "siv_lst"     in
  let acc_var    = fresh_var "siv_acc"     in
  let zero_v     = fresh_var "siv_zero"    in

  (* Bind the (possibly-complex) input Data terms once. *)
  let hash_var   = fresh_var "siv_hash_b"   in
  let policy_var = fresh_var "siv_policy_b" in
  let name_var   = fresh_var "siv_name_b"   in
  let policy_ref = TVar policy_var in
  let name_ref   = TVar name_var   in

  let head_in    = fresh_var "siv_head"    in
  let in_flds    = fresh_var "siv_iflds"   in
  let txout_d    = fresh_var "siv_txout"   in
  let to_flds    = fresh_var "siv_toflds"  in
  let addr_d     = fresh_var "siv_addr"    in
  let addr_flds  = fresh_var "siv_aflds"   in
  let cred_d     = fresh_var "siv_cred"    in
  let cred_pair  = fresh_var "siv_cpair"   in
  let cred_tag   = fresh_var "siv_ctag"    in
  let cred_flds  = fresh_var "siv_cflds"   in
  let actual_hash = fresh_var "siv_ahash"  in
  let value_d    = fresh_var "siv_val"     in
  let outer_pairs = fresh_var "siv_outer"  in
  let amt_var    = fresh_var "siv_amt"     in
  let new_acc    = fresh_var "siv_acc1"    in
  let tail_lst   = fresh_var "siv_tail"    in
  let is_empty   = fresh_var "siv_empty"   in
  let is_script  = fresh_var "siv_isscr"   in
  let hash_eq    = fresh_var "siv_hashe"   in
  let one_int    = fresh_var "siv_one_t"   in

  let k_empty    = fresh_cont "siv_empk"   in
  let k_isscr    = fresh_cont "siv_iscr"   in
  let k_match    = fresh_cont "siv_mtk"    in
  let k_add      = fresh_cont "siv_addk"   in

  let recurse_with acc_term =
    bind_primop PTailList [TVar lst_var] tail_lst
      (TApp (TVar self_var, [TVar tail_lst; acc_term]))
  in
  let on_hash_match =
    access_field_at to_flds
      Cabol_common.Plutus_v3.TxOut.value value_d
      (bind_primop PUnMapData [TVar value_d] outer_pairs
        (TLet (amt_var,
          value_of_asset_lookup
            ~policy_data_term:policy_ref ~name_data_term:name_ref
            (TVar outer_pairs),
          TLetCont (k_add, [new_acc],
            recurse_with (TVar new_acc),
            TPrimApp (PAdd, [TVar acc_var; TVar amt_var], k_add)))))
  in
  let check_hash =
    bind_primop PSndPair [TVar cred_pair] cred_flds
      (bind_primop PHeadList [TVar cred_flds] actual_hash
        (TLetCont (k_match, [hash_eq],
          TIf (TVar hash_eq, on_hash_match, recurse_with (TVar acc_var)),
          TPrimApp (PEqualsData,
            [TVar actual_hash; TVar hash_var], k_match))))
  in
  let inspect_head =
    bind_primop PHeadList [TVar lst_var] head_in
      (unpack_constr_fields head_in in_flds
        (access_field_at in_flds 1 txout_d
          (unpack_constr_fields txout_d to_flds
            (access_field_at to_flds
               Cabol_common.Plutus_v3.TxOut.address addr_d
              (unpack_constr_fields addr_d addr_flds
                (access_field_at addr_flds 0 cred_d
                  (bind_primop PUnConstrData [TVar cred_d] cred_pair
                    (bind_primop PFstPair [TVar cred_pair] cred_tag
                      (TLet (one_int, mk_value (VInt 1),
                        TLetCont (k_isscr, [is_script],
                          TIf (TVar is_script, check_hash,
                               recurse_with (TVar acc_var)),
                          TPrimApp (PEq,
                            [TVar cred_tag; TVar one_int], k_isscr))))))))))))
  in
  let walker_body =
    TLetCont (k_empty, [is_empty],
      TIf (TVar is_empty, TVar acc_var, inspect_head),
      TPrimApp (PNullList, [TVar lst_var], k_empty))
  in
  let fix_term =
    TApp (TValue (VBuiltin "fix"), [
      TApp (TValue (VBuiltin "lambda"), [
        TVar self_var;
        TApp (TValue (VBuiltin "lambda"), [
          TVar lst_var;
          TApp (TValue (VBuiltin "lambda"), [
            TVar acc_var;
            walker_body])])])])
  in
  TLet (hash_var, hash_data_term,
    TLet (policy_var, policy_data_term,
      TLet (name_var, name_data_term,
        extract_txinfo_field_cached ctx txinfo_var
          Cabol_common.Plutus_v3.TxInfo.inputs inputs_d
          (bind_primop PUnListData [TVar inputs_d] inputs_l
            (TLet (walker_fn, fix_term,
              TLet (zero_v, mk_value (VInt 0),
                TApp (TVar walker_fn,
                  [TVar inputs_l; TVar zero_v]))))))))

let bounded_sum_input_lovelace_at_script_lookup ctx ~hash_data_term limit =
  let txinfo_var = find_txinfo_var ctx in
  let inputs_d = fresh_var "siv_lov_bound_ins_d" in
  let inputs_l = fresh_var "siv_lov_bound_ins_l" in
  let hash_var = fresh_var "siv_lov_bound_hash_b" in
  let ada_data = fresh_var "siv_lov_bound_ada_data" in
  let zero_v = fresh_var "siv_lov_bound_zero" in
  let script_cred = fresh_var "siv_lov_bound_script_cred" in

  let rec scan current_list remaining acc_term =
    if remaining <= 0 then acc_term
    else
      let head_in = fresh_var "siv_lov_bound_head" in
      let in_flds = fresh_var "siv_lov_bound_iflds" in
      let txout_d = fresh_var "siv_lov_bound_txout" in
      let to_flds = fresh_var "siv_lov_bound_toflds" in
      let addr_d = fresh_var "siv_lov_bound_addr" in
      let addr_flds = fresh_var "siv_lov_bound_aflds" in
      let cred_d = fresh_var "siv_lov_bound_cred" in
      let value_d = fresh_var "siv_lov_bound_val" in
      let outer_pairs = fresh_var "siv_lov_bound_outer" in
      let amount = fresh_var "siv_lov_bound_amt" in
      let delta = fresh_var "siv_lov_bound_delta" in
      let new_acc = fresh_var "siv_lov_bound_acc1" in
      let tail_lst = fresh_var "siv_lov_bound_tail" in
      let is_empty = fresh_var "siv_lov_bound_empty" in
      let cred_eq = fresh_var "siv_lov_bound_credeq" in

      let k_empty = fresh_cont "siv_lov_bound_empk" in
      let k_add = fresh_cont "siv_lov_bound_addk" in

      let after_add =
        if remaining = 1 then
          TVar new_acc
        else
          bind_primop PTailList [ TVar current_list ] tail_lst
            (scan tail_lst (remaining - 1) (TVar new_acc))
      in
      let continue_after_delta =
        TLetCont
          ( k_add,
            [ new_acc ],
            after_add,
            TPrimApp (PAdd, [ acc_term; TVar delta ], k_add) )
      in
      let with_delta delta_term =
        TLet (delta, delta_term, continue_after_delta)
      in
      let read_lovelace =
        access_field_at to_flds Cabol_common.Plutus_v3.TxOut.value value_d
          (bind_primop PUnMapData [ TVar value_d ] outer_pairs
             (TLet
                ( amount,
                  lovelace_of_value_pairs_lookup
                    ~ada_data_term:(TVar ada_data) (TVar outer_pairs),
                  TVar amount )))
      in
      let check_credential_delta =
        script_credential_equals cred_d script_cred cred_eq
          (TIf (TVar cred_eq, read_lovelace, TVar zero_v))
      in
      let inspect_resolved =
        unpack_constr_fields txout_d to_flds
          (access_field_at to_flds Cabol_common.Plutus_v3.TxOut.address
             addr_d
             (unpack_constr_fields addr_d addr_flds
                (access_field_at addr_flds 0 cred_d
                   check_credential_delta)))
      in
      let inspect_head_delta =
        bind_primop PHeadList [ TVar current_list ] head_in
          (unpack_constr_fields head_in in_flds
             (access_field_at in_flds 1 txout_d inspect_resolved))
      in
      TLetCont
        ( k_empty,
          [ is_empty ],
          TIf (TVar is_empty, acc_term, with_delta inspect_head_delta),
          TPrimApp (PNullList, [ TVar current_list ], k_empty) )
  in
  with_script_credential ctx ~hash_data_term ~hash_var ~script_cred
    (with_ada_data ctx ada_data
      (extract_txinfo_field_cached ctx txinfo_var
        Cabol_common.Plutus_v3.TxInfo.inputs inputs_d
        (bind_primop PUnListData [ TVar inputs_d ] inputs_l
           (TLet
              ( zero_v,
                mk_value (VInt 0),
                scan inputs_l limit (TVar zero_v) )))))

let bounded_sum_input_value_at_script_lookup ctx
    ~hash_data_term ~policy_data_term ~name_data_term limit =
  let txinfo_var = find_txinfo_var ctx in
  let value_bounds = input_value_map_bounds ctx.linkage_records in
  let inputs_d = fresh_var "siv_bound_ins_d" in
  let inputs_l = fresh_var "siv_bound_ins_l" in
  let hash_var = fresh_var "siv_bound_hash_b" in
  let policy_var = fresh_var "siv_bound_policy_b" in
  let name_var = fresh_var "siv_bound_name_b" in
  let zero_v = fresh_var "siv_bound_zero" in
  let script_cred = fresh_var "siv_bound_script_cred" in

  let rec scan current_list remaining acc_term =
    if remaining <= 0 then acc_term
    else
      let head_in = fresh_var "siv_bound_head" in
      let in_flds = fresh_var "siv_bound_iflds" in
      let txout_d = fresh_var "siv_bound_txout" in
      let to_flds = fresh_var "siv_bound_toflds" in
      let addr_d = fresh_var "siv_bound_addr" in
      let addr_flds = fresh_var "siv_bound_aflds" in
      let cred_d = fresh_var "siv_bound_cred" in
      let value_d = fresh_var "siv_bound_val" in
      let outer_pairs = fresh_var "siv_bound_outer" in
      let amount = fresh_var "siv_bound_amt" in
      let delta = fresh_var "siv_bound_delta" in
      let new_acc = fresh_var "siv_bound_acc1" in
      let tail_lst = fresh_var "siv_bound_tail" in
      let is_empty = fresh_var "siv_bound_empty" in
      let cred_eq = fresh_var "siv_bound_credeq" in

      let k_empty = fresh_cont "siv_bound_empk" in
      let k_add = fresh_cont "siv_bound_addk" in

      let after_add =
        if remaining = 1 then
          TVar new_acc
        else
          bind_primop PTailList [ TVar current_list ] tail_lst
            (scan tail_lst (remaining - 1) (TVar new_acc))
      in
      let continue_after_delta =
        TLetCont
          ( k_add,
            [ new_acc ],
            after_add,
            TPrimApp (PAdd, [ acc_term; TVar delta ], k_add) )
      in
      let with_delta delta_term =
        TLet (delta, delta_term, continue_after_delta)
      in
      let read_asset =
        access_field_at to_flds Cabol_common.Plutus_v3.TxOut.value value_d
          (bind_primop PUnMapData [ TVar value_d ] outer_pairs
             (TLet
                ( amount,
                  (match value_bounds with
                   | Some (policy_limit, token_limit) ->
                       bounded_value_of_asset_lookup
                         ~policy_data_term:(TVar policy_var)
                         ~name_data_term:(TVar name_var)
                         ~policy_limit ~token_limit
                         (TVar outer_pairs)
                   | None ->
                       value_of_asset_lookup
                         ~policy_data_term:(TVar policy_var)
                         ~name_data_term:(TVar name_var)
                         (TVar outer_pairs)),
                  TVar amount )))
      in
      let check_credential_delta =
        script_credential_equals cred_d script_cred cred_eq
          (TIf (TVar cred_eq, read_asset, TVar zero_v))
      in
      let inspect_resolved =
        unpack_constr_fields txout_d to_flds
          (access_field_at to_flds Cabol_common.Plutus_v3.TxOut.address
             addr_d
             (unpack_constr_fields addr_d addr_flds
                (access_field_at addr_flds 0 cred_d
                   check_credential_delta)))
      in
      let inspect_head_delta =
        bind_primop PHeadList [ TVar current_list ] head_in
          (unpack_constr_fields head_in in_flds
             (access_field_at in_flds 1 txout_d inspect_resolved))
      in
      TLetCont
        ( k_empty,
          [ is_empty ],
          TIf (TVar is_empty, acc_term, with_delta inspect_head_delta),
          TPrimApp (PNullList, [ TVar current_list ], k_empty) )
  in
  with_script_credential ctx ~hash_data_term ~hash_var ~script_cred
    (TLet (policy_var, policy_data_term,
      TLet (name_var, name_data_term,
        extract_txinfo_field_cached ctx txinfo_var
          Cabol_common.Plutus_v3.TxInfo.inputs inputs_d
          (bind_primop PUnListData [ TVar inputs_d ] inputs_l
             (TLet
                ( zero_v,
                  mk_value (VInt 0),
                  scan inputs_l limit (TVar zero_v) ))))))

(** {2 tx-valid-from / tx-valid-to lookups}

    Expose the tx validity range's lower/upper Finite bound as an
    integer, {e honoring the Bound closure boolean}: TX-VALID-FROM
    yields the first POSIX millisecond the range can contain (the
    finite lower bound, +1 when the bound is STRICT, unchanged when
    closed), TX-VALID-TO the last POSIX millisecond it can contain
    (the finite upper bound, −1 when the bound is STRICT, unchanged
    when closed). The closure booleans used to be decoded by nothing
    in the tree; both bounds were treated as their raw finite value,
    so strict-upper ranges were reported one millisecond longer than
    the chain accepts. Yields the integer term so caller can use it
    in arithmetic (interest accrual, linear vesting, exponential
    decay, …).

    Both helpers assume the relevant bound is [Finite n]; on a
    NegInf / PosInf chain-supplied range the extended-point navigation
    still follows the finite shape. The closure itself is checked here:
    only Constr 0 [] and Constr 1 [] pass. *)

(* Closure of one finite bound. [closure_data] is field 1 of the Bound.
   Constr 1 [] is closed and keeps [value_var]. Constr 0 [] is open:
   [dir >= 0] adds one (lower bound) and [dir < 0] subtracts one (upper
   bound). Another tag, a field, or a non-constructor is [reject]. The
   Bool is never an arithmetic operand. *)
let bound_closure_bool ~closure_data ~prefix ~value_var ~dir ~reject inner =
  let pair = prefix ^ "_cl_pair" in
  let tag = prefix ^ "_cl_tag" in
  let fields = prefix ^ "_cl_fields" in
  let empty = prefix ^ "_cl_empty" in
  let is_closed = prefix ^ "_cl_closed" in
  let is_open = prefix ^ "_cl_open" in
  let eff = prefix ^ "_eff" in
  let shift = if dir >= 0 then PAdd else PSub in
  (* Shared interval kernel ([shifted_value]): the open-bound shift.
     The tag/open validation around it stays legacy-specific below. *)
  let shifted =
    V3_cps_rt_core.shifted_value legacy_rt_ops ~shift ~value:value_var
      ~shifted:(fun () -> eff)
      ~next:(fun _ -> inner eff)
  in
  let on_tag =
    bind_primop PEq [ TVar tag; int_term 1 ] is_closed
      (TIf
         ( TVar is_closed,
           inner value_var,
           bind_primop PEq [ TVar tag; int_term 0 ] is_open
             (TIf (TVar is_open, shifted, TError reject)) ))
  in
  (* Bool-producing [chooseData]: the constr branch is true and the
     other five kinds are false. The boolean is the condition. *)
  let kind_ok = prefix ^ "_cl_kind_ok" in
  let branch i = Utils.mk_value (VBool (i = 0)) in
  bind_primop PChooseData (TVar closure_data :: List.init 6 branch) kind_ok
    (TIf
       ( TVar kind_ok,
         bind_primop PUnConstrData [ TVar closure_data ] pair
           (bind_primop PFstPair [ TVar pair ] tag
              (bind_primop PSndPair [ TVar pair ] fields
                 (bind_primop PNullList [ TVar fields ] empty
                    (TIf (TVar empty, on_tag, TError reject))))),
         TError reject ))

(* Effective inclusive endpoint of a Bound (Plutus inclusiveLowerBound /
   inclusiveUpperBound arithmetic), in well-typed CPS. Field 1 of the
   Bound's field list is the closure Bool. [inner] receives the
   effective endpoint: the raw value when closed, value ± 1 when open. *)
let bound_effective_endpoint ~bound_fields ~prefix ~value_var ~dir inner =
  let closure_data = prefix ^ "_cl_data" in
  bind_primop PTailList [ TVar bound_fields ] (prefix ^ "_cl_tail")
    (bind_primop PHeadList
       [ TVar (prefix ^ "_cl_tail") ]
       closure_data
       (bound_closure_bool ~closure_data ~prefix ~value_var ~dir
          ~reject:"validity closure is not a Bool" inner))

let valid_from_lookup ctx =  (* DEF-B-09: freshen the internal vf_* binders. *)
  let vf_ext_data = fresh_var "vf_ext_data" in
  let vf_ext_fields = fresh_var "vf_ext_fields" in
  let vf_ext_pair = fresh_var "vf_ext_pair" in
  let vf_lb = fresh_var "vf_lb" in
  let vf_lb_data = fresh_var "vf_lb_data" in
  let vf_lb_fields = fresh_var "vf_lb_fields" in
  let vf_lb_pair = fresh_var "vf_lb_pair" in
  let vf_lb_value = fresh_var "vf_lb_value" in
  let vf_val_data = fresh_var "vf_val_data" in
  let vf_vr_data = fresh_var "vf_vr_data" in
  let vf_vr_fields = fresh_var "vf_vr_fields" in
  let vf_vr_pair = fresh_var "vf_vr_pair" in
  let txinfo = find_txinfo_var ctx in
  let vr_idx = Cabol_common.Plutus_v3.TxInfo.valid_range in
  extract_txinfo_field txinfo vr_idx vf_vr_data (
        bind_primop PUnConstrData [TVar vf_vr_data] vf_vr_pair (
          bind_primop PSndPair [TVar vf_vr_pair] vf_vr_fields (
            bind_primop PHeadList [TVar vf_vr_fields] vf_lb_data (
              bind_primop PUnConstrData [TVar vf_lb_data] vf_lb_pair (
                bind_primop PSndPair [TVar vf_lb_pair] vf_lb_fields (
                  bind_primop PHeadList [TVar vf_lb_fields] vf_ext_data (
                    bind_primop PUnConstrData [TVar vf_ext_data] vf_ext_pair (
                      bind_primop PSndPair [TVar vf_ext_pair] vf_ext_fields (
                        bind_primop PHeadList [TVar vf_ext_fields] vf_val_data (
                          bind_primop PUnIData [TVar vf_val_data] vf_lb_value (
                            bound_effective_endpoint
                              ~bound_fields:vf_lb_fields ~prefix:vf_lb
                              ~value_var:vf_lb_value ~dir:1
                              (fun vf_eff -> TVar vf_eff))))))))))))

let valid_to_lookup ctx =  (* DEF-B-09: freshen the internal vt_* binders. *)
  let vt_ext_data = fresh_var "vt_ext_data" in
  let vt_ext_fields = fresh_var "vt_ext_fields" in
  let vt_ext_pair = fresh_var "vt_ext_pair" in
  let vt_ub = fresh_var "vt_ub" in
  let vt_ub_data = fresh_var "vt_ub_data" in
  let vt_ub_fields = fresh_var "vt_ub_fields" in
  let vt_ub_pair = fresh_var "vt_ub_pair" in
  let vt_ub_tail = fresh_var "vt_ub_tail" in
  let vt_ub_value = fresh_var "vt_ub_value" in
  let vt_val_data = fresh_var "vt_val_data" in
  let vt_vr_data = fresh_var "vt_vr_data" in
  let vt_vr_fields = fresh_var "vt_vr_fields" in
  let vt_vr_pair = fresh_var "vt_vr_pair" in
  let txinfo = find_txinfo_var ctx in
  let vr_idx = Cabol_common.Plutus_v3.TxInfo.valid_range in
  extract_txinfo_field txinfo vr_idx vt_vr_data (
        bind_primop PUnConstrData [TVar vt_vr_data] vt_vr_pair (
          bind_primop PSndPair [TVar vt_vr_pair] vt_vr_fields (
            bind_primop PTailList [TVar vt_vr_fields] vt_ub_tail (
              bind_primop PHeadList [TVar vt_ub_tail] vt_ub_data (
                bind_primop PUnConstrData [TVar vt_ub_data] vt_ub_pair (
                  bind_primop PSndPair [TVar vt_ub_pair] vt_ub_fields (
                    bind_primop PHeadList [TVar vt_ub_fields] vt_ext_data (
                      bind_primop PUnConstrData [TVar vt_ext_data] vt_ext_pair (
                        bind_primop PSndPair [TVar vt_ext_pair] vt_ext_fields (
                          bind_primop PHeadList [TVar vt_ext_fields] vt_val_data (
                            bind_primop PUnIData [TVar vt_val_data] vt_ub_value (
                              bound_effective_endpoint
                                ~bound_fields:vt_ub_fields ~prefix:vt_ub
                                ~value_var:vt_ub_value ~dir:(-1)
                                (fun vt_eff -> TVar vt_eff)))))))))))))

(** {2 value-spent-of-asset lookup}

    Folds over [txInfo.inputs] summing the [(policy, name)]
    amount carried in each input's [resolved.value] Map. Unlike
    [sum_input_value_at_script_lookup] there's no credential
    filter — every input contributes. Returns 0 when the asset
    is absent from all inputs.

    The canonical use case is "tx must spend at least one unit
    of authority NFT (policy, name)": call this and gate on
    [result >= 1]. *)
let value_spent_of_asset_lookup ctx
    ~policy_data_term ~name_data_term =
  let txinfo_var = find_txinfo_var ctx in
  let inputs_d   = fresh_var "vsa_ins_d"   in
  let inputs_l   = fresh_var "vsa_ins_l"   in
  let walker_fn  = fresh_var "vsa_walker"  in
  let self_var   = fresh_var "vsa_self"    in
  let lst_var    = fresh_var "vsa_lst"     in
  let acc_var    = fresh_var "vsa_acc"     in
  let zero_v     = fresh_var "vsa_zero"    in

  (* Bind input Data terms once so per-iteration references stay
     simple TVars. *)
  let policy_var = fresh_var "vsa_policy_b" in
  let name_var   = fresh_var "vsa_name_b"   in
  let policy_ref = TVar policy_var in
  let name_ref   = TVar name_var   in

  let head_in    = fresh_var "vsa_head"    in
  let in_flds    = fresh_var "vsa_iflds"   in
  let txout_d    = fresh_var "vsa_txout"   in
  let to_flds    = fresh_var "vsa_toflds"  in
  let value_d    = fresh_var "vsa_val"     in
  let outer_pairs = fresh_var "vsa_outer"  in
  let amt_var    = fresh_var "vsa_amt"     in
  let new_acc    = fresh_var "vsa_acc1"    in
  let tail_lst   = fresh_var "vsa_tail"    in
  let is_empty   = fresh_var "vsa_empty"   in

  let k_empty    = fresh_cont "vsa_empk"   in
  let k_add      = fresh_cont "vsa_addk"   in

  let recurse_with acc_term =
    bind_primop PTailList [TVar lst_var] tail_lst
      (TApp (TVar self_var, [TVar tail_lst; acc_term]))
  in
  let inspect_head =
    bind_primop PHeadList [TVar lst_var] head_in
      (unpack_constr_fields head_in in_flds
        (* TxInInfo = Constr 0 [TxOutRef, TxOut] ; field 1 is the resolved output *)
        (access_field_at in_flds 1 txout_d
          (unpack_constr_fields txout_d to_flds
            (access_field_at to_flds
               Cabol_common.Plutus_v3.TxOut.value value_d
              (bind_primop PUnMapData [TVar value_d] outer_pairs
                (TLet (amt_var,
                  value_of_asset_lookup
                    ~policy_data_term:policy_ref ~name_data_term:name_ref
                    (TVar outer_pairs),
                  TLetCont (k_add, [new_acc],
                    recurse_with (TVar new_acc),
                    TPrimApp (PAdd, [TVar acc_var; TVar amt_var], k_add)))))))))
  in
  let walker_body =
    TLetCont (k_empty, [is_empty],
      TIf (TVar is_empty, TVar acc_var, inspect_head),
      TPrimApp (PNullList, [TVar lst_var], k_empty))
  in
  let fix_term =
    TApp (TValue (VBuiltin "fix"), [
      TApp (TValue (VBuiltin "lambda"), [
        TVar self_var;
        TApp (TValue (VBuiltin "lambda"), [
          TVar lst_var;
          TApp (TValue (VBuiltin "lambda"), [
            TVar acc_var;
            walker_body])])])])
  in
  TLet (policy_var, policy_data_term,
    TLet (name_var, name_data_term,
      extract_txinfo_field_cached ctx txinfo_var
        Cabol_common.Plutus_v3.TxInfo.inputs inputs_d
        (bind_primop PUnListData [TVar inputs_d] inputs_l
          (TLet (walker_fn, fix_term,
            TLet (zero_v, mk_value (VInt 0),
              TApp (TVar walker_fn,
                [TVar inputs_l; TVar zero_v])))))))

(** {2 read-input-datum-field lookup}

    Find the FIRST spending input at [hash_data_term] (matching
    payment credential), assert its resolved.datum is an inline
    [OutputDatum] (Constr 2 [Data]), and return the field at
    index [field_idx] of the inner Data Constr. The unwrap step
    is determined by [unwrap_op]:
      - [Some PUnIData] when caller expects an integer
      - [Some PUnBData] when caller expects a bytestring
      - [None] when caller expects the raw Data field
    Aborts via TError if no matching input is found, or if the
    matched input carries no inline datum.

    {b First-match semantics}: when MULTIPLE inputs at the
    target script-hash are spent in the same tx, this returns
    the first one in [txInfo.inputs] order. For the canonical
    treasury_withdrawal coupling this is safe — the partner
    validator (e.g. proposal_validator) runs independently on
    EVERY spending input at its script-hash, so a malicious
    rearrangement can't pair the treasury with a non-validated
    proposal. For a different two-script coupling where the
    partner validator's run-per-input invariant doesn't hold,
    the caller should either:
      - enforce a count-tx-inputs-at-script check on top
      - or use a unique asset/NFT pinning the intended partner
        UTxO and check it via SELECT REFERENCE-INPUT.

    Used by Phase 5 v5 treasury_withdrawal to read fields of the
    coupled proposal datum (PROP-STATE, PAYLOAD-HASH, etc.)
    directly from the proposal spending input. *)
let bounded_read_input_datum_field_lookup ctx
    ~hash_data_term ~field_idx ~unwrap_op limit =
  let txinfo_var = find_txinfo_var ctx in
  let inputs_d   = fresh_var "rid_bound_ins_d" in
  let inputs_l   = fresh_var "rid_bound_ins_l" in
  let hash_var   = fresh_var "rid_bound_hash_b" in
  let one_int    = fresh_var "rid_bound_one_t" in
  let two_int    = fresh_var "rid_bound_two_t" in

  let rec scan current_list remaining =
    if remaining <= 0 then
      mk_error "no input found at expected script-hash"
    else
      let head_in     = fresh_var "rid_bound_head" in
      let in_flds     = fresh_var "rid_bound_iflds" in
      let txout_d     = fresh_var "rid_bound_txout" in
      let to_flds     = fresh_var "rid_bound_toflds" in
      let addr_d      = fresh_var "rid_bound_addr" in
      let addr_flds   = fresh_var "rid_bound_aflds" in
      let cred_d      = fresh_var "rid_bound_cred" in
      let cred_pair   = fresh_var "rid_bound_cpair" in
      let cred_tag    = fresh_var "rid_bound_ctag" in
      let cred_flds   = fresh_var "rid_bound_cflds" in
      let actual_hash = fresh_var "rid_bound_ahash" in
      let datum_d     = fresh_var "rid_bound_dat_d" in
      let datum_pair  = fresh_var "rid_bound_dat_p" in
      let datum_tag   = fresh_var "rid_bound_dat_t" in
      let datum_flds  = fresh_var "rid_bound_dat_f" in
      let inline_d    = fresh_var "rid_bound_inl_d" in
      let inline_pair = fresh_var "rid_bound_inl_p" in
      let inline_flds = fresh_var "rid_bound_inl_f" in
      let target_d    = fresh_var "rid_bound_tgt_d" in
      let tail_lst    = fresh_var "rid_bound_tail" in
      let is_empty    = fresh_var "rid_bound_empty" in
      let is_script   = fresh_var "rid_bound_isscr" in
      let hash_eq     = fresh_var "rid_bound_hashe" in
      let is_inline   = fresh_var "rid_bound_isinl" in

      let k_empty = fresh_cont "rid_bound_empk" in
      let k_isscr = fresh_cont "rid_bound_iscr" in
      let k_match = fresh_cont "rid_bound_mtk" in
      let k_isinl = fresh_cont "rid_bound_inlk" in

      let continue =
        bind_primop PTailList [TVar current_list] tail_lst
          (scan tail_lst (remaining - 1))
      in
      let on_match =
        let return_target =
          match unwrap_op with
          | Some op ->
              let result_var = fresh_var "rid_bound_result" in
              bind_primop op [TVar target_d] result_var (TVar result_var)
          | None ->
              TVar target_d
        in
        access_field_at to_flds Cabol_common.Plutus_v3.TxOut.datum datum_d
          (bind_primop PUnConstrData [TVar datum_d] datum_pair
            (bind_primop PFstPair [TVar datum_pair] datum_tag
              (TLetCont (k_isinl, [is_inline],
                TIf (TVar is_inline,
                  bind_primop PSndPair [TVar datum_pair] datum_flds
                    (bind_primop PHeadList [TVar datum_flds] inline_d
                      (bind_primop PUnConstrData [TVar inline_d] inline_pair
                        (bind_primop PSndPair [TVar inline_pair] inline_flds
                          (access_field_at inline_flds field_idx target_d
                            return_target)))),
                  mk_error "matched input lacks inline datum"),
                TPrimApp (PEq,
                  [TVar datum_tag; TVar two_int], k_isinl)))))
      in
      let check_hash =
        bind_primop PSndPair [TVar cred_pair] cred_flds
          (bind_primop PHeadList [TVar cred_flds] actual_hash
            (TLetCont (k_match, [hash_eq],
              TIf (TVar hash_eq, on_match, continue),
              TPrimApp (PEqualsData,
                [TVar actual_hash; TVar hash_var], k_match))))
      in
      let inspect_credential =
        bind_primop PUnConstrData [TVar cred_d] cred_pair
          (bind_primop PFstPair [TVar cred_pair] cred_tag
            (TLetCont (k_isscr, [is_script],
              TIf (TVar is_script, check_hash, continue),
              TPrimApp (PEq,
                [TVar cred_tag; TVar one_int], k_isscr))))
      in
      let inspect_address =
        unpack_constr_fields addr_d addr_flds
          (access_field_at addr_flds 0 cred_d inspect_credential)
      in
      let inspect_resolved =
        unpack_constr_fields txout_d to_flds
          (access_field_at to_flds
             Cabol_common.Plutus_v3.TxOut.address addr_d
             inspect_address)
      in
      let inspect_head =
        bind_primop PHeadList [TVar current_list] head_in
          (unpack_constr_fields head_in in_flds
            (access_field_at in_flds 1 txout_d inspect_resolved))
      in
      TLetCont (k_empty, [is_empty],
        TIf (TVar is_empty,
             mk_error "no input found at expected script-hash",
             inspect_head),
        TPrimApp (PNullList, [TVar current_list], k_empty))
  in
  TLet (hash_var, hash_data_term,
    TLet (one_int, mk_value (VInt 1),
      TLet (two_int, mk_value (VInt 2),
        extract_txinfo_field_cached ctx txinfo_var
          Cabol_common.Plutus_v3.TxInfo.inputs inputs_d
          (bind_primop PUnListData [TVar inputs_d] inputs_l
            (scan inputs_l limit)))))

let read_input_datum_field_lookup ctx
    ~hash_data_term ~field_idx ~unwrap_op =
  match txinfo_occurs_bound ctx.linkage_records
          Cabol_common.Plutus_v3.TxInfo.inputs with
  | Some limit ->
      bounded_read_input_datum_field_lookup ctx
        ~hash_data_term ~field_idx ~unwrap_op limit
  | None ->
  let txinfo_var = find_txinfo_var ctx in
  let inputs_d   = fresh_var "rid_ins_d"   in
  let inputs_l   = fresh_var "rid_ins_l"   in
  let walker_fn  = fresh_var "rid_walker"  in
  let self_var   = fresh_var "rid_self"    in
  let lst_var    = fresh_var "rid_lst"     in

  let hash_var   = fresh_var "rid_hash_b"  in

  let head_in    = fresh_var "rid_head"    in
  let in_flds    = fresh_var "rid_iflds"   in
  let txout_d    = fresh_var "rid_txout"   in
  let to_flds    = fresh_var "rid_toflds"  in
  let addr_d     = fresh_var "rid_addr"    in
  let addr_flds  = fresh_var "rid_aflds"   in
  let cred_d     = fresh_var "rid_cred"    in
  let cred_pair  = fresh_var "rid_cpair"   in
  let cred_tag   = fresh_var "rid_ctag"    in
  let cred_flds  = fresh_var "rid_cflds"   in
  let actual_hash = fresh_var "rid_ahash"  in
  let datum_d    = fresh_var "rid_dat_d"   in
  let datum_pair = fresh_var "rid_dat_p"   in
  let datum_tag  = fresh_var "rid_dat_t"   in
  let datum_flds = fresh_var "rid_dat_f"   in
  let inline_d   = fresh_var "rid_inl_d"   in
  let inline_pair = fresh_var "rid_inl_p"  in
  let inline_flds = fresh_var "rid_inl_f"  in
  let target_d   = fresh_var "rid_tgt_d"   in
  let tail_lst   = fresh_var "rid_tail"    in
  let is_empty   = fresh_var "rid_empty"   in
  let is_script  = fresh_var "rid_isscr"   in
  let hash_eq    = fresh_var "rid_hashe"   in
  let is_inline  = fresh_var "rid_isinl"   in
  let one_int    = fresh_var "rid_one_t"   in
  let two_int    = fresh_var "rid_two_t"   in

  let k_empty    = fresh_cont "rid_empk"   in
  let k_isscr    = fresh_cont "rid_iscr"   in
  let k_match    = fresh_cont "rid_mtk"    in
  let k_isinl    = fresh_cont "rid_inlk"   in

  let recurse_tail =
    bind_primop PTailList [TVar lst_var] tail_lst
      (TApp (TVar self_var, [TVar tail_lst]))
  in
  let on_match =
    let return_target =
      match unwrap_op with
      | Some op ->
          let result_var = fresh_var "rid_result" in
          bind_primop op [TVar target_d] result_var (TVar result_var)
      | None ->
          TVar target_d
    in
    (* resolved.datum is at TxOut field 2 — descend via to_flds. *)
    access_field_at to_flds Cabol_common.Plutus_v3.TxOut.datum datum_d
      (bind_primop PUnConstrData [TVar datum_d] datum_pair
        (bind_primop PFstPair [TVar datum_pair] datum_tag
          (TLet (two_int, mk_value (VInt 2),
            TLetCont (k_isinl, [is_inline],
              TIf (TVar is_inline,
                bind_primop PSndPair [TVar datum_pair] datum_flds
                  (bind_primop PHeadList [TVar datum_flds] inline_d
                    (bind_primop PUnConstrData [TVar inline_d] inline_pair
                      (bind_primop PSndPair [TVar inline_pair] inline_flds
                        (access_field_at inline_flds field_idx target_d
                          return_target)))),
                mk_error "matched input lacks inline datum"),
              TPrimApp (PEq, [TVar datum_tag; TVar two_int], k_isinl))))))
  in
  let check_hash =
    bind_primop PSndPair [TVar cred_pair] cred_flds
      (bind_primop PHeadList [TVar cred_flds] actual_hash
        (TLetCont (k_match, [hash_eq],
          TIf (TVar hash_eq, on_match, recurse_tail),
          TPrimApp (PEqualsData,
            [TVar actual_hash; TVar hash_var], k_match))))
  in
  let inspect_head =
    bind_primop PHeadList [TVar lst_var] head_in
      (unpack_constr_fields head_in in_flds
        (access_field_at in_flds 1 txout_d
          (unpack_constr_fields txout_d to_flds
            (access_field_at to_flds
               Cabol_common.Plutus_v3.TxOut.address addr_d
              (unpack_constr_fields addr_d addr_flds
                (access_field_at addr_flds 0 cred_d
                  (bind_primop PUnConstrData [TVar cred_d] cred_pair
                    (bind_primop PFstPair [TVar cred_pair] cred_tag
                      (TLet (one_int, mk_value (VInt 1),
                        TLetCont (k_isscr, [is_script],
                          TIf (TVar is_script, check_hash, recurse_tail),
                          TPrimApp (PEq,
                            [TVar cred_tag; TVar one_int], k_isscr))))))))))))
  in
  let walker_body =
    TLetCont (k_empty, [is_empty],
      TIf (TVar is_empty,
           mk_error "no input found at expected script-hash",
           inspect_head),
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
  TLet (hash_var, hash_data_term,
    extract_txinfo_field_cached ctx txinfo_var
      Cabol_common.Plutus_v3.TxInfo.inputs inputs_d
      (bind_primop PUnListData [TVar inputs_d] inputs_l
        (TLet (walker_fn, fix_term,
          TApp (TVar walker_fn, [TVar inputs_l])))))

(** {2 read-reference-input-datum-field lookup}

    Symmetric to [read_input_datum_field_lookup] but iterates
    [txInfo.referenceInputs] (V3 field 1) instead of
    [txInfo.inputs] (field 0). Reference inputs share the
    same TxInInfo structure (Constr 0 [TxOutRef, TxOut]) so
    everything below the field-selection step is identical to
    the input variant.

    Canonical use: oracle reads. An oracle UTxO sits at some
    oracle script; its datum exposes the current price (or
    other off-chain data). The consumer adds that UTxO as a
    REFERENCE input (it stays on chain — not spent) and the
    validator destructures the datum to read the price.

    Compared to spending the oracle UTxO this preserves the
    oracle's state across many concurrent consumers in the
    same epoch — exactly the deterministic-fee, parallel-tx
    pattern Cardano requires. *)
let bounded_read_reference_input_datum_field_lookup ctx
    ~hash_data_term ~field_idx ~unwrap_op limit =
  let txinfo_var = find_txinfo_var ctx in
  let inputs_d   = fresh_var "rrid_bound_ins_d" in
  let inputs_l   = fresh_var "rrid_bound_ins_l" in
  let hash_var   = fresh_var "rrid_bound_hash_b" in
  let one_int    = fresh_var "rrid_bound_one_t" in
  let two_int    = fresh_var "rrid_bound_two_t" in

  let rec scan current_list remaining =
    if remaining <= 0 then
      mk_error "no reference input found at expected script-hash"
    else
      let head_in     = fresh_var "rrid_bound_head" in
      let in_flds     = fresh_var "rrid_bound_iflds" in
      let txout_d     = fresh_var "rrid_bound_txout" in
      let to_flds     = fresh_var "rrid_bound_toflds" in
      let addr_d      = fresh_var "rrid_bound_addr" in
      let addr_flds   = fresh_var "rrid_bound_aflds" in
      let cred_d      = fresh_var "rrid_bound_cred" in
      let cred_pair   = fresh_var "rrid_bound_cpair" in
      let cred_tag    = fresh_var "rrid_bound_ctag" in
      let cred_flds   = fresh_var "rrid_bound_cflds" in
      let actual_hash = fresh_var "rrid_bound_ahash" in
      let datum_d     = fresh_var "rrid_bound_dat_d" in
      let datum_pair  = fresh_var "rrid_bound_dat_p" in
      let datum_tag   = fresh_var "rrid_bound_dat_t" in
      let datum_flds  = fresh_var "rrid_bound_dat_f" in
      let inline_d    = fresh_var "rrid_bound_inl_d" in
      let inline_pair = fresh_var "rrid_bound_inl_p" in
      let inline_flds = fresh_var "rrid_bound_inl_f" in
      let target_d    = fresh_var "rrid_bound_tgt_d" in
      let tail_lst    = fresh_var "rrid_bound_tail" in
      let is_empty    = fresh_var "rrid_bound_empty" in
      let is_script   = fresh_var "rrid_bound_isscr" in
      let hash_eq     = fresh_var "rrid_bound_hashe" in
      let is_inline   = fresh_var "rrid_bound_isinl" in

      let k_empty = fresh_cont "rrid_bound_empk" in
      let k_isscr = fresh_cont "rrid_bound_iscr" in
      let k_match = fresh_cont "rrid_bound_mtk" in
      let k_isinl = fresh_cont "rrid_bound_inlk" in

      let continue =
        bind_primop PTailList [TVar current_list] tail_lst
          (scan tail_lst (remaining - 1))
      in
      let on_match =
        let return_target =
          match unwrap_op with
          | Some op ->
              let result_var = fresh_var "rrid_bound_result" in
              bind_primop op [TVar target_d] result_var (TVar result_var)
          | None ->
              TVar target_d
        in
        access_field_at to_flds Cabol_common.Plutus_v3.TxOut.datum datum_d
          (bind_primop PUnConstrData [TVar datum_d] datum_pair
            (bind_primop PFstPair [TVar datum_pair] datum_tag
              (TLetCont (k_isinl, [is_inline],
                TIf (TVar is_inline,
                  bind_primop PSndPair [TVar datum_pair] datum_flds
                    (bind_primop PHeadList [TVar datum_flds] inline_d
                      (bind_primop PUnConstrData [TVar inline_d] inline_pair
                        (bind_primop PSndPair [TVar inline_pair] inline_flds
                          (access_field_at inline_flds field_idx target_d
                            return_target)))),
                  mk_error "matched reference input lacks inline datum"),
                TPrimApp (PEq,
                  [TVar datum_tag; TVar two_int], k_isinl)))))
      in
      let check_hash =
        bind_primop PSndPair [TVar cred_pair] cred_flds
          (bind_primop PHeadList [TVar cred_flds] actual_hash
            (TLetCont (k_match, [hash_eq],
              TIf (TVar hash_eq, on_match, continue),
              TPrimApp (PEqualsData,
                [TVar actual_hash; TVar hash_var], k_match))))
      in
      let inspect_credential =
        bind_primop PUnConstrData [TVar cred_d] cred_pair
          (bind_primop PFstPair [TVar cred_pair] cred_tag
            (TLetCont (k_isscr, [is_script],
              TIf (TVar is_script, check_hash, continue),
              TPrimApp (PEq,
                [TVar cred_tag; TVar one_int], k_isscr))))
      in
      let inspect_address =
        unpack_constr_fields addr_d addr_flds
          (access_field_at addr_flds 0 cred_d inspect_credential)
      in
      let inspect_resolved =
        unpack_constr_fields txout_d to_flds
          (access_field_at to_flds
             Cabol_common.Plutus_v3.TxOut.address addr_d
             inspect_address)
      in
      let inspect_head =
        bind_primop PHeadList [TVar current_list] head_in
          (unpack_constr_fields head_in in_flds
            (access_field_at in_flds 1 txout_d inspect_resolved))
      in
      TLetCont (k_empty, [is_empty],
        TIf (TVar is_empty,
             mk_error "no reference input found at expected script-hash",
             inspect_head),
        TPrimApp (PNullList, [TVar current_list], k_empty))
  in
  TLet (hash_var, hash_data_term,
    TLet (one_int, mk_value (VInt 1),
      TLet (two_int, mk_value (VInt 2),
        extract_txinfo_field_cached ctx txinfo_var
          Cabol_common.Plutus_v3.TxInfo.reference_inputs inputs_d
          (bind_primop PUnListData [TVar inputs_d] inputs_l
            (scan inputs_l limit)))))

let read_reference_input_datum_field_lookup ctx
    ~hash_data_term ~field_idx ~unwrap_op =
  match txinfo_occurs_bound ctx.linkage_records
          Cabol_common.Plutus_v3.TxInfo.reference_inputs with
  | Some limit ->
      bounded_read_reference_input_datum_field_lookup ctx
        ~hash_data_term ~field_idx ~unwrap_op limit
  | None ->
  let txinfo_var = find_txinfo_var ctx in
  let inputs_d   = fresh_var "rrid_ins_d"   in
  let inputs_l   = fresh_var "rrid_ins_l"   in
  let walker_fn  = fresh_var "rrid_walker"  in
  let self_var   = fresh_var "rrid_self"    in
  let lst_var    = fresh_var "rrid_lst"     in

  let hash_var   = fresh_var "rrid_hash_b"  in

  let head_in    = fresh_var "rrid_head"    in
  let in_flds    = fresh_var "rrid_iflds"   in
  let txout_d    = fresh_var "rrid_txout"   in
  let to_flds    = fresh_var "rrid_toflds"  in
  let addr_d     = fresh_var "rrid_addr"    in
  let addr_flds  = fresh_var "rrid_aflds"   in
  let cred_d     = fresh_var "rrid_cred"    in
  let cred_pair  = fresh_var "rrid_cpair"   in
  let cred_tag   = fresh_var "rrid_ctag"    in
  let cred_flds  = fresh_var "rrid_cflds"   in
  let actual_hash = fresh_var "rrid_ahash"  in
  let datum_d    = fresh_var "rrid_dat_d"   in
  let datum_pair = fresh_var "rrid_dat_p"   in
  let datum_tag  = fresh_var "rrid_dat_t"   in
  let datum_flds = fresh_var "rrid_dat_f"   in
  let inline_d   = fresh_var "rrid_inl_d"   in
  let inline_pair = fresh_var "rrid_inl_p"  in
  let inline_flds = fresh_var "rrid_inl_f"  in
  let target_d   = fresh_var "rrid_tgt_d"   in
  let tail_lst   = fresh_var "rrid_tail"    in
  let is_empty   = fresh_var "rrid_empty"   in
  let is_script  = fresh_var "rrid_isscr"   in
  let hash_eq    = fresh_var "rrid_hashe"   in
  let is_inline  = fresh_var "rrid_isinl"   in
  let one_int    = fresh_var "rrid_one_t"   in
  let two_int    = fresh_var "rrid_two_t"   in

  let k_empty    = fresh_cont "rrid_empk"   in
  let k_isscr    = fresh_cont "rrid_iscr"   in
  let k_match    = fresh_cont "rrid_mtk"    in
  let k_isinl    = fresh_cont "rrid_inlk"   in

  let recurse_tail =
    bind_primop PTailList [TVar lst_var] tail_lst
      (TApp (TVar self_var, [TVar tail_lst]))
  in
  let on_match =
    let return_target =
      match unwrap_op with
      | Some op ->
          let result_var = fresh_var "rrid_result" in
          bind_primop op [TVar target_d] result_var (TVar result_var)
      | None ->
          TVar target_d
    in
    access_field_at to_flds Cabol_common.Plutus_v3.TxOut.datum datum_d
      (bind_primop PUnConstrData [TVar datum_d] datum_pair
        (bind_primop PFstPair [TVar datum_pair] datum_tag
          (TLet (two_int, mk_value (VInt 2),
            TLetCont (k_isinl, [is_inline],
              TIf (TVar is_inline,
                bind_primop PSndPair [TVar datum_pair] datum_flds
                  (bind_primop PHeadList [TVar datum_flds] inline_d
                    (bind_primop PUnConstrData [TVar inline_d] inline_pair
                      (bind_primop PSndPair [TVar inline_pair] inline_flds
                        (access_field_at inline_flds field_idx target_d
                          return_target)))),
                mk_error "matched reference input lacks inline datum"),
              TPrimApp (PEq, [TVar datum_tag; TVar two_int], k_isinl))))))
  in
  let check_hash =
    bind_primop PSndPair [TVar cred_pair] cred_flds
      (bind_primop PHeadList [TVar cred_flds] actual_hash
        (TLetCont (k_match, [hash_eq],
          TIf (TVar hash_eq, on_match, recurse_tail),
          TPrimApp (PEqualsData,
            [TVar actual_hash; TVar hash_var], k_match))))
  in
  let inspect_head =
    bind_primop PHeadList [TVar lst_var] head_in
      (unpack_constr_fields head_in in_flds
        (access_field_at in_flds 1 txout_d
          (unpack_constr_fields txout_d to_flds
            (access_field_at to_flds
               Cabol_common.Plutus_v3.TxOut.address addr_d
              (unpack_constr_fields addr_d addr_flds
                (access_field_at addr_flds 0 cred_d
                  (bind_primop PUnConstrData [TVar cred_d] cred_pair
                    (bind_primop PFstPair [TVar cred_pair] cred_tag
                      (TLet (one_int, mk_value (VInt 1),
                        TLetCont (k_isscr, [is_script],
                          TIf (TVar is_script, check_hash, recurse_tail),
                          TPrimApp (PEq,
                            [TVar cred_tag; TVar one_int], k_isscr))))))))))))
  in
  let walker_body =
    TLetCont (k_empty, [is_empty],
      TIf (TVar is_empty,
           mk_error "no reference input found at expected script-hash",
           inspect_head),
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
  TLet (hash_var, hash_data_term,
    extract_txinfo_field_cached ctx txinfo_var
      Cabol_common.Plutus_v3.TxInfo.reference_inputs inputs_d
      (bind_primop PUnListData [TVar inputs_d] inputs_l
        (TLet (walker_fn, fix_term,
          TApp (TVar walker_fn, [TVar inputs_l])))))

(** [read-attested-datum-field outref field-index] — datum field read
    of the input selected by TxOutRef (Wave 3e-1, CAP-04/CU-212 accept).
    The natural sibling of the script-hash-keyed datum-field family,
    keyed by the full TxOutRef Data (Constr 0 [txid, index]) instead:
    the walker compares each entry's field-0 outref with [PEqualsData]
    (the contract passes e.g. CURRENT-SPENDING-UTXO). First match wins;
    no match, a non-inline datum, or a malformed shape fails closed.
    Unbounded fix walk (no LINKAGE OCCURS bound variant); a declared
    bound is simply not consulted. *)
let read_attested_datum_field_lookup ctx
    ~outref_data_term ~field_idx ~unwrap_op =
  let txinfo_var = find_txinfo_var ctx in
  let inputs_d   = fresh_var "rad_ins_d"   in
  let inputs_l   = fresh_var "rad_ins_l"   in
  let walker_fn  = fresh_var "rad_walker"  in
  let self_var   = fresh_var "rad_self"    in
  let lst_var    = fresh_var "rad_lst"     in

  let ref_var   = fresh_var "rad_ref_b"  in

  let head_in    = fresh_var "rad_head"    in
  let in_flds    = fresh_var "rad_iflds"   in
  let entry_ref  = fresh_var "rad_eref"    in
  let txout_d    = fresh_var "rad_txout"   in
  let to_flds    = fresh_var "rad_toflds"  in
  let datum_d    = fresh_var "rad_dat_d"   in
  let datum_pair = fresh_var "rad_dat_p"   in
  let datum_tag  = fresh_var "rad_dat_t"   in
  let datum_flds = fresh_var "rad_dat_f"   in
  let inline_d   = fresh_var "rad_inl_d"   in
  let inline_pair = fresh_var "rad_inl_p"  in
  let inline_flds = fresh_var "rad_inl_f"  in
  let target_d   = fresh_var "rad_tgt_d"   in
  let tail_lst   = fresh_var "rad_tail"    in
  let is_empty   = fresh_var "rad_empty"   in
  let is_inline  = fresh_var "rad_isinl"   in
  let ref_match  = fresh_var "rad_mtch"    in
  let two_int    = fresh_var "rad_two_t"   in

  let k_empty    = fresh_cont "rad_empk"   in
  let k_match    = fresh_cont "rad_mtk"    in
  let k_isinl    = fresh_cont "rad_inlk"   in

  let recurse_tail =
    bind_primop PTailList [TVar lst_var] tail_lst
      (TApp (TVar self_var, [TVar tail_lst]))
  in
  let on_match =
    let return_target =
      match unwrap_op with
      | Some op ->
          let result_var = fresh_var "rad_result" in
          bind_primop op [TVar target_d] result_var (TVar result_var)
      | None ->
          TVar target_d
    in
    access_field_at in_flds 1 txout_d
      (unpack_constr_fields txout_d to_flds
        (access_field_at to_flds Cabol_common.Plutus_v3.TxOut.datum datum_d
          (bind_primop PUnConstrData [TVar datum_d] datum_pair
            (bind_primop PFstPair [TVar datum_pair] datum_tag
              (TLet (two_int, mk_value (VInt 2),
                TLetCont (k_isinl, [is_inline],
                  TIf (TVar is_inline,
                    bind_primop PSndPair [TVar datum_pair] datum_flds
                      (bind_primop PHeadList [TVar datum_flds] inline_d
                        (bind_primop PUnConstrData [TVar inline_d] inline_pair
                          (bind_primop PSndPair [TVar inline_pair] inline_flds
                            (access_field_at inline_flds field_idx target_d
                              return_target)))),
                    mk_error "attested input lacks inline datum"),
                  TPrimApp (PEq, [TVar datum_tag; TVar two_int], k_isinl))))))))
  in
  let inspect_head =
    bind_primop PHeadList [TVar lst_var] head_in
      (unpack_constr_fields head_in in_flds
        (access_field_at in_flds 0 entry_ref
          (TLetCont (k_match, [ref_match],
            TIf (TVar ref_match, on_match, recurse_tail),
            TPrimApp (PEqualsData,
              [TVar entry_ref; TVar ref_var], k_match)))))
  in
  let walker_body =
    TLetCont (k_empty, [is_empty],
      TIf (TVar is_empty,
        mk_error "no attested input found at expected outref",
        inspect_head),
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
  TLet (ref_var, outref_data_term,
    extract_txinfo_field_cached ctx txinfo_var
      Cabol_common.Plutus_v3.TxInfo.inputs inputs_d
      (bind_primop PUnListData [TVar inputs_d] inputs_l
        (TLet (walker_fn, fix_term,
          TApp (TVar walker_fn, [TVar inputs_l])))))

(** {2 Output-side mirrors of the input-side walkers}

    Symmetric helpers that fold over [txInfo.outputs] instead of
    [txInfo.inputs]. The CABOL surface exposes them as:

      CALL "count-tx-outputs-at-script" USING hash      RETURNING N.
      CALL "sum-output-value-at-script" USING hash p n  RETURNING amt.
      CALL "read-output-datum-field-int"   USING hash i RETURNING v.
      CALL "read-output-datum-field-bytes" USING hash i RETURNING v.

    Differences from the input-side helpers:
      - iterate field 2 (outputs) of txInfo, not field 0
      - outputs are directly [TxOut = Constr 0 [Addr, Value,
        Datum, RefScript]] — no TxInInfo wrapper, so we skip
        the [access_field_at in_flds 1 txout_d] step. *)

(** count-tx-outputs-at-script: int count of outputs whose
    address has a ScriptCredential matching [hash_data_term]. *)
let bounded_count_outputs_at_script_lookup ctx ~hash_data_term limit =
  let txinfo_var = find_txinfo_var ctx in
  let outs_d = fresh_var "cto_bound_outs_d" in
  let outs_l = fresh_var "cto_bound_outs_l" in
  let zero_v = fresh_var "cto_bound_zero" in
  let one_v = fresh_var "cto_bound_one" in
  let hash_var = fresh_var "cto_bound_hash_b" in
  let script_cred = fresh_var "cto_bound_script_cred" in

  let rec scan current_list remaining acc_term =
    if remaining <= 0 then acc_term
    else
      let head_out = fresh_var "cto_bound_head" in
      let to_flds = fresh_var "cto_bound_toflds" in
      let addr_d = fresh_var "cto_bound_addr" in
      let addr_flds = fresh_var "cto_bound_aflds" in
      let cred_d = fresh_var "cto_bound_cred" in
      let new_acc = fresh_var "cto_bound_acc1" in
      let tail_lst = fresh_var "cto_bound_tail" in
      let delta = fresh_var "cto_bound_delta" in
      let is_empty = fresh_var "cto_bound_empty" in
      let cred_eq = fresh_var "cto_bound_credeq" in

      let k_empty = fresh_cont "cto_bound_empk" in
      let k_add = fresh_cont "cto_bound_addk" in

      let after_add =
        if remaining = 1 then
          TVar new_acc
        else
          bind_primop PTailList [TVar current_list] tail_lst
            (scan tail_lst (remaining - 1) (TVar new_acc))
      in
      let continue_after_delta =
        TLetCont (k_add, [new_acc],
          after_add,
          TPrimApp (PAdd, [acc_term; TVar delta], k_add))
      in
      let with_delta delta_term =
        TLet (delta, delta_term, continue_after_delta)
      in
      let check_credential_delta =
        script_credential_equals cred_d script_cred cred_eq
          (TIf (TVar cred_eq, TVar one_v, TVar zero_v))
      in
      let inspect_head_delta =
        bind_primop PHeadList [TVar current_list] head_out
          (unpack_constr_fields head_out to_flds
            (access_field_at to_flds
               Cabol_common.Plutus_v3.TxOut.address addr_d
              (unpack_constr_fields addr_d addr_flds
                (access_field_at addr_flds 0 cred_d
                  check_credential_delta))))
      in
      let inspect_head =
        with_delta inspect_head_delta
      in
      TLetCont (k_empty, [is_empty],
        TIf (TVar is_empty, acc_term, inspect_head),
        TPrimApp (PNullList, [TVar current_list], k_empty))
  in
  with_script_credential ctx ~hash_data_term ~hash_var ~script_cred
    (TLet (one_v, mk_value (VInt 1),
      with_txinfo_list_field ctx txinfo_var
        Cabol_common.Plutus_v3.TxInfo.outputs outs_d outs_l
        (TLet (zero_v, mk_value (VInt 0),
          scan outs_l limit (TVar zero_v)))))

let count_outputs_at_script_lookup ctx ~hash_data_term =
  match txinfo_occurs_bound ctx.linkage_records
          Cabol_common.Plutus_v3.TxInfo.outputs with
  | Some limit ->
      bounded_count_outputs_at_script_lookup ctx ~hash_data_term limit
  | None ->
  let txinfo_var = find_txinfo_var ctx in
  let outs_d     = fresh_var "cto_outs_d"  in
  let outs_l     = fresh_var "cto_outs_l"  in
  let walker_fn  = fresh_var "cto_walker"  in
  let self_var   = fresh_var "cto_self"    in
  let lst_var    = fresh_var "cto_lst"     in
  let acc_var    = fresh_var "cto_acc"     in
  let zero_v     = fresh_var "cto_zero"    in
  let one_v      = fresh_var "cto_one"     in

  let head_out   = fresh_var "cto_head"    in
  let to_flds    = fresh_var "cto_toflds"  in
  let addr_d     = fresh_var "cto_addr"    in
  let addr_flds  = fresh_var "cto_aflds"   in
  let cred_d     = fresh_var "cto_cred"    in
  let cred_pair  = fresh_var "cto_cpair"   in
  let cred_tag   = fresh_var "cto_ctag"    in
  let cred_flds  = fresh_var "cto_cflds"   in
  let actual_hash = fresh_var "cto_hash"   in
  let new_acc    = fresh_var "cto_acc1"    in
  let tail_lst   = fresh_var "cto_tail"    in
  let is_empty   = fresh_var "cto_empty"   in
  let is_script  = fresh_var "cto_isscr"   in
  let hash_eq    = fresh_var "cto_hashe"   in
  let one_int    = fresh_var "cto_scrone"  in
  let hash_var   = fresh_var "cto_hash_b"  in

  let k_empty    = fresh_cont "cto_empk"   in
  let k_isscr    = fresh_cont "cto_iscr"   in
  let k_match    = fresh_cont "cto_mtk"    in
  let k_add      = fresh_cont "cto_addk"   in

  let recurse_with acc_term =
    bind_primop PTailList [TVar lst_var] tail_lst
      (TApp (TVar self_var, [TVar tail_lst; acc_term]))
  in
  let on_hash_match =
    TLetCont (k_add, [new_acc],
      recurse_with (TVar new_acc),
      TPrimApp (PAdd, [TVar acc_var; TVar one_v], k_add))
  in
  let check_hash =
    bind_primop PSndPair [TVar cred_pair] cred_flds
      (bind_primop PHeadList [TVar cred_flds] actual_hash
        (TLetCont (k_match, [hash_eq],
          TIf (TVar hash_eq, on_hash_match, recurse_with (TVar acc_var)),
          TPrimApp (PEqualsData,
            [TVar actual_hash; TVar hash_var], k_match))))
  in
  let inspect_head =
    bind_primop PHeadList [TVar lst_var] head_out
      (unpack_constr_fields head_out to_flds
        (access_field_at to_flds
           Cabol_common.Plutus_v3.TxOut.address addr_d
          (unpack_constr_fields addr_d addr_flds
            (access_field_at addr_flds 0 cred_d
              (bind_primop PUnConstrData [TVar cred_d] cred_pair
                (bind_primop PFstPair [TVar cred_pair] cred_tag
                  (TLet (one_int, mk_value (VInt 1),
                    TLetCont (k_isscr, [is_script],
                      TIf (TVar is_script, check_hash,
                           recurse_with (TVar acc_var)),
                      TPrimApp (PEq,
                        [TVar cred_tag; TVar one_int], k_isscr)))))))))) in
  let walker_body =
    TLetCont (k_empty, [is_empty],
      TIf (TVar is_empty, TVar acc_var, inspect_head),
      TPrimApp (PNullList, [TVar lst_var], k_empty))
  in
  let fix_term =
    TApp (TValue (VBuiltin "fix"), [
      TApp (TValue (VBuiltin "lambda"), [
        TVar self_var;
        TApp (TValue (VBuiltin "lambda"), [
          TVar lst_var;
          TApp (TValue (VBuiltin "lambda"), [
            TVar acc_var;
            walker_body])])])])
  in
  TLet (hash_var, hash_data_term,
    TLet (one_v, mk_value (VInt 1),
      with_txinfo_list_field ctx txinfo_var
        Cabol_common.Plutus_v3.TxInfo.outputs outs_d outs_l
        (TLet (walker_fn, fix_term,
          TLet (zero_v, mk_value (VInt 0),
            TApp (TVar walker_fn, [TVar outs_l; TVar zero_v]))))))

let bounded_outputs_at_script_count_is_limit_lookup ctx ~hash_data_term limit =
  let txinfo_var = find_txinfo_var ctx in
  let outs_d = fresh_var "cto_exact_outs_d" in
  let outs_l = fresh_var "cto_exact_outs_l" in
  let hash_var = fresh_var "cto_exact_hash_b" in
  let script_cred = fresh_var "cto_exact_script_cred" in

  let rec scan current_list remaining =
    if remaining <= 0 then mk_value (VBool true)
    else
      let head_out = fresh_var "cto_exact_head" in
      let to_flds = fresh_var "cto_exact_toflds" in
      let addr_d = fresh_var "cto_exact_addr" in
      let addr_flds = fresh_var "cto_exact_aflds" in
      let cred_d = fresh_var "cto_exact_cred" in
      let tail_lst = fresh_var "cto_exact_tail" in
      let matched = fresh_var "cto_exact_match" in
      let is_empty = fresh_var "cto_exact_empty" in
      let cred_eq = fresh_var "cto_exact_credeq" in

      let k_empty = fresh_cont "cto_exact_empk" in

      let continue_tail =
        if remaining = 1 then
          mk_value (VBool true)
        else
          bind_primop PTailList [TVar current_list] tail_lst
            (scan tail_lst (remaining - 1))
      in
      let check_credential_match =
        script_credential_equals cred_d script_cred cred_eq (TVar cred_eq)
      in
      let inspect_head_match =
        bind_primop PHeadList [TVar current_list] head_out
          (unpack_constr_fields head_out to_flds
            (access_field_at to_flds
               Cabol_common.Plutus_v3.TxOut.address addr_d
              (unpack_constr_fields addr_d addr_flds
                (access_field_at addr_flds 0 cred_d
                  check_credential_match))))
      in
      TLetCont (k_empty, [is_empty],
        TIf (TVar is_empty,
          mk_value (VBool false),
          TLet (matched, inspect_head_match,
            TIf (TVar matched, continue_tail, mk_value (VBool false)))),
        TPrimApp (PNullList, [TVar current_list], k_empty))
  in
  with_script_credential ctx ~hash_data_term ~hash_var ~script_cred
    (with_txinfo_list_field ctx txinfo_var
      Cabol_common.Plutus_v3.TxInfo.outputs outs_d outs_l
      (scan outs_l limit))

let output_zero_at_script_exact_one_guard_with_fields ctx ~hash_data_term
    ~fields_var ~success_term ~failure_term =
  let txinfo_var = find_txinfo_var ctx in
  let outs_d = fresh_var "cto_exact1_outs_d" in
  let outs_l = fresh_var "cto_exact1_outs_l" in
  let hash_var = fresh_var "cto_exact1_hash_b" in
  let script_cred = fresh_var "cto_exact1_script_cred" in
  let head_out = fresh_var "cto_exact1_head" in
  let addr_d = fresh_var "cto_exact1_addr" in
  let addr_flds = fresh_var "cto_exact1_aflds" in
  let cred_d = fresh_var "cto_exact1_cred" in
  let is_empty = fresh_var "cto_exact1_empty" in
  let cred_eq = fresh_var "cto_exact1_credeq" in
  let k_empty = fresh_cont "cto_exact1_empk" in

  let check_head =
    bind_primop PHeadList [TVar outs_l] head_out
      (unpack_constr_fields head_out fields_var
        (access_field_at fields_var
           Cabol_common.Plutus_v3.TxOut.address addr_d
          (unpack_constr_fields addr_d addr_flds
            (access_field_at addr_flds 0 cred_d
              (script_credential_equals cred_d script_cred cred_eq
                (TIf (TVar cred_eq, success_term, failure_term)))))))
  in
  with_script_credential ctx ~hash_data_term ~hash_var ~script_cred
    (with_txinfo_list_field ctx txinfo_var
      Cabol_common.Plutus_v3.TxInfo.outputs outs_d outs_l
      (TLetCont (k_empty, [is_empty],
        TIf (TVar is_empty, failure_term, check_head),
        TPrimApp (PNullList, [TVar outs_l], k_empty))))

let bounded_outputs_at_script_count_equals_lookup ctx ~hash_data_term
    ~expected limit =
  if expected = limit then
    bounded_outputs_at_script_count_is_limit_lookup ctx ~hash_data_term limit
  else if expected = 0 then
    let txinfo_var = find_txinfo_var ctx in
    let outs_d = fresh_var "cto_eq_outs_d" in
    let outs_l = fresh_var "cto_eq_outs_l" in
    let hash_var = fresh_var "cto_eq_hash_b" in
    let script_cred = fresh_var "cto_eq_script_cred" in

    let rec scan current_list remaining =
      if remaining <= 0 then mk_value (VBool true)
      else
        let head_out = fresh_var "cto_eq_head" in
        let to_flds = fresh_var "cto_eq_toflds" in
        let addr_d = fresh_var "cto_eq_addr" in
        let addr_flds = fresh_var "cto_eq_aflds" in
        let cred_d = fresh_var "cto_eq_cred" in
        let tail_lst = fresh_var "cto_eq_tail" in
        let matched = fresh_var "cto_eq_match" in
        let is_empty = fresh_var "cto_eq_empty" in
        let cred_eq = fresh_var "cto_eq_credeq" in

        let k_empty = fresh_cont "cto_eq_empk" in

        let continue_tail =
          if remaining = 1 then
            mk_value (VBool true)
          else
            bind_primop PTailList [TVar current_list] tail_lst
              (scan tail_lst (remaining - 1))
        in
        let check_credential_match =
          script_credential_equals cred_d script_cred cred_eq (TVar cred_eq)
        in
        let inspect_head_match =
          bind_primop PHeadList [TVar current_list] head_out
            (unpack_constr_fields head_out to_flds
              (access_field_at to_flds
                 Cabol_common.Plutus_v3.TxOut.address addr_d
                (unpack_constr_fields addr_d addr_flds
                  (access_field_at addr_flds 0 cred_d
                    check_credential_match))))
        in
        TLetCont (k_empty, [is_empty],
          TIf (TVar is_empty,
            mk_value (VBool true),
            TLet (matched, inspect_head_match,
              TIf (TVar matched, mk_value (VBool false), continue_tail))),
          TPrimApp (PNullList, [TVar current_list], k_empty))
    in
    with_script_credential ctx ~hash_data_term ~hash_var ~script_cred
      (with_txinfo_list_field ctx txinfo_var
        Cabol_common.Plutus_v3.TxInfo.outputs outs_d outs_l
        (scan outs_l limit))
  else if expected = 1 then
    let txinfo_var = find_txinfo_var ctx in
    let outs_d = fresh_var "cto_one2_outs_d" in
    let outs_l = fresh_var "cto_one2_outs_l" in
    let hash_var = fresh_var "cto_one2_hash_b" in
    let script_cred = fresh_var "cto_one2_script_cred" in

    let head_matches current_list =
      let head_out = fresh_var "cto_one2_head" in
      let to_flds = fresh_var "cto_one2_toflds" in
      let addr_d = fresh_var "cto_one2_addr" in
      let addr_flds = fresh_var "cto_one2_aflds" in
      let cred_d = fresh_var "cto_one2_cred" in
      let cred_eq = fresh_var "cto_one2_credeq" in

      let check_credential_match =
        script_credential_equals cred_d script_cred cred_eq (TVar cred_eq)
      in
      bind_primop PHeadList [TVar current_list] head_out
        (unpack_constr_fields head_out to_flds
          (access_field_at to_flds
             Cabol_common.Plutus_v3.TxOut.address addr_d
            (unpack_constr_fields addr_d addr_flds
              (access_field_at addr_flds 0 cred_d
                check_credential_match))))
    in
    let rec scan current_list remaining seen_term =
      if remaining <= 0 then seen_term
      else
        let is_empty = fresh_var "cto_one2_empty" in
        let matched = fresh_var "cto_one2_match" in
        let tail_l = fresh_var "cto_one2_tail" in
        let k_empty = fresh_cont "cto_one2_empk" in
        let k_tail = fresh_cont "cto_one2_tailk" in
        let continue_tail next_seen =
          if remaining = 1 then
            next_seen
          else
            TLetCont (k_tail, [tail_l],
              scan tail_l (remaining - 1) next_seen,
              TPrimApp (PTailList, [TVar current_list], k_tail))
        in
        TLetCont (k_empty, [is_empty],
          TIf (TVar is_empty,
            seen_term,
            TLet (matched, head_matches current_list,
              TIf (TVar matched,
                TIf (seen_term,
                  mk_value (VBool false),
                  continue_tail (mk_value (VBool true))),
                continue_tail seen_term))),
          TPrimApp (PNullList, [TVar current_list], k_empty))
    in
    with_script_credential ctx ~hash_data_term ~hash_var ~script_cred
      (with_txinfo_list_field ctx txinfo_var
        Cabol_common.Plutus_v3.TxInfo.outputs outs_d outs_l
        (scan outs_l limit (mk_value (VBool false))))
  else
    let count = fresh_var "cto_eq_count" in
    let expected_var = fresh_var "cto_eq_expected" in
    let is_equal = fresh_var "cto_eq_is_equal" in
    let k_eq = fresh_cont "cto_eq_cmp" in
    TLet (count,
      bounded_count_outputs_at_script_lookup ctx ~hash_data_term limit,
      TLet (expected_var, mk_value (VInt expected),
        TLetCont (k_eq, [is_equal],
          TVar is_equal,
          TPrimApp (PEq, [TVar count; TVar expected_var], k_eq))))

(** count-tx-outputs-at-address-with-lovelace-at-least: int count of
    outputs whose full Address Data equals [address_data_term] and whose
    lovelace quantity is at least [minimum_term]. This intentionally
    compares complete addresses rather than only payment credentials so
    marketplace contracts can reason about datum-carried seller/buyer
    addresses without losing staking credentials. *)
let bounded_count_outputs_at_address_lovelace_at_least_lookup ctx
    ~address_data_term ~minimum_term limit =
  let txinfo_var = find_txinfo_var ctx in
  let outs_d = fresh_var "coal_bound_outs_d" in
  let outs_l = fresh_var "coal_bound_outs_l" in
  let zero_v = fresh_var "coal_bound_zero" in
  let one_v = fresh_var "coal_bound_one" in

  let address_var = fresh_var "coal_bound_addr_expected" in
  let minimum_var = fresh_var "coal_bound_min" in
  let ada_data = fresh_var "coal_bound_ada_data" in

  let rec scan current_list remaining acc_term =
    if remaining <= 0 then acc_term
    else
      let head_out = fresh_var "coal_bound_head" in
      let to_flds = fresh_var "coal_bound_toflds" in
      let addr_d = fresh_var "coal_bound_addr" in
      let value_d = fresh_var "coal_bound_value" in
      let outer_pairs = fresh_var "coal_bound_outer" in
      let lovelace = fresh_var "coal_bound_lovelace" in
      let new_acc = fresh_var "coal_bound_acc1" in
      let tail_lst = fresh_var "coal_bound_tail" in
      let delta = fresh_var "coal_bound_delta" in
      let is_empty = fresh_var "coal_bound_empty" in
      let address_eq = fresh_var "coal_bound_addreq" in
      let enough = fresh_var "coal_bound_enough" in

      let k_empty = fresh_cont "coal_bound_empk" in
      let k_addr = fresh_cont "coal_bound_addrk" in
      let k_enough = fresh_cont "coal_bound_enoughk" in
      let k_add = fresh_cont "coal_bound_addk" in

      let after_add =
        if remaining = 1 then
          TVar new_acc
        else
          bind_primop PTailList [TVar current_list] tail_lst
            (scan tail_lst (remaining - 1) (TVar new_acc))
      in
      let continue_after_delta =
        TLetCont (k_add, [new_acc],
          after_add,
          TPrimApp (PAdd, [acc_term; TVar delta], k_add))
      in
      let with_delta delta_term =
        TLet (delta, delta_term, continue_after_delta)
      in
      let check_lovelace_delta =
        access_field_at to_flds
          Cabol_common.Plutus_v3.TxOut.value value_d
          (bind_primop PUnMapData [TVar value_d] outer_pairs
            (TLet (lovelace,
              lovelace_of_value_pairs_lookup
                ~ada_data_term:(TVar ada_data) (TVar outer_pairs),
              TLetCont (k_enough, [enough],
                TIf (TVar enough, TVar one_v, TVar zero_v),
                TPrimApp (PLte,
                  [TVar minimum_var; TVar lovelace], k_enough)))))
      in
      let inspect_head_delta =
        bind_primop PHeadList [TVar current_list] head_out
          (unpack_constr_fields head_out to_flds
            (access_field_at to_flds
               Cabol_common.Plutus_v3.TxOut.address addr_d
              (TLetCont (k_addr, [address_eq],
                TIf (TVar address_eq, check_lovelace_delta,
                     TVar zero_v),
                TPrimApp (PEqualsData,
                  [TVar addr_d; TVar address_var], k_addr)))))
      in
      let inspect_head =
        with_delta inspect_head_delta
      in
      TLetCont (k_empty, [is_empty],
        TIf (TVar is_empty, acc_term, inspect_head),
        TPrimApp (PNullList, [TVar current_list], k_empty))
  in
  TLet (address_var, address_data_term,
    TLet (minimum_var, minimum_term,
      with_ada_data ctx ada_data
        (TLet (one_v, mk_value (VInt 1),
          with_txinfo_list_field ctx txinfo_var
            Cabol_common.Plutus_v3.TxInfo.outputs outs_d outs_l
            (TLet (zero_v, mk_value (VInt 0),
              scan outs_l limit (TVar zero_v)))))))

let count_outputs_at_address_lovelace_at_least_lookup ctx
    ~address_data_term ~minimum_term =
  match txinfo_occurs_bound ctx.linkage_records
          Cabol_common.Plutus_v3.TxInfo.outputs with
  | Some limit ->
      bounded_count_outputs_at_address_lovelace_at_least_lookup ctx
        ~address_data_term ~minimum_term limit
  | None ->
  let txinfo_var = find_txinfo_var ctx in
  let outs_d     = fresh_var "coal_outs_d" in
  let outs_l     = fresh_var "coal_outs_l" in
  let walker_fn  = fresh_var "coal_walker" in
  let self_var   = fresh_var "coal_self" in
  let lst_var    = fresh_var "coal_lst" in
  let acc_var    = fresh_var "coal_acc" in
  let zero_v     = fresh_var "coal_zero" in
  let one_v      = fresh_var "coal_one" in

  let address_var = fresh_var "coal_addr_expected" in
  let minimum_var = fresh_var "coal_min" in
  let ada_data    = fresh_var "coal_ada_data" in

  let head_out   = fresh_var "coal_head" in
  let to_flds    = fresh_var "coal_toflds" in
  let addr_d     = fresh_var "coal_addr" in
  let value_d    = fresh_var "coal_value" in
  let outer_pairs = fresh_var "coal_outer" in
  let lovelace   = fresh_var "coal_lovelace" in
  let new_acc    = fresh_var "coal_acc1" in
  let tail_lst   = fresh_var "coal_tail" in
  let is_empty   = fresh_var "coal_empty" in
  let address_eq = fresh_var "coal_addreq" in
  let enough     = fresh_var "coal_enough" in

  let k_empty    = fresh_cont "coal_empk" in
  let k_addr     = fresh_cont "coal_addrk" in
  let k_enough   = fresh_cont "coal_enoughk" in
  let k_add      = fresh_cont "coal_addk" in

  let recurse_with acc_term =
    bind_primop PTailList [TVar lst_var] tail_lst
      (TApp (TVar self_var, [TVar tail_lst; acc_term]))
  in
  let on_enough =
    TLetCont (k_add, [new_acc],
      recurse_with (TVar new_acc),
      TPrimApp (PAdd, [TVar acc_var; TVar one_v], k_add))
  in
  let check_lovelace =
    access_field_at to_flds
      Cabol_common.Plutus_v3.TxOut.value value_d
      (bind_primop PUnMapData [TVar value_d] outer_pairs
        (TLet (lovelace,
          lovelace_of_value_pairs_lookup
            ~ada_data_term:(TVar ada_data) (TVar outer_pairs),
          TLetCont (k_enough, [enough],
            TIf (TVar enough, on_enough, recurse_with (TVar acc_var)),
            TPrimApp (PLte, [TVar minimum_var; TVar lovelace], k_enough)))))
  in
  let inspect_head =
    bind_primop PHeadList [TVar lst_var] head_out
      (unpack_constr_fields head_out to_flds
        (access_field_at to_flds
           Cabol_common.Plutus_v3.TxOut.address addr_d
          (TLetCont (k_addr, [address_eq],
            TIf (TVar address_eq, check_lovelace,
                 recurse_with (TVar acc_var)),
            TPrimApp (PEqualsData,
              [TVar addr_d; TVar address_var], k_addr)))))
  in
  let walker_body =
    TLetCont (k_empty, [is_empty],
      TIf (TVar is_empty, TVar acc_var, inspect_head),
      TPrimApp (PNullList, [TVar lst_var], k_empty))
  in
  let fix_term =
    TApp (TValue (VBuiltin "fix"), [
      TApp (TValue (VBuiltin "lambda"), [
        TVar self_var;
        TApp (TValue (VBuiltin "lambda"), [
          TVar lst_var;
          TApp (TValue (VBuiltin "lambda"), [
            TVar acc_var;
            walker_body])])])])
  in
  TLet (address_var, address_data_term,
    TLet (minimum_var, minimum_term,
      with_ada_data ctx ada_data
        (TLet (one_v, mk_value (VInt 1),
          with_txinfo_list_field ctx txinfo_var
            Cabol_common.Plutus_v3.TxInfo.outputs outs_d outs_l
            (TLet (walker_fn, fix_term,
              TLet (zero_v, mk_value (VInt 0),
                TApp (TVar walker_fn,
                  [TVar outs_l; TVar zero_v]))))))))

let bounded_outputs_at_address_lovelace_at_least_exists_lookup ctx
    ~address_data_term ~minimum_term limit =
  let txinfo_var = find_txinfo_var ctx in
  let outs_d = fresh_var "coal_exists_outs_d" in
  let outs_l = fresh_var "coal_exists_outs_l" in

  let address_var = fresh_var "coal_exists_addr_expected" in
  let minimum_var = fresh_var "coal_exists_min" in
  let ada_data = fresh_var "coal_exists_ada_data" in

  let rec scan current_list remaining =
    if remaining <= 0 then mk_value (VBool false)
    else
      let head_out = fresh_var "coal_exists_head" in
      let to_flds = fresh_var "coal_exists_toflds" in
      let addr_d = fresh_var "coal_exists_addr" in
      let value_d = fresh_var "coal_exists_value" in
      let outer_pairs = fresh_var "coal_exists_outer" in
      let lovelace = fresh_var "coal_exists_lovelace" in
      let tail_lst = fresh_var "coal_exists_tail" in
      let matched = fresh_var "coal_exists_match" in
      let is_empty = fresh_var "coal_exists_empty" in
      let address_eq = fresh_var "coal_exists_addreq" in
      let enough = fresh_var "coal_exists_enough" in

      let k_empty = fresh_cont "coal_exists_empk" in
      let k_addr = fresh_cont "coal_exists_addrk" in
      let k_enough = fresh_cont "coal_exists_enoughk" in

      let continue_tail =
        if remaining = 1 then
          mk_value (VBool false)
        else
          bind_primop PTailList [TVar current_list] tail_lst
            (scan tail_lst (remaining - 1))
      in
      let check_lovelace_match =
        access_field_at to_flds
          Cabol_common.Plutus_v3.TxOut.value value_d
          (bind_primop PUnMapData [TVar value_d] outer_pairs
            (TLet (lovelace,
              lovelace_of_value_pairs_lookup
                ~ada_data_term:(TVar ada_data) (TVar outer_pairs),
              TLetCont (k_enough, [enough],
                TVar enough,
                TPrimApp (PLte,
                  [TVar minimum_var; TVar lovelace], k_enough)))))
      in
      let inspect_head_match =
        bind_primop PHeadList [TVar current_list] head_out
          (unpack_constr_fields head_out to_flds
            (access_field_at to_flds
               Cabol_common.Plutus_v3.TxOut.address addr_d
              (TLetCont (k_addr, [address_eq],
                TIf (TVar address_eq, check_lovelace_match,
                     mk_value (VBool false)),
                TPrimApp (PEqualsData,
                  [TVar addr_d; TVar address_var], k_addr)))))
      in
      TLetCont (k_empty, [is_empty],
        TIf (TVar is_empty,
          mk_value (VBool false),
          TLet (matched, inspect_head_match,
            TIf (TVar matched, mk_value (VBool true), continue_tail))),
        TPrimApp (PNullList, [TVar current_list], k_empty))
  in
  TLet (address_var, address_data_term,
    TLet (minimum_var, minimum_term,
      with_ada_data ctx ada_data
        (with_txinfo_list_field ctx txinfo_var
           Cabol_common.Plutus_v3.TxInfo.outputs outs_d outs_l
           (scan outs_l limit))))

(** count-tx-inputs-at-address-with-lovelace-at-least: int count of
    resolved spending inputs whose full Address Data equals
    [address_data_term] and whose lovelace quantity is at least
    [minimum_term]. *)
let count_inputs_at_address_lovelace_at_least_lookup ctx
    ~address_data_term ~minimum_term =
  let txinfo_var = find_txinfo_var ctx in
  let inputs_d   = fresh_var "cial_ins_d" in
  let inputs_l   = fresh_var "cial_ins_l" in
  let walker_fn  = fresh_var "cial_walker" in
  let self_var   = fresh_var "cial_self" in
  let lst_var    = fresh_var "cial_lst" in
  let acc_var    = fresh_var "cial_acc" in
  let zero_v     = fresh_var "cial_zero" in
  let one_v      = fresh_var "cial_one" in

  let address_var = fresh_var "cial_addr_expected" in
  let minimum_var = fresh_var "cial_min" in
  let ada_data    = fresh_var "cial_ada_data" in

  let head_in    = fresh_var "cial_head" in
  let in_flds    = fresh_var "cial_iflds" in
  let txout_d    = fresh_var "cial_txout" in
  let to_flds    = fresh_var "cial_toflds" in
  let addr_d     = fresh_var "cial_addr" in
  let value_d    = fresh_var "cial_value" in
  let outer_pairs = fresh_var "cial_outer" in
  let lovelace   = fresh_var "cial_lovelace" in
  let new_acc    = fresh_var "cial_acc1" in
  let tail_lst   = fresh_var "cial_tail" in
  let is_empty   = fresh_var "cial_empty" in
  let address_eq = fresh_var "cial_addreq" in
  let enough     = fresh_var "cial_enough" in

  let k_empty    = fresh_cont "cial_empk" in
  let k_addr     = fresh_cont "cial_addrk" in
  let k_enough   = fresh_cont "cial_enoughk" in
  let k_add      = fresh_cont "cial_addk" in

  let recurse_with acc_term =
    bind_primop PTailList [TVar lst_var] tail_lst
      (TApp (TVar self_var, [TVar tail_lst; acc_term]))
  in
  let on_enough =
    TLetCont (k_add, [new_acc],
      recurse_with (TVar new_acc),
      TPrimApp (PAdd, [TVar acc_var; TVar one_v], k_add))
  in
  let check_lovelace =
    access_field_at to_flds
      Cabol_common.Plutus_v3.TxOut.value value_d
      (bind_primop PUnMapData [TVar value_d] outer_pairs
        (TLet (lovelace,
          lovelace_of_value_pairs_lookup
            ~ada_data_term:(TVar ada_data) (TVar outer_pairs),
          TLetCont (k_enough, [enough],
            TIf (TVar enough, on_enough, recurse_with (TVar acc_var)),
            TPrimApp (PLte, [TVar minimum_var; TVar lovelace], k_enough)))))
  in
  let inspect_resolved =
    access_field_at to_flds
      Cabol_common.Plutus_v3.TxOut.address addr_d
      (TLetCont (k_addr, [address_eq],
        TIf (TVar address_eq, check_lovelace,
             recurse_with (TVar acc_var)),
        TPrimApp (PEqualsData,
          [TVar addr_d; TVar address_var], k_addr)))
  in
  let inspect_head =
    bind_primop PHeadList [TVar lst_var] head_in
      (unpack_constr_fields head_in in_flds
        (access_field_at in_flds 1 txout_d
          (unpack_constr_fields txout_d to_flds inspect_resolved)))
  in
  let walker_body =
    TLetCont (k_empty, [is_empty],
      TIf (TVar is_empty, TVar acc_var, inspect_head),
      TPrimApp (PNullList, [TVar lst_var], k_empty))
  in
  let fix_term =
    TApp (TValue (VBuiltin "fix"), [
      TApp (TValue (VBuiltin "lambda"), [
        TVar self_var;
        TApp (TValue (VBuiltin "lambda"), [
          TVar lst_var;
          TApp (TValue (VBuiltin "lambda"), [
            TVar acc_var;
            walker_body])])])])
  in
  TLet (address_var, address_data_term,
    TLet (minimum_var, minimum_term,
      with_ada_data ctx ada_data
        (TLet (one_v, mk_value (VInt 1),
          extract_txinfo_field_cached ctx txinfo_var
            Cabol_common.Plutus_v3.TxInfo.inputs inputs_d
            (bind_primop PUnListData [TVar inputs_d] inputs_l
              (TLet (walker_fn, fix_term,
                TLet (zero_v, mk_value (VInt 0),
                  TApp (TVar walker_fn,
                    [TVar inputs_l; TVar zero_v])))))))))

(** sum-output-value-at-address: aggregate [(policy, name)] amount across
    every output whose full Address Data equals [address_data_term]. *)
let sum_output_value_at_address_lookup ctx
    ~address_data_term ~policy_data_term ~name_data_term =
  let txinfo_var = find_txinfo_var ctx in
  let outs_d     = fresh_var "soad_outs_d" in
  let outs_l     = fresh_var "soad_outs_l" in
  let walker_fn  = fresh_var "soad_walker" in
  let self_var   = fresh_var "soad_self" in
  let lst_var    = fresh_var "soad_lst" in
  let acc_var    = fresh_var "soad_acc" in
  let zero_v     = fresh_var "soad_zero" in

  let address_var = fresh_var "soad_addr_expected" in
  let policy_var = fresh_var "soad_policy_b" in
  let name_var = fresh_var "soad_name_b" in

  let head_out   = fresh_var "soad_head" in
  let to_flds    = fresh_var "soad_toflds" in
  let addr_d     = fresh_var "soad_addr" in
  let value_d    = fresh_var "soad_value" in
  let outer_pairs = fresh_var "soad_outer" in
  let amount     = fresh_var "soad_amount" in
  let new_acc    = fresh_var "soad_acc1" in
  let tail_lst   = fresh_var "soad_tail" in
  let is_empty   = fresh_var "soad_empty" in
  let address_eq = fresh_var "soad_addreq" in

  let k_empty    = fresh_cont "soad_empk" in
  let k_addr     = fresh_cont "soad_addrk" in
  let k_add      = fresh_cont "soad_addk" in

  let recurse_with acc_term =
    bind_primop PTailList [TVar lst_var] tail_lst
      (TApp (TVar self_var, [TVar tail_lst; acc_term]))
  in
  let on_address_match =
    access_field_at to_flds
      Cabol_common.Plutus_v3.TxOut.value value_d
      (bind_primop PUnMapData [TVar value_d] outer_pairs
        (TLet (amount,
          value_of_asset_lookup
            ~policy_data_term:(TVar policy_var)
            ~name_data_term:(TVar name_var)
            (TVar outer_pairs),
          TLetCont (k_add, [new_acc],
            recurse_with (TVar new_acc),
            TPrimApp (PAdd, [TVar acc_var; TVar amount], k_add)))))
  in
  let inspect_head =
    bind_primop PHeadList [TVar lst_var] head_out
      (unpack_constr_fields head_out to_flds
        (access_field_at to_flds
           Cabol_common.Plutus_v3.TxOut.address addr_d
          (TLetCont (k_addr, [address_eq],
            TIf (TVar address_eq, on_address_match,
                 recurse_with (TVar acc_var)),
            TPrimApp (PEqualsData,
              [TVar addr_d; TVar address_var], k_addr)))))
  in
  let walker_body =
    TLetCont (k_empty, [is_empty],
      TIf (TVar is_empty, TVar acc_var, inspect_head),
      TPrimApp (PNullList, [TVar lst_var], k_empty))
  in
  let fix_term =
    TApp (TValue (VBuiltin "fix"), [
      TApp (TValue (VBuiltin "lambda"), [
        TVar self_var;
        TApp (TValue (VBuiltin "lambda"), [
          TVar lst_var;
          TApp (TValue (VBuiltin "lambda"), [
            TVar acc_var;
            walker_body])])])])
  in
  TLet (address_var, address_data_term,
    TLet (policy_var, policy_data_term,
      TLet (name_var, name_data_term,
        with_txinfo_list_field ctx txinfo_var
          Cabol_common.Plutus_v3.TxInfo.outputs outs_d outs_l
          (TLet (walker_fn, fix_term,
            TLet (zero_v, mk_value (VInt 0),
              TApp (TVar walker_fn,
                [TVar outs_l; TVar zero_v])))))))

let bounded_sum_output_value_at_address_lookup ctx
    ~address_data_term ~policy_data_term ~name_data_term limit =
  let txinfo_var = find_txinfo_var ctx in
  let value_bounds = output_value_map_bounds ctx.linkage_records in
  let outs_d = fresh_var "soad_bound_outs_d" in
  let outs_l = fresh_var "soad_bound_outs_l" in
  let zero_v = fresh_var "soad_bound_zero" in

  let address_var = fresh_var "soad_bound_addr_expected" in
  let policy_var = fresh_var "soad_bound_policy_b" in
  let name_var = fresh_var "soad_bound_name_b" in

  let asset_amount_from_fields to_flds =
    let value_d = fresh_var "soad_bound_value" in
    let outer_pairs = fresh_var "soad_bound_outer" in
    let amount = fresh_var "soad_bound_amount" in
    access_field_at to_flds
      Cabol_common.Plutus_v3.TxOut.value value_d
      (bind_primop PUnMapData [TVar value_d] outer_pairs
        (TLet (amount,
          (match value_bounds with
           | Some (policy_limit, token_limit) ->
               bounded_value_of_asset_lookup
                 ~policy_data_term:(TVar policy_var)
                 ~name_data_term:(TVar name_var)
                 ~policy_limit ~token_limit
                 (TVar outer_pairs)
           | None ->
               value_of_asset_lookup
                 ~policy_data_term:(TVar policy_var)
                 ~name_data_term:(TVar name_var)
                 (TVar outer_pairs)),
          TVar amount)))
  in
  let single_slot_sum =
    let head_out = fresh_var "soad_one_head" in
    let to_flds = fresh_var "soad_one_toflds" in
    let addr_d = fresh_var "soad_one_addr" in
    let is_empty = fresh_var "soad_one_empty" in
    let address_eq = fresh_var "soad_one_addreq" in

    let k_empty = fresh_cont "soad_one_empk" in
    let k_addr = fresh_cont "soad_one_addrk" in

    let inspect_head =
      bind_primop PHeadList [TVar outs_l] head_out
        (unpack_constr_fields head_out to_flds
          (access_field_at to_flds
             Cabol_common.Plutus_v3.TxOut.address addr_d
            (TLetCont (k_addr, [address_eq],
              TIf (TVar address_eq, asset_amount_from_fields to_flds,
                   TVar zero_v),
              TPrimApp (PEqualsData,
                [TVar addr_d; TVar address_var], k_addr)))))
    in
    TLetCont (k_empty, [is_empty],
      TIf (TVar is_empty, TVar zero_v, inspect_head),
      TPrimApp (PNullList, [TVar outs_l], k_empty))
  in

  let rec scan current_list remaining acc_term =
    if remaining <= 0 then acc_term
    else
      let head_out = fresh_var "soad_bound_head" in
      let to_flds = fresh_var "soad_bound_toflds" in
      let addr_d = fresh_var "soad_bound_addr" in
      let delta = fresh_var "soad_bound_delta" in
      let new_acc = fresh_var "soad_bound_acc1" in
      let tail_lst = fresh_var "soad_bound_tail" in
      let is_empty = fresh_var "soad_bound_empty" in
      let address_eq = fresh_var "soad_bound_addreq" in

      let k_empty = fresh_cont "soad_bound_empk" in
      let k_addr = fresh_cont "soad_bound_addrk" in
      let k_add = fresh_cont "soad_bound_addk" in

      let after_add =
        if remaining = 1 then
          TVar new_acc
        else
          bind_primop PTailList [TVar current_list] tail_lst
            (scan tail_lst (remaining - 1) (TVar new_acc))
      in
      let continue_after_delta =
        TLetCont (k_add, [new_acc],
          after_add,
          TPrimApp (PAdd, [acc_term; TVar delta], k_add))
      in
      let with_delta delta_term =
        TLet (delta, delta_term, continue_after_delta)
      in
      let inspect_head_delta =
        bind_primop PHeadList [TVar current_list] head_out
          (unpack_constr_fields head_out to_flds
            (access_field_at to_flds
               Cabol_common.Plutus_v3.TxOut.address addr_d
              (TLetCont (k_addr, [address_eq],
                TIf (TVar address_eq, asset_amount_from_fields to_flds,
                     TVar zero_v),
                TPrimApp (PEqualsData,
                  [TVar addr_d; TVar address_var], k_addr)))))
      in
      TLetCont (k_empty, [is_empty],
        TIf (TVar is_empty, acc_term, with_delta inspect_head_delta),
        TPrimApp (PNullList, [TVar current_list], k_empty))
  in
  TLet (address_var, address_data_term,
    TLet (policy_var, policy_data_term,
      TLet (name_var, name_data_term,
        with_txinfo_list_field ctx txinfo_var
          Cabol_common.Plutus_v3.TxInfo.outputs outs_d outs_l
          (TLet (zero_v, mk_value (VInt 0),
            if limit = 1 then
              single_slot_sum
            else
              scan outs_l limit (TVar zero_v))))))

let sum_output_lovelace_at_address_lookup ctx ~address_data_term =
  let txinfo_var = find_txinfo_var ctx in
  let outs_d = fresh_var "soad_lov_outs_d" in
  let outs_l = fresh_var "soad_lov_outs_l" in
  let walker_fn = fresh_var "soad_lov_walker" in
  let self_var = fresh_var "soad_lov_self" in
  let lst_var = fresh_var "soad_lov_lst" in
  let acc_var = fresh_var "soad_lov_acc" in
  let zero_v = fresh_var "soad_lov_zero" in

  let address_var = fresh_var "soad_lov_addr_expected" in
  let ada_data = fresh_var "soad_lov_ada_data" in

  let head_out = fresh_var "soad_lov_head" in
  let to_flds = fresh_var "soad_lov_toflds" in
  let addr_d = fresh_var "soad_lov_addr" in
  let value_d = fresh_var "soad_lov_value" in
  let outer_pairs = fresh_var "soad_lov_outer" in
  let amount = fresh_var "soad_lov_amount" in
  let new_acc = fresh_var "soad_lov_acc1" in
  let tail_lst = fresh_var "soad_lov_tail" in
  let is_empty = fresh_var "soad_lov_empty" in
  let address_eq = fresh_var "soad_lov_addreq" in

  let k_empty = fresh_cont "soad_lov_empk" in
  let k_addr = fresh_cont "soad_lov_addrk" in
  let k_add = fresh_cont "soad_lov_addk" in

  let recurse_with acc_term =
    bind_primop PTailList [TVar lst_var] tail_lst
      (TApp (TVar self_var, [TVar tail_lst; acc_term]))
  in
  let on_address_match =
    access_field_at to_flds
      Cabol_common.Plutus_v3.TxOut.value value_d
      (bind_primop PUnMapData [TVar value_d] outer_pairs
        (TLet (amount,
          lovelace_of_value_pairs_lookup
            ~ada_data_term:(TVar ada_data) (TVar outer_pairs),
          TLetCont (k_add, [new_acc],
            recurse_with (TVar new_acc),
            TPrimApp (PAdd, [TVar acc_var; TVar amount], k_add)))))
  in
  let inspect_head =
    bind_primop PHeadList [TVar lst_var] head_out
      (unpack_constr_fields head_out to_flds
        (access_field_at to_flds
           Cabol_common.Plutus_v3.TxOut.address addr_d
          (TLetCont (k_addr, [address_eq],
            TIf (TVar address_eq, on_address_match,
                 recurse_with (TVar acc_var)),
            TPrimApp (PEqualsData,
              [TVar addr_d; TVar address_var], k_addr)))))
  in
  let walker_body =
    TLetCont (k_empty, [is_empty],
      TIf (TVar is_empty, TVar acc_var, inspect_head),
      TPrimApp (PNullList, [TVar lst_var], k_empty))
  in
  let fix_term =
    TApp (TValue (VBuiltin "fix"), [
      TApp (TValue (VBuiltin "lambda"), [
        TVar self_var;
        TApp (TValue (VBuiltin "lambda"), [
          TVar lst_var;
          TApp (TValue (VBuiltin "lambda"), [
            TVar acc_var;
            walker_body])])])])
  in
  TLet (address_var, address_data_term,
    with_ada_data ctx ada_data
      (with_txinfo_list_field ctx txinfo_var
        Cabol_common.Plutus_v3.TxInfo.outputs outs_d outs_l
        (TLet (walker_fn, fix_term,
          TLet (zero_v, mk_value (VInt 0),
            TApp (TVar walker_fn,
              [TVar outs_l; TVar zero_v]))))))

let bounded_sum_output_lovelace_at_address_lookup ctx
    ~address_data_term limit =
  let txinfo_var = find_txinfo_var ctx in
  let outs_d = fresh_var "soad_lov_bound_outs_d" in
  let outs_l = fresh_var "soad_lov_bound_outs_l" in
  let zero_v = fresh_var "soad_lov_bound_zero" in

  let address_var = fresh_var "soad_lov_bound_addr_expected" in
  let ada_data = fresh_var "soad_lov_bound_ada_data" in

  let rec scan current_list remaining acc_term =
    if remaining <= 0 then acc_term
    else
      let head_out = fresh_var "soad_lov_bound_head" in
      let to_flds = fresh_var "soad_lov_bound_toflds" in
      let addr_d = fresh_var "soad_lov_bound_addr" in
      let value_d = fresh_var "soad_lov_bound_value" in
      let outer_pairs = fresh_var "soad_lov_bound_outer" in
      let amount = fresh_var "soad_lov_bound_amount" in
      let delta = fresh_var "soad_lov_bound_delta" in
      let new_acc = fresh_var "soad_lov_bound_acc1" in
      let tail_lst = fresh_var "soad_lov_bound_tail" in
      let is_empty = fresh_var "soad_lov_bound_empty" in
      let address_eq = fresh_var "soad_lov_bound_addreq" in

      let k_empty = fresh_cont "soad_lov_bound_empk" in
      let k_addr = fresh_cont "soad_lov_bound_addrk" in
      let k_add = fresh_cont "soad_lov_bound_addk" in

      let after_add =
        if remaining = 1 then
          TVar new_acc
        else
          bind_primop PTailList [ TVar current_list ] tail_lst
            (scan tail_lst (remaining - 1) (TVar new_acc))
      in
      let continue_after_delta =
        TLetCont
          ( k_add,
            [ new_acc ],
            after_add,
            TPrimApp (PAdd, [ acc_term; TVar delta ], k_add) )
      in
      let with_delta delta_term =
        TLet (delta, delta_term, continue_after_delta)
      in
      let read_lovelace =
        access_field_at to_flds Cabol_common.Plutus_v3.TxOut.value value_d
          (bind_primop PUnMapData [ TVar value_d ] outer_pairs
             (TLet
                ( amount,
                  lovelace_of_value_pairs_lookup
                    ~ada_data_term:(TVar ada_data) (TVar outer_pairs),
                  TVar amount )))
      in
      let inspect_head_delta =
        bind_primop PHeadList [ TVar current_list ] head_out
          (unpack_constr_fields head_out to_flds
             (access_field_at to_flds
                Cabol_common.Plutus_v3.TxOut.address addr_d
                (TLetCont
                   ( k_addr,
                     [ address_eq ],
                     TIf (TVar address_eq, read_lovelace, TVar zero_v),
                     TPrimApp
                       ( PEqualsData,
                         [ TVar addr_d; TVar address_var ],
                         k_addr ) ))))
      in
      TLetCont
        ( k_empty,
          [ is_empty ],
          TIf (TVar is_empty, acc_term, with_delta inspect_head_delta),
          TPrimApp (PNullList, [ TVar current_list ], k_empty) )
  in
  TLet
    ( address_var,
      address_data_term,
      with_ada_data ctx ada_data
        (with_txinfo_list_field ctx txinfo_var
           Cabol_common.Plutus_v3.TxInfo.outputs outs_d outs_l
           (TLet
              ( zero_v,
                mk_value (VInt 0),
                scan outs_l limit (TVar zero_v) ))) )

(** sum-input-value-at-address: aggregate [(policy, name)] amount across
    every resolved spending input whose full Address Data equals
    [address_data_term]. *)
let sum_input_value_at_address_lookup ctx
    ~address_data_term ~policy_data_term ~name_data_term =
  let txinfo_var = find_txinfo_var ctx in
  let inputs_d   = fresh_var "siad_ins_d" in
  let inputs_l   = fresh_var "siad_ins_l" in
  let walker_fn  = fresh_var "siad_walker" in
  let self_var   = fresh_var "siad_self" in
  let lst_var    = fresh_var "siad_lst" in
  let acc_var    = fresh_var "siad_acc" in
  let zero_v     = fresh_var "siad_zero" in

  let address_var = fresh_var "siad_addr_expected" in
  let policy_var = fresh_var "siad_policy_b" in
  let name_var = fresh_var "siad_name_b" in

  let head_in    = fresh_var "siad_head" in
  let in_flds    = fresh_var "siad_iflds" in
  let txout_d    = fresh_var "siad_txout" in
  let to_flds    = fresh_var "siad_toflds" in
  let addr_d     = fresh_var "siad_addr" in
  let value_d    = fresh_var "siad_value" in
  let outer_pairs = fresh_var "siad_outer" in
  let amount     = fresh_var "siad_amount" in
  let new_acc    = fresh_var "siad_acc1" in
  let tail_lst   = fresh_var "siad_tail" in
  let is_empty   = fresh_var "siad_empty" in
  let address_eq = fresh_var "siad_addreq" in

  let k_empty    = fresh_cont "siad_empk" in
  let k_addr     = fresh_cont "siad_addrk" in
  let k_add      = fresh_cont "siad_addk" in

  let recurse_with acc_term =
    bind_primop PTailList [TVar lst_var] tail_lst
      (TApp (TVar self_var, [TVar tail_lst; acc_term]))
  in
  let on_address_match =
    access_field_at to_flds
      Cabol_common.Plutus_v3.TxOut.value value_d
      (bind_primop PUnMapData [TVar value_d] outer_pairs
        (TLet (amount,
          value_of_asset_lookup
            ~policy_data_term:(TVar policy_var)
            ~name_data_term:(TVar name_var)
            (TVar outer_pairs),
          TLetCont (k_add, [new_acc],
            recurse_with (TVar new_acc),
            TPrimApp (PAdd, [TVar acc_var; TVar amount], k_add)))))
  in
  let inspect_resolved =
    access_field_at to_flds
      Cabol_common.Plutus_v3.TxOut.address addr_d
      (TLetCont (k_addr, [address_eq],
        TIf (TVar address_eq, on_address_match,
             recurse_with (TVar acc_var)),
        TPrimApp (PEqualsData,
          [TVar addr_d; TVar address_var], k_addr)))
  in
  let inspect_head =
    bind_primop PHeadList [TVar lst_var] head_in
      (unpack_constr_fields head_in in_flds
        (access_field_at in_flds 1 txout_d
          (unpack_constr_fields txout_d to_flds inspect_resolved)))
  in
  let walker_body =
    TLetCont (k_empty, [is_empty],
      TIf (TVar is_empty, TVar acc_var, inspect_head),
      TPrimApp (PNullList, [TVar lst_var], k_empty))
  in
  let fix_term =
    TApp (TValue (VBuiltin "fix"), [
      TApp (TValue (VBuiltin "lambda"), [
        TVar self_var;
        TApp (TValue (VBuiltin "lambda"), [
          TVar lst_var;
          TApp (TValue (VBuiltin "lambda"), [
            TVar acc_var;
            walker_body])])])])
  in
  TLet (address_var, address_data_term,
    TLet (policy_var, policy_data_term,
      TLet (name_var, name_data_term,
        extract_txinfo_field_cached ctx txinfo_var
          Cabol_common.Plutus_v3.TxInfo.inputs inputs_d
          (bind_primop PUnListData [TVar inputs_d] inputs_l
            (TLet (walker_fn, fix_term,
              TLet (zero_v, mk_value (VInt 0),
                TApp (TVar walker_fn,
                  [TVar inputs_l; TVar zero_v]))))))))

(** sum-output-value-at-script: aggregate (policy, name) amount
    across every output whose address has a ScriptCredential
    matching [hash_data_term]. *)
let sum_output_value_at_script_lookup ctx
    ~hash_data_term ~policy_data_term ~name_data_term =
  let txinfo_var = find_txinfo_var ctx in
  let outs_d     = fresh_var "sov_outs_d"  in
  let outs_l     = fresh_var "sov_outs_l"  in
  let walker_fn  = fresh_var "sov_walker"  in
  let self_var   = fresh_var "sov_self"    in
  let lst_var    = fresh_var "sov_lst"     in
  let acc_var    = fresh_var "sov_acc"     in
  let zero_v     = fresh_var "sov_zero"    in

  let hash_var   = fresh_var "sov_hash_b"   in
  let policy_var = fresh_var "sov_policy_b" in
  let name_var   = fresh_var "sov_name_b"   in
  let policy_ref = TVar policy_var in
  let name_ref   = TVar name_var   in

  let head_out   = fresh_var "sov_head"    in
  let to_flds    = fresh_var "sov_toflds"  in
  let addr_d     = fresh_var "sov_addr"    in
  let addr_flds  = fresh_var "sov_aflds"   in
  let cred_d     = fresh_var "sov_cred"    in
  let cred_pair  = fresh_var "sov_cpair"   in
  let cred_tag   = fresh_var "sov_ctag"    in
  let cred_flds  = fresh_var "sov_cflds"   in
  let actual_hash = fresh_var "sov_ahash"  in
  let value_d    = fresh_var "sov_val"     in
  let outer_pairs = fresh_var "sov_outer"  in
  let amt_var    = fresh_var "sov_amt"     in
  let new_acc    = fresh_var "sov_acc1"    in
  let tail_lst   = fresh_var "sov_tail"    in
  let is_empty   = fresh_var "sov_empty"   in
  let is_script  = fresh_var "sov_isscr"   in
  let hash_eq    = fresh_var "sov_hashe"   in
  let one_int    = fresh_var "sov_one_t"   in

  let k_empty    = fresh_cont "sov_empk"   in
  let k_isscr    = fresh_cont "sov_iscr"   in
  let k_match    = fresh_cont "sov_mtk"    in
  let k_add      = fresh_cont "sov_addk"   in

  let recurse_with acc_term =
    bind_primop PTailList [TVar lst_var] tail_lst
      (TApp (TVar self_var, [TVar tail_lst; acc_term]))
  in
  let on_hash_match =
    access_field_at to_flds
      Cabol_common.Plutus_v3.TxOut.value value_d
      (bind_primop PUnMapData [TVar value_d] outer_pairs
        (TLet (amt_var,
          value_of_asset_lookup
            ~policy_data_term:policy_ref ~name_data_term:name_ref
            (TVar outer_pairs),
          TLetCont (k_add, [new_acc],
            recurse_with (TVar new_acc),
            TPrimApp (PAdd, [TVar acc_var; TVar amt_var], k_add)))))
  in
  let check_hash =
    bind_primop PSndPair [TVar cred_pair] cred_flds
      (bind_primop PHeadList [TVar cred_flds] actual_hash
        (TLetCont (k_match, [hash_eq],
          TIf (TVar hash_eq, on_hash_match, recurse_with (TVar acc_var)),
          TPrimApp (PEqualsData,
            [TVar actual_hash; TVar hash_var], k_match))))
  in
  let inspect_head =
    bind_primop PHeadList [TVar lst_var] head_out
      (unpack_constr_fields head_out to_flds
        (access_field_at to_flds
           Cabol_common.Plutus_v3.TxOut.address addr_d
          (unpack_constr_fields addr_d addr_flds
            (access_field_at addr_flds 0 cred_d
              (bind_primop PUnConstrData [TVar cred_d] cred_pair
                (bind_primop PFstPair [TVar cred_pair] cred_tag
                  (TLet (one_int, mk_value (VInt 1),
                    TLetCont (k_isscr, [is_script],
                      TIf (TVar is_script, check_hash,
                           recurse_with (TVar acc_var)),
                      TPrimApp (PEq,
                        [TVar cred_tag; TVar one_int], k_isscr)))))))))) in
  let walker_body =
    TLetCont (k_empty, [is_empty],
      TIf (TVar is_empty, TVar acc_var, inspect_head),
      TPrimApp (PNullList, [TVar lst_var], k_empty))
  in
  let fix_term =
    TApp (TValue (VBuiltin "fix"), [
      TApp (TValue (VBuiltin "lambda"), [
        TVar self_var;
        TApp (TValue (VBuiltin "lambda"), [
          TVar lst_var;
          TApp (TValue (VBuiltin "lambda"), [
            TVar acc_var;
            walker_body])])])])
  in
  TLet (hash_var, hash_data_term,
    TLet (policy_var, policy_data_term,
      TLet (name_var, name_data_term,
        with_txinfo_list_field ctx txinfo_var
          Cabol_common.Plutus_v3.TxInfo.outputs outs_d outs_l
          (TLet (walker_fn, fix_term,
            TLet (zero_v, mk_value (VInt 0),
              TApp (TVar walker_fn,
                [TVar outs_l; TVar zero_v])))))))

let bounded_sum_output_lovelace_at_script_lookup ctx ~hash_data_term limit =
  let txinfo_var = find_txinfo_var ctx in
  let outs_d = fresh_var "sov_lov_bound_outs_d" in
  let outs_l = fresh_var "sov_lov_bound_outs_l" in
  let hash_var = fresh_var "sov_lov_bound_hash_b" in
  let ada_data = fresh_var "sov_lov_bound_ada_data" in
  let zero_v = fresh_var "sov_lov_bound_zero" in
  let script_cred = fresh_var "sov_lov_bound_script_cred" in

  let rec scan current_list remaining acc_term =
    if remaining <= 0 then acc_term
    else
      let head_out = fresh_var "sov_lov_bound_head" in
      let to_flds = fresh_var "sov_lov_bound_toflds" in
      let addr_d = fresh_var "sov_lov_bound_addr" in
      let addr_flds = fresh_var "sov_lov_bound_aflds" in
      let cred_d = fresh_var "sov_lov_bound_cred" in
      let value_d = fresh_var "sov_lov_bound_val" in
      let outer_pairs = fresh_var "sov_lov_bound_outer" in
      let amount = fresh_var "sov_lov_bound_amt" in
      let delta = fresh_var "sov_lov_bound_delta" in
      let new_acc = fresh_var "sov_lov_bound_acc1" in
      let tail_lst = fresh_var "sov_lov_bound_tail" in
      let is_empty = fresh_var "sov_lov_bound_empty" in
      let cred_eq = fresh_var "sov_lov_bound_credeq" in

      let k_empty = fresh_cont "sov_lov_bound_empk" in
      let k_add = fresh_cont "sov_lov_bound_addk" in

      let after_add =
        if remaining = 1 then
          TVar new_acc
        else
          bind_primop PTailList [ TVar current_list ] tail_lst
            (scan tail_lst (remaining - 1) (TVar new_acc))
      in
      let continue_after_delta =
        TLetCont
          ( k_add,
            [ new_acc ],
            after_add,
            TPrimApp (PAdd, [ acc_term; TVar delta ], k_add) )
      in
      let with_delta delta_term =
        TLet (delta, delta_term, continue_after_delta)
      in
      let read_lovelace =
        access_field_at to_flds Cabol_common.Plutus_v3.TxOut.value value_d
          (bind_primop PUnMapData [ TVar value_d ] outer_pairs
             (TLet
                ( amount,
                  lovelace_of_value_pairs_lookup
                    ~ada_data_term:(TVar ada_data) (TVar outer_pairs),
                  TVar amount )))
      in
      let check_credential_delta =
        script_credential_equals cred_d script_cred cred_eq
          (TIf (TVar cred_eq, read_lovelace, TVar zero_v))
      in
      let inspect_head_delta =
        bind_primop PHeadList [ TVar current_list ] head_out
          (unpack_constr_fields head_out to_flds
             (access_field_at to_flds Cabol_common.Plutus_v3.TxOut.address
                addr_d
                (unpack_constr_fields addr_d addr_flds
                   (access_field_at addr_flds 0 cred_d
                      check_credential_delta))))
      in
      TLetCont
        ( k_empty,
          [ is_empty ],
          TIf (TVar is_empty, acc_term, with_delta inspect_head_delta),
          TPrimApp (PNullList, [ TVar current_list ], k_empty) )
  in
  with_script_credential ctx ~hash_data_term ~hash_var ~script_cred
    (with_ada_data ctx ada_data
      (with_txinfo_list_field ctx txinfo_var
        Cabol_common.Plutus_v3.TxInfo.outputs outs_d outs_l
        (TLet
           ( zero_v,
             mk_value (VInt 0),
             scan outs_l limit (TVar zero_v) ))))

let bounded_single_output_lovelace_at_script_equals_lookup ctx
    ~hash_data_term ~expected_term limit =
  let txinfo_var = find_txinfo_var ctx in
  let outs_d = fresh_var "sov_lov_one_outs_d" in
  let outs_l = fresh_var "sov_lov_one_outs_l" in
  let hash_var = fresh_var "sov_lov_one_hash_b" in
  let ada_data = fresh_var "sov_lov_one_ada_data" in
  let script_cred = fresh_var "sov_lov_one_script_cred" in
  let expected_var = fresh_var "sov_lov_one_expected" in

  let rec scan current_list remaining =
    if remaining <= 0 then mk_value (VBool false)
    else
      let head_out = fresh_var "sov_lov_one_head" in
      let to_flds = fresh_var "sov_lov_one_toflds" in
      let addr_d = fresh_var "sov_lov_one_addr" in
      let addr_flds = fresh_var "sov_lov_one_aflds" in
      let cred_d = fresh_var "sov_lov_one_cred" in
      let value_d = fresh_var "sov_lov_one_val" in
      let outer_pairs = fresh_var "sov_lov_one_outer" in
      let amount = fresh_var "sov_lov_one_amt" in
      let amount_ok = fresh_var "sov_lov_one_amount_ok" in
      let tail_lst = fresh_var "sov_lov_one_tail" in
      let is_empty = fresh_var "sov_lov_one_empty" in
      let cred_eq = fresh_var "sov_lov_one_credeq" in

      let k_empty = fresh_cont "sov_lov_one_empk" in
      let k_amount = fresh_cont "sov_lov_one_amountk" in

      let continue =
        if remaining = 1 then
          mk_value (VBool false)
        else
          bind_primop PTailList [ TVar current_list ] tail_lst
            (scan tail_lst (remaining - 1))
      in
      let read_lovelace_and_compare =
        access_field_at to_flds Cabol_common.Plutus_v3.TxOut.value value_d
          (bind_primop PUnMapData [ TVar value_d ] outer_pairs
             (TLet
                ( amount,
                  lovelace_of_value_pairs_lookup
                    ~ada_data_term:(TVar ada_data) (TVar outer_pairs),
                  TLetCont
                    ( k_amount,
                      [ amount_ok ],
                      TVar amount_ok,
                      TPrimApp
                        ( PEq,
                          [ TVar amount; TVar expected_var ],
                          k_amount ) ) )))
      in
      let inspect_head =
        bind_primop PHeadList [ TVar current_list ] head_out
          (unpack_constr_fields head_out to_flds
             (access_field_at to_flds Cabol_common.Plutus_v3.TxOut.address
                addr_d
                (unpack_constr_fields addr_d addr_flds
                   (access_field_at addr_flds 0 cred_d
                      (script_credential_equals cred_d script_cred cred_eq
                         (TIf
                            ( TVar cred_eq,
                              read_lovelace_and_compare,
                              continue )))))))
      in
      TLetCont
        ( k_empty,
          [ is_empty ],
          TIf (TVar is_empty, mk_value (VBool false), inspect_head),
          TPrimApp (PNullList, [ TVar current_list ], k_empty) )
  in
  TLet
    ( expected_var,
      expected_term,
      with_script_credential ctx ~hash_data_term ~hash_var ~script_cred
        (with_ada_data ctx ada_data
           (with_txinfo_list_field ctx txinfo_var
              Cabol_common.Plutus_v3.TxInfo.outputs outs_d outs_l
              (scan outs_l limit) )))

let bounded_sum_output_value_at_script_lookup ctx
    ~hash_data_term ~policy_data_term ~name_data_term limit =
  let txinfo_var = find_txinfo_var ctx in
  let value_bounds = output_value_map_bounds ctx.linkage_records in
  let outs_d = fresh_var "sov_bound_outs_d" in
  let outs_l = fresh_var "sov_bound_outs_l" in
  let hash_var = fresh_var "sov_bound_hash_b" in
  let policy_var = fresh_var "sov_bound_policy_b" in
  let name_var = fresh_var "sov_bound_name_b" in
  let zero_v = fresh_var "sov_bound_zero" in
  let script_cred = fresh_var "sov_bound_script_cred" in

  let rec scan current_list remaining acc_term =
    if remaining <= 0 then acc_term
    else
      let head_out = fresh_var "sov_bound_head" in
      let to_flds = fresh_var "sov_bound_toflds" in
      let addr_d = fresh_var "sov_bound_addr" in
      let addr_flds = fresh_var "sov_bound_aflds" in
      let cred_d = fresh_var "sov_bound_cred" in
      let value_d = fresh_var "sov_bound_val" in
      let outer_pairs = fresh_var "sov_bound_outer" in
      let amount = fresh_var "sov_bound_amt" in
      let delta = fresh_var "sov_bound_delta" in
      let new_acc = fresh_var "sov_bound_acc1" in
      let tail_lst = fresh_var "sov_bound_tail" in
      let is_empty = fresh_var "sov_bound_empty" in
      let cred_eq = fresh_var "sov_bound_credeq" in

      let k_empty = fresh_cont "sov_bound_empk" in
      let k_add = fresh_cont "sov_bound_addk" in

      let after_add =
        if remaining = 1 then
          TVar new_acc
        else
          bind_primop PTailList [ TVar current_list ] tail_lst
            (scan tail_lst (remaining - 1) (TVar new_acc))
      in
      let continue_after_delta =
        TLetCont
          ( k_add,
            [ new_acc ],
            after_add,
            TPrimApp (PAdd, [ acc_term; TVar delta ], k_add) )
      in
      let with_delta delta_term =
        TLet (delta, delta_term, continue_after_delta)
      in
      let read_asset =
        access_field_at to_flds Cabol_common.Plutus_v3.TxOut.value value_d
          (bind_primop PUnMapData [ TVar value_d ] outer_pairs
             (TLet
                ( amount,
                  (match value_bounds with
                   | Some (policy_limit, token_limit) ->
                       bounded_value_of_asset_lookup
                         ~policy_data_term:(TVar policy_var)
                         ~name_data_term:(TVar name_var)
                         ~policy_limit ~token_limit
                         (TVar outer_pairs)
                   | None ->
                       value_of_asset_lookup
                         ~policy_data_term:(TVar policy_var)
                         ~name_data_term:(TVar name_var)
                         (TVar outer_pairs)),
                  TVar amount )))
      in
      let check_credential_delta =
        script_credential_equals cred_d script_cred cred_eq
          (TIf (TVar cred_eq, read_asset, TVar zero_v))
      in
      let inspect_head_delta =
        bind_primop PHeadList [ TVar current_list ] head_out
          (unpack_constr_fields head_out to_flds
             (access_field_at to_flds Cabol_common.Plutus_v3.TxOut.address
                addr_d
                (unpack_constr_fields addr_d addr_flds
                   (access_field_at addr_flds 0 cred_d
                      check_credential_delta))))
      in
      TLetCont
        ( k_empty,
          [ is_empty ],
          TIf (TVar is_empty, acc_term, with_delta inspect_head_delta),
          TPrimApp (PNullList, [ TVar current_list ], k_empty) )
  in
  with_script_credential ctx ~hash_data_term ~hash_var ~script_cred
    (TLet
      ( policy_var,
        policy_data_term,
        TLet
          ( name_var,
            name_data_term,
            with_txinfo_list_field ctx txinfo_var
              Cabol_common.Plutus_v3.TxInfo.outputs outs_d outs_l
              (TLet
                 ( zero_v,
                   mk_value (VInt 0),
                   scan outs_l limit (TVar zero_v) )))))

(** Combined status for the common bounded guard sequence:

    {[
      count-tx-outputs-at-script(hash) == 1
      sum-output-value-at-script(hash, policy, name) == expected
    ]}

    Return 0 when both guards pass, 1 when the count guard would reject,
    and 2 when the count passes but the value guard would reject. This
    preserves source reject ordering while scanning the bounded output
    list only once. *)
let bounded_outputs_at_script_count_one_value_status_lookup ctx
    ~hash_data_term ~policy_data_term ~name_data_term ~expected limit =
  let txinfo_var = find_txinfo_var ctx in
  let value_bounds = output_value_map_bounds ctx.linkage_records in
  let outs_d = fresh_var "sov_one_value_outs_d" in
  let outs_l = fresh_var "sov_one_value_outs_l" in
  let hash_var = fresh_var "sov_one_value_hash_b" in
  let script_cred = fresh_var "sov_one_value_script_cred" in
  let policy_var = fresh_var "sov_one_value_policy_b" in
  let name_var = fresh_var "sov_one_value_name_b" in
  let expected_var = fresh_var "sov_one_value_expected" in

  let count_failure = mk_value (VInt 1) in
  let value_failure = mk_value (VInt 2) in
  let success = mk_value (VInt 0) in

  let finish_seen value_ok_term =
    TIf (value_ok_term, success, value_failure)
  in

  let rec scan_unseen current_list remaining =
    if remaining <= 0 then count_failure
    else
      let head_out = fresh_var "sov_one_value_head" in
      let to_flds = fresh_var "sov_one_value_toflds" in
      let addr_d = fresh_var "sov_one_value_addr" in
      let addr_flds = fresh_var "sov_one_value_aflds" in
      let cred_d = fresh_var "sov_one_value_cred" in
      let value_d = fresh_var "sov_one_value_val" in
      let outer_pairs = fresh_var "sov_one_value_outer" in
      let amount = fresh_var "sov_one_value_amt" in
      let amount_ok = fresh_var "sov_one_value_amount_ok" in
      let tail_lst = fresh_var "sov_one_value_tail" in
      let is_empty = fresh_var "sov_one_value_empty" in
      let cred_eq = fresh_var "sov_one_value_credeq" in

      let k_empty = fresh_cont "sov_one_value_empk" in
      let k_amount = fresh_cont "sov_one_value_amountk" in

      let read_asset_and_continue continue_with =
        access_field_at to_flds Cabol_common.Plutus_v3.TxOut.value value_d
          (bind_primop PUnMapData [ TVar value_d ] outer_pairs
             (TLet
                ( amount,
                  (match value_bounds with
                   | Some (policy_limit, token_limit) ->
                       bounded_value_of_asset_lookup
                         ~policy_data_term:(TVar policy_var)
                         ~name_data_term:(TVar name_var)
                         ~policy_limit ~token_limit
                         (TVar outer_pairs)
                   | None ->
                       value_of_asset_lookup
                         ~policy_data_term:(TVar policy_var)
                         ~name_data_term:(TVar name_var)
                         (TVar outer_pairs)),
                  TLetCont
                    ( k_amount,
                      [ amount_ok ],
                      continue_with (TVar amount_ok),
                      TPrimApp
                        (PEq, [ TVar amount; TVar expected_var ], k_amount) )
                )))
      in
      let inspect_head =
        let continue_without_match =
          if remaining = 1 then count_failure
          else scan_unseen tail_lst (remaining - 1)
        in
        let continue_after_match value_ok_next =
          if remaining = 1 then finish_seen value_ok_next
          else scan_seen tail_lst (remaining - 1) value_ok_next
        in
        let check_credential =
          script_credential_equals cred_d script_cred cred_eq
            (TIf
               ( TVar cred_eq,
                 read_asset_and_continue continue_after_match,
                 continue_without_match ))
        in
        bind_primop PHeadList [ TVar current_list ] head_out
          (unpack_constr_fields head_out to_flds
             (access_field_at to_flds Cabol_common.Plutus_v3.TxOut.address
                addr_d
                (unpack_constr_fields addr_d addr_flds
                   (access_field_at addr_flds 0 cred_d check_credential))))
      in
      let inspect_nonempty =
        if remaining = 1 then inspect_head
        else
          bind_primop PTailList [ TVar current_list ] tail_lst
            inspect_head
      in
      TLetCont
        ( k_empty,
          [ is_empty ],
          TIf (TVar is_empty, count_failure, inspect_nonempty),
          TPrimApp (PNullList, [ TVar current_list ], k_empty) )
  and scan_seen current_list remaining value_ok_term =
    if remaining <= 0 then finish_seen value_ok_term
    else
      let head_out = fresh_var "sov_one_value_head" in
      let to_flds = fresh_var "sov_one_value_toflds" in
      let addr_d = fresh_var "sov_one_value_addr" in
      let addr_flds = fresh_var "sov_one_value_aflds" in
      let cred_d = fresh_var "sov_one_value_cred" in
      let tail_lst = fresh_var "sov_one_value_tail" in
      let is_empty = fresh_var "sov_one_value_empty" in
      let cred_eq = fresh_var "sov_one_value_credeq" in

      let k_empty = fresh_cont "sov_one_value_empk" in

      let inspect_head =
        let continue_without_match =
          if remaining = 1 then finish_seen value_ok_term
          else scan_seen tail_lst (remaining - 1) value_ok_term
        in
        let check_credential =
          script_credential_equals cred_d script_cred cred_eq
            (TIf (TVar cred_eq, count_failure, continue_without_match))
        in
        bind_primop PHeadList [ TVar current_list ] head_out
          (unpack_constr_fields head_out to_flds
             (access_field_at to_flds Cabol_common.Plutus_v3.TxOut.address
                addr_d
                (unpack_constr_fields addr_d addr_flds
                   (access_field_at addr_flds 0 cred_d check_credential))))
      in
      let inspect_nonempty =
        if remaining = 1 then inspect_head
        else
          bind_primop PTailList [ TVar current_list ] tail_lst
            inspect_head
      in
      TLetCont
        ( k_empty,
          [ is_empty ],
          TIf (TVar is_empty, finish_seen value_ok_term, inspect_nonempty),
          TPrimApp (PNullList, [ TVar current_list ], k_empty) )
  in
  with_script_credential ctx ~hash_data_term ~hash_var ~script_cred
    (TLet
      ( policy_var,
        policy_data_term,
        TLet
          ( name_var,
            name_data_term,
            TLet
              ( expected_var,
                mk_value (VInt expected),
                with_txinfo_list_field ctx txinfo_var
                  Cabol_common.Plutus_v3.TxInfo.outputs outs_d outs_l
                  (scan_unseen outs_l limit) ))))

(** read-output-datum-field-{int,bytes,data}: find the FIRST output at
    [hash_data_term], assert its datum is an inline OutputDatum
    (Constr 2 [Data]), and return field [field_idx] of the inner
    Data Constr — optionally unwrapped via [unwrap_op] (PUnIData or
    PUnBData), or returned as raw Data when [unwrap_op] is [None].
    Aborts via TError if no output matches or the datum isn't
    inline. *)
let bounded_read_output_datum_field_lookup ctx
    ~hash_data_term ~field_idx ~unwrap_op limit =
  let txinfo_var = find_txinfo_var ctx in
  let outs_d     = fresh_var "rod_bound_outs_d" in
  let outs_l     = fresh_var "rod_bound_outs_l" in
  let hash_var   = fresh_var "rod_bound_hash_b" in
  let one_int    = fresh_var "rod_bound_one_t" in
  let two_int    = fresh_var "rod_bound_two_t" in

  let rec scan current_list remaining =
    if remaining <= 0 then
      mk_error "no output found at expected script-hash"
    else
      let head_out    = fresh_var "rod_bound_head" in
      let to_flds     = fresh_var "rod_bound_toflds" in
      let addr_d      = fresh_var "rod_bound_addr" in
      let addr_flds   = fresh_var "rod_bound_aflds" in
      let cred_d      = fresh_var "rod_bound_cred" in
      let cred_pair   = fresh_var "rod_bound_cpair" in
      let cred_tag    = fresh_var "rod_bound_ctag" in
      let cred_flds   = fresh_var "rod_bound_cflds" in
      let actual_hash = fresh_var "rod_bound_ahash" in
      let datum_d     = fresh_var "rod_bound_dat_d" in
      let datum_pair  = fresh_var "rod_bound_dat_p" in
      let datum_tag   = fresh_var "rod_bound_dat_t" in
      let datum_flds  = fresh_var "rod_bound_dat_f" in
      let inline_d    = fresh_var "rod_bound_inl_d" in
      let inline_pair = fresh_var "rod_bound_inl_p" in
      let inline_flds = fresh_var "rod_bound_inl_f" in
      let target_d    = fresh_var "rod_bound_tgt_d" in
      let tail_lst    = fresh_var "rod_bound_tail" in
      let is_empty    = fresh_var "rod_bound_empty" in
      let is_script   = fresh_var "rod_bound_isscr" in
      let hash_eq     = fresh_var "rod_bound_hashe" in
      let is_inline   = fresh_var "rod_bound_isinl" in

      let k_empty = fresh_cont "rod_bound_empk" in
      let k_isscr = fresh_cont "rod_bound_iscr" in
      let k_match = fresh_cont "rod_bound_mtk" in
      let k_isinl = fresh_cont "rod_bound_inlk" in

      let continue =
        bind_primop PTailList [TVar current_list] tail_lst
          (scan tail_lst (remaining - 1))
      in
      let on_match =
        let return_target =
          match unwrap_op with
          | Some op ->
              let result_var = fresh_var "rod_bound_result" in
              bind_primop op [TVar target_d] result_var (TVar result_var)
          | None ->
              TVar target_d
        in
        access_field_at to_flds Cabol_common.Plutus_v3.TxOut.datum datum_d
          (bind_primop PUnConstrData [TVar datum_d] datum_pair
            (bind_primop PFstPair [TVar datum_pair] datum_tag
              (TLetCont (k_isinl, [is_inline],
                TIf (TVar is_inline,
                  bind_primop PSndPair [TVar datum_pair] datum_flds
                    (bind_primop PHeadList [TVar datum_flds] inline_d
                      (bind_primop PUnConstrData [TVar inline_d] inline_pair
                        (bind_primop PSndPair [TVar inline_pair] inline_flds
                          (access_field_at inline_flds field_idx target_d
                            return_target)))),
                  mk_error "matched output lacks inline datum"),
                TPrimApp (PEq,
                  [TVar datum_tag; TVar two_int], k_isinl)))))
      in
      let check_hash =
        bind_primop PSndPair [TVar cred_pair] cred_flds
          (bind_primop PHeadList [TVar cred_flds] actual_hash
            (TLetCont (k_match, [hash_eq],
              TIf (TVar hash_eq, on_match, continue),
              TPrimApp (PEqualsData,
                [TVar actual_hash; TVar hash_var], k_match))))
      in
      let inspect_credential =
        bind_primop PUnConstrData [TVar cred_d] cred_pair
          (bind_primop PFstPair [TVar cred_pair] cred_tag
            (TLetCont (k_isscr, [is_script],
              TIf (TVar is_script, check_hash, continue),
              TPrimApp (PEq,
                [TVar cred_tag; TVar one_int], k_isscr))))
      in
      let inspect_address =
        unpack_constr_fields addr_d addr_flds
          (access_field_at addr_flds 0 cred_d inspect_credential)
      in
      let inspect_head =
        bind_primop PHeadList [TVar current_list] head_out
          (unpack_constr_fields head_out to_flds
            (access_field_at to_flds
               Cabol_common.Plutus_v3.TxOut.address addr_d
               inspect_address))
      in
      TLetCont (k_empty, [is_empty],
        TIf (TVar is_empty,
             mk_error "no output found at expected script-hash",
             inspect_head),
        TPrimApp (PNullList, [TVar current_list], k_empty))
  in
  TLet (hash_var, hash_data_term,
    TLet (one_int, mk_value (VInt 1),
      TLet (two_int, mk_value (VInt 2),
        with_txinfo_list_field ctx txinfo_var
          Cabol_common.Plutus_v3.TxInfo.outputs outs_d outs_l
          (scan outs_l limit))))

let read_output_datum_field_lookup ctx
    ~hash_data_term ~field_idx ~unwrap_op =
  match txinfo_occurs_bound ctx.linkage_records
          Cabol_common.Plutus_v3.TxInfo.outputs with
  | Some limit ->
      bounded_read_output_datum_field_lookup ctx
        ~hash_data_term ~field_idx ~unwrap_op limit
  | None ->
  let txinfo_var = find_txinfo_var ctx in
  let outs_d     = fresh_var "rod_outs_d"  in
  let outs_l     = fresh_var "rod_outs_l"  in
  let walker_fn  = fresh_var "rod_walker"  in
  let self_var   = fresh_var "rod_self"    in
  let lst_var    = fresh_var "rod_lst"     in

  let hash_var   = fresh_var "rod_hash_b"  in

  let head_out   = fresh_var "rod_head"    in
  let to_flds    = fresh_var "rod_toflds"  in
  let addr_d     = fresh_var "rod_addr"    in
  let addr_flds  = fresh_var "rod_aflds"   in
  let cred_d     = fresh_var "rod_cred"    in
  let cred_pair  = fresh_var "rod_cpair"   in
  let cred_tag   = fresh_var "rod_ctag"    in
  let cred_flds  = fresh_var "rod_cflds"   in
  let actual_hash = fresh_var "rod_ahash"  in
  let datum_d    = fresh_var "rod_dat_d"   in
  let datum_pair = fresh_var "rod_dat_p"   in
  let datum_tag  = fresh_var "rod_dat_t"   in
  let datum_flds = fresh_var "rod_dat_f"   in
  let inline_d   = fresh_var "rod_inl_d"   in
  let inline_pair = fresh_var "rod_inl_p"  in
  let inline_flds = fresh_var "rod_inl_f"  in
  let target_d   = fresh_var "rod_tgt_d"   in
  let tail_lst   = fresh_var "rod_tail"    in
  let is_empty   = fresh_var "rod_empty"   in
  let is_script  = fresh_var "rod_isscr"   in
  let hash_eq    = fresh_var "rod_hashe"   in
  let is_inline  = fresh_var "rod_isinl"   in
  let one_int    = fresh_var "rod_one_t"   in
  let two_int    = fresh_var "rod_two_t"   in

  let k_empty    = fresh_cont "rod_empk"   in
  let k_isscr    = fresh_cont "rod_iscr"   in
  let k_match    = fresh_cont "rod_mtk"    in
  let k_isinl    = fresh_cont "rod_inlk"   in

  let recurse_tail =
    bind_primop PTailList [TVar lst_var] tail_lst
      (TApp (TVar self_var, [TVar tail_lst]))
  in
  let on_match =
    let return_target =
      match unwrap_op with
      | Some op ->
          let result_var = fresh_var "rod_result" in
          bind_primop op [TVar target_d] result_var (TVar result_var)
      | None ->
          TVar target_d
    in
    access_field_at to_flds Cabol_common.Plutus_v3.TxOut.datum datum_d
      (bind_primop PUnConstrData [TVar datum_d] datum_pair
        (bind_primop PFstPair [TVar datum_pair] datum_tag
          (TLet (two_int, mk_value (VInt 2),
            TLetCont (k_isinl, [is_inline],
              TIf (TVar is_inline,
                bind_primop PSndPair [TVar datum_pair] datum_flds
                  (bind_primop PHeadList [TVar datum_flds] inline_d
                    (bind_primop PUnConstrData [TVar inline_d] inline_pair
                      (bind_primop PSndPair [TVar inline_pair] inline_flds
                        (access_field_at inline_flds field_idx target_d
                          return_target)))),
                mk_error "matched output lacks inline datum"),
              TPrimApp (PEq, [TVar datum_tag; TVar two_int], k_isinl))))))
  in
  let check_hash =
    bind_primop PSndPair [TVar cred_pair] cred_flds
      (bind_primop PHeadList [TVar cred_flds] actual_hash
        (TLetCont (k_match, [hash_eq],
          TIf (TVar hash_eq, on_match, recurse_tail),
          TPrimApp (PEqualsData,
            [TVar actual_hash; TVar hash_var], k_match))))
  in
  let inspect_head =
    bind_primop PHeadList [TVar lst_var] head_out
      (unpack_constr_fields head_out to_flds
        (access_field_at to_flds
           Cabol_common.Plutus_v3.TxOut.address addr_d
          (unpack_constr_fields addr_d addr_flds
            (access_field_at addr_flds 0 cred_d
              (bind_primop PUnConstrData [TVar cred_d] cred_pair
                (bind_primop PFstPair [TVar cred_pair] cred_tag
                  (TLet (one_int, mk_value (VInt 1),
                    TLetCont (k_isscr, [is_script],
                      TIf (TVar is_script, check_hash, recurse_tail),
                      TPrimApp (PEq,
                        [TVar cred_tag; TVar one_int], k_isscr)))))))))) in
  let walker_body =
    TLetCont (k_empty, [is_empty],
      TIf (TVar is_empty,
           mk_error "no output found at expected script-hash",
           inspect_head),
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
  TLet (hash_var, hash_data_term,
    with_txinfo_list_field ctx txinfo_var
      Cabol_common.Plutus_v3.TxInfo.outputs outs_d outs_l
      (TLet (walker_fn, fix_term,
        TApp (TVar walker_fn, [TVar outs_l]))))

(** [read-output-datum script-hash] — the whole inline datum of the
    first output at [script-hash] (Wave 3e-1, CAP-03/CU-183 continuation
    tag). The natural sibling of the [read-output-datum-field-*] family:
    same walker and match discipline, but returns the inline datum Data
    whole instead of one Constr field, so the contract can switch on the
    continuation tag itself (e.g. via [data-constr-tag]). A non-inline
    OutputDatum (absent hash, bare hash) fails closed — the continuation
    must carry its state inline. Unbounded fix walk (no LINKAGE OCCURS
    bound variant); a declared bound is simply not consulted. *)
let read_output_datum_lookup ctx ~hash_data_term =
  let txinfo_var = find_txinfo_var ctx in
  let outs_d     = fresh_var "rod_outs_d"  in
  let outs_l     = fresh_var "rod_outs_l"  in
  let walker_fn  = fresh_var "rod_walker"  in
  let self_var   = fresh_var "rod_self"    in
  let lst_var    = fresh_var "rod_lst"     in

  let hash_var   = fresh_var "rod_hash_b"  in

  let head_out   = fresh_var "rod_head"    in
  let to_flds    = fresh_var "rod_toflds"  in
  let addr_d     = fresh_var "rod_addr"    in
  let addr_flds  = fresh_var "rod_aflds"   in
  let cred_d     = fresh_var "rod_cred"    in
  let cred_pair  = fresh_var "rod_cpair"   in
  let cred_tag   = fresh_var "rod_ctag"    in
  let cred_flds  = fresh_var "rod_cflds"   in
  let actual_hash = fresh_var "rod_ahash"  in
  let datum_d    = fresh_var "rod_dat_d"   in
  let datum_pair = fresh_var "rod_dat_p"   in
  let datum_tag  = fresh_var "rod_dat_t"   in
  let datum_flds = fresh_var "rod_dat_f"   in
  let inline_d   = fresh_var "rod_inl_d"   in
  let tail_lst   = fresh_var "rod_tail"    in
  let is_empty   = fresh_var "rod_empty"   in
  let is_script  = fresh_var "rod_isscr"   in
  let hash_eq    = fresh_var "rod_hashe"   in
  let is_inline  = fresh_var "rod_isinl"   in
  let one_int    = fresh_var "rod_scrone"  in
  let two_int    = fresh_var "rod_inltwo"  in

  let k_empty    = fresh_cont "rod_empk"   in
  let k_isscr    = fresh_cont "rod_iscr"   in
  let k_match    = fresh_cont "rod_mtk"    in
  let k_isinl    = fresh_cont "rod_inlk"   in

  let recurse_tail =
    bind_primop PTailList [TVar lst_var] tail_lst
      (TApp (TVar self_var, [TVar tail_lst]))
  in
  let on_match =
    access_field_at to_flds Cabol_common.Plutus_v3.TxOut.datum datum_d
      (bind_primop PUnConstrData [TVar datum_d] datum_pair
        (bind_primop PFstPair [TVar datum_pair] datum_tag
          (TLet (two_int, mk_value (VInt 2),
            TLetCont (k_isinl, [is_inline],
              TIf (TVar is_inline,
                bind_primop PSndPair [TVar datum_pair] datum_flds
                  (bind_primop PHeadList [TVar datum_flds] inline_d
                    (TVar inline_d)),
                mk_error "matched output lacks inline datum"),
              TPrimApp (PEq, [TVar datum_tag; TVar two_int], k_isinl))))))
  in
  let check_hash =
    bind_primop PSndPair [TVar cred_pair] cred_flds
      (bind_primop PHeadList [TVar cred_flds] actual_hash
        (TLetCont (k_match, [hash_eq],
          TIf (TVar hash_eq, on_match, recurse_tail),
          TPrimApp (PEqualsData,
            [TVar actual_hash; TVar hash_var], k_match))))
  in
  let inspect_head =
    bind_primop PHeadList [TVar lst_var] head_out
      (unpack_constr_fields head_out to_flds
        (access_field_at to_flds
           Cabol_common.Plutus_v3.TxOut.address addr_d
          (unpack_constr_fields addr_d addr_flds
            (access_field_at addr_flds 0 cred_d
              (bind_primop PUnConstrData [TVar cred_d] cred_pair
                (bind_primop PFstPair [TVar cred_pair] cred_tag
                  (TLet (one_int, mk_value (VInt 1),
                    TLetCont (k_isscr, [is_script],
                      TIf (TVar is_script, check_hash, recurse_tail),
                      TPrimApp (PEq,
                        [TVar cred_tag; TVar one_int], k_isscr))))))))))
  in
  let walker_body =
    TLetCont (k_empty, [is_empty],
      TIf (TVar is_empty,
           mk_error "no output found at expected script-hash",
           inspect_head),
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
  TLet (hash_var, hash_data_term,
    with_txinfo_list_field ctx txinfo_var
      Cabol_common.Plutus_v3.TxInfo.outputs outs_d outs_l
      (TLet (walker_fn, fix_term,
        TApp (TVar walker_fn, [TVar outs_l]))))

(** {2 V-C gap-closure value probes}

    Per-side value folds, per-value asset enumeration, and
    runtime-indexed positional asset reads extending the CALL
    catalogue per work order WO-VC (gap-closure-2026-10-03, lane
    V-C). These are the substrate targets the four FE lanes
    (V-P/V-A/V-K/V-L) build their sanctioned predicates on.

    Lowering follows the established walker templates above:
    bounded [TailList] scans when the side's [OCCURS] bound is
    declared in LINKAGE, [fix]-combinator folds otherwise; per-side
    asset reads reuse [value_of_asset_lookup] /
    [bounded_value_of_asset_lookup] (respecting the declared
    INPUT/OUTPUT/MINT value-map bounds) and lovelace reads reuse
    [lovelace_of_value_pairs_lookup]. Missing map keys contribute 0
    (the established probe semantics); a malformed value shape
    (e.g. [UnMapData] on a non-Map) still fails closed at runtime,
    and the runtime-indexed reads error on an out-of-range index. *)

(** True when [txinfo_field] elements are [TxInInfo] wrappers
    (inputs / reference inputs: [Constr 0 [TxOutRef, TxOut]], the
    resolved [TxOut] at field 1) rather than bare [TxOut]s
    (outputs). *)
let vc_side_is_wrapped = function
  | f -> f = Cabol_common.Plutus_v3.TxInfo.inputs
         || f = Cabol_common.Plutus_v3.TxInfo.reference_inputs

(** Project the resolved [TxOut] field list of one side element into
    [result_var]. For wrapped sides this walks the TxInInfo [Constr]
    fields and takes field 1; for outputs the element IS the [TxOut]. *)
let vc_txout_fields_of_element ~side ~prefix elem_var result_var body =
  if vc_side_is_wrapped side then
    let in_flds = fresh_var (prefix ^ "iflds") in
    let txout_d = fresh_var (prefix ^ "txout") in
    unpack_constr_fields elem_var in_flds
      (access_field_at in_flds 1 txout_d
        (unpack_constr_fields txout_d result_var body))
  else
    unpack_constr_fields elem_var result_var body

(** Declared inner/outer value-map bounds for a side's [TxOut.value]
    maps (mint and reference inputs have no declared bound names). *)
let vc_value_bounds_for side =
  if side = Cabol_common.Plutus_v3.TxInfo.outputs then
    fun linkage_records -> output_value_map_bounds linkage_records
  else if side = Cabol_common.Plutus_v3.TxInfo.inputs then
    fun linkage_records -> input_value_map_bounds linkage_records
  else fun _ -> None

(** One element's asset delta: read the element's [TxOut.value] map
    and look up [(policy, name)] (bounds-aware). *)
let vc_asset_delta ~prefix ~value_bounds ~policy_ref ~name_ref to_flds =
  let value_d = fresh_var (prefix ^ "val") in
  let outer_pairs = fresh_var (prefix ^ "outer") in
  let amount = fresh_var (prefix ^ "amt") in
  access_field_at to_flds Cabol_common.Plutus_v3.TxOut.value value_d
    (bind_primop PUnMapData [TVar value_d] outer_pairs
      (TLet (amount,
        (match value_bounds with
         | Some (policy_limit, token_limit) ->
             bounded_value_of_asset_lookup
               ~policy_data_term:policy_ref ~name_data_term:name_ref
               ~policy_limit ~token_limit (TVar outer_pairs)
         | None ->
             value_of_asset_lookup
               ~policy_data_term:policy_ref ~name_data_term:name_ref
               (TVar outer_pairs)),
        TVar amount)))

(** One element's lovelace delta (empty-policy/empty-name read). *)
let vc_lovelace_delta ~prefix ~ada_data_var to_flds =
  let value_d = fresh_var (prefix ^ "val") in
  let outer_pairs = fresh_var (prefix ^ "outer") in
  let amount = fresh_var (prefix ^ "amt") in
  access_field_at to_flds Cabol_common.Plutus_v3.TxOut.value value_d
    (bind_primop PUnMapData [TVar value_d] outer_pairs
      (TLet (amount,
        lovelace_of_value_pairs_lookup
          ~ada_data_term:(TVar ada_data_var) (TVar outer_pairs),
        TVar amount)))

(** Bounded [TailList] fold over a side's element list: per element
    compute [delta] (a term over the resolved [TxOut] field list)
    and accumulate with [PAdd]. Unrolled to [limit] slots like the
    other bounded scans — no [fix] walker, no attacker-controlled
    tail walk. *)
let vc_bounded_side_fold ctx ~prefix ~txinfo_field ~side ~delta limit =
  let txinfo_var = find_txinfo_var ctx in
  let side_d = fresh_var (prefix ^ "side_d") in
  let side_l = fresh_var (prefix ^ "side_l") in
  let zero_v = fresh_var (prefix ^ "zero") in
  let rec scan current_list remaining acc_term =
    if remaining <= 0 then acc_term
    else
      let head = fresh_var (prefix ^ "head") in
      let to_flds = fresh_var (prefix ^ "toflds") in
      let delta_v = fresh_var (prefix ^ "delta") in
      let new_acc = fresh_var (prefix ^ "acc1") in
      let tail_lst = fresh_var (prefix ^ "tail") in
      let is_empty = fresh_var (prefix ^ "empty") in
      let k_empty = fresh_cont (prefix ^ "empk") in
      let k_add = fresh_cont (prefix ^ "addk") in
      let after_add =
        if remaining = 1 then TVar new_acc
        else
          bind_primop PTailList [TVar current_list] tail_lst
            (scan tail_lst (remaining - 1) (TVar new_acc))
      in
      let element_delta =
        vc_txout_fields_of_element ~side ~prefix head to_flds
          (delta to_flds)
      in
      let inspect_head =
        bind_primop PHeadList [TVar current_list] head element_delta
      in
      TLetCont (k_empty, [is_empty],
        TIf (TVar is_empty, acc_term,
          TLet (delta_v, inspect_head,
            TLetCont (k_add, [new_acc], after_add,
              TPrimApp (PAdd, [acc_term; TVar delta_v], k_add)))),
        TPrimApp (PNullList, [TVar current_list], k_empty))
  in
  extract_txinfo_field_cached ctx txinfo_var txinfo_field side_d
    (bind_primop PUnListData [TVar side_d] side_l
      (TLet (zero_v, mk_value (VInt 0),
        scan side_l limit (TVar zero_v))))

(** Unbounded [fix]-combinator fold over a side's element list,
    shaped like [value_spent_of_asset_lookup]: the walker threads
    (list, accumulator) and recurses on the tail. *)
let vc_side_fold ctx ~prefix ~txinfo_field ~side ~delta =
  let txinfo_var = find_txinfo_var ctx in
  let side_d = fresh_var (prefix ^ "side_d") in
  let side_l = fresh_var (prefix ^ "side_l") in
  let walker_fn = fresh_var (prefix ^ "walker") in
  let self_var = fresh_var (prefix ^ "self") in
  let lst_var = fresh_var (prefix ^ "lst") in
  let acc_var = fresh_var (prefix ^ "acc") in
  let zero_v = fresh_var (prefix ^ "zero") in
  let head = fresh_var (prefix ^ "head") in
  let to_flds = fresh_var (prefix ^ "toflds") in
  let amt_var = fresh_var (prefix ^ "amt") in
  let new_acc = fresh_var (prefix ^ "acc1") in
  let tail_lst = fresh_var (prefix ^ "tail") in
  let is_empty = fresh_var (prefix ^ "empty") in
  let k_empty = fresh_cont (prefix ^ "empk") in
  let k_add = fresh_cont (prefix ^ "addk") in
  let recurse_with acc_term =
    bind_primop PTailList [TVar lst_var] tail_lst
      (TApp (TVar self_var, [TVar tail_lst; acc_term]))
  in
  let inspect_head =
    bind_primop PHeadList [TVar lst_var] head
      (vc_txout_fields_of_element ~side ~prefix head to_flds
        (TLet (amt_var, delta to_flds,
          TLetCont (k_add, [new_acc],
            recurse_with (TVar new_acc),
            TPrimApp (PAdd, [TVar acc_var; TVar amt_var], k_add)))))
  in
  let walker_body =
    TLetCont (k_empty, [is_empty],
      TIf (TVar is_empty, TVar acc_var, inspect_head),
      TPrimApp (PNullList, [TVar lst_var], k_empty))
  in
  let fix_term =
    TApp (TValue (VBuiltin "fix"), [
      TApp (TValue (VBuiltin "lambda"), [
        TVar self_var;
        TApp (TValue (VBuiltin "lambda"), [
          TVar lst_var;
          TApp (TValue (VBuiltin "lambda"), [
            TVar acc_var;
            walker_body])])])])
  in
  extract_txinfo_field_cached ctx txinfo_var txinfo_field side_d
    (bind_primop PUnListData [TVar side_d] side_l
      (TLet (walker_fn, fix_term,
        TLet (zero_v, mk_value (VInt 0),
          TApp (TVar walker_fn, [TVar side_l; TVar zero_v])))))

(** Dispatch a per-side fold to the bounded scan when the side's
    [OCCURS] bound is declared, the [fix] walker otherwise. *)
let vc_side_fold_bounded_aware ctx ~prefix ~txinfo_field ~side ~delta =
  match txinfo_occurs_bound ctx.linkage_records txinfo_field with
  | Some limit ->
      vc_bounded_side_fold ctx ~prefix ~txinfo_field ~side ~delta limit
  | None ->
      vc_side_fold ctx ~prefix ~txinfo_field ~side ~delta

(** [sum-output-value-of-asset policy name] — fold over ALL outputs
    summing the [(policy, name)] amount. The output-side mirror of
    [value-spent-of-asset]. *)
let sum_output_value_of_asset_lookup ctx ~policy_data_term
    ~name_data_term =
  let side = Cabol_common.Plutus_v3.TxInfo.outputs in
  let prefix = "svo_" in
  let policy_var = fresh_var (prefix ^ "policy_b") in
  let name_var = fresh_var (prefix ^ "name_b") in
  let value_bounds = vc_value_bounds_for side ctx.linkage_records in
  let delta to_flds =
    vc_asset_delta ~prefix ~value_bounds
      ~policy_ref:(TVar policy_var) ~name_ref:(TVar name_var) to_flds
  in
  TLet (policy_var, policy_data_term,
    TLet (name_var, name_data_term,
      vc_side_fold_bounded_aware ctx ~prefix ~txinfo_field:side ~side ~delta))

(** [sum-reference-input-value-of-asset policy name] — fold over
    [txInfo.referenceInputs] summing the [(policy, name)] amount in
    each resolved value. Reference inputs share the TxInInfo shape
    but stay on chain (not spent). *)
let sum_reference_input_value_of_asset_lookup ctx ~policy_data_term
    ~name_data_term =
  let side = Cabol_common.Plutus_v3.TxInfo.reference_inputs in
  let prefix = "svr_" in
  let policy_var = fresh_var (prefix ^ "policy_b") in
  let name_var = fresh_var (prefix ^ "name_b") in
  let value_bounds = vc_value_bounds_for side ctx.linkage_records in
  let delta to_flds =
    vc_asset_delta ~prefix ~value_bounds
      ~policy_ref:(TVar policy_var) ~name_ref:(TVar name_var) to_flds
  in
  TLet (policy_var, policy_data_term,
    TLet (name_var, name_data_term,
      vc_side_fold_bounded_aware ctx ~prefix ~txinfo_field:side ~side ~delta))

(** [sum-input-lovelace] — fold over ALL inputs summing each
    resolved value's lovelace quantity. *)
let sum_input_lovelace_lookup ctx =
  let side = Cabol_common.Plutus_v3.TxInfo.inputs in
  let prefix = "sli_" in
  let ada_data = fresh_var (prefix ^ "ada_data") in
  let delta to_flds = vc_lovelace_delta ~prefix ~ada_data_var:ada_data to_flds in
  with_ada_data ctx ada_data
    (vc_side_fold_bounded_aware ctx ~prefix ~txinfo_field:side ~side ~delta)

(** [sum-output-lovelace] — fold over ALL outputs summing each
    value's lovelace quantity. *)
let sum_output_lovelace_lookup ctx =
  let side = Cabol_common.Plutus_v3.TxInfo.outputs in
  let prefix = "slo_" in
  let ada_data = fresh_var (prefix ^ "ada_data") in
  let delta to_flds = vc_lovelace_delta ~prefix ~ada_data_var:ada_data to_flds in
  with_ada_data ctx ada_data
    (vc_side_fold_bounded_aware ctx ~prefix ~txinfo_field:side ~side ~delta)

(** [sum-reference-input-value-of-asset ""] — fold over ALL reference
    inputs summing each resolved value's lovelace quantity (the
    empty-key convention of the reference-side asset sum). *)
let sum_reference_input_lovelace_lookup ctx =
  let side = Cabol_common.Plutus_v3.TxInfo.reference_inputs in
  let prefix = "slr_" in
  let ada_data = fresh_var (prefix ^ "ada_data") in
  let delta to_flds = vc_lovelace_delta ~prefix ~ada_data_var:ada_data to_flds in
  with_ada_data ctx ada_data
    (vc_side_fold_bounded_aware ctx ~prefix ~txinfo_field:side ~side ~delta)

(** Literal-index reference-input TxOut field navigation (Wave 3e-1,
    CAP-09/CU-028 beacon): the [inputs_txout_fields_uncached] shape over
    [txInfo.referenceInputs] (V3 field 1). Reference inputs share the
    TxInInfo (Constr 0 [TxOutRef, TxOut]) shape with spent inputs, so
    only the field selection differs. Uncached: the indexed caches
    cover inputs/outputs only. *)
let reference_inputs_txout_fields_uncached ctx n =
  let txinfo = find_txinfo_var ctx in
  let inputs_data = fresh_var "vrf_ins_d" in
  let inputs_list = fresh_var "vrf_ins_l" in
  let input_data = fresh_var "vrf_in" in
  let input_fields = fresh_var "vrf_in_fields" in
  let resolved_data = fresh_var "vrf_resolved" in
  let out_fields = fresh_var "vrf_out_fields" in
  extract_txinfo_field_cached ctx txinfo
    Cabol_common.Plutus_v3.TxInfo.reference_inputs inputs_data (
      bind_primop PUnListData [TVar inputs_data] inputs_list (
        access_field_at inputs_list n input_data (
          unpack_constr_fields input_data input_fields (
            access_field_at input_fields 1 resolved_data (
              unpack_constr_fields resolved_data out_fields (TVar out_fields))))))

(** Same extraction shape for
    [txInfo.referenceInputs[N].resolved.value]. *)
let reference_inputs_value_pair_list ctx n =
  let out_fields = fresh_var "vrf_out_fields" in
  let value_data = fresh_var "vrf_value" in
  let unmap_result = fresh_var "vrf_outer_unmap" in
  TLet (out_fields, reference_inputs_txout_fields_uncached ctx n,
    access_field_at out_fields
      Cabol_common.Plutus_v3.TxOut.value value_data (
        bind_primop PUnMapData [TVar value_data]
          unmap_result (TVar unmap_result)))

let reference_input_lovelace_value_at_index_lookup ctx n =
  let ada_data = fresh_var "vrf_lov_ada_data" in
  with_ada_data ctx ada_data
    (lovelace_of_value_pairs_lookup
      ~ada_data_term:(TVar ada_data)
      (reference_inputs_value_pair_list ctx n))

let reference_input_asset_value_at_index_lookup ctx n
    ~policy_data_term ~name_data_term =
  (* Reference inputs carry no declared value-map bounds
     ([vc_value_bounds_for] covers inputs/outputs/mint only). *)
  value_of_asset_lookup
    ~policy_data_term
    ~name_data_term
    (reference_inputs_value_pair_list ctx n)

(** Bounded fold over a side counting elements whose payment
    credential is a [ScriptCredential] matching [hash_data_term]
    AND whose value carries [(policy, name)] with a quantity > 0.
    Presence is a quantity comparison ([0 < amount]), the exact
    probe semantics value equality composes from. *)
let vc_bounded_count_side_at_script_with_asset ctx ~prefix ~txinfo_field
    ~side ~hash_data_term ~policy_data_term ~name_data_term limit =
  let txinfo_var = find_txinfo_var ctx in
  let value_bounds = vc_value_bounds_for side ctx.linkage_records in
  let side_d = fresh_var (prefix ^ "side_d") in
  let side_l = fresh_var (prefix ^ "side_l") in
  let zero_v = fresh_var (prefix ^ "zero") in
  let one_v = fresh_var (prefix ^ "one") in
  let hash_var = fresh_var (prefix ^ "hash_b") in
  let policy_var = fresh_var (prefix ^ "policy_b") in
  let name_var = fresh_var (prefix ^ "name_b") in
  let script_cred = fresh_var (prefix ^ "script_cred") in
  let rec scan current_list remaining acc_term =
    if remaining <= 0 then acc_term
    else
      let head = fresh_var (prefix ^ "head") in
      let to_flds = fresh_var (prefix ^ "toflds") in
      let addr_d = fresh_var (prefix ^ "addr") in
      let addr_flds = fresh_var (prefix ^ "aflds") in
      let cred_d = fresh_var (prefix ^ "cred") in
      let value_d = fresh_var (prefix ^ "val") in
      let outer_pairs = fresh_var (prefix ^ "outer") in
      let amount = fresh_var (prefix ^ "amt") in
      let is_present = fresh_var (prefix ^ "present") in
      let delta = fresh_var (prefix ^ "delta") in
      let new_acc = fresh_var (prefix ^ "acc1") in
      let tail_lst = fresh_var (prefix ^ "tail") in
      let is_empty = fresh_var (prefix ^ "empty") in
      let cred_eq = fresh_var (prefix ^ "credeq") in
      let k_empty = fresh_cont (prefix ^ "empk") in
      let k_add = fresh_cont (prefix ^ "addk") in
      let k_pos = fresh_cont (prefix ^ "posk") in
      (* Delta shape (as in bounded_count_outputs_at_script_lookup):
         compute this element's 0/1 count delta first — one PAdd, one
         tail — so the unrolled scan never duplicates the rest-scan
         at a decision point. *)
      let after_add =
        if remaining = 1 then TVar new_acc
        else
          bind_primop PTailList [TVar current_list] tail_lst
            (scan tail_lst (remaining - 1) (TVar new_acc))
      in
      let continue_after_delta =
        TLetCont (k_add, [new_acc], after_add,
          TPrimApp (PAdd, [acc_term; TVar delta], k_add))
      in
      let read_amount =
        access_field_at to_flds Cabol_common.Plutus_v3.TxOut.value value_d
          (bind_primop PUnMapData [TVar value_d] outer_pairs
            (TLet (amount,
              (match value_bounds with
               | Some (policy_limit, token_limit) ->
                   bounded_value_of_asset_lookup
                     ~policy_data_term:(TVar policy_var)
                     ~name_data_term:(TVar name_var)
                     ~policy_limit ~token_limit (TVar outer_pairs)
               | None ->
                   value_of_asset_lookup
                     ~policy_data_term:(TVar policy_var)
                     ~name_data_term:(TVar name_var)
                     (TVar outer_pairs)),
              TLetCont (k_pos, [is_present],
                TIf (TVar is_present, TVar one_v, TVar zero_v),
                TPrimApp (PLt, [TVar zero_v; TVar amount], k_pos)))))
      in
      let check_credential_delta =
        script_credential_equals cred_d script_cred cred_eq
          (TIf (TVar cred_eq, read_amount, TVar zero_v))
      in
      let element =
        vc_txout_fields_of_element ~side ~prefix head to_flds
          (access_field_at to_flds
             Cabol_common.Plutus_v3.TxOut.address addr_d
            (unpack_constr_fields addr_d addr_flds
              (access_field_at addr_flds 0 cred_d check_credential_delta)))
      in
      let inspect_head_delta =
        bind_primop PHeadList [TVar current_list] head element
      in
      TLetCont (k_empty, [is_empty],
        TIf (TVar is_empty, acc_term,
          TLet (delta, inspect_head_delta, continue_after_delta)),
        TPrimApp (PNullList, [TVar current_list], k_empty))
  in
  with_script_credential ctx ~hash_data_term ~hash_var ~script_cred
    (TLet (policy_var, policy_data_term,
      TLet (name_var, name_data_term,
        TLet (one_v, mk_value (VInt 1),
          extract_txinfo_field_cached ctx txinfo_var txinfo_field side_d
            (bind_primop PUnListData [TVar side_d] side_l
              (TLet (zero_v, mk_value (VInt 0),
                scan side_l limit (TVar zero_v))))))))

(** Unbounded [fix] walker for {vc_bounded_count_side_at_script_with_asset}. *)
let vc_count_side_at_script_with_asset ctx ~prefix ~txinfo_field ~side
    ~hash_data_term ~policy_data_term ~name_data_term =
  let txinfo_var = find_txinfo_var ctx in
  let value_bounds = vc_value_bounds_for side ctx.linkage_records in
  let side_d = fresh_var (prefix ^ "side_d") in
  let side_l = fresh_var (prefix ^ "side_l") in
  let walker_fn = fresh_var (prefix ^ "walker") in
  let self_var = fresh_var (prefix ^ "self") in
  let lst_var = fresh_var (prefix ^ "lst") in
  let acc_var = fresh_var (prefix ^ "acc") in
  let zero_v = fresh_var (prefix ^ "zero") in
  let one_v = fresh_var (prefix ^ "one") in
  let hash_var = fresh_var (prefix ^ "hash_b") in
  let policy_var = fresh_var (prefix ^ "policy_b") in
  let name_var = fresh_var (prefix ^ "name_b") in
  let script_cred = fresh_var (prefix ^ "script_cred") in
  let head = fresh_var (prefix ^ "head") in
  let to_flds = fresh_var (prefix ^ "toflds") in
  let addr_d = fresh_var (prefix ^ "addr") in
  let addr_flds = fresh_var (prefix ^ "aflds") in
  let cred_d = fresh_var (prefix ^ "cred") in
  let cred_pair = fresh_var (prefix ^ "cpair") in
  let cred_tag = fresh_var (prefix ^ "ctag") in
  let cred_flds = fresh_var (prefix ^ "cflds") in
  let actual_hash = fresh_var (prefix ^ "ahash") in
  let value_d = fresh_var (prefix ^ "val") in
  let outer_pairs = fresh_var (prefix ^ "outer") in
  let amount = fresh_var (prefix ^ "amt") in
  let is_present = fresh_var (prefix ^ "present") in
  let new_acc = fresh_var (prefix ^ "acc1") in
  let tail_lst = fresh_var (prefix ^ "tail") in
  let is_empty = fresh_var (prefix ^ "empty") in
  let is_script = fresh_var (prefix ^ "isscr") in
  let hash_eq = fresh_var (prefix ^ "hashe") in
  let one_int = fresh_var (prefix ^ "scrone") in
  let k_empty = fresh_cont (prefix ^ "empk") in
  let k_isscr = fresh_cont (prefix ^ "iscrk") in
  let k_match = fresh_cont (prefix ^ "mtk") in
  let k_add = fresh_cont (prefix ^ "addk") in
  let k_pos = fresh_cont (prefix ^ "posk") in
  let recurse_with acc_term =
    bind_primop PTailList [TVar lst_var] tail_lst
      (TApp (TVar self_var, [TVar tail_lst; acc_term]))
  in
  let count_match =
    TLetCont (k_add, [new_acc], recurse_with (TVar new_acc),
      TPrimApp (PAdd, [TVar acc_var; TVar one_v], k_add))
  in
  let read_amount =
    access_field_at to_flds Cabol_common.Plutus_v3.TxOut.value value_d
      (bind_primop PUnMapData [TVar value_d] outer_pairs
        (TLet (amount,
          (match value_bounds with
           | Some (policy_limit, token_limit) ->
               bounded_value_of_asset_lookup
                 ~policy_data_term:(TVar policy_var)
                 ~name_data_term:(TVar name_var)
                 ~policy_limit ~token_limit (TVar outer_pairs)
           | None ->
               value_of_asset_lookup
                 ~policy_data_term:(TVar policy_var)
                 ~name_data_term:(TVar name_var)
                 (TVar outer_pairs)),
          TLetCont (k_pos, [is_present],
            TIf (TVar is_present, count_match,
              recurse_with (TVar acc_var)),
            TPrimApp (PLt, [TVar zero_v; TVar amount], k_pos)))))
  in
  let check_hash =
    bind_primop PSndPair [TVar cred_pair] cred_flds
      (bind_primop PHeadList [TVar cred_flds] actual_hash
        (TLetCont (k_match, [hash_eq],
          TIf (TVar hash_eq, read_amount, recurse_with (TVar acc_var)),
          TPrimApp (PEqualsData,
            [TVar actual_hash; TVar hash_var], k_match))))
  in
  let element =
    vc_txout_fields_of_element ~side ~prefix head to_flds
      (access_field_at to_flds
         Cabol_common.Plutus_v3.TxOut.address addr_d
        (unpack_constr_fields addr_d addr_flds
          (access_field_at addr_flds 0 cred_d
            (bind_primop PUnConstrData [TVar cred_d] cred_pair
              (bind_primop PFstPair [TVar cred_pair] cred_tag
                (TLet (one_int, mk_value (VInt 1),
                  TLetCont (k_isscr, [is_script],
                    TIf (TVar is_script, check_hash,
                      recurse_with (TVar acc_var)),
                    TPrimApp (PEq,
                      [TVar cred_tag; TVar one_int], k_isscr)))))))))
  in
  let inspect_head =
    bind_primop PHeadList [TVar lst_var] head element
  in
  let walker_body =
    TLetCont (k_empty, [is_empty],
      TIf (TVar is_empty, TVar acc_var, inspect_head),
      TPrimApp (PNullList, [TVar lst_var], k_empty))
  in
  let fix_term =
    TApp (TValue (VBuiltin "fix"), [
      TApp (TValue (VBuiltin "lambda"), [
        TVar self_var;
        TApp (TValue (VBuiltin "lambda"), [
          TVar lst_var;
          TApp (TValue (VBuiltin "lambda"), [
            TVar acc_var;
            walker_body])])])])
  in
  with_script_credential ctx ~hash_data_term ~hash_var ~script_cred
    (TLet (policy_var, policy_data_term,
      TLet (name_var, name_data_term,
        TLet (one_v, mk_value (VInt 1),
          TLet (zero_v, mk_value (VInt 0),
            extract_txinfo_field_cached ctx txinfo_var txinfo_field side_d
              (bind_primop PUnListData [TVar side_d] side_l
                (TLet (walker_fn, fix_term,
                  TApp (TVar walker_fn, [TVar side_l; TVar zero_v])))))))))

(** [count-tx-outputs-at-script-with-asset hash policy name] —
    outputs-side presence census at a script. *)
let count_outputs_at_script_with_asset_lookup ctx ~hash_data_term
    ~policy_data_term ~name_data_term =
  let side = Cabol_common.Plutus_v3.TxInfo.outputs in
  match txinfo_occurs_bound ctx.linkage_records side with
  | Some limit ->
      vc_bounded_count_side_at_script_with_asset ctx
        ~prefix:"cwa_" ~txinfo_field:side ~side ~hash_data_term
        ~policy_data_term ~name_data_term limit
  | None ->
      vc_count_side_at_script_with_asset ctx
        ~prefix:"cwa_" ~txinfo_field:side ~side ~hash_data_term
        ~policy_data_term ~name_data_term

(** [count-tx-inputs-at-script-with-asset hash policy name] —
    inputs-side presence census at a script. *)
let count_inputs_at_script_with_asset_lookup ctx ~hash_data_term
    ~policy_data_term ~name_data_term =
  let side = Cabol_common.Plutus_v3.TxInfo.inputs in
  match txinfo_occurs_bound ctx.linkage_records side with
  | Some limit ->
      vc_bounded_count_side_at_script_with_asset ctx
        ~prefix:"cwi_" ~txinfo_field:side ~side ~hash_data_term
        ~policy_data_term ~name_data_term limit
  | None ->
      vc_count_side_at_script_with_asset ctx
        ~prefix:"cwi_" ~txinfo_field:side ~side ~hash_data_term
        ~policy_data_term ~name_data_term

(** Bounded distinct-asset census over an already-decoded Value pair
    list: every (policy, token) entry with a non-empty inner map
    counts as one asset. Bounded by the declared OUTPUT/INPUT/MINT
    value-map [OCCURS] bounds. *)
let vc_bounded_count_value_assets ~prefix ~policy_limit ~token_limit
    pairs_var =
  let one_v = fresh_var (prefix ^ "one") in
  let rec scan_inner current_list remaining acc_term =
    if remaining <= 0 then acc_term
    else
      let is_empty = fresh_var (prefix ^ "tok_empty") in
      let new_acc = fresh_var (prefix ^ "tok_acc1") in
      let tail_lst = fresh_var (prefix ^ "tok_tail") in
      let k_empty = fresh_cont (prefix ^ "tok_empk") in
      let k_add = fresh_cont (prefix ^ "tok_addk") in
      let advance acc_next =
        if remaining = 1 then acc_next
        else
          bind_primop PTailList [TVar current_list] tail_lst
            (scan_inner tail_lst (remaining - 1) acc_next)
      in
      TLetCont (k_empty, [is_empty],
        TIf (TVar is_empty, acc_term,
          TLetCont (k_add, [new_acc], advance (TVar new_acc),
            TPrimApp (PAdd, [acc_term; TVar one_v], k_add))),
        TPrimApp (PNullList, [TVar current_list], k_empty))
  in
  let rec scan_outer current_list remaining acc_term =
    if remaining <= 0 then acc_term
    else
      let head_p = fresh_var (prefix ^ "pol_head") in
      let inner_map_d = fresh_var (prefix ^ "inner_m") in
      let inner_pairs = fresh_var (prefix ^ "inner_p") in
      let inner_count = fresh_var (prefix ^ "inner_cnt") in
      let new_acc = fresh_var (prefix ^ "pol_acc1") in
      let tail_lst = fresh_var (prefix ^ "pol_tail") in
      let is_empty = fresh_var (prefix ^ "pol_empty") in
      let k_empty = fresh_cont (prefix ^ "pol_empk") in
      let k_add = fresh_cont (prefix ^ "pol_addk") in
      let advance acc_next =
        if remaining = 1 then acc_next
        else
          bind_primop PTailList [TVar current_list] tail_lst
            (scan_outer tail_lst (remaining - 1) acc_next)
      in
      let read_inner =
        bind_primop PSndPair [TVar head_p] inner_map_d
          (bind_primop PUnMapData [TVar inner_map_d] inner_pairs
            (TLet (inner_count,
              scan_inner inner_pairs token_limit (mk_value (VInt 0)),
              TLetCont (k_add, [new_acc], advance (TVar new_acc),
                TPrimApp (PAdd, [acc_term; TVar inner_count], k_add)))))
      in
      let inspect_head =
        bind_primop PHeadList [TVar current_list] head_p read_inner
      in
      TLetCont (k_empty, [is_empty],
        TIf (TVar is_empty, acc_term, inspect_head),
        TPrimApp (PNullList, [TVar current_list], k_empty))
  in
  TLet (one_v, mk_value (VInt 1),
    scan_outer pairs_var policy_limit (mk_value (VInt 0)))

(** Unbounded [fix] walker variant of
    {vc_bounded_count_value_assets}: an inner walker counts one
    policy's token entries, an outer walker folds the policies. *)
let vc_count_value_assets ~prefix pairs_var =
  let pairs = fresh_var (prefix ^ "pairs") in
  let inner_walker = fresh_var (prefix ^ "tok_walker") in
  let inner_self = fresh_var (prefix ^ "tok_self") in
  let inner_lst = fresh_var (prefix ^ "tok_lst") in
  let inner_acc = fresh_var (prefix ^ "tok_acc") in
  let inner_one = fresh_var (prefix ^ "tok_one") in
  let inner_head = fresh_var (prefix ^ "tok_head") in
  let inner_new_acc = fresh_var (prefix ^ "tok_acc1") in
  let inner_tail = fresh_var (prefix ^ "tok_tail") in
  let inner_empty = fresh_var (prefix ^ "tok_empty") in
  let k_inner_empty = fresh_cont (prefix ^ "tok_empk") in
  let k_inner_add = fresh_cont (prefix ^ "tok_addk") in
  let inner_body =
    TLetCont (k_inner_empty, [inner_empty],
      TIf (TVar inner_empty, TVar inner_acc,
        bind_primop PHeadList [TVar inner_lst] inner_head
          (TLetCont (k_inner_add, [inner_new_acc],
            bind_primop PTailList [TVar inner_lst] inner_tail
              (TApp (TVar inner_self,
                [TVar inner_tail; TVar inner_new_acc])),
            TPrimApp (PAdd,
              [TVar inner_acc; TVar inner_one], k_inner_add)))),
      TPrimApp (PNullList, [TVar inner_lst], k_inner_empty))
  in
  let inner_fix =
    TApp (TValue (VBuiltin "fix"), [
      TApp (TValue (VBuiltin "lambda"), [
        TVar inner_self;
        TApp (TValue (VBuiltin "lambda"), [
          TVar inner_lst;
          TApp (TValue (VBuiltin "lambda"), [
            TVar inner_acc;
            inner_body])])])])
  in
  let outer_walker = fresh_var (prefix ^ "pol_walker") in
  let outer_self = fresh_var (prefix ^ "pol_self") in
  let outer_lst = fresh_var (prefix ^ "pol_lst") in
  let outer_acc = fresh_var (prefix ^ "pol_acc") in
  let outer_zero = fresh_var (prefix ^ "pol_zero") in
  let outer_head = fresh_var (prefix ^ "pol_head") in
  let inner_map_d = fresh_var (prefix ^ "inner_m") in
  let inner_pairs = fresh_var (prefix ^ "inner_p") in
  let inner_count = fresh_var (prefix ^ "inner_cnt") in
  let outer_new_acc = fresh_var (prefix ^ "pol_acc1") in
  let outer_tail = fresh_var (prefix ^ "pol_tail") in
  let outer_empty = fresh_var (prefix ^ "pol_empty") in
  let k_outer_empty = fresh_cont (prefix ^ "pol_empk") in
  let k_outer_add = fresh_cont (prefix ^ "pol_addk") in
  let outer_body =
    TLetCont (k_outer_empty, [outer_empty],
      TIf (TVar outer_empty, TVar outer_acc,
        bind_primop PHeadList [TVar outer_lst] outer_head
          (bind_primop PSndPair [TVar outer_head] inner_map_d
            (bind_primop PUnMapData [TVar inner_map_d] inner_pairs
              (TLet (inner_count,
                TApp (TVar inner_walker,
                  [TVar inner_pairs; TVar outer_zero]),
                TLetCont (k_outer_add, [outer_new_acc],
                  bind_primop PTailList [TVar outer_lst] outer_tail
                    (TApp (TVar outer_self,
                      [TVar outer_tail; TVar outer_new_acc])),
                  TPrimApp (PAdd,
                    [TVar outer_acc; TVar inner_count], k_outer_add))))))),
      TPrimApp (PNullList, [TVar outer_lst], k_outer_empty))
  in
  let outer_fix =
    TApp (TValue (VBuiltin "fix"), [
      TApp (TValue (VBuiltin "lambda"), [
        TVar outer_self;
        TApp (TValue (VBuiltin "lambda"), [
          TVar outer_lst;
          TApp (TValue (VBuiltin "lambda"), [
            TVar outer_acc;
            outer_body])])])])
  in
  (* Loop constants referenced inside the fix bodies ([inner_one] by
     the inner walker, [outer_zero] as the outer seed accumulator)
     must be bound BEFORE the fix terms — the
     [count_outputs_at_script_lookup] idiom; binding them after the
     walker leaves them free and the backend rejects the term with
     [BE-CPS-WF] Free variable in CPS. *)
  TLet (pairs, TVar pairs_var,
    TLet (inner_one, mk_value (VInt 1),
      TLet (outer_zero, mk_value (VInt 0),
        TLet (inner_walker, inner_fix,
          TLet (outer_walker, outer_fix,
            TApp (TVar outer_walker,
              [TVar pairs; TVar outer_zero]))))))

(** Count the distinct assets of an already-decoded Value pair list,
    bounded by the declared value-map bounds when available. *)
let vc_count_value_assets_bounded_aware ~prefix
    ~value_map_bounds ~pairs_var =
  match value_map_bounds with
  | Some (policy_limit, token_limit) ->
      vc_bounded_count_value_assets ~prefix ~policy_limit ~token_limit
        pairs_var
  | None -> vc_count_value_assets ~prefix pairs_var

(** [count-output-assets N] — number of distinct [(policy, name)]
    assets carried by [txInfo.outputs[N].value]. *)
let count_output_assets_lookup ctx n =
  let prefix = "cao_" in
  let pairs_var = fresh_var (prefix ^ "pairs") in
  TLet (pairs_var, outputs_value_pair_list ctx n,
    vc_count_value_assets_bounded_aware ~prefix
      ~value_map_bounds:(output_value_map_bounds ctx.linkage_records)
      ~pairs_var)

(** [count-input-assets N] — number of distinct assets carried by
    [txInfo.inputs[N].resolved.value]. *)
let count_input_assets_lookup ctx n =
  let prefix = "cai_" in
  let pairs_var = fresh_var (prefix ^ "pairs") in
  TLet (pairs_var, inputs_value_pair_list ctx n,
    vc_count_value_assets_bounded_aware ~prefix
      ~value_map_bounds:(input_value_map_bounds ctx.linkage_records)
      ~pairs_var)

(** [count-mint-assets] — number of distinct assets carried by
    [txInfo.mint]. *)
let count_mint_assets_lookup ctx =
  let prefix = "cam_" in
  let pairs_var = fresh_var (prefix ^ "pairs") in
  TLet (pairs_var, mint_value_pair_list ctx,
    vc_count_value_assets_bounded_aware ~prefix
      ~value_map_bounds:(mint_value_map_bounds ctx.linkage_records)
      ~pairs_var)

(** Bounded per-policy distinct-asset census over an already-decoded
    Value pair list: the number of token entries carried by the (at
    most one) outer entry whose policy key equals [policy_data_term];
    0 when no outer entry matches. Bounded by the declared MINT
    value-map [OCCURS] bounds. (R4MV: the spending-side per-policy
    mint census.) *)
let vc_bounded_count_value_assets_under_policy ~prefix ~policy_limit
    ~token_limit pairs_var policy_data_term =
  let one_v = fresh_var (prefix ^ "one") in
  let rec scan_inner current_list remaining acc_term =
    if remaining <= 0 then acc_term
    else
      let is_empty = fresh_var (prefix ^ "tok_empty") in
      let new_acc = fresh_var (prefix ^ "tok_acc1") in
      let tail_lst = fresh_var (prefix ^ "tok_tail") in
      let k_empty = fresh_cont (prefix ^ "tok_empk") in
      let k_add = fresh_cont (prefix ^ "tok_addk") in
      let advance acc_next =
        if remaining = 1 then acc_next
        else
          let k_tail = fresh_cont (prefix ^ "tok_tailk") in
          TLetCont (k_tail, [tail_lst],
            scan_inner tail_lst (remaining - 1) acc_next,
            TPrimApp (PTailList, [TVar current_list], k_tail))
      in
      TLetCont (k_empty, [is_empty],
        TIf (TVar is_empty, acc_term,
          TLetCont (k_add, [new_acc], advance (TVar new_acc),
            TPrimApp (PAdd, [acc_term; TVar one_v], k_add))),
        TPrimApp (PNullList, [TVar current_list], k_empty))
  in
  let rec scan_outer current_list remaining acc_term =
    if remaining <= 0 then acc_term
    else
      let head_p = fresh_var (prefix ^ "pol_head") in
      let policy_key = fresh_var (prefix ^ "pol_key") in
      let matched = fresh_var (prefix ^ "pol_match") in
      let inner_map_d = fresh_var (prefix ^ "inner_m") in
      let inner_pairs = fresh_var (prefix ^ "inner_p") in
      let inner_count = fresh_var (prefix ^ "inner_cnt") in
      let new_acc = fresh_var (prefix ^ "pol_acc1") in
      let tail_lst = fresh_var (prefix ^ "pol_tail") in
      let is_empty = fresh_var (prefix ^ "pol_empty") in
      let k_empty = fresh_cont (prefix ^ "pol_empk") in
      let k_head = fresh_cont (prefix ^ "pol_headk") in
      let k_fst = fresh_cont (prefix ^ "pol_fstk") in
      let k_eq = fresh_cont (prefix ^ "pol_eqk") in
      let k_add = fresh_cont (prefix ^ "pol_addk") in
      let advance acc_next =
        if remaining = 1 then acc_next
        else
          let k_tail = fresh_cont (prefix ^ "pol_tailk") in
          TLetCont (k_tail, [tail_lst],
            scan_outer tail_lst (remaining - 1) acc_next,
            TPrimApp (PTailList, [TVar current_list], k_tail))
      in
      let read_inner =
        bind_primop PSndPair [TVar head_p] inner_map_d
          (bind_primop PUnMapData [TVar inner_map_d] inner_pairs
            (TLet (inner_count,
              scan_inner inner_pairs token_limit
                (mk_value (VInt 0)),
              TLetCont (k_add, [new_acc], advance (TVar new_acc),
                TPrimApp (PAdd, [acc_term; TVar inner_count], k_add)))))
      in
      let skip_head = advance acc_term in
      let inspect_head =
        TLetCont (k_head, [head_p],
          TLetCont (k_fst, [policy_key],
            TLetCont (k_eq, [matched],
              TIf (TVar matched, read_inner, skip_head),
              TPrimApp (PEqualsData,
                [TVar policy_key; policy_data_term], k_eq)),
            TPrimApp (PFstPair, [TVar head_p], k_fst)),
          TPrimApp (PHeadList, [TVar current_list], k_head))
      in
      TLetCont (k_empty, [is_empty],
        TIf (TVar is_empty, acc_term, inspect_head),
        TPrimApp (PNullList, [TVar current_list], k_empty))
  in
  TLet (one_v, mk_value (VInt 1),
    scan_outer pairs_var policy_limit (mk_value (VInt 0)))

(** Unbounded [fix]-walker variant of
    {vc_bounded_count_value_assets_under_policy}: an inner walker
    counts one policy's token entries, an outer walker folds the
    policies adding the inner count only where the policy key
    matches. *)
let vc_count_value_assets_under_policy ~prefix pairs_var
    policy_data_term =
  let pairs = fresh_var (prefix ^ "pairs") in
  let inner_walker = fresh_var (prefix ^ "tok_walker") in
  let inner_self = fresh_var (prefix ^ "tok_self") in
  let inner_lst = fresh_var (prefix ^ "tok_lst") in
  let inner_acc = fresh_var (prefix ^ "tok_acc") in
  let inner_one = fresh_var (prefix ^ "tok_one") in
  let inner_head = fresh_var (prefix ^ "tok_head") in
  let inner_new_acc = fresh_var (prefix ^ "tok_acc1") in
  let inner_tail = fresh_var (prefix ^ "tok_tail") in
  let inner_empty = fresh_var (prefix ^ "tok_empty") in
  let k_inner_empty = fresh_cont (prefix ^ "tok_empk") in
  let k_inner_add = fresh_cont (prefix ^ "tok_addk") in
  let inner_body =
    TLetCont (k_inner_empty, [inner_empty],
      TIf (TVar inner_empty, TVar inner_acc,
        bind_primop PHeadList [TVar inner_lst] inner_head
          (TLetCont (k_inner_add, [inner_new_acc],
            bind_primop PTailList [TVar inner_lst] inner_tail
              (TApp (TVar inner_self,
                [TVar inner_tail; TVar inner_new_acc])),
            TPrimApp (PAdd,
              [TVar inner_acc; TVar inner_one], k_inner_add)))),
      TPrimApp (PNullList, [TVar inner_lst], k_inner_empty))
  in
  let inner_fix =
    TApp (TValue (VBuiltin "fix"), [
      TApp (TValue (VBuiltin "lambda"), [
        TVar inner_self;
        TApp (TValue (VBuiltin "lambda"), [
          TVar inner_lst;
          TApp (TValue (VBuiltin "lambda"), [
            TVar inner_acc;
            inner_body])])])])
  in
  let outer_walker = fresh_var (prefix ^ "pol_walker") in
  let outer_self = fresh_var (prefix ^ "pol_self") in
  let outer_lst = fresh_var (prefix ^ "pol_lst") in
  let outer_acc = fresh_var (prefix ^ "pol_acc") in
  let outer_zero = fresh_var (prefix ^ "pol_zero") in
  let outer_head = fresh_var (prefix ^ "pol_head") in
  let policy_key = fresh_var (prefix ^ "pol_key") in
  let matched = fresh_var (prefix ^ "pol_match") in
  let inner_map_d = fresh_var (prefix ^ "inner_m") in
  let inner_pairs = fresh_var (prefix ^ "inner_p") in
  let inner_count = fresh_var (prefix ^ "inner_cnt") in
  let outer_new_acc = fresh_var (prefix ^ "pol_acc1") in
  let outer_tail = fresh_var (prefix ^ "pol_tail") in
  let outer_empty = fresh_var (prefix ^ "pol_empty") in
  let k_outer_empty = fresh_cont (prefix ^ "pol_empk") in
  let k_head = fresh_cont (prefix ^ "pol_headk") in
  let k_fst = fresh_cont (prefix ^ "pol_fstk") in
  let k_eq = fresh_cont (prefix ^ "pol_eqk") in
  let k_outer_add = fresh_cont (prefix ^ "pol_addk") in
  let advance_tail next_acc =
    bind_primop PTailList [TVar outer_lst] outer_tail
      (TApp (TVar outer_self, [TVar outer_tail; next_acc]))
  in
  let match_branch =
    bind_primop PSndPair [TVar outer_head] inner_map_d
      (bind_primop PUnMapData [TVar inner_map_d] inner_pairs
        (TLet (inner_count,
          TApp (TVar inner_walker, [TVar inner_pairs; TVar outer_zero]),
          TLetCont (k_outer_add, [outer_new_acc],
            advance_tail (TVar outer_new_acc),
            TPrimApp (PAdd,
              [TVar outer_acc; TVar inner_count], k_outer_add)))))
  in
  let skip_branch = advance_tail (TVar outer_acc) in
  let outer_body =
    TLetCont (k_outer_empty, [outer_empty],
      TIf (TVar outer_empty, TVar outer_acc,
        bind_primop PHeadList [TVar outer_lst] outer_head
          (TLetCont (k_head, [outer_head],
            TLetCont (k_fst, [policy_key],
              TLetCont (k_eq, [matched],
                TIf (TVar matched, match_branch, skip_branch),
                TPrimApp (PEqualsData,
                  [TVar policy_key; policy_data_term], k_eq)),
              TPrimApp (PFstPair, [TVar outer_head], k_fst)),
            TPrimApp (PHeadList, [TVar outer_lst], k_head)))),
      TPrimApp (PNullList, [TVar outer_lst], k_outer_empty))
  in
  let outer_fix =
    TApp (TValue (VBuiltin "fix"), [
      TApp (TValue (VBuiltin "lambda"), [
        TVar outer_self;
        TApp (TValue (VBuiltin "lambda"), [
          TVar outer_lst;
          TApp (TValue (VBuiltin "lambda"), [
            TVar outer_acc;
            outer_body])])])])
  in
  (* Loop constants referenced inside the fix bodies ([inner_one] by
     the inner walker, [outer_zero] as the outer seed accumulator)
     must be bound BEFORE the fix terms — the
     [count_outputs_at_script_lookup] idiom; binding them after the
     walker leaves them free and the backend rejects the term with
     [BE-CPS-WF] Free variable in CPS. *)
  TLet (pairs, TVar pairs_var,
    TLet (inner_one, mk_value (VInt 1),
      TLet (outer_zero, mk_value (VInt 0),
        TLet (inner_walker, inner_fix,
          TLet (outer_walker, outer_fix,
            TApp (TVar outer_walker,
              [TVar pairs; TVar outer_zero]))))))

(** [count-mint-assets] over an explicit mint pair-list term — the
    shape for hosts that carry the TxInfo variable themselves (the
    karda locked surface); unbounded complete walk. *)
let count_mint_assets_pairs ~prefix pairs_term =
  let pairs_var = fresh_var (prefix ^ "pairs") in
  TLet (pairs_var, pairs_term, vc_count_value_assets ~prefix pairs_var)

(** [count-mint-assets-under-policy policy] over an explicit mint
    pair-list term — the shape for hosts that carry the TxInfo variable
    themselves (the karda locked surface); unbounded complete walk. *)
let count_mint_assets_under_policy_pairs ~prefix pairs_term
    ~policy_data_term =
  let pairs_var = fresh_var (prefix ^ "pairs") in
  TLet (pairs_var, pairs_term,
    vc_count_value_assets_under_policy ~prefix pairs_var policy_data_term)

(** [count-mint-assets-under-policy policy] — number of distinct
    token names [txInfo.mint] carries under [policy]. An absent
    policy reads 0. The spending-side per-policy mint census:
    combined with [count-mint-assets] it states "nothing else
    minted" (the whole count equals the under-policy count), and
    with [value-of-mint-asset] the exact [(name, quantity)] shape. *)
let count_mint_assets_under_policy_lookup ctx ~policy_data_term =
  let prefix = "camp_" in
  let pairs_var = fresh_var (prefix ^ "pairs") in
  let counted =
    match mint_value_map_bounds ctx.linkage_records with
    | Some (policy_limit, token_limit) ->
        vc_bounded_count_value_assets_under_policy ~prefix
          ~policy_limit ~token_limit pairs_var policy_data_term
    | None ->
        vc_count_value_assets_under_policy ~prefix pairs_var
          policy_data_term
  in
  TLet (pairs_var, mint_value_pair_list ctx, counted)

(** Runtime-indexed positional asset read: walk the side's element
    list decrementing [index_term] until it reaches 0, then read the
    [(policy, name)] amount of that element's value. An exhausted
    list (index beyond the last element, or negative) errors — the
    same fail-closed shape as a literal-index [HeadList] past the
    end. *)
let vc_nth_side_asset_lookup ctx ~prefix ~txinfo_field ~side
    ~index_term ~policy_data_term ~name_data_term ~error_msg =
  let txinfo_var = find_txinfo_var ctx in
  let value_bounds = vc_value_bounds_for side ctx.linkage_records in
  let side_d = fresh_var (prefix ^ "side_d") in
  let side_l = fresh_var (prefix ^ "side_l") in
  let walker_fn = fresh_var (prefix ^ "walker") in
  let self_var = fresh_var (prefix ^ "self") in
  let lst_var = fresh_var (prefix ^ "lst") in
  let idx_var = fresh_var (prefix ^ "idx") in
  let policy_var = fresh_var (prefix ^ "policy_b") in
  let name_var = fresh_var (prefix ^ "name_b") in
  let idx_zero = fresh_var (prefix ^ "idx_zero") in
  let head = fresh_var (prefix ^ "head") in
  let to_flds = fresh_var (prefix ^ "toflds") in
  let value_d = fresh_var (prefix ^ "val") in
  let outer_pairs = fresh_var (prefix ^ "outer") in
  let amount = fresh_var (prefix ^ "amt") in
  let is_at = fresh_var (prefix ^ "is_at") in
  let idx_dec = fresh_var (prefix ^ "idx_dec") in
  let tail_lst = fresh_var (prefix ^ "tail") in
  let is_empty = fresh_var (prefix ^ "empty") in
  let k_empty = fresh_cont (prefix ^ "empk") in
  let k_at = fresh_cont (prefix ^ "atk") in
  let k_dec = fresh_cont (prefix ^ "deck") in
  let read_head_amount =
    vc_txout_fields_of_element ~side ~prefix head to_flds
      (access_field_at to_flds Cabol_common.Plutus_v3.TxOut.value value_d
        (bind_primop PUnMapData [TVar value_d] outer_pairs
          (TLet (amount,
            (match value_bounds with
             | Some (policy_limit, token_limit) ->
                 bounded_value_of_asset_lookup
                   ~policy_data_term:(TVar policy_var)
                   ~name_data_term:(TVar name_var)
                   ~policy_limit ~token_limit (TVar outer_pairs)
             | None ->
                 value_of_asset_lookup
                   ~policy_data_term:(TVar policy_var)
                   ~name_data_term:(TVar name_var)
                   (TVar outer_pairs)),
            TVar amount))))
  in
  let walker_body =
    TLetCont (k_empty, [is_empty],
      TIf (TVar is_empty,
        mk_error error_msg,
        bind_primop PHeadList [TVar lst_var] head
          (TLetCont (k_at, [is_at],
            TIf (TVar is_at, read_head_amount,
              TLetCont (k_dec, [idx_dec],
                bind_primop PTailList [TVar lst_var] tail_lst
                  (TApp (TVar self_var, [TVar tail_lst; TVar idx_dec])),
                TPrimApp (PSub,
                  [TVar idx_var; mk_value (VInt 1)], k_dec))),
            TPrimApp (PEq, [TVar idx_var; TVar idx_zero], k_at)))),
      TPrimApp (PNullList, [TVar lst_var], k_empty))
  in
  let fix_term =
    TApp (TValue (VBuiltin "fix"), [
      TApp (TValue (VBuiltin "lambda"), [
        TVar self_var;
        TApp (TValue (VBuiltin "lambda"), [
          TVar lst_var;
          TApp (TValue (VBuiltin "lambda"), [
            TVar idx_var;
            walker_body])])])])
  in
  TLet (policy_var, policy_data_term,
    TLet (name_var, name_data_term,
      TLet (idx_var, index_term,
        extract_txinfo_field_cached ctx txinfo_var txinfo_field side_d
          (bind_primop PUnListData [TVar side_d] side_l
            (TLet (idx_zero, mk_value (VInt 0),
              TLet (walker_fn, fix_term,
                TApp (TVar walker_fn, [TVar side_l; TVar idx_var]))))))))

(** [value-of-nth-input-asset i policy name] — runtime-indexed
    [txInfo.inputs] asset read. *)
let nth_input_asset_lookup ctx ~index_term ~policy_data_term
    ~name_data_term =
  let side = Cabol_common.Plutus_v3.TxInfo.inputs in
  vc_nth_side_asset_lookup ctx ~prefix:"vni_" ~txinfo_field:side ~side
    ~index_term ~policy_data_term ~name_data_term
    ~error_msg:"value-of-nth-input-asset: input index out of range"

(** [value-of-nth-output-asset i policy name] — runtime-indexed
    [txInfo.outputs] asset read. *)
let nth_output_asset_lookup ctx ~index_term ~policy_data_term
    ~name_data_term =
  let side = Cabol_common.Plutus_v3.TxInfo.outputs in
  vc_nth_side_asset_lookup ctx ~prefix:"vno_" ~txinfo_field:side ~side
    ~index_term ~policy_data_term ~name_data_term
    ~error_msg:"value-of-nth-output-asset: output index out of range"

(** [value-of-nth-reference-input-asset i policy name] — runtime-indexed
    [txInfo.referenceInputs] asset read (Wave 3e-1, CAP-01/CU-014).
    Reference inputs share the TxInInfo shape with spent inputs, so the
    side walker is the same modulo field and prefix. An out-of-range or
    negative index fails closed, matching the inputs/outputs nth shape.
    Empty policy/name literals read the (empty, empty) ledger ADA key. *)
let nth_reference_input_asset_lookup ctx ~index_term ~policy_data_term
    ~name_data_term =
  let side = Cabol_common.Plutus_v3.TxInfo.reference_inputs in
  vc_nth_side_asset_lookup ctx ~prefix:"vnr_" ~txinfo_field:side ~side
    ~index_term ~policy_data_term ~name_data_term
    ~error_msg:"value-of-nth-reference-input-asset: reference input index out of range"

(** {2 I-C gap-closure own-script identity (WO-I-C, gap-closure-2026-10-03)}

    The running validator's own Plutus credential, always derived
    from the transaction context — never from a source literal
    (FAM-2 family law: the compiler never hashes a label to invent
    an identity).

    Credential Data shape is [Constr 0 [B pkh]] (PubKeyHash) or
    [Constr 1 [B script-hash]] (ScriptCredential).  The V3 preamble
    binds the per-purpose identity pieces unconditionally:
    [CURRENT-SPENDING-UTXO] (Spending ScriptInfo field 0, TxOutRef
    Data), [CURRENT-POLICY-ID] (Minting currency symbol, Data
    ByteString, roundtrip-validated) and [CURRENT-STAKE-CRED]
    (Rewarding ScriptInfo field 0, Credential Data).  Malformed
    credential shapes fault the UPLC machine via the same
    [UnConstrData] / [HeadList] / [UnBData] contract as the
    read-*-datum-field family — fail-closed. *)

(** [own_spending_credential_lookup ctx result_var body] — scan
    [txInfo.inputs] (unbounded fix walker) for the entry whose
    TxOutRef (field 0) equals the preamble-bound
    CURRENT-SPENDING-UTXO and bind [result_var] to the payment
    credential of its resolved output (TxOut address field 0).
    Exhausting the list binds nothing and fails closed — the spent
    input must be among [txInfo.inputs]. *)
let own_spending_credential_lookup ctx result_var body =
  let txinfo_var = find_txinfo_var ctx in
  let inputs_d   = fresh_var "ic_own_ins_d"  in
  let inputs_l   = fresh_var "ic_own_ins_l"  in
  let walker_fn  = fresh_var "ic_own_walker" in
  let self_var   = fresh_var "ic_own_self"   in
  let lst_var    = fresh_var "ic_own_lst"    in
  let spent_ref  = fresh_var "ic_own_ref"    in
  let head_in    = fresh_var "ic_own_head"   in
  let in_flds    = fresh_var "ic_own_iflds"  in
  let out_ref    = fresh_var "ic_own_outref" in
  let ref_match  = fresh_var "ic_own_refmt"  in
  let txout_d    = fresh_var "ic_own_txout"  in
  let to_flds    = fresh_var "ic_own_toflds" in
  let addr_d     = fresh_var "ic_own_addr"   in
  let addr_flds  = fresh_var "ic_own_aflds"  in
  let cred_d     = fresh_var "ic_own_cred"   in
  let tail_lst   = fresh_var "ic_own_tail"   in
  let is_empty   = fresh_var "ic_own_empty"  in
  let k_empty    = fresh_cont "ic_own_empk"  in
  let k_ref      = fresh_cont "ic_own_refk"  in
  let recurse_tail =
    bind_primop PTailList [TVar lst_var] tail_lst
      (TApp (TVar self_var, [TVar tail_lst]))
  in
  let walker_body =
    TLetCont (k_empty, [is_empty],
      TIf (TVar is_empty,
        TError
          "I-C: the spending input is not among txInfo.inputs \
           (fail-closed)",
        bind_primop PHeadList [TVar lst_var] head_in
          (unpack_constr_fields head_in in_flds
            (access_field_at in_flds 0 out_ref
              (TLetCont (k_ref, [ref_match],
                 TIf (TVar ref_match,
                   access_field_at in_flds 1 txout_d
                     (unpack_constr_fields txout_d to_flds
                       (access_field_at to_flds
                          Cabol_common.Plutus_v3.TxOut.address addr_d
                         (unpack_constr_fields addr_d addr_flds
                           (access_field_at addr_flds 0 cred_d
                             (TLet (result_var, TVar cred_d, body)))))),
                   recurse_tail),
                 TPrimApp (PEqualsData,
                   [TVar out_ref; TVar spent_ref], k_ref)))))),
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
  TLet (spent_ref, TVar "CURRENT-SPENDING-UTXO",
    extract_txinfo_field_cached ctx txinfo_var
      Cabol_common.Plutus_v3.TxInfo.inputs inputs_d
      (bind_primop PUnListData [TVar inputs_d] inputs_l
        (TLet (walker_fn, fix_term,
          TApp (TVar walker_fn, [TVar inputs_l])))))

(** [own_script_credential_lookup ctx result_var body] — bind
    [result_var] to the running validator's own Credential Data.
    Spending derives it from the context (the spent input's payment
    credential); Minting reconstructs
    [ScriptCredential (CURRENT-POLICY-ID)]; Rewarding rebinds the
    preamble-bound CURRENT-STAKE-CRED. *)
let own_script_credential_lookup ctx result_var body =
  match lowering_purpose ctx with
  | Spending -> own_spending_credential_lookup ctx result_var body
  | Minting -> construct_script_credential "CURRENT-POLICY-ID" result_var body
  | Rewarding -> TLet (result_var, TVar "CURRENT-STAKE-CRED", body)
  | Certifying | Voting | Proposing ->
      (* Unreachable through the CALL layer, which rejects these
         purposes with a located diagnostic before lowering. *)
      TError "I-C: own-script-credential is undefined for this purpose"

(** [credential_hash_payload ~prefix cred_var k] — validate
    [cred_var] is a ScriptCredential ([Constr 1 [B _]]) and pass its
    hash payload Data to [k].  A PubKeyHash credential or a
    malformed shape fails closed. *)
let script_credential_hash_payload ~prefix
    (cred_var : Cps_ast.var)
    (k : Cps_ast.term -> Cps_ast.term) : Cps_ast.term =
  let pair     = fresh_var (prefix ^ "pair")    in
  let tag      = fresh_var (prefix ^ "tag")     in
  let flds     = fresh_var (prefix ^ "flds")    in
  let payload  = fresh_var (prefix ^ "payload") in
  let one      = fresh_var (prefix ^ "one")     in
  let tag_is   = fresh_var (prefix ^ "tagis")   in
  let k_tag    = fresh_cont (prefix ^ "tagk")   in
  bind_primop PUnConstrData [TVar cred_var] pair
    (bind_primop PFstPair [TVar pair] tag
      (TLet (one, mk_value (VInt 1),
        TLetCont (k_tag, [tag_is],
          TIf (TVar tag_is,
            bind_primop PSndPair [TVar pair] flds
              (bind_primop PHeadList [TVar flds] payload (k (TVar payload))),
            TError
              "I-C: the running validator's own credential is not a \
               ScriptCredential (fail-closed)"),
          TPrimApp (PEq, [TVar tag; TVar one], k_tag)))))


(** [own_script_hash_data_lookup ctx ~prefix k] — pass the running
    validator's own script hash (Data ByteString) to [k].
    Minting: the currency symbol, already the minting script's hash;
    Spending / Rewarding: the payload of the own credential,
    validated to be a ScriptCredential. *)
let own_script_hash_data_lookup ctx ~prefix k =
  match lowering_purpose ctx with
  | Minting -> k (TVar "CURRENT-POLICY-ID")
  | Rewarding ->
      script_credential_hash_payload ~prefix "CURRENT-STAKE-CRED" k
  | Spending ->
      let cred_tmp = fresh_var (prefix ^ "cred") in
      own_script_credential_lookup ctx cred_tmp
        (script_credential_hash_payload ~prefix cred_tmp k)
  | Certifying | Voting | Proposing ->
      (* Unreachable through the CALL layer, which rejects these
         purposes with a located diagnostic before lowering. *)
      TError "I-C: own-script-hash is undefined for this purpose"

(** [own_script_hash_bytes_lookup ctx result_var body] — bind
    [result_var] to the running validator's own script hash as a raw
    bytestring (unwrapped from its Data ByteString payload), so it
    compares against [PIC X(n)] datum fields with plain bytestring
    equality, exactly like the read-*-datum-field-bytes family. *)
let own_script_hash_bytes_lookup ctx result_var body =
  own_script_hash_data_lookup ctx ~prefix:"ic_osh_"
    (fun payload_data ->
       bind_primop PUnBData [payload_data] result_var body)

(** [script_credentials_equal_lookup ~cred_a_term ~cred_b_term] — a
    CPS term evaluating to 1 when two Credential Data values are
    equal, 0 otherwise.  Equality is tag-sensitive and bytewise on
    the credential payload: [UnBData] both payloads (a non-bytestring
    payload faults the machine — fail-closed) and compare with
    [EqualsByteString]. *)
let script_credentials_equal_lookup ~cred_a_term ~cred_b_term =
  let a_pair    = fresh_var "ice_a_pair"    in
  let a_tag     = fresh_var "ice_a_tag"     in
  let a_flds    = fresh_var "ice_a_flds"    in
  let a_payload = fresh_var "ice_a_payload" in
  let a_bytes   = fresh_var "ice_a_bytes"   in
  let b_pair    = fresh_var "ice_b_pair"    in
  let b_tag     = fresh_var "ice_b_tag"     in
  let b_flds    = fresh_var "ice_b_flds"    in
  let b_payload = fresh_var "ice_b_payload" in
  let b_bytes   = fresh_var "ice_b_bytes"   in
  let tags_equal = fresh_var "ice_tags_eq"  in
  let bytes_equal = fresh_var "ice_bytes_eq" in
  let k_tags    = fresh_cont "ice_tags"     in
  let k_bytes   = fresh_cont "ice_bytes"    in
  bind_primop PUnConstrData [cred_a_term] a_pair
    (bind_primop PUnConstrData [cred_b_term] b_pair
      (bind_primop PFstPair [TVar a_pair] a_tag
        (bind_primop PFstPair [TVar b_pair] b_tag
          (bind_primop PSndPair [TVar a_pair] a_flds
            (bind_primop PSndPair [TVar b_pair] b_flds
              (bind_primop PHeadList [TVar a_flds] a_payload
                (bind_primop PHeadList [TVar b_flds] b_payload
                  (bind_primop PUnBData [TVar a_payload] a_bytes
                    (bind_primop PUnBData [TVar b_payload] b_bytes
                      (TLetCont (k_tags, [tags_equal],
                         TIf (TVar tags_equal,
                           TLetCont (k_bytes, [bytes_equal],
                             TIf (TVar bytes_equal,
                               mk_value (VInt 1),
                               mk_value (VInt 0)),
                             TPrimApp (PEqualsByteString,
                               [TVar a_bytes; TVar b_bytes], k_bytes)),
                           mk_value (VInt 0)),
                         TPrimApp (PEq,
                           [TVar a_tag; TVar b_tag], k_tags))))))))))))

(** {2 XR gap-closure rewarding boundary (WO-XR-cabol, gap-closure-2026-10-03)}

    The REWARDING script purpose: the stake credential the reward is
    paid to (RewardingScript = Constr 2 [Credential], bound by the V3
    preamble as CURRENT-STAKE-CRED only after the tag/arity
    validation) and the transaction's withdrawals view
    ([txInfo.wdrl], TxInfo field 6, a Plutus Map of Credential ->
    Lovelace).

    A reward is claimed by a transaction whose withdrawal list
    carries the stake credential, so the rewarding policy is
    two-sided: the identity half is context-derived only (FAM-2 —
    never a literal), and the withdrawals half reads the map.
    Missing keys aggregate 0 (map-sum semantics; the count probes
    make presence explicit); a malformed credential key compares
    unequal ([PEqualsData] is total — it can never fabricate a
    match), and a malformed lovelace payload faults the machine via
    [UnIData] — fail-closed both ways. *)

(** [reward_credential_lookup result_var body] — bind [result_var]
    to the stake credential being rewarded (RewardingScript field 0,
    the preamble-validated CURRENT-STAKE-CRED).  Callers gate this on
    the REWARDING purpose before lowering; under any other purpose the
    preamble never binds the name and the CALL layer rejects with a
    located diagnostic. *)
let reward_credential_lookup result_var body =
  TLet (result_var, TVar "CURRENT-STAKE-CRED", body)

(** [withdrawals_pair_list ctx] — CPS term evaluating to the pair
    list of [txInfo.wdrl] ([UnMapData] of TxInfo field 6). *)
let withdrawals_pair_list ctx =
  let txinfo = find_txinfo_var ctx in
  let wdrl_data = fresh_var "xr_wdrl_d" in
  let pairs = fresh_var "xr_wdrl_pairs" in
  extract_txinfo_field_cached ctx txinfo
    Cabol_common.Plutus_v3.TxInfo.wdrl wdrl_data
    (bind_primop PUnMapData [TVar wdrl_data] pairs (TVar pairs))

(** [withdrawals_fold ctx ~prefix ~delta] — unbounded fix fold over
    the withdrawals pair list with a zero-seeded integer accumulator.
    [~delta key_var val_var] is the per-entry contribution term (a
    value): the caller decides match counting / unwrapping.  An empty
    (or absent) map folds to 0 — the map-sum semantics the count
    probes sharpen into an explicit presence test. *)
let withdrawals_fold ctx ~prefix ~delta =
  let pairs_d   = fresh_var (prefix ^ "pairs")  in
  let walker_fn = fresh_var (prefix ^ "walker") in
  let self_var  = fresh_var (prefix ^ "self")   in
  let lst_var   = fresh_var (prefix ^ "lst")    in
  let acc_var   = fresh_var (prefix ^ "acc")    in
  let zero_v    = fresh_var (prefix ^ "zero")   in
  let head_pair = fresh_var (prefix ^ "head")   in
  let key_var   = fresh_var (prefix ^ "key")    in
  let val_var   = fresh_var (prefix ^ "val")    in
  let new_acc   = fresh_var (prefix ^ "acc1")   in
  let tail_lst  = fresh_var (prefix ^ "tail")   in
  let is_empty  = fresh_var (prefix ^ "empty")  in
  let k_empty   = fresh_cont (prefix ^ "empk")  in
  let k_add     = fresh_cont (prefix ^ "addk")  in
  let walker_body =
    TLetCont (k_empty, [is_empty],
      TIf (TVar is_empty, TVar acc_var,
        bind_primop PHeadList [TVar lst_var] head_pair
          (bind_primop PFstPair [TVar head_pair] key_var
            (bind_primop PSndPair [TVar head_pair] val_var
              (TLet (new_acc, delta key_var val_var,
                TLetCont (k_add, [new_acc],
                  bind_primop PTailList [TVar lst_var] tail_lst
                    (TApp (TVar self_var, [TVar tail_lst; TVar new_acc])),
                  TPrimApp (PAdd, [TVar acc_var; TVar new_acc], k_add))))))),
      TPrimApp (PNullList, [TVar lst_var], k_empty))
  in
  let fix_term =
    TApp (TValue (VBuiltin "fix"), [
      TApp (TValue (VBuiltin "lambda"), [
        TVar self_var;
        TApp (TValue (VBuiltin "lambda"), [
          TVar lst_var;
          TApp (TValue (VBuiltin "lambda"), [
            TVar acc_var;
            walker_body])])])])
  in
  TLet (pairs_d, withdrawals_pair_list ctx,
    TLet (walker_fn, fix_term,
      TLet (zero_v, mk_value (VInt 0),
        TApp (TVar walker_fn, [TVar pairs_d; TVar zero_v]))))

(** [count_withdrawals_lookup ctx] — [count-tx-withdrawals]: the
    number of withdrawal entries in the transaction. *)
let count_withdrawals_lookup ctx =
  withdrawals_fold ctx ~prefix:"xrw_cnt_"
    ~delta:(fun _key_var _val_var -> mk_value (VInt 1))

(** [sum_withdrawal_lovelace_lookup ctx] — [sum-withdrawal-lovelace]:
    the total lovelace quantity across all withdrawal entries.
    A non-integer entry value faults [UnIData] — fail-closed. *)
let sum_withdrawal_lovelace_lookup ctx =
  withdrawals_fold ctx ~prefix:"xrw_sum_"
    ~delta:(fun _key_var val_var ->
      let amount = fresh_var "xrw_sum_amt" in
      bind_primop PUnIData [TVar val_var] amount (TVar amount))

(** TxInfo votes view (Wave 3e-1, CAP-05/CU-214): [txInfo.votes]
    (V3 field 12) is a Map (Voter -> Map GovActionId Vote), the
    votes-side sibling of the withdrawals view (field 6). *)
let votes_pair_list ctx =
  let txinfo = find_txinfo_var ctx in
  let votes_data = fresh_var "xrv_votes_d" in
  let pairs = fresh_var "xrv_votes_pairs" in
  extract_txinfo_field_cached ctx txinfo
    Cabol_common.Plutus_v3.TxInfo.votes votes_data
    (bind_primop PUnMapData [TVar votes_data] pairs (TVar pairs))

(** [count-tx-votes] — the number of voter entries in [txInfo.votes].
    The votes-side census sibling of [count-tx-withdrawals]. *)
let count_votes_lookup ctx =
  let prefix = "xrv_cnt_" in
  let pairs_d   = fresh_var (prefix ^ "pairs")  in
  let walker_fn = fresh_var (prefix ^ "walker") in
  let self_var  = fresh_var (prefix ^ "self")   in
  let lst_var   = fresh_var (prefix ^ "lst")    in
  let acc_var   = fresh_var (prefix ^ "acc")    in
  let zero_v    = fresh_var (prefix ^ "zero")   in
  let head_pair = fresh_var (prefix ^ "head")   in
  let new_acc   = fresh_var (prefix ^ "acc1")   in
  let tail_lst  = fresh_var (prefix ^ "tail")   in
  let is_empty  = fresh_var (prefix ^ "empty")  in
  let one_v     = fresh_var (prefix ^ "one")    in
  let k_empty   = fresh_cont (prefix ^ "empk")  in
  let k_add     = fresh_cont (prefix ^ "addk")  in
  let walker_body =
    TLetCont (k_empty, [is_empty],
      TIf (TVar is_empty, TVar acc_var,
        bind_primop PHeadList [TVar lst_var] head_pair
          (TLet (one_v, mk_value (VInt 1),
            TLetCont (k_add, [new_acc],
              bind_primop PTailList [TVar lst_var] tail_lst
                (TApp (TVar self_var, [TVar tail_lst; TVar new_acc])),
              TPrimApp (PAdd, [TVar acc_var; TVar one_v], k_add))))),
      TPrimApp (PNullList, [TVar lst_var], k_empty))
  in
  let fix_term =
    TApp (TValue (VBuiltin "fix"), [
      TApp (TValue (VBuiltin "lambda"), [
        TVar self_var;
        TApp (TValue (VBuiltin "lambda"), [
          TVar lst_var;
          TApp (TValue (VBuiltin "lambda"), [
            TVar acc_var;
            walker_body])])])])
  in
  TLet (pairs_d, votes_pair_list ctx,
    TLet (walker_fn, fix_term,
      TLet (zero_v, mk_value (VInt 0),
        TApp (TVar walker_fn, [TVar pairs_d; TVar zero_v]))))

(** [txinfo_list_count_lookup ctx ~prefix ~txinfo_field] — the total
    element count of a TxInfo list field (inputs/outputs), the
    list-length walk proper: [UnListData] of the field, then a
    [fix] fold adding one per element.  Elements are never inspected
    (a count is a length, not a validation — unlike the at-script /
    filtered probes, which unpack each element's fields); a non-list
    field faults [UnListData] at the untag — fail-closed.  R4CL
    (residual-closure 2026-10-05): closes the total-count half of the
    list-traversal class (CBL-25's "no list length" for the context
    lists; the at-script and address-keyed variants already key
    entries — this counts the side). *)
let txinfo_list_count_lookup ctx ~prefix ~txinfo_field =
  let txinfo_var = find_txinfo_var ctx in
  let side_d    = fresh_var (prefix ^ "d") in
  let side_l    = fresh_var (prefix ^ "l") in
  let walker_fn = fresh_var (prefix ^ "walker") in
  let self_var  = fresh_var (prefix ^ "self") in
  let lst_var   = fresh_var (prefix ^ "lst") in
  let acc_var   = fresh_var (prefix ^ "acc") in
  let zero_v    = fresh_var (prefix ^ "zero") in
  let one_v     = fresh_var (prefix ^ "one") in
  let new_acc   = fresh_var (prefix ^ "acc1") in
  let tail_lst  = fresh_var (prefix ^ "tail") in
  let is_empty  = fresh_var (prefix ^ "empty") in
  let k_empty   = fresh_cont (prefix ^ "empk") in
  let k_add     = fresh_cont (prefix ^ "addk") in
  (* The increment binds INSIDE the walker body: a let from outside the
     fix lambda would be a free variable after CPS optimization (the
     value test caught exactly that shape). *)
  let walker_body =
    TLetCont (k_empty, [is_empty],
      TIf (TVar is_empty, TVar acc_var,
        bind_primop PTailList [TVar lst_var] tail_lst
          (TLet (one_v, mk_value (VInt 1),
            TLetCont (k_add, [new_acc],
              TApp (TVar self_var, [TVar tail_lst; TVar new_acc]),
              TPrimApp (PAdd, [TVar acc_var; TVar one_v], k_add))))),
      TPrimApp (PNullList, [TVar lst_var], k_empty))
  in
  let fix_term =
    TApp (TValue (VBuiltin "fix"), [
      TApp (TValue (VBuiltin "lambda"), [
        TVar self_var;
        TApp (TValue (VBuiltin "lambda"), [
          TVar lst_var;
          TApp (TValue (VBuiltin "lambda"), [
            TVar acc_var;
            walker_body])])])])
  in
  extract_txinfo_field_cached ctx txinfo_var txinfo_field side_d
    (bind_primop PUnListData [TVar side_d] side_l
      (TLet (walker_fn, fix_term,
        TLet (zero_v, mk_value (VInt 0),
          TApp (TVar walker_fn, [TVar side_l; TVar zero_v])))))

(** [count_withdrawals_at_credential_lookup ctx ~cred_data_term] —
    [count-tx-withdrawals-at-credential]: entries whose key
    credential equals [cred_data_term].  Key equality is
    [PEqualsData] — tag-sensitive, total, and never true on a
    malformed key. *)
let count_withdrawals_at_credential_lookup ctx ~cred_data_term =
  let cred_var = fresh_var "xrw_cc_cred" in
  TLet (cred_var, cred_data_term,
    withdrawals_fold ctx ~prefix:"xrw_cc_"
      ~delta:(fun key_var _val_var ->
        let matched = fresh_var "xrw_cc_eq" in
        let k_eq = fresh_cont "xrw_cc_eqk" in
        TLetCont (k_eq, [matched],
          TIf (TVar matched, mk_value (VInt 1), mk_value (VInt 0)),
          TPrimApp (PEqualsData, [TVar key_var; TVar cred_var], k_eq))))

(** [withdrawal_lovelace_at_credential_lookup ctx ~cred_data_term] —
    [withdrawal-lovelace-at-credential]: the lovelace quantity
    withdrawn at [cred_data_term].  No matching entry contributes 0
    (map-sum semantics — pair [count-tx-withdrawals-at-credential]
    with it to separate "absent" from "zero"); a non-integer value
    faults [UnIData]. *)
let withdrawal_lovelace_at_credential_lookup ctx ~cred_data_term =
  let cred_var = fresh_var "xrw_lc_cred" in
  TLet (cred_var, cred_data_term,
    withdrawals_fold ctx ~prefix:"xrw_lc_"
      ~delta:(fun key_var val_var ->
        let matched = fresh_var "xrw_lc_eq" in
        let amount = fresh_var "xrw_lc_amt" in
        let k_eq = fresh_cont "xrw_lc_eqk" in
        TLetCont (k_eq, [matched],
          TIf (TVar matched,
            bind_primop PUnIData [TVar val_var] amount (TVar amount),
            mk_value (VInt 0)),
          TPrimApp (PEqualsData, [TVar key_var; TVar cred_var], k_eq))))
