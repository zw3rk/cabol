(** Expression and condition transformation for CABOL CPS.

    Transforms CABOL operands, arithmetic expressions, and conditions into
    CPS terms. These transforms are non-recursive with respect to statement
    transforms — they only call each other. *)

open Cabol_common.Ast
open Cps_ast
open Transform_context
module Error = Transform_error
module Utils = Transform_utils

let fresh_var = Utils.fresh_var
let fresh_cont = Utils.fresh_cont
let mk_var = Utils.mk_var
let mk_value = Utils.mk_value

let is_empty_literal_operand = function
  | OpLiteral "" -> true
  | _ -> false

let same_ident a b =
  String.uppercase_ascii a = String.uppercase_ascii b

(** True iff [id] is bound by an identity local override: the entry
    maps the name to itself, so the binder holds a native value, not
    a Data chain. That is the loop-accumulator contract
    ([Transform_perform.make_accumulator_init] unwraps LINKAGE leaves
    before the loop) and the shared-function parameter contract (call
    sites pass unwrapped values): use sites must not unwrap the
    binder again, but Data positions must re-wrap it. Non-identity
    overrides (LINKAGE leaf caches, which hold Data chains) are
    unaffected and keep the old paths. *)
let is_value_override ctx id =
  match
    List.find_opt
      (fun (name, _) -> same_ident name id)
      ctx.local_overrides
  with
  | Some (_, (v, _)) -> same_ident v id
  | None -> false

(** Bind a primop result to a variable via a fresh continuation *)
(* L11: shared implementation; the prefix preserves this module's historical fresh-name hints. *)
let bind_primop op args result_var body =
  Transform_v3_helpers.bind_primop ~prefix:"v3" op args result_var body

let select_from_cached_fields fields_term position_chain =
  let rec select_list_at list_term pos body_fn =
    if pos <= 0 then
      let field_var = fresh_var "link_record_field" in
      bind_primop PHeadList [list_term] field_var (body_fn (TVar field_var))
    else
      let tail_var = fresh_var "link_record_tail" in
      bind_primop PTailList [list_term] tail_var
        (select_list_at (TVar tail_var) (pos - 1) body_fn)
  in
  let rec go current_fields = function
    | [] -> current_fields
    | [pos] ->
        select_list_at current_fields pos (fun selected -> selected)
    | pos :: rest ->
        select_list_at current_fields pos (fun selected ->
          let pair_var = fresh_var "link_record_pair" in
          let fields_var = fresh_var "link_record_fields" in
          bind_primop PUnConstrData [selected] pair_var
            (bind_primop PSndPair [TVar pair_var] fields_var
               (go (TVar fields_var) rest)))
  in
  go fields_term position_chain

let cached_linkage_field_access ctx
    (result : Field_resolver.resolution_result) =
  match
    List.find_opt
      (fun cache ->
         same_ident cache.linkage_record_param_name result.param_name)
      ctx.linkage_record_fields_caches
  with
  | None -> None
  | Some cache -> (
      match
        Field_resolver.position_chain_for_result
          ctx.linkage_records ctx.linkage_param_names result
      with
      | Some (_ :: _ as position_chain) ->
          Some
            (select_from_cached_fields
               (TVar cache.linkage_record_fields_var)
               position_chain)
      | Some [] | None -> None)

let field_access_from_result ctx
    (result : Field_resolver.resolution_result) =
  match cached_linkage_field_access ctx result with
  | Some term -> term
  | None -> Field_resolver.build_field_access_from_result result

(** Classification for an OCCURS group's underlying Plutus representation. *)
type occurs_shape =
  | OccursList     (** Constr / List of Constr — UnConstrData + HeadList chain *)
  | OccursMap      (** Map K V        — UnMapData + FstPair / SndPair *)
  | OccursMap2     (** Map K (Map K' V) — nested 2-level Map (Value, votes) *)

(** Inspect the linkage records for the data-description of [group_name].
    If the group carries a FIELD-INDEX clause resolving to a Plutus V3
    TxInfo field, classify it as Map-typed when appropriate so the
    OCCURS-subfield destructuring uses [UnMapData] instead of the
    Constr-list chain. *)
let classify_occurs_group ctx group_name =
  let upper = String.uppercase_ascii in
  let rec scan entries =
    List.find_map (fun entry ->
      match entry.node with
      | DataDescription d when upper d.name = upper group_name ->
          (match d.field_index with
           | Some idx when Cabol_common.Plutus_v3.txinfo_field_is_nested_map idx ->
               Some OccursMap2
           | Some idx when Cabol_common.Plutus_v3.txinfo_field_is_map idx ->
               Some OccursMap
           | _ -> Some OccursList)
      | DataDescription d -> scan d.subordinates
      | ConditionName _ -> None)
      entries
  in
  let from_records =
    List.find_map (fun (_, _, entries) -> scan entries) ctx.linkage_records
  in
  match from_records with
  | Some shape -> shape
  | None -> OccursList

(** Generate extraction function for numeric REDEFINES.
    Simulates modulo arithmetic to extract specific digit ranges from
    a composite numeric field (e.g., MONTH from YYYYMMDD).

    DEF-B-03: COBOL REDEFINES overlays from the LEFT of the base field.
    The old code computed (n / 10^offset) mod 10^length — a RIGHT-
    anchored window — so `YEAR REDEFINES DATE-FULL` (9(8), offset 0,
    length 4) read the LAST 4 digits of 20241231 (1231) instead of the
    first (2024). The window is now [offset, offset+length) digits from
    the left of a total_len-digit field, i.e.
      p = total_len - offset - length   (digits right of the window)
      value = (n / 10^p) mod 10^length *)
let pow10 k = int_of_float (10.0 ** float_of_int k)

let generate_numeric_extraction base_term total_len offset length =
  (* value = (n / 10^p) mod 10^length, with p = digits right of the
     window. When the window starts at the left edge the mod is
     redundant (n / 10^p keeps exactly the window). When it also ends
     at the right edge the division is redundant too. A negative p
     (window overruns the base) clamps to the whole field. *)
  let right_digits = total_len - offset - length in
  if offset <= 0 && right_digits <= 0 then
    (* window covers the whole field *)
    base_term
  else if offset <= 0 then
    let k_div = fresh_cont "div_cont" in
    let div_result = fresh_var "div_res" in
    TLetCont (
      k_div, [div_result],
      TVar div_result,
      TPrimApp (PDiv, [base_term; mk_value (VInt (pow10 right_digits))],
        k_div))
  else
    let p = max 0 right_digits in
    let divisor = pow10 p in
    let modulus = pow10 length in
    let k_div = fresh_cont "div_cont" in
    let k_quot = fresh_cont "quot_cont" in
    let k_mul = fresh_cont "mul_cont" in
    let k_sub = fresh_cont "sub_cont" in
    let div_result = fresh_var "div_res" in
    let quot_result = fresh_var "quot_res" in
    let mul_result = fresh_var "mul_res" in
    let mod_result = fresh_var "mod_result" in
    (* shifted = n / 10^p;
       mod     = shifted - (shifted / 10^len) * 10^len
       — mod by subtraction, each intermediate bound exactly once per
       expansion (reg_C2). *)
    TLetCont (
      k_div, [div_result],
      TLetCont (
        k_quot, [quot_result],
        TLetCont (
          k_mul, [mul_result],
          TLetCont (
            k_sub, [mod_result],
            TVar mod_result,
            TPrimApp (PSub, [TVar div_result; TVar mul_result], k_sub)),
          TPrimApp (PMul, [TVar quot_result; mk_value (VInt modulus)],
            k_mul)),
        TPrimApp (PDiv, [TVar div_result; mk_value (VInt modulus)], k_quot)),
      TPrimApp (PDiv, [base_term; mk_value (VInt divisor)], k_div))

(** Total display width of a REDEFINES base field: from its PIC, or —
    when the base has no PIC (unknown group layout) — the minimal
    layout that keeps the authored window flush right. *)
let redefines_base_total_len (info : Redefines_types.redefines_info) =
  match info.base_pic with
  | Some pic -> Redefines_utils.pic_length pic
  | None -> info.offset + info.length

(** Look up the PIC string for a top-level identifier across the
    WORKING-STORAGE and LINKAGE entries. Returns [None] when the
    identifier is a group with no PIC clause or not found at all.

    Defined ahead of the [let rec] chain because [OpFunctionCall]
    consults it to decide whether to PUnBData- or PUnIData-unwrap
    a LINKAGE leaf field before passing it to a native primop. *)
let find_pic ctx name =
  let same n = String.uppercase_ascii n = String.uppercase_ascii name in
  let rec scan entries =
    List.find_map (fun (entry : data_entry node) ->
      match entry.node with
      | DataDescription d when same d.name -> d.picture
      | DataDescription d -> scan d.subordinates
      | ConditionName _ -> None
    ) entries
  in
  match scan ctx.working_storage_entries with
  | Some _ as p -> p
  | None ->
      List.find_map (fun (_, _, entries) -> scan entries) ctx.linkage_records

(** CBL-62 single-binding rule (user decision 2026-10-27, "Only
    single-binding names"): CBL-62 fires only when the referenced name
    has exactly ONE binding in the program. A name declared more than
    once (any DATA DIVISION section, REDEFINES members and group
    subordinates included, copybooks expanded) or also bound by a
    pattern binder, SELECT, MAP key/value, SEARCH binder, or
    procedure/entry USING parameter is never refused anywhere in that
    program — it compiles exactly as base. Overrides carrying the SAME
    item's value (PERFORM VARYING/UNTIL accumulators, LINKAGE leaf
    caches, hybrid function parameters) are not second bindings and
    are not collected here. The pre-pass collects the multiply-bound
    names (case-insensitive); the kind returned with the term becomes
    [K_unknown] for any of them. Defined ahead of the element
    helpers so NEW representation code gates on it at its own site. *)
let is_cbl62_exempt ctx name =
  List.mem (String.uppercase_ascii name) ctx.cbl62_multiply_bound

(** M2: full description lookup, working-storage first (MOVE
    destinations usually live there). *)
let find_data_desc ctx name =
  let same n = String.uppercase_ascii n = String.uppercase_ascii name in
  let rec scan entries =
    List.find_map (fun (entry : data_entry node) ->
      match entry.node with
      | DataDescription d when same d.name -> Some d
      | DataDescription d -> scan d.subordinates
      | ConditionName _ -> None
    ) entries
  in
  match scan ctx.working_storage_entries with
  | Some _ as found -> found
  | None ->
      List.find_map (fun (_, _, entries) -> scan entries) ctx.linkage_records


(** Lane 86 r29 (ADDENDUM 17(1)): decimal-scale engine, moved verbatim from [Transform] except for the noted r29 additions. [find_pic], [find_data_desc], [transform_operand], [maybe_unwrap_int], [is_linkage_field_expr] and [check_cbl75_arith_sides] are the locals of this module. Lane 86 r33: the block sits early so the subscript and table read sites in the lowering chain can use it. *)

let lane86_receiver_rounding ctx name =
  match find_pic ctx name with
  | None -> None
  | Some pic -> Transform_perf.pic_decimal_slots pic

(** Lane 86 r25 (ADDENDUM 14(1)): fraction-digit scale of one operand
    read: integer literals, FUNCTION results and LENGTH OF counts are
    unit values (scale 0); a field read contributes its picture's
    fraction slots (V / editing-point positions — a 9V99 field holding
    raw 5 reads as the exact value 0.05; a below-1 PP9 field reads
    at its 3 fraction slots). Unresolvable or non-numeric operands
    read at scale 0. *)
let lane86_operand_scale ctx op =
  (* Lane 86 r29 (ADDENDUM 17(1)): a decimal literal reads at its own
     written scale ([0.5] reads as 5/10); USAGE DATA fields read at
     scale 0 (the DATA route is unaffected). *)
  match op with
  | OpDecimal (_, s) -> s
  | _ -> (
      let usage_of = function
        | OpIdentifier id -> (
            match find_data_desc ctx id with
            | Some d -> d.usage
            | None -> None)
        | OpArrayAccess (arr, _) | OpQualifiedArray (arr, _, _) -> (
            match find_data_desc ctx arr with
            | Some d -> d.usage
            | None -> None)
        | OpQualified (field, _) | OpQualifiedMulti (field, _) -> (
            match find_data_desc ctx field with
            | Some d -> d.usage
            | None -> None)
        | _ -> None
      in
      let pic_of = function
        | OpIdentifier id -> find_pic ctx id
        | OpArrayAccess (arr, _) | OpQualifiedArray (arr, _, _) ->
            find_pic ctx arr
        | OpQualified (field, _) | OpQualifiedMulti (field, _) ->
            find_pic ctx field
        | OpInteger _ | OpLiteral _ | OpBool _ | OpFunctionCall _ -> None
        | OpDecimal _ -> None
      in
      match usage_of op with
      | Some Data -> 0
      | _ -> (
          match pic_of op with
          | None -> 0
          | Some pic -> (
              match Transform_perf.pic_decimal_slots pic with
              | None -> 0
              | Some (slots, _) -> slots)))

(** Lane 86 r25 (ADDENDUM 14(1)): apply a binary primop to two terms,
    binding the result — direct-style sequencing for the exact and
    rounding builders below. *)
let lane86_binop op a b v body =
  let k = fresh_cont "rnd" in
  TLetCont (k, [v], body, TPrimApp (op, [a; b], k))

(** Lane 86 r25 (ADDENDUM 14(1)): bind [v] to 10^n. Powers past 18
    digits exceed the 63-bit integer literal range, so wider powers
    multiply 18-digit (or smaller) chunks — the same chunking as
    [bind_size_modulus], which the rounding and exact builders rely
    on for large fraction scales (e.g. V9(36) receivers). *)
let lane86_bind_pow10 n v body =
  if n <= 18 then TLet (v, mk_value (VInt (Utils.int_pow10 n)), body)
  else
    let rec chunks n = if n <= 18 then [ n ] else 18 :: chunks (n - 18) in
    let rec chain acc_var = function
      | [] -> TLet (v, mk_var acc_var, body)
      | c :: rest ->
          let p_var = fresh_var "rndp10" in
          TLet
            ( p_var,
              mk_value (VInt (Utils.int_pow10 c)),
              lane86_binop PMul (mk_var acc_var) (TVar p_var) acc_var
                (chain acc_var rest) )
    in
    (match chunks n with
    | [] -> TLet (v, mk_value (VInt 1), body)
    | c :: rest ->
        let acc_var = fresh_var "rndacc" in
        TLet (acc_var, mk_value (VInt (Utils.int_pow10 c)), chain acc_var rest))

(** Lane 86 r25 (ADDENDUM 14(1)): guard one exact division: when the
    divisor's exact numerator is zero the intermediate is undefined
    (genuine divide by zero — the hoisted classic guard only sees the
    truncated divisor value, which can be nonzero here). Routes to
    [zero] (the ON body on the checked path, a fault off it),
    otherwise runs [rest]. *)
let lane86_exact_div_guard n2 zero rest =
  let is_zero = fresh_var "exzero" in
  lane86_binop PEq n2 (mk_value (VInt 0)) is_zero
    (TIf (TVar is_zero, zero, rest))

(* Lane 86 r25 (ADDENDUM 14(1)): the exact intermediate result as a
    rational [(num, den)] with [den > 0] by construction — the full
    COBOL intermediate, computed once and rounded once at the store.
    [k] receives the num term, the den term and a static flag telling
    whether the den term is the constant 1; every num subterm is
    referenced exactly once, so the built term stays linear without
    rebinding below the top level. Den terms are always variable
    references or the constant 1, hence free to reference twice (the
    one-sided combinations below reuse the surviving den as the
    result den). Reads reuse [transform_operand] (with the same
    linkage-Data unwrap the classic lowering performs) at their
    picture scale; [AELengthOf] and FUNCTION leaves reuse the classic
    lowering (unit values). Every [AEBinary] node runs the classic
    direct-side check, so rounded statements refuse the same operands
    with the same diagnostics. Division normalises the divisor sign
    (no division primop runs: the combination is exact); a zero
    divisor makes [den] zero, which the caller guards — the hoisted
    truncated guards (checked path) fire first on the classic value,
    and [lane86_exact_div_guard] below routes an exact-zero divisor
    (whose classic value can be nonzero) to the zero handler.
    Lane 86 r25b (compile-time finding): a division-free all-integer
    chain keeps den 1 throughout, so each Add/Sub/Mul costs one
    primop bind — the same shape as the classic lowering. Without
    this, every Add paid four primop binds (plus a constant-den bind
    per leaf) and the backend's per-binder fixpoint walks turned the
    over-budget ROUNDED paragraph quadratic (300-term exact chain:
    ~10x transform, ~30x cps-optimize/codegen/uplc-optimize vs the
    identical chain without ROUNDED; 1000 terms never finished). *)
(** Lane 86 r25 (ADDENDUM 14(1)): bind [rvar] to
    round-half-away-from-zero(num/den) at the receiver unit:
    [slots] fraction digits and [tens] trailing-P positions, i.e.
    [r = sign * ((2*|num|*10^slots + den*10^tens)
    quot (2*den*10^tens)) * 10^tens]. The quotient runs on
    non-negative integers (floor = exact), so a halfway remainder
    rounds away from zero. Requires den > 0 (the division guard
    proves it on the checked path; off it a zero den faults, like
    the classic division). Powers are chunked past 18 digits (see
    [lane86_bind_pow10]). *)
let lane86_bind_round num den slots tens rvar body =
  let lt = fresh_var "rlt" and negnum = fresh_var "rnegnum" in
  let abs = fresh_var "rabs" and a = fresh_var "ra" in
  let d = fresh_var "rd" and two_a = fresh_var "rtwoa" in
  let up = fresh_var "rup" and lo = fresh_var "rlo" in
  let q = fresh_var "rq" in
  let negq = fresh_var "rnegq" and signed = fresh_var "rsigned" in
  let u = fresh_var "runit" and m = fresh_var "rmult" in
  lane86_binop PLt num (mk_value (VInt 0)) lt
    (lane86_binop PSub (mk_value (VInt 0)) num negnum
       (TLet (abs, TIf (TVar lt, TVar negnum, num),
        lane86_bind_pow10 slots m
          (lane86_binop PMul (TVar abs) (TVar m) a
            (lane86_bind_pow10 tens u
              (lane86_binop PMul den (TVar u) d
                (* two_a = 2A; up = 2A + D; lo = 2D;
                   rounded-abs = (2A + D) quot 2D. *)
                (lane86_binop PAdd (TVar a) (TVar a) two_a
                  (lane86_binop PAdd (TVar two_a) (TVar d) up
                    (lane86_binop PAdd (TVar d) (TVar d) lo
                      (lane86_binop PQuotient (TVar up) (TVar lo) q
                        (lane86_binop PSub (mk_value (VInt 0)) (TVar q) negq
                          (TLet
                             ( signed,
                               TIf (TVar lt, TVar negq, (TVar q)),
                               lane86_binop PMul (TVar signed) (TVar u)
                                 rvar body )))))))))))))

(** Lane 86 r29 (ADDENDUM 17(1)): bind [tvar] to
    trunc-toward-zero(num/den) at the receiver unit: [slots] fraction
    digits and [tens] trailing-P positions, i.e.
    [t = truncsign(num/den * 10^slots) * 10^tens] where truncsign is
    truncation toward zero ([abs] takes the absolute value instead —
    unsigned receivers, COBOL MOVE rules). Requires den > 0 (same
    provenance as [lane86_bind_round]). The one-sided [tvar] bind
    mirrors the round binder: with [abs] the rounded-scaled value
    passes through one absolute-value bind first. *)
let lane86_bind_trunc ~abs num den slots tens tvar body =
  let lt = fresh_var "tlt" and negnum = fresh_var "tnegnum" in
  let absv = fresh_var "tabsv" and a = fresh_var "ta" in
  let d = fresh_var "td" in
  let q = fresh_var "tq" in
  let negq = fresh_var "tnegq" and signed = fresh_var "tsigned" in
  let u = fresh_var "tunit" and m = fresh_var "tmult" in
  (* The truncated magnitude lands in [mag]; the sign arm then
     binds [tvar] to the signed (or absolute, for unsigned receivers)
     scaled value. *)
  let mag =
    if abs then fresh_var "tmag"
    else tvar
  in
  let finish =
    if not abs then body
    else
      let isneg = fresh_var "tabsn" and negt = fresh_var "tabst" in
      lane86_binop PLt (TVar mag) (mk_value (VInt 0)) isneg
        (lane86_binop PSub (mk_value (VInt 0)) (TVar mag) negt
           (TLet (tvar, TIf (TVar isneg, TVar negt, TVar mag), body)))
  in
  lane86_binop PLt num (mk_value (VInt 0)) lt
    (lane86_binop PSub (mk_value (VInt 0)) num negnum
       (TLet (absv, TIf (TVar lt, TVar negnum, num),
        lane86_bind_pow10 slots m
          (lane86_binop PMul (TVar absv) (TVar m) a
            (lane86_bind_pow10 tens u
              (lane86_binop PMul den (TVar u) d
                (* quot on non-negatives is floor = truncation. *)
                (lane86_binop PQuotient (TVar a) (TVar d) q
                  (lane86_binop PSub (mk_value (VInt 0)) (TVar q) negq
                    (TLet (signed, TIf (TVar lt, TVar negq, TVar q),
                      lane86_binop PMul (TVar signed) (TVar u) mag
                        finish))))))))))

(** Lane 86 r29 (ADDENDUM 17(1)): the maximum fraction-digit scale of
    the leaves of an arithmetic expression (fields by picture,
    decimal literals by written scale, everything else 0). A zero
    result keeps the historical lowering; a nonzero result routes
    through the exact engine. *)
let rec lane86_expr_max_scale ctx expr =
  match expr.node with
  | AEOperand op -> lane86_operand_scale ctx op
  | AELengthOf _ -> 0
  | AEBinary (l, _, r) ->
      max (lane86_expr_max_scale ctx l) (lane86_expr_max_scale ctx r)

(** Lane 86 r33 (ADDENDUM 18): whether an arithmetic expression
    contains a division. Per-operation truncation can only change the
    stored value across a division (addition, subtraction and
    multiplication of integers are exact), so an all-integer
    expression needs the exact intermediate exactly when it divides.
    Callers keep the classic lowering byte-for-byte when this is
    false and no scale is involved. *)
let rec lane86_expr_has_divide expr =
  match expr.node with
  | AEOperand _ -> false
  | AELengthOf _ -> false
  | AEBinary (_, Divide, _) -> true
  | AEBinary (l, _, r) ->
      lane86_expr_has_divide l || lane86_expr_has_divide r

(** Lane 86 r29 (ADDENDUM 17(1)): bind [vvar] to [src_term] (a raw
    integer at fraction scale [s]) converted to receiver
    [(slots, tens)] by truncation toward zero; [abs] takes the
    absolute value (unsigned receivers, COBOL MOVE rules). [k]
    receives the bound variable. Callers keep the verbatim path when
    no conversion is needed; this builder always binds (fresh code
    only). *)
let lane86_convert_scale ~abs src_term s slots tens vvar k =
  let cv = fresh_var "mcraw" in
  let d = fresh_var "mcden" in
  TLet (cv, src_term,
    lane86_bind_pow10 s d
      (lane86_bind_trunc ~abs (TVar cv) (TVar d) slots tens vvar (k vvar)))

(** Lane 86 r33 (ADDENDUM 17(1)): convert a table subscript to the
    integer domain (truncate toward zero, no absolute value — a
    negative subscript stays out-of-range and faults exactly as the
    raw walker faults). [k] receives the bound integer variable.
    Scale-free subscripts call [k] on the term unchanged, so
    integer indexing lowers byte-for-byte; decimal-literal
    subscripts keep their located refusal at their own site.
    [k] receives the aligned integer term. *)
let lane86_align_subscript ctx idx idx_term k =
  match idx with
  | OpDecimal _ ->
      Error.raise (UnsupportedPattern
        "a table subscript must be an integer: a decimal literal cannot index a table (move the truncated value into an integer field first)")
  | _ ->
      let s = lane86_operand_scale ctx idx in
      if s = 0 then k idx_term
      else
        let cv = fresh_var "suba" in
        lane86_convert_scale ~abs:false idx_term s 0 0 cv (fun v -> k (TVar v))

(** Lane 37 rounds 15-16 (controller decisions J1/K1): the synthetic
    alias description for a REDEFINES window — the lowering's own
    record [info] (redef_pic, base_pic, offset, length, base_field),
    never a name scan. [Some] with the alias's own picture: the
    REDEFINES clause's own picture, or — for a group-REDEFINES leaf
    (DEF-B-03) — the leaf's own picture recorded by the group-leaf
    walk ([build_group_redefines_map]: the walk holds each leaf's
    [desc], so [redef_pic] is the leaf whose offset and length the
    lowering extracts). [None] only when the record carries no picture
    (a picture-less REDEFINES header); then the operand answers
    Unknown — MAIN's term and outcome. Usage, VALUE, OCCURS and
    children are not carried by the record: any decided rule needing
    them answers Unknown (never a scan). Deleted [ws_alias_own_desc]
    (round-14 name-scan helper): no MAIN outcome needs it — MAIN's
    pre-existing checks (CBL-63/64/65, OCCURS/group messages) read
    [find_data_desc] directly, never the alias helper. *)
let lowered_alias_synth_desc name
    (info : Redefines_types.redefines_info) =
  match info.redef_pic with
  | None -> None
  | Some pic ->
      Some
        {
          level = Level05;
          name;
          picture = Some pic;
          usage = None;
          occurs = None;
          value = None;
          redefines = Some info.base_field;
          field_index = None;
          map_of = None;
          tag = None;
          optional_item = false;
          declared_type = None;
          occurs_dynamic = false;
          subordinates = [];
        }

(** Lane 37 round 4 (controller decision 3), lane 45 revised: true
    iff [desc]'s bound value is a UPLC integer — an exact mirror of
    [Transform_perf.scalar_default]'s integer-vs-bytes decision (a
    present VALUE binds by kind: integer/boolean/other identifiers bind
    integers, literals and LOW-VALUE(S) bind bytes; with no VALUE,
    Binary/Data usage binds empty bytes, a numeric-storage picture
    binds integer zero, anything else empty bytes). Byte-backed-ness is
    its negation. (A numeric/boolean VALUE on USAGE BYTE-STRING also
    answers true here, but the CBL-78 declaration check refuses it
    before lowering.) *)
let ws_desc_binds_integer (desc : data_description) =
  match desc.value with
  | Some (OpLiteral _) -> false
  | Some (OpIdentifier id) -> (
      match String.uppercase_ascii id with
      | "LOW-VALUE" | "LOW-VALUES" -> false
      | _ -> true)
  | Some _ -> true
  | None -> (
      match desc.usage with
      | Some (Binary | Data) -> false
      | _ -> (
          match desc.picture with
          | Some pic when Transform_perf.pic_is_numeric_storage pic -> true
          | _ -> false))

(** Lane 37 round 7 (review R4 F4, controller decision 4): true iff
    [desc] has subordinate DATA items — a level-88 condition-name
    child never makes an item a group. [ConditionName] entries are
    never data children; a [DataDescription] child at level 88 (never
    produced by the parser today, guarded like the MOVE-destination
    check in [Transform]) is not one either. Every group-ness
    predicate on the lane-37 paths uses this (STRING/UNSTRING/LENGTH
    OF shapes, CBL-63/CBL-64/65 slots), so an 88 child keeps the
    item elementary. *)
let has_data_children (desc : data_description) =
  List.exists
    (fun (entry : data_entry node) ->
      match entry.node with
      | DataDescription d -> d.level <> Level88
      | ConditionName _ -> false)
    desc.subordinates

(** CBL-62 — an unsubscripted reference to a table field is a located
    compile error.

    A "table field" is a data item described with OCCURS or OCCURS
    DYNAMIC (a flat OCCURS leaf or an OCCURS group) or any item
    subordinate to one, at any depth, in WORKING-STORAGE or LINKAGE.
    A reference to a table field WITHOUT a subscript at a position
    where the lowering reads or writes ONE element value is refused,
    located at the reference:
    [prog.cabol:22:10: error: [CBL-62] X is a table field (G OCCURS 3);
    use X(n)] (flat leaf: [(A OCCURS 3)]; nested tables name the
    nearest OCCURS item; OCCURS DYNAMIC names the DYNAMIC item with a
    variable-length message and no static count).

    Whole-table positions stay legal and never reach this check: the
    SEARCH/SEARCH ALL table name ([Transform.transform_search_unrolled]
    resolves it through [find_occurs_count], never through an
    operand), LENGTH OF and the CONTAINS/IN list ([cond_contains_walker]
    opens the list through [Transform_v3_helpers.with_iter_list], which
    falls back to [lookup_var], never to an element read), MAP-OF names,
    and subscripted element reads ([OpArrayAccess]/[OpQualifiedArray]
    resolve the array/group name directly through [transform_identifier],
    bypassing the operand seam below).

    The check consumes the KIND of the binding the read actually
    uses — table (a list-valued binding: OCCURS, OCCURS DYNAMIC, G1
    subordinate lists, LINKAGE tables and exploded OCCURS roots) vs
    element/scalar vs unknown — returned by the same call that
    produced the term (R5 round-5 ONE DERIVATION): [transform_operand]'s
    [OpIdentifier]/[OpQualified]/[OpQualifiedMulti] arms decide CBL-62
    from the kind [transform_identifier] (or the qualified-resolution
    twin) returns for the same resolution value it builds the term
    from — never a second name lookup. Bare names resolve through
    [resolve_bare_decl] (overrides, REDEFINES, SCRIPT-PARAMETERS,
    LINKAGE, SELECT, WORKING-STORAGE, in that order — the real scope
    order of the read), where each branch yields its kind: genuine
    iteration binders (SEARCH index, MAP key/value) hold [K_element] as
    recorded when installed; a flow-local override (loop accumulator,
    linkage-leaf read cache, function parameter) holds the kind
    recorded when it was installed — the shadowed binding's kind in
    the installing context — so a table accumulator still denotes
    table storage and a REDEFINES-alias accumulator the scalar
    extraction; a full-width REDEFINES alias carries the base's kind
    (the term IS the base term — a table alias reads the table) while
    a narrower window reads a scalar extraction ([K_element]);
    SCRIPT-PARAMETERS binders are [K_unknown] (never refuse);
    LINKAGE resolutions classify the resolved chain including an
    enclosing OCCURS ([linkage_result_chain] matched against
    [Field_resolver.linkage_declarations], plus the record's own
    chain for an exploded OCCURS root); SELECT bindings ([R_select])
    are scalars ([K_element]) shadowing any same-named WS table;
    WORKING-STORAGE chains classify with OCCURS and OCCURS DYNAMIC
    alike, exempting the arm TLet's scalar shadow exactly when the
    read uses it; unknown names are [K_unknown] (never refuse).
    Shadowing follows the real binding by construction.
    WORKING-STORAGE qualified references go through
    [ws_qualified_chain] (the declaration the shared
    [ws_qualifier_gate]'s [record_q_field] binding holds: last in
    pre-order, both directions). Qualifier-dropping reads (VALIDATE
    SIGNATURE/TIME, EVALUATE MATCHING scrutinee) consume the kind of
    the bare name the production reads, in both declaration orders.
    There are no parallel resolvers. The check-only pre-pass
    ([refuse_operand_element]) and the statement-destination sites
    that bind a bare name without a term-producing call consume the
    term-free twin ([binding_kind_of]) over the same resolution,
    sharing every leaf helper; whole-table positions opt out
    explicitly (see [transform_operand]'s [~whole]). *)

(** True when [name] is bound as a genuine iteration variable by an
    enclosing SEARCH VARYING index / PERFORM VARYING MAP key+value
    construct: it shadows consistently within the loop body (the
    review's search_local / map_local probes compile and evaluate
    correctly at base), so reads and writes to it are never refused.
    Loop ACCUMULATORS also sit in [local_overrides] but are NOT listed
    here: an accumulator threaded for a table field still denotes that
    field's storage, so reads and writes through it are table-field
    references (CBL-62).

    The exemption uses exactly the lowering's lookup: a reference is
    exempt only when the lowering resolves it to the binder.
    [transform_identifier] resolves overrides with the case-sensitive
    [List.assoc_opt] (and binds the written spelling), so a reference
    to [N] when only [n] is bound does not reach the binder — the
    review's [search_case_observe] probe ([SEARCH WS-ROW VARYING n ...
    MOVE 7 TO N] with LINKAGE [N]) is a lost write and must be
    refused. Matching is therefore exact (case-sensitive) on both the
    override lookup and the binder list. *)
let is_iteration_binder ctx name =
  match List.assoc_opt name ctx.local_overrides with
  | Some _ -> List.mem name ctx.iteration_binders
  | None -> false

let filter_cbl62_kind ctx name kind =
  if is_cbl62_exempt ctx name then K_unknown else kind

(** Lane 65 (ITEM A): the INDEXED BY index name declared on
    [table_name]'s own OCCURS clause over explicit entry lists (the
    context-based [first_indexed_by_name] below wraps this).
    [None] for tables without INDEXED BY and for unknown names. *)
let first_indexed_by_name_entries working_storage_entries linkage_records
    table_name =
  let rec scan entries =
    List.find_map
      (fun entry ->
        match entry.node with
        | DataDescription d when same_ident d.name table_name -> (
            match d.occurs with
            | Some (_, Some idx) -> Some (Some idx)
            | _ -> Some None)
        | DataDescription d -> scan d.subordinates
        | ConditionName _ -> None)
      entries
  in
  match scan working_storage_entries with
  | Some found -> found
  | None -> (
      match
        List.find_map (fun (_, _, entries) -> scan entries) linkage_records
      with
      | Some found -> found
      | None -> None)

(** Lane 65 (ITEM A): [search_stepped_indices] over explicit entry
    lists (see the context-based wrapper below for the rule). *)
let search_stepped_indices_entries working_storage_entries linkage_records
    table_name varying =
  let implicit = table_name ^ "_IDX" in
  let add_uniq acc name =
    if List.exists (fun u -> same_ident u name) acc then acc
    else acc @ [ name ]
  in
  match
    first_indexed_by_name_entries working_storage_entries linkage_records
      table_name
  with
  | None -> (
      match varying with
      | Some v -> [ v ]
      | None -> [ implicit ])
  | Some idx -> (
      let base =
        match varying with
        | Some v -> [ v ]
        | None -> [ idx ]
      in
      let base =
        if List.exists (fun u -> same_ident u idx) base then base
        else base @ [ idx ]
      in
      add_uniq base implicit)

let first_indexed_by_name ctx table_name =
  first_indexed_by_name_entries ctx.working_storage_entries
    ctx.linkage_records table_name

let search_stepped_indices ctx table_name varying =
  search_stepped_indices_entries ctx.working_storage_entries
    ctx.linkage_records table_name varying

(** Lane 65 r2 (B2/B4): whether a [SEARCH ... VARYING] name reads as
    a plain integer in the pre-SEARCH context, so the COBOL
    parallel-increment offset — and inline-loop accumulator threading
    — can be computed from its entry value. True for flow-local
    bindings (an outer SEARCH position [TLet], a loop counter or
    accumulator: integers by construction; tables excluded), for
    declared [INDEXED BY] names of any table (the program-outermost
    [TLet] binds 1 and [SET] rebinds an integer), and for declared
    data items with a numeric-storage picture (a LINKAGE one arrives
    as Data and is unwrapped by the caller — see
    [search_varying_is_data]). Anything else (undeclared names,
    groups, alphanumeric items) keeps the legacy position-literal
    binding, so those programs still compile exactly as before. *)
let search_varying_reads_as_integer ctx v =
  match List.assoc_opt v ctx.local_overrides with
  | Some (_, K_table _) -> false
  | Some _ -> true
  | None ->
      (* Declared [INDEXED BY] on any table (self-contained scan:
         [collect_data_index_names] is defined later in this file). *)
      let rec is_index entries =
        List.exists
          (fun entry ->
            match entry.node with
            | DataDescription d -> (
                (match d.occurs with
                | Some (_, Some idx) -> same_ident idx v
                | _ -> false)
                || is_index d.subordinates)
            | ConditionName _ -> false)
          entries
      in
      if
        is_index ctx.working_storage_entries
        || List.exists
             (fun (_, _, entries) -> is_index entries)
             ctx.linkage_records
      then true
      else (
        match find_data_desc ctx v with
        | None -> false
        | Some _ -> (
            match find_pic ctx v with
            | Some pic -> Transform_perf.pic_is_numeric_storage pic
            | None -> false))

(** Lane 65 r2 (B2): whether the [VARYING] entry read needs a Data
    unwrap — exactly the dynamic-subscript rule ([transform_operand]'s
    [OpArrayAccess] arm): a LINKAGE-denoting name not shadowed by a
    flow-local binding arrives as Data. Callers unwrap with
    [PUnIData]; every other readable name reads as a raw integer. *)
let search_varying_is_data ctx v =
  (not (List.mem_assoc v ctx.local_overrides))
  && Field_resolver.find_field_hierarchical ctx.linkage_records
       ctx.linkage_param_names v
     <> None

(** Pre-pass: collect the multiply-bound names of a program
    (case-insensitive: the result holds uppercase spellings bound
    twice or more). Sources: every [DataDescription] name in
    WORKING-STORAGE, LEDGER-STORAGE, WITNESS-STORAGE and LINKAGE
    records (recursively, so group subordinates count) plus the
    LINKAGE record names themselves; every condition name (88);
    every SELECT-bound name in the ENVIRONMENT DIVISION; every
    SCRIPT-PARAMETERS name; every EVALUATE MATCHING arm bind (["_"]
    excluded, like the lowering); every SEARCH binder (the stepped
    set — VARYING name and/or first INDEXED BY index and/or the
    synthesized [<table>_IDX]; lane 65 ITEM A) and every PERFORM
    VARYING MAP key/value; the PROCEDURE
    USING name and every entry USING name. Accumulators, LINKAGE
    leaf caches and threaded function-paragraph parameters carry the
    SAME item's value (exactly like PERFORM VARYING accumulators),
    so they are never collected: a single-binding table field read
    inside a function-paragraph refuses CBL-62 exactly as it does
    when the paragraph is pasted. Explicit PROCEDURE DIVISION USING
    and entry USING parameters stay second bindings. *)
let compute_cbl62_multiply_bound (prog : Cabol_common.Ast.program) : string list =
  let up s = String.uppercase_ascii s in
  let counts : (string, int) Hashtbl.t = Hashtbl.create 256 in
  let bump name =
    if name <> "_" then (
      let k = up name in
      Hashtbl.replace counts k (1 + Option.value ~default:0 (Hashtbl.find_opt counts k)))
  in
  let rec add_entries entries =
    List.iter
      (fun (e : data_entry node) ->
        match e.node with
        | DataDescription d ->
            bump d.name;
            add_entries d.subordinates
        | ConditionName cn ->
            (* A condition name (88) is a binding. *)
            bump cn.cn_name)
      entries
  in
  let data = prog.data.node in
  add_entries data.working_storage;
  add_entries data.ledger_storage;
  add_entries data.witness_storage;
  List.iter
    (fun (rname, _, entries) ->
      bump rname;
      add_entries entries)
    data.linkage_records;
  let bump_select = function
    | SelectScript (n, _)
    | SelectKeyHash (n, _)
    | SelectData (n, _)
    | SelectUtxo (n, _)
    | SelectReferenceInput (n, _, _) ->
        bump n
    | SelectBytes (n, _, _) -> bump n
    | SelectAddress (n, _, _) -> bump n
  in
  let env = prog.environment.node in
  List.iter bump_select env.reference_inputs;
  List.iter bump_select env.reference_scripts;
  List.iter (fun (n, _) -> bump n) prog.script_parameters;
  let proc = prog.procedure.node in
  (match proc.procedure_using with Some n -> bump n | None -> ());
  List.iter
    (fun (ep : entry_point node) -> List.iter bump ep.node.entry_using)
    proc.entry_points;
  let rec walk_stmts stmts = List.iter walk_stmt stmts
  and walk_stmt (st : statement node) =
    match st.node with
    | IfStmt { then_stmts; else_stmts; _ } ->
        walk_stmts then_stmts;
        (match else_stmts with Some s -> walk_stmts s | None -> ())
    | EvaluateStmt { when_clauses; when_other; _ } ->
        List.iter (fun (_, s) -> walk_stmts s) when_clauses;
        (match when_other with Some s -> walk_stmts s | None -> ())
    | EvaluateMatchingStmt { arms; when_other; _ } ->
        List.iter
          (fun arm ->
            List.iter bump arm.arm_binds;
            walk_stmts arm.arm_stmts)
          arms;
        (match when_other with Some s -> walk_stmts s | None -> ())
    | PerformStmt p -> walk_perform p
    | AddStmt { on_size_error; not_on_size_error; _ }
    | SubtractStmt { on_size_error; not_on_size_error; _ }
    | ComputeStmt { on_size_error; not_on_size_error; _ } ->
        (match on_size_error with Some s -> walk_stmts s | None -> ());
        (match not_on_size_error with Some s -> walk_stmts s | None -> ())
    | SearchStmt (SearchBasic { varying; table_name; at_end; when_clauses }) ->
        (* Lane 65 (ITEM A): every index the lowering steps binds. *)
        List.iter bump
          (search_stepped_indices_entries data.working_storage
             data.linkage_records table_name varying);
        walk_stmts at_end;
        List.iter (fun (_, s) -> walk_stmts s) when_clauses
    | SearchStmt (SearchAll { table_name; at_end; when_clause }) ->
        List.iter bump
          (search_stepped_indices_entries data.working_storage
             data.linkage_records table_name None);
        walk_stmts at_end;
        walk_stmts (snd when_clause)
    | _ -> ()
  and walk_perform = function
    | PerformParagraph _ | PerformThru _ -> ()
    | PerformVarying { body; _ } -> walk_stmts body
    | PerformUntil { body; _ } -> walk_stmts body
    | PerformVaryingMap { key_var; value_var; body; _ } ->
        bump key_var;
        bump value_var;
        walk_stmts body
    | PerformTimes { body; _ } ->
        (* Lane 44 r7 (G1): the TIMES counter is a fresh internal
           (no source name to count); only the body binds. *)
        walk_stmts body
    | PerformTestAfter inner -> (
        (* Lane 44 r7 (G1): the wrapper binds nothing itself. *)
        match inner with
        | PerformVaryingMap { key_var; value_var; body; _ } ->
            bump key_var;
            bump value_var;
            walk_stmts body
        | PerformVarying { body; _ } | PerformUntil { body; _ }
        | PerformTimes { body; _ } ->
            walk_stmts body
        | PerformTestAfter _ | PerformParagraph _ | PerformThru _ -> ())
  in
  List.iter
    (fun (para : paragraph node) ->
      List.iter walk_stmts para.node.sentences)
    proc.paragraphs;
  List.iter
    (fun (ep : entry_point node) ->
      List.iter walk_stmts ep.node.entry_sentences)
    proc.entry_points;
  Hashtbl.fold (fun k n acc -> if n >= 2 then k :: acc else acc) counts []

(** CBL-77 (user decision 2026-10-30, "Refuse ambiguous names"): a bare
    (unqualified) reference to a data name with more than one DATA
    DIVISION declaration it could denote — or a qualified reference
    still matching more than one declaration — is a located compile
    error on the Cardano target ([Transform_error.AmbiguousName]).
    It is a resolution error: it comes before every other check on the
    same reference (CBL-61, CBL-57, CBL-62.., lanes 36/37).

    Scope (decision A1): every read and write position (conditions,
    MOVE source/destination, arithmetic, FUNCTION arguments,
    STRING/UNSTRING, SET, SEARCH, PERFORM VARYING, CALL USING, GOBACK
    RETURNING, LENGTH OF, subscripts, 88 condition names declared under
    two parents, REDEFINES aliases sharing a name with another item,
    group-REDEFINES leaves, WS vs LINKAGE duplicates). A qualified
    reference still matching more than one declaration (e.g. [N OF G]
    where G holds two N at different depths) is also CBL-77.

    Not ambiguous (decision A2; behavior unchanged): a name declared
    once; a reference the lowering binds to a non-DATA-DIVISION local
    that shadows WS names (PERFORM VARYING ... IN binders, MAP/loop/
    SEARCH binders, SELECT-bound names, SCRIPT-PARAMETERS, function
    value parameters) — scoping, not ambiguity; built-in names with
    exactly one WS homonym (they bind that one declaration); FILLER;
    paragraph and section names. Names differing only by case are the
    SAME name: DATA DIVISION names are case-insensitive
    ([same_ident], DEF-B-10), so two declarations differing only by
    case are two declarations of one name; 88 condition names follow
    the lowering's own case-sensitive match.

    This block is the PURE core: declaration collection, candidacy,
    and message rendering. It consults only the DATA DIVISION entries
    (WORKING-STORAGE and LINKAGE, including LINKAGE 01 record names
    and level-88 condition names; LEDGER-STORAGE and WITNESS-STORAGE
    are not read by the lowering so their declarations can never be
    denoted and are excluded) — never the lowering context — so the
    reference pre-pass ([check_cbl77_program]) and the lowering seam
    ([check_cbl77_operand] and friends below) share it exactly. *)

(** The declaration type and collector live in [Transform_context]
    (the snapshot is taken in [Transform.transform_data_division],
    before the linkage role explosion); the candidacy filters below
    consume the shared snapshot. *)

(** DATA-division candidates for a bare VALUE reference: every
    non-88 declaration of that name, case-insensitive. 88s are not
    values (a value position never denotes one); FILLER was already
    excluded at collection. *)
let cbl77_data_named decls name =
  List.filter
    (fun d -> (not d.c77_cond) && same_ident d.c77_spelling name)
    decls

(** Candidates for a bare 88 condition-name reference: every 88 of
    that name, matched case-SENSITIVELY like the lowering's own
    [List.find]/[List.assoc] scan ([transform_condition_identifier]). *)
let cbl77_cond_named decls cond =
  List.filter (fun d -> d.c77_cond && d.c77_spelling = cond) decls

(** D1 (lane 39 round 4): true when exactly one denotable DATA DIVISION
    declaration carries [name] (case-insensitive, 88s excluded — the
    same candidacy [check_cbl77_bare] refuses on). The round-3 term
    shapes (C2 identity reads/writes, C1 top bindings, proof keys,
    qualified write checks) apply only where a name is declared more
    than once; a singly-declared name keeps the pre-round-3 term
    byte-identically (a diagnostics lane never changes unambiguous
    code). Zero declarations keeps the round-3 behavior (no
    pre-round-3 declaration term exists to restore). *)
let cbl77_single_data_declaration ctx name =
  List.length (cbl77_data_named ctx.cbl77_decls name) = 1

(** Candidates for a qualified 88 reference [cond OF var] (the
    OMITTED landing shape): 88s of that name under parents spelled
    exactly [var], like the lowering's [List.assoc var_name]. *)
let cbl77_cond_qualified decls cond var =
  List.filter
    (fun d ->
      d.c77_cond && d.c77_spelling = cond && d.c77_parent = Some var)
    decls

(** Candidates for a qualified reference [field OF Q1 OF Q2 ...]
    (nearest-first [records]) under the COBOL qualification rule (C1):
    every non-88 declaration named [field] (WORKING-STORAGE and
    LINKAGE) whose ancestor chain contains Q1, Q2, ... in that order
    (ancestors, not necessarily adjacent; the outermost record name or
    the LINKAGE section record counts as an ancestor). More than one
    such declaration -> CBL-77; exactly one -> that declaration. *)
let cbl77_qualified_multi decls field records =
  List.filter
    (fun d ->
      (not d.c77_cond)
      && same_ident d.c77_spelling field
      && Field_resolver.qualifiers_match ~ancestors:d.c77_path records)
    decls

(** Render each candidate as the shortest unique qualification under
    the C1 rule (C3): fewest qualifiers; ties: the qualifier nearest
    the item, then declaration order. Example: bare N with G.A.N and
    H.A.N -> [N OF G, N OF H], not [N OF A OF G]. For data names the
    qualifiers may skip levels ([N OF G] skips A); uniqueness is judged
    with [qualifiers_match] (case-insensitive, like the lowering's
    [same_ident]). For 88s the old contiguous-suffix rule stays (their
    qualification is [COND OF PARENT], case-sensitive like the
    lowering's [List.assoc]). A top-level item (or a LINKAGE record
    name itself) renders bare. When no qualification sets a candidate
    apart (the same qualification spelled twice), the full path renders
    and the section is appended so the message still names two
    declarations. J2 (user decision 2026-10-31, A4 precedence): such
    indistinguishable twins print ONCE with their count ([SIGNATORY OF
    TX-INFO OF SCRIPT-CONTEXT (LINKAGE, declared 2 times)]), never as
    two identical suggestions; singletons keep the bare section
    annotation. *)
let cbl77_base_renders ?(all : cbl77_decl list option) cands =
  (* Candidate lists never mix 88s with data names (each [cbl77_*_named]
     filters one class), so one normalizer serves the whole render.
     E4: data suggestions are judged unique among ALL declarations of
     the name ([all]), not just the narrowed matches ([cands]), so each
     suggestion itself compiles. *)
  let all_data =
    match all with Some a -> a | None -> cands
  in
  let norm s =
    if List.exists (fun d -> d.c77_cond) cands then s
    else String.uppercase_ascii s
  in
  (* All non-empty subsequences of [ancestors] (outermost-first),
     preserving order, with their indices. Each is a possible
     qualification; written nearest-first. *)
  let subsequences ancestors =
    let n = List.length ancestors in
    let arr = Array.of_list ancestors in
    let rec go i chosen =
      if i = n then (if chosen = [] then [] else [ List.rev chosen ])
      else go (i + 1) chosen @ go (i + 1) ((arr.(i), i) :: chosen)
    in
    go 0 []
  in
  let render_data_candidate d =
    let ancestors = d.c77_path in
    let n = List.length ancestors in
    let subs = subsequences ancestors in
    (* E4: uniquely names [d] when no other declaration of the same
       name (among ALL, not just [cands]) contains its qualifiers. *)
    let uniquely_names sub_out =
      let quals_near = List.rev (List.map fst sub_out) in
      not
        (List.exists
           (fun other ->
             other != d
             && same_ident other.c77_spelling d.c77_spelling
             && Field_resolver.qualifiers_match ~ancestors:other.c77_path
                  quals_near)
           all_data)
    in
    let uniq_subs = List.filter uniquely_names subs in
    match uniq_subs with
    | [] -> None
    | _ ->
        let key_of sub_out =
          let idxs = List.map snd sub_out in
          let len = List.length sub_out in
          (* Distances nearest-first: nearer (smaller) is better. *)
          let dists_near =
            List.rev_map (fun idx -> (n - 1) - idx) idxs
          in
          (len, dists_near)
        in
        let best =
          List.sort
            (fun a b -> compare (key_of a) (key_of b))
            uniq_subs
          |> List.hd
        in
        let quals_near = List.rev (List.map fst best) in
        Some
          (d.c77_spelling ^ " OF " ^ String.concat " OF " quals_near)
  in
  let suffixes d =
    let rec loop tail = function
      | [] -> []
      | parent :: rest ->
          let tail' = tail @ [ parent ] in
          let rendered =
            d.c77_spelling ^ " OF " ^ String.concat " OF " tail'
          in
          rendered :: loop tail' rest
    in
    d.c77_spelling :: loop [] (List.rev d.c77_path)
  in
  let all_suffixes = List.map suffixes cands in
  let all_keys = List.map (List.map norm) all_suffixes in
  let render_one_old suffix_list key_list =
    let rec pick ss ks =
      match ss, ks with
      | [], _ -> List.hd (List.rev suffix_list)
      | s :: rest, k :: krest ->
          let others = List.filter (fun l -> l != key_list) all_keys in
          if List.exists (List.mem k) others then pick rest krest else s
      | _ :: _, [] -> List.hd (List.rev suffix_list)
    in
    pick suffix_list key_list
  in
  (* Each candidate's base render with its J2 qualifiability: a data
     candidate is qualifiable when a qualification denotes exactly it
     among ALL same-name declarations (E4); an 88 is qualifiable when
     its shortest unique suffix names it alone among the candidates. *)
  let rendered, qualifiable =
    if List.exists (fun d -> d.c77_cond) cands then
      let rs = List.map2 render_one_old all_suffixes all_keys in
      let quals =
        List.map
          (fun r ->
            List.length
              (List.filter
                 (fun r' -> String.equal (norm r') (norm r))
                 rs)
            = 1)
          rs
      in
      (rs, quals)
    else
      List.split
        (List.map
           (fun d ->
             match render_data_candidate d with
             | Some r -> (r, true)
             | None -> (
                 match List.rev (suffixes d) with
                 | last :: _ -> (last, false)
                 | [] -> (d.c77_spelling, false)))
           cands)
  in
  (rendered, qualifiable)

(** Render the candidate list for a message: base renders when they
    already tell every candidate apart; otherwise the section-annotated
    renders with J2 grouping (indistinguishable twins print once with
    their count). Candidates keep declaration order. *)
let cbl77_render_candidates ?(all : cbl77_decl list option) cands =
  let rendered, _ = cbl77_base_renders ?all cands in
  let norm_render r =
    if List.exists (fun d -> d.c77_cond) cands then r
    else String.uppercase_ascii r
  in
  let distinct =
    List.length
      (List.sort_uniq String.compare (List.map norm_render rendered))
    = List.length rendered
  in
  if distinct then rendered
  else
    let sections =
      List.map
        (fun d -> if d.c77_ws then "WORKING-STORAGE" else "LINKAGE")
        cands
    in
    let grouped =
      List.fold_left
        (fun acc (r, s) ->
          let key = norm_render r ^ "\x00" ^ s in
          match
            List.find_opt (fun (k, _, _, _) -> String.equal k key) acc
          with
          | Some _ ->
              List.map
                (fun (k, r0, s0, n) ->
                  if String.equal k key then (k, r0, s0, n + 1)
                  else (k, r0, s0, n))
                acc
          | None -> acc @ [ (key, r, s, 1) ])
        [] (List.combine rendered sections)
    in
    List.map
      (fun (_, r, s, n) ->
        if n = 1 then r ^ " (" ^ s ^ ")"
        else Printf.sprintf "%s (%s, declared %d times)" r s n)
      grouped

(** J2: true when at least one candidate has a qualification denoting
    exactly it; otherwise no qualification can help. *)
let cbl77_any_qualifiable ?(all : cbl77_decl list option) cands =
  let _, qualifiable = cbl77_base_renders ?all cands in
  List.exists (fun q -> q) qualifiable

(** [N is ambiguous (N OF H, N OF G); qualify it] — the user-approved
    CBL-77 message shape. [ref_spelling] is the reference as authored
    ([N] or [N OF G]); candidates render in declaration order. [all]
    is the full same-name declaration list for E4 (defaults to [cands]
    for 88s and bare data where they coincide). J2: the advice is
    "; qualify it" only when at least one candidate is qualifiable,
    otherwise "; rename one". *)
let cbl77_message ?(all : cbl77_decl list option) ref_spelling cands =
  Printf.sprintf "%s is ambiguous (%s)%s" ref_spelling
    (String.concat ", " (cbl77_render_candidates ?all cands))
    (if cbl77_any_qualifiable ?all cands then "; qualify it"
     else "; rename one")

(** Render a declaration location the CBL-61 way (D4 1-based columns):
    [line:col] in the reference's own file, [file:line:col] across files
    (COPY-expanded declarations carry their copybook filename). *)
let cbl84_decl_at here loc =
  if String.equal loc.filename here then
    Printf.sprintf "%d:%d" loc.line_start (loc.col_start + 1)
  else
    Printf.sprintf "%s:%d:%d" loc.filename loc.line_start
      (loc.col_start + 1)

(** CBL-84 (user decision 2026-11-11, "names are case-sensitive"): a
    reference spelled [ref_spelling] at [loc] matches no declaration
    exactly but matches the denotable DATA DIVISION declaration [d]
    case-insensitively. Raised through the generic located-refusal
    constructor like CBL-83 (same Cardano gate; Midnight unaffected). *)
let refuse_case_mismatch loc ref_spelling decl_spelling decl_at =
  Error.raise
    (Error.StringRule
       ( loc,
         "CBL-84",
         Printf.sprintf "%s is not declared; did you mean %s (declared at %s)? \
                          Names are case-sensitive."
           ref_spelling decl_spelling decl_at ))

(** Lane 69 r20 (controller decision, rule 2): the r15/r18
    out-of-flow "does not reach this use" refusal is gone. An
    exact-spelled read the flow does not carry lowers exactly as on
    main — main's value where main compiles, and where main dies
    with an unlocated [BE-CPS-WF] free variable the backend now
    reports the same failure located (rule 3). *)

let refuse_case_mismatch_at loc ref_spelling (d : cbl77_decl) =
  refuse_case_mismatch loc ref_spelling d.c77_spelling
    (cbl84_decl_at loc.filename d.c77_loc)

(** Raise [Transform_error.AmbiguousName] at [loc] when [cands] holds
    more than one declaration; otherwise return unit. CBL-84: exactly
    one candidate spelled differently than the reference is a
    case-only mismatch (the declarations-kept-CI rule means two
    declarations differing only by case still arrive here as two
    candidates and keep their CBL-77). *)
let refuse_ambiguous_at ?(all : cbl77_decl list option) loc ref_spelling cands =
  if List.length cands > 1 then
    Error.raise
      (Error.AmbiguousName (loc, cbl77_message ?all ref_spelling cands))
  else
    match cands with
    | [ d ] when (not d.c77_cond) && d.c77_spelling <> ref_spelling ->
        refuse_case_mismatch_at loc ref_spelling d
    | _ -> ()

(** E3: candidates for a scoped REPLACING selector [field] scoped to
    source record [source] (ASSERT OUTPUT ... FROM [source] REPLACING
    [field] BY ...): every non-88 declaration named [field] whose
    ancestor chain contains [source] (WS and LINKAGE alike, via the
    shared [c77_path]). Exactly one -> the selector denotes it (no
    CBL-77 even when another record holds the same name); more than
    one -> CBL-77 (the record itself holds the name twice). *)
let cbl77_scoped_replace_cands decls source field =
  List.filter
    (fun d ->
      (not d.c77_cond)
      && same_ident d.c77_spelling field
      && List.exists (fun a -> same_ident a source) d.c77_path)
    decls

(** E3: refuse a scoped REPLACING selector only when its own source
    record holds the name more than once. E4: suggestions judged among
    ALL declarations of the name. *)
let check_cbl77_replace_field ctx ?loc source field =
  (* Lane 69 r17 (review r15 B3): the census pass records VARYING
     counter introductions without checking anything. *)
  if Utils.cbl84_in_census () then ()
  else if ctx.cbl57_active then
    let decls = ctx.cbl77_decls in
    let at =
      match loc with
      | Some l -> l
      | None -> (
          match !Utils.current_stmt_loc with
          | Some l -> l
          | None -> dummy_loc)
    in
    let cands = cbl77_scoped_replace_cands decls source field in
    let all = cbl77_data_named decls field in
    refuse_ambiguous_at ~all at field cands

(** ONE SEAM for CBL-62 reads (round-3 restructure, round-5 one
    derivation): the declaration a read actually resolves to.
    [resolve_bare_decl] follows [transform_identifier]'s branches in
    order — flow-local overrides (case-sensitive assoc, carrying the
    recorded kind), REDEFINES (case-sensitive assoc),
    SCRIPT-PARAMETERS binders, LINKAGE hierarchical resolution, SELECT
    scalars, else the WORKING-STORAGE declaration the preamble
    binding holds — so the check consumes exactly what the read
    binds. The read itself ([transform_identifier] below) routes
    through it, with byte-identical terms. *)
type resolved_decl =
  | R_override of (string * binding_kind)
      (** flow-local binder ([ctx.local_overrides] value and the kind
          recorded when it was installed) *)
  | R_redefines of Redefines_types.redefines_info
  | R_script_param of string  (** bound binder spelling *)
  | R_linkage of Field_resolver.resolution_result
  | R_select of string  (** SELECT-bound scalar (authored spelling) *)
  | R_ws of data_description list  (** chain, outermost group first *)
  | R_unknown

(** The WORKING-STORAGE declaration chain for [name] (outermost group
    first, the named item itself last): the TLet shadowing over
    [Transform_perf.build_var_init_list]'s reverse declaration order
    binds the LAST declaration in pre-order innermost, so the walk
    keeps the last match. [None] when no WS item carries the name. *)
let ws_last_match_chain ctx name =
  let rec scan_ws entries path acc =
    List.fold_left
      (fun acc entry ->
        match entry.node with
        | DataDescription desc ->
            let path' = path @ [ desc ] in
            let acc =
              if same_ident desc.name name then Some path' else acc
            in
            scan_ws desc.subordinates path' acc
        | ConditionName _ -> acc)
      acc entries
  in
  scan_ws ctx.working_storage_entries [] None

(** The exact-spelled WORKING-STORAGE declaration chain for [name]:
    same walk as [ws_last_match_chain] but the item itself must carry
    [name] byte-identically. Lane 69 r17 (review r15 B4): the read
    emits [mk_var id] with the reference's own spelling, which binds
    the SELECT TLet only when spelled exactly like the binder — so an
    exact WS declaration is what the read actually denotes and must
    win over a case-differing SELECT match. [None] when no WS item
    carries [name] exactly. *)
let ws_exact_match_chain ctx name =
  let rec scan_ws entries path acc =
    List.fold_left
      (fun acc entry ->
        match entry.node with
        | DataDescription desc ->
            let path' = path @ [ desc ] in
            let acc =
              if String.equal desc.name name then Some path' else acc
            in
            scan_ws desc.subordinates path' acc
        | ConditionName _ -> acc)
      acc entries
  in
  scan_ws ctx.working_storage_entries [] None

(** The SELECT-bound scalar [id] names (a KEY-HASH, SCRIPT-HASH,
    ASSET-NAME, POLICY-ID, DATUM-HASH, DATA, UTXO-REFERENCE, ADDRESS
    or REFERENCE-INPUT binding): the AUTHORED spelling, so a
    case-variant reference resolves to the declaration it denotes
    (lane 69 r2: the checks refuse it as CBL-84; the lowering keeps
    reading through the reference spelling, byte-identically for
    exact uses). SELECT wrappers sit inside the WORKING-STORAGE
    TLets and outside the V3 preamble, so they shadow a same-named
    WS declaration while a same-named LINKAGE (preamble) binding
    shadows them — hence this check runs after LINKAGE and before
    WS, the real scope order of the read. *)
let select_binding ctx id =
  let same = same_ident in
  let find names = List.find_opt (fun n -> same n id) names in
  match find ctx.select_script_names with
  | Some _ as found -> found
  | None -> (
      match find ctx.select_utxo_names with
      | Some _ as found -> found
      | None -> find ctx.reference_input_names)

(** Lane 80 r3 (review r2 B1): true iff [resolved] — the binding the
    read actually resolves to ([Transform_context.lookup_var ctx id])
    — IS a SELECT binder's binding, compared by exact emitted name.
    The SELECT wrappers ([Transform.bind_script_hash] and siblings)
    bind the AST-authored SELECT name verbatim, and
    [select_script_names]/[select_utxo_names]/[reference_input_names]
    carry those same authored spellings, so exact equality with one
    of them means the read emits a reference to the SELECT TLet.
    A differently cased read (e.g. [N] while SELECT binds [n])
    references another variable (the WORKING-STORAGE TLet the
    preamble installed) and must never take the SELECT binder fact. *)
let select_binds_exact ctx resolved =
  List.exists (fun n -> String.equal n resolved)
    (ctx.select_script_names @ ctx.select_utxo_names
   @ ctx.reference_input_names)

(** Resolve a bare name to the declaration the read binds, following
    [transform_identifier] branch for branch. *)
let resolve_bare_decl ctx id =
  match List.assoc_opt id ctx.local_overrides with
  | Some local -> R_override local
  | None -> (
      match List.assoc_opt id ctx.redefines with
      | Some (_base_field, redef_info) -> R_redefines redef_info
      | None -> (
          match
            List.find_opt
              (fun (name, _) -> same_ident name id)
              ctx.script_params
          with
          | Some (name, _loc) -> R_script_param name
          | None -> (
              match
                Field_resolver.find_field_hierarchical ctx.linkage_records
                  ctx.linkage_param_names id
              with
              | Some result -> R_linkage result
              | None -> (
                  (* Lane 69 r17 (review r15 B4): an exact-spelled
                     reference to a declared WS name resolves to that
                     declaration even when a SELECT binder carries the
                     name in another case — the read emits [mk_var id]
                     (see the [R_select] arm of the read), which can
                     only bind the SELECT TLet on an exact spelling.
                     A case-differing SELECT match with no exact WS
                     declaration still resolves [R_select] (the
                     reference denotes the binder and is refused as
                     CBL-84); exact SELECT spellings keep today's
                     [R_select] (the binder shadows WS, inner scope). *)
                  match select_binding ctx id with
                  | Some name when String.equal name id -> R_select name
                  | sel -> (
                      match ws_exact_match_chain ctx id with
                      | Some chain -> R_ws chain
                      | None -> (
                          match sel with
                          | Some name -> R_select name
                          | None -> (
                              match ws_last_match_chain ctx id with
                              | Some chain -> R_ws chain
                              | None -> R_unknown)))))))

(** A table reference mark: the nearest OCCURS item and its repetition
    count — [None] for OCCURS DYNAMIC, a variable-length Data list
    with no static count. *)
type table_mark = string * int option

(** Classify a resolved declaration chain (outermost group first, the
    referenced item itself last): [Some (occurs_name, count)] for the
    nearest OCCURS or OCCURS DYNAMIC item at or above the referenced
    item, [None] when no enclosing declaration carries either. *)
let classify_chain chain =
  let mark desc =
    match desc.occurs with
    | Some (n, _) when n > 0 -> Some (desc.name, Some n)
    | _ when desc.occurs_dynamic -> Some (desc.name, None)
    | _ -> None
  in
  List.fold_left
    (fun nearest desc ->
      match mark desc with
      | Some _ as found -> found
      | None -> nearest)
    None chain

(** All WORKING-STORAGE declaration chains matching a qualified
    reference [field OF Q1 OF Q2 ...] (nearest-first [records]) under
    the COBOL qualification rule (C1): every declaration named [field]
    whose ancestor chain contains Q1, Q2, ... in that order (ancestors,
    not necessarily adjacent). Returned in pre-order (the lowering's
    shadowing order); the last one is the binding the read's
    [top_q_field] holds when the top contains several. *)
let ws_matching_chains ctx field records =
  let rec walk ancestors_names ancestors_descs acc entries =
    List.fold_left
      (fun acc entry ->
        match entry.node with
        | DataDescription desc ->
            let ancestors_names' = ancestors_names in
            let chain_here = ancestors_descs @ [ desc ] in
            let acc =
              if
                same_ident desc.name field
                && Field_resolver.qualifiers_match ~ancestors:ancestors_names'
                     records
              then chain_here :: acc
              else acc
            in
            walk
              (ancestors_names' @ [ desc.name ])
              chain_here acc desc.subordinates
        | ConditionName _ -> acc)
      acc entries
  in
  List.rev (walk [] [] [] ctx.working_storage_entries)

(** Resolve a WORKING-STORAGE qualified reference [field OF record] to
    its declaration chain under the C1 rule: the last matching chain
    in pre-order (the declaration the read's [top_q_field] binding
    holds — [Transform_perf.build_var_init_list] emits one such binding
    per item at depth >= 2 under a top-level group, so the binding holds
    the LAST matching item under that top). [None] when nothing matches
    (read and check both fall back to the bare identifier). *)
let ws_qualified_chain ctx record field =
  match List.rev (ws_matching_chains ctx field [ record ]) with
  | last :: _ -> Some last
  | [] -> None

(** Resolve a WORKING-STORAGE multi-qualified reference
    [field OF Q1 OF Q2 ...] (nearest-first [records]) to its declaration
    chain under the C1 rule: the last matching chain in pre-order.
    [None] when nothing matches (the read falls back to the bare
    identifier, like the lowering's fallthrough). *)
let ws_qualified_multi_chain ctx field records =
  match List.rev (ws_matching_chains ctx field records) with
  | last :: _ -> Some last
  | [] -> None

(** D1 (lane 39 round 4): pre-round-3 WORKING-STORAGE single-qualifier
    gate and chain, kept verbatim for singly-declared names (whose
    term, kind and proof key must equal the pre-round-3 ones). A
    top-level group [record] with a direct subordinate [field]: only
    then does the read bind [record_q_field]; otherwise it falls back
    to the bare identifier (and so does classification). Copied from
    the pre-round-3 [ws_qualifier_gate]/[ws_qualified_chain]; the C1
    rule above replaces them for multiply-declared names only. *)
let ws_qualifier_gate_base2 ctx record field =
  List.exists
    (fun (entry : data_entry node) ->
      match entry.node with
      | DataDescription d when same_ident d.name record ->
          List.exists
            (fun (sub : data_entry node) ->
              match sub.node with
              | DataDescription s -> same_ident s.name field
              | ConditionName _ -> false)
            d.subordinates
      | _ -> false)
    ctx.working_storage_entries

let ws_qualified_chain_base2 ctx record field =
  if not (ws_qualifier_gate_base2 ctx record field) then None
  else
    let rec scan_top acc = function
      | [] -> acc
      | entry :: rest -> (
          match entry.node with
          | DataDescription desc when same_ident desc.name record ->
              scan_top (scan_sub acc desc.subordinates [ desc ]) rest
          | _ -> scan_top acc rest)
    and scan_sub acc entries ancestors =
      List.fold_left
        (fun acc entry ->
          match entry.node with
          | DataDescription desc ->
              let acc =
                if same_ident desc.name field then
                  Some (List.rev (desc :: ancestors))
                else acc
              in
              scan_sub acc desc.subordinates (desc :: ancestors)
          | ConditionName _ -> acc)
        acc entries
    in
    scan_top None ctx.working_storage_entries

(** Entries of the LINKAGE record named [record_name]. *)
let linkage_entries_of_record ctx record_name =
  List.find_map
    (fun (record_name', _, entries) ->
      if same_ident record_name' record_name then Some entries else None)
    ctx.linkage_records

(** The declared chain of the LINKAGE record named [record_name]
    itself (outermost group first, the record's own description last):
    the first description of that name in any record's entries, depth
    first — the same first-match order [find_field_hierarchical]
    resolves bare names in, over the same declared tree
    [Linkage_role.find_group] lifts exploded roots from (the exploded
    triple drops the root's own description, so the chain is recovered
    here from the 01 record that still nests it). [None] when no entry
    carries the name (a bare 01/context name, whose whole-context read
    is not a table reference). *)
let linkage_record_own_chain ctx record_name =
  let rec search ancestors entries =
    List.find_map
      (fun entry ->
        match entry.node with
        | DataDescription desc when same_ident desc.name record_name ->
            Some (List.rev (desc :: ancestors))
        | DataDescription desc ->
            search (desc :: ancestors) desc.subordinates
        | ConditionName _ -> None)
      entries
  in
  List.find_map
    (fun (_, _, entries) -> search [] entries)
    ctx.linkage_records

(** Walk LINKAGE [entries] along [names], returning the declaration
    chain (outermost first) when every step resolves to a declared
    item. *)
let rec walk_linkage_names entries names acc =
  match names with
  | [] -> Some (List.rev acc)
  | name :: rest ->
      List.find_map
        (fun entry ->
          match entry.node with
          | DataDescription desc when same_ident desc.name name ->
              walk_linkage_names desc.subordinates rest (desc :: acc)
          | _ -> None)
        entries

(** The declaration chain for a LINKAGE resolution: the declaration
    the read accesses, with its enclosing declarations. [result] is
    the read's own [resolution_result] ([find_field_hierarchical] for
    a bare name, [resolve_qualified_field] for a qualified one), so
    the check classifies exactly what the read binds. The matching
    declaration is found in [Field_resolver.linkage_declarations] —
    THE enumeration the qualified fallback resolves through — by
    (parameter, path); its ancestor names run outermost-first from the
    01 record down to the field's parent, so walking
    [ancestors-without-the-01 @ [field]] from the 01 record's entries
    yields the full chain, and an enclosing OCCURS (an exploded root's,
    e.g.) classifies. A bare record/parameter name ([field_path = []])
    reads the record's own whole value: the record's own declared
    chain ([linkage_record_own_chain]), so an exploded OCCURS root in
    an element position classifies as the table it is, while a
    non-OCCURS root classifies as a scalar. [None] whenever the
    declaration no longer walks — then the read raises its own
    resolution diagnostic, never CBL-62. *)
let linkage_result_chain ctx field
    (result : Field_resolver.resolution_result) =
  if result.field_path = [] then linkage_record_own_chain ctx result.param_name
  else
    let same_path a b =
      List.length a = List.length b && List.for_all2 same_ident a b
    in
    let decls =
      Field_resolver.linkage_declarations ctx.linkage_records
        ctx.linkage_param_names field
    in
    List.find_map
      (fun (param_name, ancestors, path) ->
        if
          (not (same_ident param_name result.param_name))
          || not (same_path path result.field_path)
        then None
        else
          match ancestors with
          | [] -> None
          | outer :: rest_anc -> (
              match linkage_entries_of_record ctx outer with
              | None -> None
              | Some entries -> (
                  match List.rev path with
                  | [] -> None
                  | leaf :: _ ->
                      walk_linkage_names entries (rest_anc @ [ leaf ]) [])))
      decls

(** Classify a LINKAGE resolution: the nearest OCCURS item at or above
    the resolved declaration. *)
let classify_linkage_result ctx field result =
  match linkage_result_chain ctx field result with
  | None -> None
  | Some chain -> classify_chain chain

(** Lift an OCCURS mark to a binding kind: a table with its mark, else
    a scalar read. Shared by the term-building
    [transform_identifier] and the term-free [binding_kind_of], so the
    two agree on every resolution by construction. *)
let kind_of_mark = function
  | Some (occurs_name, count) -> K_table (occurs_name, count)
  | None -> K_element

(** The nearest OCCURS (or OCCURS DYNAMIC) description at or above the
    referenced item in a resolved declaration chain (outermost group
    first, the item itself last): [None] when no enclosing declaration
    carries either. The same mark rule as [classify_chain], returning
    the description itself so storage-keyed consumers (the run-time
    kind, the fixpoint keys) see the owning table's storage: a field
    with an OCCURS ancestor (lane 29's G1 column) reads the table's
    list, never its own scalar picture. *)
let nearest_occurs_desc chain =
  let mark desc =
    match desc.occurs with
    | Some (n, _) when n > 0 -> true
    | _ -> desc.occurs_dynamic
  in
  List.fold_left
    (fun nearest desc -> if mark desc then Some desc else nearest)
    None chain

(** The kind of a LINKAGE resolution (the same resolution the read
    uses): a table when the resolved declaration sits at or under an
    OCCURS item, else a scalar read. Multiply-bound names are
    [K_unknown]: the single-binding filter sits inside every kind
    helper so no CBL-62 site consults declarations on its own. *)
let kind_of_linkage_result ctx field result =
  if is_cbl62_exempt ctx field then K_unknown
  else kind_of_mark (classify_linkage_result ctx field result)

(** True when [name] is an EVALUATE MATCHING arm bind in scope
    (exact spelling, like the arm TLet's binder): reads and writes of
    that spelling in the arm body use the TLet's Constr-field scalar,
    never the declared item. *)
let is_pattern_bound ctx name = List.mem name ctx.pattern_binders

(** True when [name] is pattern-bound AND the read uses the TLet's
    scalar shadow rather than declared storage. The read
    ([transform_identifier]) uses the shadow for WORKING-STORAGE
    (the fallback variable IS the shadow), REDEFINES (a scalar
    extraction over the base), SCRIPT-PARAMETERS, SELECT scalars and
    unknown names. A LINKAGE resolution still reads the field chain —
    the TLet does not shadow it — so that case classifies as
    declared. An outer flow-local override still interposes its own
    binding, so that case keeps the override's classification too. *)
let pattern_reads_scalar_shadow ctx name =
  is_pattern_bound ctx name
  &&
  (match resolve_bare_decl ctx name with
  | R_ws _ | R_redefines _ | R_script_param _ | R_select _ | R_unknown ->
      true
  | R_linkage _ | R_override _ -> false)

(** True when a REDEFINES window covers its whole base — the same
    [offset <= 0 && right_digits <= 0] test
    [generate_numeric_extraction] uses to return [base_term]
    unchanged, so the kind follows the term: a full-width alias
    carries the base's kind (a table alias reads the table),
    anything narrower reads a scalar extraction. *)
let redefines_window_is_whole (info : Redefines_types.redefines_info) =
  let total_len = redefines_base_total_len info in
  info.offset <= 0 && total_len - info.offset - info.length <= 0

(** The LAST WS description named [name] in document (pre-order)
    order: the declaration whose binding [build_var_init_list]'s
    shadowing leaves visible to a bare read — and the alias's own
    declaration for a REDEFINES window. *)
let last_ws_desc ctx name =
  let rec scan entries best =
    List.fold_left
      (fun best entry ->
        match entry.node with
        | DataDescription d ->
            let best =
              if same_ident d.name name then Some d else best
            in
            scan d.subordinates best
        | ConditionName _ -> best)
      best entries
  in
  scan ctx.working_storage_entries None

(** The kind of a WORKING-STORAGE chain read: a pattern-bound name
    reads the arm TLet's scalar shadow (the TLet binds the spelling,
    inside the WS scope), never the declared item; otherwise the
    chain's own mark. Shared by [transform_identifier] and
    [binding_kind_of]. Multiply-bound names are [K_unknown]. *)
let kind_of_ws_chain ctx id chain =
  if is_cbl62_exempt ctx id then K_unknown
  else if is_pattern_bound ctx id then K_element
  else kind_of_mark (classify_chain chain)


(** ONE WS read resolution (round 9, controller decision 2,
    round 11: moved ahead of the check-only twin so every
    classification resolves through it): the declaration an operand
    read binds, built by extending lane 29's [resolve_bare_decl]
    (which the landed lowering already uses) to qualified operands.
    The lowering ([transform_identifier], [transform_operand]'s
    [OpQualified]/[OpQualifiedMulti] arms), lane 29's
    binding-kind/CBL-62 classification and lane 37's
    [operand_runtime_kind] all call this — never a second resolver —
    so the term, the kind and the classifier describe the same
    binding by construction:

    - [D_bare rd]: the bare declaration ([resolve_bare_decl]:
      overrides, REDEFINES, SCRIPT-PARAMETERS, LINKAGE, SELECT, WS,
      unknown).
    - [D_linkage_qual result]: a LINKAGE qualified access
      ([Field_resolver.resolve_qualified_field]).
    - [D_ws_qual chain]: the declaration chain the qualified
      binding holds ([ws_qualified_chain]: the last same-named
      descendant in pre-order under the last top-level [record]
      with a direct subordinate — exactly the binding the read
      uses, per [ws_qualifier_gate]).
    - [D_fault_field_not_found]/[D_fault_unresolved]: the DEF-B-12 /
      C-1 located faults the lowering raises when the record names
      linkage storage without the field (the classifier answers
      [Unknown] there, as before).
    - A qualifier-dropping read falls back to the bare identifier,
      exactly like the lowering ([D_bare] of the field). *)
type operand_decl =
  | D_bare of resolved_decl
  | D_linkage_qual of Field_resolver.resolution_result
  | D_ws_qual of data_description list
  | D_fault_field_not_found of string
  | D_fault_unresolved of string

(** Lane 95 r3 B2: a REDEFINES alias of the datum group. A read
    whose LINKAGE path traverses such an alias (bare, qualified, or
    multi-qualified — the path carries the alias segment in every
    spelling) is rewritten to the datum group itself when the alias
    layout is identical, so the read lowers, classifies, and evaluates
    exactly like a read through the base group (a reader: Nothing
    rejects named, a well-formed Just accepts — the BASE verdict).
    When the layouts differ the read is refused with a located error:
    the generic REDEFINES storage semantics would apply the alias
    picture to the base storage and fault (or misread) on one side,
    so such a declaration is self-contradictory.

    Layout identity is structural, never nominal: the two groups must
    have the same DataDescription children in order (FILLERs occupy
    positions, so they count; 88 conditions do not decode and are
    ignored), each pair with the same picture, usage, OCCURS shape,
    FIELD-INDEX, MAP-OF, TAG, declared type, REDEFINES target, and
    optional flag, recursively. Names are excluded on purpose: the
    alias renames the group and its children by design. Level numbers
    and LINKAGE VALUEs never reach a binding, so they are excluded
    too. Only aliases of the datum group ([pieces.datum]) are
    rewritten or refused — every other path is returned unchanged, so
    programs without such a declaration (the whole tracked corpus)
    resolve exactly as before. No fresh names are allocated, so
    check-only pre-passes stay renumber-free. *)
let datum_layout_sig (d : data_description) : string =
  let usage_sig = function
    | Display -> "Display"
    | Comp5 -> "Comp5"
    | Binary -> "Binary"
    | Data -> "Data"
    | OctetVector -> "OctetVector"
    | ComputationalX -> "ComputationalX"
    | Blockchain PKH -> "PKH"
    | Blockchain PolicyId -> "PolicyId"
    | Blockchain TxHash -> "TxHash"
    | Blockchain ScriptHash -> "ScriptHash"
    | Blockchain AssetName -> "AssetName"
    | Blockchain DatumHash -> "DatumHash"
    | Blockchain Lovelace -> "Lovelace"
    | Blockchain TokenAmount -> "TokenAmount"
    | Blockchain Timestamp -> "Timestamp"
    | Blockchain Slot -> "Slot"
    | Blockchain Epoch -> "Epoch"
    | Blockchain Bps -> "Bps"
    | Blockchain StakeCredential -> "StakeCredential"
    | Blockchain RewardAddress -> "RewardAddress"
  in
  let map_sig m =
    let t = function
      | MapBytestring -> "b"
      | MapInteger -> "i"
      | MapData -> "d"
    in
    t m.key_type ^ ">" ^ t m.value_type
  in
  let tag_sig = function
    | TagNumber n -> "N" ^ string_of_int n
    | TagPurpose Spending -> "Spending"
    | TagPurpose Minting -> "Minting"
    | TagPurpose Certifying -> "Certifying"
    | TagPurpose Rewarding -> "Rewarding"
    | TagPurpose Voting -> "Voting"
    | TagPurpose Proposing -> "Proposing"
  in
  let decl_type_sig = function
    | DtInteger -> "DtInteger"
    | DtPosixTime -> "DtPosixTime"
    | DtPosixTimeRange -> "DtPosixTimeRange"
    | DtByteString -> "DtByteString"
    | DtPaymentKeyHash -> "DtPaymentKeyHash"
  in
  let rec sig_of ~top (d : data_description) =
    let kids =
      List.filter_map
        (fun e ->
          match e.node with
          | DataDescription c -> Some (sig_of ~top:false c)
          | ConditionName _ -> None)
        d.subordinates
    in
    (* The top-level REDEFINES clause is the alias linkage itself —
       excluded from the comparison (an alias always carries one, the
       base never does). Nested REDEFINES targets are layout: the
       same target decodes the same storage on both sides. *)
    let redefines_sig =
      if top then "-"
      else
        (match d.redefines with
         | None -> "-"
         | Some r -> "R" ^ String.uppercase_ascii r)
    in
    Printf.sprintf "%s|%s|%s|%b|%b|%s|%s|%s|%s|%s|[%s]"
      (match d.picture with None -> "-" | Some p -> p)
      (match d.usage with None -> "-" | Some u -> usage_sig u)
      (match d.occurs with None -> "-" | Some (n, _) -> "O" ^ string_of_int n)
      d.occurs_dynamic d.optional_item
      (match d.map_of with None -> "-" | Some m -> map_sig m)
      (match d.tag with None -> "-" | Some (t, _) -> tag_sig t)
      (match d.declared_type with None -> "-" | Some t -> decl_type_sig t)
      redefines_sig
      (match d.field_index with None -> "-" | Some i -> "F" ^ string_of_int i)
      (String.concat ";" kids)
  in
  sig_of ~top:true d

let datum_layout_equal alias_desc base_desc =
  datum_layout_sig alias_desc = datum_layout_sig base_desc

(** The DataDescription children of a group in declared order
    (FILLERs included — they occupy Constr positions; 88 conditions
    do not decode and are excluded). *)
let data_desc_children (d : data_description) =
  List.filter_map
    (fun e ->
      match e.node with
      | DataDescription c -> Some c
      | ConditionName _ -> None)
    d.subordinates

(** Positionally map an alias sub-path onto the base group: the [j]-th
    DataDescription child of the alias corresponds to the [j]-th child
    of the base. Layout identity (checked first) guarantees the
    indices exist. Returns [None] when the path does not resolve under
    the alias after all, in which case the caller keeps the original
    result rather than raising a spurious refusal. *)
let rec map_alias_subpath
    (alias_kids : data_description list)
    (base_kids : data_description list) segs =
  match segs with
  | [] -> Some []
  | seg :: rest -> (
      let rec find j = function
        | [] -> None
        | ((k : data_description) :: tail) ->
            if same_ident k.name seg then Some (j, k)
            else find (j + 1) tail
      in
      match find 0 alias_kids with
      | None -> None
      | Some (j, alias_kid) -> (
          match List.nth_opt base_kids j with
          | None -> None
          | Some base_kid -> (
              match
                map_alias_subpath
                  (data_desc_children alias_kid)
                  (data_desc_children base_kid)
                  rest
              with
              | None -> None
              | Some tail -> Some (base_kid.name :: tail))))

let rewrite_datum_alias_result ctx _op
    (result : Field_resolver.resolution_result) :
    Field_resolver.resolution_result =
  match ctx.linkage_pieces.datum with
  | None -> result
  | Some datum -> (
      let records = ctx.linkage_records in
      let record_entries name =
        List.find_map
          (fun (n, _, entries) ->
            if same_ident n name then Some entries else None)
          records
      in
      let rec walk entries segs =
        match segs with
        | [] -> `NoAlias
        | seg :: rest -> (
            let child =
              List.find_map
                (fun e ->
                  match e.node with
                  | DataDescription d when same_ident d.name seg -> Some d
                  | _ -> None)
                entries
            in
            match child with
            | None -> `NoAlias
            | Some d -> (
                match d.redefines with
                | Some t when same_ident t datum -> `Alias (d, rest)
                | _ -> walk d.subordinates rest))
      in
      match record_entries result.param_name with
      | None -> result
      | Some entries0 -> (
          match walk entries0 result.field_path with
          | `NoAlias -> result
          | `Alias (alias_desc, rest) -> (
              match
                List.find_opt
                  (fun (d : data_description) -> same_ident d.name datum)
                  (Cabol_common.Linkage_role.si_child_descs records
                     ctx.linkage_pieces)
              with
              | None -> result
              | Some base_desc ->
                  if not (datum_layout_equal alias_desc base_desc) then
                    Error.raise_located !Utils.current_stmt_loc
                      (Printf.sprintf
                         "error: REDEFINES alias %s of datum group %s has a \
                          different layout, so reads through it are refused: \
                          declare the alias with the same layout as %s to \
                          read the datum through it"
                         alias_desc.name datum datum)
                  else
                    (match
                       map_alias_subpath
                         (data_desc_children alias_desc)
                         (data_desc_children base_desc)
                         rest
                     with
                    | None -> result
                    | Some base_sub ->
                        { param_name = datum; field_path = base_sub }))))

let resolve_operand_decl ctx op =
  let raw =
    match op with
  | Cabol_common.Ast.OpIdentifier id -> D_bare (resolve_bare_decl ctx id)
  | Cabol_common.Ast.OpQualified (field, record)
    when cbl77_single_data_declaration ctx field -> (
      (* D1 (lane 39 round 4): a singly-declared name keeps the
         pre-round-3 resolution verbatim — gate, chain, LINKAGE
         faults and bare fallback — so its term, kind and proof key
         equal the pre-round-3 ones. The C1 rule below applies only
         where the name is declared more than once. *)
      match
        Field_resolver.resolve_qualified_field ctx.linkage_records
          ctx.linkage_param_names field [ record ]
      with
      | Some result -> D_linkage_qual result
      | None -> (
          match ws_qualified_chain_base2 ctx record field with
          | Some chain -> D_ws_qual chain
          | None ->
              if
                Field_resolver.base_record_exists ctx.linkage_records
                  ctx.linkage_param_names record
              then D_fault_field_not_found (field ^ " OF " ^ record)
              else if
                Field_resolver.linkage_name_exists ctx.linkage_records
                  ctx.linkage_param_names record
              then D_fault_unresolved (field ^ " OF " ^ record)
              else D_bare (resolve_bare_decl ctx field)))
  | Cabol_common.Ast.OpQualified (field, record) -> (
      match
        Field_resolver.resolve_qualified_field ctx.linkage_records
          ctx.linkage_param_names field [ record ]
      with
      | Some result -> D_linkage_qual result
      | None -> (
          match ws_qualified_chain ctx record field with
          | Some chain -> D_ws_qual chain
          | None ->
              if
                Field_resolver.base_record_exists ctx.linkage_records
                  ctx.linkage_param_names record
              then D_fault_field_not_found (field ^ " OF " ^ record)
              else if
                Field_resolver.linkage_name_exists ctx.linkage_records
                  ctx.linkage_param_names record
              then D_fault_unresolved (field ^ " OF " ^ record)
              else D_bare (resolve_bare_decl ctx field)))
  | Cabol_common.Ast.OpQualifiedMulti (field, records)
    when cbl77_single_data_declaration ctx field -> (
      (* D1 (lane 39 round 4): a singly-declared name keeps the
         pre-round-3 resolution verbatim (LINKAGE attempt, faults,
         bare fallback — multi-qualification never produced a
         qualified chain), so its term, kind and proof key equal the
         pre-round-3 ones. *)
      match
        Field_resolver.resolve_qualified_field ctx.linkage_records
          ctx.linkage_param_names field records
      with
      | Some result -> D_linkage_qual result
      | None ->
          if
            List.exists
              (Field_resolver.linkage_name_exists ctx.linkage_records
                 ctx.linkage_param_names)
              records
            && Field_resolver.linkage_name_exists ctx.linkage_records
                 ctx.linkage_param_names field
          then
            D_fault_unresolved
              (field ^ " OF " ^ String.concat " OF " records)
          else D_bare (resolve_bare_decl ctx field))
  | Cabol_common.Ast.OpQualifiedMulti (field, records) -> (
      match
        Field_resolver.resolve_qualified_field ctx.linkage_records
          ctx.linkage_param_names field records
      with
      | Some result -> D_linkage_qual result
      | None -> (
          match ws_qualified_multi_chain ctx field records with
          | Some chain -> D_ws_qual chain
          | None ->
              if
                List.exists
                  (Field_resolver.linkage_name_exists
                     ctx.linkage_records ctx.linkage_param_names)
                  records
                && Field_resolver.linkage_name_exists
                     ctx.linkage_records ctx.linkage_param_names field
              then
                D_fault_unresolved
                  (field ^ " OF " ^ String.concat " OF " records)
              else D_bare (resolve_bare_decl ctx field)))
  | _ -> D_bare R_unknown
  in
  (* Lane 95 r3 B2: a read through a REDEFINES alias of the datum
     group resolves to the datum group itself (identical layout) or
     is refused (differing layout) — for the term, the kind, and the
     classifier alike, since all three consume this shared
     resolution. *)
  (match raw with
   | D_bare (R_linkage result) ->
       D_bare (R_linkage (rewrite_datum_alias_result ctx op result))
   | D_linkage_qual result ->
       D_linkage_qual (rewrite_datum_alias_result ctx op result)
   | _ -> raw)

(** The kind of a bare-name read, WITHOUT building a term (no fresh
    variables, so check-only pre-passes never renumber later UPLC).
    The input is the [D_bare] projection of the shared
    [resolve_operand_decl] for the same identifier (an [OpIdentifier]
    always resolves [D_bare]), case-analyzed branch for branch like
    [transform_identifier], sharing every leaf helper, so the
    check-only kind and the seam-returned kind cannot drift apart;
    OCaml exhaustiveness keeps them in lockstep when a resolution is
    added. The REDEFINES-base walk recurses through the shared
    [resolve_operand_decl] as well. Flow-local overrides contribute
    the kind recorded when installed; patterns contribute [K_element]
    through [kind_of_ws_chain]; SELECT scalars are [K_element];
    SCRIPT-PARAMETERS and unknown names are [K_unknown], which never
    refuses. *)
let rec binding_kind_of_rd ctx id = function
  | R_override (_, kind) -> kind
  | R_redefines info ->
      if redefines_window_is_whole info then
        (match
           resolve_operand_decl ctx
             (Cabol_common.Ast.OpIdentifier info.base_field)
         with
        | D_bare rd -> binding_kind_of_rd ctx info.base_field rd
        | D_linkage_qual _ | D_ws_qual _ | D_fault_field_not_found _
        | D_fault_unresolved _ ->
            K_unknown)
      else K_element
  | R_script_param _ -> K_unknown
  | R_linkage result ->
      kind_of_mark (classify_linkage_result ctx id result)
  | R_select _ -> K_element
  | R_ws chain ->
      if is_pattern_bound ctx id then K_element
      else kind_of_mark (classify_chain chain)
  | R_unknown -> K_unknown

let binding_kind_of ctx id =
  let kind =
    match
      resolve_operand_decl ctx (Cabol_common.Ast.OpIdentifier id)
    with
    | D_bare rd -> binding_kind_of_rd ctx id rd
    | D_linkage_qual _ | D_ws_qual _ | D_fault_field_not_found _
    | D_fault_unresolved _ ->
        (* Unreachable: a bare identifier always resolves [D_bare]. *)
        K_unknown
  in
  filter_cbl62_kind ctx id kind

(** Drop the innermost flow-local override layer for [name]
    (case-sensitive, like the assoc [transform_identifier] resolves
    through): the override holds the value its initializer read, so
    peeling recovers the shadowed binding's kind. *)
let strip_override_layer ctx name =
  let rec remove_first acc = function
    | [] -> List.rev acc
    | ((k, _) as binding) :: rest ->
        if k = name then List.rev_append acc rest
        else remove_first (binding :: acc) rest
  in
  { ctx with local_overrides = remove_first [] ctx.local_overrides }

(** ONE override-to-item rule (round 9, controller decision 2):
    what an [R_override] layer holds the value of. A hybrid PERFORM
    function parameter or a loop accumulator installed for a WS item
    holds that item's own value (the call-site / initializer term of
    the same spelling); a LINKAGE-leaf read cache holds the linkage
    datum (a Data chain); a REDEFINES-alias layer holds the alias's
    own extraction window over its base. Iteration binders hold loop
    integers, pattern shadows the arm TLet's scalar — neither is an
    item. Lane 29's binding-kind classification consumes the
    recorded kind directly; this rule serves the representation
    questions (lane 29's list-ness, lane 37's run-time kind): it
    peels override layers exactly like the lowering's own shadowing
    and names the shadowed item. Recursion terminates: every
    [R_override] step strictly shrinks [local_overrides]. *)
type override_holding =
  | H_ws_item of data_description list
      (** A WS item's own value: the declaration chain (outermost
          group first, the item itself last). *)
  | H_linkage_item of string
      (** A LINKAGE datum: the overridden name, whose linkage
          declaration the consumer resolves (a read cache holds the
          field chain; an identity accumulator over a LINKAGE name
          threads the same datum). *)
  | H_alias of {
      alias : data_description option;
      base_name : string;
      info : Redefines_types.redefines_info;
      whole : bool;
    }
      (** A REDEFINES-alias layer: the alias's own declaration with
          the extraction window over [base_name] — the same window
          the read term computes over. *)
  | H_other
      (** No item: iteration binders, pattern shadows,
          SCRIPT-PARAMETERS/SELECT/unknown layers. *)

let rec override_holding_of ctx name =
  match resolve_bare_decl ctx name with
  | R_override _ ->
      if is_iteration_binder ctx name then H_other
      else
        let peeled = strip_override_layer ctx name in
        (match resolve_bare_decl peeled name with
        | R_ws chain ->
            if pattern_reads_scalar_shadow peeled name then H_other
            else H_ws_item chain
        | R_override _ -> override_holding_of peeled name
        | R_linkage _ -> H_linkage_item name
        | R_redefines info ->
            H_alias
              {
                alias = lowered_alias_synth_desc name info;
                base_name = info.Redefines_types.base_field;
                info;
                whole = redefines_window_is_whole info;
              }
        | R_script_param _ | R_select _ | R_unknown -> H_other)
  | R_linkage _ | R_redefines _ | R_script_param _ | R_select _
  | R_ws _ | R_unknown ->
      H_other

(** A bare name's declaration chain for the binding the read actually
    uses ([resolve_bare_decl]): iteration binders read the loop binder
    ([None]); a flow-local override (loop accumulator, linkage-leaf
    read cache, function value parameter) holds the value its
    initializer read, so the shadowed binding classifies through the
    one override rule ([override_holding_of]) — a table accumulator
    still denotes table storage, while a REDEFINES-alias accumulator
    holds the scalar extraction; REDEFINES names read a scalar
    extraction over the base — never a list, for own-clause and
    group-REDEFINES aliases alike
    ([redefines_splice_write]/[generate_numeric_extraction] on the
    read path); pattern-bound names read the arm TLet's scalar shadow
    ([pattern_reads_scalar_shadow]); SCRIPT-PARAMETERS binders are
    never table fields. *)
let bare_decl_chain ctx id =
  match resolve_bare_decl ctx id with
  | R_override _ ->
      if is_iteration_binder ctx id then None
      else
        (match override_holding_of ctx id with
        | H_ws_item chain -> Some chain
        | H_linkage_item datum -> (
            (* B4: a linkage holding resolves its datum through the
               shared bare resolution — the same
               [find_field_hierarchical] query the base [R_linkage]
               case answers — never a private override peel. *)
            match
              Field_resolver.find_field_hierarchical
                ctx.linkage_records ctx.linkage_param_names datum
            with
            | Some result -> linkage_result_chain ctx datum result
            | None -> None)
        | H_alias _ | H_other -> None)
  | R_redefines _ -> None
  | R_script_param _ -> None
  | R_linkage result -> linkage_result_chain ctx id result
  | R_select _ -> None
  | R_ws chain ->
      if pattern_reads_scalar_shadow ctx id then None else Some chain
  | R_unknown -> None

(** Raise the located CBL-62 diagnostic for [field] (nearest OCCURS
    item [occurs_name] with [count] repetitions, [None] for OCCURS
    DYNAMIC). [~loc] carries the offending reference's own span when
    the caller has one (an expression or recorded operand span);
    otherwise the enclosing statement span
    ([Transform_utils.with_stmt_node]) is used. Cardano target only
    (same gate as CBL-57; Midnight unaffected — user decision recorded
    in the round-2 order): on any other target this is a no-op so a
    Midnight program with an unsubscripted table read keeps its
    previous behaviour. *)
let raise_cbl62 ctx ?loc field occurs_name count =
  if ctx.cbl57_active then
    let at =
      match loc with
      | Some _ as l -> l
      | None -> !Utils.current_stmt_loc
    in
    (match count with
    | Some n ->
        Error.raise_located at
          (Printf.sprintf
             "error: [CBL-62] %s is a table field (%s OCCURS %d); use %s(n)"
             field occurs_name n field)
    | None ->
        Error.raise_located at
          (Printf.sprintf
             "error: [CBL-62] %s is a variable-length table (%s OCCURS \
              DYNAMIC); use %s(n)"
             field occurs_name field))

(** Raise the located CBL-82 diagnostic (lane 64): a subscripted read
    under OCCURS levels that cannot lower — the wrong subscript count
    for the descent, or a descent crossing an unsupported table shape.
    [~loc] carries the reference's own span when the caller has one,
    otherwise the enclosing statement span (same rule as CBL-62).
    Cardano target only (same gate as CBL-57/CBL-62); on any other
    target this is a no-op so a Midnight program keeps its previous
    behaviour. *)
let raise_cbl82 ctx ?loc msg =
  if ctx.cbl57_active then
    let at =
      match loc with
      | Some _ as l -> l
      | None -> !Utils.current_stmt_loc
    in
    Error.raise_located at ("error: [CBL-82] " ^ msg)

(** Resolve an operand's own source span from the parser's
    read-operand table ([program.read_operand_spans]): first by
    physical identity of the operand value, then — for a bare
    identifier, covering parser productions that bind a bare
    identifier and lowerings that rebuild the operand around the same
    token object (the EVALUATE subject's synthetic test node) — by
    physical identity of the name. [None] when absent (desugared or
    synthesized operands, hand-built contexts): the caller falls back
    to the enclosing span. *)
let resolve_operand_loc ctx op =
  match
    List.find_opt
      (fun (stored, _) -> stored == op)
      ctx.read_operand_spans
  with
  | Some (_, loc) -> Some loc
  | None -> (
      match op with
      | OpIdentifier s -> (
          match
            List.find_opt
              (fun (stored, _) ->
                match stored with
                | OpIdentifier t -> t == s
                | _ -> false)
              ctx.read_operand_spans
          with
          | Some (_, loc) -> Some loc
          | None -> None)
      | _ -> None)

(** Resolve a bare-identifier read's own source span: the token span
    the parser recorded for that exact identifier object. *)
let resolve_id_loc ctx id = resolve_operand_loc ctx (OpIdentifier id)

(** CBL-77 lowering seam: refuse an ambiguous reference at the shared
    name-resolution point — so the check and the lowering cannot
    disagree — before every other check on the same reference
    (decision A4). The reference pre-pass ([check_cbl77_program]
    below) already raised for every position it walks, so these hooks
    are the backstop for lowering-time resolution (live binder scope)
    and the precedence point against CBL-57/CBL-62/lane-36/37 checks
    that consult the same resolution. All hooks are no-ops off the
    Cardano target (same gate as CBL-57; Midnight unaffected). *)

(** All denotable declarations visible to the lowering context: the
    pre-explosion snapshot ([Transform.transform_data_division]),
    never the exploded role records. *)
let cbl77_decls_of_ctx ctx = ctx.cbl77_decls

(** Locate a CBL-77 refusal: the reference's own span when the caller
    or the parser recorded one, else the enclosing statement span,
    else [dummy_loc] (mirrors [raise_cbl62]'s fallback chain). *)
let cbl77_loc_of_operand ctx ?loc op =
  match loc with
  | Some l -> l
  | None -> (
      match resolve_operand_loc ctx op with
      | Some l -> l
      | None -> (
          match !Utils.current_stmt_loc with
          | Some l -> l
          | None -> dummy_loc))

(** CBL-84 for paragraph targets (exact-only: [List.assoc_opt] over
    [paragraph_stmts], [thru_range_names]' case-sensitive comparison):
    a case-only mismatch leaves an unresolved marker and dies
    unlocated downstream. [paragraphs] carries label locations. The
    refusal sits at the target NAME's own span (lane 69 r2: the
    parser records PERFORM target spans in [read_operand_spans],
    like every other bare-identifier read position): the plain,
    THRU, and TIMES (name-spanned inner node) forms all locate at
    the name. Falls back to the statement span for desugared or
    synthesized targets. *)
let check_cbl84_paragraph ctx paragraphs st name =
  (* Lane 69 r17 (review r15 B3): no checks on the census pass. *)
  if Utils.cbl84_in_census () then ()
  else if List.exists (fun (n, _) -> n = name) paragraphs then ()
  else
    match List.find_opt (fun (n, _) -> same_ident n name) paragraphs with
    | None -> ()
    | Some (decl, dloc) ->
        let at =
          match resolve_id_loc ctx name with
          | Some l -> l
          | None -> st.loc
        in
        refuse_case_mismatch at name decl (cbl84_decl_at at.filename dloc)

(** Every (INDEXED BY index spelling, table item spelling) pair in the
    DATA DIVISION, WORKING-STORAGE then LINKAGE, recursing into
    subordinates (nested tables nest). Mirrors lane-44
    [collect_indexed_by_entries] but keeps the owning table for the
    CBL-84 declaration location. *)
let indexed_by_tables ctx =
  let rec walk entries acc =
    List.fold_left
      (fun acc entry ->
        match entry.node with
        | DataDescription desc ->
            let acc =
              match desc.occurs with
              | Some (_, Some idx) -> (idx, desc.name) :: acc
              | _ -> acc
            in
            walk desc.subordinates acc
        | ConditionName _ -> acc)
      acc entries
  in
  List.rev
    (walk ctx.working_storage_entries []
    @ List.concat_map
        (fun (_, _, entries) -> walk entries [])
        ctx.linkage_records)

(** The denotable declaration spelled exactly [spelling], if any. *)
let find_exact_decl decls spelling =
  List.find_opt
    (fun (d : cbl77_decl) -> d.c77_spelling = spelling)
    decls

(** The SCRIPT-PARAMETERS declaration [name] denotes, if any
    (case-insensitive): the authored binder spelling with its
    declaration span. *)
let script_param_decl ctx name =
  List.find_opt
    (fun (decl, _) -> same_ident decl name)
    ctx.script_params

(** CBL-84 for a use of a SELECT-bound scalar spelled
    case-differently than its binding (lane 69 r2, controller ruling:
    SELECT binder names are user-defined names, so the user decision
    applies). [decl] is the authored SELECT spelling ([select_binding]
    resolves it). The clauses carry no per-clause span, so
    "declared at" is the ENVIRONMENT DIVISION holding every SELECT
    clause ([ctx.select_env_loc]). *)
let refuse_cbl84_select ctx at name decl =
  refuse_case_mismatch at name decl
    (cbl84_decl_at at.filename ctx.select_env_loc)

(** CBL-84 for a use of a SCRIPT-PARAMETERS binder spelled
    case-differently than its declaration (lane 69 r2, controller
    ruling: SCRIPT-PARAMETERS names are user-defined names). The
    section records each binder's declaration span. *)
let refuse_cbl84_script_param ctx at name decl =
  match script_param_decl ctx name with
  | Some (_, dloc) ->
      refuse_case_mismatch at name decl (cbl84_decl_at at.filename dloc)
  | None -> ()

(** Lane 69 r7 (controller ruling 2026-11-12, shrink the seam): the
    MAP-OF key/value definition-site span for the post-splice scope
    check — the binder's own token span when the parser recorded one
    (keyed by physical identity of the binder string, like the USING
    clause), otherwise the installing statement's span. This is
    exactly the rendering the reference checks use for these
    binders. *)
let cbl84_map_binder_span ctx fallback name =
  match
    List.find_opt
      (fun (op, _) ->
        match op with
        | Cabol_common.Ast.OpIdentifier s -> s == name
        | _ -> false)
      ctx.read_operand_spans
  with
  | Some (_, loc) -> loc
  | None -> fallback

(** Lane 69 r8 (controller ruling 2026-11-12, review r7 B1-B5):
    per-use, per-binding post-splice check for CBL-84. The walk
    tracks the binders dominating each position of the final spliced
    CPS — including paragraph splicing, pasted and shared PERFORM
    capture, and loop exit retention — and every scope binding
    carries the identity of its own installation (rule 2).

    Rules (each use is independent; spellings never group uses):

    1. Per use, not per spelling: every unresolved read or write
       emission carries its own operand span (the source operand
       token, also through shared-PERFORM capture arguments and
       INSPECT/STRING/UNSTRING operands) and its own lowering
       sequence number. A walk occurrence resolves to the emission
       at its own operand span (else the smallest same-spelling
       operand inside its span, else the call-site argument's
       body-operand span); generated code with no emission keeps the
       legacy path.
    2. Per binding, not per spelling: a scope entry links to the
       installation whose installing statement is the binder's own
       structural site — never the first installation of the
       spelling anywhere. Otherwise the walk's scope (authoritative
       for dominance) selects among same-spelling installations by
       containment of the anchor — the use for direct occurrences,
       the call site for shared call-site arguments (a pasted body
       lives in another paragraph, so the binder's statement never
       contains the use itself): the innermost containing
       installation wins, disjoint sites (another paragraph,
       another arm) never match. With no containing installation, a
       unique same-spelling record still identifies a scope
       binder's installation (nothing else to name); with several,
       the use keeps the legacy path instead of naming the wrong
       binding. A use with no case-differing scope binder resolves
       only against an installation containing its call site
       (genuinely dominating the call); without dominance it keeps
       the legacy path too.
    3. Each use is checked against the bindings in scope at that use:
       CBL-84 when no exact binding/denotation exists and a binding
       differing only by case is in scope; the innermost such
       binding is named, at its own installation site. Different
       uses of one spelling are independent.
    4. First error: the case-mismatch use with the smallest own
       sequence number wins (exact uses never contribute: bound or
       exactly-denoted occurrences never become candidates). Ties
       (duplicate spliced copies share every span) fall back to the
       binder's installation sequence, then the use position, then
       the spelling — a total order.
    5. SEARCH VARYING: the reference is compiled away (the unrolling
       binds the stepped names to literals), so the lowering records
       it ([Utils.cbl84_record_searchref]) and the walk evaluates it
       against the scope at its anchor — the SEARCH statement span
       (inline, pasted, exit-retained) or a shared call-site span
       planted by [build_call] (shared route). A case-differing
       live binder refuses at the VARYING operand, naming the
       binder's own installation site. Inside a shared-function body
       the scope is not source scope, so anchored evaluations run
       only outside one; call-site copies cover shared callees. The
       declaration-side checks (UNIQUE-denotation CBL-84, CBL-83 on
       INDEXED BY tables) run first at lowering and keep precedence.
    6. The R_unknown-only filter stays (declared WS/LINKAGE names
       belong to the static checks), as do the introduction rule
       (recorded VARYING / MAP / MATCHING introductions are not
       references; SEARCH stepped bindings are skipped the same way
       so only rule 5 fires for them) and the static checks of
       rounds 1-3. Lane 69 r18 (a) carves one exception: a case-only
       WS read the declaration-side check exempted for an
       exact-spelled VARYING counter takes the unbound path below —
       the lowering binds the WS item, never the counter, so only
       this scope can settle it.

    Exact programs are untouched: they contribute no free variable,
    no undeclared write under a case-differing binder, and no
    unanchored SEARCH reference, so the walk never fires and the CPS
    is byte-identical. No-op off the Cardano target and when the
    lowering installed no flow-local binder at all. *)
let exact_counter_visible _ctx name =
  if Utils.cbl84_in_prepass_phase () then
    (* Lane 69 r17 (review r15 B3): walk-order visibility plus the
       cross-paragraph flow (a straight-line caller after its PERFORM,
       a paragraph performed from inside the loop). Anything else
       refuses here with today's diagnostic. *)
    Utils.cbl84_prepass_varying_mem name
    || Utils.cbl84_census_may_carry name
  else
    (* Lane 69 r17 (review r15 B3): the lowering-time check sees the
       procedure-wide pre-pass census as well as the introductions
       lowered so far — a use in a paragraph lowered before its loop
       (a performed paragraph textually above the loop) still
       resolves; the post-splice scope check keeps deciding
       reachability against the lowered term.
       Lane 69 r18 (a): hoisted above the flow check (was beside
       [check_cbl77_bare]); the flow check's exempt-WS branch calls
       it, and OCaml needs the definition first. *)
    Utils.cbl84_prepass_varying_mem name
    || Utils.cbl84_any_counter_intro_mem name

let check_cbl84_flow_scope ctx body =
  if not ctx.cbl57_active then ()
  else
    let installs = !Utils.cbl84_flow_installs in
    if installs = [] then ()
    else begin
      let uses = !Utils.cbl84_unbound_uses in
      let writes = !Utils.cbl84_unbound_writes in
      let callargs = !Utils.cbl84_callarg_uses in
      let searchrefs = !Utils.cbl84_search_refs in
      (* Lane 86 r32 (review r30 B4): index the record tables by
         lowering sequence number. Every entry carries a globally
         unique sequence ([find_*] below scanned the whole list per
         occurrence — quadratic on big programs). Unique keys make
         the hash lookup exactly the old first match. *)
      let index_by_q proj tbl =
        let h = Hashtbl.create (max 16 (List.length tbl)) in
        List.iter (fun e -> Hashtbl.add h (proj e) e) tbl;
        h
      in
      let install_by_q = index_by_q (fun (_, _, _, qq) -> qq) installs in
      let use_by_q = index_by_q (fun (_, _, _, qq) -> qq) uses in
      let callarg_by_q =
        index_by_q (fun (_, _, _, _, _, _, qq) -> qq) callargs
      in
      let write_by_q = index_by_q (fun (_, _, _, qq) -> qq) writes in
      (* Structural equality on source spans (names aside): two
         wrappers around one statement share every field. *)
      let loc_equal (a : loc) (b : loc) =
        a.filename = b.filename
        && a.line_start = b.line_start
        && a.col_start = b.col_start
        && a.line_end = b.line_end
        && a.col_end = b.col_end
      in
      (* Lane 69 r10 (R9-B3): span containment is gone — untagged
         writes are matched by occurrence tag, never by containment.
         ([within_stmt] deleted with the writes-table fallback.) *)
      (* Lane 69 r9, rule 1: record lookup by occurrence identity.
         Every table entry carries its lowering sequence number,
         globally unique across all five tables; binder and
         occurrence nodes in the final term carry those sequences
         ([Utils.cbl84_tag_binder]/[cbl84_tag_occ], propagated
         through rebuilt spines by the [cbl84_carry_*] calls at each
         copy site). No spelling or span search anywhere below. *)
      let find_install q = Hashtbl.find_opt install_by_q q in
      let find_use q = Hashtbl.find_opt use_by_q q in
      let find_callarg q = Hashtbl.find_opt callarg_by_q q in
      let find_write q = Hashtbl.find_opt write_by_q q in
      (* Lane 69 r9, rule 2: a missing identity never refuses — it
         is counted here for the report. *)
      let gap kind at detail = Utils.cbl84_record_gap kind at detail in
      (* Lane 69 r9, rule 1: deleted [resolve_install] — no
         containment search, no unique-same-spelling fallback. The
         scope binder's installation comes only from its node tag. *)
      (* Lane 69 r9, rule 1: deleted [use_emission],
         [callarg_for] and [write_emission] — no spelling-and-span
         occurrence search, no spliced-copy fallback. Occurrences
         link to records only through node tags; writes through
         their operand span below. *)
      (* Lane 69 r9, rule 3: the innermost scope binding denoting
         this use case-insensitively (exact or case-differing).
         Scope entries are (name, installation-identity option,
         real-binder flag): the walk pushes every binder and
         resolves only through the identities the lowering
         stamped. The flag is true for binders the body really
         binds (plain TLet writes, continuation parameters) and
         false for sharing conduits (the budgeted-sharing
         lambda's parameters, which smuggle the caller's value);
         only the deferred call-site check reads it. *)
      (* Lane 69 r13 (review r12 B1): the innermost scope binding
         denoting [x], looking past untagged sharing conduits. A
         conduit (real=false, installed by a budgeted-sharing lambda
         for the caller's value) never denotes an occurrence: the
         value read there is the caller's, which the next same-named
         real binder in this scope binds (call-site arguments are
         evaluated under the outer scope). A tagged conduit keeps
         today's meaning (its installation identity is real). When
         nothing denoting lies beyond, keep the conduit so the
         caller still gaps instead of going silent. *)
      let innermost_denoting scope x =
        let is_dead (_, i, _) =
          match i with
          | Some q -> Utils.cbl84_binder_is_dead q
          | None -> false
        in
        let rec skip = function
          | [] -> None
          | ((n, i, real) as e) :: rest ->
              if not (same_ident n x) then skip rest
              else if is_dead e then (
                match skip rest with None -> Some e | some -> some)
              else if real then Some e
              else (
                match i with
                | Some _ -> Some e
                | None -> (
                    match skip rest with None -> Some e | some -> some))
        in
        skip scope
      in
      (* Lane 69 r9, rules 1-4: one candidate per free occurrence —
         no grouping by spelling. The occurrence links to its record
         only through its node tag (a use, LENGTH OF alias or shared
         call-site argument identity); writes link through their
         operand span below. The binding site comes only from the
         scope binder's own installation identity. Returns [true]
         when the call-site scope settled the occurrence (exact
         binder, declared name, gap or candidate) and [false] when no
         binder dominates it there — a shared call-site argument then
         falls through to its body occurrence's own scope (rule
         FIX-4). *)
      let free_cands = ref [] in
      (* Duplicate pasted bodies share every span, so one body
         occurrence reached through several call-site arguments
         yields the same candidate twice; the first-error order
         below needs each only once. *)
      let add_cand ((s, q, n, o, b, d) as cand) =
        let same (s', q', n', o', b', d') =
          s = s' && q = q' && n = n' && loc_equal o o' && b = b'
          && loc_equal d d'
        in
        if not (List.exists same !free_cands) then
          free_cands := cand :: !free_cands
      in
      (* Lane 69 r11 (review r10 ruling 5): plumbing without a parser
         occurrence id never decides a verdict for a user name. A
         plumbing occurrence or installation sequence is a coverage
         gap, never a candidate — no matter what the scope holds. *)
      let plumbed_occ occ_seq name op =
        if Utils.cbl84_is_plumbing_seq occ_seq then (
          gap "plumbing" op
            (Printf.sprintf "%s occurrence %d" name occ_seq);
          true)
        else false
      in
      let plumbed_inst name op iseq =
        if Utils.cbl84_is_plumbing_seq iseq then (
          gap "plumbing" op
            (Printf.sprintf "%s install %d" name iseq);
          true)
        else false
      in
      (* Lane 69 r20 (controller decision, rule 1): no liveness
         tracking. A case-only reference refuses wherever the flow
         check sees it, independent of whether the value is later
         used, dead, or optimized away — the r19 per-visit dead
         flags are gone. Exact spellings never become candidates
         (rule 2), so no liveness test is needed for them either:
         the lowering proceeds exactly as on main. *)
      (* Lane 69 r21 (review r20 B1 (a)): the no-binder fallback
         consults every case-variant declaration or binder anywhere
         in the program — WS/LINKAGE items (including REDEFINES
         aliases the resolver matches only exactly), loop counters
         and implicit locals introduced elsewhere, MATCHING arm binds
         and SEARCH stepped names (all recorded as flow-local
         installs). Exact spellings never match ([n <> name]), so
         exact-spelled uses lower as on main (rule 2) — only a
         case-differing binder becomes a candidate (rule 1).
         Declarations carry no installation (q = 0) and lose ordering
         ties against real installs. Plumbing installs never decide:
         an install the lowering never tagged with a user occurrence
         is a coverage gap, like the scope-binder rule. Shared by
         the no-binder arm below and the orphan-occurrence sweep
         (unperformed paragraphs). *)
      let anywhere_fallback ~first_wins occ_seq name op =
        let decl_hit =
          match cbl77_data_named ctx.cbl77_decls name with
          | [ d ] when d.c77_spelling <> name ->
              add_cand
                (occ_seq, 0, name, op, d.c77_spelling, d.c77_loc);
              true
          | _ -> false
        in
        (* Lane 69 r21 (q1-loop-then-stmt-move, y01): competing
           introductions keep first-writer-wins — an in-flow write
           sees only installs established before it (installation
           sequence below the occurrence's own), so a later write in
           another case is not yet a declaration when the earlier
           write lowers. Reads (and the orphan sweep) consult every
           program-wide binder: a read nothing reaching declares but
           a case-variant binder anywhere denotes is a case-only
           reference no matter which lowered first (R20-B1(a)). An
           unperformed paragraph never executes in flow, so the
           sweep counts every program-wide install. *)
        let wide =
          List.filter
            (fun (n, _, _, q) ->
              same_ident n name && n <> name
              && ((not first_wins) || q < occ_seq))
            installs
        in
        let live, plumbing =
          List.partition
            (fun (_, _, _, q) ->
              not (Utils.cbl84_is_plumbing_seq q))
            wide
        in
        (match live with
        | [] -> ()
        | _ ->
            List.iter
              (fun (b, def, _, q) ->
                add_cand (occ_seq, q, name, op, b, def))
              live);
        (match live, plumbing with
        | [], (_, _, _, q) :: _ ->
            gap "install" op
              (Printf.sprintf "%s install (program-wide) %d" name q)
        | _ -> ());
        decl_hit || live <> []
      in
      let consider ~is_write ~first_wins occ_seq name op scope =
        (* Lane 69 r13: the innermost case-insensitive match wins
           (COBOL binding is case-insensitive — a nearer
           same-spelled-differing binder shadows an outer exact
           one). Settle silently only when the innermost match is
           exact; a nearer differing binder falls through to the
           refusal below (the mixed-case rule), instead of an outer
           stale exact silently shadowing it. *)
        let innermost_ci =
          List.find_opt (fun (n, _, _) -> same_ident n name) scope
        in
        (match innermost_ci with
        | Some (n, _, _) when n = name -> true
        | _ -> false)
        || plumbed_occ occ_seq name op
        || (match
              (* Lane 69 r18 (a): a case-only WS read the
                 declaration-side check exempted for an exact-spelled
                 VARYING counter takes the unbound path — the
                 lowering binds the WS item, never the counter, so
                 only the scope deciding below can settle it. Writes
                 keep today's silent path (a write installs its own
                 binding). Lane 69 r20: the exemption carries its
                 chain along ([`ExemptWS]) so the no-binder arm below
                 can name the declaration (rule 1); a read nothing
                 declares stays [`Unknown]. *)
              (match resolve_bare_decl ctx name with
              | R_ws chain
                when
                  (not is_write)
                  && (match List.rev chain with
                      | last :: _ -> last.Cabol_common.Ast.name <> name
                      | [] -> false)
                  && exact_counter_visible ctx name ->
                  `ExemptWS
              | R_unknown -> `Unknown
              | _ -> `Settled)
            with
          | `Settled -> true
          | ((`ExemptWS | `Unknown) as kind) -> (
              match innermost_denoting scope name with
              | None when not (
                  (* Lane 69 r21 (exact-COBINDER-EXACT, O2/O3
                     duplicates): the optimizer can splice a copy of
                     a bound read outside its binder's scope (or drop
                     the binder from the walked scope); the
                     scope-miss below must not blame a
                     case-differing binder when the name is provided
                     exactly elsewhere.
                     Lane 69 r21 (c47-two-map-loops-mixed):
                     existence is not enough — a scope-missed exact
                     read settles only when the flow-latest
                     same-ident binder is exact (mirroring the r13
                     innermost-wins rule for scope: a nearer
                     case-differing binder shadows an outer exact
                     one). A post-loop `MOVE KK` with a later `kk`
                     loop falls through to the case-only search
                     (rule 1); the MATCHING `k` read with the arm
                     bind later than the MAP `K` intro settles
                     (rule 2).
                     Lane 69 r21 (MATCH-HALT-WRITE): an occurrence
                     the lowering recorded an installation for (a
                     binder establishment: the write-emission
                     sequence links to its install through
                     [install_of_write_seq]) stands when no
                     earlier-established same-ident binder differs
                     from it — first-established wins, so a later
                     implicit local never retro-blames the
                     establishment it follows (the MATCHING arm
                     over a later `MOVE ... TO qq` stays silent;
                     the later write is the case-only reference).
                     Reads establish nothing and consult every
                     program-wide install (latest decides).
                     A same-spelled MAP-OF binder introduction
                     backstops only when no flow install speaks
                     (MAP binders also record flow installs); a
                     same-spelled static declaration settles last. *)
                  (match Utils.cbl84_install_of_write_seq occ_seq with
                  | Some own_q
                    when not (Utils.cbl84_is_plumbing_seq own_q) -> (
                      match
                        List.find_opt
                          (fun (_, _, _, q) -> q = own_q)
                          installs
                      with
                      | Some (n, def, _, _)
                        when n = name && def <> op ->
                          (* Binder-style establishment (a MATCHING
                             arm, MAP/SELECT binder: its install
                             carries the binder span, not the
                             operand span): the introduction stands
                             — a later implicit local never
                             retro-blames it, and an earlier
                             case-variant binder is shadowed, not
                             referenced (r20 parity: unvisited
                             introductions were silent). *)
                          true
                      | _ ->
                          (* No binder-style own install (a plain
                             write carries its own operand span and
                             is already excluded below): fall
                             through to the recency rule. *)
                          false)
                  | _ -> (
                      match
                        List.filter
                          (fun (n, def, _, q) ->
                            same_ident n name && def <> op
                            && not (Utils.cbl84_is_plumbing_seq q)
                            && ((not first_wins) || q < occ_seq))
                          installs
                      with
                      | _ :: _ as same -> (
                          match List.rev same with
                          | (n, _, _, _) :: _ when n = name -> true
                          | _ -> false)
                      | [] -> (
                          match
                            Utils.cbl84_map_binder_intro_seq name
                          with
                          | Some (b, q, _)
                            when b = name
                                 && not (Utils.cbl84_is_plumbing_seq q)
                                 && ((not first_wins) || q < occ_seq) ->
                              true
                          | _ -> (
                              match
                                cbl77_data_named ctx.cbl77_decls name
                              with
                              | ds
                                when List.exists
                                       (fun (d : cbl77_decl) ->
                                         d.c77_spelling = name)
                                       ds ->
                                  true
                              | _ -> false))))) -> (
                  (* Lane 69 r20 (controller decision, rules 1-2):
                     exact spellings never become candidates — the
                     r18 out-of-flow exact-counter arm is gone. The
                     lowering proceeds exactly as on main: main's
                     value where main compiles, main's free variable
                     where main crashes (the backend reports the
                     latter located, rule 3).
                     Case-only references still refuse: on the
                     exempted path the WS declaration the exemption
                     deferred (the lowering binds the WS item, lane
                     34 F1), otherwise a case-only MAP-OF binder
                     introduction (the MAP loop drops its binders at
                     END-PERFORM, so a post-loop read never denotes
                     them in scope). The unknown path never names a
                     declaration — nothing declares the name in any
                     letter case there. *)
                  let map_fallback () =
                    match Utils.cbl84_map_binder_intro_seq name with
                    | Some (b, q, def)
                      when b <> name && ((not first_wins) || q < occ_seq)
                      ->
                        add_cand (occ_seq, q, name, op, b, def);
                        true
                    | _ -> false
                  in
                  (* Lane 69 r21 (review r20 B1 (b)): case-only WRITES
                     refuse too — a write nothing denotes in scope is
                     checked against the same program-wide binders as
                     a read. *)
                  (match kind with
                  | `ExemptWS -> (
                      match
                        cbl77_data_named ctx.cbl77_decls name
                      with
                      | [ d ] when d.c77_spelling <> name ->
                          (* Declarations carry no installation:
                             lose ordering ties against real
                             installs. *)
                          add_cand
                            ( occ_seq,
                              0,
                              name,
                              op,
                              d.c77_spelling,
                              d.c77_loc );
                          true
                      | _ ->
                          if map_fallback () then true
                          else anywhere_fallback ~first_wins occ_seq name op)
                  | `Unknown ->
                      if map_fallback () then true
                      else anywhere_fallback ~first_wins occ_seq name op))
              | None -> true
              | Some (b, inst_opt, _) -> (
                  match inst_opt with
                  | None ->
                      gap "binder" op
                        (Printf.sprintf "%s under untagged %s" name b);
                      true
                  | Some iseq ->
                      if plumbed_inst name op iseq then true
                      else (
                        match find_install iseq with
                        | None ->
                            gap "install" op
                              (Printf.sprintf "%s install %d" name iseq);
                            true
                        | Some (_, def, _, _) ->
                            (* Lane 69 r20 (controller decision, rule
                               2): an exact-spelled binder denoting
                               the use settles it — never a
                               candidate. Only a case-differing
                               binder refuses (rule 1). *)
                            if b = name then true
                            else (
                              add_cand
                                (occ_seq, iseq, name, op, b, def);
                              true))))
          | _ -> true)
      in
      (* Lane 69 r11 (review r10 ruling 4) FIX-1/FIX-4: scopes at
         every tagged leaf, keyed by occurrence identity. A shared
         call-site argument is evaluated in its body occurrence's own
         scope (found here by the body sequence the copy site
         carried) when the call-site scope settles nothing. Every
         scope is kept per occurrence, in walk order — never
         overwritten — and the deferred check reads the first
         recorded scope for its specific occurrence, so the verdict
         is deterministic even when a shared leaf is reached twice. *)
      let occ_scopes : (int, (string * int option * bool) list list) Hashtbl.t
          =
        Hashtbl.create 64
      in
      (* Lane 69 r21 (review r20 B1 (a), c53 class): visited write
         emission sequences. Uses and call-site arguments are tracked
         in [occ_scopes] above; writes are checked without recording
         their scope, so their visits are tracked here — a recorded
         write whose sequence was never visited belongs to code the
         final term dropped (an unperformed paragraph), and joins
         the candidate order with an empty scope below. *)
      let seen_writes : (int, unit) Hashtbl.t = Hashtbl.create 16 in
      (* Lane 69 r11 (review r10 B1): SEARCH sequences evaluated at
         anchor tags during this walk, and every source span the walk
         visits. A recorded user SEARCH reference whose anchor span
         occurs in the final term but was never evaluated lost its
         tag in plumbing — a coverage gap, never a silent miss. *)
      let evaluated_search = ref [] in
      let visited_spans = ref [] in
      let deferred = ref [] in
      (* Lane 69 r9 FIX-4: the innermost scope binding denoting this
         use case-insensitively but NOT exactly. At a shared body
         occurrence the scope carries the sharing lambda's parameters
         — exact-name conduits the lowering created for the body's own
         free names (a real exact binder would have kept the read
         from the USE table, so no argument would exist). Those
         conduits never denote the occurrence; the nearest
         case-differing binder does. *)
      let innermost_case_diff scope x =
        List.find_opt (fun (n, _, _) -> same_ident n x && n <> x) scope
      in
      (* Lane 69 r11: whether a lowering sequence is a SEARCH
         record sequence (anchor tags only — occurrence tags are
         uses, arguments and writes). *)
      let searchref_by_q =
        let h = Hashtbl.create (max 16 (List.length searchrefs)) in
        List.iter (fun (_, _, _, qq, _) -> Hashtbl.add h qq ()) searchrefs;
        h
      in
      let is_search_seq q = Hashtbl.mem searchref_by_q q in
      (* Lane 69 r13 (review r12 B1): post-loop reaching
         installations. The lowering records, per loop, the
         (name, installation-seq) pairs its body establishes for
         its mutated accumulators — keyed by the loop-application
         node and by the loop-exit (then-arm) node. The
         straight-line scope past the loop no longer sees the
         body's binders, so the walk pushes the recorded pairs for
         the code that runs after the loop (the deterministic
         reaching-installation rule).
         A pushed installation shadows what the loop overwrote: it
         goes innermost, and outer entries of the same
         case-insensitive name are dropped (on the definite path
         the loop's established value is what reaches — never a
         write the loop overwrote; on a zero-trip path the pushed
         value is still the deterministic textually-last choice).
         The just-bound entry ([keep], the value's own result
         binder, which executes after the value's loops) stays on
         top: it is strictly newer than the pushed pairs. Binders
         established later (in the rest itself, including a nested
         loop that re-establishes the name) prepend later and win
         as usual. Diagnostic-only: never codegen. *)
      (* Post-loop reaching installations and tail-spine
         post-state live in [Utils] ([cbl84_push_installs],
         [cbl84_tail_loop_exits]) so the body-occurrence collector
         evaluates every scope identically. Diagnostic-only. *)
      let push_loop_exits = Utils.cbl84_push_installs in
      let tail_loop_exits = Utils.cbl84_tail_loop_exits in
      let rec walk scope cur term =
        (* Lane 69 r11 (review r10 B1): evaluate exactly the SEARCH
           records tagged on this node, with the incoming scope —
           selection by lowered occurrence identity, never by
           anchor-span matching. *)
        eval_search_anchors scope term;
        (match term with
        | TLocated (loc, t) ->
            visited_spans := loc :: !visited_spans;
            walk scope (Some loc) t
        | TValue _ | TError _ -> ()
        | (TVar x as node) -> (
            match Utils.cbl84_occ_tagged node with
            | [] ->
                if List.exists (fun (n, _, _) -> n = x) scope then ()
                else
                  (* An untagged free reference the lowering never
                     recorded is a coverage gap (rule 2), never a
                     refusal. Generated plumbing reads are bound. *)
                  (match resolve_bare_decl ctx x with
                  | R_unknown ->
                      gap "use"
                        (match cur with
                        | Some l -> l
                        | None -> dummy_loc)
                        x
                  | _ -> ())
            | qs ->
                (* A tagged occurrence: every identity is a use or
                   argument emission the lowering recorded for this
                   exact occurrence (plain reads, LENGTH OF alias
                   readers, shared call-site arguments). Pasted
                   bodies share the leaf, so every paste carries the
                   identity with no copy step. The scope at each
                   identity is indexed so a shared call-site
                   argument the call-site scope cannot settle falls
                   through to its body occurrence's own scope.
                   SEARCH anchor tags are evaluated at node entry
                   above, never here. *)
                List.iter
                  (fun q ->
                    if is_search_seq q then ()
                    else (
                      (match Hashtbl.find_opt occ_scopes q with
                      | None -> Hashtbl.replace occ_scopes q [ scope ]
                      | Some scopes ->
                          Hashtbl.replace occ_scopes q
                            (scopes @ [ scope ]));
                      match find_use q with
                      | Some (name, op, _, _) ->
                          (* Lane 69 r20 (controller decision, rule
                             1): every tagged read joins the
                             candidate order, independent of later
                             use — [consider] itself never refuses an
                             exact spelling (rule 2). *)
                          ignore
                            (consider ~is_write:false ~first_wins:false q
                               name op scope)
                      | None -> (
                          match find_callarg q with
                          | Some
                              ( name,
                                body_op,
                                body_stmt,
                                _,
                                pname,
                                body_seq,
                                _ ) ->
                              (* Lane 69 r10 (R9-B2): a call-site
                                 argument copy carries the body
                                 occurrence's identity and is never
                                 settled against the caller scope —
                                 always deferred to the body's own
                                 scope plus the caller scope captured
                                 here. [pname] is the planter
                                 paragraph whose call planted this
                                 copy (its transitive body holds the
                                 occurrence); [body_stmt] is the body
                                 statement the occurrence belongs to. *)
                              deferred :=
                                ( name,
                                  body_seq,
                                  body_op,
                                  body_stmt,
                                  scope,
                                  pname )
                                :: !deferred
                          | None ->
                              gap "occurrence"
                                (match cur with
                                | Some l -> l
                                | None -> dummy_loc)
                                (Printf.sprintf "%s seq %d" x q))))
                  qs)
        | (TLet (x, e, rest) as node) ->
            (* Lane 69 r13 (review r12 B1): a loop application runs
               its kernel before the rest continues, but the
               kernel's exit arm is visited before the body arm
               writes — so the kernel is visited with the loop's
               post-state pushed (the exit arm reads the post-loop
               value). Shape and table are the same rebuild-proof
               variable-keyed lookup the rest-push below uses; a
               plain TLet never matches (its rest does not invoke
               its own binder). The kernel body's own binders
               prepend inside and shadow the pushed pairs as usual;
               the loop arguments (visited separately, unpushed)
               keep their pre-loop scope. *)
            let value_scope =
              let stripped_rest =
                match rest with
                | TLocated (_, t) -> t
                | _ -> rest
              in
              match stripped_rest with
              | TApp (f, _) -> (
                  let stripped_f =
                    match f with
                    | TLocated (_, t) -> t
                    | _ -> f
                  in
                  match stripped_f with
                  | TVar lv when lv = x -> (
                      (* Lane 69 r15 (review r14 B1b): refresh the TIMES
                         loop's post-state from the term as lowered
                         before the kernel is visited — the builder
                         scans the body before pasted callees are
                         spliced in, so a body that is (or ends in) a
                         call records nothing without this. No-ops
                         for other loops. *)
                      Utils.cbl84_refresh_times_loop
                        (fun n ->
                          match innermost_denoting scope n with
                          | Some (_, Some q, _) -> Some q
                          | _ -> None)
                        e lv;
                      match Utils.cbl84_loop_exit_var_of lv with
                      | [] -> scope
                      | pairs -> Utils.cbl84_push_installs scope pairs)
                  | _ -> scope)
              | _ -> scope
            in
            walk value_scope cur e;
            let inst =
              match
                List.find_opt
                  (fun (n, _) -> same_ident n x)
                  (Utils.cbl84_binder_tagged node)
              with
              | Some (_, q) -> Some q
              | None -> None
            in
            (* Lane 69 r10 (R9-B3): a plain-write TLet carries its
               own unbound-write emission as an occurrence tag. The
               write is checked against the scope outside the binder
               it installs — identity rederived from the tag, never
               by spelling, span or containment. A recorded
               introduction (or any binder without a write tag) is
               not a reference and is never self-considered. *)
            List.iter
              (fun wq ->
                (* Lane 69 r11: SEARCH anchor tags are evaluated at
                   node entry above — a searchref sequence here is
                   never a write emission. *)
                if is_search_seq wq then ()
                else (
                  (* Lane 69 r21: this write emission is visited (see
                     [seen_writes]). *)
                  Hashtbl.replace seen_writes wq ();
                  match Hashtbl.find_opt write_by_q wq with
                  | Some (name, op, _, _) ->
                      ignore
                        (consider ~is_write:true ~first_wins:true wq name
                           op scope)
                  | None ->
                      gap "write-emission"
                        (match cur with
                        | Some l -> l
                        | None -> dummy_loc)
                        (Printf.sprintf "%s seq %d" x wq)))
              (Utils.cbl84_occ_tagged node);
            (* A plain TLet binds the body for real (real-binder
               flag true), tagged or not — e.g. a generated
               introduction with no source occurrence still denotes
               the body's own binding. Lane 69 r13: a loop at the
               value's tail establishes the post-loop reaching
               installations for the rest; the value's own binder
               stays newest on top. *)
            walk
              (push_loop_exits ~keep:(x, inst, true) scope
                 (tail_loop_exits e))
              cur rest
        | (TLetCont (_, params, b, rest) as node) ->
            let tags = Utils.cbl84_binder_tagged node in
            (* Lane 69 r17 (review r15 B2): a loop-exit join's
               accumulator parameters carry no binder tag (the join is
               built before the body's installs are known), so an
               untagged real binder shadows the reaching install and
               the use gaps instead of refusing — on the pasted route
               the free variable even survives to BE-CPS-WF. Fill
               untagged parameters from the loop post-state dominating
               after the argument (the join's own exit values, which
               the transfer passes): established names resolve to the
               body's installs, unestablished ones to the reaching
               pre-loop install the B1 refresh records. Tagged
               parameters and joins with no recorded post-state keep
               today's meaning.
               The join's body is visited before its argument, so a
               builder that recorded nothing (e.g. a write dropped as
               unreachable after a live EXIT) would leave the lazy
               refresh too late for the body: establish the reach-only
               post-state eagerly here, from the pre-loop scope, before
               the body is walked. Order-free (a pure table update from
               the current scope) and idempotent (settled names are
               never missing). *)
            Utils.cbl84_eager_refresh_loop
              (fun n ->
                match innermost_denoting scope n with
                | Some (_, Some q, _) -> Some q
                | _ -> None)
              rest;
            let tails = tail_loop_exits rest in
            let params' =
              List.map
                (fun p ->
                  ( p,
                    (match List.assoc_opt p tags with
                    | Some q -> Some q
                    | None -> (
                        match
                          List.find_opt
                            (fun (n, _) -> same_ident n p)
                            tails
                        with
                        | Some (_, q) -> Some q
                        | None -> None)),
                    (* Continuation parameters are body-internal
                       binders, not caller-smuggled conduits. *)
                    true ))
                params
            in
            (* Lane 69 r13: a loop at the argument's tail establishes
               the post-loop reaching installations for the body
               (the argument runs first); parameters bind on top. *)
            walk (params' @ push_loop_exits scope tails) cur b;
            walk scope cur rest
        | TApp (TValue (VBuiltin "lambda"), args) -> (
            (* A lambda abstraction binds every parameter (last
               argument is the body); the single-parameter shape is
               the common case, but budgeted sharing passes several
               same-name binders. Without them in scope the body
               reads look free. Binder leaves the lowering tagged
               carry their installation identity (rule 1). *)
            match List.rev args with
            | b :: rev_params ->
                let scope' =
                  List.fold_left
                    (fun sc arg ->
                      match arg with
                      | (TVar p as leaf) ->
                          let inst =
                            match
                              List.find_opt
                                (fun (n, _) -> same_ident n p)
                                (Utils.cbl84_binder_tagged leaf)
                            with
                            | Some (_, q) -> Some q
                            | None -> None
                          in
                          (* Sharing-lambda parameters are conduits for
                             the caller's values, never the body's
                             own bindings (real-binder flag false) —
                             the deferred call-site check looks past
                             them to the body's own binders. *)
                          (p, inst, false) :: sc
                      | _ -> sc)
                    scope rev_params
                in
                walk scope' cur b;
                List.iter
                  (function
                    | TVar _ -> ()
                    | a -> walk scope cur a)
                  rev_params
            | [] -> ())
        | TApp (f, args) ->
            walk scope cur f;
            List.iter (walk scope cur) args
        | TContApp (_, args) -> List.iter (walk scope cur) args
        | TPrimApp (_, args, _) -> List.iter (walk scope cur) args
        | (TIf (c, t, e) as node) ->
            walk scope cur c;
            (* Lane 69 r13: a loop-exit then-arm (the loop's exit
               transfer) establishes the post-loop reaching
               installations for the exit code. *)
            let exits =
              match t with
              | TLocated (_, t') -> Utils.cbl84_loop_exit_of t'
              | _ -> Utils.cbl84_loop_exit_of t
            in
            (* Lane 69 r13: a literal-untaken arm never executes.
               Lane 69 r21 (review r20 B1 (c), rule 1): rule (1) is
               independent of liveness, so the dead arm is still
               walked for the case-only check — with the incoming
               scope (its loop-exit transfer never fires, so no
               post-state is pushed for it). The taken arm keeps its
               push, as before. *)
            (match Utils.cbl84_dead_arm_of node with
            | Some true ->
                walk scope cur t;
                walk scope cur e
            | Some false ->
                walk (push_loop_exits scope exits) cur t;
                walk scope cur e
            | None ->
                walk (push_loop_exits scope exits) cur t;
                walk scope cur e)
        | TSelect (e, _) -> walk scope cur e
        | TConstr (_, fields) -> List.iter (walk scope cur) fields
        | TCase (s, branches) ->
            walk scope cur s;
            List.iter (walk scope cur) branches
        | THalt t -> walk scope cur t)
      and eval_search_anchors scope node =
        (* Lane 69 r11 (review r10 B1, rule FIX-4): every SEARCH
           VARYING reference is evaluated in the scope at its own
           anchor — the callee's own scope (inner binders first) as
           lowered in the shared function, then the captured caller
           binders — never by re-anchoring at the PERFORM. The
           records are selected by the anchor tags the lowering set
           on this node — occurrence identity only, never
           anchor-span matching across COPY expansions. *)
        List.iter
          (fun seq ->
            if not (List.mem seq !evaluated_search) then
              evaluated_search := seq :: !evaluated_search;
            match
              List.find_opt (fun (_, _, _, qq, _) -> qq = seq) searchrefs
            with
            | None -> ()
            | Some (v, op, _, _, occ) -> (
              match occ with
              | None ->
                  (* Generated plumbing without a parser occurrence
                     never decides a verdict for a user name. *)
                  gap "plumbing" op
                    (Printf.sprintf "%s search anchor" v)
              | Some _ ->
                  if Utils.cbl84_is_plumbing_seq seq then
                    gap "plumbing" op
                      (Printf.sprintf "%s search anchor" v)
                  else if
                    (match innermost_denoting scope v with
                    | Some (b, _, _) when b = v -> true
                    | _ -> false)
                  then
                    (* The innermost case-insensitive match is exact:
                       bound. A shadowed or overwritten outer exact
                       never settles (lane 69 r13 B1: never a write
                       that is overwritten on every path; an inner
                       case-differing binder shadows it) — the
                       fall-through below refuses against it. *)
                    ()
                  else
                    match resolve_bare_decl ctx v with
                    | R_unknown -> (
                      match innermost_denoting scope v with
                      | None -> ()
                      | Some (b, inst_opt, _) -> (
                        match inst_opt with
                        | None ->
                            gap "search-binder" op
                              (Printf.sprintf "%s under untagged %s" v b)
                        | Some iseq ->
                            if plumbed_inst v op iseq then ()
                            else (
                              match find_install iseq with
                              | None ->
                                  gap "search-install" op
                                    (Printf.sprintf "%s install %d" v
                                       iseq)
                              | Some (_, def, _, _) ->
                                  free_cands :=
                                    (seq, iseq, v, op, b, def)
                                    :: !free_cands)))
                    | _ -> ()))
          (Utils.cbl84_search_anchor_tagged node)
      in
      walk [] None body;
      (* Lane 69 r11 (review r10 B1): a recorded user SEARCH reference
         whose anchor span occurs in the final term but was never
         evaluated at a tagged anchor lost its tag in plumbing. The
         walk has no scope evidence for it — a coverage gap, never a
         refusal and never silence. Anchors absent from the term
         (unperformed paragraphs) stay silent. *)
      List.iter
        (fun (v, op, anchor, seq, occ) ->
          match occ with
          | None -> ()
          | Some _ ->
              if
                Utils.cbl84_is_plumbing_seq seq
                || List.mem seq !evaluated_search
                || not
                     (List.exists
                        (fun l -> loc_equal anchor l)
                        !visited_spans)
              then ()
              else
                gap "searchref-unlinked" op
                  (Printf.sprintf "%s seq %d" v seq))
        searchrefs;
      (* Lane 69 r10 (R9-B2): shared call-site argument copies are
         never settled against the caller scope — every copy defers
         here carrying the caller scope it was planted in. Each copy
         is checked as its body occurrence: a real exact binder (a
         tagged installation) in the body's own scope means bound —
         never a candidate, even under a case-differing caller
         (sharing conduits — untagged exact entries — stay
         transparent). Otherwise the body's own case-differing
         binder (body USE occurrences only; SEARCH references are
         covered in the callee scope by the anchor check) and then
         the captured caller scope decide. The occurrence is
         reported at its own body operand span carrying its own
         identity; a missing body identity is a coverage gap, never
         a refusal. *)
      (* Lane 69 r13 (review r12 B2): sibling copies that settled
         exactly — the occurrence's name is provided in its true
         scope. A copy the caller scope cannot settle exactly then
         reports against the planter's counter introduction (a real
         reaching installation) rather than the caller's outward
         binder. Computed up front: the entries below are processed
         in one pass. *)
      let exact_seqs =
        List.fold_left
          (fun acc (n, bs, _, _, cs, _) ->
            if List.exists (fun (x, _, _) -> x = n) cs then bs :: acc
            else acc)
          [] !deferred
      in
      List.iter
        (fun (name, body_seq, body_op, body_stmt, caller_scope, pname) ->
          (* Lane 69 r11 (review r10 ruling 5): a plumbing body
             occurrence never decides a verdict. *)
          if plumbed_occ body_seq name body_op then ()
          else
            (* Lane 69 r13 (review r12 B2): the loop statement's own
               occurrence is evaluated outside its introduction on
               the shared route — report the planter's counter
               introduction (its own statement's installation),
               never the caller scope's outward binder. Fires only
               when the occurrence belongs to the introduction's own
               loop statement (statement identity, never spelling or
               containment), so body reads keep today's resolution.
               Lane 69 r15 (review r14 B2): never fires on an
               exact-spelled occurrence (same string as the
               introduction) — an exact spelling is never refused
               as a misspelling of itself; it falls through to the
               existing path below (BASE compiles it). *)
            (* A generated loop's introduction is plumbing, never a
               verdict: fall through to the existing path below
               instead of going silent. *)
            let loop_stmt_hit =
              match Utils.cbl84_loop_counter_intro_of pname name with
              | None -> None
              | Some q
                when not (Utils.cbl84_is_plumbing_seq q) -> (
                  match find_install q with
                  | Some (iname, def, stmt, _)
                    when stmt = body_stmt && iname <> name ->
                      Some (q, iname, def)
                  | _ -> None)
              | _ -> None
            in
            match loop_stmt_hit with
            | Some (q, iname, def) ->
                add_cand (body_seq, q, name, body_op, iname, def)
            | None ->
            let bscope_opt =
              match Hashtbl.find_opt occ_scopes body_seq with
              | None -> None
              | Some [] -> None
              | Some (bscope :: _) -> Some bscope
            in

            (* Lane 69 r10 FIX-C (idx_search_varying.shared b0,
               CALLED-* refusal pins): an exact REAL binder in the
               body scope settles the occurrence — tagged or not —
               matching the direct walk ([consider] settles on any
               exact scope entry). The tagged-only gate it replaces
               looked past a real binder to a case-differing SEARCH
               VARYING stepper, manufacturing a refusal for a
               program the base compiler accepts. Sharing conduits
               (real-binder flag false) stay transparent: the look-past
               to the body's own case-differing binder — the CALLED-*
               refusal pins — is preserved, and an occurrence with no
               body binder at all still falls through to the caller
               scope below; R9-B2's plant refusal is unaffected (it
               carries no deferred entry).
               Lane 69 r13 (review r12 B2): conduits never settle,
               tagged or not — a sharing conduit smuggles one call
               path's value while another path binds the same spelling
               differently (a copybook read bound by P's lowercase
               counter on one path and R's uppercase counter on the
               other); settling at the shared body would silence the
               differing path's refusal. Only real binders settle. A
               loop condition's reference binds to the loop's own
               counter introduction through the pre-settle
               loop-statement rule above, never outward to the caller. *)
            let body_settled =
              match bscope_opt with
              | None -> false
              | Some bscope ->
                  List.exists (fun (n, _, real) -> n = name && real) bscope
            in
            if body_settled then ()
            else
              match find_use body_seq with
              | Some _ -> (
                  (* Lane 69 r13 (review r12 B2): the planter's own
                     counter introduction is the reaching installation.
                     When this copy's caller scope cannot settle the
                     occurrence exactly, but a sibling copy settled
                     exactly (the name is provided in its true scope),
                     the caller scope's outward binder never reaches
                     the use past the planter's counter — report the
                     counter introduction instead. Exact on both
                     sides, so mixed-case controls still refuse
                     against their own counter. *)
                  let caller_exact =
                    List.exists
                      (fun (n, _, _) -> n = name)
                      caller_scope
                  in
                  let counter_intro =
                    if caller_exact then None
                    else if not (List.mem body_seq exact_seqs) then None
                    else Utils.cbl84_loop_counter_intro_of pname name
                  in
                  (* A generated loop's introduction is plumbing, and a
                     missing installation is a gap in the redirect
                     itself: fall through to the existing path below
                     instead of going silent. *)
                  let redirect =
                    match counter_intro with
                    | Some q
                      when not (Utils.cbl84_is_plumbing_seq q) -> (
                        match find_install q with
                        | Some (iname, def, _, _) -> Some (q, iname, def)
                        | None -> None)
                    | _ -> None
                  in
                  (* Lane 69 r20 (controller decision, rule 2): the
                     planter's counter introduction is an exact
                     spelling, so it never becomes a candidate — the
                     read lowers exactly as on main. Only a
                     case-differing introduction refuses (rule 1). *)
                  match redirect with
                  | Some (q, iname, def) when iname <> name ->
                      add_cand (body_seq, q, name, body_op, iname, def)
                  | _ ->
                      let () =
                        match bscope_opt with
                        | None ->
                            gap "callarg-body" body_op
                              (Printf.sprintf "%s seq %d" name body_seq)
                        | Some bscope -> (
                            match resolve_bare_decl ctx name with
                            | R_unknown -> (
                                  match innermost_case_diff bscope name with
                                  | None -> ()
                                  | Some (b, inst_opt, _) -> (
                                    match inst_opt with
                                    | None ->
                                        gap "binder" body_op
                                          (Printf.sprintf
                                             "%s under untagged %s" name b)
                                    | Some iseq ->
                                        if plumbed_inst name body_op iseq
                                        then ()
                                        else (
                                          match find_install iseq with
                                          | None ->
                                              gap "install" body_op
                                                (Printf.sprintf
                                                   "%s install %d" name
                                                   iseq)
                                          | Some (_, def, _, _) ->
                                              add_cand
                                                ( body_seq,
                                                  iseq,
                                                  name,
                                                  body_op,
                                                  b,
                                                  def ))))
                            | _ -> ())
                      in
                      (* The captured caller scope: a body-free occurrence
                         reads the caller's value at the call.
                         Lane 69 r20 (controller decision, rule 1):
                         every occurrence joins the candidate order —
                         [consider] itself never refuses an exact
                         spelling (rule 2). *)
                      ignore
                        (consider ~is_write:false ~first_wins:false
                           body_seq name body_op caller_scope))
              | None -> (
                  match find_write body_seq with
                  | Some _ ->
                      (* A body write emission has no body-scope use to
                         check; only the captured caller scope below
                         decides. *)
                      ignore
                        (consider ~is_write:true ~first_wins:true
                           body_seq name body_op caller_scope)
                  | None ->
                      gap "callarg-use" body_op
                        (Printf.sprintf "%s seq %d" name body_seq)))
        !deferred;
      (* Lane 69 r21 (review r20 B1 (a), c53 class): recorded uses,
         writes and SEARCH references whose occurrence never appears
         in the final term join the same candidate order. Stage 1
         lowers every paragraph, but bodies nothing splices in (an
         unperformed paragraph) leave no occurrence for the walk to
         visit — they are checked here with an empty scope, so only
         the program-wide fallback can fire. Plumbing occurrences
         gap without refusing, as in the walk. Exact spellings never
         become candidates. *)
      List.iter
        (fun (name, op, _, q) ->
          if not (Hashtbl.mem occ_scopes q) then
            ignore (consider ~is_write:false ~first_wins:false q name op []))
        uses;
      List.iter
        (fun (name, op, _, q) ->
          if not (Hashtbl.mem seen_writes q) then
            ignore
              (consider ~is_write:true ~first_wins:false q name op []))
        writes;
      List.iter
        (fun (v, op, _, seq, _) ->
          if not (List.mem seq !evaluated_search) then
            match resolve_bare_decl ctx v with
            | R_unknown ->
                ignore (anywhere_fallback ~first_wins:false seq v op)
            | _ -> ())
        searchrefs;
      (* Lane 69 r9, rules 1-4: every candidate above carries its
         own occurrence identity and its scope binder's own
         installation identity — no grouping by spelling. Exact
         uses never contribute (exact binders in scope skip them).
         Declared names belong to the static checks (kept): only
         [R_unknown] names are flow-scope candidates. *)
      (* Lane 69 r9, rule 4: the first error in lowering order wins —
         the case-mismatch use with the smallest own sequence number
         (exact uses never contribute: they never become
         candidates). Ties (duplicate spliced copies share every
         span) fall back to the LARGEST binder installation sequence
         (lane 69 r13: the textually last reaching write, matching
         the call-site rebinder), then the use position, then the
         spelling — a total order, so no two runs can disagree. *)
      let all = !free_cands in
    (* Lane 69 r10: gap census reader (rule 2 "count them"). The
       coverage gaps recorded above never refuse; with
       CABOL_DEBUG_CBL84_GAPS=1 each is reported once per
       compilation as CBL84-GAP <kind> <file:line:col> <detail>,
       so the lane census counts the allowed remainder
       (generated plumbing only) instead of asserting it.
       Reported before the refusal below (which raises), so a
       refusing program still reports its gaps. *)
    (match Cabol_common.Debug_env.getenv_opt "CABOL_DEBUG_CBL84_GAPS" with
    | None | Some "" -> ()
    | Some _ ->
        List.iter
          (fun (kind, (at : Cabol_common.Ast.loc), detail) ->
            Printf.eprintf "CBL84-GAP %s %s:%d:%d %s\n%!" kind
              at.filename at.line_start (at.col_start + 1) detail)
          !Utils.cbl84_coverage_gaps);
      match
        List.stable_sort
          (fun (s1, q1, x1, at1, _, _) (s2, q2, x2, at2, _, _) ->
            match compare s1 s2 with
            | 0 -> (
                (* Lane 69 r13: the same occurrence evaluated in
                   several scopes (a use pasted into both IF arms, a
                   loop-exit join) reports the LARGEST installation —
                   the textually last reaching write — matching the
                   call-site result rebinder's largest-first tag, so
                   the pasted and called routes agree. First error in
                   lowering order still wins across occurrences. *)
                match compare q2 q1 with
                | 0 -> (
                  match
                    compare
                      (at1.line_start, at1.col_start)
                      (at2.line_start, at2.col_start)
                  with
                  | 0 -> compare x1 x2
                  | c -> c)
                | c -> c)
            | c -> c)
          all
      with
      | [] -> ()
      | (_, _, x, at, b, def_at) :: _ ->
          (* Lane 69 r20 (controller decision, rules 1-2): every
             candidate is a case-only reference — exact spellings
             never become candidates, so the out-of-flow "does not
             reach this use" refusal is gone. The binder whose
             spelling differs only by case is named with "did you
             mean" (user decision 2026-11-11). *)
          refuse_case_mismatch at x b (cbl84_decl_at at.filename def_at)
    end

(** CBL-84 for a case-only mismatch against an INDEXED BY index
    (lane-44 G1 exempts indexes from the undeclared-comparison
    refusal: they are declaration-bound; a case-only mismatch would
    bind a different spelling (SET), step a different spelling
    (VARYING), or miss the binder and die unlocated downstream
    (subscripts)). Lane 69 r7: the flow-local binder arm is removed —
    the lowering's post-splice check decides those against the term
    it produced; only this declaration-side index check stays here.
    Shared by the bare-reference and VARYING arms below. "Declared
    at" points at the INDEXED BY index NAME (lane 69 r2: the parser
    records the clause span like any bare-identifier read position);
    the table's own span is the fallback for desugared or synthesized
    entries. *)
let refuse_cbl84_index_case ctx at name =
  match
    List.find_opt
      (fun (idx, _) -> same_ident idx name && idx <> name)
      (indexed_by_tables ctx)
  with
  | None -> ()
  | Some (idx, table) -> (
      match
        List.find_opt
          (fun (stored, _) ->
            match stored with
            | OpIdentifier t -> t == idx
            | _ -> false)
          ctx.read_operand_spans
      with
      | Some (_, lloc) ->
          refuse_case_mismatch at name idx
            (cbl84_decl_at at.filename lloc)
      | None -> (
          match find_exact_decl (cbl77_decls_of_ctx ctx) table with
          | Some t ->
              refuse_case_mismatch_at at name { t with c77_spelling = idx }
          | None -> ()))

(** CBL-84 for a SEARCH VARYING name: the position introduces a
    stepping binder — a binding site, never a reference (lane 69
    r9, rule FIX-3, overturning the lane 69 r2 ruling: an
    introduction is exempt from the reference checks against every
    declaration kind). An ambiguous (multi-candidate) name stays
    with the declaration checks (CBL-61 for a WS/LINKAGE clash);
    undeclared names keep the CBL-83/legacy path at lowering. Only
    a flow-local hold of the same spelling's value still checks
    below. *)
let check_cbl84_varying ctx ?loc v =
  (* Lane 69 r9, rule FIX-3: every caller passes a VARYING
     introduction — a binding site, never a reference. It is
     exempt from the reference checks against every declaration
     kind. Only a flow-local hold of the same spelling's value
     still checks (a unique denotation spelled case-differently
     refuses). *)
  if ctx.cbl57_active then begin
    let at =
      match loc with
      | Some l -> l
      | None -> (
          match resolve_id_loc ctx v with
          | Some l -> l
          | None -> (
              match !Utils.current_stmt_loc with
              | Some l -> l
              | None -> dummy_loc))
    in
    match resolve_bare_decl ctx v with
    | R_override _ -> (
        match override_holding_of ctx v with
        | H_other -> ()
        | H_ws_item _ | H_alias _ | H_linkage_item _ -> (
            match cbl77_data_named (cbl77_decls_of_ctx ctx) v with
            | [ d ] when d.c77_spelling <> v ->
                refuse_case_mismatch_at at v d
            | _ -> ()))
    | _ -> ()
  end

(** Lane 69 r9 FIX-3: true when the introduction [name] denotes a
    declaration case-insensitively but is not spelled exactly like
    it — the binding site shadows the declaration with a flow-local
    (a VARYING counter stepping its own value, never the declared
    item) instead of binding it. Lane 69 r21 (controller correction):
    this shadowing survives only where the introduction itself stays
    silent — a VARYING over a DECLARED WS item refuses first (a
    reference, not a new counter), so the WS arm below fires only
    for checks that run before the refusal or for non-VARYING
    introductions. Exact spellings and undeclared names keep today's
    resolution: only the case-only-denoting introduction shadows.
    REDEFINES resolves exactly, so it never shadows here. *)
let introduction_shadows_decl ctx name =
  match resolve_bare_decl ctx name with
  | R_ws chain -> (
      match List.rev chain with
      | last :: _ -> last.Cabol_common.Ast.name <> name
      | [] -> false)
  | R_linkage result -> (
      match List.rev result.Field_resolver.field_path with
      | last :: _ -> last <> name
      | [] -> false)
  | R_script_param decl | R_select decl -> decl <> name
  | R_override _ | R_redefines _ | R_unknown -> false

(** Refuse a bare VALUE reference naming more than one DATA DIVISION
    declaration. Binder-bound references are scoping, not ambiguity
    (A2): a genuine iteration binder or pattern shadow ([H_other])
    never denotes DATA. An override holding its item's own value (a
    loop accumulator, a linkage-leaf read cache) still denotes that
    item, so it is checked; REDEFINES aliases and LINKAGE resolutions
    denote DATA declarations, so they are checked too. A SELECT
    scalar, a SCRIPT-PARAMETERS name, or a flow-local binder used
    with a case-differing spelling is a located CBL-84 (lane 69 r2,
    user decision 2026-11-11); exact spellings keep the old paths,
    and undeclared names keep the legacy diagnostics. *)

(** Lane 69 r17 (review r15 B3): whether [name] exactly spells a
    VARYING counter introduction visible at the check. A VARYING
    counter for an undeclared name is a NEW counter (user decision
    2026-11-12): an exact-spelled reference resolves to the counter
    wherever the flow carries it, never to a case-differing
    WORKING-STORAGE declaration. The pre-pass census records every
    counter in the procedure before any check runs, so a use sees
    every counter regardless of paragraph order (a performed paragraph
    textually above its loop still resolves); the source is
    phase-appropriate (the pre-pass set while [check_cbl77_program]
    walks, the lowering-time introduction table during lowering).
    Reachability is never decided here: a use the flow does not carry
    the counter to still refuses downstream (the lowering's own
    checks, then the post-splice scope check). A use spelled exactly
    like a visible counter is the counter's own spelling, never a
    misspelling of a declaration. Names with no visible exact
    introduction keep today's paths. *)
let check_cbl77_bare ctx ?loc ?(introduction = false) ?(varying_intro = false)
    name =
  (* Lane 69 r21 (controller correction, 2026-11-12 decision:
     "VARYING over a DECLARED WS item stays a reference"): a PERFORM
     VARYING introduction passes [varying_intro=true]; any other
     introduction (MATCHING binds, SEARCH VARYING) keeps the FIX-3
     introduction semantics. *)
  (* Lane 69 r17 (review r15 B3): the census pass records VARYING
     counter introductions without checking anything — the checking
     pass (and, for reached uses, no refusal at all) follows. *)
  if Utils.cbl84_in_census () then ()
  else if ctx.cbl57_active then
    let decls = cbl77_decls_of_ctx ctx in
    let at =
      match loc with
      | Some l -> l
      | None -> (
          match resolve_id_loc ctx name with
          | Some l -> l
          | None -> (
              match !Utils.current_stmt_loc with
              | Some l -> l
              | None -> dummy_loc))
    in
    (* Lane 69 r17 (review r15 B3): a single case-differing
       candidate with an exact visible counter introduction is the
       counter's own spelling, never a misspelling of the
       declaration — the flow binds the counter (user decision
       2026-11-12), so stay silent and let the post-splice check
       settle it. Visible means walk-order (same paragraph) or
       carried by the flow (a straight-line caller after its PERFORM,
       a paragraph performed from inside the loop). Genuine
       multi-declaration ambiguity (CBL-77) and names with no
       carried counter keep refusing here. *)
    let refuse () =
      match cbl77_data_named decls name with
      | [ d ] when d.c77_spelling <> name && exact_counter_visible ctx name ->
          ()
      | _ -> refuse_ambiguous_at at name (cbl77_data_named decls name)
    in
    (* Lane 69 r9, rule FIX-3: introductions are never references.
       A binding site (pattern/MATCHING binder, VARYING
       introduction) is exempt from the reference checks against
       every declaration kind — only genuine multi-declaration
       ambiguity (CBL-77) still refuses. *)
    let ambiguous_only () =
      match cbl77_data_named decls name with _ :: _ :: _ -> refuse () | _ -> ()
    in
    match resolve_bare_decl ctx name with
    | R_override _ -> (
        match override_holding_of ctx name with
        | H_other -> ()
        | H_ws_item _ | H_alias _ | H_linkage_item _ -> refuse ())
    | R_ws _ | R_redefines _
      when pattern_reads_scalar_shadow ctx name ->
        ()
    | R_ws _ when introduction && varying_intro -> (
        (* Lane 69 r21 (controller correction, 2026-11-12 decision):
           VARYING over a DECLARED WS item stays a reference, so a
           case-only spelling refuses CBL-84 at the VARYING operand,
           naming the declaration. The new-counter rule applies only
           when NO declaration of that name exists in any case
           ([cbl77_data_named] is empty below, so the introduction
           stays silent). An exact spelling keeps today's resolution
           (the spelling matches, so no refusal); genuine
           multi-declaration ambiguity keeps CBL-77. *)
        match cbl77_data_named decls name with
        | [ d ] when d.c77_spelling <> name ->
            refuse_case_mismatch_at at name d
        | _ -> ambiguous_only ())
    | R_ws _ | R_redefines _ | R_linkage _ ->
        if introduction then ambiguous_only () else refuse ()
    | R_select decl when decl <> name ->
        if introduction then () else refuse_cbl84_select ctx at name decl
    | R_select _ -> ()
    | R_script_param decl when decl <> name ->
        if introduction then ()
        else refuse_cbl84_script_param ctx at name decl
    | R_script_param _ -> ()
    | R_unknown when introduction -> ()
    | R_unknown ->
        (* Lane 69 r7: the flow-local binder check moved to the
           lowering's post-splice check (which sees introductions as
           recorded installs, never as references); only the
           declaration-side index check stays here. Declared storage
           still refuses as now (WS/LINKAGE/SELECT/SCRIPT-PARAMETERS/
           REDEFINES above, INDEXED BY below). *)
        refuse_cbl84_index_case ctx at name

(** Every WORKING-STORAGE declaration chain carrying [name]
    (case-insensitive, pre-order, outermost group first, the named
    item itself last): the full declaration context set a MATCHING
    bind conversion must agree on ([check_cbl77_match_bind] below).
    Chains, not bare descriptors: the lowering and the checks read a
    declaration's OCCURS ancestry through its resolved chain (see
    [match_bind_key_of_chain]). *)
let ws_chains_named ctx name =
  let rec scan entries path acc =
    List.fold_left
      (fun acc entry ->
        match entry.node with
        | DataDescription desc ->
            let path' = path @ [ desc ] in
            let acc =
              if same_ident desc.name name then path' :: acc else acc
            in
            scan desc.subordinates path' acc
        | ConditionName _ -> acc)
      acc entries
  in
  List.rev (scan ctx.working_storage_entries [] [])

(** The full declaration identity a MATCHING arm bind depends on
    (lane 40 r4, review B3, user decision "Refuse ambiguous names"):
    everything the lowering and the checks read through the
    first-match declaration. The bind conversion reads MAP-OF
    presence ([bind_map_decl]) and the picture string
    ([transform_evaluate_matching]'s [unwrap_for_bind],
    [lane37_match_bind_proof] — a '9' picture also carries the sign
    the CBL-69 STRING check reads, so S9(3) vs 9(3) differ here);
    other checks consult usage, OCCURS (static and DYNAMIC), the
    MAP-OF key/value types, REDEFINES-ness, and the subordinate 88
    conditions (the WS-first [condition_values] merge reads the
    first declaration's 88s for same-named items). Level number,
    parentage and VALUE are deliberately excluded: the bind takes
    its value from the datum, so lane 39's A2 identical-declaration
    duplicates (`05 X PIC 9` and `01 X PIC 9`) keep first-match
    byte-identically. A class difference in the old three-way rule
    implies a key difference here, so the new refusals are a
    superset of the old. *)
let match_bind_key_of_desc d =
  let upcase = String.uppercase_ascii in
  let conds =
    List.filter_map
      (fun sub ->
        match sub.node with
        | ConditionName cn -> Some (upcase cn.cn_name, cn.cn_value)
        | DataDescription _ -> None)
      d.subordinates
  in
  ( d.picture,
    d.usage,
    (match d.occurs with
    | None -> None
    | Some (n, idx) -> Some (n, Option.map upcase idx)),
    d.occurs_dynamic,
    d.map_of,
    Option.map upcase d.redefines,
    conds )

(** The OCCURS-ancestry context a MATCHING arm bind depends on
    (lane 40 r5, review B4): [operand_runtime_kind] answers
    [Unknown] for a pattern-bound read whose LAST-match chain has an
    OCCURS item-or-ancestor anywhere in it
    ([lane37_exempt_occurs_read], via [lane37_exempt_chain_anywhere]),
    and the STRING shape rule ([Transform.ws_string_desc_shape])
    then formats the integer bind as bytes — while the bind itself
    follows the FIRST-match declaration. So two same-key
    declarations still lower order-dependently when their chains
    disagree here (e.g. G.M under `OCCURS 2 TIMES` vs a plain H.M:
    "042--" in one order, a run-time fault in the other). The
    context is what those readers read: the nearest OCCURS
    item-or-ancestor's count ([None] for OCCURS DYNAMIC or absent)
    and its DYNAMIC flag — the same mark rule as
    [nearest_occurs_desc], so the flag is set exactly when that
    function returns [Some _]. Ancestor names, levels and INDEXED BY
    spellings are excluded like any other parentage: no reader
    consults them. Picture spellings are deliberately not
    normalised ([PIC 9(3)] vs [999] keep refusing, review N18). *)
let match_bind_occurs_ctxt chain =
  match nearest_occurs_desc chain with
  | None -> (None, false)
  | Some t ->
      let count =
        match t.occurs with
        | Some (n, _) when n > 0 -> Some n
        | _ -> None
      in
      (count, t.occurs_dynamic)

(** The data-subordinate subtree a group MATCHING arm bind depends
    on (lane 40 r5, review N17): `MOVE CORRESPONDING m TO RG` pairs
    the FIRST declaration's subordinates by name, so two
    picture-less groups with different subordinates (e.g. `10 A
    PIC 9(3)` vs `10 B PIC X(3). 10 C PIC 9`) lower
    order-dependently under an equal bare key. Each entry is the
    subordinate's relative name path from the bound item, its
    [match_bind_key_of_desc], and its own OCCURS-ancestry context
    (the full chain from the WORKING-STORAGE root) — recursively,
    so nested groups and nested 88s (carried by each level's base
    key) agree too. Document order, un-sorted: a subordinate-order
    difference keeps refusing (extra refusals are accepted, review
    N18). *)
let rec match_bind_subtree_keys rel chain d =
  List.concat_map
    (fun sub ->
      match sub.node with
      | ConditionName _ -> []
      | DataDescription dd ->
          let rel' = rel @ [ String.uppercase_ascii dd.name ] in
          let chain' = chain @ [ dd ] in
          ( rel',
            match_bind_key_of_desc dd,
            match_bind_occurs_ctxt chain' )
          :: match_bind_subtree_keys rel' chain' dd)
    d.subordinates

(** The full MATCHING-bind identity (lane 40 r5, review B4 + N17):
    the declaration's own descriptor ([match_bind_key_of_desc]),
    its pre-order chain's OCCURS ancestry
    ([match_bind_occurs_ctxt]), and, for a group binder, its
    data-subordinate subtree ([match_bind_subtree_keys]). Two
    declarations are identical only if all three agree. [None] only
    for an empty chain, which [ws_chains_named] never yields (every
    pushed path ends in the matched item). *)
let match_bind_key_of_chain chain =
  match List.rev chain with
  | [] -> None
  | leaf :: _ ->
      Some
        ( match_bind_key_of_desc leaf,
          match_bind_occurs_ctxt chain,
          match_bind_subtree_keys [] chain leaf )

(** S4 (lane 40 r4, review B3; lane 40 r5, review B4 + N17; user
    decision "Refuse ambiguous names"): refuse a MATCHING arm bind
    whose name denotes more than one DATA DIVISION declaration
    unless every same-named declaration is identical for
    [match_bind_key_of_chain] above — the declaration's own
    descriptor, its chain's OCCURS ancestry (e.g. G.M under an
    OCCURS parent vs a plain H.M), and its group subordinate
    subtree (e.g. G.M's `10 A PIC 9(3)` vs H.M's `10 B ... 10 C
    ...`) — an ambiguous bare reference — with CBL-77 at the
    binder's span ([loc]), before the write check and every
    first-match use of the bind (bind conversion and both
    pattern-bound read classifications, at -O 1 and default
    alike). Identical declarations under identical contexts (both
    plain, or both under the same OCCURS shape) keep what lane 39
    decided they are (A2): a pattern shadow — scoping, not
    ambiguity — and keep first-match; LINKAGE binders never reach
    here (LINKAGE resolves before WS, so the existing seam refuses
    them byte-identically). A LINKAGE homonym alongside a WS
    resolve is itself a conflict. No-op off the Cardano target. *)
let check_cbl77_match_bind ctx ~loc name =
  if ctx.cbl57_active then
    let decls = cbl77_data_named ctx.cbl77_decls name in
    if List.length decls > 1 then (
      match resolve_bare_decl ctx name with
      | R_ws _ | R_redefines _
        when pattern_reads_scalar_shadow ctx name ->
          let distinct =
            List.sort_uniq compare
              (List.filter_map match_bind_key_of_chain
                 (ws_chains_named ctx name))
          in
          let has_linkage =
            List.exists (fun d -> not d.c77_ws) decls
          in
          if has_linkage || List.length distinct > 1 then
            refuse_ambiguous_at loc name decls
      | _ -> ())

(** Lane 69 r10 (R9-B4): mirror [Field_resolver.qualifiers_match]'s
    greedy walk over an outermost-first ancestor path, returning the
    consumed path index per qualifier in [records] (nearest-first)
    order. [None] when the walk fails (defensive: a declaration that
    passed the filter matched, so this holds). *)
let cbl84_consumed_indices ancestors records =
  let n = List.length ancestors in
  let rec scan i qs acc =
    match qs with
    | [] -> Some (List.rev acc)
    | q :: rest ->
        let rec find j =
          if j >= n then None
          else if same_ident (List.nth ancestors j) q then
            scan (j + 1) rest (j :: acc)
          else find (j + 1)
        in
        find i
  in
  match scan 0 (List.rev records) [] with
  | None -> None
  | Some rev_aligned -> Some (List.rev rev_aligned)

(** Lane 69 r10 (R9-B4): the ancestor of the resolved leaf [d] at
    path index [idx] — the declaration the qualified resolution
    actually reaches. The ancestor's full chain (its path plus its
    own spelling) is the consumed prefix of the leaf's path, which
    disambiguates same-named ancestors in different records (B's GRP
    vs A's GRP) as a declaration-tree fact. Falls back to the first
    same-spelled declaration (today's behavior) when no chain
    matches, and to a spelling-rewritten leaf copy after that, so a
    refusal never breaks. *)
let cbl84_ancestor_decl decls d idx =
  let rec take n xs =
    if n <= 0 then []
    else
      match xs with
      | [] -> []
      | x :: rest -> x :: take (n - 1) rest
  in
  let want = take (idx + 1) d.c77_path in
  match
    List.find_opt
      (fun (dd : cbl77_decl) -> dd.c77_path @ [ dd.c77_spelling ] = want)
      decls
  with
  | Some g -> g
  | None -> (
      let a =
        match List.nth_opt d.c77_path idx with
        | Some a -> a
        | None -> ""
      in
      match
        List.find_opt (fun (dd : cbl77_decl) -> dd.c77_spelling = a)
          decls
      with
      | Some g -> g
      | None -> { d with c77_spelling = a })

(** Refuse a qualified VALUE reference still matching more than one
    declaration under the COBOL qualification rule (C1): [field OF Q1
    OF Q2 ...] (nearest-first [records]) denotes every declaration
    named [field] whose ancestor chain contains Q1, Q2, ... in that
    order (WORKING-STORAGE and LINKAGE combined). More than one ->
    CBL-77; exactly one -> that declaration (the lowering must read
    exactly that one); none -> the lowering's own fallback (LINKAGE
    fault keeps its diagnostic, otherwise the bare identifier, which
    carries the bare candidacy). *)
let check_cbl77_qualified ctx ?loc op field records ref_spelling =
  if ctx.cbl57_active then
    let decls = cbl77_decls_of_ctx ctx in
    let at = cbl77_loc_of_operand ctx ?loc op in
    let qualified = cbl77_qualified_multi decls field records in
    if List.length qualified > 1 then
      (* E4: suggestions judged among ALL declarations of the name. *)
      let all = cbl77_data_named decls field in
      refuse_ambiguous_at ~all at ref_spelling qualified
    else if List.length qualified = 1 then
      (* CBL-84: one declaration matches case-insensitively — the field
         and every qualifier must be spelled exactly, else the lowering
         would bind a different (or no) spelling downstream.
         Lane 69 r10 (R9-B4): the reported token is the specific
         qualifier or name that mismatches (its own span, through
         the occurrence table, falling back to the operand span),
         and the named declaration is the ancestor of the resolved
         leaf the resolution actually reaches — never the first
         declaration with that spelling. *)
      let d = List.hd qualified in
      let tok_span tok =
        match Utils.occ_loc_of ctx.occ_identities tok with
        | Some l -> l
        | None -> at
      in
      if field <> d.c77_spelling then
        refuse_case_mismatch_at (tok_span field) field d
      else
        let rec first_inexact k = function
          | [] -> None
          | r :: rest ->
              if List.exists (fun a -> a = r) d.c77_path then
                first_inexact (k + 1) rest
              else Some k
        in
        (match first_inexact 0 records with
        | None -> ()
        | Some k -> (
            match cbl84_consumed_indices d.c77_path records with
            | None -> ()
            | Some consumed -> (
                match
                  ( List.nth_opt records k,
                    List.nth_opt consumed k )
                with
                | Some r, Some idx ->
                    refuse_case_mismatch_at (tok_span r) r
                      (cbl84_ancestor_decl decls d idx)
                | _ -> ())))
    else
      (* No declaration matches the qualifiers: the lowering falls back
         (LINKAGE fault keeps its own diagnostic; otherwise the bare
         identifier, which carries the bare candidacy). *)
      match
        Field_resolver.resolve_qualified_field ctx.linkage_records
          ctx.linkage_param_names field records
      with
      | Some _ ->
          (* LINKAGE resolves (exact chain) but C1 finds none? The exact
             chain names a real subordinate chain (DEF-B-12 passes), so it
             is unique by construction — no CBL-77. *)
          ()
      | None -> (
          match records with
          | [ record ] ->
              if
                Field_resolver.base_record_exists ctx.linkage_records
                  ctx.linkage_param_names record
              then ()
              else if
                Field_resolver.linkage_name_exists ctx.linkage_records
                  ctx.linkage_param_names record
              then ()
              else check_cbl77_bare ctx ?loc field
          | _ ->
              if
                List.exists
                  (Field_resolver.linkage_name_exists
                     ctx.linkage_records ctx.linkage_param_names)
                  records
                && Field_resolver.linkage_name_exists
                     ctx.linkage_records ctx.linkage_param_names field
              then ()
              else check_cbl77_bare ctx ?loc field)

(** Refuse an ambiguous operand reference: bare and qualified value
    references (the FUNCTION name itself is never a data reference;
    array indices recurse as operands; the array/field name carries
    the whole-table candidacy). *)
let rec check_cbl77_operand ctx ?loc op =
  if ctx.cbl57_active then
    (* Lane 39: an operand without an explicit location carries its
       own recorded span (array bases and function-call arguments
       have no per-name span entries — the span belongs to the whole
       operand). Fall back to it so nested references locate at
       their own operand rather than the dummy span. *)
    let loc =
      match loc with
      | Some _ -> loc
      | None -> resolve_operand_loc ctx op
    in
    match op with
    | OpIdentifier id -> check_cbl77_bare ctx ?loc id
    | OpQualified (field, record) as op ->
        check_cbl77_qualified ctx ?loc op field [ record ]
          (field ^ " OF " ^ record)
    | OpQualifiedMulti (field, records) as op ->
        check_cbl77_qualified ctx ?loc op field records
          (field ^ " OF " ^ String.concat " OF " records)
    | OpArrayAccess (arr, idxs) ->
        check_cbl77_bare ctx ?loc arr;
        List.iter (check_cbl77_operand ctx) idxs
    | OpQualifiedArray (field, record, idxs) as op ->
        check_cbl77_qualified ctx ?loc op field [ record ]
          (field ^ " OF " ^ record);
        List.iter (check_cbl77_operand ctx) idxs
    | OpFunctionCall (_fname, args) ->
        List.iter (check_cbl77_operand ctx) args
    | OpLiteral _ | OpInteger _ | OpBool _ | OpDecimal _ -> ()

(** Refuse an ambiguous 88 condition-name reference, mirroring
    [transform_condition_identifier]'s own branch order: a bare name
    counts every 88 of that name (case-sensitive); a qualified name
    counts the 88s under that exact parent spelling. The OMITTED
    presence probe names no 88 and is never refused. *)
let check_cbl77_cond ctx ?loc cond var_name =
  (* Lane 69 r17 (review r15 B3): no checks on the census pass. *)
  if Utils.cbl84_in_census () then ()
  else if ctx.cbl57_active then
    let decls = cbl77_decls_of_ctx ctx in
    let at =
      match loc with
      | Some l -> l
      | None -> (
          match !Utils.current_stmt_loc with
          | Some l -> l
          | None -> dummy_loc)
    in
    let refuse_cond_case_mismatch cond var_name exact =
      (* CBL-84 for 88s (exact-only in the lowering,
         [transform_condition_identifier]): no exact match, but a
         case-insensitive 88 exists — the lowering would miss it and
         die unlocated ([UndefinedCondition]). *)
      if exact <> [] then ()
      else
        let ci =
          List.filter
            (fun d ->
              d.c77_cond && same_ident d.c77_spelling cond
              && (var_name = ""
                 || match d.c77_parent with
                    | Some p -> same_ident p var_name
                    | None -> false))
            decls
        in
        match ci with
        | [] -> ()
        | d :: _ ->
            let ref_spelling =
              if var_name = "" then cond else cond ^ " OF " ^ var_name
            in
            refuse_case_mismatch_at at ref_spelling d
    in
    if var_name = "" then (
      let exact = cbl77_cond_named decls cond in
      refuse_ambiguous_at at cond exact;
      refuse_cond_case_mismatch cond "" exact)
    else if
      same_ident cond "OMITTED"
      &&
      match List.assoc_opt var_name ctx.condition_values with
      | Some conds ->
          not
            (List.exists
               (fun (c, _value) -> same_ident c "OMITTED")
               conds)
      | None -> true
    then ()
    else (
      let exact = cbl77_cond_qualified decls cond var_name in
      refuse_ambiguous_at at (cond ^ " OF " ^ var_name) exact;
      refuse_cond_case_mismatch cond var_name exact)

(** CBL-77/A3: the picture of the declaration the shared resolution
    finds for [op] — the ONE picture every operator/kind dispatch on
    a name reads, so a qualified reference dispatches by its own
    declaration (e.g. [N OF G] by G.N), exactly like the value the
    lowering reads and the CBL-66/67 checks classify. Bare
    single-declaration names answer exactly what [find_pic] answered
    (first = only = the declaration); binder-bound names (loop
    binders, pattern shadows, SELECT/SCRIPT-PARAMETER names, unknown
    names) and LINKAGE faults keep [find_pic]'s answer, so the
    dispatch is unchanged exactly where CBL-77 does not fire (A2).
    Ambiguous names never reach a dispatch: the reference pre-pass
    and the seam above raise first. *)
let cbl77_dispatch_pic ctx op =
  (* The bare spelling the operand reads (mirrors [operand_field_name],
     defined below with the override-holding lookups). *)
  let field_name =
    match op with
    | OpIdentifier id | OpQualified (id, _) | OpQualifiedMulti (id, _) ->
        Some id
    | _ -> None
  in
  let chain_pic chain =
    match List.rev chain with
    | last :: _ -> last.picture
    | [] -> None
  in
  let linkage_pic result =
    match field_name with
    | None -> None
    | Some field -> (
        match linkage_result_chain ctx field result with
        | Some chain -> chain_pic chain
        | None -> None)
  in
  let fallback_pic () =
    match op with
    | OpIdentifier id | OpQualified (id, _) | OpQualifiedMulti (id, _) ->
        find_pic ctx id
    | OpArrayAccess (arr, _) -> find_pic ctx arr
    | OpQualifiedArray (field, _, _) -> find_pic ctx field
    | _ -> None
  in
  match resolve_operand_decl ctx op with
  | D_bare (R_ws chain) | D_ws_qual chain -> chain_pic chain
  | D_bare (R_redefines info) -> (
      match field_name with
      | None -> None
      | Some id -> (
          match lowered_alias_synth_desc id info with
          | Some d -> d.picture
          | None -> None))
  | D_bare (R_override _) -> (
      match field_name with
      | None -> None
      | Some name -> (
          match override_holding_of ctx name with
          | H_ws_item chain -> chain_pic chain
          | H_alias { alias; _ } -> (
              match alias with
              | Some d -> d.picture
              | None -> None)
          | H_linkage_item datum -> (
              match
                Field_resolver.find_field_hierarchical
                  ctx.linkage_records ctx.linkage_param_names datum
              with
              | Some result -> linkage_pic result
              | None -> (
                  (* Same miss the read itself hits: the lowering
                     raises its own diagnostic; keep the old answer. *)
                  fallback_pic ()))
          | H_other -> fallback_pic ()))
  | D_bare (R_linkage result) -> linkage_pic result
  | D_linkage_qual result -> linkage_pic result
  | D_bare (R_select _ | R_script_param _ | R_unknown)
  | D_fault_field_not_found _ | D_fault_unresolved _ ->
      fallback_pic ()

(** CBL-77/A3: the declared USAGE of the declaration the shared
    resolution finds for [op] — the exact sibling of
    [cbl77_dispatch_pic], returning [declared_type] instead of the
    picture. A qualified reference dispatches by its own declaration;
    binder-bound names and LINKAGE faults keep the legacy
    first-match answer, exactly like the picture dispatch. *)
let cbl77_dispatch_decl_type ctx op =
  (* The bare spelling the operand reads (mirrors [operand_field_name],
     defined below with the override-holding lookups). *)
  let field_name =
    match op with
    | OpIdentifier id | OpQualified (id, _) | OpQualifiedMulti (id, _) ->
        Some id
    | _ -> None
  in
  let chain_decl chain =
    match List.rev chain with
    | last :: _ -> last.declared_type
    | [] -> None
  in
  let linkage_decl result =
    match field_name with
    | None -> None
    | Some field -> (
        match linkage_result_chain ctx field result with
        | Some chain -> chain_decl chain
        | None -> None)
  in
  let fallback_decl () =
    let find name =
      match find_data_desc ctx name with
      | Some d -> d.declared_type
      | None -> None
    in
    match op with
    | OpIdentifier id | OpQualified (id, _) | OpQualifiedMulti (id, _) ->
        find id
    | OpArrayAccess (arr, _) -> find arr
    | OpQualifiedArray (field, _, _) -> find field
    | _ -> None
  in
  match resolve_operand_decl ctx op with
  | D_bare (R_ws chain) | D_ws_qual chain -> chain_decl chain
  | D_bare (R_redefines info) -> (
      match field_name with
      | None -> None
      | Some id -> (
          match lowered_alias_synth_desc id info with
          | Some d -> d.declared_type
          | None -> None))
  | D_bare (R_override _) -> (
      match field_name with
      | None -> None
      | Some name -> (
          match override_holding_of ctx name with
          | H_ws_item chain -> chain_decl chain
          | H_alias { alias; _ } -> (
              match alias with
              | Some d -> d.declared_type
              | None -> None)
          | H_linkage_item datum -> (
              match
                Field_resolver.find_field_hierarchical
                  ctx.linkage_records ctx.linkage_param_names datum
              with
              | Some result -> linkage_decl result
              | None -> (
                  (* Same miss the read itself hits: the lowering
                     raises its own diagnostic; keep the old answer. *)
                  fallback_decl ()))
          | H_other -> fallback_decl ()))
  | D_bare (R_linkage result) -> linkage_decl result
  | D_linkage_qual result -> linkage_decl result
  | D_bare (R_select _ | R_script_param _ | R_unknown)
  | D_fault_field_not_found _ | D_fault_unresolved _ ->
      fallback_decl ()

(** Shared array-element unwrap decision for typed builtin positions
    (R3: DEBT-CBL-DATA-ARRAY-BUILTIN-ARGS). Returns [Some primop]
    exactly when [op] reads an OCCURS element
    ([OpArrayAccess]/[OpQualifiedArray]) — separating "is this operand
    an array element" from "which PIC does it have" — and [None] for
    anything else. The primop is the declared element PIC's
    ([PUnBData] for PIC X/A, [PUnIData] otherwise), INCLUDING a
    missing PIC (USAGE INTEGER arrays, PIC-less USAGE DATA arrays):
    every array is a [List Data], so an element read yields Data and
    must be unwrapped, and [None] PIC falls back to integer — exactly
    [prepare_native_args]' decision. Both [prepare_native_args] and
    [unwrap_array_arg_by_pic] call this so they cannot drift apart.
    BASE behavior for every name (R8 F1 audit): this helper already
    exists at base, verbatim, serving the typed builtins — it is never
    gated by the exempt predicate. CBL-77/A3: the element PIC is the
    shared [cbl77_dispatch_pic] (the array's own declaration, so a
    qualified array dispatches by its qualifier); new
    element-representation code gates at its own site: the G2 MOVE
    unwrap ([transform_stmt_body]'s [src_unwrap_primop]) and the G3
    wrap side ([array_elem_wrap_primop]) below. Lane 52 R3 (B3): the
    element kind is scope-sensitive. Inside the checked datum path
    ([element_read_in_checked_scope]) the declared USAGE decides
    first ([Transform_v3_helpers.elem_kind_of_decl]: BYTE-STRING /
    PAYMENT-KEY-HASH are bytes; INTEGER / POSIX-TIME are integers),
    the declared PIC second (X/A are bytes, anything else —
    including a missing PIC — is an integer), so the reader unwraps
    exactly what the datum gate proves there. Outside that path no
    gate constrains the element, so the reader keeps the legacy PIC
    rule — the pre-lane-52 answer — and programs without a checked
    table compile byte-identically to the base compiler. *)
let linkage_outer_and_chain ctx field
    (result : Field_resolver.resolution_result) =
  (* The record the resolution is parameterized by plus the
     declaration chain below it — the same match
     [linkage_result_chain] performs, keeping the outer record name
     the scope check anchors on. A bare record read ([field_path =
     []]) is not an element path, so it carries no scope. *)
  if result.field_path = [] then None
  else
    let same_path a b =
      List.length a = List.length b && List.for_all2 same_ident a b
    in
    let decls =
      Field_resolver.linkage_declarations ctx.linkage_records
        ctx.linkage_param_names field
    in
    List.find_map
      (fun (param_name, ancestors, path) ->
        if
          (not (same_ident param_name result.param_name))
          || not (same_path path result.field_path)
        then None
        else
          match ancestors with
          | [] -> None
          | outer :: rest_anc -> (
              let entries_opt =
                match linkage_entries_of_record ctx outer with
                | Some _ as found -> found
                | None -> (
                    (* An exploded root (TxInfo, script-info or datum
                       group as its own record): walk its own
                       subordinates. *)
                    match
                      Cabol_common.Linkage_role.find_group outer
                        ctx.linkage_records
                    with
                    | Some (_, _, subordinates) ->
                        Some subordinates
                    | None -> None)
              in
              match entries_opt with
              | None -> None
              | Some entries -> (
                  match List.rev path with
                  | [] -> None
                  | leaf :: _ -> (
                      match
                        walk_linkage_names entries (rest_anc @ [ leaf ]) []
                      with
                      | Some chain -> Some (outer, chain)
                      | None -> None))))
      decls

(** True iff an OCCURS-element read of the named operand binds a
    declaration the datum-boundary gate checks (lane 52 R3 B3): only
    LINKAGE resolutions through a checked record can be in scope —
    WORKING-STORAGE tables are never datum-checked, and neither are
    REDEFINES overlays, SELECT/SCRIPT-PARAMETER names, binder-held
    names or failed resolutions (those keep the legacy answer, as
    the read itself raises its own diagnostic there). A datum-held
    override reads the datum's own chain, exactly what the read
    binds. *)
let element_read_in_checked_scope ctx name_op =
  let field_name =
    match name_op with
    | Cabol_common.Ast.OpIdentifier id
    | Cabol_common.Ast.OpQualified (id, _)
    | Cabol_common.Ast.OpQualifiedMulti (id, _) ->
        Some id
    | _ -> None
  in
  let linkage_scope result field =
    match linkage_outer_and_chain ctx field result with
    | Some (outer, chain) ->
        Transform_v3_helpers.linkage_chain_in_checked_scope ctx ~outer
          chain
    | None -> false
  in
  match resolve_operand_decl ctx name_op with
  | D_bare (R_linkage result) -> (
      match field_name with
      | Some field -> linkage_scope result field
      | None -> false)
  | D_linkage_qual result -> (
      match field_name with
      | Some field -> linkage_scope result field
      | None -> false)
  | D_bare (R_override _) -> (
      match field_name with
      | None -> false
      | Some name -> (
          match override_holding_of ctx name with
          | H_linkage_item datum -> (
              match
                Field_resolver.find_field_hierarchical
                  ctx.linkage_records ctx.linkage_param_names datum
              with
              | Some result -> linkage_scope result datum
              | None -> false)
          | H_ws_item _ | H_alias _ | H_other -> false))
  | D_bare
      (R_ws _ | R_redefines _ | R_select _ | R_script_param _ | R_unknown)
  | D_ws_qual _
  | D_fault_field_not_found _ | D_fault_unresolved _ ->
      false

let array_elem_unwrap_primop ctx op =
  let scoped_kind name_op =
    let pic = cbl77_dispatch_pic ctx name_op in
    let declared = cbl77_dispatch_decl_type ctx name_op in
    let usage_first =
      Transform_v3_helpers.elem_kind_of_decl pic declared
    in
    let legacy =
      match pic with
      | Some p when String.contains p 'X' || String.contains p 'A' ->
          Transform_v3_helpers.EBytes
      | _ -> Transform_v3_helpers.EInt
    in
    if usage_first = legacy then usage_first
    else if element_read_in_checked_scope ctx name_op then usage_first
    else legacy
  in
  let elem_kind =
    match op with
    | OpArrayAccess (arr, _) ->
        Some (scoped_kind (Cabol_common.Ast.OpIdentifier arr))
    | OpQualifiedArray (field, record, _) ->
        Some
          (scoped_kind (Cabol_common.Ast.OpQualified (field, record)))
    | _ -> None
  in
  match elem_kind with
  | None -> None
  | Some Transform_v3_helpers.EBytes -> Some PUnBData
  | Some Transform_v3_helpers.EInt -> Some PUnIData

(** Wrap-side sibling of [array_elem_unwrap_primop] (DEBT-CBL-DATA-
    ARRAY-REMAINDER G3). Returns [Some primop] exactly when [op] reads
    an OCCURS element, where [primop] is the [PIData]/[PBData]
    constructor that stores a native scalar into an element of the
    array's declared PIC ([PBData] for PIC X/A, [PIData] otherwise,
    including a missing PIC). Delegates the element-kind decision to
    [array_elem_unwrap_primop] itself — there is exactly one PIC
    rule — mapping the unwrap primop to its dual wrap constructor,
    the same bytes→B / else→I convention as
    [Transform_perf.wrap_as_data]. [None] for anything that is not an
    array element. G3 single-binding rule (R8 F1 audit): this helper
    is NEW in this lane, so a multiply-bound array name takes the
    BASE code of the write site — [None], whose caller keeps the base
    [PIData] default (base [ListUpdate.update_at_index] wraps
    [iData]); a single-binding name takes the new PIC rule. Ambiguous
    array names never reach here: the reference pre-pass and the seam
    raise CBL-77 first. *)
let array_elem_wrap_primop ctx op =
  let exempt =
    match op with
    | OpArrayAccess (arr, _) -> is_cbl62_exempt ctx arr
    | OpQualifiedArray (field, _, _) -> is_cbl62_exempt ctx field
    | _ -> false
  in
  if exempt then None
  else
    match array_elem_unwrap_primop ctx op with
    | Some PUnBData -> Some PBData
    | Some _ -> Some PIData
    | None -> None

(** Refuse an unsubscripted table-field reference at an element-value
    position, consuming a RETURNED kind (never a re-derived one): the
    kind the call that produced the term returned. No-op unless the
    kind is a table; otherwise raises the located CBL-62 diagnostic at
    the reference ([~loc]) or, failing that, at the enclosing
    statement. [K_unknown] never refuses. Multiply-bound names never
    refuse: the single-binding filter is enforced here as well, so no
    CBL-62 site consults declarations on its own. *)
let refuse_returned_kind ctx ?loc name = function
  | K_table (occurs_name, count) ->
      if is_cbl62_exempt ctx name then ()
      else raise_cbl62 ctx ?loc name occurs_name count
  | K_element | K_unknown -> ()

(** Check-only CBL-62 classification of one operand: the same kinds
    [transform_operand]'s element arms consume, without building any
    term (no fresh variables, so a pre-pass never renumbers later
    UPLC) — resolved through the shared [resolve_operand_decl] (B4:
    ONE resolution, without exceptions), so a qualification fault
    keeps the lowering's own diagnostic (never CBL-62) and every
    other shape consumes exactly the kind the read uses. Used where
    operands are classified once, before the lowering that also
    classifies them — the CALL USING pre-pass
    ([Transform.transform_call_stmt]), whose dynamic dispatch chain
    must not swallow the refusal. Nested FUNCTION arguments take the
    same whole-list classification as the FUNCTION surface
    ([function_list_positions]); subscripted reads check their
    indices only (the array/group name reads whole). *)
let rec refuse_operand_element ctx ?loc op =
  let loc =
    match loc with
    | Some _ -> loc
    | None -> resolve_operand_loc ctx op
  in
  (* CBL-77 (decision A4): an ambiguous reference is refused here —
     before the CBL-62 classification below on the same operand. *)
  check_cbl77_operand ctx ?loc op;
  match op with
  | OpIdentifier id -> (
      match resolve_operand_decl ctx op with
      | D_bare _ ->
          refuse_returned_kind ctx ?loc id (binding_kind_of ctx id)
      | D_linkage_qual _ | D_ws_qual _ | D_fault_field_not_found _
      | D_fault_unresolved _ ->
          (* Unreachable: a bare identifier always resolves [D_bare]. *)
          ())
  | OpQualified (field, _record) -> (
      match resolve_operand_decl ctx op with
      | D_linkage_qual result ->
          refuse_returned_kind ctx ?loc field
            (kind_of_linkage_result ctx field result)
      | D_ws_qual chain ->
          refuse_returned_kind ctx ?loc field
            (if is_cbl62_exempt ctx field then K_unknown
             else kind_of_mark (classify_chain chain))
      | D_fault_field_not_found _ | D_fault_unresolved _ ->
          (* The lowering raises its own qualification diagnostic. *)
          ()
      | D_bare _ ->
          (* The gate failed: the read falls back to the bare
             identifier, and so does the check. *)
          refuse_returned_kind ctx ?loc field (binding_kind_of ctx field))
  | OpQualifiedMulti (field, _records) -> (
      match resolve_operand_decl ctx op with
      | D_linkage_qual result ->
          refuse_returned_kind ctx ?loc field
            (kind_of_linkage_result ctx field result)
      | D_ws_qual chain ->
          refuse_returned_kind ctx ?loc field
            (if is_cbl62_exempt ctx field then K_unknown
             else kind_of_mark (classify_chain chain))
      | D_fault_unresolved _ ->
          (* The lowering raises its own qualification diagnostic. *)
          ()
      | D_fault_field_not_found _ | D_bare _ ->
          (* No matching qualified item: the read falls back to the
             bare identifier, and so does the check. *)
          refuse_returned_kind ctx ?loc field (binding_kind_of ctx field))
  | OpFunctionCall (fname, args) -> (
      let whole =
        match
          Cabol_validation.Type_checker.function_list_positions fname
            (List.length args)
        with
        | None -> []
        | Some ps -> ps
      in
      List.iteri
        (fun i arg ->
          if List.mem i whole then ()
          else refuse_operand_element ctx arg)
        args)
  | OpArrayAccess (_, indices) | OpQualifiedArray (_, _, indices) ->
      List.iter (refuse_operand_element ctx) indices
  | OpLiteral _ | OpInteger _ | OpBool _ | OpDecimal _ -> ()

(** The bare spelling an operand reads ([None] for non-identifier
    operands). Shared by the override-holding lookups, which are
    keyed by the overridden spelling. *)
let operand_field_name op =
  match op with
  | Cabol_common.Ast.OpIdentifier id -> Some id
  | Cabol_common.Ast.OpQualified (field, _)
  | Cabol_common.Ast.OpQualifiedMulti (field, _) ->
      Some field
  | _ -> None

(** Whether the operand is an unsubscripted WORKING-STORAGE table
    read at a whole-table position: the read resolves to a WS table
    declaration through the shared [resolve_operand_decl] (the same
    resolution the read itself uses), whose term is a UPLC [list data]
    ([build_var_init_list], G1). Such a read is not yet a Data value,
    so Data lifts ([lift_data_arg], [lift_operand_to_data]) wrap it
    with [listData] instead of the scalar lift. LINKAGE table reads
    are already Data (script-context datum) and pass through via the
    existing [already_data] arms; scalars, overrides, accumulators,
    REDEFINES aliases, script parameters and unknown names keep the
    base lift exactly. Nested FUNCTION calls keep the base wrapping
    (their Data results wrap exactly as at base). This function is NEW
    in this lane (G1): a multiply-bound name takes the BASE code of
    the lift — the scalar lift, own OCCURS included (base has no
    [listData] wrap anywhere) — while a single-binding name takes the
    new list lift. *)
let whole_read_is_ws_list ctx op =
  (* B4: whole-table list-ness consumes the shared resolution — the
     same binding the read uses — never a second resolver. A hybrid
     PERFORM parameter or loop accumulator holds its WS item's own
     value: list-ness follows the item ([override_holding_of], R8
     F3). Fault resolutions raise in the lowering before any lift
     consults this, so they answer false here. *)
  let ws_table name chain =
    if is_cbl62_exempt ctx name then false
    else classify_chain chain <> None
  in
  let holding_table name =
    match override_holding_of ctx name with
    | H_ws_item chain -> ws_table name chain
    | H_linkage_item _ | H_alias _ | H_other -> false
  in
  match resolve_operand_decl ctx op with
  | D_bare (R_ws chain) -> (
      match operand_field_name op with
      | Some name -> ws_table name chain
      | None -> false)
  | D_ws_qual chain -> (
      match operand_field_name op with
      | Some name -> ws_table name chain
      | None -> false)
  | D_bare (R_override _) -> (
      match operand_field_name op with
      | Some name -> holding_table name
      | None -> false)
  | _ -> false

(** Find a group declaration by name: WORKING-STORAGE last match in
    pre-order (the bare-name binding semantics above), else LINKAGE
    first match in pre-order. *)
let find_group_desc ctx group_name =
  let rec scan_ws_last entries acc =
    List.fold_left
      (fun acc entry ->
        match entry.node with
        | DataDescription desc ->
            let acc =
              if same_ident desc.name group_name then Some desc else acc
            in
            scan_ws_last desc.subordinates acc
        | ConditionName _ -> acc)
      acc entries
  in
  let rec scan_linkage_first entries =
    match entries with
    | [] -> None
    | entry :: rest -> (
        match entry.node with
        | DataDescription desc when same_ident desc.name group_name ->
            Some desc
        | DataDescription desc -> (
            let rec scan_subs subs =
              match subs with
              | [] -> scan_linkage_first rest
              | sub :: subs_rest -> (
                  match sub.node with
                  | DataDescription _ -> (
                      match scan_linkage_first [sub] with
                      | Some _ as found -> found
                      | None -> scan_subs subs_rest)
                  | ConditionName _ -> scan_subs subs_rest)
            in
            scan_subs desc.subordinates)
        | ConditionName _ -> scan_linkage_first rest)
  in
  match scan_ws_last ctx.working_storage_entries None with
  | Some _ as found -> found
  | None ->
      List.find_map
        (fun (_, _, entries) -> scan_linkage_first entries)
        ctx.linkage_records

(** [table_field_under_group ctx group_name leaf_name]:
    [Some (occurs_name, count)] when [leaf_name] names a table field
    under the [group_name] declaration (the leaf itself described with
    OCCURS, or subordinate to an OCCURS item at or below the group).
    Used for MOVE CORRESPONDING pairs, whose leaves are read and
    written through qualified bindings rather than bare names, so the
    bare-name mirror above does not apply. *)
let table_field_under_group ctx group_name leaf_name =
  match find_group_desc ctx group_name with
  | None -> None
  | Some group ->
      let mark desc =
        match desc.occurs with
        | Some (n, _) when n > 0 -> Some (desc.name, Some n)
        | _ when desc.occurs_dynamic -> Some (desc.name, None)
        | _ -> None
      in
      let classify desc nearest =
        match mark desc with
        | Some _ as found -> found
        | None -> nearest
      in
      let nearest_below desc nearest =
        match mark desc with
        | Some _ as found -> found
        | None -> nearest
      in
      let rec scan entries nearest acc =
        List.fold_left
          (fun acc entry ->
            match entry.node with
            | DataDescription desc ->
                let acc =
                  if same_ident desc.name leaf_name then
                    classify desc nearest
                  else acc
                in
                scan desc.subordinates (nearest_below desc nearest) acc
            | ConditionName _ -> acc)
          acc entries
      in
      let seed = mark group in
      scan group.subordinates seed None

(** [first_table_field_in_group ctx group_name]:
    [Some (field_name, occurs_name, count)] for the first table-field
    item in pre-order under the named group — the group itself when it
    is a table field (flat OCCURS leaf or OCCURS group), else the first
    contained table field. Multiply-bound names are skipped (they never
    refuse under the single-binding rule), so the scan continues past
    them — below an exempt item and on to later siblings — for a
    single-binding table field. [None] when the group neither is nor
    contains a non-exempt table field. Used for group-MOVE operands,
    which move table fields without subscripts: the diagnostic names
    the field and its nearest OCCURS item. *)
let first_table_field_in_group ctx group_name =
  match find_group_desc ctx group_name with
  | None -> None
  | Some group ->
      let mark desc =
        match desc.occurs with
        | Some (n, _) when n > 0 -> Some (desc.name, Some n)
        | _ when desc.occurs_dynamic -> Some (desc.name, None)
        | _ -> None
      in
      let classify desc nearest =
        match mark desc with
        | Some (item, count) -> Some (desc.name, item, count)
        | None -> (
            match nearest with
            | Some (g, n) -> Some (desc.name, g, n)
            | None -> None)
      in
      let nearest_below desc nearest =
        match mark desc with
        | Some _ as found -> found
        | None -> nearest
      in
      let rec first desc nearest =
        let below nearest =
          let nearest' = nearest_below desc nearest in
          List.find_map
            (fun entry ->
              match entry.node with
              | DataDescription sub -> first sub nearest'
              | ConditionName _ -> None)
            desc.subordinates
        in
        match classify desc nearest with
        | Some (name, _, _) when is_cbl62_exempt ctx name -> below nearest
        | (Some _ as found) -> found
        | None -> below nearest
      in
      first group None

(** Refuse a group operand that is or contains a table field (group
    MOVE): no-op for plain groups; otherwise the located CBL-62
    diagnostic naming the first table-field item (the group itself when
    it is a table field, else the first contained one). Multiply-bound
    names never refuse (single-binding rule): the filter sits here so
    this MOVE path never consults declarations on its own. A name bound
    as a genuine iteration variable reads and writes the loop binder,
    never table storage, so it is not a table reference; a
    pattern-bound name whose read uses the arm TLet's scalar shadow is
    not one either. A loop accumulator threaded for a table still
    denotes that table. *)
let refuse_group_operand ctx ?loc group_name =
  (* CBL-77 (decision A4): an ambiguous group name is refused here —
     before the CBL-62 group-operand check below. *)
  check_cbl77_bare ctx ?loc group_name;
  if is_cbl62_exempt ctx group_name then ()
  else if is_iteration_binder ctx group_name then ()
  else if pattern_reads_scalar_shadow ctx group_name then ()
  else
    match resolve_bare_decl ctx group_name with
    | R_select _ -> ()
    | R_override _ | R_redefines _ | R_script_param _ | R_linkage _
    | R_ws _ | R_unknown -> (
        match first_table_field_in_group ctx group_name with
        | None -> ()
        | Some (field, occurs_name, count) ->
            raise_cbl62 ctx ?loc field occurs_name count)

(** [(field, occurs_name, count)] when [chain] resolves to a
    subordinate table field — an element read. [None] for an OCCURS
    (or OCCURS DYNAMIC) item itself (DISPLAY of such a name traces the
    whole list) and for non-tables. *)
let subordinate_table_field name chain =
  match classify_chain chain with
  | None -> None
  | Some (occurs_name, count) -> (
      match List.rev chain with
      | item :: _ -> (
          match item.occurs with
          | Some (n, _) when n > 0 -> None
          | _ when item.occurs_dynamic -> None
          | _ -> Some (name, occurs_name, count))
      | [] -> None)

(** Refuse one resolved chain at a DISPLAY position when it is a
    subordinate table field. Multiply-bound names never refuse. *)
let refuse_display_chain ctx ?loc name chain =
  if is_cbl62_exempt ctx name then ()
  else
    match subordinate_table_field name chain with
    | None -> ()
    | Some (field, occurs_name, count) ->
        raise_cbl62 ctx ?loc field occurs_name count

(** CBL-62 for DISPLAY operands: DISPLAY traces one UPLC value. A name
    denoting an OCCURS item itself (a flat OCCURS leaf or an OCCURS
    group) traces the whole list (legal, as at base); an unsubscripted
    subordinate table-field reference (bare or qualified, WS or
    LINKAGE) reads one element and is refused. Subscripted reads,
    calls and literals trace values and stay legal. *)
let refuse_display_operand ctx ?loc op =
  let loc =
    match loc with
    | Some _ -> loc
    | None -> resolve_operand_loc ctx op
  in
  let refuse_bare name =
    if is_iteration_binder ctx name then ()
    else
      match bare_decl_chain ctx name with
      | Some chain -> refuse_display_chain ctx ?loc name chain
      | None -> ()
  in
  match op with
  | Cabol_common.Ast.OpIdentifier id -> refuse_bare id
  | Cabol_common.Ast.OpQualified (field, record) -> (
      match
        Field_resolver.resolve_qualified_field ctx.linkage_records
          ctx.linkage_param_names field [ record ]
      with
      | Some result -> (
          match linkage_result_chain ctx field result with
          | Some chain -> refuse_display_chain ctx ?loc field chain
          | None -> ())
      | None -> (
          match ws_qualified_chain ctx record field with
          | Some chain -> refuse_display_chain ctx ?loc field chain
          | None -> refuse_bare field))
  | Cabol_common.Ast.OpQualifiedMulti (field, records) -> (
      match
        Field_resolver.resolve_qualified_field ctx.linkage_records
          ctx.linkage_param_names field records
      with
      | Some result -> (
          match linkage_result_chain ctx field result with
          | Some chain -> refuse_display_chain ctx ?loc field chain
          | None -> ())
      | None -> (
          match ws_qualified_multi_chain ctx field records with
          | Some chain -> refuse_display_chain ctx ?loc field chain
          | None -> refuse_bare field))
  | _ -> ()

(** A whole-table position opting out of the CBL-62 element check
    (checked by default): the operand is taken as one UPLC value
    rather than one table element, so an unsubscripted table field
    stays legal. Each constructor names the reason at the call site.
    Positions that never pass through [transform_operand] need no
    opt-out: the SEARCH/SEARCH ALL table name (resolved through
    [find_occurs_count]), LENGTH OF and the CONTAINS/IN list (opened
    through [Transform_v3_helpers.with_iter_list]), MAP-OF names, the
    INSPECT tallying target (counted as a whole list), and subscripted
    element reads ([OpArrayAccess]/[OpQualifiedArray]). *)
type whole_reason =
  | Display_occurs  (** DISPLAY trace of an OCCURS item itself *)
  | List_param of string  (** whole-list FUNCTION parameter of builtin [string] *)
  | Data_any of string
      (** any-Data FUNCTION parameter of builtin [string]: the parameter
          accepts ANY Data value (SERIALISE-DATA, EQ-DATA, LIST-DATA
          items), so a whole table is one legal value there *)

(** Transform an identifier that might be a field access or REDEFINES.

    Resolution order (the real scope order of the read, innermost
    first):
    1. {!Transform_context.context.local_overrides} — loop accumulators
       and other transform-local bindings that must shadow LINKAGE
       fields with the same COBOL name (each carrying the kind
       recorded when installed).
    2. REDEFINES — a narrowing extraction over the base field, or the
       base's own term and kind when the window covers the whole field.
    3. SCRIPT-PARAMETERS binders.
    4. LINKAGE hierarchical field resolution.
    5. SELECT-bound scalars (inside the WS TLets, outside the
       preamble).
    6. WORKING-STORAGE declaration, else the [lookup_var] / raw
       identifier fallback. *)
(** {2 MC per-purpose gate on the ScriptInfo identity names (R3 minting wave)}

    The V3 preamble binds each purpose's ScriptInfo identity name —
    [generate_v3_preamble]'s [with_scriptinfo] arms: CURRENT-POLICY-ID
    under Minting, CURRENT-SPENDING-UTXO under Spending,
    CURRENT-STAKE-CRED under Rewarding, CURRENT-CERTIFICATE /
    CURRENT-CERT-INDEX under Certifying, CURRENT-VOTER under Voting,
    CURRENT-PROPOSAL / CURRENT-PROPOSAL-INDEX under Proposing. The
    declared purpose decides which of the names exist.

    A bare reference to a name another purpose owns used to fall
    through [lookup_var]'s identity fallback into a free CPS variable
    and die in the backend as "[BE-CPS-WF] Free variable in CPS
    (compiler bug)" — fail-closed, but a diagnostic that told the user
    the program was fine and the compiler broken. The gate refuses the
    spelling at the identifier itself, located at the referencing
    statement and naming the owning purpose — the same law the CALL
    layer enforces for reward-credential (xr_require_rewarding) and the
    I-C own-identity forms (ic_require_own_identity_purpose): identity
    is context-derived only (FAM-2), and a wrong-purpose identity read
    is a compile-time located reject, never a substitution. *)

let purpose_spelling = function
  | Spending -> "SPENDING"
  | Minting -> "MINTING"
  | Certifying -> "CERTIFYING"
  | Rewarding -> "REWARDING"
  | Voting -> "VOTING"
  | Proposing -> "PROPOSING"

(* Title-case owner spelling in the parenthetical, matching the
   xr_require_rewarding diagnostic convention ("… exists only in
   Rewarding ScriptInfo"). *)
let purpose_spelling_title = function
  | Spending -> "Spending"
  | Minting -> "Minting"
  | Certifying -> "Certifying"
  | Rewarding -> "Rewarding"
  | Voting -> "Voting"
  | Proposing -> "Proposing"

(* Canonical spelling (the preamble binds these uppercased), owning
   purpose, and the short description the diagnostic carries. *)
let scriptinfo_name_purposes : (string * script_purpose * string) list =
  [ ("CURRENT-POLICY-ID", Minting, "policy id");
    ("CURRENT-SPENDING-UTXO", Spending, "spent UTXO reference");
    ("CURRENT-STAKE-CRED", Rewarding, "stake credential");
    ("CURRENT-CERTIFICATE", Certifying, "governed certificate");
    ("CURRENT-CERT-INDEX", Certifying, "certificate index");
    ("CURRENT-VOTER", Voting, "voter");
    ("CURRENT-PROPOSAL", Proposing, "governance proposal");
    ("CURRENT-PROPOSAL-INDEX", Proposing, "proposal index"); ]

let require_scriptinfo_name_purpose ctx id =
  let want = String.uppercase_ascii id in
  match
    List.find_map
      (fun (name, owner, desc) ->
         if want = name then Some (owner, desc) else None)
      scriptinfo_name_purposes
  with
  | None -> ()
  | Some (owner, desc) -> (
      match ctx.script_purpose with
      | Named _ when owner = lowering_purpose ctx -> ()
      | Named _ ->
          Error.raise_located !Utils.current_stmt_loc
            (Printf.sprintf
               "%s requires SCRIPT-PURPOSE. %s. (the %s exists only in %s \
                ScriptInfo); %s ScriptInfo carries no %s"
               want (purpose_spelling owner) desc
               (purpose_spelling_title owner)
               (purpose_spelling (lowering_purpose ctx))
               desc)
      | No_context when is_r1 ctx ->
          Error.raise_located !Utils.current_stmt_loc
            (Printf.sprintf
               "%s is a purpose-specific ScriptInfo name, but this program \
                declares no SCRIPT-PURPOSE and no LINKAGE context (R1), so \
                it cannot read the script info."
               want)
      | No_context when owner = Spending -> ()
      | No_context ->
          Error.raise_located !Utils.current_stmt_loc
            (Printf.sprintf
               "%s requires SCRIPT-PURPOSE. %s. (the %s exists only in %s \
                ScriptInfo); Spending ScriptInfo carries no %s"
               want (purpose_spelling owner) desc
               (purpose_spelling_title owner)
               desc)
      | Any_purpose when ctx.in_scriptinfo_match -> ()
      | Any_purpose ->
          Error.raise_located !Utils.current_stmt_loc
            (Printf.sprintf
               "%s requires SCRIPT-PURPOSE. %s. (the %s exists only in %s \
                ScriptInfo); under SCRIPT-PURPOSE. ANY. a purpose-specific \
                name is allowed only inside an EVALUATE MATCHING \
                <script-info item> WHEN CONSTR arm."
               want (purpose_spelling owner) desc
               (purpose_spelling_title owner)))

(** M2 R1: names an R1 program (no paragraph, no LINKAGE context)
    may still read: working-storage items (any nesting), condition
    names, transform-local bindings, SELECT constants, and paragraph
    names. Anything else is a ledger read (or a typo for one) and
    fails closed with a located error instead of a backend free
    variable. *)
let r1_known_names ctx =
  let names = Hashtbl.create 64 in
  let add name = Hashtbl.replace names (String.uppercase_ascii name) () in
  let rec walk_entries entries =
    List.iter
      (fun entry ->
        match entry.node with
        | DataDescription desc ->
            add desc.name;
            walk_entries desc.subordinates
        | ConditionName cn -> add cn.cn_name)
      entries
  in
  walk_entries ctx.working_storage_entries;
  List.iter (fun (name, _) -> add name) ctx.condition_values;
  List.iter (fun (name, _) -> add name) ctx.local_overrides;
  List.iter (fun (name, _) -> add name) ctx.redefines;
  List.iter (fun (name, _) -> add name) ctx.vars;
  List.iter add ctx.select_utxo_names;
  List.iter add ctx.select_script_names;
  List.iter add ctx.paragraph_names;
  names

(** M2 R1: undeclared names that spell the canonical LINKAGE shape.
    Statement-bound locals such as SEARCH indexes are never declared
    as data items, so the gate below must not fire on every unknown
    name — only on these ledger spellings. *)
let r1_ledger_shaped_name id =
  let want = String.uppercase_ascii id in
  want = "TX-INFO" || want = "TXINFO" || want = "REDEEMER"
  || want = "SCRIPT-INFO" || want = "SCRIPT-CONTEXT"
  || String.ends_with ~suffix:"-INFO" want
  (* C-5: the raw argument is the lambda parameter [ctx], and the
     preamble binds its pieces under [v3...] names. With no purpose
     there is no context, so a declared item is the only way to own
     these names. *)
  || want = "CTX" || String.starts_with ~prefix:"V3" want

(** M2 R1: a resolved LINKAGE read under R1 is a located error. *)
let r1_reject_linkage_read ctx what =
  if is_r1 ctx then
    Error.raise_located !Utils.current_stmt_loc
      (Printf.sprintf
         "%s is a LINKAGE field, but this program declares no \
          SCRIPT-PURPOSE and no LINKAGE context (R1), so it cannot read \
          the ledger."
         what)

(** C-1: a qualified LINKAGE name that cannot resolve is a located
    error, never a read of some other declaration. *)
let qualification_unresolved what =
  Error.raise_located !Utils.current_stmt_loc
    (Printf.sprintf
       "Field not found in linkage records: %s (no declaration of the \
        field has the qualifying LINKAGE item(s) as ancestors)"
       what)

(** The same refusal for a name that resolves to a LINKAGE record: the
    typed [FieldNotFound] (pinned by reg_WOB_hygiene) with the source
    position appended, so the diagnostic is located. *)
let field_not_found_located what =
  let where =
    match !Utils.current_stmt_loc with
    | Some (loc : Cabol_common.Ast.loc) ->
        (* D4 (user decision 2026-10-27): printed column is 1-based. *)
        Printf.sprintf " (at %s:%d:%d)" loc.filename loc.line_start
          (loc.col_start + 1)
    | None -> ""
  in
  Error.raise (FieldNotFound (what ^ where))

(** R1 closed-world gate for names that fall through to [lookup_var]:
    a ledger-shaped name no declaration owns is a located error, never
    a backend free variable. Shared by the [R_ws] and [R_unknown]
    arms below. *)
let reject_r1_ledger_fallback ctx id =
  if is_r1 ctx && r1_ledger_shaped_name id
     && not (Hashtbl.mem (r1_known_names ctx) (String.uppercase_ascii id))
  then
    Error.raise_located !Utils.current_stmt_loc
      (Printf.sprintf
         "%s is not declared, and this program declares no \
          SCRIPT-PURPOSE and no LINKAGE context (R1), so it cannot \
          read the ledger (transaction, redeemer or script info)."
         id)

(** Transform arithmetic operator to CPS primop *)
let transform_arith_op = function
  | Add -> PAdd
  | Subtract -> PSub
  | Multiply -> PMul
  | Divide -> PDiv

(** Check if an arithmetic expression leaf carries a Plutus [Data]
    representation, requiring [UnIData] unwrap before use in integer
    builtins.

    - LINKAGE identifiers and qualified fields resolve through V3
      ScriptContext and arrive as [Data].
    - Array element reads via [OpArrayAccess] produce [Data] values
      regardless of LINKAGE / WS origin: LINKAGE OCCURS lists are
      already [List Data], and WS OCCURS arrays are initialized as
      [List Data] by [build_data_list_init]. *)
let is_linkage_field_expr ctx expr =
  match expr.node with
  | AEOperand (OpIdentifier id) ->
      (* #160 — if id is in local_overrides (a PERFORM accumulator
         that already had its LINKAGE Data initial unwrapped to
         Integer/ByteString before the lambda call), it is NOT
         Data anymore inside this scope. Avoid wrapping it again
         with UnIData / UnBData. *)
      not (List.mem_assoc id ctx.local_overrides)
      && (id = "CURRENT-POLICY-ID"
          || Field_resolver.find_field_hierarchical
               ctx.linkage_records ctx.linkage_param_names id <> None)
  | AEOperand (OpQualified (field, record)) ->
      Field_resolver.resolve_qualified_field
        ctx.linkage_records ctx.linkage_param_names field [record] <> None
  | AEOperand (OpQualifiedMulti (field, records)) ->
      Field_resolver.resolve_qualified_field
        ctx.linkage_records ctx.linkage_param_names field records <> None
  | AEOperand (OpArrayAccess (_, _)) -> true
  | AEOperand (OpQualifiedArray (_, _, _)) -> true
      (* Lane 70 (Q1): a qualified subscripted read yields the same
         Data element the unqualified read of the selected declaration
         yields (a LINKAGE list element, or a WS list element — every
         OCCURS list holds Data at either origin), so consumers unwrap
         it exactly like the unqualified form. *)
  | _ -> false

(** M4: under Minting, the declared payload child (e.g.
    POLICY-SYMBOL) denotes the currency symbol — a bytestring —
    exactly like CURRENT-POLICY-ID. *)
let is_minting_payload_symbol ctx id =
  match ctx.script_purpose with
  | Named Minting -> (
      match ctx.linkage_pieces.datum with
      | Some datum -> same_ident id datum
      | None -> false)
  | _ -> false

(** [is_bytestring_expr] lives next to the CBL-66/67/68 seam below,
    but it is NOT one of the checks: it is the base comparison-kind
    dispatch (picture-based, verbatim), kept so unrefused programs
    lower exactly as at base (controller decision fecheck-r4 3:
    [KUnknown] on either side is base behavior — including dispatch).
    The CBL-67 refusal decision itself routes through the seam
    ([operand_check_kind]); this predicate only fires after the
    checks stay silent. *)
let is_txoutref_data_expr ctx expr =
  match expr.node with
  | AEOperand (OpIdentifier id) ->
      id = "CURRENT-SPENDING-UTXO" || List.mem id ctx.select_utxo_names
  | _ -> false

(** Optionally wrap a variable with UnIData if it holds a Data value *)
let maybe_unwrap_int needs_unwrap var_name body =
  if needs_unwrap then
    let unwrapped = fresh_var (var_name ^ "_int") in
    bind_primop PUnIData [TVar var_name] unwrapped (body unwrapped)
  else
    body var_name

(** Optionally wrap a variable with UnBData if it holds a Data
    [B bytes] value. Symmetric to [maybe_unwrap_int]; used by the
    bytestring branch of [CondCompare] so LINKAGE PIC X fields
    compared with [PEqualsByteString] get their Data wrapping
    stripped (#135). *)
let maybe_unwrap_bs needs_unwrap var_name body =
  if needs_unwrap then
    let unwrapped = fresh_var (var_name ^ "_bs") in
    bind_primop PUnBData [TVar var_name] unwrapped (body unwrapped)
  else
    body var_name


(** True when [id] is registered as a REDEFINES of some base field. *)
let is_redefines_field ctx id = List.mem_assoc id ctx.redefines

(** CBL-57 (user decision 2026-10-24): ONE RESOLUTION for write
    targets, shared by every write-lowering site.

    [classify_write_target ctx name] decides what storage a write to
    [name] lands on, with exactly the resolution the lowering uses:

    - [Local]: bound by a flow-local override
      ([ctx.local_overrides], checked with the same case-sensitive
      assoc [transform_identifier] uses) — genuine iteration binders
      (SEARCH index, MAP key/value, tracked in
      [ctx.iteration_binders]) shadow consistently within the body;
      loop accumulators and the linkage-leaf read cache also sit here
      but are lost-write vehicles when they denote LINKAGE storage.
    - REDEFINES names follow the chain first (same case-sensitive
      assoc, cycle-guarded), exactly like [transform_identifier] and
      [redefines_splice_write]: a WS alias over WS storage stays a WS
      write; a WS alias over LINKAGE storage resolves to the LINKAGE
      base.
    - [WorkingStorage]: a WORKING-STORAGE item of that name — the same
      entries [Transform_perf.build_var_init_list] binds in the
      preamble, which the lowering's [TLet]/loop bindings shadow by
      spelling (the binding [lookup_var] would consult resolves to
      that same spelling).
    - [Linkage base]: no local or WS binding; the write would fall back
      to the LINKAGE item — the binding that is silently lost, since
      later reads resolve through the script-context field chain
      again. [base] is the LINKAGE spelling reached (an alias message
      when it differs from the written name).
    - [Undeclared]: denoted nowhere; the lowering binds a variable
      reads resolve identically — allowed, as before.

    Two rules share this resolution. Writes the lowering binds
    through the WS-only [lookup_var] (INSPECT TALLYING counter and
    REPLACING target, PERFORM VARYING counter, SET 88 parent) are
    WS-first: a WS item of that name is a WS write, allowed even when
    a LINKAGE item shares the spelling (the review's INSPECT WS-shadow
    probes compile and evaluate correctly at base). Every other
    value-write position ([check_plain_write_target]) refuses when the
    REDEFINES-followed name denotes a LINKAGE item: plain reads
    resolve a WS/LINKAGE collision LINKAGE-first (measured at base: a
    shadowed write is invisible to the later read), so WS membership
    does not save a plain write. Genuine iteration binders are exempt
    (the review's search_local_write / map_local_write probes).

    Because every write site calls the checks below with the live
    lowering context — overrides and iteration binders included — the
    refusal and the lowering cannot disagree.

    Note on [ctx.vars]: that table stays empty through the whole
    lowering pipeline ([lookup_var] is the identity fallback there),
    so WS membership is tested against the preamble-bound entries
    below, not against [ctx.vars]. *)
type write_storage =
  | Local
  | WorkingStorage
  | Linkage of string
  | Undeclared

(** True when [id] names a WORKING-STORAGE item: every DataDescription
    entry (recursing into subordinates, as [build_var_init_list] does
    when it binds the preamble), compared case-insensitively like
    [lookup_var]. Condition (88) names are not storage and are
    skipped, as in the preamble. *)
let ws_entry_exists ctx id =
  let want = String.uppercase_ascii id in
  let rec walk entries =
    List.exists
      (fun entry ->
        match entry.node with
        | DataDescription desc ->
            String.uppercase_ascii desc.name = want
            || walk desc.subordinates
        | ConditionName _ -> false)
      entries
  in
  walk ctx.working_storage_entries

(** Follow the REDEFINES chain exactly like [transform_identifier] and
    [redefines_splice_write] (same case-sensitive assoc, cycle-guarded):
    a WS alias over WS storage stays a WS write; a WS alias over LINKAGE
    storage resolves to the LINKAGE base. *)
let follow_redefines ctx id =
  let rec follow seen name =
    match List.assoc_opt name ctx.redefines with
    | Some (_base_field, info) ->
        let base = info.Redefines_types.base_field in
        let upper = String.uppercase_ascii base in
        if List.mem upper seen then name else follow (upper :: seen) base
    | None -> name
  in
  follow [] id

(** The LINKAGE spelling [name] denotes (after REDEFINES-following),
    or [None] when it denotes no LINKAGE item. *)
let linkage_base_of ctx name =
  let base = follow_redefines ctx name in
  match
    Field_resolver.find_field_hierarchical ctx.linkage_records
      ctx.linkage_param_names base
  with
  | Some _ -> Some base
  | None -> None

let classify_write_target ctx id =
  let rec follow seen name =
    match List.assoc_opt name ctx.local_overrides with
    | Some _ -> Local
    | None -> (
        match List.assoc_opt name ctx.redefines with
        | Some (_base_field, info) ->
            let base = info.Redefines_types.base_field in
            let upper = String.uppercase_ascii base in
            if List.mem upper seen then Undeclared
            else follow (upper :: seen) base
        | None ->
            if ws_entry_exists ctx name then WorkingStorage
            else
              match
                Field_resolver.find_field_hierarchical
                  ctx.linkage_records
                  ctx.linkage_param_names name
              with
              | Some _ -> Linkage name
              | None -> Undeclared)
  in
  follow [] id

(** [write_operand_loc ctx ~target] is the [target]-th written-operand
    location of the innermost statement: by physical identity of the
    statement node first ([!Utils.current_stmt_node], which
    [transform_stmt] and the direct PERFORM lowering paths set for the
    statement they lower, keyed into [ctx.cbl57_span_stmts]) — two
    COPY-expansions of one copybook line share one structural location
    but are distinct nodes, so identical locations from different
    expansions cannot collide. Desugaring re-keys each rebuilt
    statement's entry to the rebuilt node (see [Desugar]), so rebuilt
    statements resolve to their own entry here — the "operand's own
    location from the rebuilt statement". Falls back to the statement
    location lookup ([!Utils.current_stmt_loc] into [ctx.cbl57_spans])
    only when exactly one recorded statement has that location (an
    ambiguous key shared by several expansions must never resolve to
    another expansion's entry), then to the statement location when the
    parser recorded no entry (a form without refusal-consumed
    positions), and to [dummy_loc] when no statement is being lowered:
    the refusal stays located either way. *)
let write_operand_loc ctx ~target =
  let stmt_loc =
    match !Utils.current_stmt_loc with
    | Some l -> l
    | None -> dummy_loc
  in
  let by_node =
    match !Utils.current_stmt_node with
    | None -> None
    | Some stmt -> (
        match
          List.find_opt (fun (n, _) -> n == stmt) ctx.cbl57_span_stmts
        with
        | None -> None
        | Some (_, locs) -> List.nth_opt locs target)
  in
  match by_node with
  | Some l -> l
  | None -> (
      match List.filter (fun (l, _) -> l = stmt_loc) ctx.cbl57_spans with
      | [ (_, locs) ] -> (
          match List.nth_opt locs target with
          | Some l -> l
          | None -> stmt_loc)
      | _ -> stmt_loc)

let linkage_refusal_message ~written ~linkage =
  if same_ident written linkage then
    Printf.sprintf
      "%s is a LINKAGE item (read-only transaction input); MOVE it into \
       a WORKING-STORAGE item and write that."
      written
  else
    Printf.sprintf
      "%s redefines LINKAGE item %s (read-only transaction input); MOVE \
       it into a WORKING-STORAGE item and write that."
      written linkage

(** [refuse_linkage_write_at ctx ~target ~written ~linkage] raises the
    located CBL-57 error for a write the site already resolved to
    LINKAGE storage (MOVE CORRESPONDING into a matching LINKAGE group,
    SET of an 88 whose parent is LINKAGE). No-op when CBL-57 is
    inactive (non-Cardano target). *)
let refuse_linkage_write_at ctx ~target ~written ~linkage =
  if ctx.cbl57_active then
    Error.raise
      (Error.LinkageWrite
         ( write_operand_loc ctx ~target,
           linkage_refusal_message ~written ~linkage ))

(** [check_write_target ctx ~target name]: WS-first, for writes the
    lowering binds through the WS-only [lookup_var] — the INSPECT
    TALLYING counter and REPLACING target, the PERFORM VARYING
    counter, the SET 88 parent (same WS-first merge). A WS item of
    that name is a WS write (allowed even when a LINKAGE item shares
    the spelling — the review's INSPECT WS-shadow probes); otherwise a
    LINKAGE-denoting name is refused. *)
let check_write_target ctx ?(introduction = false) ?(varying_intro = false)
    ~target name =
  (* CBL-77 (decision A4): an ambiguous destination is refused here —
     before the CBL-57 write check below on the same reference. The
     location is the destination's own written-operand span. Lane 69
     r21: [varying_intro] carries the controller correction (VARYING
     over a declared WS item stays a reference) from the PERFORM
     VARYING counter lowering. *)
  check_cbl77_bare ctx ~introduction ~varying_intro
    ~loc:(write_operand_loc ctx ~target)
    name;
  if ctx.cbl57_active then
    match classify_write_target ctx name with
    | Linkage base ->
        refuse_linkage_write_at ctx ~target ~written:name ~linkage:base
    | Local ->
        (* Loop accumulators and the linkage-leaf read cache also sit
           in [local_overrides]: a LINKAGE-denoting name there that is
           not a genuine iteration binder is a lost-write vehicle, not
           a local — refuse it. (A WS item of that name is a WS write
           and stays allowed.) *)
        (match linkage_base_of ctx name with
        | Some base
          when (not (ws_entry_exists ctx name))
               && not (is_iteration_binder ctx name) ->
            refuse_linkage_write_at ctx ~target ~written:name ~linkage:base
        | _ -> ())
    | WorkingStorage | Undeclared -> ()

(** [check_plain_write_target ctx ~target name]: for every other
    value-write position (MOVE/ADD/SUBTRACT/COMPUTE/STRING/UNSTRING
    destinations, pointers and tallyings, SET index, CALL RETURNING,
    MATCHING binds). Plain reads resolve a WORKING-STORAGE/LINKAGE
    collision LINKAGE-first (later reads re-resolve the script-context
    field chain), so a plain write to a LINKAGE-denoting name is lost
    whether or not a WS item shares the spelling — WS membership does
    not save it. Refuse when the REDEFINES-followed name denotes a
    LINKAGE item, unless it is a genuine iteration binder (SEARCH
    index / MAP key+value shadow consistently within the body — the
    review's search_local_write / map_local_write probes). *)
let check_plain_write_target ctx ?(introduction = false) ~target name =
  (* CBL-77 (decision A4): an ambiguous destination is refused here —
     before the CBL-57 write check below on the same reference. *)
  check_cbl77_bare ctx ~introduction
    ~loc:(write_operand_loc ctx ~target)
    name;
  (* Lane 69 r7: record an unbound write emission for the post-splice
     scope check (no CPS effect). A write the lowering resolves to a
     flow-local override or any declaration is bound; only [R_unknown]
     writes introduce (or drop) here. VARYING-counter introductions go
     through [check_write_target], never here, so they are not
     recorded (rule 3: introductions are not references). *)
  (match resolve_bare_decl ctx name with
  | R_unknown ->
      let at = write_operand_loc ctx ~target in
      let stmt_loc =
        match !Utils.current_stmt_loc with
        | Some l -> l
        | None -> dummy_loc
      in
      ignore (Utils.cbl84_record_write ~occ:(Utils.occ_id_of ctx.occ_identities name) name at stmt_loc)
  | _ -> ());
  if ctx.cbl57_active then
    match linkage_base_of ctx name with
    | Some base when not (is_iteration_binder ctx name) ->
        refuse_linkage_write_at ctx ~target ~written:name ~linkage:base
    | _ -> ()

(** Lane 69 r10 (R9-B3): tag a plain-write TLet for a user name
    (MOVE, COMPUTE, ADD, SUBTRACT, multi-target forms, UNSTRING,
    STRING, SET, CALL RETURNING, INSPECT). The lowering creates an
    installation record for the destination occurrence — keyed by the
    parser-assigned occurrence id, at the destination's own
    written-operand span — and stamps the TLet binder with it, so the
    post-splice walk resolves later case-only reads through the scope
    it traverses instead of hiding the installation behind an
    untagged binder. When the write itself was recorded as an unbound
    emission ([record_cbl84_unbound_write]/[check_plain_write_target],
    R_unknown only), the TLet also carries that emission's sequence as
    an occurrence tag; the walk rederives it from the tag and checks
    the write against the scope outside the binder — never by
    spelling or span. Introductions (VARYING/MAP/MATCHING
    binders) never pass through here, so they stay exempt. *)
let tag_plain_write_binder ctx ~target name node =
  (* Generated plumbing (fresh temporaries, desugared identifiers)
     has no source occurrence and is never tagged: the walk treats
     such binders as plain scope entries, exactly as before. *)
  match Utils.occ_id_of ctx.occ_identities name with
  | None -> ()
  | Some occ -> (
      let def_loc = write_operand_loc ctx ~target in
      let stmt_loc =
        match !Utils.current_stmt_loc with
        | Some l -> l
        | None -> dummy_loc
      in
      let iseq =
        Utils.cbl84_record_install ~occ:(Some occ) name def_loc stmt_loc
      in
      Utils.cbl84_tag_binder node [ (name, iseq) ];
      match Utils.cbl84_find_write_occ occ with
      | Some wq -> Utils.cbl84_tag_occ node wq
      | None -> ())

(** Lane 69 r10 (R9-B3): tag every [TLet] binder of [name] in an
    already-built term. Some lowerings (CALL builtins) build their
    destination TLet deep inside dispatched builders; the statement
    level tags them here by physical identity of the bound name
    ([==]), never by spelling. [target] is the destination's
    written-operand index. The term itself is unchanged (tags ride
    the side tables). Only [TLet] binders are stamped: lambda and
    continuation parameters binding the same object (call-site
    conduits) are not plain writes. *)
let tag_write_binders_deep ctx ~target name term =
  let tag node = tag_plain_write_binder ctx ~target name node in
  let rec go t =
    (match t with
    | TLet (x, _, _) when x == name -> tag t
    | _ -> ());
    match t with
    | TLet (_, e, rest) -> go e; go rest
    | TLetCont (_, _, c, a) -> go c; go a
    | TApp (f, args) -> go f; List.iter go args
    | TContApp (_, args) -> List.iter go args
    | TPrimApp (_, args, _) -> List.iter go args
    | TIf (c, th, el) -> go c; go th; go el
    | TSelect (e, _) -> go e
    | TLocated (_, inner) -> go inner
    | THalt x -> go x
    | TConstr (_, fields) -> List.iter go fields
    | TCase (s, branches) -> go s; List.iter go branches
    | TValue _ | TVar _ | TError _ -> ()
  in
  go term

(** Lane 69 r8, rule 1: record an unbound write emission for a
    WS-first counter/target position (INSPECT TALLYING and REPLACING
    target): the name's own written-operand span and the enclosing
    statement, in lowering order (no CPS effect). Only [R_unknown]
    names are recorded — an exact or declared denotation binds
    (or is refused by the static checks), never a case-only
    reference. *)
let record_cbl84_unbound_write ctx ~target name =
  match resolve_bare_decl ctx name with
  | R_unknown ->
      let at = write_operand_loc ctx ~target in
      let stmt_loc =
        match !Utils.current_stmt_loc with
        | Some l -> l
        | None -> dummy_loc
      in
      ignore (Utils.cbl84_record_write ~occ:(Utils.occ_id_of ctx.occ_identities name) name at stmt_loc)
  | _ -> ()

(** [check_qualified_write_target ctx ~target field records]: for a
    qualified write destination [field OF Q1 OF Q2 ...] (nearest-first
    [records]; MOVE/ADD/SUBTRACT destinations — COMPUTE/STRING/UNSTRING
    destinations are bare-only by grammar). CBL-77 for the destination
    already ran in the reference pre-pass (and the seam); when the
    qualifiers resolve to LINKAGE storage the write is a CBL-57 linkage
    write (read-only transaction input), like a bare LINKAGE write —
    before the transform's own unimplemented-qualified-write
    Unsupported below (which stays for WORKING-STORAGE qualified
    writes: pre-existing backend gap). No-op when CBL-57 is inactive. *)
let check_qualified_write_target ctx ~target field records =
  if ctx.cbl57_active then
    (* D1 (lane 39 round 4): a singly-declared destination keeps the
       pre-round-3 behavior (no CBL-57 check; the transform's own
       unimplemented-qualified-write Unsupported below) — the new
       qualified-LINKAGE write check fires only where the name is
       declared more than once. *)
    if cbl77_single_data_declaration ctx field then ()
    else
      match
        Field_resolver.resolve_qualified_field ctx.linkage_records
          ctx.linkage_param_names field records
      with
      | Some _ ->
          let spelling = field ^ " OF " ^ String.concat " OF " records in
          refuse_linkage_write_at ctx ~target ~written:spelling
            ~linkage:spelling
      | None -> ()

(** [check_set_parent_write ctx ~target cond parent]: the SET lowering
    writes the 88 condition's parent flag (resolved through the same
    WS-first [condition_values] merge the lowering uses, which the
    caller passes as [parent]); refuse with the SET message form when
    that parent classifies as LINKAGE storage. Generated parent writes
    are never CBL-77 sites (C2: CBL-77 judges SOURCE references only);
    the 88 name itself was already checked by the pre-pass/seam. *)
let check_set_parent_write ctx ~target cond parent =
  (* C2: no [check_cbl77_bare] for the generated parent read — a homonym
     parent (e.g. N under G and H) must not refuse when the 88 itself
     (e.g. SECOND-READY) is unique. *)
  let refuse base =
    Error.raise
      (Error.LinkageWrite
         ( write_operand_loc ctx ~target,
           Printf.sprintf
             "%s sets LINKAGE item %s (read-only transaction input); \
              MOVE it into a WORKING-STORAGE item and write that."
             cond base ))
  in
  if ctx.cbl57_active then
    match classify_write_target ctx parent with
    | Linkage base -> refuse base
    | Local -> (
        (* Same lost-accumulator hole as [check_write_target]: a
           LINKAGE-denoting accumulator parent is refused. *)
        match linkage_base_of ctx parent with
        | Some base
          when (not (ws_entry_exists ctx parent))
               && not (is_iteration_binder ctx parent) ->
            refuse base
        | _ -> ())
    | WorkingStorage | Undeclared -> ()

(** G1 (user decision 2026-10-30, "Restrict WS duplicates"): the
    WORKING-STORAGE declaration rule. A data name may be declared
    more than once in WORKING-STORAGE only in DIFFERENT 01 (or 77)
    records, and only for plain items. It is a compile error at the
    second declaration's span when (a) the name is declared twice
    inside one 01 record, or (b) a duplicated WS name is a REDEFINES
    alias or a group-REDEFINES leaf (the other declaration may be
    anywhere in WS). LINKAGE duplicates are not restricted; 88s keep
    the reference checks. Runs before the reference pre-pass below
    (hence before CBL-61/CBL-76): the first violation in source order
    raises [AmbiguousName]. No-op off the Cardano target. *)
let check_cbl77_declarations ctx =
  if ctx.cbl57_active then
    let decls = ctx.cbl77_decls in
    let ws_data =
      List.filter (fun d -> d.c77_ws && not d.c77_cond) decls
    in
    (* Names in first-appearance order. *)
    let names =
      List.fold_left
        (fun acc d ->
          if List.exists (same_ident d.c77_spelling) acc then acc
          else acc @ [ d.c77_spelling ])
        [] ws_data
    in
    let render_list ds name =
      String.concat ", "
        (cbl77_render_candidates ~all:(cbl77_data_named decls name) ds)
    in
    let render_paren ds name =
      match ds with
      | [ _ ] -> render_list ds name
      | _ -> "(" ^ render_list ds name ^ ")"
    in
    let redef_kind d = if d.c77_alias then "REDEFINES" else "group-REDEFINES" in
    let violation_of name =
      let same =
        List.filter (fun d -> same_ident d.c77_spelling name) ws_data
      in
      if List.length same < 2 then None
      else
        (* (a): H1 — the same-record rule, checked inside EVERY 01/77
           record independently: the first declaration of [name] with
           a same-record predecessor is that record's second
           declaration, regardless of declarations of the same name
           in other records (the global second declaration's record
           alone is not enough: G.N, H.N, J.A.N, J.B.N must refuse
           at J.B.N). *)
        let rec second_in_record seen = function
          | [] -> None
          | d :: rest ->
              if
                List.exists
                  (fun p ->
                    String.equal (cbl77_record_key p) (cbl77_record_key d))
                  seen
              then Some d
              else second_in_record (d :: seen) rest
        in
        (match second_in_record [] same with
        | Some d ->
            let in_record =
              List.filter
                (fun d' ->
                  String.equal (cbl77_record_key d') (cbl77_record_key d))
                same
            in
            let first_two = [ List.nth in_record 0; List.nth in_record 1 ] in
            Some
              ( d.c77_loc,
                Printf.sprintf "%s is declared twice in record %s (%s); rename one"
                  d.c77_spelling
                  (cbl77_record_display d)
                  (render_list first_two name) )
        | None ->
            let second = List.nth same 1 in
            (* (b): a duplicated WS name is an alias or group-leaf. *)
            let redefs =
              List.filter (fun d -> d.c77_alias || d.c77_group_leaf) same
            in
            (match redefs with
            | [] -> None
            | _ ->
                if second.c77_alias || second.c77_group_leaf then
                  let others = List.filter (fun d -> d != second) same in
                  Some
                    ( second.c77_loc,
                      Printf.sprintf "%s is a %s item and is also declared as %s; rename one"
                        second.c77_spelling (redef_kind second)
                        (render_paren others name) )
                else
                  Some
                    ( second.c77_loc,
                      Printf.sprintf "%s is also declared as a %s item (%s); rename one"
                        second.c77_spelling
                        (redef_kind (List.hd redefs))
                        (render_list redefs name) )))
    in
    let earlier (l1, _) (l2, _) =
      l1.Cabol_common.Ast.line_start < l2.Cabol_common.Ast.line_start
      || (l1.Cabol_common.Ast.line_start = l2.Cabol_common.Ast.line_start
         && l1.Cabol_common.Ast.col_start <= l2.Cabol_common.Ast.col_start)
    in
    (match
       List.fold_left
         (fun acc name ->
           match violation_of name with
           | None -> acc
           | Some v -> (
               match acc with
               | None -> Some v
               | Some cur -> Some (if earlier v cur then v else cur)))
         None names
     with
    | None -> ()
    | Some (loc, msg) -> Error.raise (Error.AmbiguousName (loc, msg)))

(** CBL-84 declaration check for REDEFINES targets (user decision
    2026-11-11): the REDEFINES map ([Redefines_utils], [is_redefines_field])
    resolves the target with an exact assoc, so a case-only mismatch
    silently degrades the alias to a plain item. A target with no
    exact denotable declaration but a case-insensitive one is a
    located CBL-84 at the alias entry (the clause sits on its line);
    a target nothing declares keeps today's behavior. Runs with the
    declaration checks, before any reference check. No-op off the
    Cardano target. *)
let check_cbl84_redefines_targets ctx =
  if ctx.cbl57_active then (
    let decls = cbl77_decls_of_ctx ctx in
    let check_desc loc (desc : data_description) =
      match desc.redefines with
      | None -> ()
      | Some target -> (
          (* Lane 69 r10 (R9-B4): the refusal sits at the target
             token, not the alias entry — the target carries
             occurrence identity from the parser. *)
          let at =
            match Utils.occ_loc_of ctx.occ_identities target with
            | Some l -> l
            | None -> loc
          in
          match find_exact_decl decls target with
          | Some _ -> ()
          | None -> (
              match
                List.find_opt
                  (fun (d : cbl77_decl) -> same_ident d.c77_spelling target)
                  decls
              with
              | None -> ()
              | Some d ->
                  refuse_case_mismatch at target d.c77_spelling
                    (cbl84_decl_at at.filename d.c77_loc)))
    in
    let rec walk entries =
      List.iter
        (fun entry ->
          match entry.node with
          | DataDescription desc ->
              check_desc entry.loc desc;
              walk desc.subordinates
          | ConditionName _ -> ())
        entries
    in
    walk ctx.working_storage_entries;
    List.iter
      (fun (_, _, entries) -> walk entries)
      ctx.linkage_records)

(** CBL-77 reference pre-pass (decision A4): walk every PROCEDURE
    DIVISION statement in source order with the binder scopes the
    lowering itself will see, refusing the first ambiguous reference
    — before the CBL-61 declaration check below and before lowering,
    so an ambiguous reference reports CBL-77, never CBL-61 or a
    lowering error. The walk threads a lowering context (binder
    scopes installed exactly where the lowering installs them:
    SEARCH indexes, MAP key/value, EVALUATE MATCHING arm binds;
    loop accumulators, linkage-leaf caches and function parameters
    are transparent, holding the denoted item's own value, exactly
    as in the lowering) and calls the same seam checks the lowering
    calls ([check_cbl77_bare]/[check_cbl77_operand]/[check_cbl77_cond])
    with the reference's own span (operand nodes carry theirs; bare
    identifiers resolve through the parser's span tables, else the
    enclosing statement span). Lane 69 r7 (controller ruling
    2026-11-12, shrink the seam): flow-local binder scope is not
    predicted here at all — the lowering's post-splice check
    ([check_cbl84_flow_scope]) decides it against the term the
    lowering actually produced. Paragraph and section names
    ([PerformParagraph]/[PerformThru] targets) are not values: they
    stay excluded from CBL-77 structurally, but a case-only mismatch
    against a declared paragraph is a CBL-84 ([check_cbl84_paragraph]);
    [MoveDisclosureStmt] keeps the lowering's own Midnight-only
    refusal (the walk skips it); [CallIdentifier] names a function,
    not data, and is excluded. No-op off the Cardano target. *)
let check_cbl77_program ctx prog =
  if ctx.cbl57_active then (
    (* G1 (user decision 2026-10-30 "Restrict WS duplicates"): the
       declaration rule precedes every reference check. *)
    check_cbl77_declarations ctx;
    (* CBL-84: REDEFINES targets are declaration-side (exact-only
       assoc); a case-only mismatch silently degrades the alias, so it
       is refused with the declarations, before any reference check. *)
    check_cbl84_redefines_targets ctx;
    (* CBL-84 paragraph targets: label locations for the "declared
       at" rendering (the node span starts at the label). *)
    let paragraphs =
      List.map
        (fun (p : paragraph node) -> (p.node.name, p.loc))
        prog.procedure.node.paragraphs
    in
    let write_loc stmt target =
      match
        List.find_opt (fun (n, _) -> n == stmt) prog.write_span_stmts
      with
      | Some (_, locs) -> (
          match List.nth_opt locs target with
          | Some l -> l
          | None -> stmt.loc)
      | None -> stmt.loc
    in
    let op_loc stmt_loc op =
      match resolve_operand_loc ctx op with
      | Some l -> l
      | None -> stmt_loc
    in
    let id_loc stmt_loc name =
      match resolve_id_loc ctx name with
      | Some l -> l
      | None -> (
          (* Lane 69 r10 (R9-B4): identifier positions the
             [read_operand_spans] table never records (SEARCH table
             names, MAP containers) still carry occurrence identity —
             locate at the token's own span before the statement. *)
          match Utils.occ_loc_of ctx.occ_identities name with
          | Some l -> l
          | None -> stmt_loc)
    in
    (* Lane 69 r7 (controller ruling 2026-11-12, shrink the seam):
       flow-local binder scope is decided by the lowering's own
       post-splice check ([check_cbl84_flow_scope]), not predicted
       here. The walk keeps only the static checks: the declaration
       environment the lowering resolves against
       ([local_overrides]/[iteration_binders]/[pattern_binders] as the
       lowering installs them) and the seam checks the lowering
       calls. No [cbl84_binder_locs] are installed anywhere.
       Lane 69 r17 (review r15 B3): the same walk doubles as the
       VARYING counter census — counters record as their loops are
       walked (in both passes; the census pass gates every check
       above, so only recording fires). *)
    let rec stmts ctx ss = List.iter (stmt ctx) ss
    and stmt ctx st =
      let sloc = st.loc in
      match st.node with
      | IfStmt { condition; then_stmts; else_stmts } ->
          cond ctx condition.loc condition.node;
          (* Lane 69 r17 (review r15 B3): conditional arms never
             count as straight-line callers. *)
          Utils.cbl84_walk_cond_enter ();
          stmts ctx then_stmts;
          (match else_stmts with
          | Some s -> stmts ctx s
          | None -> ());
          Utils.cbl84_walk_cond_exit ()
      | EvaluateStmt { expr; when_clauses; when_other } ->
          check_cbl77_bare ctx ~loc:(id_loc sloc expr) expr;
          Utils.cbl84_walk_cond_enter ();
          List.iter
            (fun (voc, body) ->
              voc_walk ctx voc.loc voc.node;
              stmts ctx body)
            when_clauses;
          (match when_other with
          | Some s -> stmts ctx s
          | None -> ());
          Utils.cbl84_walk_cond_exit ()
      | EvaluateMatchingStmt { scrutinee; arms; when_other } ->
          check_cbl77_bare ctx ~loc:(id_loc sloc scrutinee) scrutinee;
          Utils.cbl84_walk_cond_enter ();
          List.iter
            (fun arm ->
              let ctx' =
                {
                  ctx with
                  pattern_binders =
                    arm.arm_binds @ ctx.pattern_binders;
                }
              in
              stmts ctx' arm.arm_stmts)
            arms;
          (match when_other with
          | Some s -> stmts ctx s
          | None -> ());
          Utils.cbl84_walk_cond_exit ()
      | PerformStmt p -> perform ctx st p
      | MoveStmt (src, dest) ->
          check_cbl77_operand ctx ~loc:(op_loc sloc src.node) src.node;
          check_cbl77_operand ctx ~loc:(op_loc sloc dest) dest
      | MoveDisclosureStmt _ -> ()
      | MoveCorresponding (g1, g2, _) ->
          check_cbl77_bare ctx ~loc:(id_loc sloc g1) g1;
          check_cbl77_bare ctx ~loc:(id_loc sloc g2) g2
      | AddStmt { source; dest; on_size_error; not_on_size_error; _ }
      | SubtractStmt
          { source; dest; on_size_error; not_on_size_error; _ } ->
          check_cbl77_operand ctx ~loc:(op_loc sloc source.node)
            source.node;
          check_cbl77_operand ctx ~loc:(op_loc sloc dest) dest;
          opt_stmts ctx on_size_error;
          opt_stmts ctx not_on_size_error
      | ComputeStmt { dest; extra_dests; expr; on_size_error; not_on_size_error; _ } ->
          check_cbl77_bare ctx ~loc:(write_loc st 0) dest;
          List.iteri
            (fun i extra ->
              check_cbl77_bare ctx ~loc:(write_loc st (i + 1)) extra)
            extra_dests;
          arith ctx expr.loc expr.node;
          opt_stmts ctx on_size_error;
          opt_stmts ctx not_on_size_error
      | InspectStmt { target; tallying; for_what } ->
          check_cbl77_bare ctx ~loc:(id_loc sloc target) target;
          check_cbl77_bare ctx ~loc:(write_loc st 1) tallying;
          (match for_what with
          | InspectIdentifier id | InspectAnyAsset id | InspectAll id ->
              check_cbl77_bare ctx ~loc:(id_loc sloc id) id)
      | InspectReplacingStmt { target; replacing = _; search; replacement } ->
          check_cbl77_bare ctx ~loc:(write_loc st 0) target;
          check_cbl77_operand ctx ~loc:(op_loc sloc search) search;
          check_cbl77_operand ctx ~loc:(op_loc sloc replacement) replacement
      | ValidateStmt v -> validate ctx sloc v
      | AssertStmt a -> assert_walk ctx sloc a
      | RejectStmt _ | RejectTransactionStmt _ | AcceptStmt
      | ExitCircuitStmt | ExitPerformStmt | ExitPerformCycleStmt
      | ContinueStmt ->
          ()
      | DisplayStmt op ->
          check_cbl77_operand ctx ~loc:(op_loc sloc op) op
      | StringStmt s ->
          List.iter
            (fun (src, delim) ->
              check_cbl77_operand ctx ~loc:(op_loc sloc src) src;
              (match delim with
              | Some (DelimitedBy d) ->
                  check_cbl77_operand ctx ~loc:(op_loc sloc d) d
              | Some DelimitedSize | None -> ()))
            s.sources;
          check_cbl77_bare ctx ~loc:(write_loc st 0) s.target;
          (match s.string_pointer with
          | Some p -> check_cbl77_bare ctx ~loc:(write_loc st 1) p
          | None -> ())
      | UnstringStmt u ->
          check_cbl77_operand ctx ~loc:(op_loc sloc u.source) u.source;
          List.iter
            (fun d -> check_cbl77_operand ctx ~loc:(op_loc sloc d) d)
            u.delimiters;
          List.iteri
            (fun i target ->
              check_cbl77_bare ctx ~loc:(write_loc st i) target)
            u.targets;
          let after_targets = List.length u.targets in
          (match u.unstring_pointer with
          | Some p ->
              check_cbl77_bare ctx ~loc:(write_loc st after_targets) p
          | None -> ());
          let after_pointer =
            match u.unstring_pointer with
            | None -> after_targets
            | Some _ -> after_targets + 1
          in
          (match u.tallying with
          | Some t ->
              check_cbl77_bare ctx ~loc:(write_loc st after_pointer) t
          | None -> ())
      | SetStmt (SetIndex (id, value)) ->
          check_cbl77_bare ctx ~loc:(write_loc st 0) id;
          check_cbl77_operand ctx ~loc:(op_loc sloc value) value
      | SetStmt (SetCondition (id, _)) ->
          check_cbl77_cond ctx ~loc:(write_loc st 0) id ""
      | SearchStmt
          (SearchBasic { table_name; varying; at_end; when_clauses }) ->
          check_cbl77_bare ctx ~loc:(id_loc sloc table_name) table_name;
          (* CBL-84: the VARYING name introduces a stepping binder,
             so only a UNIQUE denotation spelled case-differently
             refuses here, at the VARYING operand, on every table;
             ambiguous names stay with the declaration checks (CBL-61)
             and undeclared names keep the CBL-83/legacy path at
             lowering (CBL-83 fires only over an INDEXED BY table). *)
          (match varying with
          | Some v -> check_cbl84_varying ctx ~loc:(write_loc st 0) v
          | None -> ());
          (* Lane 65 (ITEM A): the WHEN conditions observe every
             stepped index through the binders (the lowering
             evaluates them in [inner_ctx] with each stepped
             override installed). *)
          let stepped = search_stepped_indices ctx table_name varying in
          let ctx' =
            {
              ctx with
              local_overrides =
                List.map (fun v -> (v, (v, K_element))) stepped
                @ ctx.local_overrides;
              iteration_binders = stepped @ ctx.iteration_binders;
            }
          in
          (* CBL-77 (lane 39): the WHEN conditions observe the SEARCH
             index through the binder (the lowering evaluates them in
             [inner_ctx] with the index override installed), so they
             are checked with the binder context, exactly like the
             bodies. *)
          List.iter
            (fun (w, body) ->
              cond ctx' w.loc w.node;
              stmts ctx' body)
            when_clauses;
          stmts ctx' at_end
      | SearchStmt (SearchAll { table_name; at_end; when_clause }) ->
          check_cbl77_bare ctx ~loc:(id_loc sloc table_name) table_name;
          let stepped = search_stepped_indices ctx table_name None in
          let ctx' =
            {
              ctx with
              local_overrides =
                List.map (fun v -> (v, (v, K_element))) stepped
                @ ctx.local_overrides;
              iteration_binders = stepped @ ctx.iteration_binders;
            }
          in
          let w, body = when_clause in
          cond ctx' w.loc w.node;
          stmts ctx' body;
          stmts ctx' at_end
      | CallStmt c ->
          List.iter
            (fun op -> check_cbl77_operand ctx ~loc:(op_loc sloc op) op)
            c.using_params;
          (match c.returning with
          | Some r -> check_cbl77_bare ctx ~loc:(write_loc st 0) r
          | None -> ())
      | GobackStmt ret -> (
          match ret with
          | Some op -> check_cbl77_operand ctx ~loc:(op_loc sloc op) op
          | None -> ())
    and opt_stmts ctx = function
      | Some s -> stmts ctx s
      | None -> ()
    and perform ctx st = function
      | PerformParagraph name ->
          check_cbl84_paragraph ctx paragraphs st name;
          (* Lane 69 r17 (review r15 B3): census edge plus the
             walk-order performed set for the cross-paragraph
             counter query. *)
          Utils.cbl84_census_note_perform name;
          Utils.cbl84_walk_note_performed name
      | PerformThru { from_para; to_para } ->
          check_cbl84_paragraph ctx paragraphs st from_para;
          check_cbl84_paragraph ctx paragraphs st to_para;
          List.iter
            (fun t ->
              Utils.cbl84_census_note_perform t;
              Utils.cbl84_walk_note_performed t)
            (Utils.cbl84_census_para_order_of from_para to_para)
      | PerformVarying { varying; from; by; until; body } ->
          (* Lane 69 r17 (review r15 B3): the counter is visible to
             the loop's scope and beyond (wherever the flow carries
             it) from its introduction on — record it before the
             loop's own checks. The census notes the introduction
             site; the frame attributes body PERFORMs to this loop. *)
          Utils.cbl84_record_prepass_varying varying;
          Utils.cbl84_census_note_loop varying;
          Utils.cbl84_walk_push_loop varying;
          (* CBL-84 (lane 69 r9, rule FIX-3, user decision
             2026-11-12; lane 69 r21 controller correction: VARYING
             over a DECLARED WS item stays a reference and refuses
             case-only at the VARYING operand): an undeclared
             counter introduces a NEW counter even when
             case-only-equal to a live binder (only genuine
             multi-declaration ambiguity still refuses). A
             case-only-denoting introduction over no declaration
             shadows nothing and keeps the loop-scope override for
             the loop's own scope (UNTIL and body), exactly like
             the lowering installs it. *)
          check_cbl77_bare ctx ~introduction:true ~varying_intro:true
            ~loc:(write_loc st 0) varying;
          check_cbl77_operand ctx ~loc:(op_loc st.loc from.node)
            from.node;
          check_cbl77_operand ctx ~loc:(op_loc st.loc by.node) by.node;
          let ctx' =
            if introduction_shadows_decl ctx varying then
              (* The shadowed counter holds the FROM value exactly
                 like an undeclared counter: [K_unknown]. *)
              {
                ctx with
                local_overrides =
                  (varying, (varying, K_unknown))
                  :: ctx.local_overrides;
                iteration_binders =
                  varying :: ctx.iteration_binders;
              }
            else ctx
          in
          cond ctx' until.loc until.node;
          (* Lane 69 r17 (review r15 B3): the body executes
             conditionally at runtime — PERFORMs inside never count
             as straight-line callers. *)
          Utils.cbl84_walk_cond_enter ();
          stmts ctx' body;
          Utils.cbl84_walk_cond_exit ();
          Utils.cbl84_walk_pop_loop ()
      | PerformUntil { until; body } ->
          cond ctx until.loc until.node;
          Utils.cbl84_walk_cond_enter ();
          stmts ctx body;
          Utils.cbl84_walk_cond_exit ()
      | PerformVaryingMap { key_var; value_var; map_name; body } ->
          check_cbl77_bare ctx ~loc:(id_loc st.loc map_name) map_name;
          let ctx' =
            {
              ctx with
              local_overrides =
                (key_var, (key_var, K_element))
                :: (value_var, (value_var, K_element))
                :: ctx.local_overrides;
              iteration_binders =
                key_var :: value_var :: ctx.iteration_binders;
            }
          in
          Utils.cbl84_walk_cond_enter ();
          stmts ctx' body;
          Utils.cbl84_walk_cond_exit ()
      | PerformTimes { count; body } ->
          (* Lane 44 r7 (G1): the count is a read (literal or WS
             numeric item); the internal counter binds no source
             name. *)
          check_cbl77_operand ctx ~loc:(op_loc st.loc count.node)
            count.node;
          Utils.cbl84_walk_cond_enter ();
          stmts ctx body;
          Utils.cbl84_walk_cond_exit ()
      | PerformTestAfter inner -> (
          (* Lane 44 r7 (G1): the wrapper is transparent — the
             wrapped loop's own CBL-77 rule applies. *)
          match inner with
          | PerformVarying { varying; from; by; until; body } ->
              (* Lane 69 r17 (review r15 B3): record the counter as
                 above. *)
              Utils.cbl84_record_prepass_varying varying;
              Utils.cbl84_census_note_loop varying;
              Utils.cbl84_walk_push_loop varying;
              (* Lane 69 r9, rule FIX-3: WITH TEST AFTER
                 introduction, as above (lane 69 r21 controller
                 correction: a case-only VARYING over a declared WS
                 item refuses here). *)
              check_cbl77_bare ctx ~introduction:true ~varying_intro:true
                ~loc:(write_loc st 0) varying;
              check_cbl77_operand ctx ~loc:(op_loc st.loc from.node)
                from.node;
              check_cbl77_operand ctx ~loc:(op_loc st.loc by.node) by.node;
              let ctx' =
                if introduction_shadows_decl ctx varying then
                  {
                    ctx with
                    local_overrides =
                      (varying, (varying, K_unknown))
                      :: ctx.local_overrides;
                    iteration_binders =
                      varying :: ctx.iteration_binders;
                  }
                else ctx
              in
              cond ctx' until.loc until.node;
              Utils.cbl84_walk_cond_enter ();
              stmts ctx' body;
              Utils.cbl84_walk_cond_exit ();
              Utils.cbl84_walk_pop_loop ()
          | PerformUntil { until; body } ->
              cond ctx until.loc until.node;
              Utils.cbl84_walk_cond_enter ();
              stmts ctx body;
              Utils.cbl84_walk_cond_exit ()
          | PerformVaryingMap { key_var; value_var; map_name; body } ->
              check_cbl77_bare ctx ~loc:(id_loc st.loc map_name) map_name;
              let ctx' =
                {
                  ctx with
                  local_overrides =
                    (key_var, (key_var, K_element))
                    :: (value_var, (value_var, K_element))
                    :: ctx.local_overrides;
                  iteration_binders =
                    key_var :: value_var :: ctx.iteration_binders;
                }
              in
              Utils.cbl84_walk_cond_enter ();
              stmts ctx' body;
              Utils.cbl84_walk_cond_exit ()
          | PerformTimes { count; body } ->
              check_cbl77_operand ctx ~loc:(op_loc st.loc count.node)
                count.node;
              Utils.cbl84_walk_cond_enter ();
              stmts ctx body;
              Utils.cbl84_walk_cond_exit ()
          | PerformTestAfter _ | PerformParagraph _ | PerformThru _ -> ())
    and check_ops ctx loc = function
      | [] -> ()
      | op :: rest ->
          check_cbl77_operand ctx ~loc:(op_loc loc op) op;
          check_ops ctx loc rest
    and arith ctx loc (e : arithmetic_expr) =
      match e with
      | AEOperand op -> check_cbl77_operand ctx ~loc:(op_loc loc op) op
      | AEBinary (l, _, r) ->
          arith ctx l.loc l.node;
          arith ctx r.loc r.node
      | AELengthOf id -> check_cbl77_bare ctx ~loc:(id_loc loc id) id
    and cond ctx loc = function
      | CondCompare (l, _, r) ->
          arith ctx l.loc l.node;
          arith ctx r.loc r.node
      | CondIdentifier (c, v) -> check_cbl77_cond ctx ~loc c v
      | CondQualified (_, _, r) ->
          (* Only the record resolves as a value (the lowering
             [TSelect]s it); the field and condition names are
             selectors, not references. *)
          check_cbl77_bare ctx ~loc:(id_loc loc r) r
      | CondContains (a, b) ->
          check_cbl77_bare ctx ~loc:(id_loc loc a) a;
          check_cbl77_bare ctx ~loc:(id_loc loc b) b
      | CondContainsOp (a, o) ->
          check_cbl77_bare ctx ~loc:(id_loc loc a) a;
          check_cbl77_operand ctx ~loc:(op_loc loc o) o
      | CondIn (o, a) ->
          check_cbl77_operand ctx ~loc:(op_loc loc o) o;
          check_cbl77_bare ctx ~loc:(id_loc loc a) a
      | CondNot c -> cond ctx c.loc c.node
      | CondAnd (a, b) | CondOr (a, b) ->
          cond ctx a.loc a.node;
          cond ctx b.loc b.node
      | CondTrue | CondFalse -> ()
    and voc_walk ctx loc = function
      | ValueCond o -> check_cbl77_operand ctx ~loc:(op_loc loc o) o
      | Condition c -> cond ctx c.loc c.node
      | RangeCond (a, b) ->
          check_cbl77_operand ctx ~loc:(op_loc loc a) a;
          check_cbl77_operand ctx ~loc:(op_loc loc b) b
    and validate ctx loc = function
      | ValidateSignature id ->
          check_cbl77_bare ctx ~loc:(id_loc loc id) id
      | ValidateSignatureThreshold t ->
          List.iter
            (fun id -> check_cbl77_bare ctx ~loc:(id_loc loc id) id)
            t.threshold_signers;
          (match t.threshold_present_flags with
          | Some ids ->
              List.iter
                (fun id -> check_cbl77_bare ctx ~loc:(id_loc loc id) id)
                ids
          | None -> ());
          check_cbl77_operand ctx
            ~loc:(op_loc loc t.threshold_at_least)
            t.threshold_at_least
      | ValidateTimeAfter id | ValidateTimeBefore id | ValidateRangeEndAfter id ->
          check_cbl77_bare ctx ~loc:(id_loc loc id) id
    and assert_walk ctx loc = function
      | AssertWithReason (a, _) -> assert_walk ctx loc a
      | AssertOutputHasValue (_, id)
      | AssertOutputAtScriptHash (_, id)
      | AssertOutputHasDatum (_, id)
      | AssertOutputMatches (_, id)
      | AssertMintedValue id
      | AssertTxInputAtScriptHash id ->
          check_cbl77_bare ctx ~loc:(id_loc loc id) id
      | AssertOutputDatumConstr (_, _, operands) -> check_ops ctx loc operands
      | AssertOutputDatumFrom (_, datum_id, replacements) ->
          check_cbl77_bare ctx ~loc:(id_loc loc datum_id) datum_id;
          List.iter
            (fun r ->
              (* E3: the REPLACING selector names a field OF the record
                 [datum_id] (scoped), not a global bare reference. *)
              check_cbl77_replace_field ctx
                ~loc:(id_loc loc r.replace_field)
                datum_id r.replace_field;
              check_cbl77_operand ctx
                ~loc:(op_loc loc r.replace_value)
                r.replace_value)
            replacements
      | AssertContinuingOutput (_, script_hash, clauses) ->
          check_cbl77_bare ctx ~loc:(id_loc loc script_hash) script_hash;
          List.iter
            (function
              | ContinuingCount o ->
                  check_cbl77_operand ctx ~loc:(op_loc loc o) o
              | ContinuingDatumConstr (_, operands) -> check_ops ctx loc operands
              | ContinuingDatumFrom (datum_id, replacements) ->
                  check_cbl77_bare ctx ~loc:(id_loc loc datum_id)
                    datum_id;
                  List.iter
                    (fun r ->
                      (* E3: scoped REPLACING selector, like above. *)
                      check_cbl77_replace_field ctx
                        ~loc:(id_loc loc r.replace_field)
                        datum_id r.replace_field;
                      check_cbl77_operand ctx
                        ~loc:(op_loc loc r.replace_value)
                        r.replace_value)
                    replacements
              | ContinuingValue (a, b, c) ->
                  check_cbl77_operand ctx ~loc:(op_loc loc a) a;
                  check_cbl77_operand ctx ~loc:(op_loc loc b) b;
                  check_cbl77_operand ctx ~loc:(op_loc loc c) c)
            clauses
    in
    let proc = prog.procedure.node in
    (* Lane 69 r7 (controller ruling 2026-11-12, shrink the seam):
       each paragraph and entry point is walked once, in source
       order, with the static checks. Flow-local binder scope is not
       predicted here; the lowering's post-splice check
       ([check_cbl84_flow_scope]) decides it against the term the
       lowering actually produced.
       Lane 69 r17 (review r15 B3): the walk doubles as the VARYING
       counter census — counters record as their loops are walked.
       The census pass runs first with every reference check gated
       off, so the checking pass sees every counter in the procedure
       regardless of paragraph order (a use in a paragraph performed
       from a textually later loop still resolves; reachability stays
       with the lowering's post-splice check). *)
    Utils.cbl84_prepass_begin ();
    let walk_all () =
      Utils.cbl84_census_note_para_order
        (List.map (fun (para : paragraph node) -> para.node.name)
           proc.paragraphs);
      List.iter
        (fun (para : paragraph node) ->
          Utils.cbl84_walk_set_para para.node.name;
          List.iter (stmts ctx) para.node.sentences)
        proc.paragraphs;
      List.iter
        (fun ep ->
          Utils.cbl84_walk_set_para ep.node.entry_name;
          List.iter (stmts ctx) ep.node.entry_sentences)
        proc.entry_points
    in
    Utils.cbl84_census_begin ();
    walk_all ();
    Utils.cbl84_census_end ();
    (* Lane 69 r17 (review r15 B3): the checking walk rebuilds the
       name set in walk order (same-paragraph visibility); the census
       tables above persist for the cross-paragraph query. *)
    Utils.cbl84_prepass_clear_names ();
    walk_all ();
    Utils.cbl84_prepass_end ()
    )

(** CBL-61 (user decision 2026-10-25): a data name declared in both
    WORKING-STORAGE and LINKAGE is a located compile error on the
    Cardano target (same gate as CBL-57; Midnight unaffected).

    Either section alone resolves an unqualified name, but the two
    resolutions disagree (plain reads resolve LINKAGE-first while the
    WS-only [lookup_var] resolves WS-first), so the name is
    ambiguous. The check runs on declarations, before lowering, so it
    fires before any CBL-57 refusal of that name — except when the
    program ambiguously references the name: the CBL-77 reference
    pre-pass runs first, so an ambiguous reference reports CBL-77
    (decision A4).

    Name equality is the compiler's own [same_ident]
    (case-insensitive: COBOL names are case-insensitive, DEF-B-10).
    Only [DataDescription] entries count, at any level including
    LINKAGE 01 record names; [ConditionName] (88-level) entries are not
    data names, and FILLER (any case) is excluded. One diagnostic per
    clashing name, in WORKING-STORAGE source order (by each name's
    first WORKING-STORAGE declaration): declarations are grouped by
    case-insensitive name, so a name declared twice in one section
    still raises exactly one diagnostic (finding R5-1). Each diagnostic
    is located at the FIRST LINKAGE declaration of its name, spelled as
    the first WORKING-STORAGE declaration spells it, and names EVERY
    declaration of that name in both sections, each list in declaration
    order. The later declaration is always the LINKAGE one: the grammar
    fixes the DATA DIVISION section order (WORKING-STORAGE before
    LINKAGE in [data_division]), so in the parser's production order
    after COPY expansion every LINKAGE declaration follows every
    WORKING-STORAGE declaration. Line/column comparison across files
    would misorder COPY-book declarations (finding R4-1), so no line
    number is ever compared. *)
let ws_linkage_declared_names entries =
  let rec walk acc entries =
    List.fold_left
      (fun acc entry ->
        match entry.node with
        | DataDescription desc ->
            let acc =
              if same_ident desc.name "FILLER" then acc
              else (desc.name, entry.loc) :: acc
            in
            walk acc desc.subordinates
        | ConditionName _ -> acc)
      acc entries
  in
  List.rev (walk [] entries)

let check_ws_linkage_clashes ~cbl57_active data_div =
  if cbl57_active then (
    let ws_names =
      ws_linkage_declared_names data_div.node.working_storage
    in
    let linkage_names =
      List.concat_map
        (fun (record_name, record_loc, entries) ->
          let record =
            if same_ident record_name "FILLER" then []
            else [ (record_name, record_loc) ]
          in
          record @ ws_linkage_declared_names entries)
        data_div.node.linkage_records
    in
    (* Group declarations by case-insensitive name ([same_ident]),
       keeping first-appearance order of groups and declaration order
       within each group. One clashing spelling declared twice in one
       section is still one name (finding R5-1). *)
    let group_by_ident decls =
      List.fold_left
        (fun groups (name, loc) ->
          let rec add = function
            | [] -> [ (name, [ loc ]) ]
            | ((first, locs) as group) :: rest ->
                if same_ident first name then (first, locs @ [ loc ]) :: rest
                else group :: add rest
          in
          add groups)
        [] decls
    in
    let ws_groups = group_by_ident ws_names in
    let linkage_groups = group_by_ident linkage_names in
    (* A single-location section keeps today's exact text (`(9:3)` or
       its file-qualified form); several locations join with ", ". *)
    let render_list ~here locs =
      "("
      ^ String.concat ", "
          (List.map
             (fun loc ->
               (* D4 (user decision 2026-10-27): printed columns are
                  1-based; stored locs stay 0-based. *)
               if String.equal loc.filename here then
                 Printf.sprintf "%d:%d" loc.line_start
                   (loc.col_start + 1)
               else
                 Printf.sprintf "%s:%d:%d" loc.filename loc.line_start
                   (loc.col_start + 1))
             locs)
      ^ ")"
    in
    (* The LINKAGE declaration is always the later one (see the doc
       comment above). One diagnostic per clashing name (decision A as
       refined for R5-1): located at the FIRST LINKAGE declaration of
       that name, spelled as the first WORKING-STORAGE declaration
       spells it, naming EVERY declaration of that name in both
       sections, each list in declaration order. Diagnostics stay
       ordered by the first WORKING-STORAGE declaration of each
       name. *)
    let clashes =
      List.filter_map
        (fun (ws_name, ws_locs) ->
          match
            List.find_opt
              (fun (linkage_name, _) -> same_ident linkage_name ws_name)
              linkage_groups
          with
          | None -> None
          | Some (_, linkage_locs) ->
              let linkage_loc = List.hd linkage_locs in
              Some
                ( linkage_loc,
                  Printf.sprintf
                    "%s is declared in both WORKING-STORAGE %s and \
                     LINKAGE %s; rename one (an unqualified %s is \
                     ambiguous)."
                    ws_name
                    (render_list ~here:linkage_loc.filename ws_locs)
                    (render_list ~here:linkage_loc.filename linkage_locs)
                    ws_name ))
        ws_groups
    in
    (match clashes with
    | [] -> ()
    | _ -> Error.raise (Error.DuplicateWsLinkage clashes)))

(** Lane 37 round 6 (controller decision 1 + user decision
    2026-10-27 "Located error, like COBOL"): CBL-76 — a numeric item
    (PIC 9 / S9, any digits, any level, WORKING-STORAGE and LINKAGE)
    with a NON-NUMERIC VALUE (alphanumeric literal, hex literal,
    SPACE/SPACES, LOW-VALUE(S)) is a located compile error on the
    Cardano target, located at the VALUE literal:
    [p.cabol:7:27: error: [CBL-76] numeric item N (PIC 9(3)) cannot
    have the alphanumeric VALUE "A,B"; hint: use VALUE 42, or declare
    N PIC X(3)].

    Still legal: numeric literals, ZERO/ZEROS/ZEROES, VALUE on PIC X,
    and REDEFINES aliases without their own VALUE (a PIC 9 REDEFINES
    over PIC X storage stays byte-backed and keeps base behavior).
    It removes the round-2 B3/B4 shapes and the R3 F1-second-half/F4
    shapes by construction: no accepted program declares a numeric
    item whose initial VALUE binds bytes.

    The VALUE literal carries no span (the parser records the entry
    span from the name to the DOT, and the lane adds no grammar/AST
    edits), so the check re-reads the declaring file and slices the
    literal out of the entry span (quoted regions blanked first, so
    the word VALUE inside a literal cannot match; the clause keyword
    is the last VALUE word before the entry's final DOT). Columns
    follow the codebase-wide convention (1-based lines, 0-based
    columns, as [Lsp_protocol.range_of_loc] documents). When the file
    cannot be read (LSP unsaved buffer, synthesized filename), the
    check falls back to the declaration entry location and renders
    the VALUE from the AST — still located, coded, and ranged. *)

(** True iff [pic] is a numeric picture in the classifier's sense:
    no alphanumeric position (checked first, like the classifier),
    with a 9 digit. Lane 45: shared with [scalar_default] so the
    integer-vs-bytes decision cannot drift. *)
let cbl76_numeric_pic = Transform_perf.pic_is_numeric_storage

(** True iff [value] binds bytes rather than an integer — the exact
    negation of [ws_desc_binds_integer]'s VALUE case (usage examined
    separately: a non-numeric VALUE is refused whatever the usage). *)
let cbl76_value_is_non_numeric = function
  | Some (OpLiteral _) -> true
  | Some (OpIdentifier id) -> (
      match String.uppercase_ascii id with
      | "LOW-VALUE" | "LOW-VALUES" -> true
      | _ -> false)
  | _ -> false

(** True iff [desc] violates CBL-76: a numeric PIC with a non-numeric
    VALUE, except a REDEFINES alias without its own VALUE (it reads
    the base's storage and stays byte-backed). *)
let cbl76_violates (desc : data_description) =
  (desc.redefines = None || desc.value <> None)
  && (match desc.picture with
     | Some pic -> cbl76_numeric_pic pic
     | None -> false)
  && cbl76_value_is_non_numeric desc.value

(** A CBL-76 candidate: either a numeric item with a non-numeric
    VALUE, or an 88-level condition name under a numeric conditional
    variable (controller addendum A, 2026-10-27: COBOL refuses an
    alphanumeric condition value on a numeric conditional; today [IF
    name] faults "Expected bytestring constant"). Whether the 88's
    VALUE is non-numeric is decided from the source slice at report
    time — the AST cannot tell [VALUE "1"] from [VALUE 1] (both reach
    [cn_value] as ["1"]). The parent description supplies the item
    name and picture for the message. *)
type cbl76_violation =
  | Cbl76_item of Cabol_common.Ast.loc * data_description
  | Cbl76_cond of Cabol_common.Ast.loc * data_description * condition_name

(** All CBL-76 candidates in document order: WORKING-STORAGE entries,
    then every LINKAGE record's entries; each item before its own
    88s, each 88 before the next nested item (pre-order). *)
let cbl76_collect_violations ws_entries linkage_records =
  let parent_is_numeric (desc : data_description) =
    match desc.picture with
    | Some pic -> cbl76_numeric_pic pic
    | None -> false
  in
  let rec scan_entries entries =
    List.concat_map
      (fun (entry : data_entry node) ->
        match entry.node with
        | ConditionName _ -> []
        | DataDescription d ->
            let here =
              if cbl76_violates d then [ Cbl76_item (entry.loc, d) ]
              else []
            in
            let conds =
              if parent_is_numeric d then
                List.filter_map
                  (fun (sub : data_entry node) ->
                    match sub.node with
                    | ConditionName cn ->
                        Some (Cbl76_cond (sub.loc, d, cn))
                    | DataDescription _ -> None)
                  d.subordinates
              else []
            in
            here @ conds @ scan_entries d.subordinates)
      entries
  in
  let ws = scan_entries ws_entries in
  let linkage =
    List.concat_map
      (fun (_, _, entries) -> scan_entries entries)
      linkage_records
  in
  ws @ linkage

(** True iff the 88's VALUE is non-numeric — from the AST alone
    (controller decision 2): [cn_value] is the literal's TEXT, so
    [VALUE "1"] (same AST as [VALUE 1]) stays legal exactly as the
    base compares it as the integer, and only a [cn_value] that is
    not the text of an integer literal refuses. (Backlog: the AST
    does not record the literal kind.) *)
let cbl76_cond_value_is_non_numeric (cn : condition_name) =
  match int_of_string_opt cn.cn_value with
  | Some _ -> false
  | None -> true

(** Read the whole file as lines, or [None] when it cannot be read. *)
let cbl76_read_lines filename =
  try
    let ic = open_in filename in
    let rec go acc =
      match input_line ic with
      | line -> go (line :: acc)
      | exception End_of_file -> close_in ic; List.rev acc
    in
    Some (go [])
  with Sys_error _ -> None

(** Entry-relative text of the declaration span, or [None] when the
    span does not fit the file lines. *)
let cbl76_entry_text lines
    (entry_loc : Cabol_common.Ast.loc) =
  let ls = entry_loc.line_start and le = entry_loc.line_end in
  let total = List.length lines in
  if ls < 1 || le < ls || le > total then None
  else
    let arr = Array.of_list lines in
    let first = arr.(ls - 1) and last = arr.(le - 1) in
    if
      entry_loc.col_start > String.length first
      || entry_loc.col_end > String.length last
    then None
    else if ls = le then
      Some
        (String.sub first entry_loc.col_start
           (entry_loc.col_end - entry_loc.col_start))
    else
      let buf = Buffer.create 128 in
      Buffer.add_substring buf first entry_loc.col_start
        (String.length first - entry_loc.col_start);
      Buffer.add_char buf '\n';
      for i = ls to le - 2 do
        Buffer.add_string buf arr.(i);
        Buffer.add_char buf '\n'
      done;
      Buffer.add_substring buf last 0 entry_loc.col_end;
      Some (Buffer.contents buf)

(** Absolute (line, col) of the entry-relative [offset] in [text]:
    lines 1-based, columns 0-based (the codebase convention). *)
let cbl76_offset_pos entry_loc text offset =
  let line = ref entry_loc.line_start in
  let bol = ref 0 in
  let i = ref 0 in
  while !i < offset && !i < String.length text do
    if text.[!i] = '\n' then begin
      incr line;
      bol := !i + 1
    end;
    incr i
  done;
  let col_base = if !line = entry_loc.line_start then entry_loc.col_start else 0 in
  (!line, col_base + (offset - !bol))

(** Skip one gap unit (whitespace, a [*>] or full-line [*]
    comment, or a standalone IS word) at [i] in the entry fragment
    [text], mirroring the lexer's comment rules ([*>] anywhere; a
    bare [*] only as the first non-whitespace character of its
    line, which after a VALUE token can only start a comment —
    anything else there is a syntax error, and the entry parsed).
    Returns the advanced offset, or [None] when no gap unit starts
    at [i]. *)
let cbl76_skip_gap text i =
  let n = String.length text in
  if i >= n then None
  else
    let c = text.[i] in
    if c = ' ' || c = '\t' || c = '\n' || c = '\r' then
      Some (i + 1)
    else if
      c = '*' && i + 1 < n && text.[i + 1] = '>'
    then begin
      let j = ref (i + 2) in
      while !j < n && text.[!j] <> '\n' do
        incr j
      done;
      Some !j
    end
    else if c = '*' then begin
      (* Full-line comment iff only whitespace precedes it on its
         line. *)
      let k = ref (i - 1) in
      while !k >= 0
            && (text.[!k] = ' ' || text.[!k] = '\t' || text.[!k] = '\r')
      do
        decr k
      done;
      let at_line_start = !k < 0 || text.[!k] = '\n' in
      if at_line_start then begin
        let j = ref (i + 1) in
        while !j < n && text.[!j] <> '\n' do
          incr j
        done;
        Some !j
      end
      else None
    end
    else
      let is_word c =
        (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
        || (c >= '0' && c <= '9') || c = '_' || c = '-'
      in
      if
        (c = 'I' || c = 'i')
        && i + 1 < n
        && (text.[i + 1] = 'S' || text.[i + 1] = 's')
        && (i + 2 >= n || not (is_word text.[i + 2]))
      then Some (i + 2)
      else None

(** The VALUE literal's relative extent in the entry fragment
    [text], via the existing lexer (read-only use of the [token]
    function): token identity decides (comments are skipped and
    quotes handled exactly as the parser handles them, so a
    comment's [VALUE "a"] can never be mistaken for the real
    literal), while positions are anchored end-first. Only
    [lex_curr_p] (the token END) is trustworthy — the lexer's
    multi-part string/hex rules clobber [lex_start_p] — and the
    entry parsed, so between the LAST VALUE's end and the
    literal's end there is only gap (whitespace, comments, an
    optional IS). The literal starts where the gap scan from the
    VALUE end stops; its end is the lexer's token end (extended
    over the number for a leading MINUS). Returns [None] when the
    fragment does not lex to a VALUE literal (the caller falls back
    to the entry location). Any lexer failure means [None] — never
    a wrong location; per the lexer's M7 contract this uses
    [from_string]/[next_token], whose global state the next parse
    resets. *)
let cbl76_lex_literal entry_loc text =
  let module L = Cabol_parser.Lexer in
  let module P = Cabol_parser.Parser in
  try
    let lexbuf = L.from_string entry_loc.Cabol_common.Ast.filename text in
    let toks = ref [] in
    let budget = ref (String.length text * 2 + 10) in
    let finished = ref false in
    while not !finished && !budget > 0 do
      decr budget;
      let tok = L.next_token lexbuf in
      if tok = P.EOF then finished := true
      else
        toks := (tok, lexbuf.Lexing.lex_curr_p.Lexing.pos_cnum) :: !toks
    done;
    let toks = List.rev !toks in
    let last_vi = ref (-1) in
    let value_end = ref (-1) in
    List.iteri
      (fun i (tok, e) ->
        if tok = P.VALUE then (last_vi := i; value_end := e))
      toks;
    if !last_vi < 0 then None
    else
      let ntoks = List.length toks in
      let at j = if j < ntoks then Some (List.nth toks j) else None in
      (* The literal is the first non-IS token after VALUE; a
         leading MINUS extends over the number that follows. *)
      let lit_end =
        match at (!last_vi + 1) with
        | Some (tok, _) when tok = P.IS -> (
            match at (!last_vi + 2) with
            | Some (tok2, e2) when tok2 = P.MINUS -> (
                match at (!last_vi + 3) with
                | Some (_, e3) -> Some e3
                | None -> Some e2)
            | Some (_, e2) -> Some e2
            | None -> None)
        | Some (tok, e) when tok = P.MINUS -> (
            match at (!last_vi + 2) with
            | Some (_, e2) -> Some e2
            | None -> Some e)
        | Some (_, e) -> Some e
        | None -> None
      in
      (match lit_end with
      | None -> None
      | Some e ->
          let i = ref !value_end in
          let stop = ref false in
          while !i < e && !i < String.length text && not !stop do
            match cbl76_skip_gap text !i with
            | Some j -> i := j
            | None -> stop := true
          done;
          if !i >= 0 && !i < e && e <= String.length text then
            Some (!i, e)
          else None)
  with _ -> None

(** The VALUE literal's location and source spelling for the entry at
    [entry_loc]: the lexer-found literal span when the file reads,
    else the entry location with [None] (the caller renders the
    VALUE from the AST). Only the first error is needed, so the
    file is read lazily here. *)
let cbl76_value_loc entry_loc =
  match cbl76_read_lines entry_loc.Cabol_common.Ast.filename with
  | None | Some [] -> (entry_loc, None)
  | Some lines -> (
      match cbl76_entry_text lines entry_loc with
      | None -> (entry_loc, None)
      | Some text -> (
          match cbl76_lex_literal entry_loc text with
          | None -> (entry_loc, None)
          | Some (lit_start, lit_end) ->
              let line1, col1 =
                cbl76_offset_pos entry_loc text lit_start
              in
              let line2, col2 =
                cbl76_offset_pos entry_loc text lit_end
              in
              ( {
                  Cabol_common.Ast.filename = entry_loc.Cabol_common.Ast.filename;
                  line_start = line1;
                  line_end = line2;
                  col_start = col1;
                  col_end = col2;
                },
                Some (String.sub text lit_start (lit_end - lit_start)) )))

(** Fallback VALUE rendering from the AST (file unreadable). *)
let cbl76_value_fallback = function
  | Some (OpLiteral s) -> Printf.sprintf "%S" s
  | Some (OpIdentifier id) -> id
  | Some (Cabol_common.Ast.OpInteger n) -> string_of_int n
  | Some (Cabol_common.Ast.OpDecimal (v, sc)) ->
      Cabol_common.Ast_pp.decimal_literal_text v sc
  | Some (Cabol_common.Ast.OpBool b) -> if b then "TRUE" else "FALSE"
  | _ -> "?"

(** CBL-76 (user decision 2026-10-27 + controller decision 2):
    refuse the first numeric item with a non-numeric VALUE, or
    the first 88-level condition name with a non-numeric VALUE
    under a numeric conditional variable — on the Cardano target
    only (the Midnight lowering is untouched). Runs on
    declarations before the data-division lowering (hence before
    the PIC/VALUE width check, so a numeric item with a text VALUE
    reports CBL-76 at the literal), right after the CBL-61 clash
    check. Acceptance comes
    ONLY from the AST (item VALUE: [OpLiteral] vs [OpInteger];
    88 VALUE: [cn_value] integer text or not); the source only
    locates the literal, via the existing lexer. *)
let check_cbl76_numeric_values ~cbl57_active data_div =
  if cbl57_active then (
    let rec first candidates =
      match candidates with
      | [] -> ()
      | Cbl76_item (entry_loc, desc) :: _ ->
          let loc, spelling = cbl76_value_loc entry_loc in
          let value_text =
            match spelling with
            | Some s -> s
            | None -> cbl76_value_fallback desc.value
          in
          let pic =
            match desc.picture with Some p -> p | None -> "9"
          in
          Error.raise
            (Error.StringRule
               ( loc,
                 "CBL-76",
                 Printf.sprintf
                   "numeric item %s (PIC %s) cannot have the alphanumeric \
                    VALUE %s; hint: use VALUE 42, or declare %s PIC X(3)"
                   desc.name pic value_text desc.name ))
      | Cbl76_cond (entry_loc, parent, cn) :: rest ->
          let loc, spelling = cbl76_value_loc entry_loc in
          if cbl76_cond_value_is_non_numeric cn then
            let value_text =
              match spelling with
              | Some s -> s
              | None -> Printf.sprintf "%S" cn.cn_value
            in
            let pic =
              match parent.picture with Some p -> p | None -> "9"
            in
            Error.raise
              (Error.StringRule
                 ( loc,
                   "CBL-76",
                   Printf.sprintf
                     "condition %s of numeric item %s (PIC %s) cannot have \
                      the alphanumeric VALUE %s; hint: use a numeric \
                      VALUE, or declare %s PIC X(n)"
                     cn.cn_name parent.name pic value_text parent.name ))
          else first rest
    in
    first
      (cbl76_collect_violations data_div.node.working_storage
         data_div.node.linkage_records))

(** Lane 45 G3: true iff [desc] declares a BYTE-STRING item with a
    numeric or boolean VALUE. [USAGE BYTE-STRING] parses to usage
    [Data] with [declared_type] [DtByteString], so the usage alone
    cannot tell it from a plain [USAGE DATA] item (whose integer
    VALUE D2 honors). Only the producible numeric/boolean VALUE
    shapes ([OpInteger] — incl. [ZERO]/[ZEROS]/[ZEROES] — and
    [OpBool] for [TRUE]/[FALSE]) count; alphanumeric, hex and
    [LOW-VALUE(S)] VALUEs bind bytes and stay legal. WORKING-STORAGE
    only: a LINKAGE VALUE never reaches a binding (linkage reads the
    datum), so there is no silent kind switch to refuse there. *)
let cbl78_violates (desc : data_description) =
  desc.declared_type = Some Cabol_common.Ast.DtByteString
  && (match desc.value with
     | Some
         (Cabol_common.Ast.OpInteger _
         | Cabol_common.Ast.OpDecimal _
         | Cabol_common.Ast.OpBool _) ->
         true
     | _ -> false)

(** All CBL-78 candidates in document order (subordinates included,
    like the CBL-76 scan). *)
let cbl78_collect_violations ws_entries =
  let rec scan_entries entries =
    List.concat_map
      (fun (entry : data_entry node) ->
        match entry.node with
        | ConditionName _ -> []
        | DataDescription d ->
            let here =
              if cbl78_violates d then [ (entry.loc, d) ] else []
            in
            here @ scan_entries d.subordinates)
      entries
  in
  scan_entries ws_entries

(** Lane 45 G3 (controller decision, round 3): refuse the first
    BYTE-STRING item with a numeric or boolean VALUE — on the Cardano
    target only (the Midnight lowering is untouched). A byte string
    cannot hold a number: D2 would otherwise bind the VALUE to a
    UPLC integer (the documented lane-37 rule for plain items, kept
    for numeric USAGE BINARY/DATA), silently switching the item's
    kind. Runs on declarations right after the CBL-76 check (hence
    before the PIC/VALUE width check and before any statement check),
    located at the VALUE literal through the same source slice the
    CBL-76 check reads. *)
let check_cbl78_bytestring_values ~cbl57_active data_div =
  if cbl57_active then (
    match cbl78_collect_violations data_div.node.working_storage with
    | [] -> ()
    | (entry_loc, desc) :: _ ->
        let loc, spelling = cbl76_value_loc entry_loc in
        let value_text =
          match spelling with
          | Some s -> s
          | None -> (
              match desc.value with
              | Some (Cabol_common.Ast.OpInteger n) -> string_of_int n
              | Some (Cabol_common.Ast.OpBool b) ->
                  if b then "TRUE" else "FALSE"
              | _ -> "?")
        in
        let class_ =
          match desc.value with
          | Some (Cabol_common.Ast.OpBool _) -> "boolean"
          | _ -> "numeric"
        in
        let pic =
          match desc.picture with
          | Some p -> Printf.sprintf " (PIC %s)" p
          | None -> ""
        in
        Error.raise
          (Error.StringRule
             ( loc,
               "CBL-78",
               Printf.sprintf
                 "BYTE-STRING item %s%s cannot have the %s VALUE %s; a \
                  byte string cannot hold a number"
                 desc.name pic class_ value_text )))

(* Lane 45 R5: true iff [desc] declares a numeric item (any usage,
    any level) with an integer VALUE that does not fit the PIC:
    either the VALUE needs more digits than the picture holds, or it
    is negative while the picture is unsigned. Standard VALUE rules
    prohibit nonzero-digit truncation and require the value to fit
    the picture; a REDEFINES alias without its own VALUE reads the
    base's storage (like CBL-76) and stays unchecked. Zero always
    fits; a signed picture accepts a negative VALUE whose digits fit.
    (Digit width is [Redefines_utils.pic_length], which skips the S
    and V positions.) *)
(** Lane 86 r29 (ADDENDUM 17(1)): true iff aligning the literal
    value [v/10^s_dec] to the receiver unit overflows the 63-bit
    carrier (the init binding saturates; the violation refuses with
    a location). *)
let cbl80_decimal_overflows pic v s_dec =
  match Transform_perf.pic_decimal_slots pic with
  | None -> false
  | Some unit ->
      Transform_perf.align_init_value ~ptrunc:true v s_dec unit = None

(** Lane 86 r29: the integer-VALUE twin (integer VALUEs skip
    trailing-P truncation, so [~ptrunc:false], matching the init
    binding). *)
let cbl80_violates_int_over63 pic n =
  match Transform_perf.pic_decimal_slots pic with
  | None -> false
  | Some unit ->
      Transform_perf.align_init_value ~ptrunc:false n 0 unit = None

let cbl80_violates (desc : data_description) =
  (desc.redefines = None || desc.value <> None)
  && (match desc.picture with
     | Some pic when Transform_perf.pic_is_numeric_storage pic -> (
         let signed =
           String.contains (String.uppercase_ascii pic) 'S'
         in
         match desc.value with
         | Some (Cabol_common.Ast.OpInteger n) -> (
             let digits = String.length (string_of_int (abs n)) in
             (* Lane 86 r32 (review r30 B3): the integer width is
                the integer-digit slots ([Transform_perf.pic_int_slots]),
                not the total picture length: [PIC 9V9 VALUE 12]
                refuses (two integer digits into one slot) while
                [VALUE 1.5] fits. Zero always fits. *)
             let width = Transform_perf.pic_int_slots pic in
             (* Lane 86 r29: the aligned value must also fit the
                63-bit carrier (a huge VALUE into a wide V picture
                passes the digit count but cannot bind). *)
             let over63 =
               match Transform_perf.pic_decimal_slots pic with
               | None -> false
               | Some unit ->
                   Transform_perf.align_init_value ~ptrunc:false n 0 unit
                   = None
             in
             (n <> 0 && digits > width)
             || (n < 0 && not signed)
             || over63)
         | Some (Cabol_common.Ast.OpDecimal (v, s)) -> (
             (* Lane 86 r29: the integer part digits keep the
                digit-count rule; a negative decimal into an unsigned
                picture refuses; a scaled value past the 63-bit
                carrier refuses. Extra fraction digits truncate at
                init (MOVE rules), they never refuse.
                Lane 86 r32 (review r30 B3): like the integer branch,
                the integer part compares against the integer-digit
                slots: [PIC 9V9 VALUE 12.5] refuses, [VALUE 1.5]
                fits, and a zero integer part always fits. *)
             let int_digits =
               String.length (string_of_int (abs v)) - s
             in
             let width = Transform_perf.pic_int_slots pic in
             (v <> 0 && int_digits > width)
             || (v < 0 && not signed)
             || cbl80_decimal_overflows pic v s)
         | _ -> false)
     | _ -> false)

(** All CBL-80 candidates in document order (subordinates included,
    like the CBL-76 scan). *)
let cbl80_collect_violations ws_entries =
  let rec scan_entries entries =
    List.concat_map
      (fun (entry : data_entry node) ->
        match entry.node with
        | ConditionName _ -> []
        | DataDescription d ->
            let here =
              if cbl80_violates d then [ (entry.loc, d) ] else []
            in
            here @ scan_entries d.subordinates)
      entries
    in
  scan_entries ws_entries

(** Lane 45 R5: refuse the first numeric item whose integer VALUE
    does not fit its PIC — on the Cardano target only (the Midnight
    lowering is untouched). A numeric VALUE binds the COBOL integer,
    so an oversized VALUE (more digits than the picture, or a
    negative VALUE on an unsigned picture) cannot stand. Runs on
    declarations right after the CBL-78 check (disjoint shapes:
    CBL-76 is a numeric PIC with a non-numeric VALUE, CBL-78 a
    BYTE-STRING item with a numeric/boolean VALUE, #151 a text
    VALUE width), located at the VALUE literal through the same
    source slice the CBL-76 check reads. WORKING-STORAGE only: a
    LINKAGE VALUE never reaches a binding, so there is no stored
    value to check there. *)
let check_cbl80_numeric_value_fits ~cbl57_active data_div =
  if cbl57_active then (
    match cbl80_collect_violations data_div.node.working_storage with
    | [] -> ()
    | (entry_loc, desc) :: _ ->
        let loc, spelling = cbl76_value_loc entry_loc in
        let value_text =
          match spelling with
          | Some s -> s
          | None -> (
              match desc.value with
              | Some (Cabol_common.Ast.OpInteger n) -> string_of_int n
              | Some (Cabol_common.Ast.OpDecimal (v, s)) ->
                  Cabol_common.Ast_pp.decimal_literal_text v s
              | _ -> "?")
        in
        let pic =
          match desc.picture with Some p -> p | None -> "9"
        in
        let reason =
          match desc.value with
          | Some (Cabol_common.Ast.OpInteger n)
            when n < 0
                 && not
                      (String.contains (String.uppercase_ascii pic) 'S')
            ->
              Printf.sprintf
                "PIC %s is unsigned but the VALUE is negative; add S \
                 to the PIC or use a non-negative VALUE" pic
          | Some (Cabol_common.Ast.OpDecimal (v, _))
            when v < 0
                 && not
                      (String.contains (String.uppercase_ascii pic) 'S')
            ->
              Printf.sprintf
                "PIC %s is unsigned but the VALUE is negative; add S \
                 to the PIC or use a non-negative VALUE" pic
          | Some (Cabol_common.Ast.OpDecimal (v, s))
            when cbl80_decimal_overflows pic v s ->
              Printf.sprintf
                "the VALUE %s aligned to PIC %s exceeds the 63-bit \
                 integer range; use a smaller VALUE or fewer fraction \
                 digits" value_text pic
          | Some (Cabol_common.Ast.OpInteger n)
            when cbl80_violates_int_over63 pic n ->
              Printf.sprintf
                "the VALUE %s aligned to PIC %s exceeds the 63-bit \
                 integer range; use a smaller VALUE or fewer fraction \
                 digits" value_text pic
          | Some (Cabol_common.Ast.OpInteger n) ->
              let digits = String.length (string_of_int (abs n)) in
              let width = Transform_perf.pic_int_slots pic in
              Printf.sprintf "%s needs %d digit%s but PIC %s holds %d; \
                              use a wider PIC or a smaller VALUE"
                value_text digits
                (if digits = 1 then "" else "s")
                pic width
          | Some (Cabol_common.Ast.OpDecimal (v, s)) ->
              let int_digits =
                max 1 (String.length (string_of_int (abs v)) - s)
              in
              let width = Transform_perf.pic_int_slots pic in
              Printf.sprintf "%s needs %d integer digit%s but PIC %s holds %d; \
                              use a wider PIC or a smaller VALUE"
                value_text int_digits
                (if int_digits = 1 then "" else "s")
                pic width
          | _ -> Printf.sprintf "does not fit PIC %s" pic
        in
        Error.raise
          (Error.StringRule
             ( loc,
               "CBL-80",
               Printf.sprintf "numeric item %s (PIC %s) cannot have the \
                               VALUE %s: %s" desc.name pic value_text
                 reason )))

(** Lane 37 round 7 (controller decision 1): ONE classifier,
    allow-list. [operand_runtime_kind] is the only kind answer on
    the STRING/UNSTRING/LENGTH OF paths; the pre-pass feeds it. A
    PIC 9 declaration is never taken as proof of an integer — every
    fact below is keyed by STORAGE (the binding the lowering
    reads, via the shared resolver): a REDEFINES alias and its
    base share one storage, so a write through either name is a
    write to the storage and an alias read classifies by the
    storage.

    The allow-list (each proven source with the lowering seam that
    decides the stored representation):

    - integer literal ([OpInteger]; [scalar_default] binds [VInt]).
    - arithmetic results: [COMPUTE] with an operator ([AEBinary];
      transform.ml COMPUTE dispatch [~2305]: [PAdd]/[PSub]/[PMul]/
      [PDiv] fault on bytes rather than store them), [ADD]/[SUBTRACT]
      destinations (transform.ml ADD/SUBTRACT dispatches: [PAdd]/
      [PSub] of the current value), and [LENGTH OF] ([AELengthOf]
      always yields an integer).
    - [PERFORM VARYING] counter with integer [FROM] and [BY]
      (transform_perform.ml [transform_perform_varying ~577]: the
      counter binds the FROM term verbatim first, stepped by BY).
    - [INSPECT TALLYING] counters and STRING/UNSTRING pointer and
      [TALLYING] destinations: integers by construction.
    - [MOVE]/[MOVE WITH DISCLOSURE]/bare-[COMPUTE]/[SET] index
      [TO] from an operand that itself classifies [Int].
    - [SET] condition: the parent flag takes the 88's VALUE —
      proven [Int] iff [cn_value] parses as an integer.
    - [EVALUATE MATCHING] arm binds (transform.ml
      [transform_evaluate_matching ~6343]): PIC-directed unwraps
      of the bind's own declaration — the PIC-directed conversion
      the lowering performs at the bind (transform.ml
      [transform_evaluate_matching]'s [unwrap_for_bind]): a MAP-OF
      name binds raw Data; otherwise the WS-first declaration's own
      picture decides (uppercase X/A unwraps to bytes, a picture
      containing '9' to integer); PIC-less and undeclared names bind
      raw Data. Mirrored exactly ([lane37_match_bind_proof]).
    - [MOVE CORRESPONDING] leaves (transform.ml
      [transform_move_corresponding]): per-leaf verbatim
      rebinds — the destination leaf proves the source leaf's
      kind. The leaf walk IS the lowering's walk (the shared
      [corr_leaf_paths]/[corr_match_pairs] pairing: a dataless
      88-only group contributes no leaf there either, and an unmoved
      pair records no write).
    - text literals ([OpLiteral]; [Bytes]) and [STRING INTO]
      targets (transform.ml [~3241]: byte strings) prove [Bytes].
    - [TRUE]/[FALSE] literals and the allow-listed Bool builtins
      ([lane37_bool_function]) prove [Bool].
    - a list-initial table ([OCCURS n], [n > 0]) with every write to
      the unsubscripted name storing a proven list (a copy of a
      [List]-proven operand) proves [List]; any scalar write to the
      unsubscripted name drops it ([lane37_list_candidate]).
    - binder-observed reads: a [SEARCH VARYING] index ([ScopeSearch])
      observes the position's [VInt] literal ([Int]); a [PERFORM
      VARYING] counter ([ScopeCounter]) observes [Int] iff FROM and
      BY both carry [Int]; a PIC-converted [EVALUATE MATCHING] bind
      ([ScopeMatch]) observes its conversion proof. Reads resolve
      through the lowering's own resolver with the lowering's own
      override spellings (exact case, exact qualification), and a
      binder entry proves only while no write in the program targets
      its bound variable ([lane37_entry_live]).

    Everything else is [Unknown]: [FUNCTION] results not proven,
    [CALL ... RETURNING], MAP key/value binders and copies of them,
    LINKAGE/DATA leaves unless a proven rule covers them (the
    LINKAGE PIC rule in [operand_runtime_kind]), table elements
    (element reads/writes are Data-list machinery),
    [UNSTRING INTO] targets, [INSPECT]/[INSPECT REPLACING]
    targets, and any statement not listed above (no [INITIALIZE]
    statement exists in CABOL; [GOBACK]/[ACCEPT]/[DISPLAY]/[EXIT]/
    [CONTINUE]/[VALIDATE]/[ASSERT]/[REJECT] store nothing; [IF]/
    [EVALUATE]/[SEARCH]/[PERFORM] bodies recurse; [PERFORM
    PARAGRAPH]/[THRU] add nothing — every paragraph is walked, so
    every store is live).

    Provenance is a greatest fixpoint over storages: start with
    every candidate storage proven, drop any storage with a write
    that is not proven under the current sets, repeat until
    stable. A missed case costs a decided digit, never a changed
    base success or a wrong refusal: [Unknown] always means base
    behavior on lane 37 (read the value as-is) and no refusal on
    lanes 36/38. *)

(** Lane 37 round 7: STORAGE keys. A storage is the binding the
    lowering reads, keyed by REDEFINES-equivalence, not by bare
    name: a REDEFINES alias and its ultimate base share one key,
    so a write through either name is a write to the storage and
    an alias read classifies by the storage; same-named items in
    different records (the R6 F2 shape) stay DISTINCT storages, so
    a qualified read answers from its own winning declaration.
    G3.4 (user decision 2026-10-30 "Restrict WS duplicates",
    blocker 4): keys encode the 01 record and full declaration path
    (outermost-first names joined by ["\x00"], e.g. [G, A, N] ->
    ["G\x00A\x00N"]), not the immediate parent and name — so G.A.N
    and H.A.N are distinct storages. An alias takes its ultimate
    base's key (resolved to the base declaration when the base name
    is unique; its own key otherwise, proving nothing — never a
    wrong proof). The case-sensitive assoc walk mirrors
    [transform_identifier]/[redefines_splice_write] exactly
    (cycle-guarded); everything is uppercased after. *)
let lane37_key_join record name = record ^ "\x00" ^ name

(** Join an outermost-first declaration path into a storage key. *)
let lane37_key_of_path path =
  String.concat "\x00" (List.map String.uppercase_ascii path)

(** G3.4: the full declaration path of [d] (outermost ancestor
    first, [d]'s own name last), by physical identity against the
    same post-desugar trees the resolver scans. [None] when [d] is
    not found (defensive; callers fall back to the record they
    know). *)
let lane37_path_of_desc ctx (d : data_description) =
  let rec scan ancestors entries =
    List.find_map
      (fun entry ->
        match entry.node with
        | DataDescription dd when dd == d ->
            Some (List.rev (dd.name :: ancestors))
        | DataDescription dd -> scan (dd.name :: ancestors) dd.subordinates
        | ConditionName _ -> None)
      entries
  in
  scan [] ctx.working_storage_entries

(** The plain (non-alias) storage key of [d]: its 01 record and
    full path; the known immediate-parent [record_opt] (or "")
    only when the path scan misses. *)
let lane37_plain_key_of_desc ctx record_opt (d : data_description) =
  match lane37_path_of_desc ctx d with
  | Some path -> lane37_key_of_path path
  | None ->
      let upper_name = String.uppercase_ascii d.name in
      let record =
        match record_opt with
        | Some record -> String.uppercase_ascii record
        | None -> ""
      in
      lane37_key_join record upper_name

(** The WS declaration carrying [name] (case-insensitive) with its
    path, when exactly one exists — the sound base target for an
    alias key. Zero or several matches (a duplicated base) yield
    [None]: the alias then keys by its own declaration and proves
    nothing through the base. *)
let lane37_unique_named_desc ctx name =
  let want = String.uppercase_ascii name in
  let rec scan ancestors entries acc =
    List.fold_left
      (fun acc entry ->
        match entry.node with
        | DataDescription dd ->
            let acc =
              if String.uppercase_ascii dd.name = want then
                (dd, List.rev (dd.name :: ancestors)) :: acc
              else acc
            in
            scan (dd.name :: ancestors) dd.subordinates acc
        | ConditionName _ -> acc)
      acc entries
  in
  (match scan [] ctx.working_storage_entries [] with
  | [ one ] -> Some one
  | _ -> None)

(** Lane 39 (CBL-77/A3): true iff the description [d] is itself a
    REDEFINES alias — either carrying its own REDEFINES clause or
    sitting under a group REDEFINES (whose elementary subordinates
    the map registers, DEF-B-03). Name-sharing alone is not aliasing:
    an item that merely shares its spelling with an unrelated
    redefines entry keeps its own storage key, so the classifier
    reads the qualified declaration (a qualified read of the item
    proves from its own storage, never the hijacked base's bucket).
    Physical identity ([==]) against the declared trees — never a
    name scan. *)
let desc_is_redefines_alias ctx (d : data_description) =
  d.redefines <> None
  ||
  let rec subtree_contains g d =
    List.exists
      (fun entry ->
        match entry.node with
        | DataDescription s -> s == d || subtree_contains s d
        | ConditionName _ -> false)
      g.subordinates
  in
  let rec under entries =
    List.exists
      (fun entry ->
        match entry.node with
        | DataDescription g ->
            (g.redefines <> None && subtree_contains g d)
            || under g.subordinates
        | ConditionName _ -> false)
      entries
  in
  under ctx.working_storage_entries
  || under
       (List.concat_map
          (fun (_, _, entries) -> entries)
          ctx.linkage_records)

(** The storage key of the description [d] whose immediate parent
    record is [record] ([None] when unknown — then scanned by
    identity). G3.4: plain items key by 01 record and path; an alias
    takes its ultimate base's key. *)
let lane37_key_of_desc ctx record_opt (d : data_description) =
  match
    (if desc_is_redefines_alias ctx d then
       List.assoc_opt d.name ctx.redefines
     else None)
  with
  | Some _ ->
      (* A REDEFINES alias: the ultimate base's key — the base
         declaration's own 01+path key when the base name denotes
         exactly one declaration; the alias's own key otherwise (a
         key no other storage holds, so the read proves [Unknown]
         — a base with no WS description likewise proves nothing). *)
      let base = follow_redefines ctx d.name in
      (match lane37_unique_named_desc ctx base with
      | Some (_, base_path) -> lane37_key_of_path base_path
      | None -> lane37_plain_key_of_desc ctx record_opt d)
  | None -> lane37_plain_key_of_desc ctx record_opt d

(** True iff [pic] is an alphanumeric slot (PIC X/A,
    case-insensitive) — the same rule [Transform.string_pic_is_alpha]
    uses on the classifier side. *)
let lane37_pic_is_alpha pic =
  String.contains pic 'X' || String.contains pic 'x'
  || String.contains pic 'A' || String.contains pic 'a'

(** True iff [d] has the scalar shape provenance can reason about:
    no DATA children (an 88 child is fine), no OCCURS, no MAP-OF,
    not optional, DISPLAY usage. Groups, tables, USAGE DATA/BINARY
    and friends keep today's lowering (base behavior) and never
    prove a kind. *)
let lane37_scalar_shape (d : data_description) =
  (not (has_data_children d))
  && d.occurs = None && (not d.occurs_dynamic)
  && d.map_of = None && (not d.optional_item)
  && (match d.usage with None | Some Display -> true | _ -> false)

(** True iff [d] may start proven [Int]: scalar shape, an integer
    initial binding ([ws_desc_binds_integer], the exact mirror of
    [Transform_perf.scalar_default]), and a numeric picture or no
    picture (the PIC 9/S9 gate for the [Int] answer lives in
    [operand_runtime_kind]; the PIC-less case feeds the CBL-73 /
    delimiter tier-2 rules). *)
let lane37_int_candidate (d : data_description) =
  lane37_scalar_shape d && ws_desc_binds_integer d
  && (match d.picture with
     | Some pic -> cbl76_numeric_pic pic
     | None -> true)

(** True iff [d] may start proven [Bytes]: scalar shape, a bytes
    initial binding, and an alphanumeric picture or no picture. *)
let lane37_bytes_candidate (d : data_description) =
  lane37_scalar_shape d && not (ws_desc_binds_integer d)
  && (match d.picture with
     | Some pic -> lane37_pic_is_alpha pic
     | None -> true)

(** No WS storage ever proves [Bool]: an [OpBool] VALUE binds
    integer 0 ([scalar_default]'s [Some _] case), so no initial
    binding is a Bool. [Bool] answers come only from [TRUE]/[FALSE]
    literals and the allow-listed Bool builtins. The fixpoint keeps
    the (always empty) Bool set so the write rule holds uniformly. *)

(** Lane 37 round 7: the proven-[Bool] FUNCTION allow-list.
    Every name below evaluates to a UPLC Bool on every path
    (verify* / comparison primops); every other FUNCTION result is
    [Unknown] (the builtin table mixes integers, bytestrings, bools
    and Data). LD-C4: canonical spellings only (aliases are refused
    before lowering, so they never reach this match). *)
let lane37_bool_function fname =
  (* LD-C4: resolve through the canonical key so alias spellings
     classify exactly as before (the refusal itself is reported by the
     checker and the dispatch below). *)
  match Cabol_validation.Type_checker.canonical_function_key fname with
  | "VERIFY-ED25519-SIGNATURE"
  | "VERIFY-ECDSA-SECP256K1-SIGNATURE"
  | "VERIFY-SCHNORR-SECP256K1-SIGNATURE" -> true
  | "EQUALS-BYTES" -> true
  | "LT-BYTES" -> true
  | "LESS-THAN-EQUALS-BYTESTRING" -> true
  | "EQ-INTEGER" | "LESS-THAN-INTEGER" | "LE-INTEGER" -> true
  | "EQ-DATA" -> true
  | _ -> false

(** The storage key the shared operand resolution reads, or
    [None] when the read is not a WS scalar storage (linkage /
    script-param / local / element / fault reads never prove).
    Overrides resolve through the one override rule (an identity
    layer over a WS item reads the item's key; any other holding
    proves nothing). REDEFINES aliases resolve to their ultimate
    base key, so an alias read classifies by the storage;
    same-named items in different records keep distinct keys
    (R6 F2). G3.4: the alias key is the ultimate base
    declaration's own 01+path key when the base name is unique;
    a key no storage holds otherwise (the read proves [Unknown],
    never wrong). *)
let lane37_alias_key ctx base_name =
  let base = follow_redefines ctx base_name in
  (match lane37_unique_named_desc ctx base with
  | Some (_, base_path) -> lane37_key_of_path base_path
  | None -> lane37_key_join "" (String.uppercase_ascii base))

(** The item a WS declaration chain read binds: the last
    declaration in pre-order (outermost group first, the item
    itself last) — the declaration that owns the binding the
    lowering reads. *)
let ws_chain_last chain =
  match List.rev chain with
  | last :: _ -> Some last
  | [] -> None

(** The table a WS declaration chain LENGTH measures: the nearest
    OCCURS (or OCCURS DYNAMIC) ancestor-or-self from the item
    upward, else the item itself. A table column has no OCCURS of
    its own, but its storage is its owning table's list — round 4
    keeps the base list count for any OCCURS item (lane-29 r12
    pins N=3 for columns where the scalar width rule would give
    1). Used only by the AELengthOf site. *)
let ws_chain_length_table chain =
  let rec go = function
    | [] -> None
    | d :: rest ->
        if d.occurs <> None || d.occurs_dynamic then Some d else go rest
  in
  match go (List.rev chain) with
  | Some _ as t -> t
  | None -> ws_chain_last chain

let lane37_key_of_decl ctx op decl =
  let ws_key record_opt d = lane37_key_of_desc ctx record_opt d in
  (* A chain with an OCCURS item-or-ancestor reads the owning
     table's storage (B2: an inherited column reads the table's
     list), keyed by the table description's own parent record.
     A scalar chain reads its item's key, as before. *)
  let chain_key record_opt chain =
    match nearest_occurs_desc chain with
    | Some t -> Some (lane37_key_of_desc ctx None t)
    | None -> (
        match ws_chain_last chain with
        | Some last -> Some (ws_key record_opt last)
        | None -> None)
  in
  match decl with
  | D_bare (R_ws chain) | D_ws_qual chain -> chain_key None chain
  | D_bare (R_redefines info) ->
      Some (lane37_alias_key ctx info.Redefines_types.base_field)
  | D_bare (R_override _) -> (
      match operand_field_name op with
      | None -> None
      | Some name -> (
          match override_holding_of ctx name with
          | H_ws_item chain -> chain_key None chain
          | H_alias { base_name; _ } ->
              Some (lane37_alias_key ctx base_name)
          | H_linkage_item _ | H_other -> None))
  | D_bare (R_linkage _ | R_script_param _ | R_select _ | R_unknown)
  | D_linkage_qual _ | D_fault_field_not_found _ | D_fault_unresolved _ ->
      None

(** Every owning-table storage key a scalar write through the
    multiply-bound name [name] must invalidate (round 12, controller
    decision F1): the nearest OCCURS item-or-ancestor's key for every
    WS chain ending in [name] that carries one. The lowering writes
    the last-match binding, which flow-insensitive analysis cannot
    name — over-marking only ever drops a proof (safe). Empty unless
    [name] is multiply-bound with an OCCURS-carrying chain. *)
let lane37_exempt_table_keys ctx name =
  if not (is_cbl62_exempt ctx name) then []
  else
    let rec scan entries path acc =
      List.fold_left
        (fun acc entry ->
          match entry.node with
          | DataDescription d ->
              let chain = path @ [ d ] in
              let acc =
                if same_ident d.name name then
                  match nearest_occurs_desc chain with
                  | Some t -> lane37_key_of_desc ctx None t :: acc
                  | None -> acc
                else acc
              in
              scan d.subordinates chain acc
          | ConditionName _ -> acc)
        acc entries
    in
    List.sort_uniq String.compare
      (scan ctx.working_storage_entries [] [])

(** All storage keys a write to the bare spelling [name] may
    land on: the key of every WS description so named, in any
    record (the lowering writes the winning binding, which
    flow-insensitive analysis cannot name). A REDEFINES alias's
    own description keys to its base, so both land together.
    Over-marking only ever drops a proof (safe); keys with no
    candidate storage are ignored by the fixpoint. A scalar write
    through a multiply-bound name additionally lands on every table
    its chains resolve to (F1). *)
let lane38_builtin_key name =
  lane37_key_join "BUILTIN!" (String.uppercase_ascii name)

let lane38_is_builtin_name ctx name =
  same_ident name "CURRENT-POLICY-ID"
  || same_ident name "CURRENT-SPENDING-UTXO"
  || is_minting_payload_symbol ctx name

let lane37_write_keys ctx name =
  let rec scan record entries acc =
    List.fold_left
      (fun acc entry ->
        match entry.node with
        | DataDescription d ->
            let acc =
              if same_ident d.name name then
                lane37_key_of_desc ctx (Some record) d :: acc
              else acc
            in
            scan d.name d.subordinates acc
        | ConditionName _ -> acc)
      acc entries
  in
  let ws =
    List.sort_uniq String.compare
      (scan "" ctx.working_storage_entries []
      @ lane37_exempt_table_keys ctx name)
  in
  (* X2: a write to a built-in name with no WS homonym still shadows
     the built-in binding in the lowering (TLet), so record it under a
     synthetic key (never a WS key: "BUILTIN!" is not a COBOL
     identifier). Without this the write would vanish ([]) and the
     built-in proof would be wrongly kept. *)
  match ws with
  | _ :: _ -> ws
  | [] when lane38_is_builtin_name ctx name -> [ lane38_builtin_key name ]
  (* Lane 34 round 9: a write to a name with no WS homonym (a binder
     spelling never declared in WS, e.g. a MAP binder with no
     homonym) still rebinds the name in the lowering (the write
     targets the binder's TLet), so record it under the empty key —
     never a storage key — with its spelling instead of vanishing.
     Without this the write is invisible to the void rule and the
     binder fact is wrongly kept. The fixpoint ignores the empty key
     (no storage key is empty) and [written] filters it. *)
  | [] -> [ "" ]

(** The storage key the operand [op] reads under the shared
    resolution (the pre-pass context carries no overrides, so this
    is the resolution the lowering starts from). [None] for
    non-storage reads. *)
let lane37_storage_key_of_operand ctx op =
  lane37_key_of_decl ctx op (resolve_operand_decl ctx op)

(** Names bound by iteration/binder statements in the current walk
    scope, with the proofs a read through the binding carries. Every
    entry mirrors the lowering's own binding mechanism EXACTLY — the
    same case rule (binders are case-sensitive: [k] is not [K],
    because the shared resolution consults [local_overrides] with
    the case-sensitive assoc and [lookup_var] is the identity) and
    the
    same qualification rule ([K OF SRCG] reads the qualified
    binding, never the index, through the shared qualified
    resolution) — so a read resolves to the binder in the proof
    walk iff the lowering reads the binder there:

    - [ScopeSearch v]: [SEARCH T VARYING v] installs the identity
      override [(v, (v, K_element))] ([transform_search_unrolled]).
      A bare read spelling [v] EXACTLY resolves [D_bare (R_override)]
      and observes the position's [VInt] literal ([Int]); any other
      spelling misses the override and resolves on; a qualified
      read resolves through the shared qualified resolution (never
      the binder).
    - [ScopeMap (k, vv)]: [PERFORM VARYING k, vv IN map] installs
      [(k, k); (vv, vv)] ([transform_perform_varying_map]); the
      bindings hold raw Data, so reads through them prove nothing.
    - [ScopeCounter (v, from_op, by_op)]: [PERFORM VARYING v]
      installs NO override — the counter binds [v] itself as the
      fix-combinator parameter. A bare read of the exact spelling
      [v] that otherwise resolves to a plain value binding
      ([D_bare] of a WS chain or unknown, or a same-spelled script
      parameter the counter shadows) observes the counter: [Int]
      iff the FROM and BY operands both carry [Int] (evaluated in
      the ENCLOSING scope — FROM/BY run before the binding,
      exactly like the counter's [W_copy2] write).
    - [ScopeMatch (b, proof)]: an [EVALUATE MATCHING] arm bind of
      spelling [b] installs NO override — the arm body binds the
      exact spelling ([transform_evaluate_matching]'s
      [build_arm_body] TLet's [b]). A bare read of the exact
      spelling that otherwise resolves to a plain value binding
      observes the bind: [proof] (the PIC-directed conversion the
      lowering performs at the bind — [Some p] iff it unwraps by
      PIC, mirrored from [unwrap_for_bind]; [None] for a raw
      unconverted Data bind, which proves nothing).

    A read resolving to anything else (a qualified binding, an alias
    extraction, a LINKAGE field, a fault) never observes a binder.
    The innermost entry binding the produced variable wins — exactly
    the CPS shadowing. Entries compare structurally; two textually
    identical binders in nested scopes carry identical proofs. *)
type lane37_scope_entry =
  | ScopeSearch of string
  | ScopeMap of string * string
  | ScopeCounter of
      string * Cabol_common.Ast.operand * Cabol_common.Ast.operand
  | ScopeMatch of
      string * [ `Int | `Bytes | `Bool | `List ] option

(** Binder entries, innermost first. *)
type lane37_scope = lane37_scope_entry list

(** True iff [entry] binds the variable [v] through an
    identity-override read (SEARCH index, MAP key/value, MATCHING
    bind spelling — counters install no override). Exact spelling:
    the lowering's assoc is case-sensitive. *)
let lane37_entry_binds_override entry v =
  match entry with
  | ScopeSearch w -> String.equal w v
  | ScopeMap (k, vv) -> String.equal k v || String.equal vv v
  | ScopeCounter _ -> false
  | ScopeMatch (b, _) -> String.equal b v

(** The innermost entry binding the override variable [v], or [None]
    (a lowering-installed local the walk does not model — loop
    accumulator, linkage cache — which proves nothing). *)
let lane37_innermost_owner scope v =
  List.find_opt (fun e -> lane37_entry_binds_override e v) scope

(** The innermost counter/MATCHING entry binding the plain-produced
    variable [t] (exact spelling — the lowering TLet's the exact
    spelling), or [None]. SEARCH/MAP entries bind override
    variables, never plain-produced ones. *)
let lane37_innermost_plain scope t =
  List.find_opt
    (function
      | ScopeCounter (v, _, _) when String.equal v t -> true
      | ScopeMatch (b, _) when String.equal b t -> true
      | _ -> false)
    scope

(** The identity overrides the scope's binders install in the
    lowering, innermost first (SEARCH/MAP only — counters and
    MATCHING binds install none). The kind mirrors the lowering's
    own installs (SEARCH index and MAP key/value both [K_element]). *)
let lane37_scope_overrides scope =
  List.concat_map
    (function
      | ScopeSearch v -> [ (v, (v, K_element)) ]
      | ScopeMap (k, vv) -> [ (k, (k, K_element)); (vv, (vv, K_element)) ]
      | ScopeCounter _ | ScopeMatch _ -> [])
    scope

(** The bound variable names of [entry] (exact spellings). *)
let lane37_entry_bound_names entry =
  match entry with
  | ScopeSearch v -> [ v ]
  | ScopeMap (k, vv) -> [ k; vv ]
  | ScopeCounter (v, _, _) -> [ v ]
  | ScopeMatch (b, _) -> [ b ]

(** True iff the binder entry [entry] proves reads under [scope]:
    [entry] encloses the read, and no write in the program targets
    [entry]'s bound variable. Writes are flow-insensitive (every
    paragraph is walked, so every store is live): a write spelled
    exactly like the bound variable inside the binder's region
    changes what in-region reads observe (sibling statements write
    the binder's own TLet; an inner loop threading the name shadows
    it with an accumulator), while writes spelled otherwise write a
    different binding (the WS homonym the binder shadows, never the
    TLet). The binder's own binding writes never void it: the
    counter's [W_copy2] and a MATCHING bind's [W_always] sit at the
    enclosing scope, which does not contain the entry. *)
let lane37_entry_live writes scope entry =
  List.mem entry scope
  && (let bound = lane37_entry_bound_names entry in
      not
        (List.exists
           (fun (_, _, _, spelling, binder) ->
             (not binder)
             &&
             match spelling with
             | Some s -> List.exists (String.equal s) bound
             | None -> false)
           writes))

(** The proofs the operand [op] carries under the current fixpoint
    state [proofs_of] (storage key to proven proofs), the full write
    list [writes] (for the binder-void rule), and binder [scope]:
    literals and proven builtins directly; binder-observed reads
    from their scope entry (never the WS homonym — the binding
    shadows it); other WS reads from their storage's current proofs;
    everything else (LINKAGE and DATA leaves, table elements,
    unproven FUNCTION results, undeclared names) proves nothing.
    This is the ONE provenance function for the fixpoint ([W_copy]
    checks); the final answer ([operand_runtime_kind]) resolves
    through the lowering's own locals instead. *)
let rec lane37_operand_proofs proofs_of writes ctx scope op =
  match op with
  | OpInteger _ | OpDecimal _ -> [ `Int ]
  | OpLiteral _ -> [ `Bytes ]
  | OpBool _ -> [ `Bool ]
  | OpFunctionCall (fname, _) ->
      if lane37_bool_function fname then [ `Bool ] else []
  | OpIdentifier _ | OpQualified _ | OpQualifiedMulti _ -> (
      let ctx' =
        {
          ctx with
          local_overrides =
            lane37_scope_overrides scope @ ctx.local_overrides;
        }
      in
      match resolve_operand_decl ctx' op with
      | D_bare (R_override (v, _)) -> (
          match lane37_innermost_owner scope v with
          | Some (ScopeSearch _ as e)
            when lane37_entry_live writes scope e ->
              [ `Int ]
          | Some (ScopeMatch (_, Some p) as e)
            when lane37_entry_live writes scope e ->
              [ p ]
          | _ -> [])
      | decl -> (
          match lane37_plain_binder proofs_of writes ctx scope decl op with
          | Some ps -> ps
          | None -> (
              match lane37_storage_key_of_operand ctx op with
              | None -> []
              | Some key -> (
                  match List.assoc_opt key proofs_of with
                  | None -> []
                  | Some proofs -> proofs))))
  | OpArrayAccess _ | OpQualifiedArray _ -> []

(** The binder a non-override read observes: a counter or MATCHING
    entry whose exact spelling the lowering's produced variable
    carries. [D_bare] WS/unknown reads produce the read spelling
    itself ([lookup_var] is the identity); a same-spelled script
    parameter is shadowed by the binder's TLet. Anything else (a
    qualified binding, an alias extraction, a LINKAGE field, a fault)
    never observes a binder. *)
and lane37_plain_binder proofs_of writes ctx scope decl op =
  let produced =
    match (decl, op) with
    | ( D_bare (R_ws _ | R_unknown),
        ( OpIdentifier id
        | OpQualified (id, _)
        | OpQualifiedMulti (id, _) ) ) ->
        Some id
    | D_bare (R_script_param name), _ -> Some name
    | _ -> None
  in
  match produced with
  | None -> None
  | Some t -> (
      match lane37_innermost_plain scope t with
      | Some (ScopeCounter (_, a, b) as e)
        when lane37_entry_live writes scope e ->
          let scope' = List.filter (fun x -> x <> e) scope in
          let pa = lane37_operand_proofs proofs_of writes ctx scope' a in
          let pb = lane37_operand_proofs proofs_of writes ctx scope' b in
          Some (if List.mem `Int pa && List.mem `Int pb then [ `Int ] else [])
      | Some (ScopeMatch (_, proof) as e)
        when lane37_entry_live writes scope e -> (
          match proof with Some p -> Some [ p ] | None -> Some [])
      | _ -> None)

(** A write to a storage, in fixpoint terms: [W_copy] is proven
    for a proof iff the operand carries it ([MOVE]/bare-[COMPUTE]/
    [SET] index verbatim stores, [MOVE CORRESPONDING] per-leaf
    rebinds); [W_copy2] iff both operands carry it ([PERFORM
    VARYING] binds FROM first, stepped by BY); [W_always]
    unconditionally (arithmetic, counters, [LENGTH OF], PIC-directed
    [MATCHING] binds, [STRING INTO]/[SET] condition values);
    [W_never] for anything unproven ([CALL ... RETURNING],
    [UNSTRING INTO], [INSPECT] targets, ...). *)
type lane37_write =
  | W_copy of Cabol_common.Ast.operand
  | W_copy2 of Cabol_common.Ast.operand * Cabol_common.Ast.operand
  | W_always of [ `Int | `Bytes | `Bool | `List ]
  | W_never

(** H2: ONE shared MOVE CORRESPONDING group lookup + leaf pairing
    for the lowering ([Transform.transform_move_corresponding]), the
    proof collector ([lane37_writes_of_stmt]'s MoveCorresponding arm)
    and every other CORRESPONDING consumer — so a pair the lowering
    does not move never touches a proof (H2), and a pair it moves
    reads and writes the storage bindings the rest of the lowering
    uses (H4).

    A group resolves exactly as the lowering resolves it: the first
    pre-order hit in WORKING-STORAGE (carrying its top 01/77 record:
    the storage the lowering binds), else the first pre-order hit in
    LINKAGE (no storage bindings there: the historical
    group-qualified names stay). [None] when no group of that name
    exists (the lowering raises its own group-not-found diagnostic;
    the collector records nothing).

    Leaves are (name, relative path) pairs, the path running
    outermost-first BELOW the group (G3.2: corresponding items share
    the name AND the qualification path relative to the two groups —
    pairing by bare name alone copies G.A.N into H.B.N). An
    88-carrying item contributes no leaf, exactly like the lowering.
    [corr_match_pairs] runs in source-leaf order with the first
    matching destination leaf (the lowering's order). *)
type corr_group =
  | Corr_ws of string * data_entry node list
  | Corr_linkage of data_entry node list

let corr_find_group ctx name =
  let want = String.uppercase_ascii name in
  let rec find_subs entries =
    List.find_map
      (fun entry ->
        match entry.node with
        | DataDescription d when String.uppercase_ascii d.name = want ->
            Some d.subordinates
        | DataDescription d -> find_subs d.subordinates
        | ConditionName _ -> None)
      entries
  in
  let rec find_ws_top = function
    | [] -> None
    | entry :: rest -> (
        match entry.node with
        | DataDescription d when String.uppercase_ascii d.name = want ->
            Some (d.name, d.subordinates)
        | DataDescription d -> (
            match find_subs d.subordinates with
            | Some subs -> Some (d.name, subs)
            | None -> find_ws_top rest)
        | ConditionName _ -> find_ws_top rest)
  in
  (match find_ws_top ctx.working_storage_entries with
  | Some (top, subs) -> Some (Corr_ws (top, subs))
  | None -> (
      match
        List.find_map
          (fun (_, _, entries) -> find_subs entries)
          ctx.linkage_records
      with
      | Some subs -> Some (Corr_linkage subs)
      | None -> None))

(** The subordinates under a CORRESPONDING group. *)
let corr_group_subs = function
  | Corr_ws (_, subs) | Corr_linkage subs -> subs

(** The top 01/77 WS record containing a CORRESPONDING group ([None]
    for LINKAGE groups: no storage bindings there). H4: a nested
    group (e.g. A under 01 G) moves through its top record's
    qualified bindings (G_q_N) — the bindings the rest of the
    lowering reads and writes — never subgroup-named ones (A_q_N). *)
let corr_group_top = function
  | Corr_ws (top, _) -> Some top
  | Corr_linkage _ -> None

(** Collect (leaf name, relative path) pairs below CORRESPONDING
    group subordinates — the path runs outermost-first below the
    group (a direct leaf carries the empty path). *)
let corr_leaf_paths subs =
  let is_data = function
    | { node = DataDescription _; _ } -> true
    | _ -> false
  in
  let rec go prefix entries =
    List.concat_map
      (fun entry ->
        match entry.node with
        | DataDescription desc -> (
            let data_subs = List.filter is_data desc.subordinates in
            match data_subs with
            | [] ->
                (* S2 (lane 40 r3, review B2): 88 conditions are never
                   moved and never block a pair — an item with no data
                   subordinates is an elementary leaf unconditionally,
                   including a dataless item carrying only 88s (real
                   storage in CABOL: SET/MOVE write it, reads observe
                   it). Previously such an item silently voided the
                   pair (a no-op MOVE with a stale read). *)
                [ (desc.name, prefix) ]
            | _ -> go (prefix @ [ desc.name ]) data_subs)
        | ConditionName _ -> [])
      entries
  in
  go [] subs

(** Pair source and destination CORRESPONDING leaves by name AND
    relative path (case-insensitive): the names match and the paths
    agree elementwise. *)
let corr_match_pairs src_leaves dst_leaves =
  let same_path p1 p2 =
    List.length p1 = List.length p2
    && List.for_all2
         (fun a b -> String.uppercase_ascii a = String.uppercase_ascii b)
         p1 p2
  in
  List.filter_map
    (fun (src_name, src_path) ->
      let upper = String.uppercase_ascii src_name in
      match
        List.find_opt
          (fun (dest_name, dest_path) ->
            String.uppercase_ascii dest_name = upper
            && same_path src_path dest_path)
          dst_leaves
      with
      | Some (dest_name, dest_path) ->
          Some ((src_name, src_path), (dest_name, dest_path))
      | None -> None)
    src_leaves

(** H4: the storage binding a CORRESPONDING leaf moves through: the
    top record's qualified binding for WS groups (the binding the
    rest of the lowering reads and writes); the historical
    group-qualified name otherwise (LINKAGE: unchanged). *)
let corr_storage_binding top_opt group_name leaf_name =
  match top_opt with
  | Some top -> Transform_perf.qualified_field_name top leaf_name
  | None -> Transform_perf.qualified_field_name group_name leaf_name

(* {1 Lane 41 L3: group-MOVE byte layout}

   A plain [MOVE G TO H] between WORKING-STORAGE groups is COBOL's
   alphanumeric group move: the sending group's bytes are copied into
   the receiving group, then the receiving leaves read from those
   bytes. The lowering historically bound only the destination group
   name (whose binding no leaf read consults), so every leaf read
   after the move saw the pre-move value. When both groups flatten
   to scalar numeric/alphanumeric DISPLAY leaves of statically known
   width, the lowering copies leaf by leaf through one concatenated
   byte string (truncating an over-long source, space-padding a
   short one); any other shape keeps the historical lowering
   ([group_move_shape_of] returns [None]). Table shapes never reach
   here — CBL-62 refuses them at the MOVE operands first. *)

(** One group-MOVE leaf: the authored name and its byte width. *)
type group_move_leaf = {
  gm_name : string;
  gm_kind : [ `Num of int | `Alpha of int ];
}

(** Byte width of one group-MOVE leaf. *)
let group_move_leaf_width leaf =
  match leaf.gm_kind with `Num w | `Alpha w -> w

(** Classify a leaf description for group MOVE: unsigned [9(n)] and
    [X(n)]/[A(n)] DISPLAY leaves only. Signed, decimal-point,
    scaled, edited, USAGE-carrying, REDEFINES, OCCURS and PIC-less
    leaves have no group-MOVE byte form here. *)
let group_move_leaf_kind (desc : Cabol_common.Ast.data_description) =
  match desc.usage with
  | Some _ -> None
  | None -> (
      if desc.occurs <> None || desc.occurs_dynamic then None
      else if desc.redefines <> None then None
      else
        match desc.picture with
        | None -> None
        | Some pic ->
            let up = String.uppercase_ascii pic in
            let bad =
              String.contains up 'S' || String.contains up 'V'
              || String.contains up 'P' || String.contains up 'Z'
              || String.contains up 'B' || String.contains up '0'
              || String.contains up '*' || String.contains up '$'
              || String.contains up '-' || String.contains up '+'
              || String.contains up '/' || String.contains up ','
              || String.contains up '.' || String.contains up 'E'
            in
            if bad then None
            else
              let width = Redefines_utils.pic_length pic in
              if width <= 0 then None
              else if String.contains up 'X' || String.contains up 'A'
              then Some (`Alpha width)
              else if String.contains up '9' then Some (`Num width)
              else None)

(** Flatten a group's subordinates to group-MOVE leaves in
    declaration order (88 condition names contribute no bytes; a
    nested group contributes its own leaves). Mirrors
    [corr_leaf_paths]' traversal: an item whose only subordinates
    are 88s is still an elementary leaf when it declares data of its
    own. Returns [Error reason] naming the first leaf (or nested
    group) with no group-MOVE byte form. *)
let group_move_flatten subs =
  let ( let* ) = Result.bind in
  let rec go entries =
    match entries with
    | [] -> Ok []
    | entry :: rest -> (
        match entry.Cabol_common.Ast.node with
        | Cabol_common.Ast.ConditionName _ -> go rest
        | Cabol_common.Ast.DataDescription desc -> (
            let is_data = function
              | { Cabol_common.Ast.node =
                     Cabol_common.Ast.DataDescription _; _ } ->
                  true
              | _ -> false
            in
            let data_subs = List.filter is_data desc.subordinates in
            (match data_subs with
             | [] ->
                 (* Elementary leaf (or a condition-only group holding
                    data of its own, as in [corr_leaf_paths]). *)
                 let is_leaf =
                   desc.subordinates = [] || desc.picture <> None
                   || desc.value <> None || desc.usage <> None
                   || desc.redefines <> None
                 in
                 if not is_leaf then go rest
                 else (
                   match group_move_leaf_kind desc with
                   | None ->
                       Error
                         (Printf.sprintf
                            "leaf %s has no group-MOVE byte form \
                             (unsigned PIC 9(n) and PIC X(n)/A(n) \
                             DISPLAY leaves only)"
                            desc.name)
                   | Some kind ->
                       let* tail = go rest in
                       Ok ({ gm_name = desc.name; gm_kind = kind } :: tail))
             | _ -> (
                 (* Nested group: no OCCURS / REDEFINES / USAGE on the
                    way down either (a table or overlay group has no
                    group-MOVE byte form). *)
                 if
                   desc.occurs <> None || desc.occurs_dynamic
                   || desc.redefines <> None || desc.usage <> None
                 then
                   Error
                     (Printf.sprintf
                        "subgroup %s has no group-MOVE byte form \
                         (OCCURS, REDEFINES and USAGE groups are not \
                         byte-copied)"
                        desc.name)
                 else
                   let* here = go data_subs in
                   let* tail = go rest in
                   Ok (here @ tail)))))
  in
  go subs

(** The byte-copy shape of a group-to-group MOVE, when the lowering
    can do it at value level. Empty leaf lists are a valid (vacuous)
    move. *)
type group_move_shape = {
  gms_src_top : string;
  gms_dst_top : string;
  gms_src : group_move_leaf list;
  gms_dst : group_move_leaf list;
}

(** How a plain [MOVE src TO dst] between two names lowers. *)
type group_move_decision =
  | GmBytes of group_move_shape
      (** Both name WS groups with a byte form: copy the bytes. *)
  | GmHistorical
      (** Not a WS-group pair (a side is scalar, LINKAGE or
          unresolvable): keep the historical lowering. *)
  | GmRefuse of string
      (** A WS-group pair with no byte form: refuse with a located
          error naming the offending item. *)

(** Decide the group-MOVE lowering of [MOVE src TO dst]. The caller
    runs this after the CBL-62 group-operand refusals, so table
    shapes are already errors and never reach the [GmRefuse]
    below. *)
let group_move_decide ctx src_record dest_record =
  match
    (corr_find_group ctx src_record, corr_find_group ctx dest_record)
  with
  | Some (Corr_ws (src_top, src_subs)), Some (Corr_ws (dst_top, dst_subs)) -> (
      let top_problem name =
        match find_group_desc ctx name with
        | None -> Some "is not a known group"
        | Some d ->
            if d.occurs <> None || d.occurs_dynamic then
              Some "is an OCCURS group"
            else if d.redefines <> None then Some "is a REDEFINES group"
            else if d.usage <> None then Some "has a USAGE clause"
            else None
      in
      (* Only actual groups (items with subordinates) take the
         byte-copy/refuse paths; scalars keep the historical
         lowering even when they resolve here (a USAGE DATA scalar
         source, for example, is not a group MOVE). *)
      let has_subs name =
        match find_group_desc ctx name with
        | Some d -> d.subordinates <> []
        | None -> false
      in
      if not (has_subs src_record && has_subs dest_record) then GmHistorical
      else (
        match (top_problem src_record, top_problem dest_record) with
        | Some _, _ ->
            GmRefuse
              (Printf.sprintf
                 "group %s %s: group MOVE only byte-copies plain \
                  WORKING-STORAGE groups"
                 src_record
                 (Option.get (top_problem src_record)))
        | _, Some _ ->
            GmRefuse
              (Printf.sprintf
                 "group %s %s: group MOVE only byte-copies plain \
                  WORKING-STORAGE groups"
                 dest_record
                 (Option.get (top_problem dest_record)))
        | None, None -> (
           match
             (group_move_flatten src_subs, group_move_flatten dst_subs)
           with
           | Ok src, Ok dst ->
               GmBytes
                 {
                   gms_src_top = src_top;
                   gms_dst_top = dst_top;
                   gms_src = src;
                   gms_dst = dst;
                 }
           | Error reason, _ ->
               GmRefuse (Printf.sprintf "group %s: %s" src_record reason)
           | _, Error reason ->
               GmRefuse (Printf.sprintf "group %s: %s" dest_record reason))))
  | _ -> GmHistorical

(** Storage bindings a group-MOVE destination leaf is written
    through: the top-qualified binding always (what qualified reads
    consult), plus the bare name for singly-declared leaves (what
    bare reads — and deep qualified reads through the base-2 gate —
    consult). Multiply-bound leaves keep the qualified binding only,
    mirroring MOVE CORRESPONDING; bare reads of those names are
    CBL-77 errors anyway. *)
let group_move_dest_bindings ctx dst_top leaf =
  let qual = Transform_perf.qualified_field_name dst_top leaf.gm_name in
  if is_cbl62_exempt ctx leaf.gm_name then [ qual ]
  else [ leaf.gm_name; qual ]

(** The WS description owning the 88 condition name [cn_name]
    (first pre-order hit, like the lowering's WS-first
    [condition_values] merge), or [None] for LINKAGE/undeclared
    parents (a [SET] there writes no WS storage). *)
let lane37_88_parent ctx cn_name =
  let rec scan entries =
    List.find_map
      (fun entry ->
        match entry.node with
        | DataDescription d ->
            let here =
              List.exists
                (fun sub ->
                  match sub.node with
                  | ConditionName cn -> same_ident cn.cn_name cn_name
                  | DataDescription _ -> false)
                d.subordinates
            in
            if here then Some d else scan d.subordinates
        | ConditionName _ -> None)
      entries
  in
  scan ctx.working_storage_entries

(** The LINKAGE declaration chain of the datum [name] (round 12,
    F3): the shared hierarchical resolution's own chain — the same
    declarations the read binds — never a bare scan a WS homonym
    could shadow. [None] when [name] does not resolve or the chain
    no longer walks (the lowering raises its own diagnostic
    there). *)
let lane37_datum_chain ctx name =
  match
    Field_resolver.find_field_hierarchical ctx.linkage_records
      ctx.linkage_param_names name
  with
  | Some result -> (
      match linkage_result_chain ctx name result with
      | Some ((_ :: _) as chain) -> Some chain
      | _ -> None)
  | None -> None

(** The picture of the LINKAGE datum an override holding names
    (F3): the resolved datum chain's leaf picture; [None] for
    non-linkage holdings or when the chain no longer walks. *)
let lane37_holding_linkage_pic ctx name =
  match override_holding_of ctx name with
  | H_linkage_item datum -> (
      match lane37_datum_chain ctx datum with
      | Some chain -> (
          match ws_chain_last chain with
          | Some d -> d.picture
          | None -> None)
      | None -> None)
  | H_ws_item _ | H_alias _ | H_other -> None

(** The declared picture an [EVALUATE MATCHING] arm bind of [name]
    converts by: the FIRST-match picture ([find_pic] — first WS
    declaration, else the linkage scan), exactly as the lowering
    bound before lane 37 and as MAIN binds. A bind is not a read:
    the shared last-match resolution does not apply (it would
    convert a multiply-bound bind by the wrong item's picture —
    [match-qualified] faults on UnBData over the integer field when
    the last-match X(3) wins over the first-match 9(3)). Shared by
    the proof below and the lowering's bind conversion, so the two
    cannot drift apart. *)
let lane37_bind_pic = find_pic

(** Lane 40 P3: the MAP-OF declaration an [EVALUATE MATCHING] arm
    bind of [name] observes — the FIRST-match declaration
    ([find_data_desc]: first WS declaration, else the linkage scan),
    exactly like the bind's picture rule ([lane37_bind_pic]). A
    same-named MAP declared elsewhere must not switch the bind to
    raw Data: the bind is not a read, so the shared last-match
    resolution does not apply. Unique names resolve identically to
    the historical table lookup. Shared by the proof below and the
    lowering's bind conversion, so the two cannot drift apart. *)
let bind_map_decl ctx name =
  match find_data_desc ctx name with
  | Some d -> d.map_of
  | None -> None

(** The proof an [EVALUATE MATCHING] arm bind of [name] stores:
    the PIC-directed conversion the lowering performs at the bind —
    an exact mirror of [transform_evaluate_matching]'s
    [unwrap_for_bind] (same order, same case rules, same shared
    picture): a MAP-OF (or otherwise map-declared) name binds raw
    Data; otherwise the resolved declaration's own picture decides —
    alphanumeric (uppercase X/A) unwraps to bytes ([PUnBData]), a
    picture containing '9' (including S9) to integer ([PUnIData]);
    PIC-less and undeclared names bind raw Data — or [None] when the
    bind proves nothing recordable. *)
let lane37_match_bind_proof ctx name =
  match bind_map_decl ctx name with
  | Some _ -> None
  | None -> (
      match lane37_bind_pic ctx name with
      | Some pic when String.contains pic 'X' || String.contains pic 'A' ->
          Some `Bytes
      | Some pic when String.contains pic '9' -> Some `Int
      | _ -> None)

(** Storage keys a write to the destination operand [dest]
    lands on. Element destinations ([OpArrayAccess]/
    [OpQualifiedArray]) write Data-list machinery, not a scalar
    storage: no keys. A qualified destination marks the key of the
    same declaration chain the read binds ([ws_qualified_chain] —
    the write lands on the winning binding the lowering writes);
    if the gate fails, the bare fan-out (the lowering writes the
    bare name there too). *)
let lane37_dest_keys ctx dest =
  match dest with
  | OpIdentifier id -> lane37_write_keys ctx id
  | OpQualified (field, record) -> (
      match ws_qualified_chain ctx record field with
      | None -> lane37_write_keys ctx field
      | Some chain -> (
          match List.rev chain with
          | last :: _ ->
              (* F1: a scalar write through a multiply-bound name
                 invalidates every table its chains resolve to. *)
              lane37_exempt_table_keys ctx field
              @ [ lane37_key_of_desc ctx (Some record) last ]
          | [] -> lane37_write_keys ctx field))
  | OpQualifiedMulti (field, records) -> (
      match ws_qualified_multi_chain ctx field records with
      | None -> lane37_write_keys ctx field
      | Some chain -> (
          match List.rev chain with
          | last :: _ ->
              lane37_exempt_table_keys ctx field
              @ [
                  lane37_key_of_desc ctx
                    (match chain with
                    | top :: _ -> Some top.name
                    | [] -> None)
                    last;
                ]
          | [] -> lane37_write_keys ctx field))
  | OpLiteral _ | OpInteger _ | OpBool _ | OpDecimal _ | OpArrayAccess _
  | OpQualifiedArray _ | OpFunctionCall _ ->
      []

(** Whether [transform_search_unrolled] unrolls any position for
    [table_name]: the zero/nonzero mirror of [find_occurs_count]
    (only zero/nonzero matters here — every unrolled position
    binds a [VInt] literal). With no positions the WHEN bodies are
    structurally absent from the term (only the not-found branch
    remains), so the walk skips them. *)
let lane37_search_has_positions ctx table_name =
  let same n =
    String.uppercase_ascii n = String.uppercase_ascii table_name
  in
  let rec scan entries =
    List.find_map
      (fun entry ->
        match entry.node with
        | DataDescription d when same d.name -> (
            match d.occurs with
            | Some (n, _) -> Some n
            | None -> Some 0)
        | DataDescription d -> scan d.subordinates
        | ConditionName _ -> None)
      entries
  in
  match scan ctx.working_storage_entries with
  | Some n when n > 0 -> true
  | _ -> (
      match
        List.find_map
          (fun (_, _, entries) -> scan entries)
          ctx.linkage_records
      with
      | Some n -> n > 0
      | None -> false)

(** True iff AT-END reads spelling the SEARCH index [v] observe an
    integer when no position unrolls: the not-found branch sits
    outside the position TLet's, so it observes the WS homonym's
    initial binding — the TLet [build_var_init_list] binds under the
    exact spelling [v] (last pre-order hit shadows). That binding is
    an integer exactly for a scalar description binding one
    ([ws_desc_binds_integer]'s exact mirror of [scalar_default]);
    with positions the branch observes the last [VInt] (always an
    integer), and without a same-spelled description the read is a
    free variable (claim nothing). *)
let lane37_search_homonym_int ctx v =
  let rec scan entries best =
    List.fold_left
      (fun best entry ->
        match entry.node with
        | DataDescription d ->
            let best =
              if String.equal d.name v then Some d else best
            in
            scan d.subordinates best
        | ConditionName _ -> best)
      best entries
  in
  match scan ctx.working_storage_entries None with
  | None -> false
  | Some d ->
      d.occurs = None && (not d.occurs_dynamic)
      && ws_desc_binds_integer d

(** The binder scope for a SEARCH body: the index entry observes
    the exact spelling [v] in WHEN bodies (position [VInt] TLet's)
    and, when the not-found branch binds it, in AT END; with no
    positions the WHEN bodies are absent from the term and walked
    not at all. *)
let lane37_search_scopes ctx scope table_name varying =
  (* Lane 65 (ITEM A): one entry per stepped index — the WHEN
     bodies (and, on the exhausted path, AT END) observe every
     stepped spelling through the lowering's position TLets. *)
  let entries =
    List.map
      (fun v -> ScopeSearch v)
      (search_stepped_indices ctx table_name varying)
  in
  let positions = lane37_search_has_positions ctx table_name in
  let when_scope = if positions then entries @ scope else scope in
  let at_end_scope =
    List.filter
      (function
        | ScopeSearch v ->
            positions || lane37_search_homonym_int ctx v
        | _ -> false)
      entries
    @ scope
  in
  (when_scope, at_end_scope, positions)

(** The exact destination spelling a write targets ([Some] for
    identifier-like destinations, [None] for element, function and
    literal destinations, which never name a binder variable). A
    write spelled exactly like a binder observes the binder's own
    binding in the lowering (the case-sensitive override assoc),
    voiding that binder's scope proofs; any other spelling writes a
    different binding. *)
let lane37_dest_spelling = function
  | OpIdentifier id -> Some id
  | OpQualified (field, _) | OpQualifiedMulti (field, _) -> Some field
  | _ -> None

(** [(scope, key, write, spelling)] quadruples from one statement:
    [scope] is the binder scope at the write (innermost first), so
    a [W_copy] operand naming a bound identifier resolves through
    the binding (never the WS homonym it shadows) when the fixpoint
    checks it; [spelling] is the write's exact destination spelling
    (for the binder-void rule). Nested statement lists recurse;
    conditions hold no stores and are not walked. Writes to a
    shadowed name still mark the same-named storage: over-marking,
    hence proof-dropping, hence safe (a spurious write can only
    remove proofs, never add one). *)
let rec lane37_writes_of_stmt ctx (scope : lane37_scope) st =
  let at_here ?(binder = false) keys write spelling =
    (* Z1: a binder's own binding write (the SEARCH index TLet) never
       voids its scope entry — in-region reads observe the binding.
       Only [~binder:true] writes are exempt; every other same-spelled
       write still voids (the R4 void rule, pinned by binder suites). *)
    List.map (fun k -> (scope, k, write, spelling, binder)) keys
  in
  match st.node with
  | MoveStmt (src, dest) | MoveDisclosureStmt (src, dest) ->
      at_here (lane37_dest_keys ctx dest) (W_copy src.node)
        (lane37_dest_spelling dest)
  | MoveCorresponding (src_rec, dst_rec, _) ->
      (* H2/H4: the shared pairing — exactly the pairs the lowering
         moves (name AND relative path, in source-leaf order), read
         and written through the top-record bindings the lowering
         uses (never the bare winner — a same-named destination field
         would shadow it). A pair that is not moved touches no proof.
         Top-qualified spellings resolve uniquely within the record
         (G1), so the keys name the moved storage either way. *)
      (match (corr_find_group ctx src_rec, corr_find_group ctx dst_rec) with
      | Some src_g, Some dst_g ->
          let src_top = corr_group_top src_g
          and dst_top = corr_group_top dst_g in
          let src_qual rec_name top = match top with
            | Some t -> t
            | None -> rec_name
          in
          let pairs =
            corr_match_pairs
              (corr_leaf_paths (corr_group_subs src_g))
              (corr_leaf_paths (corr_group_subs dst_g))
          in
          List.concat_map
            (fun ((sname, _), (dname, _)) ->
              at_here
                (lane37_dest_keys ctx
                   (OpQualified (dname, src_qual dst_rec dst_top)))
                (W_copy
                   (OpQualified (sname, src_qual src_rec src_top)))
                (Some dname))
            pairs
      | _ -> [])
  | AddStmt { dest; on_size_error; not_on_size_error; _ }
  | SubtractStmt { dest; on_size_error; not_on_size_error; _ } ->
      at_here (lane37_dest_keys ctx dest) (W_always `Int)
        (lane37_dest_spelling dest)
      @ lane37_writes_of_opt_list ctx scope on_size_error
      @ lane37_writes_of_opt_list ctx scope not_on_size_error
  | ComputeStmt { dest; extra_dests; expr; on_size_error; not_on_size_error; _ } ->
      let write =
        match expr.node with
        | AEOperand op -> W_copy op
        | AEBinary _ -> W_always `Int
        | AELengthOf _ -> W_always `Int
      in
      List.concat_map
        (fun id -> at_here (lane37_write_keys ctx id) write (Some id))
        (dest :: extra_dests)
      @ lane37_writes_of_opt_list ctx scope on_size_error
      @ lane37_writes_of_opt_list ctx scope not_on_size_error
  | SetStmt (SetIndex (id, value)) ->
      at_here (lane37_write_keys ctx id) (W_copy value) (Some id)
  | SetStmt (SetCondition (cn_name, _)) -> (
      (* The parent flag takes the 88's VALUE: proven [Int] iff it
         parses as an integer, [Bytes] otherwise (CBL-76 keeps
         numeric parents numeric). The write targets the parent
         flag's own binding, so it voids a same-spelled binder.
         X1 (lane 38 R4, blocker 1): no 88 parent means the lowering
         stores a Bool ([transform_set_stmt] fallback [TLet (id,
         VBool)] at transform.ml:4384), so a disagreeing write drops
         the Int/Bytes proof (a Bool store never keeps them). *)
      match lane37_88_parent ctx cn_name with
      | None ->
          at_here (lane37_write_keys ctx cn_name) (W_always `Bool)
            (Some cn_name)
      | Some parent -> (
          match
            List.find_map
              (fun sub ->
                match sub.node with
                | ConditionName cn when same_ident cn.cn_name cn_name ->
                    Some cn.cn_value
                | _ -> None)
              parent.subordinates
          with
          | None -> []
          | Some value ->
              let proof =
                match int_of_string_opt value with
                | Some _ -> `Int
                | None -> `Bytes
              in
              at_here [ lane37_key_of_desc ctx None parent ]
                (W_always proof)
                (Some parent.name)))
  | StringStmt s ->
      at_here (lane37_write_keys ctx s.target) (W_always `Bytes)
        (Some s.target)
      @ (match s.string_pointer with
        | None -> []
        | Some p ->
            at_here (lane37_write_keys ctx p) (W_always `Int) (Some p))
  | UnstringStmt u ->
      List.concat_map
        (fun t -> at_here (lane37_write_keys ctx t) W_never (Some t))
        u.targets
      @ (match u.unstring_pointer with
        | None -> []
        | Some p ->
            at_here (lane37_write_keys ctx p) (W_always `Int) (Some p))
      @ (match u.tallying with
        | None -> []
        | Some t ->
            at_here (lane37_write_keys ctx t) (W_always `Int) (Some t))
  | SearchStmt (SearchBasic { table_name; varying; at_end; when_clauses; _ }) ->
      (* The SEARCH index is bound to a literal integer at each
         unrolled position ([transform_search_unrolled] installs the
         identity override [(index_var, index_var)] and TLet's
         [VInt] literals). WHEN bodies observe the index through
         the exact-spelled override; AT END observes the not-found
         branch's own binding (the last [VInt] with positions, the
         WS homonym's initial binding without). Z1 (lane 38 R5,
         blocker 1): the index binding survives the statement
         through sequencing (the rest is spliced inside the position
         TLets), so the index is a write of the stored kind ([Int])
         at the enclosing scope — like the PERFORM counter's
         [W_copy2], the binder's own binding never voids its scope
         entry. [Int] drops Bytes/Utxo proofs and keeps an Int proof
         only where X1 says so (every write must prove it). Gated on
         positions: with no unrolled position no TLet is emitted and
         reads observe the homonym. *)
      let when_scope, at_end_scope, positions =
        lane37_search_scopes ctx scope table_name varying
      in
      (* Lane 65 (ITEM A): every stepped index binds a surviving
         [Int] write (one position TLet per spelling). *)
      let stepped = search_stepped_indices ctx table_name varying in
      (if positions then
         List.concat_map
           (fun index_var ->
             at_here ~binder:true (lane37_write_keys ctx index_var)
               (W_always `Int) (Some index_var))
           stepped
       else [])
      @ lane37_writes_of_stmts ctx at_end_scope at_end
      @ (if positions then
           List.concat_map
             (fun (_, body) -> lane37_writes_of_stmts ctx when_scope body)
             when_clauses
         else [])
  | SearchStmt
      (SearchAll { table_name; at_end; when_clause = (_, body); _ }) ->
      let when_scope, at_end_scope, positions =
        lane37_search_scopes ctx scope table_name None
      in
      (* Z1: same surviving index binding as SearchBasic (lane 65:
         every stepped spelling; usually unreferenceable, hence a
         no-op write, but exact when a homonym names it). *)
      let stepped = search_stepped_indices ctx table_name None in
      (if positions then
         List.concat_map
           (fun index_var ->
             at_here ~binder:true (lane37_write_keys ctx index_var)
               (W_always `Int) (Some index_var))
           stepped
       else [])
      @ lane37_writes_of_stmts ctx at_end_scope at_end
      @ (if positions then lane37_writes_of_stmts ctx when_scope body
         else [])
  | CallStmt c -> (
      match c.returning with
      (* Lane 76 r4: a [CALL ... RETURNING] write proves no
         representation kind ([W_never], like every other unproven
         write) — the CALL-name proof is deleted (controller ruling,
         review r3 B1/B2/B3), so no CALL-written name is proven Data
         at a later MOVE. *)
      | Some r -> at_here (lane37_write_keys ctx r) W_never (Some r)
      | None -> [])
  | PerformStmt (PerformVarying { varying; from; by; body; _ }) ->
      (* The counter write stays at the homonym's keys (the
         top-level read after the loop needs it); reads of the exact
         spelling inside the body resolve through the scope entry
         (FROM/BY run before the binding), never the homonym. *)
      at_here (lane37_write_keys ctx varying)
        (W_copy2 (from.node, by.node))
        (Some varying)
      @ lane37_writes_of_stmts ctx
          (ScopeCounter (varying, from.node, by.node) :: scope)
          body
  | PerformStmt (PerformUntil { body; _ }) ->
      lane37_writes_of_stmts ctx scope body
  | PerformStmt (PerformVaryingMap { key_var; value_var; body; _ }) ->
      (* MAP key/value install identity overrides holding raw Data
         (decision-1 Unknown), shadowing any WS homonym in the body
         at the exact spelling. *)
      lane37_writes_of_stmts ctx
        (ScopeMap (key_var, value_var) :: scope)
        body
  | PerformStmt (PerformTimes { body; _ }) ->
      (* Lane 44 r7 (G1): the TIMES counter is a fresh internal
         (no source write entry); the count is a read. *)
      lane37_writes_of_stmts ctx scope body
  | PerformStmt (PerformTestAfter inner) -> (
      (* Lane 44 r7 (G1): the wrapper is transparent — the wrapped
         loop's own write rule applies. *)
      match inner with
      | PerformVarying { varying; from; by; body; _ } ->
          at_here (lane37_write_keys ctx varying)
            (W_copy2 (from.node, by.node))
            (Some varying)
          @ lane37_writes_of_stmts ctx
              (ScopeCounter (varying, from.node, by.node) :: scope)
              body
      | PerformUntil { body; _ } | PerformTimes { body; _ } ->
          lane37_writes_of_stmts ctx scope body
      | PerformVaryingMap { key_var; value_var; body; _ } ->
          lane37_writes_of_stmts ctx
            (ScopeMap (key_var, value_var) :: scope)
            body
      | PerformTestAfter _ | PerformParagraph _ | PerformThru _ -> [])
  | PerformStmt (PerformParagraph _ | PerformThru _) -> []
  | IfStmt { then_stmts; else_stmts; _ } ->
      lane37_writes_of_stmts ctx scope then_stmts
      @ (match else_stmts with
        | Some bodies -> lane37_writes_of_stmts ctx scope bodies
        | None -> [])
  | EvaluateStmt { when_clauses; when_other; _ } ->
      List.concat_map
        (fun (_, body) -> lane37_writes_of_stmts ctx scope body)
        when_clauses
      @ (match when_other with
        | Some bodies -> lane37_writes_of_stmts ctx scope bodies
        | None -> [])
  | EvaluateMatchingStmt { arms; when_other; _ } ->
      List.concat_map
        (fun arm ->
          List.concat_map
            (fun bind ->
              match lane37_match_bind_proof ctx bind with
              | None -> (
                  (* F3: existence through the read binding
                     (first-match and last-match agree on [None];
                     a linkage-only name writes no WS storage
                     either way). *)
                  match last_ws_desc ctx bind with
                  | None -> []
                  | Some _ ->
                      at_here (lane37_write_keys ctx bind) W_never None)
              | Some proof ->
                  at_here (lane37_write_keys ctx bind)
                    (W_always proof) None)
            arm.arm_binds
          @ lane37_writes_of_stmts ctx
              (List.fold_left
                 (fun sc b ->
                   if String.equal b "_" then sc
                   else
                     ScopeMatch
                       ( b,
                         (lane37_match_bind_proof ctx b
                           : [ `Int | `Bytes | `Bool ] option
                           :> [ `Int | `Bytes | `Bool | `List ] option)
                       )
                     :: sc)
                 scope arm.arm_binds)
              arm.arm_stmts)
        arms
      @ (match when_other with
        | Some bodies -> lane37_writes_of_stmts ctx scope bodies
        | None -> [])
  | InspectStmt { target; tallying; _ } ->
      at_here (lane37_write_keys ctx target) W_never (Some target)
      @ at_here (lane37_write_keys ctx tallying) (W_always `Int)
          (Some tallying)
  | InspectReplacingStmt { target; _ } ->
      at_here (lane37_write_keys ctx target) W_never (Some target)
  | ValidateStmt _ | AssertStmt _ | RejectStmt _ | RejectTransactionStmt _
  | GobackStmt _ | AcceptStmt | DisplayStmt _ | ExitCircuitStmt
  | ExitPerformStmt | ExitPerformCycleStmt | ContinueStmt ->
      []

and lane37_writes_of_stmts ctx (scope : lane37_scope) stmts =
  List.concat_map (lane37_writes_of_stmt ctx scope) stmts

and lane37_writes_of_opt_list ctx (scope : lane37_scope) = function
  | Some bodies -> lane37_writes_of_stmts ctx scope bodies
  | None -> []

(** Lane 34 round 11 (Z1, controller decision "shrink the seam"):
    every spelling a binder form binds, anywhere in the program — one
    uppercase entry per binder occurrence, so multiplicity counts.
    SEARCH stepped indices (lane 65 ITEM A: the VARYING name and/or
    first INDEXED BY index and/or [<table>_IDX]; gated on unrolled
    positions exactly like
    the write walk: with no position the lowering emits no index
    TLet), EVALUATE MATCHING arm bind (["_" ] binds nothing), PERFORM
    VARYING ... IN key/value install and PERFORM VARYING counter.
    Ordinary writes (MOVE, SET, COMPUTE, CALL RETURNING, ...) are not
    binds: they already void through [lane34_void_spellings]. No
    scopes are tracked: every paragraph and entry point body
    contributes its own occurrences, and a performed paragraph's body
    is walked as its own unit — the lowering pastes it at the PERFORM
    site ([Transform_perform.substitute_paragraph_markers] splices
    the caller's rest statements through [replace_terminal_unit]), so
    a bind inside a performed paragraph re-binds every same-spelled
    binder program-wide (review R5 B1). The round-10 comment premise
    "a performed paragraph lowers as its own function" was false and
    is dropped: no binding scope is modelled anymore. *)
let rec lane34_binds_of_stmt ctx st =
  match st.node with
  | SearchStmt (SearchBasic { table_name; varying; at_end; when_clauses; _ })
    ->
      (* Lane 65 (ITEM A): every stepped spelling binds. *)
      let stepped = search_stepped_indices ctx table_name varying in
      (if lane37_search_has_positions ctx table_name then
         List.map String.uppercase_ascii stepped
       else [])
      @ lane34_binds_of_stmts ctx at_end
      @ List.concat_map
          (fun (_, body) -> lane34_binds_of_stmts ctx body)
          when_clauses
  | SearchStmt
      (SearchAll { table_name; at_end; when_clause = (_, body); _ }) ->
      (* Lane 65 (ITEM A): every stepped spelling binds. *)
      let stepped = search_stepped_indices ctx table_name None in
      (if lane37_search_has_positions ctx table_name then
         List.map String.uppercase_ascii stepped
       else [])
      @ lane34_binds_of_stmts ctx at_end
      @ lane34_binds_of_stmts ctx body
  | PerformStmt (PerformVarying { varying; body; _ }) ->
      String.uppercase_ascii varying :: lane34_binds_of_stmts ctx body
  | PerformStmt (PerformUntil { body; _ }) ->
      lane34_binds_of_stmts ctx body
  | PerformStmt (PerformVaryingMap { key_var; value_var; body; _ }) ->
      String.uppercase_ascii key_var
      :: String.uppercase_ascii value_var
      :: lane34_binds_of_stmts ctx body
  | PerformStmt (PerformTimes { body; _ }) ->
      (* Lane 44 r7 (G1): the TIMES counter is a fresh internal —
         no source spelling bound. *)
      lane34_binds_of_stmts ctx body
  | PerformStmt (PerformTestAfter inner) -> (
      (* Lane 44 r7 (G1): the wrapper binds nothing itself. *)
      match inner with
      | PerformVarying { varying; body; _ } ->
          String.uppercase_ascii varying :: lane34_binds_of_stmts ctx body
      | PerformVaryingMap { key_var; value_var; body; _ } ->
          String.uppercase_ascii key_var
          :: String.uppercase_ascii value_var
          :: lane34_binds_of_stmts ctx body
      | PerformUntil { body; _ } | PerformTimes { body; _ } ->
          lane34_binds_of_stmts ctx body
      | PerformTestAfter _ | PerformParagraph _ | PerformThru _ -> [])
  | PerformStmt (PerformParagraph _ | PerformThru _) -> []
  | IfStmt { then_stmts; else_stmts; _ } ->
      lane34_binds_of_stmts ctx then_stmts
      @ (match else_stmts with
        | Some bodies -> lane34_binds_of_stmts ctx bodies
        | None -> [])
  | EvaluateStmt { when_clauses; when_other; _ } ->
      List.concat_map
        (fun (_, body) -> lane34_binds_of_stmts ctx body)
        when_clauses
      @ (match when_other with
        | Some bodies -> lane34_binds_of_stmts ctx bodies
        | None -> [])
  | EvaluateMatchingStmt { arms; when_other; _ } ->
      List.concat_map
        (fun arm ->
          List.filter_map
            (fun b ->
              if String.equal b "_" then None
              else Some (String.uppercase_ascii b))
            arm.arm_binds
          @ lane34_binds_of_stmts ctx arm.arm_stmts)
        arms
      @ (match when_other with
        | Some bodies -> lane34_binds_of_stmts ctx bodies
        | None -> [])
  | AddStmt { on_size_error; not_on_size_error; _ }
  | SubtractStmt { on_size_error; not_on_size_error; _ } ->
      lane34_binds_of_opt_list ctx on_size_error
      @ lane34_binds_of_opt_list ctx not_on_size_error
  | ComputeStmt { on_size_error; not_on_size_error; _ } ->
      lane34_binds_of_opt_list ctx on_size_error
      @ lane34_binds_of_opt_list ctx not_on_size_error
  | MoveStmt _ | MoveDisclosureStmt _ | MoveCorresponding _ | InspectStmt _
  | InspectReplacingStmt _ | ValidateStmt _ | AssertStmt _ | RejectStmt _
  | RejectTransactionStmt _ | GobackStmt _ | AcceptStmt | DisplayStmt _
  | StringStmt _ | UnstringStmt _ | SetStmt _ | CallStmt _
  | ExitCircuitStmt | ExitPerformStmt | ExitPerformCycleStmt | ContinueStmt ->
      []

and lane34_binds_of_stmts ctx stmts =
  List.concat_map (lane34_binds_of_stmt ctx) stmts

and lane34_binds_of_opt_list ctx = function
  | Some bodies -> lane34_binds_of_stmts ctx bodies
  | None -> []

(** All WS scalar descriptions merged by storage key (every
    nesting level; LINKAGE lives outside this table — LINKAGE
    leaves never prove through writes). *)
let lane37_collect_storages ctx =
  let rec walk record acc entries =
    List.fold_left
      (fun acc entry ->
        match entry.node with
        | DataDescription d ->
            walk d.name
              ((lane37_key_of_desc ctx (Some record) d, d) :: acc)
              d.subordinates
        | ConditionName _ -> acc)
      acc entries
  in
  walk "" [] ctx.working_storage_entries

(** The proofs a storage key currently holds: [None] when the key
    is not a candidate storage (groups, tables, DATA usages and
    friends keep today's lowering). *)
let lane37_proofs_of kinds key = List.assoc_opt key kinds

(** The proven table kind of a resolved WS chain with an OCCURS
    item-or-ancestor (B2): [`List] while the owning table's storage
    keeps the [List] proof, [None] otherwise (an unproven table
    read is [Unknown], never [Int]/[Bytes]). [None] for scalar
    chains. *)
let lane37_table_storage_kind ctx chain =
  match nearest_occurs_desc chain with
  | None -> None
  | Some t -> (
      match
        lane37_proofs_of ctx.lane37_kinds
          (lane37_key_of_desc ctx None t)
      with
      | Some proofs when List.mem `List proofs -> Some `List
      | _ -> None)

(** True iff an OCCURS item-or-ancestor sits anywhere in [chain]
    (round 13, controller decision G1): the head (outermost entry),
    the leaf (the item itself) or buried mid-chain. Lane 29 skips
    the inherited-list initialization for multiply-bound names
    either way, so no List proof may transfer to such a read. The
    single-item chain (a read of the table itself, binding its own
    real list) is excluded by the length guard at the call sites and
    keeps the round-9 B2 rule. *)
let lane37_exempt_chain_anywhere chain =
  let is_occurs (d : data_description) =
    match d.occurs with
    | Some (n, _) when n > 0 -> true
    | _ -> d.occurs_dynamic
  in
  List.exists is_occurs chain

(** True iff a read of the operand [op] resolving to [decl] is lane
    29's multiply-bound exemption case (round 13, controller
    decision G1): the head name is multiply-bound AND the resolved
    chain (more than one item) has an OCCURS item or OCCURS ancestor
    ANYWHERE in the chain — head, leaf or buried — subscripted or
    not. Lane 29 skips the inherited-list initialization for such
    names, so no List proof may transfer to the read — the answer is
    [Unknown]. A single-item chain (the table itself, binding a real
    list) and multiply-bound-free names keep the normal
    classification. *)
let lane37_exempt_occurs_read ctx op decl =
  match operand_field_name op with
  | None -> false
  | Some name -> (
      is_cbl62_exempt ctx name
      &&
      match decl with
      | D_bare (R_ws chain) | D_ws_qual chain ->
          List.length chain > 1 && lane37_exempt_chain_anywhere chain
      | D_bare (R_override _) -> (
          match override_holding_of ctx name with
          | H_ws_item chain ->
              List.length chain > 1
              && lane37_exempt_chain_anywhere chain
          | H_alias _ | H_linkage_item _ | H_other -> false)
      | _ -> false)

(** Lane 37 round 15 (controller decision J1): the ONE function
    lane 37's own decided checks and values (CBL-69, CBL-70, CBL-71,
    CBL-72, CBL-73, PIC 9 digit formatting, LENGTH OF) and the
    classifier/hook read — only what the lowering itself reads, taken
    from the resolution data, never from a name scan:
    - R_ws / D_ws_qual: the resolved chain's leaf (as now).
    - R_redefines info: the lowering's own record [info] (redef_pic,
      base_pic, offset, length, base_field) — the alias the lowering
      reads, whichever declaration that is — via
      [lowered_alias_synth_desc] (None only when the record carries no
      picture: picture-less headers answer Unknown; group leaves carry
      the leaf's own picture, K1). A decided rule needing a
      fact the record does not carry (VALUE, usage) answers Unknown
      (MAIN term and outcome), never a scan.
    - R_override: [override_holding_of]: H_ws_item chain leaf; H_alias
      as for R_redefines (the lowering's alias record, no scan);
      H_linkage_item as the linkage rules decide; H_other
      (MAP/loop binders, pattern shadows) -> Unknown.
    - R_select, R_script_param, R_unknown, faults -> Unknown.
    Unknown means: no lane-37 refusal, no lane-37 value change;
    MAIN's term and outcome. This function and everything it calls
    (beyond the shared lowering resolution) contain no [find_data_desc],
    [find_pic], first/last-match scan or [List.find] over
    working_storage_entries. *)
let lowered_desc_of_decl ctx op decl =
  match decl with
  | D_bare (R_ws chain) -> (
      match operand_field_name op with
      | Some name when is_pattern_bound ctx name -> (
          (* Lane 40 P3: a pattern-bound read observes the arm bind
             (first-match rule) — never the last-match chain. *)
          match find_data_desc ctx name with
          | Some _ as found -> found
          | None -> ws_chain_last chain)
      | _ -> ws_chain_last chain)
  | D_ws_qual chain -> ws_chain_last chain
  | D_bare (R_redefines info) -> (
      match operand_field_name op with
      | None -> None
      | Some id -> lowered_alias_synth_desc id info)
  | D_bare (R_override _) -> (
      match operand_field_name op with
      | None -> None
      | Some name -> (
          match override_holding_of ctx name with
          | H_ws_item chain -> ws_chain_last chain
          | H_alias { alias; _ } -> alias
          | H_linkage_item _ -> None
          | H_other -> None))
  | _ -> None

(** Main-side descriptor (controller decision J2, pre-existing
    CBL-62..65, "it is an OCCURS table", "it is a group item" and
    their messages): keeps the historical first-match WS homonym
    ([find_data_desc]) for H_other and R_select, and for REDEFINES
    windows, ONLY where that reproduces MAIN's outcome and message.
    Lane 37's checks must not call this; MAIN's checks must not call
    [lowered_desc_of_decl]. No lane-37 path calls this function. *)
let ws_desc_of_decl ctx op decl =
  match decl with
  | D_bare (R_ws chain) | D_ws_qual chain -> ws_chain_last chain
  | D_bare (R_redefines _) -> (
      match operand_field_name op with
      | None -> None
      | Some id -> find_data_desc ctx id)
  | D_bare (R_override _) -> (
      match operand_field_name op with
      | None -> None
      | Some name -> (
          match override_holding_of ctx name with
          | H_ws_item chain -> ws_chain_last chain
          | H_alias { alias; _ } -> alias
          | H_linkage_item _ -> None
          | H_other -> find_data_desc ctx name))
  | D_bare (R_select _) -> (
      match operand_field_name op with
      | None -> None
      | Some id -> find_data_desc ctx id)
  | _ -> None

(** True iff the read binds through a REDEFINES window (the
    usage-clause rule is bypassed: the extraction computes over the
    base, so the alias's own usage does not decide the
    representation). Through a carrying override, the shadowed
    holding decides. *)
let decl_is_redefines_alias ctx op decl =
  match decl with
  | D_bare (R_redefines _) -> true
  | D_bare (R_override _) -> (
      match operand_field_name op with
      | None -> false
      | Some name -> (
          match override_holding_of ctx name with
          | H_alias _ -> true
          | H_ws_item _ | H_linkage_item _ | H_other -> false))
  | _ -> false

(** True iff the shared resolution [decl] of operand [op] reads a
    storage whose fixpoint proofs include [Int] (the PIC gate is the
    caller's: the [Int] answer needs a numeric picture, the CBL-73 /
    delimiter tier-2 rules need a missing one). *)
let lane37_storage_holds_int ctx op decl =
  match lane37_key_of_decl ctx op decl with
  | None -> false
  | Some key -> (
      match lane37_proofs_of ctx.lane37_kinds key with
      | Some proofs -> List.mem `Int proofs
      | None -> false)


(** The proven kind of a LINKAGE leaf description: LINKAGE items
    are read-only (procedure writes are CBL-57), so a PIC 9/S9 scalar
    leaf always denotes an integer datum and a PIC X scalar leaf a
    byte string — the same PIC-directed assumption the arithmetic
    and comparison lowerings already make ([is_linkage_field_expr]
    unwraps by PIC). Anything else (groups, tables, PIC-less,
    non-DISPLAY) is [Unknown]. *)
let lane37_linkage_desc_kind (d : data_description) =
  if
    (not (has_data_children d))
    && d.occurs = None && (not d.occurs_dynamic)
    && d.map_of = None && (not d.optional_item)
    && (match d.usage with
       | None | Some Display -> true
       | _ -> false)
  then
    match d.picture with
    | Some pic when cbl76_numeric_pic pic -> `Int
    | Some pic when lane37_pic_is_alpha pic -> `Bytes
    | _ -> `Unknown
  else `Unknown

(** Lane 65 (ITEM B): a [PIC X]/[PIC A] LINKAGE leaf declared
    [USAGE BYTE-STRING] holds raw bytes at runtime exactly like a
    DISPLAY alphanumeric leaf, so LENGTH OF measures its run-time
    byte length through the same arm. [declared_type] preserves the
    BYTE-STRING spelling; the [usage] itself is [Data], shared with
    USAGE DATA, which keeps today's lowering. The OCCURS and
    group gates at the use site apply unchanged (a bare OCCURS
    leaf still refuses CBL-81, a group CBL-71). *)
let lane37_linkage_is_byte_string_leaf (d : data_description) =
  (not (has_data_children d))
  && d.occurs = None && (not d.occurs_dynamic)
  && d.map_of = None && (not d.optional_item)
  && d.declared_type = Some DtByteString
  && (match d.picture with
     | Some pic -> lane37_pic_is_alpha pic
     | None -> false)

let lane37_linkage_kind ctx name =
  (* F3: the datum's own resolved chain — the same hierarchical
     resolution the read binds — never a bare scan. *)
  match lane37_datum_chain ctx name with
  | None -> `Unknown
  | Some chain -> (
      match ws_chain_last chain with
      | None -> `Unknown
      | Some d -> lane37_linkage_desc_kind d)

(** The LINKAGE leaf description the read [op] binds, through the
    shared resolution (round 11, controller decision B4): the last
    declaration of the resolved LINKAGE chain for a linkage-shaped
    [decl] — the read's own [resolution_result], never a second
    scan. [None] for non-linkage resolutions, or when the declaration
    no longer walks (the lowering raises its own diagnostic there;
    callers keep the historical bare-name scan then). Override
    holdings keep the historical scan: the shadowing layer, not the
    datum, decides what the read sees. *)
let lane37_linkage_leaf_of_decl ctx op decl =
  let chain_last chain =
    match List.rev chain with
    | last :: _ -> Some last
    | [] -> None
  in
  let of_result field result =
    match linkage_result_chain ctx field result with
    | Some chain -> chain_last chain
    | None -> None
  in
  match decl with
  | D_bare (R_linkage result) -> (
      match operand_field_name op with
      | Some field -> of_result field result
      | None -> None)
  | D_linkage_qual result -> (
      match operand_field_name op with
      | Some field -> of_result field result
      | None -> None)
  | D_bare (R_override _) -> (
      (* F3: through a carrying override the read binds the datum's
         own leaf — the same chain the lowering reads. *)
      match operand_field_name op with
      | None -> None
      | Some name -> (
          match override_holding_of ctx name with
          | H_linkage_item datum -> (
              match lane37_datum_chain ctx datum with
              | Some chain -> chain_last chain
              | None -> None)
          | H_ws_item _ | H_alias _ | H_other -> None))
  | _ -> None

(** P3 (lane 40): the MAP-OF declaration a map operand references —
    through the shared operand resolution, so a qualified operand
    (CALL map-* USING M OF G, ...) unwraps at its own declaration's
    key/value types, never the first same-named map entry. Bare names
    keep the historical table lookup verbatim (a singly-declared name
    resolves to the same entry); anything the resolution does not own
    (faults, qualifier-dropping fallback) falls back to it, leaving
    the lowering's own diagnostic to fire downstream. *)
let map_decl_of_operand ctx op =
  let assoc_fallback field = List.assoc_opt field ctx.map_fields in
  match op with
  | Cabol_common.Ast.OpIdentifier id -> assoc_fallback id
  | Cabol_common.Ast.OpQualified (field, _)
  | Cabol_common.Ast.OpQualifiedMulti (field, _) -> (
      match resolve_operand_decl ctx op with
      | D_linkage_qual result -> (
          match
            lane37_linkage_leaf_of_decl ctx op (D_linkage_qual result)
          with
          | Some d -> (
              match d.map_of with
              | Some _ as m -> m
              | None -> assoc_fallback field)
          | None -> assoc_fallback field)
      | D_ws_qual chain -> (
          match List.rev chain with
          | last :: _ -> (
              match last.map_of with
              | Some _ as m -> m
              | None -> assoc_fallback field)
          | [] -> assoc_fallback field)
      | D_bare _ | D_fault_field_not_found _ | D_fault_unresolved _ ->
          assoc_fallback field)
  | _ -> None

(** True iff the local [v] is a linkage-leaf read-cache
    variable: installed as a non-identity override by the
    statement-level linkage cache in [Transform] (the
    [link_cached_] prefix, see [Transform.operand_data_var]).
    Identity overrides (accumulators, function parameters,
    SEARCH/MAP binders) never match. *)
let lane37_is_linkage_cache_var v =
  let prefix = "link_cached_" in
  String.length v >= String.length prefix
  && String.sub v 0 (String.length prefix) = prefix

(** The LINKAGE base denoted by the cached leaf [name], or [None]
    (uncached, or shadowed by a non-cache local). *)
let lane37_cached_linkage_base ctx name =
  match List.assoc_opt name ctx.local_overrides with
  | Some (v, _)
    when v <> name && lane37_is_linkage_cache_var v ->
      linkage_base_of ctx name
  | _ -> None

(** Lane 37 round 7 (controller decision 5), round 12 (F2): the
    digit width of a LINKAGE scalar leaf read, or [None]. [Some w]
    iff [name] denotes LINKAGE and its LINKAGE description proves
    [Int] (PIC 9/S9 scalar, read-only datum): the STRING SIntWidth
    width for cached (DATA-cache holding) and direct (LINKAGE
    resolution) reads alike. A carrying override holding the
    linkage datum resolves the width through the datum's own
    chain — the width is a compile-time constant, so a non-cache
    shadowing local (which holds the unwrapped run-time value,
    never re-read for a width) still measures the datum. A
    non-linkage holding, or no datum at all, answers [None]. *)
let lane37_linkage_int_width ctx name =
  let base =
    match override_holding_of ctx name with
    | H_linkage_item datum -> Some datum
    | H_ws_item _ | H_alias _ | H_other -> (
        match lane37_cached_linkage_base ctx name with
        | Some _ as found -> found
        | None -> (
            match List.assoc_opt name ctx.local_overrides with
            | Some _ -> None
            | None -> linkage_base_of ctx name))
  in
  match base with
  | None -> None
  | Some b -> (
      (* F3: the width of the resolved datum leaf — the same chain
         the read binds — gated by the proven Int rule. *)
      match lane37_datum_chain ctx b with
      | None -> None
      | Some chain -> (
          match ws_chain_last chain with
          | Some d -> (
              match lane37_linkage_desc_kind d with
              | `Int -> (
                  match d.picture with
                  | Some pic -> Some (Redefines_utils.pic_length pic)
                  | None -> None)
              | _ -> None)
          | None -> None))

(** True iff [d] is an unsubscripted table (or OCCURS-DYNAMIC
    binding): a table-shaped declaration. The term is a UPLC list
    only while every write to the unsubscripted name stores a list
    (the [List] write rule below); a scalar write (or a scalar
    initial binding) makes it [Unknown]. *)
let lane37_is_table_desc (d : data_description) =
  d.occurs <> None || d.occurs_dynamic

(** True iff [d] is a list-initial table: the lowering's initial
    binding is a UPLC list. Mirrors [default_value_of_desc]: an
    [OCCURS n] with [n > 0] binds [build_data_list_init]; anything
    else (including [OCCURS 0] and OCCURS-DYNAMIC) binds the scalar
    default. *)
let lane37_list_candidate (d : data_description) =
  match d.occurs with
  | Some (n, _) when n > 0 -> true
  | _ -> false

(** The kind answer for a WS scalar description [d] whose
    immediate parent record is [record] ([None] scans by identity):
    the storage's fixpoint proofs, gated by the declaration's own
    picture (the PIC 9/S9 gate for [Int]; alphanumeric-or-absent
    for [Bytes]). [Bool] needs no gate (no WS storage ever proves
    it). A table answers [List] only while its storage keeps the
    [List] proof — any scalar write to the unsubscripted name (or a
    scalar initial binding) drops it to [Unknown]; element writes
    never touch the unsubscripted storage. *)
let lane37_kind_of_ws_desc ctx record_opt (d : data_description) =
  if lane37_is_table_desc d then
    match
      lane37_proofs_of ctx.lane37_kinds
        (lane37_key_of_desc ctx record_opt d)
    with
    | Some proofs when List.mem `List proofs -> `List
    | _ -> `Unknown
  else
    match
      lane37_proofs_of ctx.lane37_kinds
        (lane37_key_of_desc ctx record_opt d)
    with
    | None -> `Unknown
    | Some proofs ->
        if
          List.mem `Int proofs
          && (match d.picture with
             | Some pic -> cbl76_numeric_pic pic
             | None -> false)
        then `Int
        else if
          List.mem `Bytes proofs
          && (match d.picture with
             | Some pic -> lane37_pic_is_alpha pic
             | None -> true)
        then `Bytes
        else if List.mem `Bool proofs then `Bool
        else `Unknown

(** Lane 38 (controller decision W1): whether a [W_copy] write
    whose source is [op] keeps the surviving proof [p]. A write whose
    source kind is proven and equal to [p] keeps it — the lowering
    stores a value of that kind, so the destination still holds it;
    a write of a different or unproven kind still drops it. Sources:
    literals classify directly; FUNCTION results through the
    Type_checker result table — the same table [operand_check_info]
    reads, so the check and the write analysis agree ([RInt] keeps
    [Int], [RBytes] keeps [Bytes], [RBool] keeps [Bool];
    [RData]/[RG1]/[RG2]/[RMlResult]/[RUnknown] prove nothing). Named
    reads, element reads and unknown calls prove nothing here: named
    reads keep flowing through the fixpoint's [lane37_operand_proofs]
    check, and arithmetic results never appear as [W_copy] sources
    (every arithmetic write site — COMPUTE of [AEBinary]/[AELengthOf],
    ADD/SUBTRACT — already records [W_always `Int]). Applies to every
    [W_copy] write form the analysis models (MOVE, COMPUTE of a bare
    operand, MOVE CORRESPONDING per-leaf rebinds, SET index). Kept as
    one helper separate from lane 34's other classifier facts so the
    later merge stays small. *)
let lane38_copy_keeps_proof op (p : [ `Int | `Bytes | `Bool | `List ]) =
  let source : [ `Int | `Bytes | `Bool ] option =
    match op with
    | Cabol_common.Ast.OpInteger _ -> Some `Int
    | Cabol_common.Ast.OpLiteral _ -> Some `Bytes
    | Cabol_common.Ast.OpBool _ -> Some `Bool
    | Cabol_common.Ast.OpFunctionCall (fname, _) -> (
        match
          Cabol_validation.Type_checker.function_result_kind
            (Cabol_validation.Type_checker.normalise_function_name fname)
        with
        | Cabol_validation.Type_checker.RInt -> Some `Int
        | Cabol_validation.Type_checker.RBytes -> Some `Bytes
        | Cabol_validation.Type_checker.RBool -> Some `Bool
        | Cabol_validation.Type_checker.RData
        | Cabol_validation.Type_checker.RG1
        | Cabol_validation.Type_checker.RG2
        | Cabol_validation.Type_checker.RMlResult
        | Cabol_validation.Type_checker.RUnknown ->
            None)
    | _ -> None
  in
  match (source, p) with
  | Some `Int, `Int | Some `Bytes, `Bytes | Some `Bool, `Bool -> true
  | _ -> false

(** The greatest fixpoint over storages: start every candidate
    proven, drop any storage with a write that is not proven under
    the current sets, repeat until stable. [writes] is collected
    once (flow-insensitive); only the sets shrink, so iteration
    terminates. *)
let lane37_fixpoint ctx stored_kinds writes =
  (* Per-key, per-proof check: a proof survives iff every write to
     the key proves it. Each write carries the binder scope at its
     site, so a copy through a shadowed name resolves through the
     binding, never the WS homonym. *)
  let check_key proofs_of (key, proofs) =
    let relevant =
      List.filter_map
        (fun (scope, k, w, _, _) ->
          if String.equal k key then Some (scope, w) else None)
        writes
    in
    List.filter
      (fun (p : [ `Int | `Bytes | `Bool | `List ]) ->
        List.for_all
          (fun (scope, w) ->
            match w with
            | W_copy op ->
                List.mem p
                  (lane37_operand_proofs proofs_of writes ctx scope op)
                (* W1 (lane 38): a write whose source kind is proven
                   and equal to the surviving proof keeps it. *)
                || lane38_copy_keeps_proof op p
            | W_copy2 (a, b) ->
                List.mem p
                  (lane37_operand_proofs proofs_of writes ctx scope a)
                && List.mem p
                     (lane37_operand_proofs proofs_of writes ctx scope b)
            | W_always q -> p = q
            | W_never -> false)
          relevant)
      proofs
  in
  let by_key (a, _) (b, _) = String.compare a b in
  let rec fix proofs_of =
    let next =
      List.map
        (fun (key, proofs) -> (key, check_key proofs_of (key, proofs)))
        proofs_of
    in
    let norm =
      List.sort by_key
        (List.map
           (fun (k, ps) -> (k, List.sort compare ps))
           next)
    in
    let prev =
      List.sort by_key
        (List.map
           (fun (k, ps) -> (k, List.sort compare ps))
           proofs_of)
    in
    if norm = prev then proofs_of else fix next
  in
  fix stored_kinds

(** Lane 34 round 9, case-insensitive since round 11 (Z1): the
    write spellings whose binder/SELECT fact has ended — every
    non-binder write spelling in the shared write walk. The stored
    list keeps the authored spellings; the fact test compares
    case-insensitively ([same_ident], like SELECT resolution): the
    lowering's own assoc is exact, so a different-case write
    over-voids — sound (Unknown never refuses), per the round-11
    smallest-sound-rule decision. The binder's own binding writes
    ([true]: the SEARCH index TLet, the PERFORM counter [W_copy2],
    MATCHING binds) never void — in-region reads observe the
    binding. Program-global over the same list as the write fixpoint
    (flow-insensitive: any procedure write counts). *)
let lane34_void_spellings_of_writes writes =
  List.sort_uniq String.compare
    (List.filter_map
       (fun (_, _, _, spelling, binder) ->
         match (spelling, binder) with
         | Some s, false -> Some s
         | _ -> None)
       writes)

(** Lane 76 r4 (controller ruling, review r3 B1/B2/B3): the
    CALL-name proof is deleted — [lane76_call_returns_data], the
    write walk ([lane76_write]/[lane76_writes_of_stmt(s)]) and
    [lane76_data_call_names_of_stmts]. A CALL is a statement, never
    a MOVE source, so rule (c) never fires through a name. *)

(** Lane 34 round 9 (lane 45 R3: plus USAGE BINARY): true iff [d]
    is a scalar WS USAGE DATA/BINARY description the N1/N2 rule
    (and the lane-45 integer-storage join) reasons about — the same
    scalar gate the classifier arms use (an 88 child is fine), plus
    USAGE DATA or USAGE BINARY. Groups, tables, MAP-OF and OPTIONAL
    items bind list/group terms, not the native scalar, and never
    prove a kind. *)
let lane34_int_storage_desc_shape (d : data_description) =
  (not (has_data_children d))
  && d.occurs = None && (not d.occurs_dynamic)
  && d.map_of = None && (not d.optional_item)
  && (match d.usage with Some Data | Some Binary -> true | _ -> false)

(** Lane 34 round 9: the representation kinds (in the N1 join
    lattice [Int]/[Bytes]) one write stores — the fixpoint's own
    [W_copy] rule over the final proofs (directly-proven literal and
    FUNCTION sources through [lane38_copy_keeps_proof], named reads
    through their storage's proven proofs), so the join and the
    fixpoint can never disagree on a write. [] when the source is
    unproven (another DATA item, a DATA binder, a LINKAGE leaf, an
    unknown name): unproven sources join to Unknown. *)
let lane34_data_source_kinds proofs_of writes ctx scope op =
  let ps = lane37_operand_proofs proofs_of writes ctx scope op in
  let has_int = List.mem `Int ps || lane38_copy_keeps_proof op `Int in
  let has_bytes = List.mem `Bytes ps || lane38_copy_keeps_proof op `Bytes in
  (if has_int then [ `Int ] else [])
  @ (if has_bytes then [ `Bytes ] else [])

(** Lane 34 round 9: the representation kinds one write entry
    stores — the fixpoint's rule per write form ([W_copy2] keeps a
    kind only when both operands prove it; [W_always] stores its
    kind; [W_never] (CALL RETURNING, UNSTRING INTO, ...) proves
    nothing). *)
let lane34_data_write_kinds proofs_of writes ctx (scope, w) =
  match w with
  | W_copy op -> lane34_data_source_kinds proofs_of writes ctx scope op
  | W_copy2 (a, b) ->
      let ka = lane34_data_source_kinds proofs_of writes ctx scope a in
      let kb = lane34_data_source_kinds proofs_of writes ctx scope b in
      List.filter (fun k -> List.mem k kb) ka
  | W_always q -> (
      match q with `Int -> [ `Int ] | `Bytes -> [ `Bytes ] | _ -> [])
  | W_never -> []

(** Lane 34 round 9 (N1; lane 45 R3: plus USAGE BINARY, and a
    D2-honest initial): written scalar WS USAGE DATA/BINARY storage
    key to its write-join kind — the join of every targeting write's
    stored kinds with the native initial value ([ws_desc_binds_integer],
    the exact mirror of [Transform_perf.scalar_default]: an
    integer/boolean VALUE binds an integer even under USAGE
    DATA/BINARY, anything else empty bytes). All Bytes -> Bytes;
    all Int -> Int; all Data -> Data; mixed or unknown -> Unknown.
    Keys whose scalar descriptions are not all USAGE DATA/BINARY
    (e.g. a REDEFINES alias keying to a non-DATA base) get no entry:
    the classifier arm falls back to Unknown there. *)
let lane34_data_kinds_of_writes ctx by_key fixpoint_kinds writes written =
  let proofs_of = fixpoint_kinds in
  List.filter_map
    (fun key ->
      match List.assoc_opt key by_key with
      | None -> None
      | Some ds -> (
          let scalar_ds =
            List.filter
              (fun (d : data_description) -> not (has_data_children d))
              ds
          in
          match scalar_ds with
          | [] -> None
          | _ when not (List.for_all lane34_int_storage_desc_shape scalar_ds) ->
              None
          | _ -> (
              let relevant =
                List.filter_map
                  (fun (scope, k, w, _, _) ->
                    if String.equal k key then Some (scope, w) else None)
                  writes
              in
              match relevant with
              | [] -> None
              | _ -> (
                  let per_write =
                    List.map
                      (lane34_data_write_kinds proofs_of writes ctx)
                      relevant
                  in
                  if List.exists (fun ks -> ks = []) per_write then
                    Some (key, `Unknown)
                  else
                    (* Lane 45 R3: the native initial is an integer iff
                       every scalar description sharing the key binds one
                       (D2 honors the VALUE); otherwise empty bytes, as
                       before. *)
                    let init =
                      if List.for_all ws_desc_binds_integer scalar_ds then
                        [ `Int ]
                      else [ `Bytes ]
                    in
                    let kinds = init @ List.concat per_write in
                    let joined = List.sort_uniq compare kinds in
                    let kind =
                      match joined with
                      | [ `Bytes ] -> `Bytes
                      | [ `Int ] -> `Int
                      | [ `Data ] -> `Data
                      | _ -> `Unknown
                    in
                    Some (key, kind)))))
    written

(** The write-path pre-pass (controller decision 1): every
    paragraph and entry point body, flow-insensitive, to the
    greatest fixpoint for write chains. Returns storage key to
    proven proofs. *)
let collect_lane37_storage_kinds ctx paragraphs entry_sentence_lists =
  let all =
    List.concat_map
      (fun (p : paragraph node) -> List.concat p.node.sentences)
      paragraphs
    @ List.concat_map List.concat entry_sentence_lists
  in
  let writes = lane37_writes_of_stmts ctx [] all in
  let merged = lane37_collect_storages ctx in
  let by_key =
    List.fold_left
      (fun acc (key, d) ->
        match List.assoc_opt key acc with
        | None -> (key, [ d ]) :: acc
        | Some ds -> (key, d :: ds) :: List.remove_assoc key acc)
      [] merged
  in
  let kinds =
    List.filter_map
      (fun (key, ds) ->
        (* Group descs bind no scalar storage (their subordinates do,
           under the same key), so only scalar descs constrain the
           candidacy — a group REDEFINES alias over an integer base
           must not veto the windows' proofs. A key with no scalar
           desc at all (a group-table key) can still prove [List]. *)
        let scalar_ds =
          List.filter
            (fun (d : data_description) -> not (has_data_children d))
            ds
        in
        match scalar_ds with
        | [] ->
            let list_ok = List.for_all lane37_list_candidate ds in
            if list_ok then Some (key, [ `List ]) else None
        | _ ->
            let int_ok = List.for_all lane37_int_candidate scalar_ds in
            let bytes_ok =
              List.for_all lane37_bytes_candidate scalar_ds
            in
            (* The List write rule: a table storage starts proven
               [List] only when EVERY description sharing the key is
               a list-initial table; any scalar write to the
               unsubscripted name (a [W_copy] of a non-list, a
               [W_always] of a scalar, a [W_never], or a MATCHING
               bind of the table name) drops it in the fixpoint, as
               does any non-table description sharing the key. *)
            let list_ok = List.for_all lane37_list_candidate ds in
            (match (int_ok, bytes_ok, list_ok) with
            | false, false, false -> None
            | _ ->
                Some
                  (key,
                   (if int_ok then [ `Int ] else [])
                   @ (if bytes_ok then [ `Bytes ] else [])
                   @ (if list_ok then [ `List ] else []))))
      by_key
  in
  let kinds = lane37_fixpoint ctx kinds writes in
  (* X2 (lane 38 R4, blocker 2): built-in bindings that are written
     follow the same write analysis as other items. A built-in name
     that any statement writes (MOVE, SET, COMPUTE, ...) gets the
     written kind only where X1 would keep it, else Unknown. The
     lowering reads the shadowing TLet after such a write (value-level:
     pluc shows the written value), so the classifier must answer
     exactly that. Computed here (flow-insensitive, source order
     irrelevant): for Bytes built-ins (CURRENT-POLICY-ID, minting
     payloads) keep iff every targeting write keeps Bytes (X1 rule);
     for CURRENT-SPENDING-UTXO (Utxo) any targeting write drops
     (no source proves Utxo). Spelling match is case-insensitive
     (same_ident), like the lowering's shadowing. *)
  let proofs_of = kinds in
  let write_keeps_bytes (scope, w) =
    match w with
    | W_copy op ->
        List.mem `Bytes (lane37_operand_proofs proofs_of writes ctx scope op)
        || lane38_copy_keeps_proof op `Bytes
    | W_copy2 (a, b) ->
        List.mem `Bytes (lane37_operand_proofs proofs_of writes ctx scope a)
        && List.mem `Bytes
             (lane37_operand_proofs proofs_of writes ctx scope b)
    | W_always `Bytes -> true
    | W_always _ -> false
    | W_never -> false
  in
  let writes_to name =
    List.filter_map
      (fun (scope, _key, w, spelling, _) ->
        match spelling with
        | Some s when same_ident s name -> Some (scope, w)
        | _ -> None)
      writes
  in
  let bytes_dropped name =
    match writes_to name with
    | [] -> false
    | ws -> List.exists (fun sw -> not (write_keeps_bytes sw)) ws
  in
  let utxo_dropped name =
    match writes_to name with [] -> false | _ -> true
  in
  let payload_names =
    match ctx.script_purpose with
    | Named Minting -> (
        match ctx.linkage_pieces.datum with
        | Some d -> [ d ]
        | None -> [])
    | _ -> []
  in
  let dropped =
    List.sort_uniq String.compare
      (List.concat
         [
           (if bytes_dropped "CURRENT-POLICY-ID" then [ "CURRENT-POLICY-ID" ]
            else []);
           List.concat_map
             (fun n ->
               if bytes_dropped n then [ String.uppercase_ascii n ] else [])
             payload_names;
           (if utxo_dropped "CURRENT-SPENDING-UTXO" then
              [ "CURRENT-SPENDING-UTXO" ]
            else []);
         ])
  in
  (* Lane 34 round 8: every storage key the same write walk targets
     (flow-insensitive: any procedure write counts). A written WS
     USAGE DATA item follows the write analysis instead of the
     lane-34 Data fact. *)
  let written =
    List.sort_uniq String.compare
      (List.filter_map
         (fun (_, k, _, _, _) -> if k = "" then None else Some k)
         writes)
  in
  (* Lane 34 round 9: the void spellings and the written-DATA join,
     from the same write walk (flow-insensitive, any procedure write
     counts). *)
  let lane34_void = lane34_void_spellings_of_writes writes in
  let lane34_data =
    lane34_data_kinds_of_writes ctx by_key kinds writes written
  in
  (* Lane 34 round 11 (Z1): the program-wide binder-form bind
     counts — uppercase spelling to occurrence count over every
     paragraph and entry point body ([lane34_binds_of_stmts]; a
     performed paragraph's own body is its own unit, and its binds
     count program-wide like every other occurrence, since the
     lowering pastes the paragraph at the PERFORM site — the
     round-10 "separate functions" premise was false). A binder name
     bound by a DIFFERENT occurrence (count 2 or more: its own
     install plus another, anywhere in the program) and a SELECT
     name bound by any occurrence (count 1 or more: a SELECT's scope
     is the whole program) lose their fact — the lowering may read
     the other binding, not the original. Case-insensitive, like
     SELECT resolution (review R5 B2); the lowering's own assoc is
     exact, so this over-voids — sound, per the controller's
     smallest-sound-rule decision. *)
  let lane34_rebind_counts =
    let binds =
      List.concat_map
        (fun (p : paragraph node) ->
          lane34_binds_of_stmts ctx (List.concat p.node.sentences))
        paragraphs
      @ List.concat_map
          (fun sentences -> lane34_binds_of_stmts ctx (List.concat sentences))
          entry_sentence_lists
    in
    List.fold_left
      (fun acc spelling ->
        match List.assoc_opt spelling acc with
        | None -> (spelling, 1) :: acc
        | Some n -> (spelling, n + 1) :: List.remove_assoc spelling acc)
      [] binds
  in
  ( kinds,
    dropped,
    written,
    lane34_void,
    lane34_rebind_counts,
    lane34_data )

(** Lane 37 round 7 (controller decision 1 + addendum B), round 9
    (controller decision 2): ONE entry point to the run-time
    representation classifier for lanes 36/38 (and lane 37
    itself). Built on the shared resolution ([resolve_operand_decl]
    with the one override rule, hence F3-aware) and the write-path
    fixpoint ([collect_lane37_storage_kinds], keyed by storage).

    The answer contract is the TYPED USE-SITE KIND below.
    Target-independent (a representation truth, not a refusal);
    callers keep their own target gating.

    Contract — the TYPED USE-SITE KIND (round 8, controller
    decision 2): what each answer guarantees about the value that
    TYPED use sites receive after the lowering's own read
    conversion. Typed use sites are: comparison and arithmetic
    operands (unwrapped by PIC), STRING/UNSTRING operands and
    delimiters, LENGTH OF operands, FUNCTION arguments prepared by
    PIC, and MOVE destinations into typed WS items. In detail:
    - [`Int]: typed use sites receive a UPLC Integer: an integer
      literal; a scalar WS storage whose every declaration is
      PIC 9/S9-shaped with an integer initial binding and whose
      every procedure write stores a proven integer; a
      PIC-converted binder (SEARCH index, integer PERFORM VARYING
      counter, integer EVALUATE MATCHING bind); or a LINKAGE
      PIC 9/S9 scalar leaf (a read-only datum the typed lowerings
      unwrap by PIC).
    - [`Bytes]: typed use sites receive a UPLC ByteString: an
      alphanumeric literal, a scalar WS storage with an
      alphanumeric-or-absent picture, bytes initial binding and
      all-bytes writes, a PIC-converted alphanumeric MATCHING
      bind, or a LINKAGE PIC X scalar leaf.
    - [`Bool]: the term is a UPLC Bool: a TRUE/FALSE literal or an
      allow-listed Bool builtin ([lane37_bool_function]).
    - [`List]: typed list uses receive a UPLC list: an
      unsubscripted OCCURS table — or a field with an OCCURS
      ancestor or its own OCCURS, read unsubscripted (round 11,
      controller decision B2) — whose owning table's every write
      stores a proven list.
    - [`Data]: the term is a UPLC Data value: a MAP-OF DATA
      iteration binder or a non-UTXO-REFERENCE SELECT-bound name at
      a comparison position (every non-UTXO SELECT form binds a Data
      term; CBL-74/75 keep lane-38 binder/SELECT leniency at
      argument/arithmetic positions), or a scalar WS USAGE DATA item
      no procedure write targets (an unwritten item holds its
      initial Data term; a written one follows the write analysis
      and answers [`Unknown]). A MAP binder or SELECT name that also
      spells a duplicated data name still answers here —
      binders/SELECT names are scoping (the shared resolution
      binds them before WS), never ambiguity.
    - [`Unknown]: no guarantee — write-unproven storages (including
      written WS USAGE DATA items, which the write analysis never
      proves), unproven table reads (never [Int]/[Bytes]/[Bool]),
      unproven table elements (Plutus Data until the use site
      unwraps), LINKAGE items without a proven PIC rule
      (LINKAGE USAGE DATA stays here: the comparison lowering
      unwraps it by the other operand's kind), SCRIPT-PARAMETERS
      reads, unproven FUNCTION results, raw (unconverted) binders,
      undeclared names, and refusal shapes. A subscripted element
      read whose owning table keeps the [List] proof answers the
      element declaration's kind ([Int] for numeric, [Bytes] for
      alphanumeric scalar shapes).

    WS bindings hold native values, so a WS answer also describes
    raw reads ([GOBACK RETURNING] and any other raw position
    observes the same kind). LINKAGE leaves and PIC-converted
    MATCHING binds read as Plutus Data: a datum violating the
    declared PIC fails at the conversion at run time, at base as at
    HEAD. Raw positions of such bindings ([GOBACK RETURNING],
    Data-typed slots, CALL Data arguments) are OUTSIDE the
    guarantee — they observe Data. *)

(** Lane 37 round 8 (controller decision 2a): private debug hook
    observing the classifier in the real compile. When
    [CABOL_DEBUG_OPERAND_KIND] holds a comma-separated list of
    operand spellings, each [operand_runtime_kind] call whose
    operand matches a listed spelling (case-insensitive) prints
    "<operand spelling>: <kind>" to stderr — resolved in the real
    lowering context, after the pre-pass. No effect on output when
    unset (stderr only, never the compiled term).

    Split a hook name list on top-level commas: commas inside
    parentheses or double-quoted strings do not separate, so an
    operand spelling such as [FUNCTION F("A", "A")] names a single
    operand. *)
let lane37_split_hook_names s =
  let parts = ref [] in
  let buf = Buffer.create 16 in
  let depth = ref 0 in
  let in_str = ref false in
  String.iter
    (fun c ->
      if !in_str then (
        Buffer.add_char buf c;
        if c = '"' then in_str := false)
      else if c = '"' then (
        in_str := true;
        Buffer.add_char buf c)
      else if c = '(' then (
        incr depth;
        Buffer.add_char buf c)
      else if c = ')' then (
        decr depth;
        Buffer.add_char buf c)
      else if c = ',' && !depth = 0 then (
        parts := Buffer.contents buf :: !parts;
        Buffer.clear buf)
      else Buffer.add_char buf c)
    s;
  List.rev (Buffer.contents buf :: !parts)

let lane37_debug_names : string list option Lazy.t =
  lazy
    (match Cabol_common.Debug_env.getenv_opt "CABOL_DEBUG_OPERAND_KIND" with
    | None -> None
    | Some s ->
        let names =
          List.filter_map
            (fun piece ->
              let t = String.trim piece in
              if t = "" then None else Some t)
            (lane37_split_hook_names s)
        in
        if names = [] then None else Some names)

let lane37_debug_print display kind =
  Printf.eprintf "%s: %s\n%!" display
    (match kind with
    | `Int -> "Int"
    | `Bytes -> "Bytes"
    | `Bool -> "Bool"
    | `List -> "List"
    | `Data -> "Data"
    | `Utxo -> "Utxo"
    | `Unknown -> "Unknown")

let lane37_debug_emit ?display op kind =
  match Lazy.force lane37_debug_names with
  | None -> ()
  | Some names ->
      (* Which requested name a read answers: the same operand
         form on the same head spelling — a bare request observes
         bare reads, a qualified request qualified reads of its
         field, an element request element reads of its array — so
         pre-pass and use-site lines agree per operand form without
         bare/qualified cross-talk between different bindings.
         Element reads print with a [(..)] suffix so they never
         collide with the bare name's own lines. *)
      let is_qual_req n =
        let u = String.uppercase_ascii n in
        let m = String.length u in
        let rec go i =
          if i + 3 < m && String.sub u i 4 = " OF " then true
          else if i < m then go (i + 1)
          else false
        in
        go 0
      in
      let is_elem_req n = String.contains n '(' in
      let head_of n =
        let n = String.trim n in
        let cut =
          match String.index_opt n '(' with
          | Some i -> String.sub n 0 i
          | None -> n
        in
        let u = String.uppercase_ascii cut in
        let m = String.length u in
        let rec go i =
          if i + 3 < m && String.sub u i 4 = " OF " then
            Some (String.trim (String.sub cut 0 i))
          else if i < m then go (i + 1)
          else None
        in
        match go 0 with Some h -> h | None -> String.trim cut
      in
      let spelling, shown, want =
        match op with
        | OpIdentifier id -> (Some id, id, `Bare)
        | OpQualified (field, record) ->
            (Some field, field ^ " OF " ^ record, `Qual)
        | OpQualifiedMulti (field, records) ->
            (Some field, field ^ " OF " ^ String.concat " OF " records, `Qual)
        | OpArrayAccess (arr, _) -> (Some arr, arr ^ "(..)", `Elem)
        | OpQualifiedArray (field, record, _) ->
            (Some field, field ^ " OF " ^ record ^ "(..)", `Elem)
        | _ -> (None, "", `Bare)
      in
      (match spelling with
      | None -> ()
      | Some s ->
          let matches n =
            same_ident (head_of n) s
            &&
            (match want with
            | `Bare -> (not (is_qual_req n)) && not (is_elem_req n)
            | `Qual -> is_qual_req n
            | `Elem -> is_elem_req n)
          in
          if List.exists matches names then
            lane37_debug_print
              (match display with Some d -> d | None -> shown)
              kind)

(** Parse a hook name back into an operand for the pre-pass
    observation point. Supported forms (enough for the API
    conformance operands): integer literals ([42]), text literals
    (["A,B"]), [TRUE]/[FALSE], bare and [F OF R ...] qualified
    reads, element reads ([N(1)]), and function calls
    ([FUNCTION EQ-BYTESTRING("A", "A")]). Anything else becomes an
    [OpIdentifier] of the whole name (likely [Unknown]). *)
let lane37_debug_operand_of_name name =
  let name = String.trim name in
  let n = String.length name in
  let unquote s =
    let m = String.length s in
    if m >= 2 && s.[0] = '"' && s.[m - 1] = '"' then
      Some (String.sub s 1 (m - 2))
    else None
  in
  let split_top_commas s =
    let parts = ref [] in
    let buf = Buffer.create 16 in
    let depth = ref 0 in
    let in_str = ref false in
    String.iter
      (fun c ->
        if !in_str then (
          Buffer.add_char buf c;
          if c = '"' then in_str := false)
        else if c = '"' then (
          in_str := true;
          Buffer.add_char buf c)
        else if c = '(' then (
          incr depth;
          Buffer.add_char buf c)
        else if c = ')' then (
          decr depth;
          Buffer.add_char buf c)
        else if c = ',' && !depth = 0 then (
          parts := Buffer.contents buf :: !parts;
          Buffer.clear buf)
        else Buffer.add_char buf c)
      s;
    List.rev (Buffer.contents buf :: !parts)
  in
  let rec parse_atom s =
    let s = String.trim s in
    match int_of_string_opt s with
    | Some i -> Cabol_common.Ast.OpInteger i
    | None -> (
        match unquote s with
        | Some lit -> Cabol_common.Ast.OpLiteral lit
        | None -> (
            match String.uppercase_ascii s with
            | "TRUE" -> Cabol_common.Ast.OpBool true
            | "FALSE" -> Cabol_common.Ast.OpBool false
            | _ ->
                let m = String.length s in
                if
                  m > 2 && s.[m - 1] = ')'
                  && String.contains s '('
                then
                  let open_paren = String.index s '(' in
                  let head =
                    String.trim (String.sub s 0 open_paren)
                  in
                  let inner =
                    String.sub s (open_paren + 1) (m - open_paren - 2)
                  in
                  let args =
                    List.map parse_atom (split_top_commas inner)
                  in
                  if
                    String.length head >= 8
                    && String.uppercase_ascii
                         (String.sub head 0 8)
                       = "FUNCTION"
                  then
                    let fname =
                      String.trim
                        (String.sub head 8 (String.length head - 8))
                    in
                    Cabol_common.Ast.OpFunctionCall (fname, args)
                  else
                    let idx_args =
                      List.map
                        (function
                          | Cabol_common.Ast.OpInteger i ->
                              Cabol_common.Ast.OpInteger i
                          | _ -> Cabol_common.Ast.OpInteger 1)
                        args
                    in
                    Cabol_common.Ast.OpArrayAccess (head, idx_args)
                else Cabol_common.Ast.OpIdentifier s))
  in
  (* Qualification splits on top-level " OF " (string literals
     cannot appear in qualifiers, so no quote tracking needed). *)
  let split_of s =
    let m = String.length s in
    let rec go i =
      if i + 3 < m && String.sub s i 4 = " OF " then
        Some
          ( String.trim (String.sub s 0 i),
            String.trim (String.sub s (i + 4) (m - i - 4)) )
      else if i < m then go (i + 1)
      else None
    in
    go 0
  in
  let rec split_chain s =
    match split_of s with
    | None -> [ s ]
    | Some (head, rest) -> head :: split_chain rest
  in
  (* A quoted name is a text literal, never a qualifier. *)
  if n >= 2 && name.[0] = '"' && name.[n - 1] = '"' then
    parse_atom name
  else
    match split_chain name with
    | [] -> Cabol_common.Ast.OpIdentifier name
    | [ single ] -> parse_atom single
    | [ field; record ] ->
        Cabol_common.Ast.OpQualified (field, String.trim record)
    | field :: records ->
        Cabol_common.Ast.OpQualifiedMulti
          (field, List.map String.trim records)

(** The kind answer for a REDEFINES-alias read: the alias's own
    declaration [d] ([None] proves nothing) with the extraction
    window over [base_name] — the storage's fixpoint proofs, gated
    by the alias's own picture (a proven integer base read through
    a numeric alias is [Int]; a proven bytes base through an
    alphanumeric alias is [Bytes]). *)
let lane37_alias_kind ctx alias base_name =
  match alias with
  | None -> `Unknown
  | Some d -> (
      match
        lane37_proofs_of ctx.lane37_kinds (lane37_alias_key ctx base_name)
      with
      | None -> `Unknown
      | Some proofs ->
          if
            List.mem `Int proofs
            && (match d.picture with
               | Some pic -> cbl76_numeric_pic pic
               | None -> false)
          then `Int
          else if
            List.mem `Bytes proofs
            && (match d.picture with
               | Some pic -> lane37_pic_is_alpha pic
               | None -> true)
          then `Bytes
          else `Unknown)

(** The WS declaration chain whose element an OCCURS element read
    observes (round 11, controller decision B3): for a qualified
    array the qualified chain the read binds (the lowering selects
    the field from the record's binding); otherwise the bare array's
    declaration, with override holdings resolved like the kind rule.
    [None] for linkage/undeclared arrays and non-item holdings. *)
let lane37_element_chain ctx op arr =
  let bare_chain name =
    match resolve_bare_decl ctx name with
    | R_ws chain -> Some chain
    | R_linkage result -> linkage_result_chain ctx name result
    | R_redefines _ -> None
    | R_override _ -> (
        match override_holding_of ctx name with
        | H_ws_item chain -> Some chain
        | H_linkage_item datum -> (
            match
              Field_resolver.find_field_hierarchical ctx.linkage_records
                ctx.linkage_param_names datum
            with
            | Some result -> linkage_result_chain ctx datum result
            | None -> None)
        | H_alias _ | H_other -> None)
    | _ -> None
  in
  match op with
  | OpQualifiedArray (field, record, _) -> (
      match ws_qualified_chain ctx record field with
      | Some chain -> Some chain
      | None -> bare_chain field)
  | _ -> bare_chain arr

(** True iff [d] may describe one OCCURS element: no DATA
    children, no MAP-OF, not optional, DISPLAY usage. Unlike
    [lane37_scalar_shape] an OCCURS (or OCCURS DYNAMIC) clause of its
    own is allowed — one occurrence of an own-OCCURS table is the
    scalar element its picture describes. *)
let lane37_element_shape (d : data_description) =
  (not (has_data_children d))
  && d.map_of = None && (not d.optional_item)
  && (match d.usage with None | Some Display -> true | _ -> false)

(** The scalar-shaped element declaration an OCCURS element read
    observes, if any (B3: the picture the checks report comes from
    the declaration the read binds — the same occurrence shape the
    kind rule classifies). *)
let lane37_element_desc ctx op arr =
  match lane37_element_chain ctx op arr with
  | Some chain -> (
      match ws_chain_last chain with
      | Some elem when lane37_element_shape elem -> Some elem
      | _ -> None)
  | None -> None

(** The kind of a subscripted element read [arr(idx)] (B2):
    the element kind when proven — the owning table's storage keeps
    the [List] proof and one occurrence is scalar-shaped with a
    kind-gating picture (numeric for [Int], alphanumeric for
    [Bytes]); [Unknown] otherwise (unproven tables, group elements,
    linkage/override/undeclared arrays). *)
let lane37_element_kind ctx op arr =
  (* F1/B2 (round 13, G1): a subscripted read into an exempt column
     answers Unknown (more than one item, OCCURS anywhere in the
     chain — head, leaf or buried — so [f1-arith-sub]'s N(1) stays
     Unknown and buried N(1) joins it). A subscript of the table
     itself ([FX(1)]: a single-item chain binding a real list) keeps
     the Round-9 B2 rule — duplicated top-level tables keep
     evaluating. *)
  match lane37_element_chain ctx op arr with
  | None -> `Unknown
  | Some chain
    when is_cbl62_exempt ctx arr && List.length chain > 1
         && lane37_exempt_chain_anywhere chain ->
      `Unknown
  | Some chain -> (
      match (lane37_table_storage_kind ctx chain, ws_chain_last chain) with
      | Some `List, Some elem when lane37_element_shape elem -> (
          match elem.picture with
          | Some pic when cbl76_numeric_pic pic -> `Int
          | Some pic when lane37_pic_is_alpha pic -> `Bytes
          | _ -> `Unknown)
      | _ -> `Unknown)

(** Lane 38 R6 R2: the read site a [operand_runtime_kind] answer is
    for. Comparison and arithmetic reads of CURRENT-POLICY-ID and the
    minting payload symbols ignore statement writes in the lowering
    (they unwrap the built-in binding by name, so they see Bytes);
    every other read sees the write (the shared write-aware answer:
    Unknown once dropped). The hook ([lane37_debug_emit], called at
    the end of this function) prints the site-specific answer at every
    use site, so hook == check by construction: each check passes the
    site of the lowering read it guards. *)
type operand_read_site = [ `Compare | `Arith | `Other ]

(** Lane 34 round 6 (controller decision 2026-10-29, "Front end proves
    these"), round 8 merge: binder/SELECT/DATA facts for the shared
    classifier ([operand_runtime_kind] below) — ONE small helper,
    kept separate so lane 38's parallel extension of the same
    classifier merges cleanly. Answers the kind of the TERM THE
    LOWERING PRODUCES for that operand at that site, following the
    lowering's own resolution order: the [decl] argument is the
    shared resolution (never a name scan, so a WS homonym of a
    binder or SELECT name does not decide it). A MAP binder or
    SELECT name that also spells a duplicated data name still
    answers here: binders/SELECT names are scoping (the shared
    resolution binds them before WS), never CBL-77 ambiguity.

    - MAP iteration binders ([R_override] + [is_iteration_binder]):
      the key/value kind the lowering's iteration binds from the
      map's declared MAP-OF key/value types ([ctx.lane34_binder_stack]
      [B_map] entries, installed next to the binders by
      [Transform_perform.transform_perform_varying_map] mirroring
      its own [unwrap_op_for]): BYTESTRING -> Bytes, INTEGER ->
      Int, DATA -> Data; a binder the stack does not know (any
      other iteration form, or a shadowing [B_search]/[B_counter]
      install innermost — the lowering reads the index/counter,
      never the MAP TLet) stays [None] -> Unknown below. Fires
      only at [`Compare]: the CBL-74/75 checks keep lane 38's
      binder leniency at argument/arithmetic positions (their
      suites pin Unknown there and compile), while CBL-66/67 judge
      the proven kind at comparison positions.
    - SELECT-bound names ([R_select]): every non-UTXO-REFERENCE
      SELECT form binds a raw Data term
      ([bind_script_hash]/[bind_byte_string] wrap with PBData,
      [bind_selected_address] wraps with PConstrData,
      reference-input lookups bind the inline datum) -> Data — but
      only while the lowering reads the original binding: any
      procedure write to the name (any case), or any binder-form
      bind of the name anywhere in the program (round 11, Z1: a
      SELECT's scope is the whole program — one occurrence ends
      the fact), ends the fact ([None]). A SELECT name assigned
      TO UTXO-REFERENCE binds a TxOutRef Data term on every
      path -> [Utxo] (round 10, U2: lane 38's CBL-67 UTXO refusal
      judges it at Compare sites). Fires only at [`Compare], for
      the same CBL-74/75 leniency reason as MAP binders
      (FUNCTION-argument and arithmetic sites stay Unknown).
    - WS USAGE DATA items (scalar shape only): an UNWRITTEN item
      holds its initial value ([Transform_perf.scalar_default]:
      an integer/boolean VALUE binds an integer (lane 45 D2), anything
      else empty bytes) -> Int for an integer binding, else Bytes.
      A WRITTEN item (its storage
      key is in [ctx.lane37_written_keys]) gets the N1 write join
      ([ctx.lane34_data_kinds]): all Bytes writes -> Bytes, all Int
      -> Int, all Data -> Data (Data unreachable: no DATA binding is
      Data-wrapped; whether Int is reachable depends on the initial —
      an integer VALUE joins Int, anything else Bytes), mixed or
      unknown -> Unknown.
      A written key with no join entry (a non-DATA description
      sharing the key) falls through -> [None] -> Unknown below.
      Non-scalar shapes (OCCURS lists, groups, MAP-OF, OPTIONAL)
      bind list/group terms, not the native scalar -> [None].
    - WS USAGE BINARY items (lane 45 G1; scalar shape, no enclosing
      OCCURS, only): an UNWRITTEN item whose VALUE binds an integer
      holds that integer (lane 45 D2) -> Int. Written items and items
      binding bytes keep [None] -> Unknown below (their bytes lowering
      is correct, and a written binding may no longer be the VALUE).
    - A LINKAGE USAGE DATA item stays [None] -> Unknown: the
      comparison lowering unwraps it by the other operand's kind
      ([maybe_unwrap_int]/[maybe_unwrap_bs]), so its term type is
      context-dependent — a datum of the right kind runs.

    Every fact above holds only where the lowering reads the
    binder's original binding: a write to the name (any write form
    the shared walk records, spelling compared case-insensitively),
    shadowing by another binder ([B_search]/[B_counter] innermost on
    the stack, a SELECT of the same name via resolution), or a
    binder-form bind of the name anywhere in the program (round 11,
    Z1: a SEARCH VARYING index, a MATCHING arm bind, a nested
    VARYING ... IN install or a counter — including inside
    performed paragraphs, which the lowering pastes at the PERFORM
    site — makes the fact Unknown at every read everywhere) ends
    it. A MAP binder name bound by exactly one binder occurrence
    and never written keeps its MAP-OF kind (the "front end proves
    these" common case) at reads inside the loop body; statements
    after the loop's END-PERFORM lower with the outer binder scope
    (round 12, F1: the rest sits in the empty-list exit outside the
    per-iteration TLets), so a WS homonym there classifies by the WS
    item, exactly as the lowering reads it. A SELECT name never
    written and never binder-bound keeps its Data/Utxo kind.
    A SEARCH index ([B_search] innermost, live) binds the unrolled
    integer literals -> Int.

    Returns [None] for everything else (the existing rules below
    answer, ending in Unknown). *)
let lane34_binder_kind ~site ctx op decl =
  (* True iff a procedure write to [id] — spelled any case — ends
     the binder/SELECT fact: the lowering reads the write's
     binding, not the original. Case-insensitive ([same_ident],
     like SELECT resolution) since round 11 (Z1): the lowering's
     own assoc is exact, so this over-voids — sound (Unknown never
     refuses). *)
  let voided id =
    List.exists (fun s -> same_ident s id) ctx.lane34_void_spellings
  in
  (* Lane 34 round 11 (Z1): the program-wide binder-form bind count
     for [id] (uppercase key over [ctx.lane34_rebind_counts]). The
     lowering may read a different occurrence's binding, not the
     original. A re-bound or written UTXO-REFERENCE SELECT name
     stays Unknown too (Z1 applies before the U2 proof below). *)
  let rebind_count id =
    Option.value ~default:0
      (List.assoc_opt (String.uppercase_ascii id) ctx.lane34_rebind_counts)
  in
  (* A binder name keeps its fact iff bound by exactly one binder
     occurrence (its own install) and never written; a SELECT name
     keeps its fact iff never binder-bound and never written. *)
  let live_binder id = not (voided id) && rebind_count id <= 1 in
  let live_select id = not (voided id) && rebind_count id = 0 in
  match op, decl with
  | (OpIdentifier id | OpQualified (id, _) | OpQualifiedMulti (id, _)),
    D_bare (R_override _)
    when site = `Compare && is_iteration_binder ctx id
         && live_binder id -> (
      match List.assoc_opt id ctx.lane34_binder_stack with
      | Some (B_map MapBytestring) -> Some `Bytes
      | Some (B_map MapInteger) -> Some `Int
      | Some (B_map MapData) -> Some `Data
      | Some B_search -> Some `Int
      | Some B_counter | None -> None)
  | (OpIdentifier id | OpQualified (id, _) | OpQualifiedMulti (id, _)),
    D_bare (R_select _)
    when site = `Compare && live_select id ->
      (* Lane 34 round 10 (U2): a SELECT name assigned TO
         UTXO-REFERENCE binds a TxOutRef Data term on every path, so
         it proves [Utxo] at Compare sites (lane 38's CBL-67 UTXO
         refusal judges it); every other SELECT form still binds raw
         Data. Other sites ([`Arith], [`Other] — FUNCTION arguments,
         DISPLAY, GOBACK) stay Unknown: lane 38 leniency.
         Case-insensitive since round 11 (Z1, review R5 N1), like
         SELECT resolution itself. *)
      if List.exists (same_ident id) ctx.select_utxo_names then Some `Utxo
      else Some `Data
  | (OpIdentifier _ | OpQualified _ | OpQualifiedMulti _),
    (D_bare (R_ws chain) | D_ws_qual chain) -> (
      match ws_chain_last chain with
      | Some d
        when (not (has_data_children d))
             && d.occurs = None && (not d.occurs_dynamic)
             && d.map_of = None && (not d.optional_item)
             && d.usage = Some Data -> (
          let key = lane37_key_of_desc ctx None d in
          if List.mem key ctx.lane37_written_keys then
            (* The join entry answers; a join-Unknown (or a key the
               join does not cover) falls through to the Unknown
               legs below — the same answer, keeping this helper's
               historically open kind shape. *)
            (match List.assoc_opt key ctx.lane34_data_kinds with
            | Some `Bytes -> Some `Bytes
            | Some `Int -> Some `Int
            | Some `Data -> Some `Data
            | Some `Unknown | None -> None)
          else if ws_desc_binds_integer d then
            (* Lane 45 G1: an unwritten DATA item whose VALUE binds an
               integer (D2 honors it instead of dropping it) holds an
               integer, not empty bytes — byte-context checks (CBL-67
               comparisons, CBL-74 FUNCTION arguments, the STRING shape
               and delimiter rules through the shared kind) judge it
               as one. Any other VALUE still binds bytes. *)
            Some `Int
          else Some `Bytes)
      | Some d
        when (not (has_data_children d))
             && d.occurs = None && (not d.occurs_dynamic)
             && d.map_of = None && (not d.optional_item)
             && d.usage = Some Binary
             && nearest_occurs_desc chain = None
             && ws_desc_binds_integer d -> (
          (* Lane 45 G1: an unwritten scalar BINARY item whose VALUE
             binds an integer holds an integer (D2 honors the VALUE
             instead of dropping it), so the shared kind answers [Int]
             and the byte-context checks refuse or digitize it instead
             of compiling a fault. Lane 45 R3: a written item keeps the
             integer classification when every write stores an integer
             (the DATA/BINARY write join, whose native initial honors
             the VALUE) — later character-role uses refuse located
             (R1/R2/R4) and integer uses keep working; any other write
             mix stays [Unknown], like any other unproven storage.
             Items binding bytes keep today's [Unknown] leniency (their
             bytes lowering is correct). *)
          let key = lane37_key_of_desc ctx None d in
          if List.mem key ctx.lane37_written_keys then
            match List.assoc_opt key ctx.lane34_data_kinds with
            | Some `Int -> Some `Int
            | _ -> None
          else Some `Int)
      | _ -> None)
  | _ -> None

(** Lane 76 r4 (controller ruling, review r3 B1/B2/B3): the
    mark-based CBL-85 / DATA-table proof is REMOVED — no consult of
    the program-global [Utils.is_data_bound] table, no
    [lane34_plain_written_spellings], no [W_call] distinction, and no
    CALL-name proof ([lane76_data_call_names_of_stmts] and its write
    walk are deleted). See [lane76_reaching_repr] below for the r7
    decision, which subsumes the r6 declaration/binder classifier:
    the reaching representation comes from the lowering's own
    program-order record. *)

(** Lane 76 r7: the representation a MAP loop binder holds. The
    per-iteration TLets unwrap by the map's declared value kind
    (BYTESTRING with [PUnBData], INTEGER with [PUnIData], DATA
    binds raw) — the same live-binder fact the old classifier
    answered, so a voided or re-bound name stays unproven. The
    caller installs this at the loop's binder scope. *)
let lane76_map_binder_repr ctx id =
  match resolve_bare_decl ctx id with
  | (R_override _ as rd) when is_iteration_binder ctx id -> (
      match
        lane34_binder_kind ~site:`Compare ctx (OpIdentifier id)
          (D_bare rd)
      with
      | Some `Data -> Transform_context.Lane76_data
      | Some `Utxo -> Transform_context.Lane76_data
      | Some `Int -> Transform_context.Lane76_int
      | Some `Bytes -> Transform_context.Lane76_bytes
      | None -> Transform_context.Lane76_unknown)
  | _ -> Transform_context.Lane76_unknown

(** Lane 76 r7: the representation of an already-built stored
    term — what a [TLet] binds: a value literal classifies
    directly; a variable answers the program-order record (a fresh
    compiler temporary proves nothing); anything else (primop
    chains, applications, conditionals) is unproven. Callers that
    build a wrapping primop around the term record the wrap's kind
    themselves. *)
let lane76_repr_of_term ctx term =
  let rec strip = function
    | Cps_ast.TLocated (_, t) -> strip t
    | t -> t
  in
  match strip term with
  | Cps_ast.TValue (Cps_ast.VInt _) -> Transform_context.Lane76_int
  | Cps_ast.TValue (Cps_ast.VInteger _) -> Transform_context.Lane76_int
  | Cps_ast.TValue (Cps_ast.VByteString _) ->
      Transform_context.Lane76_bytes
  | Cps_ast.TVar v -> Transform_context.lane76_lookup_repr ctx v
  | _ -> Transform_context.Lane76_unknown

(** Lane 76 r7: the representation of a WORKING-STORAGE preamble
    initial-value term — the exact mirror of
    [Transform_perf.scalar_default], taken from the term it built
    (no parallel model, no drift: whatever that function binds for
    a VALUE, this classifies the same). OCCURS list builds and
    every other non-scalar shape answer [Lane76_unknown]. *)
let lane76_repr_of_init_term term =
  let rec strip = function
    | Cps_ast.TLocated (_, t) -> strip t
    | t -> t
  in
  match strip term with
  | Cps_ast.TValue (Cps_ast.VInt _) -> Transform_context.Lane76_int
  | Cps_ast.TValue (Cps_ast.VInteger _) -> Transform_context.Lane76_int
  | Cps_ast.TValue (Cps_ast.VByteString _) ->
      Transform_context.Lane76_bytes
  | _ -> Transform_context.Lane76_unknown

(** Lane 76 r7: the REACHING representation of a MOVE source
    operand — the representation of the value that actually reaches
    the MOVE. A bare/qualified name answers the lowering's own
    program-order record ([Transform_context.lane76_lookup_repr]):
    VALUE initialisation, MOVE/COMPUTE/STRING/SET writes, CALL
    RETURNING invalidation, loop counter/accumulator installs,
    MAP/SELECT/MATCHING binder installs and the branch/loop/
    paragraph joins maintain it next to the binding, so a
    declaration's or binder's initial role never answers for a
    rebound name (reviews r6 B1/B2). Anything the record does not
    prove answers [Lane76_unknown] (main's decision byte-for-byte),
    except read-only bindings no write can change: LINKAGE DATA
    leaves, SCRIPT-PARAMETERS binders and un-dropped
    CURRENT-SPENDING-UTXO are raw Data; REDEFINES recurses to its
    base (whole window) or is a native integer (partial window:
    the numeric extraction builds it). Group, table ([occurs]),
    MAP-OF and OPTIONAL declarations answer [Lane76_unknown]:
    they never reach the scalar consumers (CBL-62 refuses bare
    table sources first; group paths decide elsewhere). Operand
    shapes classify directly: literals are native bytestrings,
    integers native integers, array reads raw Data (the lowering's
    array read is a Data term, review r6 N1), FUNCTION results
    through the result-kind table. *)
let lane76_reaching_repr ctx op =
  let scalar_data_leaf (d : data_description) =
    d.usage = Some Data && not (has_data_children d)
    && d.occurs = None && (not d.occurs_dynamic)
    && d.map_of = None && (not d.optional_item)
  in
  let of_linkage_leaf = function
    | Some d when scalar_data_leaf d -> Transform_context.Lane76_data
    | _ -> Transform_context.Lane76_unknown
  in
  let of_binder_fact id decl =
    match lane34_binder_kind ~site:`Compare ctx (OpIdentifier id) decl with
    | Some `Data -> Transform_context.Lane76_data
    | Some `Utxo -> Transform_context.Lane76_data
    | Some `Int -> Transform_context.Lane76_int
    | Some `Bytes -> Transform_context.Lane76_bytes
    | None -> Transform_context.Lane76_unknown
  in
  let rec bare_repr id =
    (* Lane 76 r8 (rule 4): a REDEFINES alias never consults the
       cell. The alias's own initializer (recorded at the preamble)
       describes dead storage the read does not extract — the read
       resolves to the base or to the numeric extraction — so any
       cell entry under an alias spelling is stale by construction
       (review r7 B5). Reads are Unknown unless the read's
       extracted term is proven: the whole window equals the base
       (answered by the base's own fact) and the partial window is
       the numeric extraction (a native integer). *)
    match resolve_bare_decl ctx id with
    | R_redefines info ->
        if redefines_window_is_whole info then
          bare_repr info.Redefines_types.base_field
        else Transform_context.Lane76_int
    | _ -> (
        (* Lane 80 r2 (review r1 B1): consult the cell under the
           exact binding this read resolves to — the name
           [lookup_var] returns, i.e. the variable the emitted term
           references — never a normalised spelling. A write
           through another spelling binds a different variable, so
           its fact must not answer here; the miss falls to
           [Lane76_unknown] (main's decision byte-for-byte). Lane
           80 r3 (review r2 B1): the SELECT arms below additionally
           require the resolved binding to BE the SELECT binder's
           binding (exact emitted name); otherwise the cell (or
           Unknown here) answers. *)
        let resolved = Transform_context.lookup_var ctx id in
        match Transform_context.lane76_lookup_repr ctx resolved with
        | Transform_context.Lane76_unknown -> (
            (* Nothing proves the reaching write: only read-only
               bindings answer. A SELECT name keeps its live binder
               fact (program-wide scope) — but only when the read
               actually binds the SELECT TLet (exact name); a
               differently cased read binds another variable and
               stays Unknown. *)
            match resolve_bare_decl ctx id with
            | R_select _ as rd when select_binds_exact ctx resolved ->
                of_binder_fact id (D_bare rd)
            | R_select _ -> Transform_context.Lane76_unknown
            | R_script_param _ -> Transform_context.Lane76_data
            | R_linkage _ as rd ->
                of_linkage_leaf
                  (lane37_linkage_leaf_of_decl ctx (OpIdentifier id)
                     (D_bare rd))
            | R_unknown -> (
                match ctx.script_purpose with
                | Named Spending when id = "CURRENT-SPENDING-UTXO" ->
                    let dropped =
                      List.exists
                        (fun d ->
                          String.uppercase_ascii d
                          = String.uppercase_ascii id)
                        ctx.lane38_builtin_dropped
                    in
                    if dropped then Transform_context.Lane76_unknown
                    else Transform_context.Lane76_data
                | _ -> Transform_context.Lane76_unknown)
            | _ -> Transform_context.Lane76_unknown)
        | r -> (
            (* Lane 80: a SELECT-bound scalar never consults the
               cell — when the read actually binds the SELECT
               scalar (exact emitted name, lane 80 r3 review r2
               B1). The environment-installed SELECT binding
               shadows any VALUE initialiser (and any other cell
               entry recorded under the spelling) at every
               procedure read — the read binds the SELECT scalar,
               not the WORKING-STORAGE storage — so a VALUE-init
               cell (e.g. Int from VALUE 7) is stale by
               construction, exactly like a REDEFINES alias cell
               above. The live binder fact answers (Data, or Data
               for a UTXO-REFERENCE TxOutRef term); a
               written/re-bound SELECT name falls to Unknown, i.e.
               main's behaviour byte-for-byte. A differently cased
               read binds another variable (the WORKING-STORAGE
               TLet), so the cell fact for the resolved binding
               answers. *)
            match resolve_bare_decl ctx id with
            | R_select _ as rd when select_binds_exact ctx resolved ->
                of_binder_fact id (D_bare rd)
            | R_select _ -> r
            | _ -> r))
  in
  match op with
  | Cabol_common.Ast.OpIdentifier id -> bare_repr id
  | Cabol_common.Ast.OpQualified (field, _)
  | Cabol_common.Ast.OpQualifiedMulti (field, _) -> (
      match resolve_operand_decl ctx op with
      | D_linkage_qual result ->
          of_linkage_leaf
            (lane37_linkage_leaf_of_decl ctx op
               (D_linkage_qual result))
      | D_ws_qual chain -> (
          (* The read binds the top's qualified binding (see the
             D_ws_qual arm of the qualified read): the preamble
             installed its init representation under that internal
             name, and qualified destinations are unimplemented so
             no write can change it. *)
          match chain with
          | top :: _ -> (
              match List.rev chain with
              | last :: _ ->
                  Transform_context.lane76_lookup_repr ctx
                    (Transform_perf.qualified_field_name top.name
                       last.name)
              | [] -> Transform_context.Lane76_unknown)
          | [] -> Transform_context.Lane76_unknown)
      | D_bare _ -> bare_repr field
      | D_fault_field_not_found _ | D_fault_unresolved _ ->
          Transform_context.Lane76_unknown)
  | Cabol_common.Ast.OpArrayAccess _
  | Cabol_common.Ast.OpQualifiedArray _ ->
      Transform_context.Lane76_data
  | Cabol_common.Ast.OpLiteral _ -> Transform_context.Lane76_bytes
  | Cabol_common.Ast.OpInteger _ -> Transform_context.Lane76_int
  | Cabol_common.Ast.OpDecimal _ -> Transform_context.Lane76_int
  | Cabol_common.Ast.OpBool _ -> Transform_context.Lane76_unknown
  | Cabol_common.Ast.OpFunctionCall (fname, _) -> (
      match
        Cabol_validation.Type_checker.function_result_kind
          (Cabol_validation.Type_checker.normalise_function_name fname)
      with
      | Cabol_validation.Type_checker.RData -> Transform_context.Lane76_data
      | Cabol_validation.Type_checker.RBytes ->
          Transform_context.Lane76_bytes
      | Cabol_validation.Type_checker.RInt -> Transform_context.Lane76_int
      | _ -> Transform_context.Lane76_unknown)

(** Lane 80: read-lift by the reaching representation. [Some `Raw]
    passes the read through unwrapped (the reaching value is already
    Data); [Some (`Wrap primop)] wraps the native reaching value with
    the constructor of its own kind ([iData] for a native integer,
    [bData] for a native bytestring); [None] keeps main's lift
    byte-for-byte (the reaching representation is unproven). Total:
    [lane76_reaching_repr] only consults raise-free classifiers, so
    this never refuses where main compiled. *)
let lane76_read_lift ctx op =
  match lane76_reaching_repr ctx op with
  | Transform_context.Lane76_data -> Some `Raw
  | Transform_context.Lane76_int -> Some (`Wrap PIData)
  | Transform_context.Lane76_bytes -> Some (`Wrap PBData)
  | Transform_context.Lane76_unknown -> None

(** Lane 45 R1/R2/R4: true iff [d] declares a scalar WS USAGE
    BINARY/DATA numeric item — the shape a CBL-79 character-role
    refusal reasons about. Groups, tables, MAP-OF and OPTIONAL items
    bind list/group terms, PIC-less items declare no digit width, and
    non-numeric pictures are not integers: none of those is a
    BINARY/DATA integer. Signed pictures count (the callers order
    CBL-69 first where both apply). *)
let ws_desc_is_binary_data_int (d : data_description) =
  (not (has_data_children d))
  && d.occurs = None && (not d.occurs_dynamic)
  && d.map_of = None && (not d.optional_item)
  && (match d.usage with Some Binary | Some Data -> true | _ -> false)
  && (match d.picture with Some pic -> cbl76_numeric_pic pic | None -> false)

let operand_runtime_kind ?(site : operand_read_site = `Other) ctx op =
  let kind =
    match op with
    | OpInteger _ | OpDecimal _ -> `Int
    | OpLiteral _ -> `Bytes
    | OpBool _ -> `Bool
    | OpFunctionCall (fname, _) ->
        if lane37_bool_function fname then `Bool else `Unknown
  | OpIdentifier _ | OpQualified _ | OpQualifiedMulti _ -> (
      let decl = resolve_operand_decl ctx op in
      let ws_desc_kind record_opt d = lane37_kind_of_ws_desc ctx record_opt d in
      (* B2: a chain with an OCCURS item-or-ancestor reads the
         owning table's list — [List] when the table storage proves
         it, [Unknown] otherwise (never [Int]/[Bytes]); a scalar
         chain answers its item's kind, as before. *)
      let chain_kind record_opt chain =
        match nearest_occurs_desc chain with
        | Some _ -> (
            match lane37_table_storage_kind ctx chain with
            | Some k -> k
            | None -> `Unknown)
        | None -> (
            match ws_chain_last chain with
            | Some last -> ws_desc_kind record_opt last
            | None -> `Unknown)
      in
      (* Lane 34 round 6/8: proven binder/SELECT/DATA kinds answer
         here, ahead of the Unknown legs below; the hook
         ([lane37_debug_emit] at the end) and every check agree by
         construction — all read this function. *)
      let lane34_proven = lane34_binder_kind ~site ctx op decl in
      match decl with
      | D_bare (R_ws chain) ->
          (* F1: lane 29's exemption case answers Unknown. *)
          if lane37_exempt_occurs_read ctx op decl then `Unknown
          else
            (match lane34_proven with
             | Some proven -> proven
             | None -> (
                 match operand_field_name op with
                 | Some name when is_pattern_bound ctx name -> (
                     (* Lane 40 P3: a pattern-bound read observes the arm
                        bind, converted by the first-match bind rule —
                        classify by the first-match declaration, never the
                        last-match chain. Unique names are unaffected
                        (first and last coincide). *)
                     match find_data_desc ctx name with
                     | Some d -> ws_desc_kind None d
                     | None -> chain_kind None chain)
                 | _ -> chain_kind None chain))
      | D_ws_qual chain ->
          (* F1: lane 29's exemption case answers Unknown. The proof
             key is the bare-style (immediate-parent) key, exactly as
             for D_bare R_ws — the write-side fixpoint records proofs
             under that key, so a qualified read of the same
             declaration looks up the same key at any depth.
             Singly-declared names keep the pre-round-3 resolution in
             [resolve_operand_decl] (D1), so this arm only sees
             multiply-declared names. *)
          if lane37_exempt_occurs_read ctx op decl then `Unknown
          else
            (match lane34_proven with
             | Some proven -> proven
             | None -> chain_kind None chain)
      | D_bare (R_redefines info) -> (
          (* J1: the hook judges the lowering's own alias record
             ([lowered_alias_synth_desc]), never a name scan — the
             same function the check reads, so they cannot disagree. *)
          match operand_field_name op with
          | None -> `Unknown
          | Some id ->
              lane37_alias_kind ctx
                (lowered_alias_synth_desc id info)
                info.Redefines_types.base_field)
      | D_bare (R_override _) -> (
          (* Lane 34 round 6/8/9: live binder facts (MAP key/value
             kind, SEARCH index Int) take the kind the lowering's
             read observes. *)
          match lane34_proven with
          | Some proven -> proven
          | None -> (
          match operand_field_name op with
          | None -> `Unknown
          | Some name -> (
              match override_holding_of ctx name with
              | H_ws_item chain ->
              (* F1: lane 29's exemption case answers Unknown. *)
              if lane37_exempt_occurs_read ctx op decl then `Unknown
              else chain_kind None chain
              | H_alias { alias; base_name; _ } ->
                  lane37_alias_kind ctx alias base_name
              | H_linkage_item _ -> (
                  (* A DATA cache proves its linkage datum; an
                     identity layer over a LINKAGE name threads the
                     same datum — otherwise the local proves
                     nothing. *)
                  match lane37_cached_linkage_base ctx name with
                  | Some base -> lane37_linkage_kind ctx base
                  | None -> lane37_linkage_kind ctx name)
              | H_other -> `Unknown)))
      | D_bare (R_linkage _) | D_linkage_qual _ -> (
          (* B4/F3: the kind comes from the declaration the read
             binds (the resolved linkage chain). When the chain no
             longer walks the lowering raises its own diagnostic, so
             the kind is Unknown (MAIN behavior) — never a bare-name
             scan. *)
          match lane37_linkage_leaf_of_decl ctx op decl with
          | Some d -> lane37_linkage_desc_kind d
          | None -> `Unknown)
      | D_bare (R_script_param _ | R_select _) -> (
          (* Lane 34 round 6/8: SELECT-bound names read raw Data terms. *)
          match lane34_proven with
          | Some proven -> proven
          | None -> `Unknown)
      | D_bare R_unknown -> (
          (* N3 (lane 36 R8, the one-classifier rule): CURRENT-POLICY-ID
             and the minting payload symbols answer Bytes exactly where
             the lowering reads that built-in binding — a bare name the
             shared resolution leaves unbound (no WS/LINKAGE/alias/binder
             homonym: any of those resolves a different declaration
             above and takes that binding's answer) under the Minting
             purpose (any other purpose resolves differently — the
             purpose gate — or Unknown). X2 (lane 38 R4, blocker 2):
             a built-in name that any statement writes gets the written
             kind only where X1 would keep it, else Unknown
             ([lane38_builtin_dropped], computed in
             [collect_lane37_storage_kinds] from the same writes the
             WS fixpoint uses) — except at [Compare]/[Arith] read
             sites, which ignore the write and see the built-in
             binding (Bytes), exactly what the lowering's own
             comparison/arithmetic read sees (R2). The check
             ([operand_check_info] below, now without its own rows)
             and the hook agree by construction: both read this
             function with the read site. *)
          let builtin_dropped id =
            List.exists
              (fun d -> String.uppercase_ascii d = String.uppercase_ascii id)
              ctx.lane38_builtin_dropped
          in
          match op with
          | OpIdentifier id
            when (match ctx.script_purpose with
                  | Named Minting -> true
                  | _ -> false)
                 && (id = "CURRENT-POLICY-ID"
                    || is_minting_payload_symbol ctx id) -> (
              match builtin_dropped id with
              | false -> `Bytes
              | true -> (
                  match site with
                  | `Compare | `Arith -> `Bytes
                  | `Other -> `Unknown))
          | OpIdentifier id
            when (match ctx.script_purpose with
                  | Named Spending -> true
                  | _ -> false)
                 && id = "CURRENT-SPENDING-UTXO" ->
              (* Lane 38 (the N3 pattern for the Spending purpose):
                 CURRENT-SPENDING-UTXO answers Utxo exactly where the
                 lowering reads that built-in binding — a bare name the
                 shared resolution leaves unbound (no WS/LINKAGE/alias/
                 binder homonym: any of those resolves a different
                 declaration above and takes that binding's answer)
                 under the Spending purpose (the V3 preamble binds it
                 from the Spending ScriptInfo; any other purpose hits
                 the purpose gate during lowering, or Unknown here).
                 X2: any targeting write drops (no source proves Utxo).
                 The hook and the lane-38 check agree by construction:
                 both read this function. SELECT UTXO-REFERENCE names
                 resolve R_select and stay Unknown. *)
              if builtin_dropped id then `Unknown else `Utxo
          | _ -> `Unknown)
      | D_fault_field_not_found _ | D_fault_unresolved _ ->
          `Unknown)
  | OpArrayAccess (arr, _) -> lane37_element_kind ctx op arr
  | OpQualifiedArray (field, _, _) -> lane37_element_kind ctx op field
  in
  lane37_debug_emit op kind;
  kind

(** Lane 45 R4: [Some (name, usage, pic)] iff [op] reads a scalar WS
    USAGE BINARY/DATA numeric item whose INITIAL binding is an
    integer (an integer/boolean VALUE, which D2 honors). Used only
    for INSPECT targets (TALLYING and REPLACING): both positions
    read the entry binding as bytes, and the fixpoint records the
    target as a write — so the declaration decides. A byte initial
    (no VALUE, or a bytes VALUE) keeps today's path. *)
let binary_data_int_decl_operand ctx op =
  match op with
  | OpIdentifier _ | OpQualified _ | OpQualifiedMulti _ ->
      let decl = resolve_operand_decl ctx op in
      (match lowered_desc_of_decl ctx op decl with
      | Some d when ws_desc_is_binary_data_int d && ws_desc_binds_integer d
        ->
          let name =
            match op with
            | OpIdentifier id -> id
            | OpQualified (field, record) -> field ^ " OF " ^ record
            | OpQualifiedMulti (field, records) ->
                field ^ " OF " ^ String.concat " OF " records
            | _ -> ""
          in
          let usage =
            match d.usage with Some Binary -> "BINARY" | _ -> "DATA"
          in
          (match d.picture with
          | Some pic -> Some (name, usage, pic)
          | None -> None)
      | _ -> None)
  | _ -> None

(** Lane 45 R1/R2/R4: [Some (name, usage, pic)] iff [op] reads a
    scalar WS USAGE BINARY/DATA numeric item that holds an integer
    (proven [Int] kind): such an item is an integer wherever the
    language needs character data, so STRING sources (R1), LENGTH OF
    (R2) and INSPECT byte operands (R4) refuse it with CBL-79. [name]
    is the authored spelling, [usage] ["BINARY"] or ["DATA"], [pic]
    the declared picture. Anything else (linkage, aliases over byte
    storage, unproven or byte bindings, non-identifier forms) is
    [None]: today's path. *)
let binary_data_int_operand ctx op =
  match op with
  | OpIdentifier _ | OpQualified _ | OpQualifiedMulti _ ->
      let decl = resolve_operand_decl ctx op in
      (match lowered_desc_of_decl ctx op decl with
      | Some d
        when ws_desc_is_binary_data_int d
             && operand_runtime_kind ctx op = `Int ->
          let name =
            match op with
            | OpIdentifier id -> id
            | OpQualified (field, record) -> field ^ " OF " ^ record
            | OpQualifiedMulti (field, records) ->
                field ^ " OF " ^ String.concat " OF " records
            | _ -> ""
          in
          let usage =
            match d.usage with Some Binary -> "BINARY" | _ -> "DATA"
          in
          (match d.picture with
          | Some pic -> Some (name, usage, pic)
          | None -> None)
      | _ -> None)
  | _ -> None

(** CBL-66/67 (user decision 2026-10-27; lane 36 R4) and the
    condition-name lowering's comparison kind: the ONE run-time-kind
    decision point for every CBL-66 and CBL-67 refusal check. Every
    check below goes through [operand_check_kind] (kind decisions)
    or [operand_check_info] (kind plus the display PIC); no check
    path reads a PIC or declaration except through the shared
    [resolve_operand_decl]. CBL-68 is NOT kind-gated (round 5,
    controller decision fecheck-r5 C1): [check_move_literal_width]
    measures the declared width of the destination lane 37's shared
    resolution finds, whatever the classifier answers. The
    comparison dispatch ([is_bytestring_expr]) is deliberately NOT a
    check: it stays base's picture-based predicate so silent checks
    lower exactly as at base.

    Round 4 (controller decision, fecheck-r4 2): named operands take
    their kind from lane 37's shared run-time classifier
    ([operand_runtime_kind] — [`Int] is [KInt], [`Bytes] is [KBytes],
    [`Bool] is [KBool], [`List] is [KList], [`Utxo] is [KUtxo] (lane
    38), [`Unknown] is [KUnknown]);
    the display PIC comes from the declaration lane 37's shared
    resolution ([resolve_operand_decl]) finds for that operand, via
    [lowered_desc_of_decl] (round 6: the lowering's own record, never
    the main-side first-match scan) — so [N OF G2] reports G2's N.
    No separate PIC read, no second resolver. Literals, Booleans and
    FUNCTION result kinds keep the R3 legs below; CURRENT-POLICY-ID
    and the minting payload symbols take the shared classifier's
    answer (round 8, N3: the classifier's own builtin leg — the
    separate rows are deleted, so the hook and the check agree);
    CURRENT-SPENDING-UTXO takes the classifier's Utxo answer the
    same way (lane 38). Lane 36's CBL-66/67 stay silent on [KUtxo]
    (the CBL-67 pair match and the CBL-66 KBool/KUnknown arms never
    see it: the txoutref pre-leg still answers [KUnknown] first).
    Anything unproven ([KUnknown]) stays lenient, exactly like
    the CBL-58 UNKNOWN rule, so the checks below only fire on
    definite mismatches. This block lives next to lane 37's
    classifier (which it calls); [lift_operand_to_data] below calls
    the dispatch. *)
type operand_check_kind =
  | KBytes
  | KInt
  | KBool
  | KList
  | KUtxo
  | KData
  | KG1
  | KG2
  | KMlResult
  | KUnknown

(** The kind plus the declaration PIC that classified it ([None] when
    no declaration was read: literals, FUNCTION results, Booleans,
    txoutrefs, unknown names). The display PIC lets CBL-67 name the
    declaration ("numeric WS-N (PIC 9)"). (Round 5: CBL-68 no longer
    reads this — [check_move_literal_width] measures the declared
    width straight from the shared resolution.) Since R4
    that PIC is the picture of the declaration lane 37's shared
    resolution finds (so a qualified destination measures its own
    declaration); round 6 reads it through [lowered_desc_of_decl] (the
    lowering's own record: an alias reports its own picture, a
    non-WS local or SELECT reports no declaration); array elements
    resolve to no WS declaration and stay unchecked, like
    [KUnknown]. *)
type operand_check_info = { kind : operand_check_kind; pic : string option }

let operand_check_info ?(site : operand_read_site = `Other) ctx op
    : operand_check_info =
  (* Named operands (identifier, qualified, array): the kind is lane
     37's shared answer for the operand at the given read site; the
     PIC is the picture of the declaration the shared resolution
     finds ([None] when it finds no WS declaration: linkage,
     script-parameter, SELECT, fault and undeclared reads). *)
  let named op =
    let kind =
      match operand_runtime_kind ~site ctx op with
      | `Int -> KInt
      | `Bytes -> KBytes
      | `Bool -> KBool
      | `List -> KList
      (* Lane 34 round 6/8: raw-Data terms refuse mismatched
         comparisons in CBL-67; Data = Data keeps compiling. *)
      | `Data -> KData
      | `Utxo -> KUtxo
      | `Unknown -> KUnknown
    in
    let pic =
      match lowered_desc_of_decl ctx op (resolve_operand_decl ctx op) with
      | Some d -> d.picture
      | None -> None
    in
    { kind; pic }
  in
  match op with
  | OpLiteral _ -> { kind = KBytes; pic = None }
  | OpInteger _ -> { kind = KInt; pic = None }
  | OpDecimal _ -> { kind = KInt; pic = None }
  | OpBool _ -> { kind = KBool; pic = None }
  (* N3 (round 8): no separate CURRENT-POLICY-ID / minting-payload
     rows — named operands (identifiers included) take the shared
     classifier's answer through [named] below, so the hook
     ([operand_runtime_kind]) and the check cannot disagree. *)
  | OpIdentifier _ | OpQualified _ | OpQualifiedMulti _
  | OpArrayAccess _ | OpQualifiedArray _ ->
      named op
  | OpFunctionCall (fname, _) -> (
      let kind =
        match
          Cabol_validation.Type_checker.function_result_kind
            (Cabol_validation.Type_checker.normalise_function_name fname)
        with
        | Cabol_validation.Type_checker.RBool -> KBool
        | Cabol_validation.Type_checker.RInt -> KInt
        | Cabol_validation.Type_checker.RBytes -> KBytes
        | Cabol_validation.Type_checker.RData -> KData
        | Cabol_validation.Type_checker.RG1 -> KG1
        | Cabol_validation.Type_checker.RG2 -> KG2
        | Cabol_validation.Type_checker.RMlResult -> KMlResult
        | Cabol_validation.Type_checker.RUnknown -> KUnknown
      in
      { kind; pic = None })

(** The kind leg of [operand_check_info]: every CBL-66/67
    refusal decision calls this (CBL-68 is kind-independent since
    round 5); nothing else on those check paths reads a PIC. *)
let operand_check_kind ctx op = (operand_check_info ctx op).kind

let classify_condition_operand_info ?(site : operand_read_site = `Other)
    ctx expr =
  if is_txoutref_data_expr ctx expr then { kind = KUnknown; pic = None }
  else
    match expr.node with
    | AEOperand op -> operand_check_info ~site ctx op
    | AEBinary _ -> { kind = KInt; pic = None }
    | AELengthOf _ -> { kind = KInt; pic = None }

let classify_condition_operand ?(site : operand_read_site = `Other) ctx expr =
  (classify_condition_operand_info ~site ctx expr).kind

(** True iff [expr] resolves to a CABOL alphanumeric (PIC X / VByteString
    literal). Used by [transform_condition] to dispatch [Equal] /
    [LessThan] onto the bytestring relops instead of the integer ones,
    and by the Data-lifting paths ([lift_operand_to_data],
    [transform_validate.ml], [transform.ml]).

    Lane 36 R4: this is the comparison-kind dispatch the CBL-67
    check guards, but it is base lowering behavior, not a check: it
    stays the picture-based predicate from base (and lane 37), so an
    unrefused comparison lowers exactly as before — in particular an
    unproven read of a PIC X/A declaration still dispatches to the
    bytestring relops (the seam would answer [KUnknown] there, which
    must mean base behavior, not the integer relops).

    Lane 34 round 9 (N3): the CondCompare arm consults this only
    when the seam proves neither side (see the [proven_eq] dispatch
    there) — both sides proven equal takes the proven builtin
    instead, so a proven kind never lowers through the wrong
    builtin. *)
let is_bytestring_expr ctx expr =
  let pic_is_alphanumeric pic =
    String.contains pic 'X' || String.contains pic 'A'
  in
  match expr.node with
  | AEOperand (OpLiteral _) -> true
  | AEOperand (OpIdentifier "CURRENT-POLICY-ID") -> true
  | AEOperand (OpIdentifier id) ->
      is_minting_payload_symbol ctx id
      ||
      (match cbl77_dispatch_pic ctx (OpIdentifier id) with
       | Some pic -> pic_is_alphanumeric pic
       | None -> false)
  | AEOperand (OpQualified _ as op) ->
      (match cbl77_dispatch_pic ctx op with
       | Some pic -> pic_is_alphanumeric pic
       | None -> false)
  | AEOperand (OpQualifiedMulti _ as op) ->
      (match cbl77_dispatch_pic ctx op with
       | Some pic -> pic_is_alphanumeric pic
       | None -> false)
  | AEOperand (OpArrayAccess _ as op) ->
      (* Indexing an OCCURS array yields an element of the array's
         declared element kind: the shared scope-sensitive rule
         ([array_elem_unwrap_primop] — USAGE first inside the
         checked datum path, legacy PIC rule outside), so a
         BYTE-STRING element without an X/A PIC still compares as
         bytes where the gate checks it. The bare array name carries
         the whole-table candidacy, so a single-declaration array
         answers its own declaration. *)
      (match array_elem_unwrap_primop ctx op with
       | Some PUnBData -> true
       | _ -> false)
  | AEOperand (OpQualifiedArray _ as op) ->
      (* CBL-77/A3: a qualified array dispatches by the qualified
         declaration — never the first-match scan — through the same
         shared element rule as the bare form. *)
      (match array_elem_unwrap_primop ctx op with
       | Some PUnBData -> true
       | _ -> false)
  | _ -> false

(** CBL-67 (user decision 2026-10-27; lane 36 R4): comparing
    alphanumeric with numeric is a compile error on the Cardano
    target. Both sides must classify definite numeric vs alphanumeric
    ([KBytes] vs [KInt]) and disagree; [KUnknown] stays lenient, and
    so does every other proven kind ([KBool], [KList], FUNCTION
    result kinds) — a table is never refused as Int/Bytes. (Lane 34
    round 6/8: a proven Data operand ([KData]) refuses against a
    proven numeric or alphanumeric the same way; Data = Data keeps
    compiling. The diagnostic is located at the Data side of a Data
    pair.) The diagnostic is located at the alphanumeric side when it
    is on the left, else at the right operand. No-op when CBL-57 is
    inactive (non-Cardano target). *)
let describe_cbl67_operand op info =
  (* Lane 34 round 6/8: a Data operand names its Data item (no PIC:
     Data has no picture semantics), or the Data FUNCTION result. *)
  if info.kind = KData then
    match op with
    | OpIdentifier id -> "Data item " ^ id
    | OpQualified (field, _) | OpQualifiedMulti (field, _) ->
        "Data item " ^ field
    | OpArrayAccess (arr, _) | OpQualifiedArray (arr, _, _) ->
        "Data item " ^ arr
    | OpFunctionCall (fname, args) ->
        Printf.sprintf "Data result of FUNCTION %s(%s)" fname
          (String.concat ", "
             (List.map Cabol_common.Ast_pp.show_operand args))
    | OpLiteral s -> Printf.sprintf "Data literal \"%s\"" s
    | OpInteger n -> Printf.sprintf "Data literal %d" n
    | OpDecimal (v, s) ->
        Printf.sprintf "Data decimal literal %s"
          (Cabol_common.Ast_pp.decimal_literal_text v s)
    | OpBool b ->
        Printf.sprintf "Data Boolean literal %s" (if b then "TRUE" else "FALSE")
  else
  let num_or_alpha =
    match info.kind with KBytes -> "alphanumeric" | _ -> "numeric"
  in
  (* The display PIC comes from the seam ([operand_check_info]) — the
     picture of the declaration the shared resolution found, not a
     fresh declaration read: this is a use of the one classification,
     not a second one. *)
  let named name =
    match info.pic with
    | Some pic -> Printf.sprintf "%s %s (PIC %s)" num_or_alpha name pic
    | None ->
        (* Lane 34 round 9 (N1/N4): a proven kind with no picture
           (a binder, a SEARCH index, a PIC-less item) still names
           the proven kind, so the operand description matches the
           kind the check decided on. *)
        Printf.sprintf "%s (%s)" name num_or_alpha
  in
  match op with
  | OpIdentifier id -> named id
  | OpQualified (field, _) -> named field
  | OpQualifiedMulti (field, _) -> named field
  | OpArrayAccess (arr, _) -> named arr
  | OpQualifiedArray (arr, _, _) -> named arr
  | OpLiteral s -> Printf.sprintf "alphanumeric literal \"%s\"" s
  | OpInteger n -> Printf.sprintf "numeric literal %d" n
  | OpDecimal (v, s) ->
      Printf.sprintf "decimal literal %s"
        (Cabol_common.Ast_pp.decimal_literal_text v s)
  | OpFunctionCall (fname, args) ->
      Printf.sprintf "%s result of FUNCTION %s(%s)" num_or_alpha fname
        (String.concat ", "
           (List.map Cabol_common.Ast_pp.show_operand args))
  | OpBool b -> Printf.sprintf "Boolean literal %s" (if b then "TRUE" else "FALSE")

let describe_cbl67_side expr info =
  match expr.node with
  | AEOperand op -> describe_cbl67_operand op info
  | _ -> (
      match info.kind with
      | KBytes -> "an alphanumeric expression"
      | _ -> "an integer expression")

let cbl67_hint left li right ri =
  (* Lane 34 round 6/8: a Data operand compares with neither a proven
     numeric nor a proven alphanumeric; EQ-DATA compares Data. *)
  if li = KData || ri = KData then
    "hint: compare a PIC 9 or PIC X item, or use FUNCTION EQ-DATA"
  else
    let numeric_looking s = int_of_string_opt s <> None in
    match left.node, right.node with
    | (AEOperand (OpIdentifier _), AEOperand (OpLiteral s))
    | (AEOperand (OpLiteral s), AEOperand (OpIdentifier _))
      when numeric_looking s ->
        Printf.sprintf "hint: compare with %s, or use a PIC X item" s
    | _ -> "hint: compare two numerics or two alphanumerics"

(** Source location of a LENGTH OF operand: the operand's own span when
    it carries a file, else the enclosing statement start (or
    [dummy_loc] outside any statement). The ONE location helper for
    LENGTH OF (round 5, controller decision fecheck-r5 C2): lane 37's
    [lower_length_of] and the check-only CBL-71 pre-pass below both
    call this — never a second copy. *)
let length_operand_loc expr () =
  if expr.loc.filename <> "" then expr.loc
  else (match !Utils.current_stmt_loc with
    | Some l -> l
    | None -> dummy_loc)

(** Lane 36's check-only LENGTH OF target query for [AELengthOf id]
    (round 5, controller decision fecheck-r5 C2; round 6: the lowering
    arm now carries lane 37's F2 chain version inline): the linkage
    digit width ([Some w] fast path) and the WS description the length
    measures ([None] keeps today's lowering). Called only by the
    check-only CBL-71 pre-pass ([refuse_length_of_group]); it calls
    lane 37's shared functions ([resolve_operand_decl],
    [override_holding_of], [lane37_linkage_int_width],
    [ws_chain_length_table]) — never a second resolution. It agrees
    with the lowering arm case by case: R_ws and R_override/WS give
    the identical pair (lane 37's measured chain is [None] there, so
    the arm reads the same [ws_desc]); every linkage-carrying or
    Unknown shape is silent on both sides (the arm takes a linkage
    path or today's lowering, the pre-pass skips: width [Some], or
    [None] width with [None] description). The one formal gap (an
    OCCURS-carrying LINKAGE chain: the arm guards the width, the query
    does not) is unobservable — both sides refuse nothing there. *)
let lane37_length_of_target ctx id =
  let decl = resolve_operand_decl ctx (OpIdentifier id) in
  let linkage_width =
    match decl with
    | D_bare (R_linkage _) -> lane37_linkage_int_width ctx id
    | D_bare (R_override _) -> (
        match override_holding_of ctx id with
        | H_linkage_item _ -> lane37_linkage_int_width ctx id
        | H_ws_item _ | H_alias _ | H_other -> None)
    | _ -> None
  in
  let ws_desc =
    match decl with
    | D_bare (R_ws chain) -> ws_chain_length_table chain
    | D_bare (R_override _) -> (
        match override_holding_of ctx id with
        | H_ws_item chain -> ws_chain_length_table chain
        | H_linkage_item _ | H_alias _ | H_other -> None)
    | _ -> None
  in
  (linkage_width, ws_desc)

(** CBL-71 group refusal for a LENGTH OF operand: lane 37's shared
    group arm (round 5, controller decision fecheck-r5 C2), called by
    [lower_length_of] and by the check-only pre-pass
    ([refuse_length_of_group]) — without building any term (no fresh
    variables, so a pre-pass never renumbers later UPLC). *)
let refuse_group_length_of expr ws_desc =
  match ws_desc with
  | Some d when has_data_children d && d.occurs = None
       && (not d.occurs_dynamic) ->
      let member_names =
        List.filter_map
          (fun (entry : data_entry node) ->
            match entry.node with
            | DataDescription dd -> Some dd.name
            | ConditionName _ -> None)
          d.subordinates
      in
      let shown =
        let rec take n acc = function
          | [] -> List.rev acc
          | _ when n <= 0 -> List.rev acc
          | x :: xs -> take (n - 1) (x :: acc) xs
        in
        take 3 [] member_names
      in
      let hint =
        match shown with
        | [] -> "use LENGTH OF its members"
        | names ->
            let listed = "use LENGTH OF " ^ String.concat ", " names in
            if List.length member_names > List.length shown then
              listed ^ ", ..."
            else listed
      in
      Error.raise
        (Error.StringRule
           ( length_operand_loc expr (),
             "CBL-71",
             Printf.sprintf
               "LENGTH OF a group item is not defined in CABOL \
                (members are separate values); %s." hint))
  | _ -> ()

(** Lane 62 round 2 (controller decision perfbudget-r2 B1): a
    located CBL-81 refusal for [LENGTH OF] an unsubscripted OCCURS
    leaf. Such a read has no defined value on any compiler: the
    shared path faults on valid data (the raw-chain argument applies
    [unConstrData] to the whole table list) and the pasted path dies
    with the unlocated [[BE-CPS-WF] Free variable]. Every other bare
    element position already refuses with CBL-62; [LENGTH OF] is the
    one that escapes it, so the refusal lives here, at the
    [AELengthOf] site both paths lower through, located at the
    operand through [length_operand_loc].

    Fires only when the measured LINKAGE chain carries OCCURS strictly
    above the referenced item (the table itself — [LENGTH OF G] —
    keeps the element-count value, as do WORKING-STORAGE leaves,
    no-PIC leaves, reads the language resolves through VARYING/SEARCH
    binders, and multiply-bound names, which keep base behaviour).
    Cardano target only (same gate as CBL-62/CBL-79); Midnight keeps
    its own [AELengthOf] lowering untouched. *)
let refuse_bare_occurs_leaf_length_of ctx expr id linkage_chain =
  if ctx.cbl57_active && not (is_cbl62_exempt ctx id) then
    match linkage_chain with
    | Some chain -> (
        match List.rev chain with
        | leaf :: rest_rev -> (
            let leaf_has_occurs =
              match leaf.occurs with
              | Some (n, _) when n > 0 -> true
              | _ -> leaf.occurs_dynamic
            in
            (* Lane 65 (ITEM C, N4): when the refused name is itself a
               group, the hint names a subscripted PIC leaf under it
               (a bare [H(1)] would still be a group and hit CBL-71);
               leaves keep today's message. *)
            let rec first_pic_leaf subs =
              List.find_map
                (fun (entry : data_entry node) ->
                  match entry.node with
                  | DataDescription d -> (
                      match d.picture with
                      | Some _ when not (has_data_children d) -> Some d.name
                      | _ -> first_pic_leaf d.subordinates)
                  | ConditionName _ -> None)
                subs
            in
            let group_hint occ_name table_phrase =
              match first_pic_leaf leaf.subordinates with
              | Some leaf_name ->
                  Printf.sprintf
                    "%s is a group element of the table %s %s; use a \
                     subscripted PIC leaf, e.g. %s(1)"
                    id occ_name table_phrase leaf_name
              | None ->
                  Printf.sprintf
                    "%s is a group element of the table %s %s; \
                     subscript the table to a PIC leaf"
                    id occ_name table_phrase
            in
            let is_group = has_data_children leaf in
            if leaf_has_occurs then ()
            else
              match nearest_occurs_desc (List.rev rest_rev) with
              | None -> ()
              | Some occ -> (
                  let at = length_operand_loc expr () in
                  let occ_name = occ.name in
                  match occ.occurs with
                  | Some (n, _) when n > 0 ->
                      let message =
                        if is_group then
                          group_hint occ_name
                            (Printf.sprintf "(OCCURS %d TIMES)" n)
                        else
                          Printf.sprintf
                            "%s is an element of the table %s (OCCURS \
                             %d TIMES); use a subscript, e.g. %s(1)"
                            id occ_name n id
                      in
                      Error.raise
                        (Error.StringRule (at, "CBL-81", message))
                  | _ when occ.occurs_dynamic ->
                      let message =
                        if is_group then
                          Printf.sprintf
                            "%s is a group element of the variable-length \
                             table %s (OCCURS DYNAMIC); %s"
                            id occ_name
                            (match first_pic_leaf leaf.subordinates with
                            | Some leaf_name ->
                                Printf.sprintf
                                  "use a subscripted PIC leaf, e.g. %s(1)"
                                  leaf_name
                            | None -> "subscript the table to a PIC leaf")
                        else
                          Printf.sprintf
                            "%s is an element of the variable-length \
                             table %s (OCCURS DYNAMIC); use a subscript, \
                             e.g. %s(1)"
                            id occ_name id
                      in
                      Error.raise
                        (Error.StringRule (at, "CBL-81", message))
                  | _ -> ()))
        | [] -> ())
    | None -> ()

(** Speculative CBL-71 pre-check for a LENGTH OF name: lane 36's
    check-only target query ([lane37_length_of_target], built from the
    same lane-37 declarations and linkage fast path the lowering
    reads), ending in the shared group refusal
    ([refuse_group_length_of]) instead of the lowering — so it fires
    exactly when the lowering would. *)
let refuse_length_of_group ctx expr id =
  let linkage_width, ws_desc = lane37_length_of_target ctx id in
  (match linkage_width with
  | Some _ -> ()
  | None -> refuse_group_length_of expr ws_desc)

(** Speculative earlier-lane pre-check for a condition operand
    (controller decision fecheck-r4 6): CBL-62 (lane 29, via its own
    shared pre-pass helper [refuse_operand_element]) and CBL-71
    (via the check-only [lane37_length_of_target] query and the shared
    [refuse_group_length_of] arm) fire here — before CBL-66/67
    classify — so an operand they already refuse reports its own
    code. All three helpers are shared term-free queries over the
    same declarations the lowering reads, so silence here builds
    exactly the UPLC of before. *)
let rec refuse_earlier_lane_operand ctx expr =
  match expr.node with
  | AEOperand op -> refuse_operand_element ctx ~loc:expr.loc op
  | AEBinary (left, _, right) ->
      refuse_earlier_lane_operand ctx left;
      refuse_earlier_lane_operand ctx right
  | AELengthOf id -> refuse_length_of_group ctx expr id

let check_cbl67_comparison ctx ~op left right =
  if ctx.cbl57_active then (
    refuse_earlier_lane_operand ctx left;
    refuse_earlier_lane_operand ctx right;
    (* R2: the comparison read site. The lowering's own comparison
       read ignores statement writes to CURRENT-POLICY-ID / minting
       payloads (Bytes); the classifier answers that here, so the
       hook prints it and this check cannot disagree with it. *)
    let li = classify_condition_operand_info ~site:`Compare ctx left
    and ri = classify_condition_operand_info ~site:`Compare ctx right in
    match (li.kind, ri.kind) with
    | (KBytes, KInt) | (KInt, KBytes)
    (* Lane 34 round 6/8 (controller decision 2026-10-29): a Data
       operand compares with neither a proven numeric nor a proven
       alphanumeric; Data = Data keeps compiling. No new check site:
       the same refusal, extended to the proven Data pairs. The
       diagnostic is located at the Data side of a Data pair. *)
    | (KData, KInt) | (KInt, KData)
    | (KData, KBytes) | (KBytes, KData) ->
        let loc =
          if li.kind = KData then left.loc
          else if ri.kind = KData then right.loc
          else if li.kind = KBytes then left.loc
          else right.loc
        in
        Error.raise
          (Error.StringRule
             ( loc,
               "CBL-67",
               Printf.sprintf "cannot compare %s with %s\n%s"
                 (describe_cbl67_side left li)
                 (describe_cbl67_side right ri)
                 (cbl67_hint left li.kind right ri.kind) ))
    (* Lane 34 round 9 (N3): Data supports only equality — the
       lowering has no Data ordering builtin, so a Data-vs-Data
       ordering comparison would emit the wrong builtin. Located
       at the left operand (both sides are Data here). *)
    | (KData, KData) -> (
        match op with
        | Equal | NotEqual -> ()
        | LessThan | NotLessThan | GreaterThan | NotGreaterThan ->
            Error.raise
              (Error.StringRule
                 ( left.loc,
                   "CBL-67",
                   Printf.sprintf "cannot compare %s with %s\n%s"
                     (describe_cbl67_side left li)
                     (describe_cbl67_side right ri)
                     "hint: Data supports only equality comparisons; \
                      use FUNCTION EQ-DATA" )))
    | _ -> ())

(** CBL-88 (user decision 2026-11-23: ADDENDUM 12(8) txid rule and
    ADDENDUM 12(1) non-txid fixed-width ledger fields). A comparison
    of a fixed-width ledger slot against compile-time-known bytes of
    a different width can never match, so it is a located compile
    error on the Cardano target; Midnight is unaffected (same gate
    as CBL-57/CBL-67).

    Slots (width-certain ledger reads): SELECT byte bindings by kind
    (SCRIPT-HASH / KEY-HASH / POLICY-ID are 28-byte hashes,
    DATUM-HASH is 32 bytes, ASSET-NAME is at most 32 bytes),
    CURRENT-POLICY-ID and the minting payload symbol (28-byte
    currency symbols; Ada travels through the lovelace legs, which
    take no symbol slot), and linkage leaves under a FIELD-INDEX
    TX-ID group (the 32-byte transaction id) or a SIGNATORIES group
    (28-byte payment key hashes). Whole-TxOutRef slots
    (CURRENT-SPENDING-UTXO, SELECT ... UTXO-REFERENCE) stay
    kind-gated by lane 38's CBL-67 extension — a non-UTXO
    counterpart already refuses there while UTxO and ledger-DATA
    counterparts keep today's lowering — so they carry no CBL-88
    slot of their own.

    Known widths: quoted and hex literals (the lexer already decoded
    [x"..."] to bytes, so the length is exact), SELECT literals by
    kind (hex-decoded for hashes, raw for asset names; malformed
    literals stay silent here — the lowering's own invalid-hex
    error still reports them), and FUNCTION results of exactly-known
    width (APPEND-BYTESTRING sums its known arguments, SLICE-BYTES
    with a zero start inside a known input is its length argument,
    CONS-BYTES adds one, and the SHA-256 / SHA3-256 / BLAKE2B-256 /
    KECCAK-256 digests are 32 bytes while BLAKE2B-224 is 28).
    Everything else — WORKING-STORAGE and LINKAGE items (mutable or
    decoder-unenforced widths), script parameters (sidecar values),
    datum and ledger reads, unknown FUNCTION results — is unknown
    and stays silent, exactly like the CBL-66/67 Unknown rule;
    valid widths lower exactly as before (a pure check: no term
    changes, so default and -O1 artifacts are identical).

    Only Equal/NotEqual are gated: ordering on different widths is
    lexicographic, never dead. Like lane 38, the check records
    during lowering and the final phase raises the smallest
    source-order refusal, so any other compile error still wins.
    The refusal is located at the known wrong-width side. *)
type cbl88_slot =
  | Cbl88_fixed of int
  | Cbl88_max of int

let cbl88_violates slot k =
  match slot with
  | Cbl88_fixed w -> k <> w
  | Cbl88_max m -> k > m

let cbl88_is_hex_digit c =
  (c >= '0' && c <= '9')
  || (c >= 'a' && c <= 'f')
  || (c >= 'A' && c <= 'F')

(** Decoded byte length of a SELECT hash literal: even-length hex
    text decodes to half its length (the empty literal binds zero
    bytes); odd-length or non-hex text is malformed — [None], so the
    lowering's own invalid-hex error still reports it. *)
let cbl88_hex_len s =
  let n = String.length s in
  if n mod 2 <> 0 then None
  else if String.for_all cbl88_is_hex_digit s then Some (n / 2)
  else None

let cbl88_select_entry ctx id =
  List.find_opt (fun (n, _, _) -> same_ident n id) ctx.select_cbl88

let cbl88_known_select_bytes (kind, lit) =
  match kind with
  | Cbl88_hash _ -> cbl88_hex_len lit
  | Cbl88_asset -> Some (String.length lit)
  | Cbl88_txoutref -> None

let cbl88_slot_of_select kind =
  match kind with
  | Cbl88_hash w -> Some (Cbl88_fixed w)
  | Cbl88_asset -> Some (Cbl88_max 32)
  | Cbl88_txoutref -> None

(** CBL-88: the description of the FIELD-INDEX group named [name],
    searching every linkage record recursively. Role-splitting
    ([Linkage_role.explode_field_roots]) hoists an indexed group into
    its own record carrying only the group's subordinates — the
    group's own description (and FIELD-INDEX) stays behind in the
    original record — so a resolution rooted at the hoisted record
    (param = group name, path below it) must consult the group
    description itself. Returns the first name match carrying an
    explicit FIELD-INDEX; [None] when no indexed group bears the
    name. *)
let cbl88_indexed_group_desc ctx name =
  let rec search_entries entries =
    match entries with
    | [] -> None
    | e :: rest -> (
        match e.node with
        | DataDescription d ->
            if same_ident d.name name && d.field_index <> None then Some d
            else (
              match search_entries d.subordinates with
              | Some _ as found -> found
              | None -> search_entries rest)
        | ConditionName _ -> search_entries rest)
  in
  let rec search_records = function
    | [] -> None
    | (_, _, entries) :: rest -> (
        match search_entries entries with
        | Some _ as found -> found
        | None -> search_records rest)
  in
  search_records ctx.linkage_records

(** CBL-88: the fixed byte width of a linkage leaf read whose
    ancestor chain carries a bytes-valued txInfo FIELD-INDEX role —
    a TX-ID group reads txInfo.id (always 32 bytes); a SIGNATORIES
    group reads the 28-byte payment key hashes. Any other role
    (maps, datums, lists of records) carries no CBL-88 slot. *)
let cbl88_linkage_group_slot ctx (result : Field_resolver.resolution_result) =
  let tx_id = Cabol_common.Plutus_v3.TxInfo.tx_id in
  let signatories = Cabol_common.Plutus_v3.TxInfo.signatories in
  let rec find_entries records params =
    match records, params with
    | (_, _, entries) :: rest_records, param_name :: rest_params ->
        if same_ident param_name result.param_name then Some entries
        else find_entries rest_records rest_params
    | _ -> None
  in
  match find_entries ctx.linkage_records ctx.linkage_param_names with
  | None -> None
  | Some entries ->
      let rec walk entries path =
        match path with
        | [] -> None
        | seg :: rest -> (
            match
              List.find_opt
                (fun e ->
                  match e.node with
                  | DataDescription d -> same_ident d.name seg
                  | ConditionName _ -> false)
                entries
            with
            | None -> None
            | Some e -> (
                match e.node with
                | ConditionName _ -> None
                | DataDescription d -> (
                    let here =
                      match d.field_index with
                      | Some i when i = tx_id -> Some (Cbl88_fixed 32)
                      | Some i when i = signatories -> Some (Cbl88_fixed 28)
                      | _ -> None
                    in
                    (match here with
                    | Some _ as found -> found
                    | None -> walk d.subordinates rest))))
      in
      (match walk entries result.field_path with
      | Some _ as found -> found
      | None -> (
          (* Hoisted-record fallback: the walk starts below the
             indexed group itself, so no chain link carries the
             FIELD-INDEX. Read it off the group description. *)
          match cbl88_indexed_group_desc ctx result.param_name with
          | Some d -> (
              match d.field_index with
              | Some i when i = tx_id -> Some (Cbl88_fixed 32)
              | Some i when i = signatories -> Some (Cbl88_fixed 28)
              | _ -> None)
          | None -> None))

(** CBL-88: the leaf description a linkage resolution denotes, or
    [None] when the path leaves the declared records. Mirrors the
    matching in [Field_resolver.find_field_hierarchical] (same
    records, same case-insensitive descent). *)
let cbl88_linkage_leaf_desc ctx (result : Field_resolver.resolution_result)
    =
  let rec find_entries records params =
    match records, params with
    | (_, _, entries) :: rest_records, param_name :: rest_params ->
        if same_ident param_name result.param_name then Some entries
        else find_entries rest_records rest_params
    | _ -> None
  in
  match find_entries ctx.linkage_records ctx.linkage_param_names with
  | None -> None
  | Some entries ->
      let rec walk entries path =
        match path with
        | [] -> None
        | seg :: rest -> (
            match
              List.find_opt
                (fun e ->
                  match e.node with
                  | DataDescription d -> same_ident d.name seg
                  | ConditionName _ -> false)
                entries
            with
            | None -> None
            | Some e -> (
                match e.node with
                | ConditionName _ -> None
                | DataDescription d -> (
                    match rest with
                    | [] -> Some d
                    | _ -> (
                        match walk d.subordinates rest with
                        | Some _ as found -> found
                        | None -> None))))
      in
      (match walk entries result.field_path with
      | Some _ as found -> found
      | None -> (
          (* Hoisted-record fallback: the target names the indexed
             group itself (empty path under its own record). *)
          match cbl88_indexed_group_desc ctx result.param_name with
          | Some _ as found -> found
          | None -> None))

(** CBL-88: true when an INSPECT target denotes a TxInInfo-row list —
    a linkage group carrying FIELD-INDEX INPUTS or
    REFERENCE-INPUTS. Membership over such a target meets whole
    TxOutRef rows (projected for SELECT ... UTXO-REFERENCE names),
    so a width-certain non-TxOutRef FOR item can never match. *)
let cbl88_target_is_txininfo_rows ctx target =
  match resolve_operand_decl ctx (Cabol_common.Ast.OpIdentifier target) with
  | D_bare (R_linkage result) | D_linkage_qual result -> (
      match cbl88_linkage_leaf_desc ctx result with
      | Some d -> (
          match d.field_index with
          | Some i ->
              i = Cabol_common.Plutus_v3.TxInfo.inputs
              || i = Cabol_common.Plutus_v3.TxInfo.reference_inputs
          | None -> false)
      | None -> false)
  | _ -> false

(** CBL-88: the fixed-width ledger slot an operand denotes, with its
    description for the diagnostic — or [None] when the operand is
    not a width-certain slot (mutable items, parameters, unknown or
    whole-TxOutRef reads stay silent). *)
let cbl88_slot_of_operand ctx op =
  let linkage_slot what resolve_op =
    match resolve_operand_decl ctx resolve_op with
    | D_bare (R_linkage result) | D_linkage_qual result -> (
        match cbl88_linkage_group_slot ctx result with
        | Some (Cbl88_fixed 32 as slot) ->
            Some (slot, Printf.sprintf "%s (32-byte transaction id)" what)
        | Some (Cbl88_fixed _ as slot) ->
            (* The only other linkage-group width is the 28-byte
               payment key hash (SIGNATORIES). *)
            Some (slot, Printf.sprintf "%s (28-byte payment key hash)" what)
        | Some (Cbl88_max _) | None -> None)
    | _ -> None
  in
  match op with
  | Cabol_common.Ast.OpIdentifier id -> (
      match cbl88_select_entry ctx id with
      | Some (_, kind, _) -> (
          match cbl88_slot_of_select kind with
          | Some slot ->
              let what =
                match kind with
                | Cbl88_hash w ->
                    Printf.sprintf "SELECT %s (%d-byte hash)" id w
                | Cbl88_asset ->
                    Printf.sprintf "SELECT %s (token name, at most 32 bytes)"
                      id
                | Cbl88_txoutref -> id
              in
              Some (slot, what)
          | None -> None)
      | None ->
          if id = "CURRENT-POLICY-ID" then
            Some
              (Cbl88_fixed 28, "CURRENT-POLICY-ID (28-byte minting policy)")
          else if is_minting_payload_symbol ctx id then
            Some
              ( Cbl88_fixed 28,
                Printf.sprintf "%s (28-byte minting policy symbol)" id )
          else linkage_slot id op)
  | Cabol_common.Ast.OpQualified (field, _) -> linkage_slot field op
  | Cabol_common.Ast.OpArrayAccess (field, _) ->
      (* Subscripted reads resolve as [R_unknown] (no qualified path
         to descend), so resolve the bare field name — the same leaf
         the read denotes. *)
      linkage_slot field (Cabol_common.Ast.OpIdentifier field)
  | Cabol_common.Ast.OpQualifiedMulti (field, _) -> linkage_slot field op
  | _ -> None

(** CBL-88 (ADDENDUM 12(8), spent-input membership): over a
    TxInInfo-row target, the FOR item meets whole spent-input
    references (projected to TxOutRef for SELECT ... UTXO-REFERENCE
    names). A width-certain non-TxOutRef FOR item — a SELECT
    hash/asset binding of any width, CURRENT-POLICY-ID or the
    minting payload symbol — is bytes against TxOutRef rows and can
    never match. UTXO-REFERENCE names, the script's own TxOutRef and
    unknown or ledger values keep today's membership. Located at the
    FOR item's own span when recorded, else the statement span. *)
let check_cbl88_inspect_for ctx ~target id =
  if ctx.cbl57_active && cbl88_target_is_txininfo_rows ctx target then
    match cbl88_slot_of_operand ctx (Cabol_common.Ast.OpIdentifier id) with
    | Some (_, what) ->
        let at =
          match resolve_id_loc ctx id with
          | Some l -> l
          | None -> (
              match !Utils.current_stmt_loc with
              | Some l -> l
              | None -> dummy_loc)
        in
        Utils.lane38_record at "CBL-88"
          (Printf.sprintf
             "cannot count %s in %s: the rows are whole spent-input \
              references (TxOutRef: 32-byte transaction id plus index) \
              but %s is bytes, so this tally can never match\n\
              hint: INSPECT ... TALLYING ... FOR a SELECT ... \
              UTXO-REFERENCE name, or a value read from the ledger (a \
              txid slot takes a 64-hex literal (32 bytes), a \
              txid-typed constant or parameter, or a ledger value)"
             what target what)
    | None -> ()

(** CBL-88: the compile-time-known byte length of an operand — or
    [None] when the width is not known at compile time (mutable
    items, parameters, ledger reads and unknown FUNCTION results
    stay silent). *)
let rec cbl88_known_bytes_of_operand ctx op =
  match op with
  | Cabol_common.Ast.OpLiteral s -> Some (String.length s)
  | Cabol_common.Ast.OpIdentifier id -> (
      match cbl88_select_entry ctx id with
      | Some (_, kind, lit) -> cbl88_known_select_bytes (kind, lit)
      | None -> None)
  | Cabol_common.Ast.OpFunctionCall (fname, args) -> (
      let key = Cabol_validation.Type_checker.canonical_function_key fname in
      let known sub = cbl88_known_bytes_of_operand ctx sub in
      let known_int = function
        | Cabol_common.Ast.OpInteger n -> Some n
        | _ -> None
      in
      (match key, args with
      | "APPEND-BYTESTRING", [ a; b ] -> (
          match known a, known b with
          | Some x, Some y -> Some (x + y)
          | _ -> None)
      | "CONS-BYTES", [ i; bs ] -> (
          match known_int i, known bs with
          | Some _, Some y -> Some (1 + y)
          | _ -> None)
      | "SLICE-BYTES", [ start; len; bs ] -> (
          match known_int start, known_int len, known bs with
          | Some 0, Some n, Some m when n >= 0 && n <= m -> Some n
          | _ -> None)
      | ( "SHA-256" | "SHA3-256" | "BLAKE2B-256" | "KECCAK-256" ), [ _ ] ->
          Some 32
      | "BLAKE2B-224", [ _ ] -> Some 28
      | _ -> None))
  | _ -> None

(** CBL-88: describe the known wrong-width side (truncating long
    literals so the diagnostic stays one screen line). *)
let cbl88_describe_known ctx op k =
  let show_lit s =
    if String.length s <= 24 then Printf.sprintf "\"%s\"" s
    else Printf.sprintf "\"%s...\"" (String.sub s 0 24)
  in
  match op with
  | Cabol_common.Ast.OpLiteral s ->
      Printf.sprintf "the %s literal (%d bytes)" (show_lit s) k
  | Cabol_common.Ast.OpIdentifier id -> (
      match cbl88_select_entry ctx id with
      | Some _ -> Printf.sprintf "SELECT %s (%d bytes)" id k
      | None -> Printf.sprintf "%s (%d bytes)" id k)
  | Cabol_common.Ast.OpFunctionCall (fname, args) ->
      Printf.sprintf "FUNCTION %s(%s) (%d bytes)" fname
        (String.concat ", " (List.map Cabol_common.Ast_pp.show_operand args))
        k
  | _ -> Printf.sprintf "the value (%d bytes)" k

(** CBL-88: describe what the slot accepts. *)
let cbl88_slot_hint = function
  | Cbl88_fixed 32 ->
      "hint: a transaction id is 64 hexadecimal characters (32 bytes), a \
       64-character x\"...\" hex literal, a txid-typed constant or \
       parameter, or a value read from the ledger"
  | Cbl88_fixed 28 ->
      "hint: a 28-byte hash is 56 hexadecimal characters, a 56-character \
       x\"...\" hex literal, a hash-typed constant or parameter, or a \
       value read from the ledger"
  | Cbl88_fixed w ->
      Printf.sprintf
        "hint: this ledger field is %d bytes; compare a %d-byte value, a \
         constant or parameter of that width, or a value read from the \
         ledger"
        w w
  | Cbl88_max m ->
      Printf.sprintf
        "hint: this ledger field is at most %d bytes; compare a value of \
         at most %d bytes, or a value read from the ledger"
        m m

(** CBL-88: refuse one directed comparison — the slot side denotes
    the fixed-width ledger field, [known_op] is the other side.
    Fires only when the other side is compile-time-known bytes of a
    violating width; located at the known side. *)
let cbl88_refuse_directed ctx slot slot_what known_op known_loc =
  match cbl88_known_bytes_of_operand ctx known_op with
  | Some k when cbl88_violates slot k ->
      let expectation =
        match slot with
        | Cbl88_fixed w -> Printf.sprintf "is %d bytes" w
        | Cbl88_max m -> Printf.sprintf "is at most %d bytes" m
      in
      Utils.lane38_record known_loc "CBL-88"
        (Printf.sprintf "cannot compare %s with %s: %s %s, so this check \
                         can never match\n\
                         %s"
           slot_what
           (cbl88_describe_known ctx known_op k)
           slot_what expectation (cbl88_slot_hint slot))
  | _ -> ()

(** CBL-88 for comparisons: every Equal/NotEqual condition position
    (IF, PERFORM UNTIL, EVALUATE WHEN, AND/OR/NOT — all funnel
    through the CondCompare arm) shares this gate. No-op when
    CBL-57 is inactive (non-Cardano target). *)
let check_cbl88_comparison ctx ~op left right =
  if ctx.cbl57_active then
    match op with
    | Equal | NotEqual -> (
        let left_op =
          match left.node with
          | AEOperand lop -> Some lop
          | _ -> None
        in
        let right_op =
          match right.node with
          | AEOperand lop -> Some lop
          | _ -> None
        in
        match left_op, right_op with
        | Some lop, Some rop -> (
            (match cbl88_slot_of_operand ctx lop with
            | Some (slot, what) ->
                cbl88_refuse_directed ctx slot what rop right.loc
            | None -> ());
            match cbl88_slot_of_operand ctx rop with
            | Some (slot, what) ->
                cbl88_refuse_directed ctx slot what lop left.loc
            | None -> ())
        | _ -> ())
    | _ -> ()

(** CBL-88 for hash-operand positions (ASSERT ... AT SCRIPT-HASH,
    VALIDATE SIGNATURES, COUNT/SUM helpers, reference-input filters,
    continuing-asset clauses): the operand must not be
    compile-time-known bytes of a width the slot cannot hold.
    Unknown widths (items, parameters, ledger reads) stay silent.
    Located at the operand's own span when recorded, else the
    statement span. *)
let check_cbl88_hash_operand ctx ~slot ~what op =
  if ctx.cbl57_active then
    let at =
      match resolve_operand_loc ctx op with
      | Some l -> l
      | None -> (
          match !Utils.current_stmt_loc with
          | Some l -> l
          | None -> dummy_loc)
    in
    match cbl88_known_bytes_of_operand ctx op with
    | Some k when cbl88_violates slot k ->
        let expectation =
          match slot with
          | Cbl88_fixed w -> Printf.sprintf "is %d bytes" w
          | Cbl88_max m -> Printf.sprintf "is at most %d bytes" m
        in
        Utils.lane38_record at "CBL-88"
          (Printf.sprintf "cannot compare %s with %s: %s %s, so this check \
                           can never match\n\
                           %s"
             what
             (cbl88_describe_known ctx op k)
             what expectation (cbl88_slot_hint slot))
    | _ -> ()

(** CBL-88 for raw hex literal text (SELECT ... UTXO-REFERENCE
    and REFERENCE-INPUT hash spellings, resolved before the
    preamble): the decoded width must fit the slot. Malformed text
    stays silent here — the binding's own invalid-hex error still
    reports it. Located under the current statement span (the SELECT
    clauses carry no per-clause span; the lowering tags them with
    the ENVIRONMENT DIVISION location). *)
let check_cbl88_hex_literal ctx ~slot ~what lit =
  if ctx.cbl57_active then
    match cbl88_hex_len lit with
    | Some k when cbl88_violates slot k ->
        let at =
          match !Utils.current_stmt_loc with
          | Some l -> l
          | None -> dummy_loc
        in
        let show =
          if String.length lit <= 30 then Printf.sprintf "\"%s\"" lit
          else Printf.sprintf "\"%s...\"" (String.sub lit 0 30)
        in
        let expectation =
          match slot with
          | Cbl88_fixed w -> Printf.sprintf "is %d bytes" w
          | Cbl88_max m -> Printf.sprintf "is at most %d bytes" m
        in
        Utils.lane38_record at "CBL-88"
          (Printf.sprintf "cannot use %s for %s: it decodes to %d bytes but \
                           %s %s, so this check can never match\n%s"
             show what k what expectation (cbl88_slot_hint slot))
    | _ -> ()

(** CBL-88 for currency-symbol / token-name operand pairs (asset
    lookups, continuing-asset clauses, reference-input filters):
    the policy slot is 28 bytes, the token-name slot is at most 32
    bytes. Both empty is the Ada lovelace leg (no symbol slot), so
    it stays silent; a single empty side is still a dead check. *)
let check_cbl88_policy_name_operands ctx ~what policy_op name_op =
  if is_empty_literal_operand policy_op && is_empty_literal_operand name_op
  then ()
  else (
    check_cbl88_hash_operand ctx
      ~slot:(Cbl88_fixed 28)
      ~what:(what ^ " currency symbol (28-byte policy id)")
      policy_op;
    check_cbl88_hash_operand ctx
      ~slot:(Cbl88_max 32)
      ~what:(what ^ " token name (at most 32 bytes)")
      name_op)

(** CBL-88: builtin hash/policy/name operand widths, shared by the
    FUNCTION surface (called at the dispatch head below) and the
    statement-CALL surface ([Transform.check_cbl88_call_operands]
    delegates here). [surface] is ["FUNCTION"] or ["CALL"]. [name]
    matches case-insensitively with underscores read as hyphens, and
    only the exact USING shapes the builders accept are gated — any
    other shape keeps the dispatcher's own arity error (a recorded
    refusal is discarded when the lowering raises). Whole-address
    operands (AT-ADDRESS legs) carry no CBL-88 slot: an address is
    not bare bytes. *)
let check_cbl88_builtin_operands ctx ~surface name args =
  let norm =
    String.map
      (fun c -> if c = '_' then '-' else c)
      (String.uppercase_ascii name)
  in
  let hash what op = check_cbl88_hash_operand ctx ~slot:(Cbl88_fixed 28) ~what op
  in
  let pair what p n = check_cbl88_policy_name_operands ctx ~what p n in
  let tag rest = Printf.sprintf "%s \"%s\"%s" surface norm rest in
  match norm, args with
  | ( "COUNT-TX-INPUTS-AT-SCRIPT" | "COUNT-TX-OUTPUTS-AT-SCRIPT"
    | "COUNT-TX-REFERENCE-INPUTS-AT-SCRIPT" ),
    [ h ] ->
      hash (tag " script hash (28 bytes)") h
  | ( "READ-INPUT-DATUM-FIELD-INT" | "READ-INPUT-DATUM-FIELD-BYTES"
    | "READ-INPUT-DATUM-FIELD-DATA" | "READ-OUTPUT-DATUM-FIELD-INT"
    | "READ-OUTPUT-DATUM-FIELD-BYTES" | "READ-OUTPUT-DATUM-FIELD-DATA"
    | "READ-REFERENCE-INPUT-DATUM-FIELD-INT"
    | "READ-REFERENCE-INPUT-DATUM-FIELD-BYTES"
    | "READ-REFERENCE-INPUT-DATUM-FIELD-DATA" ),
    [ h; _ ] ->
      hash (tag " script hash (28 bytes)") h
  | ( "SUM-INPUT-VALUE-AT-SCRIPT" | "SUM-OUTPUT-VALUE-AT-SCRIPT"
    | "COUNT-TX-INPUTS-AT-SCRIPT-WITH-ASSET"
    | "COUNT-TX-OUTPUTS-AT-SCRIPT-WITH-ASSET" ),
    [ h; p; n ] ->
      hash (tag " script hash (28 bytes)") h;
      pair (tag "") p n
  | ( "SUM-OUTPUT-VALUE-AT-ADDRESS" | "SUM-INPUT-VALUE-AT-ADDRESS" ),
    [ _; p; n ] ->
      pair (tag "") p n
  | ( "VALUE-OF-INPUT-ASSET" | "VALUE-OF-OUTPUT-ASSET"
    | "VALUE-OF-NTH-INPUT-ASSET" | "VALUE-OF-NTH-OUTPUT-ASSET"
    | "VALUE-OF-REFERENCE-INPUT-ASSET"
    | "VALUE-OF-NTH-REFERENCE-INPUT-ASSET" ),
    [ _; p; n ] ->
      pair (tag "") p n
  | "READ-OUTPUT-DATUM", [ h ] ->
      hash (tag " script hash (28 bytes)") h
  | "VALUE-GEQ", [ k; _ ] ->
      hash (tag " payment key hash (28 bytes)") k
  | ( "VALUE-OF-MINT-ASSET" | "VALUE-SPENT-OF-ASSET"
    | "SUM-OUTPUT-VALUE-OF-ASSET" | "SUM-REFERENCE-INPUT-VALUE-OF-ASSET" ),
    [ p; n ] ->
      pair (tag "") p n
  | "VALUE-PAID-TO-PUBKEY", [ k; p; n ] ->
      hash (tag " payment key hash (28 bytes)") k;
      pair (tag "") p n
  | "COUNT-MINT-ASSETS-UNDER-POLICY", [ p ] ->
      hash (tag " policy (28 bytes)") p
  | _ -> ()

(** CBL-67 for condition names (lane 36 R7, controller decision M1,
    user decision D2 "every comparison position"): a condition name is
    an implicit comparison of its parent with its VALUE — the same
    decided rule as the explicit comparison, applied at the
    condition-name lowering so every condition position (IF, PERFORM
    UNTIL, EVALUATE WHEN, NOT/AND/OR) shares it (SET is not a
    comparison and is out of scope). The parent's kind is proven
    through the shared resolution ([operand_check_info] on the
    parent); each VALUE's kind is proven as the lowered constant it
    becomes (integer text → [KInt], anything else → [KBytes]). A
    proven mismatch is CBL-67 located at the condition-name
    reference. Unknown on either side stays lenient (the CBL-66/67
    Unknown rule). The numeric-parent/non-numeric-VALUE direction
    belongs to lane 37's CBL-76 declaration check, which runs before
    any lowering — so it still reports those programs; this check
    only fires when lowering is reached. The grammar admits a single
    VALUE per 88 (a list or THRU range is a parse error), so the one
    stored VALUE the lowering compares against is every VALUE. The
    check sits after the parent's own CBL-62 refusal, keeping the
    binding precedence. No-op when CBL-57 is inactive (non-Cardano
    target). *)
let check_cbl67_condition_name ctx ~loc parent parent_info cond_name
    cond_value value_kind =
  if ctx.cbl57_active then (
    match (parent_info.kind, value_kind) with
    | (KBytes, KInt) | (KInt, KBytes) ->
        let num_or_alpha k =
          if k = KBytes then "alphanumeric" else "numeric"
        in
        let parent_side =
          match parent_info.pic with
          | Some pic ->
              Printf.sprintf "%s %s (PIC %s)" (num_or_alpha parent_info.kind)
                parent pic
          | None -> parent
        in
        let value_side =
          match value_kind with
          | KBytes ->
              Printf.sprintf "alphanumeric condition value \"%s\" (88 %s)"
                cond_value cond_name
          | _ ->
              Printf.sprintf "numeric condition value %s (88 %s)" cond_value
                cond_name
        in
        let hint =
          match (parent_info.kind, value_kind) with
          | (KBytes, KInt) ->
              Printf.sprintf "hint: use 88 %s VALUE \"%s\", or a PIC 9 parent"
                cond_name cond_value
          | _ ->
              Printf.sprintf
                "hint: use a numeric 88 %s VALUE, or declare %s PIC X(n)"
                cond_name parent
        in
        Error.raise
          (Error.StringRule
             ( loc,
               "CBL-67",
               Printf.sprintf "cannot compare %s with %s\n%s" parent_side
                 value_side hint ))
    | _ -> ())

(** CBL-66 (user decision 2026-10-27; lane 36 R3): the `= TRUE` /
    `= FALSE` short-circuit (including the parser's bare-FUNCTION
    desugar to `fn = TRUE`) is only sound for a Bool operand: the term
    is used directly as the branch test. A definite non-Bool operand
    used to compile and reject every transaction at run time ("Type
    mismatch: Expected bool constant"). Since R3 a FUNCTION whose
    result kind is definitely not Bool (Data, bytestring, integer, G1,
    G2, Miller-loop result) is refused here too: the bare-FUNCTION
    desugar routes every condition position through this check, so
    `IF FUNCTION I-DATA(1)` is CBL-66 ("got a Data expression") while
    Bool FUNCTIONs still lower. Since R4 a whole-table ([KList])
    operand is refused the same way ("got a table expression"): it is
    proven not-Bool, and never refused as Int/Bytes. Unclassifiable
    operands stay lenient (same UNKNOWN rule as CBL-58). No-op when
    CBL-57 is inactive (non-Cardano target). *)
let check_cbl66_condition_operand ctx ~position expr =
  if ctx.cbl57_active then (
    refuse_earlier_lane_operand ctx expr;
    let refuse got hint =
      Error.raise
        (Error.StringRule
           ( expr.loc,
             "CBL-66",
             Printf.sprintf
               "%s condition must be a condition (comparison, condition \
                name, Bool function); got %s\nhint: %s"
               position got hint ))
    in
    let gt_hint =
      Printf.sprintf "write %s %s > 0" position
        (Cabol_common.Ast_pp.show_arithmetic_expr expr.node)
    in
    (* A non-scalar condition has no `> 0` rewrite: point back at the
       requirement instead of prescribing another ill-typed program. *)
    let kind_hint =
      Printf.sprintf
        "use a comparison, a condition name, or a Bool FUNCTION as the \
         %s condition"
        position
    in
    (* A bare condition reads like a comparison (truthiness against
       TRUE): classify it at the comparison site, so lane-34 binder
       facts and builtin write-ignoring apply exactly as for an
       explicit comparison. Write-aware answers are unchanged (the
       R2 write-ignoring covers builtin names only, and no suite
       conditions a written builtin). *)
    match classify_condition_operand ~site:`Compare ctx expr with
    | KBool | KUnknown -> ()
    (* Lane 38: a UTXO reference is never a condition operand on its
       own, but lane 36 never judged one (the txoutref pre-leg answers
       KUnknown first), so it stays silent here exactly as before. *)
    | KUtxo -> ()
    | KBytes -> refuse "an alphanumeric expression" gt_hint
    | KInt -> refuse "an integer expression" gt_hint
    | KList -> refuse "a table expression" kind_hint
    | KData -> refuse "a Data expression" kind_hint
    | KG1 -> refuse "a G1 expression" kind_hint
    | KG2 -> refuse "a G2 expression" kind_hint
    | KMlResult -> refuse "a Miller-loop-result expression" kind_hint)

(** Lane 38 (user decisions 2026-10-27, P1-P6): the decided-kind view
    of an operand for the CBL-74, CBL-75 and CBL-67-extension checks.
    Named operands take their kind — and, when one is named, their
    display picture — ONLY from the shared classifier
    ([operand_check_info], i.e. [operand_runtime_kind] through the
    shared resolution): a second kind source would let the hook and
    the check disagree. Two leniency shapes stay [KUnknown] even when
    the classifier proves a kind, exactly the round-1 near-misses:
    subscripted element reads (every array is a [List Data], so an
    element is run-time Data whatever the element picture proves)
    and LINKAGE-carrying resolutions (a LINKAGE leaf is decoded at
    run time; the read binds Data). The constructors below are
    resolution data ([resolve_operand_decl], [override_holding_of]),
    never a name scan. Script parameters and unknown names are
    [KUnknown] already; SELECT names, MAP binders and (unwritten) WS
    USAGE DATA items now carry their proven lane-34 kinds (Data, the
    map key/value kind, Data), so a definite mismatch at a typed
    FUNCTION or arithmetic position refuses exactly where the
    lowering would fault. A written WS USAGE DATA item stays
    [KUnknown] through the shared answer (the write analysis never
    proves it), keeping the CBL-74 USAGE-DATA near-miss. Literals, Booleans,
    FUNCTION results (the Type_checker result table), arithmetic and
    LENGTH OF keep their syntactic kinds (the [operand_check_info]
    legs). [KUtxo] is proven: only the shared classifier's Spending
    leg answers it, so the hook agrees with every refusal. *)
let lane38_operand_info ?(site : operand_read_site = `Other) ctx op
    : operand_check_info =
  match op with
  | Cabol_common.Ast.OpArrayAccess _ | Cabol_common.Ast.OpQualifiedArray _ ->
      { kind = KUnknown; pic = None }
  | _ -> (
      match resolve_operand_decl ctx op with
      | D_bare (R_linkage _) | D_linkage_qual _ ->
          { kind = KUnknown; pic = None }
      | D_bare (R_override _) -> (
          match operand_field_name op with
          | Some name -> (
              match override_holding_of ctx name with
              | H_linkage_item _ -> { kind = KUnknown; pic = None }
              | _ -> operand_check_info ~site ctx op)
          | None -> operand_check_info ~site ctx op)
      | _ -> operand_check_info ~site ctx op)

(** Lane-38 comparison view of a condition side: operands through
    [lane38_operand_info]; nested arithmetic and LENGTH OF keep
    their syntactic integer kind (a nested binary lowers through
    [transform_arith_expr], which checks its own operands). *)
let lane38_compare_info ?(site : operand_read_site = `Other) ctx expr
    : operand_check_info =
  match expr.node with
  | Cabol_common.Ast.AEOperand op -> lane38_operand_info ~site ctx op
  | Cabol_common.Ast.AEBinary _ -> { kind = KInt; pic = None }
  | Cabol_common.Ast.AELengthOf _ -> { kind = KInt; pic = None }

(** CBL-74 (user decision 2026-10-27): how a refused FUNCTION argument
    reads. Named items name the item, its decided class and the
    declaration picture the shared resolution found; every other
    shape (unreachable through the validator guard, which refuses
    definite literal and nested-call mismatches before lowering) falls
    back to the source spelling. *)
let describe_cbl74_arg _ctx op (info : operand_check_info) =
  let named name =
    match info.pic with
    | Some pic ->
        let cls =
          (* Lane 34 round 8: a Data argument names its own class. *)
          match info.kind with
          | KBytes -> "alphanumeric"
          | KData -> "Data"
          | _ -> "numeric"
        in
        Printf.sprintf "%s is %s (PIC %s)" name cls pic
    | None -> Cabol_common.Ast_pp.show_operand op
  in
  match op with
  | Cabol_common.Ast.OpIdentifier id -> named id
  | Cabol_common.Ast.OpQualified (field, _) -> named field
  | Cabol_common.Ast.OpQualifiedMulti (field, _) -> named field
  | _ -> Cabol_common.Ast_pp.show_operand op

(** CBL-74 (user decision 2026-10-27): a FUNCTION argument with a
    definite kind the builtin's typed (bytestring, integer, Boolean)
    parameter rejects is a compile error on the Cardano target. Only
    KBytes/KInt/KBool positions are checked (KData, KIntLit, G1/G2 and
    Miller positions keep today's behavior — the validator guards
    those); only DEFINITE mismatches refuse ([KUnknown] — LINKAGE/DATA
    items decoded at run time, table elements, unknown names,
    binders, SELECT names, script parameters, and Data/unknown-kind
    call results — stays lenient). Named kinds come ONLY from the
    shared classifier ([lane38_operand_info]), so the hook agrees
    with every refusal. X5 (lane 38 R4, blocker 5): located at the
    ARGUMENT span (read_operand_spans for identifier args, the inner
    call's span for call args), not the call span; X3: a missing
    recorded call span never silences the check (bare-condition and
    word-form MOD desugars build fresh calls with no call span, but
    their args carry spans, else the statement loc). R1: recorded,
    not raised — the final phase raises the first recorded refusal
    only after the whole lowering succeeds, so any other compile
    error wins. Called at the
    end of the FUNCTION-call lowering, after the call's own term is
    built, so every error the lowering raises for that call (argument
    preparation, arity and shape gates) fires first. No-op when CBL-57
    is inactive (non-Cardano target). *)
let check_cbl74_function_args ctx call_op =
  if ctx.cbl57_active then
    match call_op with
    | Cabol_common.Ast.OpFunctionCall (fname, args) -> (
        match
          List.assoc_opt
            (Cabol_validation.Type_checker.normalise_function_name fname)
            Cabol_validation.Type_checker.builtin_function_table
        with
        | None -> ()
        | Some spec ->
            let expected_at i =
              match spec.Cabol_validation.Type_checker.arity with
              | Cabol_validation.Type_checker.Fixed _ ->
                  List.nth_opt spec.Cabol_validation.Type_checker.kinds i
              | Cabol_validation.Type_checker.Variadic_data -> None
              | Cabol_validation.Type_checker.Flag_signer_pairs ->
                  List.nth_opt spec.Cabol_validation.Type_checker.kinds
                    (i mod 2)
            in
            let check_arg i arg =
              match expected_at i with
              | Some
                  ((Cabol_validation.Type_checker.KBytes
                   | Cabol_validation.Type_checker.KInt
                   | Cabol_validation.Type_checker.KBool) as expected) ->
                  let info = lane38_operand_info ctx arg in
                  let ok =
                    match (expected, info.kind) with
                    | (Cabol_validation.Type_checker.KBytes, KBytes)
                    | (Cabol_validation.Type_checker.KInt, KInt)
                    | (Cabol_validation.Type_checker.KBool, KBool)
                    | (_, KUnknown) ->
                        true
                    | (_, _) -> false
                  in
                  if ok then ()
                  else
                    let loc =
                      match
                        List.find_opt
                          (fun (op, _) -> op == arg)
                          ctx.read_operand_spans
                      with
                      | Some (_, l) -> l
                      | None -> (
                          match arg with
                          | Cabol_common.Ast.OpFunctionCall _ as inner -> (
                              match
                                List.find_opt
                                  (fun (op, _) -> op == inner)
                                  ctx.function_call_spans
                              with
                              | Some (_, l) -> l
                              | None -> (
                                  match
                                    List.find_opt
                                      (fun (op, _) -> op == call_op)
                                      ctx.function_call_spans
                                  with
                                  | Some (_, l) -> l
                                  | None -> (
                                      match !Utils.current_stmt_loc with
                                      | Some l -> l
                                      | None ->
                                          {
                                            Cabol_common.Ast.filename = "";
                                            line_start = 1;
                                            col_start = 0;
                                            line_end = 1;
                                            col_end = 0;
                                          })))
                          | _ -> (
                              match
                                List.find_opt
                                  (fun (op, _) -> op == call_op)
                                  ctx.function_call_spans
                              with
                              | Some (_, l) -> l
                              | None -> (
                                  match !Utils.current_stmt_loc with
                                  | Some l -> l
                                  | None ->
                                      {
                                        Cabol_common.Ast.filename = "";
                                        line_start = 1;
                                        col_start = 0;
                                        line_end = 1;
                                        col_end = 0;
                                      })))
                    in
                    Utils.lane38_record loc "CBL-74"
                      (Printf.sprintf "%s expects %s; %s" fname
                         (Cabol_validation.Type_checker.kind_name expected)
                         (describe_cbl74_arg ctx arg info))
              | _ -> ()
            in
            List.iteri check_arg args)
    | _ -> ()

(** CBL-75 (user decision 2026-10-27): an arithmetic operand with a
    definite non-numeric kind is a compile error on the Cardano
    target. The check fires for direct Boolean literals and FUNCTION
    calls with a definite bytestring/Bool result — the shapes the
    validator's numeric-operand check lets through (it classifies
    Bool as numeric and cannot see call results) — and, through
    positions the validator does not walk (such as embedded
    condition arithmetic), for named items with a definite
    alphanumeric picture. Numerics, LINKAGE/DATA items decoded at run
    time, table elements, unknown names and numeric FUNCTION results
    stay lenient. Named kinds come ONLY from the shared classifier
    ([lane38_operand_info] at the read site the lowering performs),
    so the hook agrees with every refusal.
    Located at the offending operand's own span (X5: the operand span,
    never the call span). R1: recorded, not raised — the final phase
    raises the first recorded refusal only after the whole lowering
    succeeds, so any other compile error wins. Called after the
    operand's term is built (the AEBinary arm lowers both sides first;
    ADD/SUBTRACT check after the statement body is built), so every
    error the lowering raises for that operand fires first. No-op when
    CBL-57 is inactive.
    Lane 38 R7: [site] is the site of the READ THE LOWERING PERFORMS
    on this path (required, no default — every call site states it).
    Direct-operand reads through [transform_operand] (ADD/SUBTRACT
    sources) see the written value, so they pass [`Other]; reads that
    unwrap by name as Data (AEBinary sides) ignore the write, so they
    pass [`Arith]. U1 (lane 38, R8): a bare COMPUTE operand is never
    refused — a program-wide write flag cannot justify a refusal, so
    the bare operand keeps BASE's outcome in every case. *)
let check_cbl75_arith_operand ctx ~statement ~site ~loc op =
  if ctx.cbl57_active then (
    let info = lane38_operand_info ~site ctx op in
    match info.kind with
    | KBytes | KBool as kind ->
        let kind_word = match kind with KBytes -> "bytestring" | _ -> "Bool" in
        let desc =
          match op with
          | Cabol_common.Ast.OpFunctionCall (fname, _) ->
              Printf.sprintf "FUNCTION %s result" fname
          | Cabol_common.Ast.OpBool b -> if b then "TRUE" else "FALSE"
          | Cabol_common.Ast.OpIdentifier id
          | Cabol_common.Ast.OpQualified (id, _)
          | Cabol_common.Ast.OpQualifiedMulti (id, _) -> (
              match info.pic with
              | Some pic -> Printf.sprintf "%s (PIC %s)" id pic
              | None -> Cabol_common.Ast_pp.show_operand op)
          | _ -> Cabol_common.Ast_pp.show_operand op
        in
        Utils.lane38_record loc "CBL-75"
          (Printf.sprintf "arithmetic operand is a %s (%s); %s needs numbers"
             kind_word desc statement)
    | _ -> ())

(** CBL-75 helper: check both direct operands of one [AEBinary] node.
    Nested binary sides lower through [transform_arith_expr], which
    checks their own operands, so only [AEOperand] sides can fire.
    Lane 38 R7: AEBinary sides read through [transform_arith_expr],
    whose name-based Data unwrap ignores statement writes to the
    Minting built-ins (BASE faults `Expected data constant`), so the
    site is [`Arith]. *)
let check_cbl75_arith_sides ctx ~statement left right =
  let one side =
    match side.node with
    | Cabol_common.Ast.AEOperand op ->
        check_cbl75_arith_operand ctx ~statement ~site:`Arith ~loc:side.loc
          op
    | _ -> ()
  in
  one left;
  one right

(** CBL-67 extension (user decision 2026-10-27): how a side involving
    a Bool or a UTXO reference reads. Literals and calls use the brief
    new-pair style; named items and nested expressions reuse the
    classic descriptions, with the picture the shared resolution
    found (never a fresh declaration read). *)
let describe_cbl67_l38_operand _ctx op (info : operand_check_info) =
  let num_or_alpha =
    match info.kind with KBytes -> "alphanumeric" | _ -> "numeric"
  in
  let named name =
    match info.pic with
    | Some pic -> Printf.sprintf "%s %s (PIC %s)" num_or_alpha name pic
    | None -> name
  in
  match op, info.kind with
  | Cabol_common.Ast.OpIdentifier id, KUtxo ->
      Printf.sprintf "a UTXO reference %s" id
  | _, _ -> (
      match op with
      | Cabol_common.Ast.OpIdentifier id -> named id
      | Cabol_common.Ast.OpQualified (field, _) -> named field
      | Cabol_common.Ast.OpQualifiedMulti (field, _) -> named field
      | Cabol_common.Ast.OpArrayAccess (arr, _) -> named arr
      | Cabol_common.Ast.OpQualifiedArray (arr, _, _) -> named arr
      | Cabol_common.Ast.OpLiteral s ->
          Printf.sprintf "alphanumeric \"%s\"" s
      | Cabol_common.Ast.OpInteger n -> Printf.sprintf "numeric %d" n
      | Cabol_common.Ast.OpDecimal (v, s) ->
          Printf.sprintf "numeric %s"
            (Cabol_common.Ast_pp.decimal_literal_text v s)
      | Cabol_common.Ast.OpFunctionCall (fname, args) when info.kind = KBool ->
          Printf.sprintf "Bool FUNCTION %s(%s)" fname
            (String.concat ", "
               (List.map Cabol_common.Ast_pp.show_operand args))
      | Cabol_common.Ast.OpFunctionCall (fname, args) ->
          Printf.sprintf "%s result of FUNCTION %s(%s)" num_or_alpha fname
            (String.concat ", "
               (List.map Cabol_common.Ast_pp.show_operand args))
      | Cabol_common.Ast.OpBool b ->
          Printf.sprintf "Bool %s" (if b then "TRUE" else "FALSE"))

(** CBL-67 extension: describe a comparison side; non-operand sides
    reuse the classic side description. *)
let describe_cbl67_l38_side ctx expr (info : operand_check_info) =
  match expr.node with
  | Cabol_common.Ast.AEOperand op -> describe_cbl67_l38_operand ctx op info
  | _ -> describe_cbl67_side expr info

let cbl67_l38_hint left right lk rk =
  let bool_call_source =
    let side s k =
      match s.node with
      | Cabol_common.Ast.AEOperand (Cabol_common.Ast.OpFunctionCall _ as op)
        when k = KBool ->
          Some (Cabol_common.Ast_pp.show_operand op)
      | _ -> None
    in
    match side left lk with Some s -> Some s | None -> side right rk
  in
  match bool_call_source with
  | Some src -> Printf.sprintf "hint: write IF %s" src
  | None when lk = KUtxo || rk = KUtxo ->
      "hint: compare two UTXO references or two non-UTXO values"
  | None when lk = KBool || rk = KBool ->
      "hint: compare two numbers or two Bools"
  | None -> cbl67_hint left lk right rk

(** CBL-67 extension (user decision 2026-10-27): Bool and UTXO
    references are definite kinds of their own — a Bool compared with
    a number, or a UTXO reference compared with a non-UTXO value, is
    a compile error on the Cardano target, at every comparison
    position the classic check covers (the CondCompare arm calls this
    right after it). Sides denoting run-time Data stay lenient (the
    same [KUnknown] rule); in particular a UTXO reference compared
    with a LINKAGE DATA item keeps today's PEqualsData behavior.
    Located like the classic check (at the non-integer side: X5 keeps
    the operand span). R1: recorded, not raised — the final phase
    raises the first recorded refusal only after the whole lowering
    succeeds, so any other compile error wins. Called after both
    comparison sides are lowered, so every error the lowering raises
    for those sides (CBL-74 in a FUNCTION argument, purpose gates, the
    txoutref ordering gate) fires first. No-op when CBL-57 is
    inactive. *)
let check_cbl67_bool_utxo ctx left right =
  if ctx.cbl57_active then (
    (* R2: the comparison read site (same as the classic check). *)
    let li = lane38_compare_info ~site:`Compare ctx left
    and ri = lane38_compare_info ~site:`Compare ctx right in
    match (li.kind, ri.kind) with
    | (KBool, (KInt | KBytes)) | ((KInt | KBytes), KBool)
    | (KUtxo, (KInt | KBytes | KBool)) | ((KInt | KBytes | KBool), KUtxo) ->
        let loc = if li.kind = KInt then right.loc else left.loc in
        Utils.lane38_record loc "CBL-67"
          (Printf.sprintf "cannot compare %s with %s\n%s"
             (describe_cbl67_l38_side ctx left li)
             (describe_cbl67_l38_side ctx right ri)
             (cbl67_l38_hint left right li.kind ri.kind))
    | _ -> ())

(** M3 (lane 36 R7, controller decision M3): the element declaration
    a subscripted MOVE destination writes — the same shared element
    resolution the subscripted write path's storage comes from
    ([lane37_element_desc] over the array/field name), never a
    separate name scan. [None] when the write path resolves no single
    declaration: REDEFINES aliases ([R_redefines] reads an extraction,
    not an element), override-held aliases and linkage/unknown
    holdings ([lane37_element_desc] is silent there), and
    multiply-bound names (lane 29 keeps the pre-lane-29 term there —
    [is_cbl62_exempt]). *)
let move_dest_element_desc ctx destop name =
  if is_cbl62_exempt ctx name then None
  else lane37_element_desc ctx destop name

(** CBL-68 (user decision 2026-10-27): declared PIC width in bytes.
    Moved verbatim from [check_pic_value_mismatch] in Transform (only
    the location argument changed shape: the entry's loc is passed
    directly) so the VALUE rule and the MOVE-literal rule share one
    implementation. *)
let pic_display_width name pic loc =
  (* Lane 45: the repetition form covers every alphanumeric spelling
     the lexer accepts (X/x/9/A/a); omitting A made every non-empty
     VALUE on PIC A(n) a spurious width refusal reporting "(1
     bytes)"). *)
  let re = Str.regexp "^\\([Xx9Aa]\\)(\\([0-9]+\\))$" in
  if Str.string_match re pic 0 then
    (* CU-130 same-class guard (residual-closure R1, 2026-10-07): the
       picture repetition count is an integer spelled in the source,
       and a run beyond the 63-bit bound used to die in an uncaught
       [int_of_string] Failure — the same defect class as the CU-130
       literal crash. Located refusal instead, on the same symmetric
       +/- (2^62-1) bound the lexer enforces for integer literals
       (src/parser/lexer.mll). *)
    match int_of_string_opt (Str.matched_group 2 pic) with
    | Some w -> w
    | None ->
        Error.raise_located (Some loc)
          (Printf.sprintf
             "%s declared as PIC %s: picture repetition count is out \
              of range (integer literals are bounded by \
              +/- (2^62-1) = 4611686018427387903 on the 63-bit \
              integer path); use a count inside that range"
             name pic)
  else
    (* Lane 45: an alphabetic position counts whether it is spelled X
       or A (either case); omitting A made every non-empty VALUE on
       PIC A(n) a spurious width refusal reporting "(1 bytes)"). *)
    let n =
      String.fold_left
        (fun acc c ->
          if c = 'X' || c = 'x' || c = '9' || c = 'A' || c = 'a' then
            acc + 1
          else acc)
        0 pic
    in
    max 1 n

(** CBL-68 (user decision 2026-10-27, enforced lane 36 R2, lane 36
    R5): a MOVE literal whose length differs from the destination
    PIC X width is a compile error on the Cardano target. Mirrors
    the VALUE-width rule's exemptions (an empty literal and SPACES
    pass — SPACES parses to the empty literal; hex literals count
    decoded bytes since [literal] is already decoded). Only
    alphanumeric (PIC X/A) destinations are checked: a numeric
    destination with an alphanumeric literal is already refused by
    the semantic check (TYPE003), so there is no accepted program
    the width rule would additionally guard there. Only literal
    sources are checked; MOVE of a variable is unchanged. Located
    at the MOVE literal's span. No-op when CBL-57 is inactive
    (non-Cardano target).

    Round 5 (controller decision fecheck-r5 C1): the destination's
    DECLARED picture width decides, never the run-time kind — the
    destination is resolved by lane 37's shared resolution
    ([resolve_operand_decl], the storage the lowering writes, via
    [lowered_desc_of_decl]) and refused when it is an elementary
    (no subordinate DATA items, no OCCURS) PIC X(W) item whose
    width differs from the literal's length. The KUnknown-is-lenient
    rule applies to CBL-66 and CBL-67 only. Tables, groups and
    non-WS reads (linkage, SELECT, faults) resolve to no such
    description and stay silent, preserving the CBL-62/CBL-57
    precedence pins. Round 6: the descriptor is the lowering's own
    record ([lowered_desc_of_decl]) — an alias or group-REDEFINES-leaf
    destination is judged by the alias/leaf picture the lowering
    writes through, and a non-WS local (MAP/loop binder, script
    parameter) with a WS homonym resolves to no description, never
    the homonym's width.

    Round 7 (controller decisions M2/M3): for an unsubscripted
    destination the MOVE arm calls this only after the
    destination's higher-precedence refusals (CBL-57 at the top,
    then the CBL-62 binding-kind and group checks), so a table
    destination never reaches the width comparison — and the scalar
    gate above re-states (never re-derives) that verdict. A
    subscripted destination is judged by its element declaration
    ([move_dest_element_desc]), refusing a width-mismatched literal
    on the element exactly like the VALUE rule does. *)
let check_move_literal_width ctx src dest =
  if ctx.cbl57_active then
    match src.node, dest with
    | ( OpLiteral s,
        (( OpIdentifier name | OpQualified (name, _)
         | OpQualifiedMulti (name, _) | OpArrayAccess (name, _)
         | OpQualifiedArray (name, _, _) ) as destop) )
      when String.length s > 0 -> (
        (* M3: a subscripted destination writes one element — judge
           the element declaration the write resolves
           ([move_dest_element_desc]), not the whole table. Every
           other shape judges the destination's own declaration, as
           before. *)
        let desc =
          match destop with
          | OpArrayAccess (arr, _) -> move_dest_element_desc ctx destop arr
          | _ ->
              lowered_desc_of_decl ctx destop
                (resolve_operand_decl ctx destop)
        in
        (* M2/N2: scalar-ness comes from the lowering's own data —
           the same data the CBL-62 destination checks in the MOVE arm
           just consumed (binding kind plus group scan): a table
           destination already raised there, so reaching this call
           through that arm means scalar. N2 (round 8): an alias or
           group-REDEFINES-leaf destination (directly, or held through
           a flow-local override) is scalar only when the lowering's
           own REDEFINES record ([redefines_info], from the own-alias
           map or [build_group_redefines_map]) says it carries no
           OCCURS of its own ([redef_occurs = None],
           [redef_occurs_dynamic = false]) — and the resolved
           description carries no children. No record (a non-REDEFINES
           resolution) or a table record keeps this gate silent, and
           the outcome is then L37F's. In particular the synthesized
           alias record's [occurs = None] is never read as a scalar
           fact here — never a name scan. A subscripted destination is
           scalar exactly when the element resolution above found its
           (scalar-shaped) element. *)
        let redef_record_scalar
            (info : Redefines_types.redefines_info) =
          match info.redef_occurs, info.redef_occurs_dynamic with
          | None, false -> (
              match desc with
              | Some d when not (has_data_children d) -> true
              | _ -> false)
          | _ -> false
        in
        (* [Some] when the destination resolves through the
           lowering's own REDEFINES record (directly, or held through
           a flow-local override): the record's OCCURS fact decides.
           [None] otherwise — the resolved description's own OCCURS
           fact decides, as before (override-held WS items keep the
           old test). *)
        let redefines_scalar () =
          match resolve_operand_decl ctx destop with
          | D_bare (R_redefines info) -> Some (redef_record_scalar info)
          | D_bare (R_override _) -> (
              match operand_field_name destop with
              | None -> None
              | Some held -> (
                  match override_holding_of ctx held with
                  | H_alias { info; _ } -> Some (redef_record_scalar info)
                  | _ -> None))
          | _ -> None
        in
        let scalar =
          match destop with
          | OpArrayAccess _ -> (
              match desc with Some _ -> true | None -> false)
          | _ -> (
              match redefines_scalar () with
              | Some s -> s
              | None -> (
                  match desc with
                  | Some d
                    when (not (has_data_children d))
                         && d.occurs = None && (not d.occurs_dynamic) ->
                      true
                  | _ -> false))
        in
        match (desc, scalar) with
        | (Some d, true) -> (
            match d.picture with
            | Some pic when lane37_pic_is_alpha pic ->
                let w = pic_display_width name pic src.loc in
                let n = String.length s in
                if w <> n then
                  Error.raise
                    (Error.StringRule
                       ( src.loc,
                         "CBL-68",
                         Printf.sprintf
                           "literal is %d bytes but %s is PIC %s; use a \
                            %d-byte literal or PIC X(%d)"
                           n name pic w n ))
            | _ -> ())
        | _ -> ())
    | _ -> ()

(** Lane 37 round 8 (controller decision 2a), round 11: pre-pass
    observation point — resolve each requested name with the real
    pre-pass context (after the fixpoint) and print. Called once per
    compilation from [Transform.transform_program]; stderr only,
    never the term. Identifier operands are additionally observed
    at their real use sites by the hook in [operand_runtime_kind]
    (those lines must agree); element operands are classified by
    the same function from the pre-pass point (their branch
    consults the context — table proof and element picture);
    literals and builtins never reach the classifier during
    lowering — their branches ignore the context by construction. *)
let lane37_debug_emit_prepass ctx =
  match Lazy.force lane37_debug_names with
  | None -> ()
  | Some names ->
      List.iter
        (fun name ->
          let op = lane37_debug_operand_of_name name in
          lane37_debug_print name (operand_runtime_kind ctx op))
        names

(** True iff the lowering's own read of the linkage-shaped [decl]
    of [id] binds a Data value: a direct LINKAGE field access, or a
    linkage-leaf read-cache variable (the cache TLet holds the field
    chain's value). A non-cache shadowing local (a threaded
    paragraph parameter, accumulator or binder of the same name)
    already holds the unwrapped native — the budget-0 call
    threading unwraps linkage arguments at the call site (the
    [__cabol_perf_uw_] binders) — so no unwrap there. Shared by the
    LENGTH OF run-time byte-length lowering and (through
    [lane37_source_needs_unwrap]) the numeric STRING-source
    unwrap rule, so the two cannot drift apart. *)
let lane37_linkage_read_is_data ctx id decl =
  match decl with
  | D_bare (R_linkage _) -> true
  | D_bare (R_override _) -> (
      match override_holding_of ctx id with
      | H_linkage_item _ ->
          Option.is_some (lane37_cached_linkage_base ctx id)
      | H_ws_item _ | H_alias _ | H_other -> false)
  | _ -> false

(** Lane 37 round 7 (controller decision 5): true iff binding the
    operand [op] as a numeric STRING source must [PUnIData]-unwrap
    the read term first. The read term is Data (not a native
    integer) exactly for LINKAGE reads and the linkage-leaf read
    caches ([lane37_linkage_read_is_data]); identity locals over WS
    items (accumulators, carrying the unwrapped native — the F3
    rule) and WS bindings need no unwrap. Gated by the single kind
    answer: only an [Int]-classified read unwraps. *)
let lane37_source_needs_unwrap ctx op =
  if operand_runtime_kind ctx op <> `Int then false
  else
    match resolve_operand_decl ctx op with
    | D_bare (R_linkage _) | D_linkage_qual _ -> true
    | D_bare (R_override _) as decl -> (
        match operand_field_name op with
        | None -> false
        | Some name -> lane37_linkage_read_is_data ctx name decl)
    | _ -> false

(** The LINKAGE declaration chain a LENGTH OF measurement reads
    (round 12, controller decision F2): the resolved linkage chain
    for a linkage-shaped read — directly, or through a carrying
    override holding the linkage datum (identity accumulator or
    linkage-leaf read cache, by the same base rule as
    [lane37_linkage_int_width]). [None] for WS/alias/other
    resolutions, or when the chain no longer walks (the lowering
    raises its own diagnostic there). *)
let lane37_measured_linkage_chain ctx id decl =
  let of_result field result =
    match linkage_result_chain ctx field result with
    | Some ((_ :: _) as chain) -> Some chain
    | _ -> None
  in
  match decl with
  | D_bare (R_linkage result) -> of_result id result
  | D_bare (R_override _) -> (
      match override_holding_of ctx id with
      (* F3: a datum holding threads the datum itself (identity
         accumulator or read cache over a LINKAGE leaf), so the
         read binds the datum's own chain — no base indirection. *)
      | H_linkage_item datum -> lane37_datum_chain ctx datum
      | H_ws_item _ | H_alias _ | H_other -> None)
  | _ -> None

(** Lane 45 R2: [LENGTH OF] a scalar WS USAGE BINARY/DATA numeric
    item that holds an integer is a located CBL-79 compile error on
    the Cardano target (the Midnight lowering is untouched) — CABOL
    does not model binary storage width, so neither the DISPLAY
    digit width nor a byte count can stand. Located at the operand
    through [length_operand_loc]. *)
let refuse_binary_data_length_of ctx expr kind ws_desc =
  if ctx.cbl57_active then (
    match ws_desc with
    | Some d when ws_desc_is_binary_data_int d && kind = `Int -> (
        match d.picture with
        | Some pic ->
            let usage =
              match d.usage with Some Binary -> "BINARY" | _ -> "DATA"
            in
            Error.raise
              (Error.StringRule
                 ( length_operand_loc expr (),
                   "CBL-79",
                   Printf.sprintf
                     "LENGTH OF %s is a USAGE %s integer (PIC %s); CABOL \
                      does not model binary storage width"
                     d.name usage pic ))
        | None -> ())
    | _ -> ())

(** Lane 37 LENGTH OF lowering for [AELengthOf] (rounds 4+7).
    [ws_desc] is the resolved WS description ([None] keeps today's
    lowering for linkage and undeclared names — the D5 linkage
    rule resolves those at the [AELengthOf] site instead),
    [read_scalar] lowers the operand for the PIC X run-time-length
    path, and [list_name] is the variable the list-count path
    measures.

    Order (controller decision, round 4): a table (any OCCURS item,
    group or elementary) keeps the base list count; CBL-71 applies
    only to a group item WITHOUT OCCURS (an 88 child is not a
    group); then the scalar rules. Round 7 (controller decision
    1): a WS PIC 9(n)/S9(n) scalar is the compile-time constant n
    only when the lane-37 kind answer is [Int] (proven through the
    write fixpoint); an unproven numeric scalar keeps the
    list-count lowering (base behavior — the base faults there).
    Round 11 (controller decision B1): [kind] is the single kind
    answer for the measured operand — only a proven [Bytes] answer
    gives the run-time byte length; PIC 9(n)/S9(n) gives n only
    when the storage is proven [Int]; a proven [List] gives the
    count; [Unknown] gives exactly the base term (the list-count
    lowering). REDEFINES aliases keep today's list-count lowering
    exactly (base behavior, byte-identical). *)
let lower_length_of ctx expr kind ws_desc read_scalar list_name =
  (* The CBL-71 group arm is the shared [refuse_group_length_of]
     (round 5, controller decision fecheck-r5 C2) — the pre-pass calls
     the same arm, never a second copy. *)
  refuse_group_length_of expr ws_desc;
  (* Lane 45 R2: after CBL-71 (disjoint: groups vs BINARY/DATA
     integer scalars). *)
  refuse_binary_data_length_of ctx expr kind ws_desc;
  let ws_pic_x_scalar =
    match ws_desc with
    | Some d
      when (not (has_data_children d))
           && d.occurs = None && (not d.occurs_dynamic)
           && d.redefines = None && d.map_of = None
           && (not d.optional_item)
           && (match d.usage with None | Some Display -> true | _ -> false)
      -> (
        match d.picture with
        | Some pic
          when String.contains pic 'X' || String.contains pic 'x'
               || String.contains pic 'A' || String.contains pic 'a' ->
            true
        | _ -> false)
    | _ -> false
  in
  (* B1: the compile-time width applies only to a proven [Int]
     answer on a numeric picture; only a proven [Bytes] answer on
     an alphanumeric scalar takes the run-time byte-length path.
     Anything else (a proven [List], an [Unknown] storage) keeps
     the list-count lowering — exactly the base term. *)
  let ws_pic9_width =
    match ws_desc with
    | Some d when kind = `Int -> (
        match d.picture with
        | Some pic -> Some (Redefines_utils.pic_length pic)
        | None -> None)
    | _ -> None
  in
  (match ws_pic9_width with
   | Some n -> mk_value (VInt n)
   | None ->
       if kind = `Bytes && ws_pic_x_scalar then
         let k = fresh_cont "len" in
         let len_result = fresh_var "len_result" in
         let v = fresh_var "len_bs" in
         TLetCont (k, [len_result], TVar len_result,
           TLet (v, read_scalar (),
             TPrimApp (PLengthOfByteString, [TVar v], k)))
       else begin
         (* Lane 69 r8 (review r7 gap probes length-of-inline-bad,
            length-of-para-bad): the list-count lowering references
            the list by name without resolving it, so a case-only
            operand died as an unlocated BE-CPS-WF while r7-head
            refused it located at the operand. An undeclared LENGTH
            OF operand is an unresolved read: record its identifier
            token's span (rule FIX-5) so the post-splice walk sees
            it. Declared operands resolve exactly or through the kept
            checks and never become candidates. *)
         let length_use_seq =
           match
             resolve_operand_decl ctx (OpIdentifier list_name)
           with
          | D_bare R_unknown ->
              (* Lane 69 r9, rule FIX-5: record the identifier
                 token's span, not the expression's — the use is
                 the source operand. Fall back to the expression
                 span only when the parser recorded nothing. *)
              let op_loc =
                match resolve_id_loc ctx list_name with
                | Some l -> l
                | None -> length_operand_loc expr ()
              in
              let stmt_loc =
                match !Utils.current_stmt_loc with
                | Some l -> l
                | None -> dummy_loc
              in
              Some (Utils.cbl84_record_use ~occ:(Utils.occ_id_of ctx.occ_identities list_name) list_name op_loc stmt_loc)
          | _ -> None
         in
         let k = fresh_cont "len" in
         let len_result = fresh_var "len_result" in
         TLetCont (k, [len_result], TVar len_result,
           Transform_v3_helpers.with_iter_list ctx list_name (fun list_var ->
             let reader = TVar list_var in
             (* Lane 69 r9, rule 1: the list-count lowering reads
                through a generated alias, so the post-splice walk
                cannot see the source reference — tag the reader
                leaf with the use's identity. *)
             (match length_use_seq with
             | Some q -> Utils.cbl84_tag_occ reader q
             | None -> ());
             TPrimApp (PListLength, [reader], k)))
       end)

(** Transform an identifier to its CPS term AND the kind of the
    binding the read uses — ONE DERIVATION (R5 round-5, round 9: the
    match is on the shared [resolve_operand_decl] value, which is
    [D_bare] of [resolve_bare_decl] for identifiers): every branch
    computes the kind from the same resolution value it builds the
    term from. Element-position callers
    ([transform_operand]'s [OpIdentifier]/[OpQualified]/
    [OpQualifiedMulti] arms) decide CBL-62 from the returned kind, so
    no second classification pass can miss a binding form:
    - [R_override]: the kind recorded with the override when installed
      (iteration binders hold [K_element]; accumulators, caches and
      function parameters hold the shadowed binding's kind).
    - [R_redefines]: the base's kind when the window covers the whole
      field (the term IS the base term — a full-width alias of a
      table reads the table); [K_element] when
      [generate_numeric_extraction] narrows the value.
    - [R_script_param]: [K_unknown] (never refuses).
    - [R_linkage]: the kind of the resolved chain (exploded roots are
      tables).
    - [R_select]: [K_element] — every SELECT form binds one scalar.
    - [R_ws]: the kind of the binding [lookup_var] returns, exempting
      the arm TLet's scalar shadow exactly when the read uses it.
    - [R_unknown]: [K_unknown] (never refuses).
    Multiply-bound names return [K_unknown] with the same term (the
    single-binding filter). *)
(* Lane 69 r7: operand and enclosing-statement spans for an
   unbound-name read emission (plain comment: the doc above documents
   [transform_identifier], which this helper serves). *)
let cbl84_unbound_spans ctx ?loc id =
  let op_loc =
    match loc with
    | Some l -> l
    | None -> (
        match resolve_operand_loc ctx (Cabol_common.Ast.OpIdentifier id) with
        | Some l -> l
        | None -> (
            match !Utils.current_stmt_loc with
            | Some l -> l
            | None -> dummy_loc))
  in
  let stmt_loc =
    match !Utils.current_stmt_loc with
    | Some l -> l
    | None -> dummy_loc
  in
  (op_loc, stmt_loc)

let rec transform_identifier ?(skip_cbl77 = false) ?loc ctx id =
  (* CBL-77 (decision A4): an ambiguous bare reference is refused here
     — before every other check on the same reference — at every
     lowering path that resolves it. Loop-accumulator plumbing reads
     ([make_accumulator_init]) pass [~skip_cbl77:true]: the name is a
     compiler-generated read of a value the loop body writes, and
     every body-write site already checks that name in its own
     (binder-aware) context; checking the plumbing read as well would
     only preempt that located refusal with an outer-context one. *)
  (if not skip_cbl77 then check_cbl77_bare ctx id);
  require_scriptinfo_name_purpose ctx id;
  let term, kind =
    match
      resolve_operand_decl ctx (Cabol_common.Ast.OpIdentifier id)
    with
    | D_bare rd -> (
        match rd with
          | R_override (local, kind) ->
              (* Lane 69 r9 FIX-1: a re-lowered shared body binds
                 as a parameter what stage 1 saw unbound. The
                 rebuilt leaf is the same source occurrence, so it
                 carries the same identity (exact spelling and
                 operand span — never a spelling lookup). The
                 post-splice walk then sees the body occurrence in
                 its own scope even though the sharing lambda binds
                 it exactly. *)
              let v = mk_var local in
              let op_loc, _ = cbl84_unbound_spans ctx ?loc id in
              (match Utils.cbl84_find_use_exact ~occ:(Utils.occ_id_of ctx.occ_identities id) id op_loc with
              | Some q -> Utils.cbl84_tag_occ v q
              | None -> ());
              (v, kind)
          | R_redefines redef_info ->
              let base_term, base_kind =
                transform_identifier ~skip_cbl77 ctx redef_info.base_field
              in
              if redefines_window_is_whole redef_info then
                (base_term, base_kind)
              else
                ( generate_numeric_extraction base_term
                    (redefines_base_total_len redef_info)
                    redef_info.offset redef_info.length,
                  K_element )
          | R_script_param name ->
              (* SCRIPT-PARAMETERS binders (CBL-41): the reference IS the
                 leading lambda binder — its raw Plutus Data value was applied
                 at compile time from the deployment sidecar (SUB-PARAM-1), so
                 there is no ctx path to select. Resolution finds the declared
                 binder name case-insensitively; a case-variant reference is
                 refused as CBL-84 by the seam checks before lowering. The
                 parse refuses any collision with LINKAGE/WS names, so this
                 branch cannot shadow field resolution of an existing form. *)
              (mk_var name, K_unknown)
          | R_linkage result ->
              r1_reject_linkage_read ctx id;
              ( field_access_from_result ctx result,
                kind_of_linkage_result ctx id result )
          | R_select _ ->
              (* SELECT wrappers sit inside the WS TLets, so the read binds
                 the scalar the SELECT clause bound — [lookup_var] is the
                 identity fallback through the lowering, hence the spelling
                 the read carries. Same term the old WS fallthrough built. *)
              (mk_var (lookup_var ctx id), K_element)
          | R_ws chain -> (
              reject_r1_ledger_fallback ctx id;
              match List.rev chain with
              | last :: _
                when
                  last.Cabol_common.Ast.name <> id
                  && exact_counter_visible ctx id ->
                  (* Lane 69 r18 (a): a case-only WS read spelled
                     exactly like a visible VARYING counter. The
                     declaration-side check stayed silent for the
                     counter (user decision 2026-11-12), but the
                     lowering binds the WS item — the emitted free
                     variable dies unlocated in the backend on both
                     compilers where the flow does not carry the
                     counter. Record and tag exactly like an unbound
                     read so the lowering's own post-splice scope
                     check settles it (refusal where the flow does
                     not carry; silence where the flow binds the
                     counter exactly, as today). *)
                  let op_loc, stmt_loc = cbl84_unbound_spans ctx ?loc id in
                  let q =
                    Utils.cbl84_record_use
                      ~occ:(Utils.occ_id_of ctx.occ_identities id)
                      id op_loc stmt_loc
                  in
                  let v = mk_var (lookup_var ctx id) in
                  Utils.cbl84_tag_occ v q;
                  (v, kind_of_ws_chain ctx id chain)
              | _ ->
                  (mk_var (lookup_var ctx id), kind_of_ws_chain ctx id chain)
              )
          | R_unknown ->
              reject_r1_ledger_fallback ctx id;
              (* Lane 69 r9, rule 1: record the unbound-name emission
                 for the post-splice scope check and tag the emitted
                 leaf with its occurrence identity (the record
                 sequence). Pasted bodies share this leaf, so every
                 paste carries the identity with no copy step. *)
              let op_loc, stmt_loc = cbl84_unbound_spans ctx ?loc id in
              let q = Utils.cbl84_record_use ~occ:(Utils.occ_id_of ctx.occ_identities id) id op_loc stmt_loc in
              let v = mk_var (lookup_var ctx id) in
              Utils.cbl84_tag_occ v q;
              (v, K_unknown)
      )
    | D_linkage_qual _ | D_ws_qual _ | D_fault_field_not_found _
    | D_fault_unresolved _ ->
        (* Impossible: [OpIdentifier] always resolves [D_bare]. *)
        reject_r1_ledger_fallback ctx id;
        (mk_var (lookup_var ctx id), K_unknown)
  in
  (term, filter_cbl62_kind ctx id kind)


(** Transform operand to CPS term.

    [~whole] marks a whole-value read (see [whole_reason]); [None]
    (the default) is an element read, and an unsubscripted table-field
    reference there is a located compile error. [~loc] carries the
    reference's own span when the caller has one (an expression span
    or a recorded operand span); element-position refusals report it,
    falling back to the enclosing statement span. Every other caller
    takes the default element read at the statement span. *)
and transform_operand ?(whole = None) ?loc ctx op =
  (* CBL-62 locations (round-3 finding 7): an explicit caller span
     wins; otherwise the operand's own recorded span (which also
     covers operands on continuation lines); otherwise the enclosing
     statement span. Term construction never reads [loc]. *)
  let loc =
    match loc with
    | Some _ -> loc
    | None -> resolve_operand_loc ctx op
  in
  (* CBL-77 (decision A4): an ambiguous reference is refused here —
     before the CBL-62/dispatch checks below that consult the same
     resolution. *)
  check_cbl77_operand ctx ?loc op;
  match op with
  | OpIdentifier id ->
      (* CBL-62: an unsubscripted table-field reference at an element-value
         position is a located compile error, decided from the kind
         the call that produced the term returns. Subscripted reads
         ([OpArrayAccess]/[OpQualifiedArray]) and the bespoke
         whole-table positions above never pass through this arm. *)
      (* Lane 69 r7: pass the operand span so the unbound-name record
         carries the reference position. *)
      let term, kind = transform_identifier ?loc ctx id in
      (if whole = None then refuse_returned_kind ctx ?loc id kind);
      term
  | OpLiteral s ->
      (* CABOL alphanumeric literals ("hello", etc.) map to UPLC
         bytestrings. STRING / UNSTRING and other byte-oriented
         operations expect a bytestring on the operand side, and the
         legacy VString path was the source of "Expected bytestring
         constant" type mismatches at runtime. *)
      mk_value (VByteString (Bytes.of_string s))
  | OpInteger n -> mk_value (VInt n)
  (* Lane 86 r29 (ADDENDUM 17(1)): a decimal literal lowers to its
     scaled integer value; the scale travels separately (see
     [lane86_operand_scale]) so operands align on the decimal
     point. *)
  | OpDecimal (v, _) -> mk_value (VInt v)
  | OpBool b -> mk_value (VBool b)
  | OpArrayAccess (arr, indices) -> (
      (* MAP-OF dispatch (#163): if [arr] was declared with a
         MAP-OF KEY-TYPE TO VALUE-TYPE clause, the parenthesised
         indices are a KEY lookup, not OCCURS positional access.
         Emit a fix-combinator walker that scans the map's
         entries, returning the matching value (or runtime error
         on a missing key). Key lifting and value unwrap are
         driven by the declared key/value types. *)
      match List.assoc_opt arr ctx.map_fields with
      | Some md ->
          let key_op = match indices with
            | [k] -> k
            | _ ->
                Error.raise (UnsupportedPattern
                  "MAP-OF lookup currently requires exactly one \
                   key argument")
          in
          let map_term = fst (transform_identifier ctx arr) in
          let raw_key  = transform_operand ctx key_op in
          (* Lift the key operand to Data. Skip the lift if the
             operand is already-Data (LINKAGE field, CURRENT-*,
             data-bound name); the same already_data check used by
             lift_operand_to_data, repeated here because that
             function is defined later in this file and the let-rec
             chain doesn't include it. *)
          let key_already_data =
            match key_op with
            | Cabol_common.Ast.OpIdentifier id ->
                id = "CURRENT-POLICY-ID"
                || id = "CURRENT-SPENDING-UTXO"
                || id = "CURRENT-CERTIFICATE"
                || id = "CURRENT-STAKE-CRED"
                || id = "CURRENT-VOTER"
                || id = "CURRENT-PROPOSAL"
                || Utils.is_data_bound id
                || List.mem id ctx.select_utxo_names
                || List.mem id ctx.select_script_names
                || List.mem id ctx.linkage_param_names
                || Field_resolver.find_field_hierarchical
                     ctx.linkage_records ctx.linkage_param_names id <> None
                   && not (is_value_override ctx id)
            | Cabol_common.Ast.OpQualified (field, record) ->
                Field_resolver.resolve_qualified_field
                  ctx.linkage_records ctx.linkage_param_names field [record]
                <> None
            | Cabol_common.Ast.OpQualifiedMulti (field, records) ->
                Field_resolver.resolve_qualified_field
                  ctx.linkage_records ctx.linkage_param_names field records
                <> None
            | Cabol_common.Ast.OpArrayAccess _ -> true
            | _ -> false
          in
          let key_data =
            if key_already_data then raw_key
            else
              let lift_op = match md.key_type with
                | MapBytestring -> PBData
                | MapInteger -> PIData
                | MapData -> PBData  (* unreachable for well-typed *)
              in
              let lifted = fresh_var "mapk" in
              bind_primop lift_op [raw_key] lifted (TVar lifted)
          in
          let walker_fn = fresh_var "map_walker" in
          let entries_var = fresh_var "map_entries" in
          let lst_param = fresh_var "mw_lst" in
          let key_param = fresh_var "mw_key" in
          let k_null = fresh_cont "mw_null" in
          let null_result = fresh_var "mw_null_r" in
          let k_head = fresh_cont "mw_head" in
          let k_eq   = fresh_cont "mw_eq"   in
          let k_tail = fresh_cont "mw_tail" in
          let k_kdata = fresh_cont "mw_kd" in
          let k_vdata = fresh_cont "mw_vd" in
          let is_null = fresh_var "mw_isnull" in
          let head_val = fresh_var "mw_head" in
          let entry_k = fresh_var "mw_ek" in
          let entry_v = fresh_var "mw_ev" in
          let is_eq = fresh_var "mw_iseq" in
          let tail_val = fresh_var "mw_tail" in
          (* DEF-B-09: freshen the self binder and the zero constant
             binder — literal names are capturable by user variables. *)
          let self_v = fresh_var "self" in
          let zero_v = fresh_var "zero" in
          let check_body =
            TLetCont (k_null, [null_result], TVar null_result,
              TLet (is_null, TPrimApp (PListLength, [TVar lst_param], k_null),
                TIf (
                  TLet (zero_v, mk_value (VInt 0),
                    TPrimApp (PEq, [TVar is_null; TVar zero_v], k_null)),
                  TError "MAP key not found",
                  TLetCont (k_head, [head_val],
                    TLetCont (k_kdata, [entry_k],
                      TLetCont (k_eq, [is_eq],
                        TIf (TVar is_eq,
                          TLetCont (k_vdata, [entry_v],
                            TVar entry_v,
                            TPrimApp (PSndPair, [TVar head_val], k_vdata)),
                          TLetCont (k_tail, [tail_val],
                            TApp (TVar walker_fn,
                              [TVar tail_val; TVar key_param]),
                            TPrimApp (PTailList, [TVar lst_param], k_tail))),
                        TPrimApp (PEqualsData,
                          [TVar entry_k; TVar key_param], k_eq)),
                      TPrimApp (PFstPair, [TVar head_val], k_kdata)),
                    TPrimApp (PHeadList, [TVar lst_param], k_head)))))
          in
          let walker_fix =
            TApp (mk_value (VBuiltin "fix"), [
              TApp (mk_value (VBuiltin "lambda"), [
                TVar self_v;
                TApp (mk_value (VBuiltin "lambda"), [
                  TVar lst_param;
                  TApp (mk_value (VBuiltin "lambda"), [
                    TVar key_param;
                    TLet (walker_fn, TVar self_v, check_body)])])])])
          in
          (* The walker returns the matching SndPair as raw Data.
             Consumers (CondCompare, COMPUTE, MOVE) already apply
             the right unwrap via is_linkage_field_expr — which
             returns true for any AEOperand(OpArrayAccess) and
             routes through maybe_unwrap_int / maybe_unwrap_bs.
             Trying to unwrap here too would double-unwrap. *)
          let _ = md.value_type in
          bind_primop PUnMapData [map_term] entries_var (
            TLet (walker_fn, walker_fix,
              TApp (TApp (TVar walker_fn, [TVar entries_var]),
                            [key_data])))
      | None ->
      match Field_resolver.find_occurs_descent
              ctx.linkage_records ctx.linkage_param_names arr with
      | Supported ({ steps = [ Field_resolver.Field _ ]; _ } as occurs_info) ->
          (* Lane 70: the direct-child lowering lives in
             [lower_direct_occurs_child], shared with the qualified
             read of the same declaration. *)
          lower_direct_occurs_child ctx arr indices occurs_info
      | Supported occurs_info ->
          (* Lane 64: the leaf sits under intermediate groups below
             the OCCURS table (or under nested OCCURS tables): index
             the table, then walk the groups to the leaf. Shared with
             the shared-PERFORM function bodies, which lower through
             this same [transform_operand]. *)
          transform_nested_occurs_read ?loc ctx arr indices occurs_info
      | Unsupported msg ->
          raise_cbl82 ctx ?loc msg;
          (* Defensive: the CBL-82 gate is Cardano-only; on other
             targets keep a failing term rather than the old fault. *)
          TError "CBL-82: unsupported OCCURS descent"
      | No_occurs_above ->
          (* Lane 70: the flat lowering lives in
             [lower_flat_occurs_element], shared with the qualified
             read of a WORKING-STORAGE declaration. *)
          lower_flat_occurs_element ctx arr indices)
  | OpQualified (field, record) -> (
      (* The shared operand resolution: the term, the CBL-62 kind
         and the classifiers all see the same declaration. *)
      match resolve_operand_decl ctx op with
      | D_linkage_qual result ->
          r1_reject_linkage_read ctx (field ^ " OF " ^ record);
          (* CBL-62: an unsubscripted LINKAGE table-field read is
             refused here too, decided from the kind of the same
             resolution the read uses (an unsubscripted LINKAGE table
             read is CBL-62; CBL-57 covers writes only). *)
          (if whole = None then
            refuse_returned_kind ctx ?loc field
              (kind_of_linkage_result ctx field result));
          field_access_from_result ctx result
      | D_ws_qual chain ->
          (* [D_ws_qual]: the chain the C1 rule resolves (the unique
             declaration whose ancestors contain the qualifiers). The
             read binds the top's qualified binding
             ([Transform_perf.build_var_init_list] emits [top_q_field]
             for every item at depth >= 2 under a top-level group):
             for a top-anchored reference the top is the authored
             qualifier; for a middle qualifier the top is the matching
             declaration's outermost group. The kind comes from the
             same chain the read binds. *)
          let top_name, leaf_name =
            match chain with
            | top :: _ -> (
                match List.rev chain with
                | last :: _ -> (top.name, last.name)
                | [] -> (record, field))
            | [] -> (record, field)
          in
          let term, kind =
            ( mk_var (Transform_perf.qualified_field_name top_name leaf_name),
              (if is_cbl62_exempt ctx field then K_unknown
               else kind_of_mark (classify_chain chain)) )
          in
          (if whole = None then
            refuse_returned_kind ctx ?loc field kind);
          term
      | D_fault_field_not_found what ->
          (* DEF-B-12: the record exists but has no such field — a
             located diagnostic instead of a confusing downstream
             free-variable failure. *)
          let term, kind = (field_not_found_located what, K_unknown) in
          (if whole = None then
            refuse_returned_kind ctx ?loc field kind);
          term
      | D_fault_unresolved what ->
          (* C-1: [record] is a LINKAGE item below the 01 level and
             no declaration of [field] sits under it. Falling back
             to the bare name would read some other declaration. *)
          let term, kind = (qualification_unresolved what, K_unknown) in
          (if whole = None then
            refuse_returned_kind ctx ?loc field kind);
          term
      | D_bare _ ->
          (* Otherwise fall back to the bare identifier: the
             qualifier-dropping read binds the bare declaration. *)
          let term, kind = transform_identifier ctx field in
          (if whole = None then
            refuse_returned_kind ctx ?loc field kind);
          term)
  | OpQualifiedMulti (field, records) -> (
      (* The shared operand resolution: the term, the CBL-62 kind
         and the classifiers all see the same declaration. *)
      match resolve_operand_decl ctx op with
      | D_linkage_qual result ->
          r1_reject_linkage_read ctx
            (field ^ " OF " ^ String.concat " OF " records);
          (* CBL-62: decided from the kind of the same RESOLVED LINKAGE
             declaration the read uses, on every branch including
             LINKAGE. *)
          (if whole = None then
            refuse_returned_kind ctx ?loc field
              (kind_of_linkage_result ctx field result));
          field_access_from_result ctx result
      | D_fault_unresolved what ->
          (* The read falls back to the bare identifier for a
             non-LINKAGE multi-qualification only when no linkage
             guard fires; the guard fault raises here. *)
          qualification_unresolved what
      | D_ws_qual chain ->
          (* C1 multi-qualified WS read (e.g. [N OF A OF G]): the unique
             declaration whose ancestors contain the qualifiers. Binds
             the top's qualified binding (same top rule as the single
             arm above). *)
          let top_name, leaf_name =
            match chain with
            | top :: _ -> (
                match List.rev chain with
                | last :: _ -> (top.name, last.name)
                | [] -> (field, field))
            | [] -> (field, field)
          in
          let term, kind =
            ( mk_var (Transform_perf.qualified_field_name top_name leaf_name),
              (if is_cbl62_exempt ctx field then K_unknown
               else kind_of_mark (classify_chain chain)) )
          in
          (if whole = None then
            refuse_returned_kind ctx ?loc field kind);
          term
      | D_fault_field_not_found _ | D_bare _ ->
          (* CBL-62: the read below falls back to the bare identifier
             for a non-matching multi-qualification, so the term
             call returns the kind the check consumes. *)
          let term, kind = transform_identifier ctx field in
          (if whole = None then
            refuse_returned_kind ctx ?loc field kind);
          term)
  | OpQualifiedArray (field, record, indices) -> (
      (* Lane 70: a qualified subscripted read lowers exactly like the
         unqualified read of the declaration the qualifier selects (one
         lowering path; the resolver is lane 64's
         [find_occurs_descent_qualified]):
         - a blocked shape refuses with the same located CBL-82;
         - a single-step direct child of an OCCURS group (Q2) lowers
           through [lower_direct_occurs_child], shared with the
           unqualified read (the legacy anchored lowering faulted on
           the group list);
         - a multi-step nested descent lowers through
           [transform_nested_occurs_read], shared with the unqualified
           read (arity mismatches refuse CBL-82 there, as unqualified);
         - with no OCCURS above the qualifier-selected declaration: a
           LINKAGE flat leaf (Q1) lowers through
           [lower_flat_occurs_element_from] over the leaf's own
           anchored access chain (the legacy anchored lowering
           wrapped the record access in [TSelect], which codegen
           cannot resolve once the record-fields cache is
           installed); a WORKING-STORAGE item lowers through
           [lower_flat_occurs_element], shared with the unqualified
           read. The legacy anchored lowering is kept only for
           qualifier shapes that resolve to no declaration. *)
      match
        Field_resolver.find_occurs_descent_qualified
          ctx.linkage_records ctx.linkage_param_names field [ record ]
      with
      | Field_resolver.Unsupported msg ->
          raise_cbl82 ctx ?loc msg;
          TError "CBL-82: unsupported OCCURS descent"
      | Field_resolver.Supported
          ({ steps = [ Field_resolver.Field _ ]; _ } as occurs_info) ->
          lower_direct_occurs_child ctx field indices occurs_info
      | Field_resolver.Supported occurs_info ->
          transform_nested_occurs_read ?loc ctx field indices occurs_info
      | Field_resolver.No_occurs_above -> (
          match
            Field_resolver.resolve_qualified_field ctx.linkage_records
              ctx.linkage_param_names field [ record ]
          with
          | Some leaf_result ->
              (* Q1: the qualifier selects a LINKAGE flat leaf. Lower
                 exactly like the unqualified read of that declaration:
                 the leaf's own access chain (cache-aware, never a
                 [TSelect] over a cached record access) unwrapped and
                 indexed. The legacy anchored lowering is kept only
                 for shapes that resolve to no declaration. *)
              let leaf_term =
                field_access_from_result ctx leaf_result
              in
              let unwrapped = fresh_var "arr_unlist" in
              let leaf_list =
                bind_primop PUnListData [leaf_term] unwrapped
                  (TVar unwrapped)
              in
              lower_flat_occurs_element_from ctx leaf_list false indices
          | None -> (
              match ws_qualified_chain ctx record field with
              | Some _ -> lower_flat_occurs_element ctx field indices
              | None ->
                  legacy_flat_qualified_read ctx record field indices)))
  | OpFunctionCall (fname, args) as call_op ->
      (* FUNCTION fname(args) — pure-value operand form. COBOL's
         intrinsic-function shape, complementary to CALL (which
         models statement-level subroutines). The dispatch is
         case-insensitive and shares the underlying primop set
         with the CALL dispatch in [Transform.transform_call_stmt],
         so the same builtins are reachable through both surfaces.

         Each branch wraps the [TPrimApp] in an identity continuation
         so the resulting CPS is closed under the cont-binding
         invariant.

         CBL-62 (checked by default): whole-table parameters (see
         [Cabol_validation.Type_checker.function_list_positions] —
         NULL-LIST/HEAD-LIST/TAIL-LIST, CONSTR-DATA fields, and the
         any-Data positions SERIALISE-DATA, EQ-DATA, LIST-DATA items)
         opt out: an unsubscripted table field there reads the whole
         table as one Data list, exactly as at base. List-consuming
         positions opt out with [List_param]; any-Data positions with
         [Data_any]. Every other parameter expects one value and keeps
         the element check — the same classification the CALL USING
         surface uses for the same builtin parameter. *)
      let whole =
        match
          Cabol_validation.Type_checker.function_list_positions fname
            (List.length args)
        with
        | None -> []
        | Some ps -> ps
      in
      let any_data =
        Cabol_validation.Type_checker.function_any_data_positions fname
          (List.length args)
      in
      let arg_terms =
        List.mapi
          (fun i op ->
            transform_operand
              ~whole:
                (if List.mem i whole then
                   Some
                     (if List.mem i any_data then Data_any fname
                      else List_param fname)
                 else None)
              ctx op)
          args
      in
      (* Auto-unwrap Data-carrying operands before native primops.
         A LINKAGE PIC X field reaches [transform_operand] as a
         [TSelect] chain producing a [Data] value (B bytes); a
         native primop like [PSha256] / [PVerifyEd25519Signature] /
         [PIntegerToByteString] expects raw [ByteString] /
         [Integer]. Without an unwrap the primop fails at runtime
         with "Expected bytestring constant" / "Expected integer
         constant".
         For each arg whose source is a LINKAGE leaf, bind the
         data value to a fresh var and apply [PUnBData] (PIC X/A)
         or [PUnIData] (PIC 9/S/V) before passing the unwrapped
         value to the primop. OCCURS element reads
         ([OpArrayAccess] / [OpQualifiedArray]) take the same path:
         every array is a [List Data] (LINKAGE lists arrive as such;
         WS arrays are built as such by [build_data_list_init]), so
         each element is Data regardless of WS/LINKAGE origin — the
         same rule as [is_linkage_field_expr] — and the element kind
         is the array's declared PIC — the same rule as
         [is_bytestring_expr]. Non-array, non-LINKAGE args pass
         through — WS scalars are already native and literals are
         already constants. Special handlers below
         (VALUE-OF-OUTPUT-ASSET, VALUE-PAID-TO-PUBKEY, …) bypass
         this since they call [lift_operand_to_data] themselves to
         keep the Data shape they need. *)
      let prepare_native_args body_fn =
        let pic_is_alphanumeric pic =
          String.contains pic 'X' || String.contains pic 'A'
        in
        let rec go args raws acc = match args, raws with
          | [], [] -> body_fn (List.rev acc)
          | op :: rest_args, raw :: rest_raws ->
              let is_linkage = match op with
                | OpIdentifier id ->
                    Field_resolver.find_field_hierarchical
                      ctx.linkage_records ctx.linkage_param_names id <> None
                    && not (is_value_override ctx id)
                | OpQualified (field, record) ->
                    Field_resolver.resolve_qualified_field
                      ctx.linkage_records ctx.linkage_param_names
                      field [record] <> None
                | OpQualifiedMulti (field, records) ->
                    Field_resolver.resolve_qualified_field
                      ctx.linkage_records ctx.linkage_param_names
                      field records <> None
                (* OCCURS element reads yield Data regardless of
                   WS/LINKAGE origin — the same rule as
                   [is_linkage_field_expr], extended to the qualified
                   form, which reads through the same
                   headList/tailList Data path. *)
                | OpArrayAccess _ | OpQualifiedArray _ -> true
                | _ -> false
              in
              if not is_linkage then
                (match raw with
                 | TVar _ -> go rest_args rest_raws (raw :: acc)
                 | _ ->
                     let v = fresh_var "fnarg" in
                     TLet (v, raw, go rest_args rest_raws (TVar v :: acc)))
              else
                (* CBL-77/A3: the PIC is the declaration the shared
                   resolution finds for the whole operand
                   ([cbl77_dispatch_pic]), so a qualified reference
                   unwraps by its own declaration — never the
                   first-match scan. *)
                let bs = match op with
                  | OpIdentifier _ | OpQualified _ | OpQualifiedMulti _ as named ->
                      (match cbl77_dispatch_pic ctx named with
                       | Some pic -> pic_is_alphanumeric pic
                       | None -> false)
                  (* The element kind is the array's declared element
                     kind — the shared scope-sensitive
                     [array_elem_unwrap_primop] decision (which reads
                     the array name for [OpArrayAccess] and the field
                     name for [OpQualifiedArray], matching
                     [operand_type] in validation), including its
                     integer fallback for a missing PIC. *)
                  | OpArrayAccess (arr, [OpInteger n]) as arr_op -> (
                      (* Lane 80: unwrap a proven element by its own
                         representation; anything unproven keeps main's
                         element unwrap byte-for-byte. *)
                      match
                        Transform_context.lane76_lookup_elem_repr ctx arr
                          n
                      with
                      | Transform_context.Lane76_bytes -> true
                      | Transform_context.Lane76_int -> false
                      | _ -> (
                          match array_elem_unwrap_primop ctx arr_op with
                          | Some PUnBData -> true
                          | _ -> false))
                  | OpArrayAccess _ as arr_op ->
                      (match array_elem_unwrap_primop ctx arr_op with
                       | Some PUnBData -> true
                       | _ -> false)
                  | OpQualifiedArray _ as arr_op ->
                      (match array_elem_unwrap_primop ctx arr_op with
                       | Some PUnBData -> true
                       | _ -> false)
                  | _ -> false
                in
                let primop = if bs then PUnBData else PUnIData in
                let unwrapped = fresh_var "fnarg_uw" in
                bind_primop primop [raw] unwrapped
                  (go rest_args rest_raws (TVar unwrapped :: acc))
          | _ -> body_fn (List.rev acc) (* length mismatch — caller checks *)
        in
        go args arg_terms []
      in
      let primop_term primop kname expected_arity =
        if List.length arg_terms <> expected_arity then
          Error.raise (UnsupportedPattern
            (Printf.sprintf "FUNCTION %s expects %d argument(s)"
               fname expected_arity))
        else
          prepare_native_args (fun unwrapped_terms ->
            let k = fresh_cont kname in
            let r = fresh_var (kname ^ "_result") in
            TLetCont (k, [r], TVar r,
              TPrimApp (primop, unwrapped_terms, k)))
      in
      let unary_fn op kname  = primop_term op kname 1 in
      let binary_fn op kname = primop_term op kname 2 in
      (* Lane 86 r33 (ADDENDUM 17(1) completion): the *-INTEGER
         builtins read integer values — a V-scaled operand truncates
         toward zero (COBOL MOVE rules), exactly like a subscript or
         a TIMES count, instead of feeding the raw storage to the
         primop. Integer operands pass through unchanged. *)
      let int_primop_term primop kname expected_arity =
        if List.length arg_terms <> expected_arity then
          Error.raise (UnsupportedPattern
            (Printf.sprintf "FUNCTION %s expects %d argument(s)"
               fname expected_arity))
        else
          prepare_native_args (fun unwrapped_terms ->
            let rec align ops terms k =
              match ops, terms with
              | [], [] -> k []
              | op :: ops', t :: terms' ->
                  let s = lane86_operand_scale ctx op in
                  if s = 0 then align ops' terms' (fun ts -> k (t :: ts))
                  else
                    let cv = fresh_var "intarg" in
                    lane86_convert_scale ~abs:false t s 0 0 cv
                      (fun v ->
                        align ops' terms' (fun ts -> k (TVar v :: ts)))
              | _ -> k terms (* length mismatch — caller checks *)
            in
            align args unwrapped_terms (fun int_terms ->
              let k = fresh_cont kname in
              let r = fresh_var (kname ^ "_result") in
              TLetCont (k, [r], TVar r,
                TPrimApp (primop, int_terms, k))))
      in
      let int_binary_fn op kname = int_primop_term op kname 2 in
      let ternary_fn op kname = primop_term op kname 3 in
      let lift_data_arg ?(whole = None) op =
        (* CBL-62: [lift_data_arg] call sites are KData FUNCTION
           positions. Whole-table positions (HEAD-LIST/TAIL-LIST/
           NULL-LIST via [with_unlisted_data], CONSTR-DATA fields, and
           the any-Data positions SERIALISE-DATA, EQ-DATA, LIST-DATA
           items) pass [~whole] explicitly; every other call site
           (UN-I/UN-B-DATA, COUNT-SIGNATURES signers, value-lookup
           hashes/policies/names) takes the default element read — one
           Data value, never a whole list. A whole-table WORKING-STORAGE
           read yields a UPLC [list data] ([whole_read_is_ws_list]),
           so it is wrapped with [listData]; LINKAGE whole reads are
           already Data; scalar operands keep the lift exactly as at
           base. *)
        let raw = transform_operand ~whole ctx op in
        let already_data =
          match op with
          | Cabol_common.Ast.OpIdentifier id ->
              id = "CURRENT-POLICY-ID"
              || id = "CURRENT-SPENDING-UTXO"
              || id = "CURRENT-CERTIFICATE"
              || id = "CURRENT-STAKE-CRED"
              || id = "CURRENT-VOTER"
              || id = "CURRENT-PROPOSAL"
              || Utils.is_data_bound id
              || List.mem id ctx.select_utxo_names
              || List.mem id ctx.select_script_names
              || Field_resolver.find_field_hierarchical
                   ctx.linkage_records ctx.linkage_param_names id <> None
                 && not (is_value_override ctx id)
          | Cabol_common.Ast.OpQualified (field, record) ->
              Field_resolver.resolve_qualified_field
                ctx.linkage_records ctx.linkage_param_names field [record] <> None
          | Cabol_common.Ast.OpQualifiedMulti (field, records) ->
              Field_resolver.resolve_qualified_field
                ctx.linkage_records ctx.linkage_param_names field records <> None
          | Cabol_common.Ast.OpArrayAccess (_, _)
          | Cabol_common.Ast.OpQualifiedArray (_, _, _) -> true
          | _ -> false
        in
        (* Lane 80: the reaching representation decides the lift. A
             proven Data value passes through; a proven native integer
             or bytestring wraps with its own constructor; anything
             unproven, and every whole-table list read, keeps main's
             lift byte-for-byte. *)
        (match
           (if whole <> None && whole_read_is_ws_list ctx op then None
            else lane76_read_lift ctx op)
         with
        | Some `Raw -> raw
        | Some (`Wrap primop) ->
            let lifted = fresh_var "lift" in
            bind_primop primop [raw] lifted (TVar lifted)
        | None -> (
            if already_data then raw
            else if whole <> None && whole_read_is_ws_list ctx op then
              (* A whole-table WORKING-STORAGE read: the term is a UPLC
                 [list data], so it takes [listData] (one Data list), not
                 the scalar lift. *)
              let listed = fresh_var "whole_list" in
              bind_primop PListData [raw] listed (TVar listed)
            else
          (* CBL-77/A3: the PIC is the declaration the shared
             resolution finds for the whole operand
             ([cbl77_dispatch_pic]), so a qualified reference lifts by
             its own declaration — never the first-match scan. *)
          let is_bytestring =
            match op with
            | Cabol_common.Ast.OpLiteral _ -> true
            | Cabol_common.Ast.OpIdentifier _
            | Cabol_common.Ast.OpQualified _
            | Cabol_common.Ast.OpQualifiedMulti _ as named ->
                (match cbl77_dispatch_pic ctx named with
                 | Some pic -> String.contains pic 'X'
                            || String.contains pic 'A'
                 | None -> false)
            | Cabol_common.Ast.OpFunctionCall (fname, _) ->
                (* A nested call with a definite bytestring result
                   (SHA-256, APPEND-BYTES, SERIALISE-DATA, ...) lowers
                   to a raw UPLC bytestring exactly like a string
                   literal, so it takes BData; any other call result
                   keeps IData (integers must keep it). *)
                (match
                   Cabol_validation.Type_checker.function_result_kind
                     (Cabol_validation.Type_checker.normalise_function_name
                        fname)
                 with
                | Cabol_validation.Type_checker.RBytes -> true
                | _ -> false)
            | _ -> false
          in
          let primop =
            if is_bytestring then PBData else PIData
          in
          let lifted = fresh_var "lift" in
          bind_primop primop [raw] lifted (TVar lifted)))
      in
      let build_data_list ?(whole = None) args body_with_list =
        let unit_var = fresh_var "list_data_unit" in
        let nil_list = fresh_var "list_data_nil" in
        let rec cons_chain vars acc =
          match vars with
          | [] -> body_with_list acc
          | v :: rest ->
              let next = fresh_var "list_data_cons" in
              bind_primop PMkCons [TVar v; TVar acc] next
                (cons_chain rest next)
        in
        let build_from_vars vars =
          TLet (unit_var, mk_value VUnit,
            bind_primop PMkNilData [TVar unit_var] nil_list
              (cons_chain (List.rev vars) nil_list))
        in
        let rec lift_all remaining acc =
          match remaining with
          | [] -> build_from_vars (List.rev acc)
          | op :: rest ->
              let item = fresh_var "list_data_item" in
              TLet (item, lift_data_arg ~whole op,
                lift_all rest (item :: acc))
        in
        lift_all args []
      in
      let with_unlisted_data label data_op body_with_list =
        let data = fresh_var (label ^ "_data") in
        let list = fresh_var (label ^ "_list") in
        let k_unlist = fresh_cont (label ^ "_unlist") in
        TLet (data, lift_data_arg ~whole:(Some (List_param label)) data_op,
          TLetCont (k_unlist, [list],
            body_with_list list,
            TPrimApp (PUnListData, [TVar data], k_unlist)))
      in
      let expect_args label expected body =
        if List.length args = expected then body ()
        else
          Error.raise (UnsupportedPattern
            (Printf.sprintf "FUNCTION %s expects %d argument(s)"
               label expected))
      in
      (* M59: the inner arg-shape matches under [expect_args] are
         guaranteed by the arity check just performed; if one ever sees
         a different shape, report a typed internal error naming the
         FUNCTION instead of an opaque [assert false] abort. *)
      let invariant_arg_shape label =
        Error.raise (Internal_invariant
          (Printf.sprintf
             "FUNCTION %s: argument shape does not match the arity \
              just checked by expect_args" label))
      in
      (* OCCURS elements at typed positions unwrap with the shared
         [array_elem_unwrap_primop] decision — the SAME rule as
         [prepare_native_args] above, including its integer fallback
         for a missing PIC. Non-array operands pass through
         unchanged. *)
      let unwrap_array_arg_by_pic op raw =
        match array_elem_unwrap_primop ctx op with
        | None -> raw
        | Some primop ->
            let raw_var = fresh_var "fnarg_arr_data" in
            let unwrapped = fresh_var "fnarg_arr" in
            TLet (raw_var, raw,
              bind_primop primop [TVar raw_var] unwrapped
                (TVar unwrapped))
      in
      let unwrap_integer_arg_if_linkage op raw =
        match op with
        | Cabol_common.Ast.OpArrayAccess _
        | Cabol_common.Ast.OpQualifiedArray _ ->
            unwrap_array_arg_by_pic op raw
        | _ ->
            let needs_unwrap =
              match op with
              | Cabol_common.Ast.OpIdentifier id ->
                  Field_resolver.find_field_hierarchical
                    ctx.linkage_records ctx.linkage_param_names id <> None
                  && not (is_value_override ctx id)
              | Cabol_common.Ast.OpQualified (field, record) ->
                  Field_resolver.resolve_qualified_field
                    ctx.linkage_records ctx.linkage_param_names field [record]
                  <> None
              | Cabol_common.Ast.OpQualifiedMulti (field, records) ->
                  Field_resolver.resolve_qualified_field
                    ctx.linkage_records ctx.linkage_param_names field records
                  <> None
              | _ -> false
            in
            if not needs_unwrap then raw
            else
              let raw_var = fresh_var "fnarg_int_data" in
              let unwrapped = fresh_var "fnarg_int" in
              TLet (raw_var, raw,
                bind_primop PUnIData [TVar raw_var] unwrapped
                  (TVar unwrapped))
      in
      (* G-B gap-closure (WO-GB-cabol, CC-0100 unlock): the
         BYTESTRING-AND/OR/XOR spellings are the policy-grade bitwise
         surface. UPLC's byteStringAnd/Or/Xor zero-pads the SHORTER
         operand when lengths differ (per the extend-to-left flag);
         CABOL must never silently pad a policy computation, so these
         spellings enforce equal operand lengths:
           - compile-time located diagnostic when both byte operands
             are literals of different lengths;
           - a runtime length guard that errors the script (UPLC
             [Error] term, fail-closed) for non-literal operands.
         The legacy AND/OR/XOR-BYTESTRING spellings keep their exact
         raw lowering (flag passed straight to UPLC) because the
         blaster theorem corpus pins it. *)
      let gb_bitwise_length_guard ~label op flag_t a_t b_t =
        let a = fresh_var "gbbw_a" in
        let b = fresh_var "gbbw_b" in
        let len_a = fresh_var "gbbw_len_a" in
        let len_b = fresh_var "gbbw_len_b" in
        let same = fresh_var "gbbw_same" in
        let k_len_a = fresh_cont "gbbw_kla" in
        let k_len_b = fresh_cont "gbbw_klb" in
        let k_same = fresh_cont "gbbw_ksame" in
        let k = fresh_cont "gbbw_k" in
        let r = fresh_var "gbbw_result" in
        (* Continuation scoping: in TLetCont (k, vars, body, rest) the
           [vars] bind inside [body] (what runs when k is invoked) and
           [rest] is the term that eventually jumps into k. So each
           length computation nests the NEXT step inside the previous
           continuation's body, and the triggering primop app sits in
           the [rest] position where its operands are in scope. *)
        TLet (a, a_t,
          TLet (b, b_t,
            TLetCont (k_len_a, [len_a],
              TLetCont (k_len_b, [len_b],
                TLetCont (k_same, [same],
                  TIf (TVar same,
                    TLetCont (k, [r], TVar r,
                      TPrimApp (op, [flag_t; TVar a; TVar b], k)),
                    mk_error
                      (label ^ ": operand length mismatch — bitwise \
                                operands must be equal length; CABOL \
                                never pads (this spelling refuses the \
                                UPLC zero-extension)")),
                  TPrimApp (PEq, [TVar len_a; TVar len_b], k_same)),
                TPrimApp (PLengthOfByteString, [TVar b], k_len_b)),
              TPrimApp (PLengthOfByteString, [TVar a], k_len_a))))
      in
      let gb_fail_closed_bitwise ~label op =
        (* Unreachable through [Transform.transform_program]: the
           [Type_checker.check_program] guard in
           [transform_program_with_locations] refuses a wrong-arity
           builtin call first (TYPE007, at the call's own span, with
           this same parameter description carried in the builtin
           table). Kept, not deleted: this is the fail-closed backstop
           for any lowering that bypasses the guard. No such caller
           exists today — [transform_program_unlocked] is called only
           by the guarded [transform_program_with_locations], is
           absent from [transform.mli], and this FUNCTION-lowering
           entry is not exported from [transform_expr.mli] — but a
           future in-library caller lowering without the guard still
           gets a located refusal instead of a raw primop arity
           failure. *)
        if List.length args <> 3 then
          Error.raise_located !Utils.current_stmt_loc
            (Printf.sprintf
               "%s expects 3 arguments (extend-to-left flag, left \
                bytestring, right bytestring)" label)
        else
          match args with
          | [_flag_op; left_op; right_op] ->
              let literal_len = function
                | OpLiteral s -> Some (String.length s)
                | _ -> None
              in
              (match literal_len left_op, literal_len right_op with
               | Some ll, Some rl when ll <> rl ->
                   Error.raise_located !Utils.current_stmt_loc
                     (Printf.sprintf
                        "%s: operand length mismatch (%d vs %d bytes) — \
                         bitwise operands must be equal length; CABOL \
                         never pads or truncates" label ll rl)
               | _ ->
                   prepare_native_args (function
                     | [flag_t; a_t; b_t] ->
                         gb_bitwise_length_guard ~label op flag_t a_t b_t
                     | _ -> invariant_arg_shape label))
          | _ -> invariant_arg_shape label
      in
      (* G-B: integerToByteString (FUNCTION INTEGER-TO-BYTESTRING)
         honest failure modes, per the Plutus builtins spec
         (CIP-121): the UPLC machine ERRORS the script when the width
         is negative, the value is negative, or the value does not fit
         in [width] bytes — it never returns a padded or empty
         stand-in. On-chain that is already fail-closed; when width
         and value are both literals, reject at compile time with a
         located diagnostic instead of emitting a validator that can
         only fail on-chain. *)
      let gb_check_i2bs_literals () =
        match args with
        | [_flag; OpInteger width; OpInteger value] ->
            if width < 0 then
              Error.raise_located !Utils.current_stmt_loc
                (Printf.sprintf
                   "FUNCTION INTEGER-TO-BYTESTRING: negative width %d — \
                    UPLC integerToByteString fails the script; width \
                    must be >= 0" width)
            else if value < 0 then
              Error.raise_located !Utils.current_stmt_loc
                (Printf.sprintf
                   "FUNCTION INTEGER-TO-BYTESTRING: negative value %d — \
                    UPLC integerToByteString fails the script; only \
                    non-negative values encode" value)
            else if
              (* value must fit in width bytes: value < 2^(8*width).
                 [OpInteger] is an OCaml int, so once 8*width exceeds
                 the word width every non-negative int fits. *)
              width <= 7 && value >= (1 lsl (8 * width))
            then
              Error.raise_located !Utils.current_stmt_loc
                (Printf.sprintf
                   "FUNCTION INTEGER-TO-BYTESTRING: value %d does not \
                    fit in width %d (%d byte(s)) — UPLC \
                    integerToByteString fails the script; raise the \
                    width" value width width)
            else ()
        | _ -> ()
      in
      let fn_upper = String.uppercase_ascii fname in
      (* LD-C4 (user decision 2026-11-13): alias spellings never reach
         the dispatch below — they are refused here with a located
         diagnostic naming the canonical spelling (the checker reports
         the same refusal earlier on CLI routes; this covers direct
         lowering users). The match arms list canonical spellings only.
         Unknown names keep the VBuiltin runtime-dispatch fallthrough. *)
      (match Cabol_validation.Type_checker.resolve_function_name fname with
      | Cabol_validation.Type_checker.Alias canonical ->
          Error.raise_located !Utils.current_stmt_loc
            (Printf.sprintf
               "FUNCTION %s is not the canonical spelling; use FUNCTION %s"
               fname canonical)
      | _ -> ());
      (* CBL-88 (ADDENDUM 12(8) + 12(1)): builtin hash/policy/name
         operand widths. Records during lowering; the final phase
         raises the smallest source-order refusal. *)
      check_cbl88_builtin_operands ctx ~surface:"FUNCTION" fname args;
      let call_term =
        (match fn_upper with
       (* Cryptographic hashes. *)
       | "SHA-256"
                              -> unary_fn PSha256       "sha256"
       | "SHA3-256"
                              -> unary_fn PSha3_256     "sha3_256"
       | "BLAKE2B-256"
                              -> unary_fn PBlake2b_256  "blake2b_256"
       | "BLAKE2B-224"
                              -> unary_fn PBlake2b_224  "blake2b_224"
       | "KECCAK-256"
                              -> unary_fn PKeccak_256   "keccak_256"
       (* Signature verification. *)
       | "VERIFY-ED25519-SIGNATURE"
                              -> ternary_fn PVerifyEd25519Signature
                                            "verify_ed25519"
       | "VERIFY-ECDSA-SECP256K1-SIGNATURE"
                              -> ternary_fn PVerifyEcdsaSecp256k1Signature
                                            "verify_ecdsa_secp256k1"
       | "VERIFY-SCHNORR-SECP256K1-SIGNATURE"
                              -> ternary_fn PVerifySchnorrSecp256k1Signature
                                            "verify_schnorr_secp256k1"
       (* Bytestring queries / primitives. *)
       | "APPEND-BYTESTRING"
                              -> binary_fn PAppendByteString  "append_bs"
       | "SLICE-BYTES"
                              -> ternary_fn PSliceByteString  "slice_bs"
       | "LENGTH-BYTESTRING"
                              -> unary_fn PLengthOfByteString "length_bs"
       | "EQUALS-BYTES"
                              -> binary_fn PEqualsByteString  "eq_bs"
       | "LT-BYTES"
                              -> binary_fn PLessThanByteString "lt_bs"
       | "LESS-THAN-EQUALS-BYTESTRING"
                              -> binary_fn PLessThanEqualsByteString "le_bs"
       | "CONS-BYTES"
                              -> binary_fn PConsByteString    "cons_bs"
       | "INDEX-BYTES"
                              -> binary_fn PIndexByteString   "index_bs"
       (* Bitwise ByteString — all take a Bool first arg. *)
       | "AND-BYTESTRING"
                              -> ternary_fn PAndByteString    "and_bs"
       | "OR-BYTESTRING"
                              -> ternary_fn POrByteString     "or_bs"
       | "XOR-BYTESTRING"
                              -> ternary_fn PXorByteString    "xor_bs"
       | "COMPLEMENT-BYTESTRING"
                              -> unary_fn PComplementByteString "compl_bs"
       | "SHIFT-BYTESTRING"
                              -> binary_fn PShiftByteString   "shift_bs"
       | "ROTATE-BYTESTRING"
                              -> binary_fn PRotateByteString  "rotate_bs"
       | "TEST-BIT-BYTESTRING"
                              -> binary_fn PTestBitByteString "testbit_bs"
       | "WRITE-BIT-BYTESTRING"
                              -> ternary_fn PWriteBitByteString "writebit_bs"
       | "REPLICATE-BYTE"
                              -> binary_fn PReplicateByte     "replicate_byte"
       (* G-B gap-closure (WO-GB-cabol, CC-0100): policy-grade
          fail-closed bitwise spellings — equal-length operands are
          enforced (compile-time on literals, runtime guard otherwise);
          see gb_fail_closed_bitwise above. *)
       | "BYTESTRING-AND"
                              -> gb_fail_closed_bitwise
                                   ~label:"FUNCTION BYTESTRING-AND"
                                   PAndByteString
       | "BYTESTRING-OR"
                              -> gb_fail_closed_bitwise
                                   ~label:"FUNCTION BYTESTRING-OR"
                                   POrByteString
       | "BYTESTRING-XOR"
                              -> gb_fail_closed_bitwise
                                   ~label:"FUNCTION BYTESTRING-XOR"
                                   PXorByteString
       (* ByteString <-> Integer conversion (Bool flag arg). *)
       | "INTEGER-TO-BYTESTRING" ->
           gb_check_i2bs_literals ();
           ternary_fn PIntegerToByteString "i2bs"
       | "BYTESTRING-TO-INTEGER"
                              -> binary_fn PByteStringToInteger  "bs2i"
       | "ADD-INTEGER"
                              -> int_binary_fn PAdd "add_integer"
       | "SUBTRACT-INTEGER"
                              -> int_binary_fn PSub "subtract_integer"
       | "MULTIPLY-INTEGER"
                              -> int_binary_fn PMul "multiply_integer"
       | "DIVIDE-INTEGER"
                              -> int_binary_fn PDiv "divide_integer"
       | "QUOTIENT-INTEGER"
                              -> int_binary_fn PQuotient "quotient_integer"
       | "REMAINDER-INTEGER"
                              -> int_binary_fn PRemainder "remainder_integer"
       | "MOD-INTEGER"
                              -> int_binary_fn PMod "mod_integer"
       | "EQ-INTEGER"
                              -> int_binary_fn PEq "eq_integer"
       | "LESS-THAN-INTEGER"
                              -> int_binary_fn PLt "lt_integer"
       | "LE-INTEGER"
                              -> int_binary_fn PLte "le_integer"
       | "EQ-DATA" ->
           expect_args "EQ-DATA" 2 (fun () ->
             match args with
             | [left_op; right_op] ->
                 let left = fresh_var "eq_data_left" in
                 let right = fresh_var "eq_data_right" in
                 let k = fresh_cont "eq_data" in
                 let r = fresh_var "eq_data_result" in
                 TLet (left,
                   lift_data_arg ~whole:(Some (Data_any "EQ-DATA"))
                     left_op,
                   TLet (right,
                     lift_data_arg ~whole:(Some (Data_any "EQ-DATA"))
                       right_op,
                     TLetCont (k, [r], TVar r,
                       TPrimApp (PEqualsData, [TVar left; TVar right], k))))
             | _ -> invariant_arg_shape "EQ-DATA")
       | "I-DATA"
                              -> unary_fn PIData "i_data"
       | "B-DATA"
                              -> unary_fn PBData "b_data"
       | "LIST-DATA" ->
           build_data_list ~whole:(Some (Data_any "LIST-DATA")) args
             (fun list_var ->
             let k = fresh_cont "list_data" in
             let r = fresh_var "list_data_result" in
             TLetCont (k, [r], TVar r,
               TPrimApp (PListData, [TVar list_var], k)))
       | "CONSTR-DATA" ->
           expect_args "CONSTR-DATA" 2 (fun () ->
             match args with
             | [tag_op; fields_op] ->
                 let fields_data = fresh_var "constr_data_fields_data" in
                 let fields = fresh_var "constr_data_fields" in
                 let k_unlist = fresh_cont "constr_data_unlist" in
                 let k_constr = fresh_cont "constr_data" in
                 let r = fresh_var "constr_data_result" in
                 (* G4 single-binding rule (R9 F1 audit): the tag
                    unwrap is NEW in this lane — base used
                    [unwrap_array_arg_by_pic] here — so a
                    multiply-bound tag name takes the BASE code of
                    this site, verbatim, while a single-binding name
                    takes the new integer rule. *)
                 let tag_unwrap =
                   let exempt =
                     match tag_op with
                     | Cabol_common.Ast.OpIdentifier id ->
                         is_cbl62_exempt ctx id
                     | Cabol_common.Ast.OpQualified (field, _)
                     | Cabol_common.Ast.OpQualifiedMulti (field, _) ->
                         is_cbl62_exempt ctx field
                     | Cabol_common.Ast.OpArrayAccess (arr, _) ->
                         is_cbl62_exempt ctx arr
                     | Cabol_common.Ast.OpQualifiedArray (field, _, _) ->
                         is_cbl62_exempt ctx field
                     | _ -> false
                   in
                   if exempt then unwrap_array_arg_by_pic
                   else unwrap_integer_arg_if_linkage
                 in
                 TLet (fields_data,
                   lift_data_arg ~whole:(Some (List_param "CONSTR-DATA"))
                     fields_op,
                   TLetCont (k_constr, [r], TVar r,
                     TLetCont (k_unlist, [fields],
                       (* The tag shares the integer-position
                          helper (DEBT-CBL-DATA-ARRAY-REMAINDER G4):
                          array tags unwrap with the element PIC's
                          primop (the same [unwrap_array_arg_by_pic]
                          rule as before), and a single-binding
                          LINKAGE scalar tag — raw Data [I n] from
                          the script context — unwraps with
                          [PUnIData]. A multiply-bound tag keeps the
                          base raw lowering ([tag_unwrap] above). WS
                          scalars and literals stay raw (native). *)
                       TPrimApp (PConstrData,
                         [tag_unwrap tag_op
                            (transform_operand ctx tag_op);
                          TVar fields],
                         k_constr),
                       TPrimApp (PUnListData, [TVar fields_data], k_unlist))))
             | _ -> invariant_arg_shape "CONSTR-DATA")
       | "HEAD-LIST" ->
           expect_args "HEAD-LIST" 1 (fun () ->
             match args with
             | [data_op] ->
                 with_unlisted_data "head_list" data_op (fun list ->
                   let k = fresh_cont "head_list" in
                   let r = fresh_var "head_list_result" in
                   TLetCont (k, [r], TVar r,
                     TPrimApp (PHeadList, [TVar list], k)))
             | _ -> invariant_arg_shape "HEAD-LIST")
       | "TAIL-LIST" ->
           expect_args "TAIL-LIST" 1 (fun () ->
             match args with
             | [data_op] ->
                 with_unlisted_data "tail_list" data_op (fun list ->
                   let k_tail = fresh_cont "tail_list" in
                   let k_data = fresh_cont "tail_list_data" in
                   let tail = fresh_var "tail_list_result" in
                   let data = fresh_var "tail_list_data_result" in
                   TLetCont (k_data, [data], TVar data,
                     TLetCont (k_tail, [tail],
                       TPrimApp (PListData, [TVar tail], k_data),
                       TPrimApp (PTailList, [TVar list], k_tail))))
             | _ -> invariant_arg_shape "TAIL-LIST")
       | "NULL-LIST" ->
           expect_args "NULL-LIST" 1 (fun () ->
             match args with
             | [data_op] ->
                 with_unlisted_data "null_list" data_op (fun list ->
                   let k = fresh_cont "null_list" in
                   let r = fresh_var "null_list_result" in
                   TLetCont (k, [r], TVar r,
                     TPrimApp (PNullList, [TVar list], k)))
             | _ -> invariant_arg_shape "NULL-LIST")
       | "UN-I-DATA" ->
           expect_args "UN-I-DATA" 1 (fun () ->
             match args with
             | [data_op] ->
                 let k = fresh_cont "un_i_data" in
                 let r = fresh_var "un_i_data_result" in
                 TLetCont (k, [r], TVar r,
                   TPrimApp (PUnIData, [lift_data_arg data_op], k))
             | _ -> invariant_arg_shape "UN-I-DATA")
       | "UN-B-DATA" ->
           expect_args "UN-B-DATA" 1 (fun () ->
             match args with
             | [data_op] ->
                 let k = fresh_cont "un_b_data" in
                 let r = fresh_var "un_b_data_result" in
                 TLetCont (k, [r], TVar r,
                   TPrimApp (PUnBData, [lift_data_arg data_op], k))
             | _ -> invariant_arg_shape "UN-B-DATA")
       | "SERIALISE-DATA" ->
           expect_args "SERIALISE-DATA" 1 (fun () ->
             match args with
             | [data_op] ->
                 let k = fresh_cont "serialise_data" in
                 let r = fresh_var "serialise_data_result" in
                 TLetCont (k, [r], TVar r,
                   TPrimApp
                     ( PSerialiseData,
                       [ lift_data_arg
                           ~whole:(Some (Data_any "SERIALISE-DATA"))
                           data_op ],
                       k ))
             | _ -> invariant_arg_shape "SERIALISE-DATA")
       (* BLS12-381 — full set; arity from uplc_ast comments. *)
       | "BLS12-381-G1-ADD"
                              -> binary_fn PBls12_381_G1_add  "bls_g1_add"
       | "BLS12-381-G1-NEG"
                              -> unary_fn PBls12_381_G1_neg   "bls_g1_neg"
       | "BLS12-381-G1-SCALARMUL"
                              -> binary_fn PBls12_381_G1_scalarMul "bls_g1_sm"
       | "BLS12-381-G1-EQUAL"
                              -> binary_fn PBls12_381_G1_equal     "bls_g1_eq"
       | "BLS12-381-G1-HASHTOGROUP"
                              -> binary_fn PBls12_381_G1_hashToGroup "bls_g1_h2g"
       | "BLS12-381-G1-COMPRESS"
                              -> unary_fn PBls12_381_G1_compress    "bls_g1_cp"
       | "BLS12-381-G1-UNCOMPRESS"
                              -> unary_fn PBls12_381_G1_uncompress  "bls_g1_unc"
       | "BLS12-381-G2-ADD"
                              -> binary_fn PBls12_381_G2_add  "bls_g2_add"
       | "BLS12-381-G2-NEG"
                              -> unary_fn PBls12_381_G2_neg   "bls_g2_neg"
       | "BLS12-381-G2-SCALARMUL"
                              -> binary_fn PBls12_381_G2_scalarMul "bls_g2_sm"
       | "BLS12-381-G2-EQUAL"
                              -> binary_fn PBls12_381_G2_equal     "bls_g2_eq"
       | "BLS12-381-G2-HASHTOGROUP"
                              -> binary_fn PBls12_381_G2_hashToGroup "bls_g2_h2g"
       | "BLS12-381-G2-COMPRESS"
                              -> unary_fn PBls12_381_G2_compress    "bls_g2_cp"
       | "BLS12-381-G2-UNCOMPRESS"
                              -> unary_fn PBls12_381_G2_uncompress  "bls_g2_unc"
       | "BLS12-381-MILLERLOOP"
                              -> binary_fn PBls12_381_millerLoop    "bls_ml"
       | "BLS12-381-MULMLRESULT"
                              -> binary_fn PBls12_381_mulMlResult   "bls_mml"
       | "BLS12-381-FINALVERIFY"
                              -> binary_fn PBls12_381_finalVerify   "bls_fv"
       | "VALUE-PAID-TO-PUBKEY" ->
           expect_args "VALUE-PAID-TO-PUBKEY" 3 (fun () ->
             match args with
             | [pkh_op; policy_op; name_op] ->
                 Transform_v3_helpers.value_paid_to_pubkey_lookup ctx
                   ~pkh_data_term:(lift_data_arg pkh_op)
                   ~policy_data_term:(lift_data_arg policy_op)
                   ~name_data_term:(lift_data_arg name_op)
             | _ -> invariant_arg_shape "VALUE-PAID-TO-PUBKEY")
       | "COUNT-SIGNATURES-IN" ->
           let rec pairs_of_args = function
             | [] -> []
             | present :: signer :: rest ->
                 (present, signer) :: pairs_of_args rest
             | _ ->
                 Error.raise (UnsupportedPattern
                   "FUNCTION COUNT-SIGNATURES-IN expects an even \
                    number of arguments: present-flag/signer pairs")
           in
           if args = [] then
             Error.raise (UnsupportedPattern
               "FUNCTION COUNT-SIGNATURES-IN expects at least one \
                present-flag/signer pair")
           else
             let pairs =
               pairs_of_args args
               |> List.map (fun (present_op, signer_op) ->
                    (unwrap_integer_arg_if_linkage present_op
                       (transform_operand ctx present_op),
                     lift_data_arg signer_op))
             in
             Transform_v3_helpers.count_signatures_in_lookup ctx pairs
       | "VALUE-SPENT-OF-ASSET" ->
           expect_args "VALUE-SPENT-OF-ASSET" 2 (fun () ->
             match args with
             | [policy_op; name_op] ->
                 Transform_v3_helpers.value_spent_of_asset_lookup ctx
                   ~policy_data_term:(lift_data_arg policy_op)
                   ~name_data_term:(lift_data_arg name_op)
             | _ -> invariant_arg_shape "VALUE-SPENT-OF-ASSET")
       | "COUNT-TX-INPUTS-AT-SCRIPT" ->
           expect_args "COUNT-TX-INPUTS-AT-SCRIPT" 1 (fun () ->
             match args with
             | [hash_op] ->
                 Transform_v3_helpers.count_inputs_at_script_lookup ctx
                   ~hash_data_term:(lift_data_arg hash_op)
             | _ -> invariant_arg_shape "COUNT-TX-INPUTS-AT-SCRIPT")
       | "COUNT-TX-OUTPUTS-AT-SCRIPT" ->
           expect_args "COUNT-TX-OUTPUTS-AT-SCRIPT" 1 (fun () ->
             match args with
             | [hash_op] ->
                 Transform_v3_helpers.count_outputs_at_script_lookup ctx
                   ~hash_data_term:(lift_data_arg hash_op)
             | _ -> invariant_arg_shape "COUNT-TX-OUTPUTS-AT-SCRIPT")
       | "SUM-INPUT-VALUE-AT-SCRIPT" ->
           expect_args "SUM-INPUT-VALUE-AT-SCRIPT" 3 (fun () ->
             match args with
             | [hash_op; policy_op; name_op] ->
                 let hash_data_term = lift_data_arg hash_op in
                 let policy_data_term = lift_data_arg policy_op in
                 let name_data_term = lift_data_arg name_op in
                 (match
                    ( is_empty_literal_operand policy_op,
                      is_empty_literal_operand name_op,
                      Transform_v3_helpers.txinfo_occurs_bound
                        ctx.linkage_records
                        Cabol_common.Plutus_v3.TxInfo.inputs )
                  with
                  | true, true, Some limit ->
                      Transform_v3_helpers
                        .bounded_sum_input_lovelace_at_script_lookup ctx
                        ~hash_data_term limit
                  | _, _, Some limit ->
                      Transform_v3_helpers
                        .bounded_sum_input_value_at_script_lookup ctx
                        ~hash_data_term ~policy_data_term ~name_data_term
                        limit
                  | _ ->
                      Transform_v3_helpers.sum_input_value_at_script_lookup ctx
                        ~hash_data_term ~policy_data_term ~name_data_term)
             | _ -> invariant_arg_shape "SUM-INPUT-VALUE-AT-SCRIPT")
       | "SUM-OUTPUT-VALUE-AT-SCRIPT" ->
           expect_args "SUM-OUTPUT-VALUE-AT-SCRIPT" 3 (fun () ->
             match args with
             | [hash_op; policy_op; name_op] ->
                 let hash_data_term = lift_data_arg hash_op in
                 let policy_data_term = lift_data_arg policy_op in
                 let name_data_term = lift_data_arg name_op in
                 (match
                    ( is_empty_literal_operand policy_op,
                      is_empty_literal_operand name_op,
                      Transform_v3_helpers.txinfo_occurs_bound
                        ctx.linkage_records
                        Cabol_common.Plutus_v3.TxInfo.outputs )
                  with
                  | true, true, Some limit ->
                      Transform_v3_helpers
                        .bounded_sum_output_lovelace_at_script_lookup ctx
                        ~hash_data_term limit
                  | _, _, Some limit ->
                      Transform_v3_helpers
                        .bounded_sum_output_value_at_script_lookup ctx
                        ~hash_data_term ~policy_data_term ~name_data_term
                        limit
                  | _ ->
                      Transform_v3_helpers.sum_output_value_at_script_lookup ctx
                        ~hash_data_term ~policy_data_term ~name_data_term)
             | _ -> invariant_arg_shape "SUM-OUTPUT-VALUE-AT-SCRIPT")
       | "SUM-OUTPUT-VALUE-AT-ADDRESS" ->
           expect_args "SUM-OUTPUT-VALUE-AT-ADDRESS" 3 (fun () ->
             match args with
             | [address_op; policy_op; name_op] ->
                 let address_data_term = lift_data_arg address_op in
                 let policy_data_term = lift_data_arg policy_op in
                 let name_data_term = lift_data_arg name_op in
                 (match
                    ( is_empty_literal_operand policy_op,
                      is_empty_literal_operand name_op,
                      Transform_v3_helpers.txinfo_occurs_bound
                        ctx.linkage_records
                        Cabol_common.Plutus_v3.TxInfo.outputs )
                  with
                  | true, true, Some limit ->
                      Transform_v3_helpers
                        .bounded_sum_output_lovelace_at_address_lookup ctx
                        ~address_data_term limit
                  | true, true, None ->
                      Transform_v3_helpers
                        .sum_output_lovelace_at_address_lookup ctx
                        ~address_data_term
                  | _, _, Some limit ->
                      Transform_v3_helpers
                        .bounded_sum_output_value_at_address_lookup ctx
                        ~address_data_term ~policy_data_term ~name_data_term
                        limit
                  | _ ->
                      Transform_v3_helpers.sum_output_value_at_address_lookup
                        ctx ~address_data_term ~policy_data_term
                        ~name_data_term)
             | _ -> invariant_arg_shape "SUM-OUTPUT-VALUE-AT-ADDRESS")
       | "SUM-INPUT-VALUE-AT-ADDRESS" ->
           expect_args "SUM-INPUT-VALUE-AT-ADDRESS" 3 (fun () ->
             match args with
             | [address_op; policy_op; name_op] ->
                 Transform_v3_helpers.sum_input_value_at_address_lookup ctx
                   ~address_data_term:(lift_data_arg address_op)
                   ~policy_data_term:(lift_data_arg policy_op)
                   ~name_data_term:(lift_data_arg name_op)
             | _ -> invariant_arg_shape "SUM-INPUT-VALUE-AT-ADDRESS")
       | "COUNT-TX-OUTPUTS-AT-ADDRESS-WITH-LOVELACE-AT-LEAST" ->
           expect_args
             "COUNT-TX-OUTPUTS-AT-ADDRESS-WITH-LOVELACE-AT-LEAST"
             2
             (fun () ->
               match args with
               | [address_op; minimum_op] ->
                   Transform_v3_helpers.count_outputs_at_address_lovelace_at_least_lookup
                     ctx
                     ~address_data_term:(lift_data_arg address_op)
                     ~minimum_term:
                       (unwrap_integer_arg_if_linkage minimum_op
                          (transform_operand ctx minimum_op))
               | _ -> invariant_arg_shape "COUNT-TX-OUTPUTS-AT-ADDRESS-WITH-LOVELACE-AT-LEAST")
       | "COUNT-TX-INPUTS-AT-ADDRESS-WITH-LOVELACE-AT-LEAST" ->
           expect_args
             "COUNT-TX-INPUTS-AT-ADDRESS-WITH-LOVELACE-AT-LEAST"
             2
             (fun () ->
               match args with
               | [address_op; minimum_op] ->
                   Transform_v3_helpers.count_inputs_at_address_lovelace_at_least_lookup
                     ctx
                     ~address_data_term:(lift_data_arg address_op)
                     ~minimum_term:
                       (unwrap_integer_arg_if_linkage minimum_op
                          (transform_operand ctx minimum_op))
               | _ -> invariant_arg_shape "COUNT-TX-INPUTS-AT-ADDRESS-WITH-LOVELACE-AT-LEAST")
       | "TX-VALID-FROM" ->
           expect_args "TX-VALID-FROM" 0 (fun () ->
             Transform_v3_helpers.valid_from_lookup ctx)
       | "TX-VALID-TO" ->
           expect_args "TX-VALID-TO" 0 (fun () ->
             Transform_v3_helpers.valid_to_lookup ctx)
       | "VALUE-OF-OUTPUT-ASSET" ->
           (* outputs[N].value lookup. N must be a literal integer.
              Operands are bytestring-shaped keys; if they're
              already-Data sources (LINKAGE field, SELECT binding,
              CURRENT-POLICY-ID, OCCURS element) pass through
              unchanged, otherwise PBData-wrap. *)
           let lift op =
             (* CBL-62: policy/name are one-Data-value positions (the
                lookup consumes one Data each) — the default element
                read, shared with the CALL USING surface. *)
             let raw = transform_operand ctx op in
             let already_data =
               match op with
               | Cabol_common.Ast.OpIdentifier id ->
                   id = "CURRENT-POLICY-ID"
                   || id = "CURRENT-SPENDING-UTXO"
                   || List.mem id ctx.select_utxo_names
                   || List.mem id ctx.select_script_names
                   || Field_resolver.find_field_hierarchical
                        ctx.linkage_records ctx.linkage_param_names id <> None
                     && not (is_value_override ctx id)
               | Cabol_common.Ast.OpArrayAccess (_, _)
               | Cabol_common.Ast.OpQualifiedArray (_, _, _) -> true
               | _ -> false
             in
             if already_data then raw
             else
               let lifted = fresh_var "lift" in
               bind_primop PBData [raw] lifted (TVar lifted)
           in
           (match args with
            | [Cabol_common.Ast.OpInteger n; policy_op; name_op] ->
                if is_empty_literal_operand policy_op
                   && is_empty_literal_operand name_op then
                  Transform_v3_helpers.output_lovelace_value_at_index_lookup
                    ctx n
                else
                  Transform_v3_helpers.output_asset_value_at_index_lookup ctx n
                    ~policy_data_term:(lift policy_op)
                    ~name_data_term:(lift name_op)
            | _ ->
                Error.raise (UnsupportedPattern
                  "FUNCTION VALUE-OF-OUTPUT-ASSET expects \
                   (integer-literal, policy, name)"))
       | "VALUE-OF-INPUT-ASSET" ->
           (* inputs[N].value lookup. N must be a literal integer.
              Policy/name operands that are already Data (LINKAGE
              field, SELECT binding, CURRENT-POLICY-ID, OCCURS
              element) pass through unchanged, otherwise
              PBData-wrap. *)
           let lift op =
             (* CBL-62: policy/name are one-Data-value positions (the
                lookup consumes one Data each) — the default element
                read, shared with the CALL USING surface. *)
             let raw = transform_operand ctx op in
             let already_data =
               match op with
               | Cabol_common.Ast.OpIdentifier id ->
                   id = "CURRENT-POLICY-ID"
                   || id = "CURRENT-SPENDING-UTXO"
                   || List.mem id ctx.select_utxo_names
                   || List.mem id ctx.select_script_names
                   || Field_resolver.find_field_hierarchical
                        ctx.linkage_records ctx.linkage_param_names id <> None
                     && not (is_value_override ctx id)
               | Cabol_common.Ast.OpArrayAccess (_, _)
               | Cabol_common.Ast.OpQualifiedArray (_, _, _) -> true
               | _ -> false
             in
             if already_data then raw
             else
               let lifted = fresh_var "lift" in
               bind_primop PBData [raw] lifted (TVar lifted)
           in
           (match args with
            | [Cabol_common.Ast.OpInteger n; policy_op; name_op] ->
                if is_empty_literal_operand policy_op
                   && is_empty_literal_operand name_op then
                  Transform_v3_helpers.input_lovelace_value_at_index_lookup
                    ctx n
                else
                  Transform_v3_helpers.input_asset_value_at_index_lookup ctx n
                    ~policy_data_term:(lift policy_op)
                    ~name_data_term:(lift name_op)
            | _ ->
                Error.raise (UnsupportedPattern
                  "FUNCTION VALUE-OF-INPUT-ASSET expects \
                   (integer-literal, policy, name)"))
       | "VALUE-OF-MINT-ASSET" ->
           (* Minted-value lookup. Policy/name operands that are
              already Data (LINKAGE field, SELECT binding,
              CURRENT-POLICY-ID, OCCURS element) pass through
              unchanged, otherwise PBData-wrap. *)
           let lift op =
             (* CBL-62: policy/name are one-Data-value positions (the
                lookup consumes one Data each) — the default element
                read, shared with the CALL USING surface. *)
             let raw = transform_operand ctx op in
             let already_data =
               match op with
               | Cabol_common.Ast.OpIdentifier id ->
                   id = "CURRENT-POLICY-ID"
                   || id = "CURRENT-SPENDING-UTXO"
                   || List.mem id ctx.select_utxo_names
                   || List.mem id ctx.select_script_names
                   || Field_resolver.find_field_hierarchical
                        ctx.linkage_records ctx.linkage_param_names id <> None
                     && not (is_value_override ctx id)
               | Cabol_common.Ast.OpArrayAccess (_, _)
               | Cabol_common.Ast.OpQualifiedArray (_, _, _) -> true
               | _ -> false
             in
             if already_data then raw
             else
               let lifted = fresh_var "lift" in
               bind_primop PBData [raw] lifted (TVar lifted)
           in
           (match args with
            | [policy_op; name_op] ->
                Transform_v3_helpers.mint_asset_value_lookup ctx
                  ~policy_data_term:(lift policy_op)
                  ~name_data_term:(lift name_op)
            | _ ->
                Error.raise (UnsupportedPattern
                  "FUNCTION VALUE-OF-MINT-ASSET expects (policy, name)"))
       | _ ->
           (* Unknown function name — fall back to a runtime
              dispatch on a VBuiltin. Codegen will fail loudly if
              this leaks through, which is preferable to silently
              producing wrong output. *)
           TApp (mk_value (VBuiltin fname), arg_terms))
      in
      (* CBL-74 (lane 38): the call's own lowering (argument terms,
         preparation, arity and shape gates) is built above, so every
         error it raises fires before this check. *)
      check_cbl74_function_args ctx call_op;
      call_term

(** Lane 70: flat OCCURS-leaf element access, shared by the
    unqualified read [arr(idx...)] and the qualified read of a
    WORKING-STORAGE declaration [field OF record (idx...)]. Moved
    verbatim out of [transform_operand]'s [No_occurs_above] arm so
    both spellings lower through the one path: the unqualified call
    passes the bare name, the qualified call the field name (the
    qualifier having selected a WS declaration with no OCCURS above
    it). LINKAGE flat leaves keep the legacy anchored lowering in
    [legacy_flat_qualified_read]. *)
and lower_flat_occurs_element_from ctx arr_raw arr_is_linkage indices =
  (* Not inside an OCCURS group: flat-array element access.
     COBOL arr(N) is 1-based, mapping to UPLC list index N-1.
     The OCCURS-subfield path already does this conversion; the
     flat path used to apply N tail-list calls directly, which
     made arr(1) resolve to UPLC index 1. The corresponding
     ListUpdate write path consumes the same N, so this fix
     realigns both read and write to the COBOL convention. *)
  (* For LINKAGE OCCURS leaves (e.g. `05 PKH PIC X(28) OCCURS 3`
     where PKH is itself the OCCURS array, no inner sub-fields)
     the base term is the Data field access chain — a Plutus
     [List Data]. tailList/headList operate on UPLC lists, not on
     Data, so wrap with UnListData first. WS arrays are already
     UPLC List Data via build_data_list_init, so the fallback uses
     the bare term. *)
  let arr_term =
    if arr_is_linkage then
      let unwrapped = fresh_var "arr_unlist" in
      bind_primop PUnListData [arr_raw] unwrapped (TVar unwrapped)
    else
      arr_raw
  in
  let generate_list_access list_term idx =
    match idx with
    | OpInteger n ->
        if n < 1 then
          Error.raise (UnsupportedPattern
            (Printf.sprintf
               "Array index %d is not 1-based" n));
        let cobol_idx = n - 1 in
        let rec apply_tails n term =
          if n <= 0 then
            let k = fresh_cont "head" in
            let result = fresh_var "elem" in
            TLetCont (k, [result], TVar result,
              TPrimApp (PHeadList, [term], k))
          else
            let k = fresh_cont "tail" in
            let tail_result = fresh_var "tail" in
            TLetCont (k, [tail_result],
              apply_tails (n - 1) (TVar tail_result),
              TPrimApp (PTailList, [term], k))
        in
        apply_tails cobol_idx list_term
    | OpDecimal _ ->
        Error.raise (UnsupportedPattern
          "a table subscript must be an integer: a decimal literal cannot index a table (move the truncated value into an integer field first)")
    | _ ->
        (* Dynamic (non-literal) COBOL 1-based index. Mirrors
           ListUpdate.update_at_dynamic_index: emit a fix that
           walks the list while decrementing a 0-based counter,
           returning [headList lst] when the counter reaches 0,
           otherwise recursing on [tailList lst].

           The COBOL 1-based → 0-based conversion happens once
           outside the loop; the recursive body is purely
           0-indexed. *)
        let idx_term = transform_operand ctx idx in
        (* DEF-B-04: a LINKAGE index operand arrives as Data
           [I n]; the walker's counter math needs the raw
           integer (same treatment as the OCCURS-group walker). *)
        let idx_is_data =
          match idx with
          | OpIdentifier id ->
              (not (List.mem_assoc id ctx.local_overrides))
              && Field_resolver.find_field_hierarchical
                   ctx.linkage_records ctx.linkage_param_names id
                 <> None
          | OpQualified _ | OpQualifiedMulti _ | OpQualifiedArray _
          | OpArrayAccess _ -> true
          | OpLiteral _ | OpInteger _ | OpDecimal _ | OpBool _
          | OpFunctionCall _ -> false
        in
        let bind_idx body =
          if idx_is_data then
            let raw = fresh_var "fnd_idxraw" in
            let unwrapped = fresh_var "fnd_idxint" in
            TLet (raw, idx_term,
              bind_primop PUnIData [TVar raw] unwrapped
                (body (TVar unwrapped)))
          else body idx_term
        in
        let find_fn = fresh_var "idx_find" in
        (* DEF-B-09: freshen the self binder. *)
        let self = fresh_var "self" in
        let lst_param = fresh_var "fnd_lst" in
        let idx_param = fresh_var "fnd_idx" in
        let zero_check = fresh_var "fnd_iz" in
        let tail_var = fresh_var "fnd_t" in
        let dec_var = fresh_var "fnd_dec" in
        let one_var = fresh_var "fnd_one" in
        let head_var = fresh_var "fnd_h" in
        let zero_branch =
          bind_primop PHeadList [TVar lst_param] head_var
            (TVar head_var)
        in
        let recurse_branch =
          bind_primop PTailList [TVar lst_param] tail_var
            (TLet (one_var, mk_value (VInt 1),
              bind_primop PSub [TVar idx_param; TVar one_var] dec_var
                (TApp (TApp (TVar self, [TVar tail_var]),
                  [TVar dec_var]))))
        in
        let zero_v = fresh_var "zero" in
        let body_term =
          TLet (zero_v, mk_value (VInt 0),
            let k_eq = fresh_cont "fnd_iz" in
            TLetCont (k_eq, [zero_check],
              TIf (TVar zero_check, zero_branch, recurse_branch),
              TPrimApp (PEq, [TVar idx_param; TVar zero_v], k_eq)))
        in
        let zero_based_idx = fresh_var "fnd_zi" in
        let cobol_one = fresh_var "fnd_cobol_one" in
        bind_idx (fun idx_raw ->
          lane86_align_subscript ctx idx idx_raw (fun idx_term ->
          TLet (find_fn,
            TApp (mk_value (VBuiltin "fix"), [
              TApp (mk_value (VBuiltin "lambda"), [
                TVar self;
                TApp (mk_value (VBuiltin "lambda"), [
                  TVar lst_param;
                  TApp (mk_value (VBuiltin "lambda"), [
                    TVar idx_param;
                    body_term])])])]),
            TLet (cobol_one, mk_value (VInt 1),
              let k_sub = fresh_cont "fnd_zi" in
              TLetCont (k_sub, [zero_based_idx],
                TApp (TApp (TVar find_fn, [list_term]),
                  [TVar zero_based_idx]),
                TPrimApp (PSub, [idx_term; TVar cobol_one],
                  k_sub))))))
  in
  match indices with
  | [idx] -> generate_list_access arr_term idx
  | _ ->
      List.fold_left
        (fun acc_term idx -> generate_list_access acc_term idx)
        arr_term indices

(** Lane 70: name-resolved flat OCCURS-leaf element access. The
    unqualified read resolves the bare name (with its CBL-77
    ambiguity gate); a qualified read of a WORKING-STORAGE item
    resolves the same bare WS binding the writes update. *)
and lower_flat_occurs_element ctx arr indices =
  let arr_raw = fst (transform_identifier ctx arr) in
  let arr_is_linkage =
    Field_resolver.find_field_hierarchical
      ctx.linkage_records ctx.linkage_param_names arr <> None
  in
  lower_flat_occurs_element_from ctx arr_raw arr_is_linkage indices

(** Lane 70: direct-child OCCURS-group element access, shared by the
    unqualified read [arr(idx...)] (when the resolver reports a single
    [Field] step) and the qualified read [field OF record (idx...)]
    selecting the same declaration. Moved verbatim out of
    [transform_operand]'s single-step arm so both spellings lower
    through the one path: the unqualified call passes the bare name
    (used only for the base-root group-name fallback), the qualified
    call the field name. Multi-step descents keep
    [transform_nested_occurs_read]. *)
and lower_direct_occurs_child ctx arr indices
    (occurs_info : Field_resolver.occurs_parent_info) =
  (* Sub-field of OCCURS group: split access at group boundary.
     1. Access the group (single-level TSelect via codegen FIELD-INDEX)
     2. Index the list (OCCURS array access with COBOL 1-based indexing)
     3. Destructure element to extract sub-field (UnConstrData chain,
        or UnMapData for Map-typed groups like MINT). *)
  let group_term =
    field_access_from_result ctx occurs_info.group_result in
  let sub_pos = occurs_info.sub_field_position in
  (* The group's COBOL name lives at the end of field_path. *)
  let group_name =
    let path = occurs_info.group_result.field_path in
    match List.rev path with
    | last :: _ -> last
    | [] -> arr
  in
  let shape = classify_occurs_group ctx group_name in
  (* Walk through [cobol_idx] tail-list applications, then yield
     the head element to the [on_head] continuation. *)
  let walk_to_head cobol_idx list_term on_head =
    let rec apply_tails n term =
      if n <= 0 then
        let k = fresh_cont "head" in
        let elem = fresh_var "elem" in
        TLetCont (k, [elem], on_head elem,
          TPrimApp (PHeadList, [term], k))
      else
        let k = fresh_cont "tail" in
        let tail_result = fresh_var "tail" in
        TLetCont (k, [tail_result],
          apply_tails (n - 1) (TVar tail_result),
          TPrimApp (PTailList, [term], k))
    in
    apply_tails cobol_idx list_term
  in
  (* Destructure an OCCURS-list element via UnConstrData →
     SndPair → access at [sub_pos]. *)
  let constr_subfield elem =
    let pair_var = fresh_var "epair" in
    let fields_var = fresh_var "efields" in
    let result_var = fresh_var "subfield" in
    bind_primop PUnConstrData [TVar elem] pair_var
      (bind_primop PSndPair [TVar pair_var] fields_var
        (let rec access_at list_v pos result body =
           if pos = 0 then
             bind_primop PHeadList [TVar list_v] result body
           else
             let tl = fresh_var "tl" in
             bind_primop PTailList [TVar list_v] tl
               (access_at tl (pos - 1) result body)
         in
         access_at fields_var sub_pos result_var (TVar result_var)))
  in
  (* Flat Map K V destructuring. The OCCURS element is a
     Pair Data Data:
       sub_pos 0 = key   = fstPair
       sub_pos 1 = value = sndPair
     For now we only support these two positions. *)
  let map_subfield entry =
    let result_var = fresh_var "mapsub" in
    if sub_pos = 0 then
      bind_primop PFstPair [TVar entry] result_var (TVar result_var)
    else
      bind_primop PSndPair [TVar entry] result_var (TVar result_var)
  in
  (* Nested Map K (Map K' V): the OCCURS group is a 2-level
     flattened (outer_key, inner_key, inner_value) view, e.g.
     MINT = Value = Map CurrencySymbol (Map TokenName Integer):
       sub_pos 0 = outer key (POLICY-ID)
                 = fstPair entry
       sub_pos 1 = inner key (ASSET-NAME)
                 = fstPair (headList (unMapData (sndPair entry)))
       sub_pos 2 = inner value (QUANTITY)
                 = sndPair (headList (unMapData (sndPair entry)))
     Higher [sub_pos] is unsupported and falls through to
     [constr_subfield] for diagnostics. *)
  let nested_map_subfield entry =
    let res = fresh_var "nmapsub" in
    if sub_pos = 0 then
      bind_primop PFstPair [TVar entry] res (TVar res)
    else
      let inner_data = fresh_var "inner_map" in
      let inner_entries = fresh_var "inner_entries" in
      let inner_head = fresh_var "inner_head" in
      bind_primop PSndPair [TVar entry] inner_data
        (bind_primop PUnMapData [TVar inner_data] inner_entries
          (bind_primop PHeadList [TVar inner_entries] inner_head
            (let pick =
               if sub_pos = 1 then PFstPair
               else PSndPair
             in
             bind_primop pick [TVar inner_head] res (TVar res))))
  in
  (* Pick the per-element destructuring strategy based on the
     group's shape. *)
  let destructure_element elem =
    match shape with
    | OccursList -> constr_subfield elem
    | OccursMap -> map_subfield elem
    | OccursMap2 -> nested_map_subfield elem
  in
  (* For Map groups the outer list to index over is the entries
     of [unMapData group]; for Constr-list groups it's the
     group term itself. Wrap [list_term] so the apply_tails
     walk reaches the right element source. *)
  let wrap_list_source list_term k =
    match shape with
    | OccursList ->
        (* DEF-B-04: the group access chain yields the OCCURS
           list as Plutus [List Data] (a datum field or txInfo
           field); headList/tailList need the UPLC list, so
           unwrap once here — same convention as the flat-array
           path's PUnListData wrap for LINKAGE arrays. *)
        let entries = fresh_var "grp_unlist" in
        bind_primop PUnListData [list_term] entries (k (TVar entries))
    | OccursMap | OccursMap2 ->
        let entries = fresh_var "mentries" in
        bind_primop PUnMapData [list_term] entries (k (TVar entries))
  in
  let generate_indexed_subfield list_term idx =
    wrap_list_source list_term (fun source ->
      match idx with
      | OpInteger n ->
          if n < 1 then
            Error.raise (UnsupportedPattern
              (Printf.sprintf
                 "OCCURS-group subfield index %d is not 1-based" n));
          (* COBOL 1-based → 0-based: subtract 1 *)
          walk_to_head (n - 1) source destructure_element
      | OpDecimal _ ->
          Error.raise (UnsupportedPattern
            "a table subscript must be an integer: a decimal literal cannot index a table (move the truncated value into an integer field first)")
      | _ ->
          (* DEF-B-04 / D-7: dynamic COBOL 1-based index. This
             path used to fall back to the head element silently.
             Emit the same fix-combinator walker the flat-array
             path uses: walk the list while decrementing a
             0-based counter, destructuring the head element when
             the counter reaches 0. Same overrun contract as the
             flat path — headList/tailList on an exhausted list
             fault at runtime. *)
          let idx_term = transform_operand ctx idx in
          (* A LINKAGE index operand arrives as Data [I n]; the
             walker's counter math needs the raw integer. *)
          let idx_is_data =
            match idx with
            | OpIdentifier id ->
                (not (List.mem_assoc id ctx.local_overrides))
                && Field_resolver.find_field_hierarchical
                     ctx.linkage_records ctx.linkage_param_names id
                   <> None
            | OpQualified _ | OpQualifiedMulti _ | OpQualifiedArray _
            | OpArrayAccess _ -> true
            | OpLiteral _ | OpInteger _ | OpDecimal _ | OpBool _
            | OpFunctionCall _ -> false
          in
          let bind_idx body =
            if idx_is_data then
              let raw = fresh_var "fnd_idxraw" in
              let unwrapped = fresh_var "fnd_idxint" in
              TLet (raw, idx_term,
                bind_primop PUnIData [TVar raw] unwrapped
                  (body (TVar unwrapped)))
            else body idx_term
          in
          let find_fn = fresh_var "grp_find" in
          let self = fresh_var "self" in
          let lst_param = fresh_var "fnd_lst" in
          let idx_param = fresh_var "fnd_idx" in
          let zero_check = fresh_var "fnd_iz" in
          let tail_var = fresh_var "fnd_t" in
          let dec_var = fresh_var "fnd_dec" in
          let one_var = fresh_var "fnd_one" in
          let head_var = fresh_var "fnd_h" in
          let zero_v = fresh_var "zero" in
          let zero_branch =
            bind_primop PHeadList [TVar lst_param] head_var
              (destructure_element head_var)
          in
          let recurse_branch =
            bind_primop PTailList [TVar lst_param] tail_var
              (TLet (one_var, mk_value (VInt 1),
                bind_primop PSub [TVar idx_param; TVar one_var]
                  dec_var
                  (TApp (TVar self, [TVar tail_var; TVar dec_var]))))
          in
          let body_term =
            TLet (zero_v, mk_value (VInt 0),
              let k_eq = fresh_cont "fnd_iz" in
              TLetCont (k_eq, [zero_check],
                TIf (TVar zero_check, zero_branch, recurse_branch),
                TPrimApp (PEq, [TVar idx_param; TVar zero_v], k_eq)))
          in
          let zero_based_idx = fresh_var "fnd_zi" in
          let cobol_one = fresh_var "fnd_cobol_one" in
          bind_idx (fun idx_raw ->
            lane86_align_subscript ctx idx idx_raw (fun idx_term ->
            TLet (find_fn,
              TApp (mk_value (VBuiltin "fix"), [
                TApp (mk_value (VBuiltin "lambda"), [
                  TVar self;
                  TApp (mk_value (VBuiltin "lambda"), [
                    TVar lst_param;
                    TApp (mk_value (VBuiltin "lambda"), [
                      TVar idx_param;
                      body_term])])])]),
              TLet (cobol_one, mk_value (VInt 1),
                let k_sub = fresh_cont "fnd_zi" in
                TLetCont (k_sub, [zero_based_idx],
                  TApp (TApp (TVar find_fn, [source]),
                    [TVar zero_based_idx]),
                  TPrimApp (PSub, [idx_term; TVar cobol_one],
                    k_sub)))))))
  in
  (match indices with
   | [idx] -> generate_indexed_subfield group_term idx
   | _ ->
       List.fold_left
         (fun acc_term idx -> generate_indexed_subfield acc_term idx)
         group_term indices)

(** Lane 70: the legacy anchored qualified lowering
    [TSelect (record-access, field)] plus 1-based literal/dynamic
    indexing over the unwrapped list. Kept byte-for-byte for flat
    LINKAGE leaves (Q1's term is already value-correct: it yields the
    same Data element the unqualified read yields; only the consumer
    unwrap was missing) and for qualifier shapes that resolve to no
    declaration (preserving today's diagnostics). *)
and legacy_flat_qualified_read ctx record field indices =
  (* DEF-B-05: this read used to emit [TPrimApp (PListNth, [list;
     idx], fresh_cont "array") with the continuation never bound —
     the CPS validator rejected every program using it — with the
     args swapped against the codegen's [index; list] order, and the
     COBOL 1-based index passed to the 0-based walk (so ARR(0) sent
     the O2 array-access pass into unbounded [generate_access
     (idx-1)] recursion). Mirror the flat-array read path instead:
     1-based literal/dynamic indexing over the unwrapped list. *)
  let arr_raw =
    TSelect (fst (transform_identifier ctx record), field)
  in
  let arr_is_linkage =
    Field_resolver.find_field_hierarchical
      ctx.linkage_records ctx.linkage_param_names record <> None
  in
  let field_term =
    if arr_is_linkage then
      let unwrapped = fresh_var "arr_unlist" in
      bind_primop PUnListData [arr_raw] unwrapped (TVar unwrapped)
    else
      arr_raw
  in
  let one_index () acc_term =
    let k = fresh_cont "head" in
    let result = fresh_var "elem" in
    TLetCont (k, [result], TVar result,
      TPrimApp (PHeadList, [acc_term], k))
  in
  let literal_index n acc_term =
    if n < 1 then
      Error.raise (UnsupportedPattern
        (Printf.sprintf
           "Qualified array index %d is not 1-based (in %s OF %s)"
           n field record));
    let rec apply_tails m term =
      if m <= 0 then one_index () term
      else
        let k = fresh_cont "tail" in
        let tail_result = fresh_var "tail" in
        TLetCont (k, [tail_result],
          apply_tails (m - 1) (TVar tail_result),
          TPrimApp (PTailList, [term], k))
    in
    apply_tails (n - 1) acc_term
  in
  let dynamic_index idx acc_term =
    let idx_term = transform_operand ctx idx in
    (* LINKAGE index operands arrive as Data [I n] — unwrap before
       the walker's counter math (same as the other dynamic walks). *)
    let idx_is_data =
      match idx with
      | OpIdentifier id ->
          (not (List.mem_assoc id ctx.local_overrides))
          && Field_resolver.find_field_hierarchical
               ctx.linkage_records ctx.linkage_param_names id <> None
      | OpQualified _ | OpQualifiedMulti _ | OpQualifiedArray _
      | OpArrayAccess _ -> true
      | OpLiteral _ | OpInteger _ | OpDecimal _ | OpBool _ | OpFunctionCall _ -> false
    in
    let bind_idx body =
      if idx_is_data then
        let raw = fresh_var "qa_idxraw" in
        let unwrapped = fresh_var "qa_idxint" in
        TLet (raw, idx_term,
          bind_primop PUnIData [TVar raw] unwrapped (body (TVar unwrapped)))
      else body idx_term
    in
    let find_fn = fresh_var "qa_find" in
    let self = fresh_var "self" in
    let lst_param = fresh_var "qa_lst" in
    let idx_param = fresh_var "qa_idx" in
    let zero_check = fresh_var "qa_iz" in
    let tail_var = fresh_var "qa_t" in
    let dec_var = fresh_var "qa_dec" in
    let one_var = fresh_var "qa_one" in
    let head_var = fresh_var "qa_h" in
    let zero_v = fresh_var "zero" in
    let zero_branch =
      bind_primop PHeadList [TVar lst_param] head_var (TVar head_var)
    in
    let recurse_branch =
      bind_primop PTailList [TVar lst_param] tail_var
        (TLet (one_var, mk_value (VInt 1),
          bind_primop PSub [TVar idx_param; TVar one_var] dec_var
            (TApp (TVar self, [TVar tail_var; TVar dec_var]))))
    in
    let body_term =
      TLet (zero_v, mk_value (VInt 0),
        let k_eq = fresh_cont "qa_iz" in
        TLetCont (k_eq, [zero_check],
          TIf (TVar zero_check, zero_branch, recurse_branch),
          TPrimApp (PEq, [TVar idx_param; TVar zero_v], k_eq)))
    in
    let zero_based_idx = fresh_var "qa_zi" in
    let cobol_one = fresh_var "qa_cobol_one" in
    bind_idx (fun idx_raw ->
      lane86_align_subscript ctx idx idx_raw (fun idx_term ->
      TLet (find_fn,
        TApp (mk_value (VBuiltin "fix"), [
          TApp (mk_value (VBuiltin "lambda"), [
            TVar self;
            TApp (mk_value (VBuiltin "lambda"), [
              TVar lst_param;
              TApp (mk_value (VBuiltin "lambda"), [
                TVar idx_param;
                body_term])])])]),
        TLet (cobol_one, mk_value (VInt 1),
          let k_sub = fresh_cont "qa_zi" in
          TLetCont (k_sub, [zero_based_idx],
            TApp (TApp (TVar find_fn, [acc_term]), [TVar zero_based_idx]),
            TPrimApp (PSub, [idx_term; TVar cobol_one], k_sub))))))
  in
  let access idx acc_term =
    match idx with
    | OpInteger n -> literal_index n acc_term
      | OpDecimal _ ->
          Error.raise (UnsupportedPattern
            "a table subscript must be an integer: a decimal literal cannot index a table (move the truncated value into an integer field first)")
    | _ -> dynamic_index idx acc_term
  in
  match indices with
  | [idx] -> access idx field_term
  | _ -> List.fold_left (fun acc_term idx -> access idx acc_term)
           field_term indices

and transform_nested_occurs_read ?loc ctx arr indices
    (info : Field_resolver.occurs_parent_info) =
  (* Lane 64: subscripted read of a LINKAGE leaf under intermediate
     groups below an OCCURS table (or under nested OCCURS tables).
     The direct-child shape keeps the historical inline lowering in
     [transform_operand]; this path handles the multi-step descent:
     index the table at the OCCURS level, then walk the intermediate
     groups to the leaf. Shared-PERFORM function bodies lower through
     [transform_operand], so the pasted and the shared path run this
     same code (the single lowering path). Strictness matches the
     flat-leaf reader: a wrong-kind list or element, or a short list,
     fails in a builtin (unListData/unConstrData/headList/tailList),
     never reads silently. *)
  let group_term = field_access_from_result ctx info.group_result in
  (* Lane 64r3 (R1): a base-root descent has an empty group path — the
     record param holds the table itself — so the outermost level is
     the param (record) name, which is the table's own name. *)
  let outer_name =
    match List.rev info.group_result.field_path with
    | last :: _ -> last
    | [] -> info.group_result.param_name
  in
  let table_names =
    List.filter_map
      (function
        | Field_resolver.Table name -> Some name
        | Field_resolver.Field _ -> None)
      info.steps
  in
  let levels = String.concat ", " (outer_name :: table_names) in
  let need = 1 + List.length table_names in
  let have = List.length indices in
  let arity_msg () =
    Printf.sprintf "%s needs %d subscript%s (one per OCCURS level: %s); got %d"
      arr need
      (if need = 1 then "" else "s")
      levels have
  in
  if have <> need then raise_cbl82 ctx ?loc (arity_msg ());
  if have <> need then
    (* Defensive: the CBL-82 gate above is Cardano-only; on other
       targets a mismatch reaches here — fail closed at runtime, never
       read silently. *)
    TError "CBL-82: OCCURS subscript count mismatch"
  else
    (* Select the subordinate at [pos] from a Constr-valued group
       element: unConstrData, then walk the fields list. *)
    let nselect_field constr_data pos k =
      let pair_var = fresh_var "nsub_pair" in
      let fields_var = fresh_var "nsub_fields" in
      let result_var = fresh_var "nsub_field" in
      bind_primop PUnConstrData [constr_data] pair_var
        (bind_primop PSndPair [TVar pair_var] fields_var
           (let rec access_at list_v p =
              if p = 0 then
                bind_primop PHeadList [list_v] result_var
                  (k (TVar result_var))
              else
                let tl = fresh_var "nsub_tail" in
                bind_primop PTailList [list_v] tl
                  (access_at (TVar tl) (p - 1))
            in
            access_at (TVar fields_var) pos))
    in
    (* Walk to the [cobol_idx]-th tail, then hand the head element's
       variable name to [on_head]. *)
    let nwalk_to_head cobol_idx list_term on_head =
      let rec apply_tails n term =
        if n <= 0 then
          let k = fresh_cont "nsub_head" in
          let elem = fresh_var "nsub_elem" in
          TLetCont (k, [elem], on_head elem, TPrimApp (PHeadList, [term], k))
        else
          let k = fresh_cont "nsub_tail" in
          let tail_result = fresh_var "nsub_tail" in
          TLetCont (k, [tail_result],
            apply_tails (n - 1) (TVar tail_result),
            TPrimApp (PTailList, [term], k))
      in
      apply_tails cobol_idx list_term
    in
    (* Index a List-valued table: unwrap the Data list, then walk to
       the COBOL 1-based element. The dynamic-index walker is the same
       fix-combinator shape as the single-step path (LINKAGE index
       operands arrive as Data and are unwrapped before the counter
       math); overrun fails in headList/tailList like the flat path. *)
    let nunlist_walk list_data idx on_head =
      let entries = fresh_var "nsub_unlist" in
      bind_primop PUnListData [list_data] entries
        (match idx with
         | OpInteger n ->
             if n < 1 then
               Error.raise (UnsupportedPattern
                 (Printf.sprintf
                    "OCCURS-group subfield index %d is not 1-based" n));
             nwalk_to_head (n - 1) (TVar entries) on_head
         | OpDecimal _ ->
             Error.raise (UnsupportedPattern
               "a table subscript must be an integer: a decimal literal cannot index a table (move the truncated value into an integer field first)")
         | _ ->
             let idx_term = transform_operand ctx idx in
             let idx_is_data =
               match idx with
               | OpIdentifier id ->
                   (not (List.mem_assoc id ctx.local_overrides))
                   && Field_resolver.find_field_hierarchical
                        ctx.linkage_records ctx.linkage_param_names id
                     <> None
               | OpQualified _ | OpQualifiedMulti _ | OpQualifiedArray _
               | OpArrayAccess _ -> true
               | OpLiteral _ | OpInteger _ | OpDecimal _ | OpBool _
               | OpFunctionCall _ -> false
             in
             let bind_idx body =
               if idx_is_data then
                 let raw = fresh_var "nsub_idxraw" in
                 let unwrapped = fresh_var "nsub_idxint" in
                 TLet (raw, idx_term,
                   bind_primop PUnIData [TVar raw] unwrapped
                     (body (TVar unwrapped)))
               else body idx_term
             in
             let find_fn = fresh_var "nsub_find" in
             let self = fresh_var "nsub_self" in
             let lst_param = fresh_var "nsub_lst" in
             let idx_param = fresh_var "nsub_idx" in
             let zero_check = fresh_var "nsub_iz" in
             let tail_var = fresh_var "nsub_t" in
             let dec_var = fresh_var "nsub_dec" in
             let one_var = fresh_var "nsub_one" in
             let head_var = fresh_var "nsub_h" in
             let zero_v = fresh_var "nsub_zero" in
             let zero_branch =
               bind_primop PHeadList [TVar lst_param] head_var
                 (on_head head_var)
             in
             let recurse_branch =
               bind_primop PTailList [TVar lst_param] tail_var
                 (TLet (one_var, mk_value (VInt 1),
                   bind_primop PSub [TVar idx_param; TVar one_var] dec_var
                     (TApp (TVar self, [TVar tail_var; TVar dec_var]))))
             in
             let body_term =
               TLet (zero_v, mk_value (VInt 0),
                 let k_eq = fresh_cont "nsub_iz" in
                 TLetCont (k_eq, [zero_check],
                   TIf (TVar zero_check, zero_branch, recurse_branch),
                   TPrimApp (PEq, [TVar idx_param; TVar zero_v], k_eq)))
             in
             let zero_based_idx = fresh_var "nsub_zi" in
             let cobol_one = fresh_var "nsub_cobol_one" in
             bind_idx (fun idx_term ->
               TLet (find_fn,
                 TApp (mk_value (VBuiltin "fix"), [
                   TApp (mk_value (VBuiltin "lambda"), [
                     TVar self;
                     TApp (mk_value (VBuiltin "lambda"), [
                       TVar lst_param;
                       TApp (mk_value (VBuiltin "lambda"), [
                         TVar idx_param;
                         body_term])])])]),
                 TLet (cobol_one, mk_value (VInt 1),
                   let k_sub = fresh_cont "nsub_zi" in
                   TLetCont (k_sub, [zero_based_idx],
                     TApp (TApp (TVar find_fn, [TVar entries]),
                       [TVar zero_based_idx]),
                     TPrimApp (PSub, [idx_term; TVar cobol_one],
                       k_sub))))))
    in
    let map_unsupported name =
      raise_cbl82 ctx ?loc
        (Printf.sprintf
           "%s cannot be read through MAP group %s; nested tables under \
            a map are not supported" arr name);
      TError "CBL-82: MAP group in descent"
    in
    let rec descend elem_term steps idxs =
      match steps with
      | [] -> (
          match idxs with
          | [] -> elem_term
          | _ :: _ -> TError "CBL-82: too many subscripts")
      | Field_resolver.Field pos :: rest ->
          nselect_field elem_term pos (fun selected ->
            descend selected rest idxs)
      | Field_resolver.Table name :: rest -> (
          match idxs with
          | [] -> TError "CBL-82: too few subscripts"
          | idx :: rest_idx -> (
              match classify_occurs_group ctx name with
              | OccursMap | OccursMap2 -> map_unsupported name
              | OccursList ->
                  nunlist_walk elem_term idx (fun elem ->
                    descend (TVar elem) rest rest_idx)))
    in
    (match indices with
     | [] -> TError "CBL-82: OCCURS subscript count mismatch"
     | first :: rest -> (
         match classify_occurs_group ctx outer_name with
         | OccursMap | OccursMap2 -> map_unsupported outer_name
         | OccursList ->
             nunlist_walk group_term first (fun elem ->
               descend (TVar elem) info.steps rest)))

(** DEF-B-03: numeric REDEFINES write path. Reads of a REDEFINES field
    always extract from the base, so a plain TLet rebinding of the
    shadow name would be invisible to every later read. Writes instead
    splice the value into the base field's digits:
      base' = high*10^q + value*10^p + low
    where p digits sit strictly right of the window and q at-or-right
    (left-anchored window of [length] digits at [offset] in a
    total_len-digit base). Returns None when [id] is not a REDEFINES
    field; numeric only — the extraction read path is numeric too. *)
let redefines_splice_write ctx id value_term =
  match List.assoc_opt id ctx.redefines with
  | None -> None
  | Some (base_field, info) ->
      let total_len = redefines_base_total_len info in
      let p = max 0 (total_len - info.offset - info.length) in
      let q = max 0 (total_len - info.offset) in
      let bind op args var body =
        let k = fresh_cont "rw" in
        TLetCont (k, [var], body, TPrimApp (op, args, k))
      in
      let base = fst (transform_identifier ctx base_field) in
      let base_var = fresh_var "rw_base" in
      let bind_base body =
        TLet (base_var, base, body)
      in
      let base' = TVar base_var in
      let low_digits k =
        (* base mod 10^p = base - (base/10^p)*10^p; [k] receives the
           variable holding the low digits. *)
        let lp = fresh_var "rw_lp" in
        let lows = fresh_var "rw_lows" in
        let low = fresh_var "rw_low" in
        bind PDiv [base'; mk_value (VInt (pow10 p))] lp
          (bind PMul [TVar lp; mk_value (VInt (pow10 p))] lows
            (bind PSub [base'; TVar lows] low (k low)))
      in
      if p = 0 && q = 0 then
        (* the window is the whole base field *)
        Some (TLet (base_field, value_term, mk_value VUnit))
      else if q = 0 then
        (* left-anchored window, digits remain to the right *)
        let shifted = fresh_var "rw_shifted" in
        let sum = fresh_var "rw_sum" in
        Some (bind_base
          (bind PMul [value_term; mk_value (VInt (pow10 p))] shifted
            (low_digits (fun low ->
               bind PAdd [TVar shifted; TVar low] sum
                 (TLet (base_field, TVar sum, mk_value VUnit))))))
      else begin
        let high = fresh_var "rw_high" in
        let scaled = fresh_var "rw_scaled" in
        let shifted = fresh_var "rw_shifted" in
        let s1 = fresh_var "rw_s1" in
        let sum = fresh_var "rw_sum" in
        let p_shift body =
          if p = 0 then body
          else
            bind PMul [value_term; mk_value (VInt (pow10 p))] shifted body
        in
        let p_addend = if p = 0 then value_term else TVar shifted in
        Some (bind_base
          (p_shift
            (bind PDiv [base'; mk_value (VInt (pow10 q))] high
              (bind PMul [TVar high; mk_value (VInt (pow10 q))] scaled
                (bind PAdd [TVar scaled; p_addend] s1
                  (if p = 0 then
                     (* s1 is already the complete new base *)
                     TLet (base_field, TVar s1, mk_value VUnit)
                   else
                     low_digits (fun low ->
                       bind PAdd [TVar s1; TVar low] sum
                         (TLet (base_field, TVar sum, mk_value VUnit)))))))))
      end

(** Lane 76 r7: record a write through a REDEFINES alias. The
    splice stores into the base field, not the alias: a whole
    window stores the value verbatim (the caller's representation
    of it), a partial window stores digit arithmetic (a native
    integer). Inert until the r7 consumers read the cell. *)
let lane76_record_splice_write ctx id stored_repr =
  match List.assoc_opt id ctx.Transform_context.redefines with
  | Some (base_field, info) ->
      if redefines_window_is_whole info then
        Transform_context.lane76_record_repr ctx base_field stored_repr
      else
        Transform_context.lane76_record_repr ctx base_field
          Transform_context.Lane76_int
  | None -> ()

(** Lift a CABOL operand into a Plutus [Data] value, deciding the
    correct wrapping based on what the operand is. Used by the
    Value-Map lookup callers (CALL and FUNCTION surfaces) where
    the pair keys are Data-typed and operands must match.

    Three classes of operand:
    - Already-Data sources: level-01 LINKAGE records, LINKAGE
      fields/sub-fields, SELECT UTXO-REFERENCE bindings,
      SELECT SCRIPT-HASH bindings,
      CURRENT-POLICY-ID (the minting policy's own currency symbol,
      bound by the preamble to a [B hash] Data). Pass through
      unchanged.
    - Bytestring sources: PIC X identifiers and string literals.
      Wrap with [PBData] to form [B bytes].
    - Integer sources: PIC 9 / S9 identifiers, integer literals.
      Wrap with [PIData] to form [I n].

    [~whole] marks a whole-value read (see [whole_reason]); [None]
    (the default) is an element read. CALL-subsurface builders whose
    parameter accepts ANY Data value (data-equals) pass [Data_any];
    every other caller keeps the element check. A whole-table
    WORKING-STORAGE read yields a UPLC [list data]
    ([whole_read_is_ws_list]), so it is wrapped with [listData];
    LINKAGE whole reads are already Data; scalar operands keep the
    lift exactly as at base. *)
let lift_operand_to_data ?(whole = None) ctx op =
  let op_node =
    Cabol_common.Ast.{
      loc = { filename = ""; line_start = 0; col_start = 0;
              line_end = 0; col_end = 0 };
      node = AEOperand op
    }
  in
  let raw = transform_operand ~whole ctx op in
  let already_data =
    match op with
    | Cabol_common.Ast.OpIdentifier id ->
        (* Preamble-bound Data names from V3 ScriptInfo destructuring.
           CURRENT-POLICY-ID (Minting), CURRENT-CERTIFICATE
           (Certifying), CURRENT-STAKE-CRED (Rewarding), CURRENT-VOTER
           (Voting), CURRENT-PROPOSAL (Proposing) all hold raw Data
           Constr or Data Bytestring values. CURRENT-CERT-INDEX and
           CURRENT-PROPOSAL-INDEX are bound as already-unwrapped raw
           integers (the preamble applies UnIData), so they are NOT
           in this list. *)
        id = "CURRENT-POLICY-ID"
        || id = "CURRENT-SPENDING-UTXO"
        || id = "CURRENT-CERTIFICATE"
        || id = "CURRENT-STAKE-CRED"
        || id = "CURRENT-VOTER"
        || id = "CURRENT-PROPOSAL"
        || Utils.is_data_bound id
        || List.mem id ctx.select_utxo_names
        || List.mem id ctx.select_script_names
        || Field_resolver.find_field_hierarchical
             ctx.linkage_records ctx.linkage_param_names id <> None
           && not (is_value_override ctx id)
    | Cabol_common.Ast.OpQualified (field, record) ->
        Field_resolver.resolve_qualified_field
          ctx.linkage_records ctx.linkage_param_names field [record] <> None
    | Cabol_common.Ast.OpQualifiedMulti (field, records) ->
        Field_resolver.resolve_qualified_field
          ctx.linkage_records ctx.linkage_param_names field records <> None
    | Cabol_common.Ast.OpArrayAccess (_, _) ->
        (* Array element reads via OpArrayAccess yield Data values
           regardless of LINKAGE / WS origin — LINKAGE OCCURS lists
           are List Data already, and WS OCCURS arrays are
           initialized as List Data by build_data_list_init. *)
        true
    | Cabol_common.Ast.OpQualifiedArray (_, _, _) ->
        true
    | _ -> false
  in
  (* Lane 80: the reaching representation decides the lift. A
     proven Data value passes through; a proven native integer or
     bytestring wraps with its own constructor; anything unproven,
     and every whole-table list read, keeps main's lift
     byte-for-byte. *)
  (match
     (if whole <> None && whole_read_is_ws_list ctx op then None
      else lane76_read_lift ctx op)
   with
  | Some `Raw -> raw
  | Some (`Wrap primop) ->
      let lifted = fresh_var "lift" in
      bind_primop primop [raw] lifted (TVar lifted)
  | None -> (
      if already_data then raw
      else if whole <> None && whole_read_is_ws_list ctx op then
        (* A whole-table WORKING-STORAGE read: the term is a UPLC
           [list data], so it takes [listData] (one Data list), not the
           scalar lift. *)
        let listed = fresh_var "whole_list" in
        bind_primop PListData [raw] listed (TVar listed)
      else
        let bs = is_bytestring_expr ctx op_node in
        let primop = if bs then PBData else PIData in
        let lifted = fresh_var "lift" in
        bind_primop primop [raw] lifted (TVar lifted)))


(** Transform arithmetic expression.
    LINKAGE datum fields are Data in V3 — automatically applies UnIData
    when a leaf operand resolves to a LINKAGE field.

    [~statement] names the enclosing arithmetic statement for the
    lane-38 CBL-75 diagnostic (COMPUTE at the compute site, ADD and
    SUBTRACT at the statement hooks in [Transform]); positions
    without a statement (for example arithmetic embedded in a
    condition) use the generic "arithmetic" label. *)

let rec transform_arith_expr ?(statement = "arithmetic") ctx expr =
  TLocated (expr.loc, transform_arith_expr_body ~statement ctx expr)

and transform_arith_expr_body ~statement ctx expr =
  match expr.node with
  (* CBL-62: the operand expression's own span locates the refusal at
     the offending reference (finding 5), not the statement start. *)
  | AEOperand op -> transform_operand ~loc:expr.loc ctx op
  | AEBinary (left, op, right) ->
      let k = fresh_cont "arith" in
      let x = fresh_var "x" in
      let y = fresh_var "y" in
      let result_var = fresh_var "result" in
      let left_is_data = is_linkage_field_expr ctx left in
      let right_is_data = is_linkage_field_expr ctx right in
      (* The arm keeps its original inline shape, so fresh-variable
         numbering is unchanged. The CBL-75 check runs after the whole
         arm term is built — hence after both side lowerings (whose
         errors fire first) — and allocates nothing itself. *)
      let arith_term =
        TLetCont (k, [result_var], TVar result_var,
        TLet (x, transform_arith_expr ~statement ctx left,
          TLet (y, transform_arith_expr ~statement ctx right,
            maybe_unwrap_int left_is_data x (fun x_ref ->
              maybe_unwrap_int right_is_data y (fun y_ref ->
                TPrimApp (transform_arith_op op,
                  [TVar x_ref; TVar y_ref], k)))))) in
      check_cbl75_arith_sides ctx ~statement left right;
      arith_term
  | AELengthOf id ->
      (* LENGTH OF <id>: count items in a list-valued identifier —
         see [lower_length_of] for the table-first, group, and scalar
         rules (round 4: tables keep the base list count, CBL-71 only
         for groups without OCCURS). The description is the lane-37
         classification resolution's WS answer ([None] keeps today's
         lowering for aliases — which keep the list-count lowering
         exactly — and undeclared names; round 6: a carrying
         override answers its item's own declaration, so a PIC 9
         accumulator measures the digit width and a PIC X
         accumulator the run-time bytes). Round 7 (controller
         decision 5): a linkage-denoting leaf read with a proven
         [Int] LINKAGE description measures the digit-width
         constant — reading the same binding other reads use, so no
         free variable (the pre-existing fault when the list-count
         path met a linkage name). Anything else linkage keeps
         today's lowering. Midnight keeps its own AELengthOf
         lowering and is untouched. *)
      let decl = resolve_operand_decl ctx (OpIdentifier id) in
      (* B1: LENGTH OF consults the classifier for the operand it
         measures, through the shared resolution. *)
      let kind = operand_runtime_kind ctx (OpIdentifier id) in
      (* F2: the LINKAGE chain the measurement reads, if any. *)
      let linkage_chain = lane37_measured_linkage_chain ctx id decl in
      let linkage_occurs =
        match linkage_chain with
        | Some chain -> nearest_occurs_desc chain <> None
        | None -> false
      in
      (* Lane 62 round 2: an unsubscripted OCCURS leaf has no defined
         value — refuse located on both paths before the list-count
         lowering can go free-variable (pasted) or fault
         (shared). Tables, WS leaves and exempt names keep today's
         lowering. *)
      refuse_bare_occurs_leaf_length_of ctx expr id linkage_chain;
      let linkage_width =
        if linkage_occurs then None
        else
          match decl with
          | D_bare (R_linkage _) -> lane37_linkage_int_width ctx id
          | D_bare (R_override _) -> (
              match override_holding_of ctx id with
              | H_linkage_item _ -> lane37_linkage_int_width ctx id
              | H_ws_item _ | H_alias _ | H_other -> None)
          | _ -> None
      in
      let read_scalar () = fst (transform_identifier ctx id) in
      (match linkage_width with
      | Some width -> mk_value (VInt width)
      | None -> (
          match linkage_chain with
          | None ->
              let ws_desc =
                match decl with
                | D_bare (R_ws chain) -> ws_chain_length_table chain
                | D_bare (R_override _) -> (
                    match override_holding_of ctx id with
                    | H_ws_item chain -> ws_chain_length_table chain
                    | H_linkage_item _ | H_alias _ | H_other -> None)
                | _ -> None
              in
              lower_length_of ctx expr kind ws_desc read_scalar id
          | Some _ when linkage_occurs ->
              (* F2: an OCCURS-carrying LINKAGE chain keeps the base
                 term (MAIN behavior). *)
              lower_length_of ctx expr kind None read_scalar id
          | Some chain -> (
              match List.rev chain with
              | leaf :: _ when has_data_children leaf ->
                  (* F2: a non-OCCURS LINKAGE group stays CBL-71 —
                     the member hint reads the group's own members. *)
                  lower_length_of ctx expr kind (Some leaf) read_scalar id
              | leaf :: _
                when lane37_linkage_desc_kind leaf = `Bytes
                  || lane37_linkage_is_byte_string_leaf leaf ->
                  (* F2: a proven Bytes leaf measures the run-time
                     byte length of the lowering's own LINKAGE read —
                     unwrapping first only when that read binds Data
                     (direct access or read cache); a threaded
                     paragraph parameter already holds the native.
                     Lane 65 (ITEM B): a PIC X/A USAGE BYTE-STRING
                     leaf measures the same way. *)
                  let k = fresh_cont "len" in
                  let len_result = fresh_var "len_result" in
                  let v = fresh_var "len_bs" in
                  let u = fresh_var "len_unwrap" in
                  TLetCont (k, [len_result], TVar len_result,
                    TLet (v, read_scalar (),
                      if lane37_linkage_read_is_data ctx id decl then
                        bind_primop PUnBData [TVar v] u
                          (TPrimApp (PLengthOfByteString, [TVar u], k))
                      else
                        TPrimApp (PLengthOfByteString, [TVar v], k)))
              | _ ->
                  lower_length_of ctx expr kind None read_scalar id)))

(** Transform condition.

    Operand-type dispatch:
    - Bytestring vs bytestring → PEqualsByteString / PLessThanByteString.
    - LINKAGE Data operand → wrap with PUnIData before integer compare,
      so an int-typed LINKAGE field can still be compared against a
      WS scalar.
    - Default integer comparison via PEq / PLt.

    The dispatch happens BEFORE the UnIData wrapper so we don't
    accidentally unwrap a bytestring as if it were Data-encoded. *)

(** Shared walker for CondContains / CondContainsOp (#159).

    Walks a Plutus [List Data] looking for an element that equals
    [item_data] (via PEqualsData). The list source is opened via
    [Transform_v3_helpers.with_iter_list], which navigates a
    FIELD-INDEX'd OCCURS LINKAGE field into the right txInfo
    position + applies UnListData, and falls back to a bare WS
    variable name when the target isn't a FIELD-INDEX subordinate.
    Either way the walker receives a UPLC list whose elements are
    Data values, and PEqualsData compares two Data values
    type-agnostically — works for List of B (bytestrings),
    List of I (integers), List of Constr (records), etc. *)
and cond_contains_walker ctx list_id item_data =
  (* DEF-B-09: freshen the self binder. *)
  let self_v = fresh_var "self" in
  let check_fn = fresh_var "check_contains" in
  let lst_param = fresh_var "lst" in
  let item_param = fresh_var "item" in
  let k_null = fresh_cont "null_check" in
  let null_result = fresh_var "null_result" in
  let k_head = fresh_cont "head_check" in
  let k_eq = fresh_cont "eq_check" in
  let k_tail = fresh_cont "tail_check" in
  let is_null = fresh_var "is_null" in
  let head_val = fresh_var "head" in
  let is_eq = fresh_var "is_eq" in
  let tail_val = fresh_var "tail" in
  (* The emptiness probe is a single [PNullList] test on the current
     spine cell — O(1) per recursion level, so each chain is descended
     exactly once by the search walk below. Probing via [PListLength]
     here would re-descend the whole remaining chain at every level:
     the length primop codegens to a full null/tail/addInteger walk
     ([List_helpers.generate_list_length]), so every authorized chain
     was measured once to decide emptiness and then searched again.
     The check itself is unchanged: empty ⟺ length zero, and head/tail
     stay guarded by this explicit null test (no builtin-fault path). *)
  let check_body =
    TLetCont (k_null, [null_result], TVar null_result,
      TLet (is_null, TPrimApp (PNullList, [TVar lst_param], k_null),
        TIf (TVar is_null,
          mk_value (VBool false),
          TLetCont (k_head, [head_val],
            TLetCont (k_eq, [is_eq],
              TIf (TVar is_eq, mk_value (VBool true),
                TLetCont (k_tail, [tail_val],
                  TApp (TVar check_fn, [TVar tail_val; TVar item_param]),
                  TPrimApp (PTailList, [TVar lst_param], k_tail))),
              TPrimApp (PEqualsData,
                [TVar head_val; TVar item_param], k_eq)),
            TPrimApp (PHeadList, [TVar lst_param], k_head)))))
  in
  let walker_fix =
    TApp (mk_value (VBuiltin "fix"), [
      TApp (mk_value (VBuiltin "lambda"), [
        TVar self_v;
        TApp (mk_value (VBuiltin "lambda"), [
          TVar lst_param;
          TApp (mk_value (VBuiltin "lambda"), [
            TVar item_param;
            TLet (check_fn, TVar self_v, check_body)])])])])
  in
  Transform_v3_helpers.with_iter_list ctx list_id (fun list_var ->
    TLet (check_fn, walker_fix,
      TApp (TApp (TVar check_fn, [mk_var list_var]), [item_data])))

(** First data_description named [name] anywhere in the linkage
    records (classify_occurs_group's scan): the leaf declaration the
    IS [NOT] OMITTED probe reads its shape from. *)
and find_datum_description linkage_records name =
  let rec scan entries =
    List.find_map
      (fun entry ->
         match entry.node with
         | DataDescription d when same_ident d.name name -> Some d
         | DataDescription d -> scan d.subordinates
         | ConditionName _ -> None)
      entries
  in
  List.find_map
    (fun (_record_name, _loc, entries) -> scan entries)
    linkage_records

(** True iff [id] is a V3 ScriptInfo identity name
    ([scriptinfo_name_purposes]): the preamble binds the raw name, so
    a comparison read of it is bound exactly as main compiled it; a
    wrong-purpose read is refused by [require_scriptinfo_name_purpose]
    on the normal path, which this refusal must not preempt. *)
and is_scriptinfo_name id =
  List.exists
    (fun (n, _, _) -> same_ident n id)
    scriptinfo_name_purposes

(** Lane 44 r8 (G1): every OCCURS ... INDEXED BY name in a DATA
    DIVISION entry list, recursing into subordinates (a table's
    index lives on the table item's own OCCURS clause; nested
    tables nest). The lowering never resolves these (an INDEXED BY
    read keeps its [R_unknown] lowering, exactly as main lowers
    it); the list only exempts them from the undeclared-comparison
    refusal, which must not newly refuse a name the DATA DIVISION
    binds. *)
and lane86_exact ctx ~statement ~zero expr k =
  match expr.node with
  | AEOperand op ->
      let raw = transform_operand ~loc:expr.loc ctx op in
      let is_data = is_linkage_field_expr ctx expr in
      let scale = lane86_operand_scale ctx op in
      if scale = 0 then
        (* Denominator one: no pow10 bind. A variable or constant
           operand needs no read bind either (free to reference);
           anything else is bound once so it still evaluates once. *)
        let den = mk_value (VInt 1) in
        (match raw with
        | TVar y ->
            maybe_unwrap_int is_data y (fun u ->
                k (TVar u) den true)
        | TValue _ when not is_data -> k raw den true
        | _ ->
            let x = fresh_var "ex" in
            TLet
              ( x,
                raw,
                maybe_unwrap_int is_data x (fun u ->
                    k (TVar u) den true) ))
      else
        let x = fresh_var "ex" in
        let d = fresh_var "exden" in
        TLet
          ( x,
            raw,
            maybe_unwrap_int is_data x (fun u ->
                lane86_bind_pow10 scale d (k (TVar u) (TVar d) false)) )
  | AEBinary (l, (Add | Subtract | Multiply as op), r) ->
      check_cbl75_arith_sides ctx ~statement l r;
      lane86_exact ctx ~statement ~zero l (fun n1 d1 one1 ->
          lane86_exact ctx ~statement ~zero r (fun n2 d2 one2 ->
              lane86_exact_combine op n1 d1 one1 n2 d2 one2 k))
  | AEBinary (l, Divide, r) ->
      check_cbl75_arith_sides ctx ~statement l r;
      lane86_exact ctx ~statement ~zero l (fun n1 d1 one1 ->
          lane86_exact ctx ~statement ~zero r (fun n2 d2 one2 ->
              (* Normalise the divisor sign (d2 > 0 invariant): when
                 n2 < 0 use -n2. The guard then proves den > 0: a
                 genuine exact-zero divisor routes to [zero], which
                 the hoisted classic guard misses when the truncated
                 divisor value is nonzero. Lane 86 r28 (review r26
                 B3): negating the divisor alone flips the quotient
                 sign (7 / -2 gave +4), so negate the numerator too:
                 both arms select the negated value under [neg]. *)
              let neg = fresh_var "exneg" and n2n = fresh_var "exn2n" in
              let n2_neg = fresh_var "exn2neg" in
              let n1n = fresh_var "exn1n" and n1_neg = fresh_var "exn1neg" in
              lane86_binop PLt n2 (mk_value (VInt 0)) neg
                (lane86_binop PSub
                   (mk_value (VInt 0))
                   n2 n2_neg
                   (lane86_binop PSub
                      (mk_value (VInt 0))
                      n1 n1_neg
                      (TLet
                         ( n2n,
                           TIf (TVar neg, TVar n2_neg, n2),
                           TLet
                             ( n1n,
                               TIf (TVar neg, TVar n1_neg, n1),
                               lane86_exact_div_guard (TVar n2n) zero
                                 (lane86_exact_combine Divide (TVar n1n)
                                    d1 one1 (TVar n2n) d2 one2 k) ) ))))))
  | AELengthOf _ ->
      let t = transform_arith_expr ~statement ctx expr in
      k t (mk_value (VInt 1)) true

and lane86_exact_combine op n1 d1 one1 n2 d2 one2 k =
  match op with
  | Add | Subtract ->
      let add = match op with Add -> PAdd | _ -> PSub in
      if one1 && one2 then
        (* (n1/1) +/- (n2/1): one primop, den stays 1. *)
        let nv = fresh_var "exn" in
        lane86_binop add n1 n2 nv (k (TVar nv) (mk_value (VInt 1)) true)
      else if one1 then
        (* (n1/1) +/- (n2/d2) = (n1*d2 +/- n2)/d2. *)
        let t1 = fresh_var "exa" and nv = fresh_var "exn" in
        lane86_binop PMul n1 d2 t1
          (lane86_binop add (TVar t1) n2 nv (k (TVar nv) d2 false))
      else if one2 then
        (* (n1/d1) +/- (n2/1) = (n1 +/- n2*d1)/d1. *)
        let t2 = fresh_var "exb" and nv = fresh_var "exn" in
        lane86_binop PMul n2 d1 t2
          (lane86_binop add n1 (TVar t2) nv (k (TVar nv) d1 false))
      else
        let t1 = fresh_var "exa" and t2 = fresh_var "exb" in
        let nv = fresh_var "exn" and dv = fresh_var "exd" in
        lane86_binop PMul n1 d2 t1
          (lane86_binop PMul n2 d1 t2
             (lane86_binop add (TVar t1) (TVar t2) nv
                (lane86_binop PMul d1 d2 dv
                   (k (TVar nv) (TVar dv) false))))
  | Multiply ->
      let nv = fresh_var "exn" in
      if one1 && one2 then
        lane86_binop PMul n1 n2 nv
          (k (TVar nv) (mk_value (VInt 1)) true)
      else if one1 then
        (* (n1/1) * (n2/d2): den survives. *)
        lane86_binop PMul n1 n2 nv (k (TVar nv) d2 false)
      else if one2 then
        lane86_binop PMul n1 n2 nv (k (TVar nv) d1 false)
      else
        let dv = fresh_var "exd" in
        lane86_binop PMul n1 n2 nv
          (lane86_binop PMul d1 d2 dv (k (TVar nv) (TVar dv) false))
  | Divide ->
      (* The divisor arrives normalised with den > 0 (see the walker):
         the combination is exact with no division primop. *)
      let nv = fresh_var "exn" and dv = fresh_var "exd" in
      lane86_binop PMul n1 d2 nv
        (lane86_binop PMul d1 n2 dv (k (TVar nv) (TVar dv) false))

(** Lane 86 r29 (ADDENDUM 17(1)): scale-aware comparison of two
    arithmetic sides: both sides lower through the exact intermediate
    ([lane86_exact], which also runs the classic operand checks), an
    exact-zero divisor faults like a classic division by zero, and
    [finish] receives the two aligned comparison terms to emit the
    decision — the cross products ([c1 = n1*d2], [c2 = n2*d1], dens
    positive by construction), or the two numerators directly when both
    denominators are the static 1 (all-integer sides keep the historical
    term byte-for-byte) — the caller mirrors the classic arm's
    primop/negation shapes. *)
let lane86_compare_scaled ctx ~statement left right finish =
  let fault =
    let k0 = fresh_cont "cmpdiv0" in
    let dead = fresh_var "cmpdead" in
    TLetCont (k0, [dead], mk_value VUnit,
      TPrimApp (PDiv, [mk_value (VInt 1); mk_value (VInt 0)], k0))
  in
  lane86_exact ctx ~statement ~zero:fault left (fun n1 d1 one1 ->
      lane86_exact ctx ~statement ~zero:fault right (fun n2 d2 one2 ->
          if one1 && one2 then finish n1 n2
          else
            let c1 = fresh_var "cmpc1" and c2 = fresh_var "cmpc2" in
            lane86_binop PMul n1 d2 c1
              (lane86_binop PMul n2 d1 c2 (finish (TVar c1) (TVar c2)))))

let rec collect_indexed_by_entries acc entries =
  List.fold_left
    (fun acc entry ->
      match entry.node with
      | DataDescription desc ->
          let acc =
            match desc.occurs with
            | Some (_, Some idx) -> idx :: acc
            | _ -> acc
          in
          collect_indexed_by_entries acc desc.subordinates
      | ConditionName _ -> acc)
    acc entries

let collect_data_index_names ctx =
  collect_indexed_by_entries
    (collect_indexed_by_entries []
       (List.concat_map
          (fun (_, _, entries) -> entries)
          ctx.linkage_records))
    ctx.working_storage_entries

(** Lane 44 r5 (F2/N1; F1 c07b), r6 (review R3 B1/B2/B3): a bare identifier in a comparison
    that denotes nothing — no DATA DIVISION item and no flow-local
    binding — is a user error, not a free CPS binder. Refuse it
    located, with the historical [UndefinedCondition] wording (main's
    diagnostic for an undeclared condition name), instead of lowering
    the read to an unbound [TVar] (a [BE-CPS-WF] free-variable crash).
    Bound-but-undeclared names keep their binding: an enclosing
    loop's counter (and its binder-stack siblings), a MATCHING arm
    bind, a program-wide procedure write (implicit MOVE/… locals,
    including writes inside size-error handler bodies (since lane 86
    both the NOT ON and the ON handler lower and bind), a
    whole-program MATCHING arm bind, a SEARCH/SEARCH ALL index
    (explicit VARYING or generated TABLE_IDX), and a V3
    ScriptInfo identity name (preamble-bound; the purpose gate still
    judges misuse) resolve [R_unknown] by design — the fix kernel /
    arm [TLet] / write / preamble binds the raw name — exactly as
    main compiled them. An OCCURS ... INDEXED BY name (lane 44 r8
    G1: [data_index_names]) is a declaration-side binder with the
    same standing — the DATA DIVISION binds it, so the refusal
    exempts it and the read keeps its main lowering. Declared items
    (the lane-44 B4 value-arm repair) pass through untouched. Only
    bare top-level identifier sides are checked; undeclared names
    nested inside larger arithmetic keep today's behavior. The
    refusal only fires where the whole-program binder information
    is available (lane 44 r8 G2:
    [Transform_context.program_binders_available]); a lowering-API
    context with no program keeps main's behavior. *)
let refuse_undeclared_compare_operand ctx loc side =
  (* Lane 44 r8 (G2): without the whole-program binder lists the
     hook cannot tell bound from unbound, so it stays silent and
     the lowering behaves as on main. *)
  if not ctx.program_binders_available then ()
  else
    match side.node with
    | AEOperand (OpIdentifier id)
      when not (is_scriptinfo_name id) -> (
        match resolve_operand_decl ctx (OpIdentifier id) with
        | D_bare R_unknown
          when not
                 (List.exists
                    (fun (b, _) -> same_ident b id)
                    ctx.lane34_binder_stack)
               && not
                    (List.exists
                       (fun b -> same_ident b id)
                       ctx.pattern_binders)
               && not
                    (List.exists
                       (fun b -> same_ident b id)
                       ctx.program_bound_names)
               && not
                    (List.exists
                       (fun b -> same_ident b id)
                       ctx.data_index_names) ->
            Error.raise_located (Some loc)
              (Error.to_string (Error.UndefinedCondition ("<unknown>", id)))
        | _ -> ())
    | _ -> ()

(** Lane 65 r3 (N1): whether [SEARCH ... VARYING v] over [table_name]
    uses a name nothing declares. COBOL rejects an undeclared
    identifier in VARYING position; the legacy literal binding hides
    the mistake and (on an INDEXED BY table, where the scan starts
    from the entry index) changes the value against MAIN. True only
    on an INDEXED BY table — tables without one keep the legacy
    binding byte-for-byte — and only when [v] would otherwise take
    the legacy literal path ([search_varying_reads_as_integer] is
    false) yet denotes no DATA DIVISION item ([find_data_desc] misses
    WORKING-STORAGE and LINKAGE alike, so groups and alphanumeric
    items keep their legacy binding), no flow-local binding sits in
    [local_overrides] (loop counters, accumulators, outer SEARCH
    positions, MAP binders — the [K_table] case reads as a table, not
    an integer, but is still bound), [v] is not a spelled INDEXED BY
    index or ScriptInfo identity name (both preamble- or
    declaration-bound), and [v] is not the table's own first index
    (which steps itself) or its implicit [<table>_IDX] compatibility
    alias. Cardano target only (same gate as CBL-81); Midnight keeps
    the legacy binding. The whole-program binder lists gate the check
    (as in [refuse_undeclared_compare_operand]): a lowering-API
    context with no program keeps MAIN's behavior. *)
let search_varying_is_undeclared ctx table_name v =
  ctx.cbl57_active
  && ctx.program_binders_available
  && (match first_indexed_by_name ctx table_name with
  | None -> false
  | Some first_idx when same_ident v first_idx -> false
  | Some _ ->
      (not (search_varying_reads_as_integer ctx v))
      && find_data_desc ctx v = None
      && (not (List.mem_assoc v ctx.local_overrides))
      && (not (same_ident v (table_name ^ "_IDX")))
      && not (is_scriptinfo_name v))

(** Lane 65 r3 (N1): located CBL-83 refusal for an undeclared
    [SEARCH ... VARYING] name on an INDEXED BY table (see
    [search_varying_is_undeclared]), raised at the VARYING operand
    (write_spans target 0, recorded by the parser). *)
let refuse_undeclared_search_varying ctx table_name v =
  (* CBL-84 backstop (the pre-pass already refused): a VARYING name
     with a UNIQUE denotation spelled case-differently is refused at
     the VARYING operand on every table. The undeclared (CBL-83) rule
     below only sees names nothing declares, and only over an INDEXED
     BY table. Ambiguous names stay with the declaration checks. *)
  check_cbl84_varying ctx ~loc:(write_operand_loc ctx ~target:0) v;
  (* Lane 69 r8, rule 5: record the VARYING reference for the
     post-splice walk. The unrolled SEARCH binds the stepped names
     to integer literals, so the walk cannot see the reference; the
     walk evaluates it against the scope at its anchor instead
     ([check_cbl84_flow_scope]). Only [R_unknown] names are
     recorded — the declaration-side checks above already refused
     (or own) every other denotation. Recorded unconditionally on
     the Cardano target; the walk decides inline, pasted, shared
     (via [build_call]'s call-site copies) and exit-retained
     shapes. *)
  (* Lane 69 r11 (review r10 B2, FIX-B by identity): a VARYING
     occurrence stepping the searched table's own declared INDEXED BY
     index denotes that index declaration — a declaration-bound name,
     never a flow-scope candidate. The occurrence's identity is its
     declaration here (as in [search_varying_is_undeclared]'s own
     exemption and [check_cbl84_varying]'s introduction rule), so no
     flow record is allocated for it. A case-differing flow-local
     binder can no longer collide with it once SET destinations carry
     their installation identity. *)
  (* Lane 69 r11: return the recorded searchref sequence for the
     SEARCH anchor tag ([None] when declaration-bound or
     unrecorded). The legacy dedup hit reuses the existing record's
     sequence. *)
  let recorded =
    if ctx.cbl57_active then
      match resolve_bare_decl ctx v with
      | R_unknown -> (
        match first_indexed_by_name ctx table_name with
        | Some idx when same_ident v idx -> None
        | _ -> (
          match !Utils.current_stmt_loc with
          | Some stmt_loc ->
              Some
                (Utils.cbl84_record_searchref
                   ~occ:(Utils.occ_id_of ctx.occ_identities v)
                   v
                   (write_operand_loc ctx ~target:0)
                   stmt_loc)
          | None -> None))
      | _ -> None
    else None
  in
  if search_varying_is_undeclared ctx table_name v then
    Error.raise
      (Error.StringRule
         ( write_operand_loc ctx ~target:0,
           "CBL-83",
           Printf.sprintf
             "%s is not declared (no DATA DIVISION item, INDEXED BY \
              index, or flow-local binder spells it); SEARCH VARYING \
              needs a declared data item or index name."
             v ));
  recorded

let rec transform_condition ?(position = "IF") ctx cond =
  TLocated (cond.loc, transform_condition_body ~position ctx cond)

and transform_condition_body ~position ctx cond =
  match cond.node with
  | CondCompare (left, op, right)
       when (* "X = TRUE/FALSE" or "TRUE/FALSE = X" with op ∈ {=, ≠}
               short-circuit the integer-PEq dispatch: emit X (or NOT X)
               as a Bool-typed CPS term. The PEq builtin would fail at
               runtime if applied to Bool values because it expects
               Integer; the right semantics is "X iff true". *)
            (match op with Equal | NotEqual -> true | _ -> false)
            && (let try_bool e = match e.node with
                  | AEOperand (OpBool b) -> Some b | _ -> None in
                match try_bool left, try_bool right with
                | Some _, None | None, Some _ -> true
                | _ -> false) ->
      let extract_bool_lit e = match e.node with
        | AEOperand (OpBool b) -> Some b | _ -> None
      in
      let lit, other =
        match extract_bool_lit left, extract_bool_lit right with
        | Some b, None -> b, right
        | None, Some b -> b, left
        | _ ->
            (* M59: unreachable — the `when` guard above proved exactly
               one side is a Bool literal; typed internal error instead
               of [assert false] if the guard logic ever regresses. *)
            Error.raise (Internal_invariant
              "boolean-literal condition rewrite: expected exactly one \
               Bool literal operand")
      in
      (* Equal+TRUE or NotEqual+FALSE → bool expression itself.
         Equal+FALSE or NotEqual+TRUE → negate. *)
      let negate =
        match op, lit with
        | Equal, true | NotEqual, false -> false
        | Equal, false | NotEqual, true -> true
        | _ ->
            (* M59: unreachable — the `when` guard restricted op to
               Equal/NotEqual; typed internal error instead of
               [assert false]. *)
            Error.raise (Internal_invariant
              "boolean-literal condition rewrite: operator/literal shape \
               mismatch after Equal/NotEqual guard")
      in
      (* CBL-66 (user decision 2026-10-27): the short-circuit is only
         sound for a Bool operand — it uses the term directly as the
         branch test (this arm also serves the parser's bare-FUNCTION
         desugar to `fn = TRUE`). Earlier-lane refusals on the operand
         surface inside [check_cbl66_condition_operand] before the kind
         verdict below. *)
      (* Lane 44 r5 (F2/N1): as in the general comparison arm, an
         undeclared bare-identifier side is a located user error. *)
      refuse_undeclared_compare_operand ctx cond.loc other;
      check_cbl66_condition_operand ctx ~position other;
      let bool_term = transform_arith_expr ctx other in
      if not negate then bool_term
      else
        let result = fresh_var "boolneg" in
        TLet (result, bool_term,
          TIf (TVar result,
            mk_value (VBool false),
            mk_value (VBool true)))
  | CondCompare (left, op, right) ->
      (* Lane 44 r5 (F2/N1; F1 c07b): undeclared bare-identifier
         sides are a located user error, not a free CPS binder. *)
      refuse_undeclared_compare_operand ctx cond.loc left;
      refuse_undeclared_compare_operand ctx cond.loc right;
      let x = fresh_var "x" in
      let y = fresh_var "y" in
      let k = fresh_cont "cmp" in
      let cmp_result = fresh_var "cmp_result" in
      (* Lane 34 round 9 (N3): the comparison builtin comes from
         the operands' proven kinds — the same seam the CBL-67 check
         above reads — so a proven kind never lowers through the
         wrong builtin: Bytes -> PEqualsByteString, Data ->
         PEqualsData, Int -> PEq. Any side Unknown (or any other
         proven kind) keeps the historical picture dispatch,
         base-identical. *)
      let li = classify_condition_operand_info ~site:`Compare ctx left
      and ri = classify_condition_operand_info ~site:`Compare ctx right in
      let proven_eq =
        match (li.kind, ri.kind) with
        | KBytes, KBytes -> Some `Bytes
        | KInt, KInt -> Some `Int
        | KData, KData -> Some `Data
        | _ -> None
      in
      let both_data = proven_eq = Some `Data in
      let either_bs =
        match proven_eq with
        | Some `Bytes -> true
        | Some _ -> false
        | None ->
            is_bytestring_expr ctx left || is_bytestring_expr ctx right
      in
      let either_txoutref =
        is_txoutref_data_expr ctx left || is_txoutref_data_expr ctx right
      in
      if either_txoutref then
        (match op with
         | Equal | NotEqual -> ()
         | LessThan | NotLessThan | GreaterThan | NotGreaterThan ->
             Error.raise (UnsupportedPattern
               "CURRENT-SPENDING-UTXO and UTXO-REFERENCE operands only \
                support equality comparisons in procedure conditions"));
      (* CBL-67 (user decision 2026-10-27): refuse an
         alphanumeric-with-numeric comparison before the type dispatch
         below (which would otherwise emit an ill-typed builtin). *)
      check_cbl67_comparison ctx ~op left right;
      (* CBL-88 (ADDENDUM 12(8) + 12(1)): a fixed-width ledger slot
         against compile-time-known bytes of a different width can
         never match. Records during lowering; the final phase raises
         the smallest source-order refusal. *)
      check_cbl88_comparison ctx ~op left right;
      let left_is_data = is_linkage_field_expr ctx left in
      let right_is_data = is_linkage_field_expr ctx right in
      let wrap_operands body_fn =
        if either_txoutref then
          body_fn x y
        else if both_data then
          (* N3: both sides are proven Data terms already — no
             unwrap. A linkage-shaped operand never proves Data
             (LINKAGE USAGE DATA stays Unknown), and array elements
             never prove Data either, so no unwrap is skipped. *)
          body_fn x y
        else if either_bs then
          (* Symmetric to the integer path: PUnBData a LINKAGE
             Data operand so PEqualsByteString sees a native
             ByteString (#135). *)
          maybe_unwrap_bs left_is_data x (fun x_ref ->
            maybe_unwrap_bs right_is_data y (fun y_ref ->
              body_fn x_ref y_ref))
        else
          maybe_unwrap_int left_is_data x (fun x_ref ->
            maybe_unwrap_int right_is_data y (fun y_ref ->
              body_fn x_ref y_ref))
      in
      let eq_op =
        if either_txoutref || both_data then PEqualsData
        else if either_bs then PEqualsByteString
        else PEq
      in
      let lt_op = if either_bs then PLessThanByteString else PLt in
      (* Bind [k] as the identity continuation so the resulting CPS
         term is closed under the "every cont reference is bound"
         rule. Identical idiom to [transform_arith_expr] above. The
         identity Lambda inlines away at O1+ via UPLC beta_reduce. *)
      (* The arm keeps its original inline shape, so fresh-variable
         numbering is unchanged. The lane-38 extension check runs after
         the whole arm term is built — hence after both side lowerings
         (CBL-74 in a FUNCTION argument, purpose gates, the txoutref
         ordering gate above: all fire first) — and allocates nothing
         itself. *)
      (* Lane 86 r29 (ADDENDUM 17(1)): when either side carries a
         fraction scale (V-pictured field or decimal literal), the
         raw-integer comparison would compare unaligned magnitudes, so
         both sides lower through the exact intermediate and the
         decision compares cross products. Byte/data/linkage sides
         stay on the historical path, as do scale-free sides. *)
      let scaled =
        (not either_txoutref) && (not both_data) && (not either_bs)
        && (lane86_expr_max_scale ctx left > 0
           || lane86_expr_max_scale ctx right > 0)
      in
      let cmp_term =
        TLetCont (k, [cmp_result], TVar cmp_result,
        (if not scaled then
          TLet (x, transform_arith_expr ctx left,
          TLet (y, transform_arith_expr ctx right,
            wrap_operands (fun x_ref y_ref ->
              let xv = TVar x_ref and yv = TVar y_ref in
              match op with
              | Equal -> TPrimApp (eq_op, [xv; yv], k)
              | NotEqual ->
                  let eq_result = fresh_var "eq_result" in
                  TLet (eq_result, TPrimApp (eq_op, [xv; yv], k),
                    TIf (TVar eq_result, mk_value (VBool false),
                      mk_value (VBool true)))
              | LessThan -> TPrimApp (lt_op, [xv; yv], k)
              | NotLessThan ->
                  let lt_result = fresh_var "lt_result" in
                  TLet (lt_result, TPrimApp (lt_op, [xv; yv], k),
                    TIf (TVar lt_result, mk_value (VBool false),
                      mk_value (VBool true)))
              | GreaterThan ->
                  TPrimApp (lt_op, [yv; xv], k)
              | NotGreaterThan ->
                  let gt_result = fresh_var "gt_result" in
                  TLet (gt_result, TPrimApp (lt_op, [yv; xv], k),
                    TIf (TVar gt_result, mk_value (VBool false),
                      mk_value (VBool true))))))
        else
          TLetCont (k, [cmp_result], TVar cmp_result,
          (* GreaterThan/NotGreaterThan swap the sides so the single
             PLt decision keeps the historical operand order. *)
          let (l, r) =
            match op with
            | GreaterThan | NotGreaterThan -> (right, left)
            | _ -> (left, right)
          in
          let negate =
            match op with
            | NotEqual | NotLessThan | NotGreaterThan -> true
            | _ -> false
          in
          let prim =
            match op with
            | Equal | NotEqual -> PEq
            | _ -> PLt
          in
          lane86_compare_scaled ctx ~statement:"IF" l r (fun c1v c2v ->
            if not negate then TPrimApp (prim, [c1v; c2v], k)
            else
              let ne_result = fresh_var "cmpneg_result" in
              TLet (ne_result, TPrimApp (prim, [c1v; c2v], k),
                TIf (TVar ne_result, mk_value (VBool false),
                  mk_value (VBool true))))))) in
      check_cbl67_bool_utxo ctx left right;
      cmp_term
  | CondIdentifier (cond_name, var_name) ->
      (* CBL-33 boundary (a): the locked surface's `IF <datum> IS [NOT]
         OMITTED` (the QR route landing spells it
         [CondIdentifier ("OMITTED", <field>)]). When the condition
         name is that omission spelling and the TARGET VARIABLE itself
         declares no 88-level condition named OMITTED, lower the
         optional-datum presence probe. Otherwise fall through to the
         historical condition-name lowering, moved verbatim to
         [transform_condition_identifier] at the end of this recursion
         chain. The check is per-variable because `X IS <cond-name>`
         reads X's own 88 in COBOL: one variable's OMITTED condition
         must not capture another datum's omission test. Additive-only:
         a program that declared OMITTED keeps its meaning, and every
         shape the probe refuses was refused with [UndefinedCondition]
         before this lane. *)
      let var_declares_omitted =
        match List.assoc_opt var_name ctx.condition_values with
        | Some conds ->
            List.exists (fun (c, _value) -> same_ident c "OMITTED") conds
        | None -> false
      in
      if var_name <> "" && same_ident cond_name "OMITTED"
         && not var_declares_omitted
      then transform_omitted_probe ctx var_name
      else transform_condition_identifier ctx ~loc:cond.loc cond_name var_name
  | CondContains (list_id, item_id) ->
      (* #159 — walk list_id via with_iter_list so FIELD-INDEX'd
         OCCURS in LINKAGE navigates into the right V3 txInfo
         position and UnListData's. Item is lifted to Data via
         lift_operand_to_data — LINKAGE access chains already are
         Data, WS bytestrings get BData-wrapped, WS integers get
         IData-wrapped. Comparison uses PEqualsData which is
         type-agnostic across the Data taxonomy, so the walker
         works equally for List of B (bytestrings, e.g. signatories)
         and List of I (integers, e.g. WS OCCURS arrays). *)
      let item_term = lift_operand_to_data ctx (OpIdentifier item_id) in
      cond_contains_walker ctx list_id item_term
  | CondContainsOp (list_id, item_op) ->
      (* #159 — same shape as CondContains. item_op can be an
         OpArrayAccess (e.g. SIGNER-PKH(idx)) which yields Data
         directly; lift_operand_to_data is a no-op for already-
         Data operands and wraps the rest. *)
      let item_term = lift_operand_to_data ctx item_op in
      cond_contains_walker ctx list_id item_term
  | CondIn (item_op, arr_id) ->
      (* DEF-B-06: this emitted PListContains with the args as
         [list; elem] while the codegen's walker takes [elem; list],
         and fed the raw operand without a Data lift even though
         generate_list_contains compares with EqualsData — so the test
         never matched and could fault. Match the CondContains path:
         lift the item and reuse the shared walker (which also gets
         FIELD-INDEX'd OCCURS navigation via with_iter_list for free). *)
      let item_term = lift_operand_to_data ctx item_op in
      cond_contains_walker ctx arr_id item_term
  | CondNot cond ->
      let inner = transform_condition ~position ctx cond in
      let result = fresh_var "not_result" in
      TLet (result, inner,
        TIf (TVar result, mk_value (VBool false), mk_value (VBool true)))
  | CondAnd (c1, c2) ->
      let left = transform_condition ~position ctx c1 in
      let right = transform_condition ~position ctx c2 in
      let left_result = fresh_var "and_left" in
      TLet (left_result, left,
        TIf (TVar left_result, right, mk_value (VBool false)))
  | CondOr (c1, c2) ->
      let left = transform_condition ~position ctx c1 in
      let right = transform_condition ~position ctx c2 in
      let left_result = fresh_var "or_left" in
      TLet (left_result, left,
        TIf (TVar left_result, mk_value (VBool true), right))
  | CondTrue -> mk_value (VBool true)
  | CondFalse -> mk_value (VBool false)
  (* L6: the parser's qualified-condition paths desugar to CondIdentifier
     before CPS, so this arm is believed unreachable; it is retained
     because the condition TYPE admits the constructor and the match
     must stay exhaustive. *)
  | CondQualified (cond_name, field, record) ->
      let field_term =
        TSelect (fst (transform_identifier ctx record), field)
      in
      TApp (mk_value (VBuiltin "hasCondition"),
        [field_term; mk_value (VString cond_name)])

(** Find the WORKING-STORAGE parent chain owning the 88 condition
    [cond_name] (exact, case-sensitive, like the lowering's own scan):
    the DataDescription whose subordinates include that 88. Pre-order
    first hit; for a unique 88 (the only case reaching here, since an
    ambiguous 88 refuses above) it is the 88's OWN parent by identity,
    never a bare-name lookup (C2). [None] when no WS parent contains it
    (LINKAGE/undeclared — the caller falls back). *)
and find_ws_88_parent_chain ctx cond_name =
      let rec scan ancestors_descs entries =
        List.find_map
          (fun entry ->
            match entry.node with
            | DataDescription desc ->
                let here =
                  List.exists
                    (fun sub ->
                      match sub.node with
                      | ConditionName cn -> cn.cn_name = cond_name
                      | DataDescription _ -> false)
                    desc.subordinates
                in
                if here then Some (ancestors_descs @ [ desc ])
                else scan (ancestors_descs @ [ desc ]) desc.subordinates
            | ConditionName _ -> None)
          entries
      in
      scan [] ctx.working_storage_entries

(** H3: the check info for the 88's OWN WS parent chain — the
    declaration the C2 read ([checked_term_own_parent]) uses —
    mirroring [operand_runtime_kind]'s [D_ws_qual] arm
    (proof-sensitive storage kind, same key the read looks up) with
    the chain's own picture. A bare-name lookup would classify
    another declaration's parent (last-match wins a bare read: [IF
    READY] over G.N PIC 9 with an H.N PIC X twin misfires CBL-67
    citing H.N). *)
and own_parent_check_info ctx (chain : data_description list) =
  let kind =
    if
      match ws_chain_last chain with
      | Some last ->
          is_cbl62_exempt ctx last.name
          && List.length chain > 1
          && lane37_exempt_chain_anywhere chain
      | None -> false
    then `Unknown
    else
      match nearest_occurs_desc chain with
      | Some _ -> (
          match lane37_table_storage_kind ctx chain with
          | Some k -> k
          | None -> `Unknown)
      | None -> (
          match ws_chain_last chain with
          | Some last -> lane37_kind_of_ws_desc ctx None last
          | None -> `Unknown)
  in
  let check_kind =
    match kind with
    | `Int -> KInt
    | `Bytes -> KBytes
    | `Bool -> KBool
    | `List -> KList
    | `Utxo -> KUtxo
    | `Unknown -> KUnknown
  in
  let pic =
    match ws_chain_last chain with
    | Some last -> last.picture
    | None -> None
  in
  { kind = check_kind; pic }

(** H3: the 88's OWN WS parent chain for the condition-name checks
    below — [Some] exactly when the C2 read
    ([checked_term_own_parent]) binds the top qualified storage
    binding (a multiply-declared parent observed through its own
    storage). [None] everywhere the historical bare-name lookup
    stays: singly-declared parents (byte-identical), the
    pattern-shadow and override-holding arms (the read observes the
    binder/holding, exactly what the bare lookup classifies), the
    top-level-parent fallback (the read falls back to the bare
    read), and LINKAGE/undeclared parents. *)
and own_parent_storage_chain ctx cond_name =
  match find_ws_88_parent_chain ctx cond_name with
  | None -> None
  | Some chain -> (
      match (chain, List.rev chain) with
      | _top :: _, last :: _ ->
          let parent_spelling = last.name in
          if cbl77_single_data_declaration ctx parent_spelling then None
          else if pattern_reads_scalar_shadow ctx parent_spelling then None
          else
            (match override_holding_of ctx parent_spelling with
            | H_ws_item holding
              when List.length holding = List.length chain
                   && List.for_all2
                        (fun
                          (a : data_description)
                          (b : data_description)
                        -> same_ident a.name b.name)
                        holding chain ->
                None
            | _ ->
                if List.length chain = 1 then None else Some chain)
      | _ -> None)

and set_condition_write_name ctx id =
  (* G3.3: the TLet name a [SetCondition id] write targets — the name
     the loop accumulator must thread (not the bare parent name): a
     singly-declared parent writes its historical merge-key (bare)
     binding; a multiply-declared parent writes its qualified top
     binding. This mirrors [transform_set_stmt]'s write rule exactly,
     so a SET inside PERFORM and a direct SET land in the same
     storage. *)
  let var_name =
    match
      List.find_opt
        (fun (_, conds) -> List.mem_assoc id conds)
        ctx.condition_values
    with
    | Some (v, _) -> v
    | None -> id
  in
  match find_ws_88_parent_chain ctx id with
  | None -> var_name
  | Some chain -> (
      match (chain, List.rev chain) with
      | top :: _, last :: _ ->
          if cbl77_single_data_declaration ctx last.name then var_name
          else Transform_perf.qualified_field_name top.name last.name
      | _ -> var_name)

(** H3: the CBL-62 kind of the 88's OWN WS parent chain (by identity)
    — the twin of [binding_kind_of]'s [R_ws] arm for an explicitly
    supplied chain, so [Transform]'s [SetCondition] write check
    refuses from the declaration the write targets, never a
    bare-name lookup that would classify another declaration's
    parent. *)
and set_condition_parent_kind ctx (chain : data_description list) =
  match List.rev chain with
  | last :: _ ->
      let kind =
        if is_pattern_bound ctx last.name then K_element
        else kind_of_mark (classify_chain chain)
      in
      filter_cbl62_kind ctx last.name kind
  | [] -> K_unknown

(** Historical 88-level condition-name lowering for [CondIdentifier],
    moved verbatim out of the [CondIdentifier] arm when the
    IS [NOT] OMITTED presence probe (CBL-33 boundary (a)) took over
    the [cond_name = "OMITTED"] spelling with a non-empty target. *)
and transform_condition_identifier ctx ?loc cond_name var_name =
      (* CBL-77 (decision A4): an ambiguous 88 name is refused here —
         before the parent read and the CBL-62/CBL-67 checks below.
         Generated parent reads below never trigger CBL-77 (C2). *)
      check_cbl77_cond ctx ?loc cond_name var_name;
      (* CBL-62: an 88-level condition name defined under a table field
         reads one element of that field without a subscript — decided
         from the kind the term call returns. *)
      let checked_term var =
        let term, kind = transform_identifier ctx var in
        refuse_returned_kind ctx ?loc var kind;
        term
      in
      (* C2: read the 88's OWN WS parent by identity (its top binding),
         never a bare-name lookup that would trigger CBL-77 for homonym
         parents or read the last one. Pattern-bound and override-held
         parents still observe their shadow/accumulator (A2 + loop
         contract), via a skipped bare read. *)
      (* D1 (lane 39 round 4): the pre-round-3 88 parent read — the
         historical WS-first merge lookup — kept verbatim for
         LINKAGE/undeclared parents and, below, for singly-declared
         WS parents (whose term must equal the pre-round-3 term). *)
      let base2_parent_read () =
        try
          let var, _ =
            List.find
              (fun (_v, conds) ->
                List.exists (fun (c, _) -> c = cond_name) conds)
              ctx.condition_values
          in
          checked_term var
        with Not_found ->
          Error.raise (UndefinedCondition ("<unknown>", cond_name))
      in
      let checked_term_own_parent () =
        match find_ws_88_parent_chain ctx cond_name with
        | None ->
            (* No WS parent contains it (LINKAGE/undeclared): keep the
               historical merge lookup (LINKAGE 88s and undeclared keep
               their diagnostics; LINKAGE homonym parents are a gap —
               the bare read keeps its CBL-77, never silently wrong). *)
            base2_parent_read ()
        | Some chain -> (
            match (List.hd chain, List.rev chain) with
            | top, last :: _ -> (
                let parent_spelling = last.name in
                if cbl77_single_data_declaration ctx parent_spelling then
                  (* D1: singly-declared parent — the round-3 identity
                     read applies only where the parent name is declared
                     more than once. *)
                  base2_parent_read ()
                else if pattern_reads_scalar_shadow ctx parent_spelling then
                  let term, kind =
                    transform_identifier ~skip_cbl77:true ctx parent_spelling
                  in
                  refuse_returned_kind ctx ?loc parent_spelling kind;
                  term
                else
                  match override_holding_of ctx parent_spelling with
                  | H_ws_item holding
                    when List.length holding = List.length chain
                         && List.for_all2
                              (fun (a : data_description) (b : data_description) ->
                                same_ident a.name b.name)
                              holding chain ->
                      let term, kind =
                        transform_identifier ~skip_cbl77:true ctx
                          parent_spelling
                      in
                      refuse_returned_kind ctx ?loc parent_spelling kind;
                      term
                  | _ ->
                      if List.length chain = 1 then
                        (* Top-level parent: no <top>_q_ binding is
                           emitted for 01 items, so the identity read
                           above would reference a free variable.
                           Fall back to the pre-C2 bare path (check +
                           bare read): unique names read the only
                           binding. *)
                        checked_term parent_spelling
                      else
                        let term =
                          mk_var
                            (Transform_perf.qualified_field_name top.name
                               last.name)
                        in
                        let kind =
                          if is_cbl62_exempt ctx parent_spelling then
                            K_unknown
                          else kind_of_mark (classify_chain chain)
                        in
                        refuse_returned_kind ctx ?loc parent_spelling kind;
                        term)
            | _ -> base2_parent_read ())
      in
      let resolved_var_term =
        if var_name = "" then checked_term_own_parent ()
        else checked_term var_name
      in
      let var_for_conditions =
        if var_name = "" then
          (try
             let var, _ = List.find (fun (_v, conds) ->
               List.exists (fun (c, _) -> c = cond_name) conds
             ) ctx.condition_values in
             var
           with Not_found ->
             Error.raise (UndefinedCondition ("<unknown>", cond_name)))
        else
          var_name
      in
      (try
         let conditions = List.assoc var_for_conditions ctx.condition_values in
         let cond_value = List.assoc cond_name conditions in
         let value_term =
           try mk_value (VInt (int_of_string cond_value))
           with Failure _ ->
             (* 88-level VALUE "STR" is compared against a PIC X
                bytestring field; emit the literal as VByteString
                so PEqualsByteString sees matching constant types.
                Previously emitted as VString → "con string …" →
                runtime "Expected bytestring" when paired with a
                bytestring field. *)
             mk_value (VByteString (Bytes.of_string cond_value))
         in
         (* If the underlying CABOL variable is a LINKAGE field (or
            sub-field), [resolved_var_term] carries a Data-typed
            value — PEq would then crash at runtime with "Type
            mismatch: Expected integer constant". Wrap with PUnIData
            for integer conditions, PUnBData for bytestring
            conditions. The wrap is a no-op for WS variables. *)
         (* H3: the 88's OWN WS parent chain (by identity — the same
            declaration the C2 read above uses) for a bare
            condition-name reference. Every check and dispatch below
            on the condition name uses this declaration — never a
            bare-name lookup that would classify another
            declaration's parent. [None] keeps the historical
            merge-key lookup byte-identically (singly-declared,
            LINKAGE and undeclared parents; qualified references
            name their variable explicitly). *)
         let own_chain =
           if var_name = "" then own_parent_storage_chain ctx cond_name
           else None
         in
         let var_is_linkage =
           match own_chain with
           | Some _ -> false
           | None ->
               Field_resolver.find_field_hierarchical
                 ctx.linkage_records ctx.linkage_param_names
                 var_for_conditions
               <> None
               && not (is_value_override ctx var_for_conditions)
         in
         (* H3: classify the 88's own parent (above) — a bare
            [OpIdentifier] lookup would classify the last-match twin
            instead ([IF READY] over G.N PIC 9 with an H.N PIC X twin
            misfires CBL-67 citing H.N). *)
         let parent_spelling, parent_info =
           match own_chain with
           | Some chain -> (
               match List.rev chain with
               | last :: _ -> (last.name, own_parent_check_info ctx chain)
               | [] ->
                   ( var_for_conditions,
                     operand_check_info ctx
                       (OpIdentifier var_for_conditions) ))
           | None ->
               ( var_for_conditions,
                 operand_check_info ctx (OpIdentifier var_for_conditions) )
         in
         (* The comparison kind routes through the one seam
            ([operand_check_kind]): the 88 VALUE's lowered constant
            classifies exactly like the same literal in operand
            position (integer VALUE → [KInt] → [PEq], string VALUE →
            [KBytes] → [PEqualsByteString]), so this decision and the
            CBL-66/67 decisions share one classifier (CBL-68 is
            kind-independent since round 5). *)
         let value_kind =
           match value_term with
           | TValue (VInt _) -> operand_check_kind ctx (OpInteger 0)
           | TValue (VByteString _) | TValue (VString _) ->
               operand_check_kind ctx (OpLiteral "")
           | _ -> KUnknown
         in
         (* Lane 86 r33 (ADDENDUM 17(1)): the parent's fraction-digit
            scale. An 88 VALUE integer compares against the parent's
            COBOL value, so at a V-scaled parent the literal scales up
            by 10^slots at run time (a P-scaled parent stores its
            COBOL value raw, so slots — fraction digits only — is the
            whole factor). Scale-free parents keep the historical
            constant byte-for-byte. *)
         let parent_slots =
           match parent_info.pic with
           | None -> 0
           | Some pic -> (
               match Transform_perf.pic_decimal_slots pic with
               | None -> 0
               | Some (s, _) -> s)
         in
         (* M1 (lane 36 R7): the condition name is an implicit
            comparison of its parent with this VALUE — refuse a proven
            kind mismatch with CBL-67 at the condition-name
            reference. Runs after the parent's own CBL-62 refusal
            above ([resolved_var_term]), keeping the precedence. *)
         let at =
           match loc with
           | Some l -> l
           | None -> (
               match !Utils.current_stmt_loc with
               | Some l -> l
               | None -> dummy_loc)
         in
         check_cbl67_condition_name ctx ~loc:at parent_spelling parent_info
           cond_name cond_value value_kind;
         let value_is_bytestring = value_kind = KBytes in
         let k = fresh_cont "cond_check" in
         let cc_result = fresh_var "cond_check_result" in
         let primop = if value_is_bytestring then PEqualsByteString else PEq in
         let unwrap = if value_is_bytestring then PUnBData else PUnIData in
         (* Lane 86 r33 (ADDENDUM 17(1)): at a V-scaled parent the
            integer VALUE scales up by 10^slots at run time (see
            [parent_slots] above); the scaled comparison binds two
            fresh variables, so it runs only on that path.
            Bytestring values and scale-free parents keep the
            historical comparison byte-for-byte. *)
         let body unwrapped_term =
           match value_term with
           | TValue (VInt n) when (not value_is_bytestring) && parent_slots > 0 ->
               let d = fresh_var "cc_scale" in
               let scaled = fresh_var "cc_scaled" in
               lane86_bind_pow10 parent_slots d
                 (lane86_binop PMul (mk_value (VInt n)) (TVar d) scaled
                    (TLetCont (k, [cc_result], TVar cc_result,
                       TPrimApp (primop, [unwrapped_term; TVar scaled], k))))
           | _ ->
               TLetCont (k, [cc_result], TVar cc_result,
                 TPrimApp (primop, [unwrapped_term; value_term], k))
         in
         if var_is_linkage then
           let holder = fresh_var "cc_var" in
           let unwrapped = fresh_var "cc_unwrapped" in
           TLet (holder, resolved_var_term,
             bind_primop unwrap [TVar holder] unwrapped
               (body (TVar unwrapped)))
         else
           body resolved_var_term
       with Not_found ->
         Error.raise (UndefinedCondition (var_for_conditions, cond_name)))

(** CBL-33 boundary (a) — lowering for `IF <datum> IS [NOT] OMITTED`,
    the locked surface's optional-datum presence test (the QR route
    landing spells it [CondIdentifier ("OMITTED", <field>)] because
    the condition ADT has no omission constructor).

    Encoding: the locked fixture documents an OPTIONAL datum field as
    the Plutus Maybe — [Just <payload>] is [Constr 0 [<payload>]],
    [Nothing] is [Constr 1 []]; [src/kernel/sc_fixture.ml] encodes the
    same convention for Spending's Maybe Datum. The probe reads the
    wrapper's Constr tag with the data-constr-tag machinery:
    [UnConstrData -> FstPair -> PEq 1]. [FstPair] of [unConstrData]
    yields the tag as a raw Integer (per the note at transform.ml's
    reference-input inline-datum check), so no [PUnIData] unwrap is
    needed. `IS OMITTED` is true on tag 1 (Nothing); the parser's
    `IS NOT OMITTED` reaches this term through the existing [CondNot]
    lowering, i.e. true on tag 0 (Just).

    Fail-closed on malformed shapes, located at the enclosing
    statement:
    - a name resolving to no LINKAGE field raises UndefinedCondition —
      the pre-lowering refusal class, unchanged;
    - the linkage record itself is refused (a script argument is
      always present);
    - the TX-INFO and REDEEMER roots are refused too: they are
      always-present script arguments whose shape no preamble pins to
      the Maybe convention, so a wrapper-tag read would answer an
      arbitrary datum's own tag (a Constr-1 redeemer would read as
      "omitted"; an integer redeemer would error in unConstrData);
    - the purpose-payload root answers the preamble's omitted-flag
      when the declared child is OPTIONAL (M4: Nothing reaches the
      body with the flag set; Just binds the inner payload with the
      flag clear, whatever its own Constr tag); a non-optional
      payload keeps the constant NOT-omitted, since the preamble
      requires the Maybe Just and binds the unwrapped payload to
      that root before any body statement runs, so reaching the
      body proves presence;
    - a leaf that is not a plain USAGE DATA field — wrong usage,
      OCCURS list, MAP-OF map — is refused, naming the declaration.

    A declared 88-level condition named OMITTED never reaches this
    function (the arm dispatches it to
    [transform_condition_identifier] first), so no existing program
    changes meaning. *)
and transform_omitted_probe ctx var_name =
  let refuse msg = Error.raise_located !Utils.current_stmt_loc msg in
  let undefined () = Error.raise (UndefinedCondition (var_name, "OMITTED")) in
  (* The presence probe itself: [UnConstrData -> FstPair -> PEq 1].
     The tag comes out as a raw Integer (FstPair of unConstrData per
     Plutus's typing), so the comparison is PEq with no PUnIData. *)
  let probe data_term =
    let holder = fresh_var "omit_val" in
    let pair = fresh_var "omit_pair" in
    let tag = fresh_var "omit_tag" in
    let omitted = fresh_var "omit_flag" in
    let k = fresh_cont "omit" in
    TLet (holder, data_term,
      bind_primop PUnConstrData [TVar holder] pair (
        bind_primop PFstPair [TVar pair] tag (
          TLetCont (k, [omitted], TVar omitted,
            TPrimApp (PEq, [TVar tag; mk_value (VInt 1)], k)))))
  in
  match
    Field_resolver.find_field_hierarchical ctx.linkage_records
      ctx.linkage_param_names var_name
  with
  | None -> undefined ()
  | Some { field_path = []; param_name; _ } ->
      (* Root-depth resolution: [Linkage_role.explode_field_roots]
         exposes the role groups (TxInfo, Redeemer, and the purpose
         payload) as root-depth names, but the three roots do not
         share one runtime shape, so the probe dispatches per role.

         TX-INFO and REDEEMER are always-present script arguments
         whose shape no preamble pins to the Maybe convention — the
         S-02A preamble binds them raw. A wrapper-tag read there would
         answer an arbitrary datum's own tag (a Constr-1 redeemer
         would read as "omitted"; an integer redeemer would error in
         unConstrData): refuse, located at the IF.

         The purpose payload (the SPENDING datum root) IS
         preamble-enforced present: the S-02A preamble validates the
         Maybe Just tag ("S-02A: Spending datum is not Just") and
         binds field 0 of the Just — the unwrapped payload — to this
         root before any body statement runs (generate_v3_preamble).
         Reaching the body therefore proves the payload present, so
         the omission question is settled before it is asked: answer
         the constant NOT-omitted. (Non-Spending purposes validate
         their payload the same way before the body and bind this
         root's name to no var at all — the constant answer keeps
         those programs compiling and truthful too.) *)
      let pieces = ctx.linkage_pieces in
      let is_root n =
        match n with Some p -> same_ident p param_name | None -> false
      in
      if is_root pieces.txinfo then
        refuse
          (Printf.sprintf
             "IS [NOT] OMITTED tests the optional presence of a datum \
              field; '%s' is the script context's tx-info argument, \
              which is always present and carries no optional wrapper"
             var_name)
      else if is_root pieces.redeemer then
        refuse
          (Printf.sprintf
             "IS [NOT] OMITTED tests the optional presence of a datum \
              field; '%s' is the script context's redeemer argument, \
              which is always present and carries no optional wrapper"
             var_name)
      else if is_root pieces.datum then
        (* M4: an OPTIONAL payload child is a real Maybe — the
           preamble walker binds the child's omitted-flag, and the
           probe reads it (Nothing reaches the body with the flag
           set). A non-optional payload is preamble-enforced present
           exactly as before: the constant NOT-omitted, with the
           parser's NOT spelling negating it at the CondNot arm. *)
        let descs =
          Cabol_common.Linkage_role.si_child_descs ctx.linkage_records
            ctx.linkage_pieces
        in
        let is_optional =
          match
            List.find_opt
              (fun (d : Cabol_common.Ast.data_description) ->
                same_ident d.name var_name)
              descs
          with
          | Some d -> d.optional_item
          | None -> false
        in
        (* Lane 95 (user decision 2026-11-13): the constant answer is
           only truthful while the preamble guarantees presence. A
           datum-ignoring spending program now reaches the body on
           Nothing, where the constant would lie — so asking about
           the datum root's presence counts as reading the datum, and
           the spending preamble keeps such a program on the
           Just-requiring path (fail-closed). The lowered term is
           unchanged (the cell is observed, never emitted). *)
        let const_not_omitted () =
          ctx.datum_presence_probed := true;
          mk_value (VBool false)
        in
        if not is_optional then const_not_omitted ()
        else
          (* Flags allocate exactly for tagged records, and the
             walker (or the ANY tail above it) binds every allocated
             flag — so a miss means untagged, where the legacy
             preamble requires presence: the M3 constant answer. *)
          match
            List.assoc_opt
              (String.uppercase_ascii var_name)
              ctx.omitted_flags
          with
          | Some flag -> TVar flag
          | None -> const_not_omitted ()
      else
        refuse
          (Printf.sprintf
             "IS [NOT] OMITTED tests the optional presence of a datum \
              field; '%s' is the script-argument record %s itself and \
              is always present" var_name param_name)
  | Some _ ->
      (match find_datum_description ctx.linkage_records var_name with
       | None -> undefined ()
       | Some d ->
           if d.occurs <> None then
             refuse
               (Printf.sprintf
                  "IS [NOT] OMITTED requires a plain optional datum \
                   field; '%s' is declared OCCURS (a list, not an \
                   optional datum)" var_name)
           else if d.map_of <> None then
             refuse
               (Printf.sprintf
                  "IS [NOT] OMITTED requires a plain optional datum \
                   field; '%s' is declared MAP-OF (a map, not an \
                   optional datum)" var_name)
           else if d.usage <> Some Data then
             refuse
               (Printf.sprintf
                  "IS [NOT] OMITTED requires a USAGE DATA (optional \
                   datum) field; '%s' declares a different usage" var_name)
           else
             probe (fst (transform_identifier ctx var_name)))
