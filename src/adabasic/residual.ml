(** AdaBasic residual — bounded list-walk sum under BE-009.

    W6 (ABAS-3/4 toward full DoD): the host-fold FOR in [Basic_ir] folds the
    sum at compile time, so the emitted UPLC carries no list arithmetic — it
    is not observational evidence that the on-chain program walks a list.
    This module builds the residual path: a fixed [List Data] of [IData]
    integers in CPS (mkNilData / iData / mkCons), then an unrolled walk
    (headList / tailList / unIData) that folds with [PAdd] and thresholds
    with [PLte]. The sum reductions happen at UPLC runtime, so BE-009
    [Eval_reference] must actually evaluate the list builtins to decide
    accept (halt unit) vs reject (error term).

    Design (mirrors the PasCard [to_list_walk_sum_cps] pattern — reimplemented
    here, NOT imported; PasCard is a sibling package outside this lane's ACL):

    - Bound [max_n = 8]: BE-009 residual fragment + codegen forbid a free
      recursive [letcont], so the walk is an unrolled left-nested chain of
      depth N (one set of fresh continuation/value names per step). The OCaml
      [let rec walk] is pure term generation — the emitted CPS is a flat
      chain, never self-referential.
    - Accept: sum ≥ threshold → [THalt unit]; Reject: sum < threshold →
      [TError reject_message]. This is the same Accept/Reject contract as
      [Basic_ir.to_cps], but decided at UPLC runtime rather than host-folded.
    - No host folding of the sum: each integer is a [TValue (VInt n)] literal
      wrapped in [PIData] at build time, and unwrapped with [PUnIData] at
      walk time, so the compiler cannot constant-fold the addition. *)

open Cabol_backend
open Cabol_cps

(** Maximum number of list elements the residual walk will unroll.

    Bounded for two reasons: (1) BE-009 codegen forbids a free recursive
    [letcont], so the walk is a fixed-depth chain; (2) keeping the unroll
    short bounds generated UPLC size. Matches the PasCard reference bound. *)
let max_n = 8

type t = {
  name : string;
  items : int list;
}
(** Bounded integer list fixture for the residual sum walk. [name] stamps
    the compiled contract; [items] length must be ≤ [max_n] (else
    [compile_bounded_sum_residual] raises [Invalid_argument]). *)

(** Build a [t] with a length check. [Ok] when [items] is within [max_n];
    [Error] with a stable [ABAS-BOUND]-style message otherwise. *)
let make ~name (items : int list) : (t, string) result =
  let n = List.length items in
  if n > max_n then
    Error
      (Printf.sprintf "AdaBasic Residual: N=%d exceeds bound %d" n max_n)
  else Ok { name; items }

let span_for (name : string) : Cps_builder.span =
  Cps_builder.synthetic_span ~filename:("adabasic-residual:" ^ name) ()

(** Stable default reject message — stable [ABAS-RESIDUAL:] prefix so tests and
    explain tooling can match the reject path. Shared by
    [compile_bounded_sum_residual], [compile_outcome] and [evaluate] so an IR
    [Residual_sum] node can carry its own message or fall back to this. *)
let default_reject_message = "ABAS-RESIDUAL: sum below threshold"

(** Build the residual list-walk-sum CPS program.

    Compiles under [No_fields] with [params = ["ctx"]] so it threads through
    [Compile.compile_from_cps] exactly like a host-folded AdaBasic program;
    the difference is that the decision term is residual (list builtins),
    not a pre-folded boolean. [threshold] is the integer the summed [items]
    must reach to accept (sum ≥ threshold). [reject_message] defaults to a
    stable [ABAS-RESIDUAL:] prefix so tests/explain can match it. *)
let compile_bounded_sum_residual ?(reject_message = default_reject_message)
    ~(threshold : int) (c : t) : Cps_ast.program =
  let sp = span_for c.name in
  let items = c.items in
  let n = List.length items in
  if n > max_n then
    invalid_arg
      (Printf.sprintf
         "AdaBasic Residual.compile_bounded_sum_residual: N=%d exceeds bound %d"
         n max_n);
  (* Threshold check: PLte(threshold, acc) → if ok then halt unit else error.
     [ok] is true when threshold ≤ acc, i.e. sum ≥ threshold (accept). *)
  let thr_check (acc_var : string) : Cps_ast.term =
    let k_lte = "k_lte" in
    Cps_builder.letcont sp k_lte [ "ok" ]
      (Cps_builder.if_ sp (Cps_builder.var sp "ok")
         (Cps_builder.halt sp (Cps_builder.unit sp))
         (Cps_builder.error sp reject_message))
      (Cps_builder.prim sp Cps_ast.PLte
         [ Cps_builder.int sp threshold; Cps_builder.var sp acc_var ]
         k_lte)
  in
  (* Unrolled walk: one head/tail/unI/add step per remaining element.
     Fresh names per step keep the emitted CPS a flat chain — no recursive
     continuation (codegen forbids a free recursive letcont). *)
  let rec walk (lst_var : string) (acc_var : string) (remain : int) :
      Cps_ast.term =
    if remain = 0 then thr_check acc_var
    else
      let k_head = Printf.sprintf "k_h_%d" remain in
      let k_tail = Printf.sprintf "k_t_%d" remain in
      let k_uni = Printf.sprintf "k_u_%d" remain in
      let k_add = Printf.sprintf "k_a_%d" remain in
      let hd = Printf.sprintf "hd_%d" remain in
      let tl = Printf.sprintf "tl_%d" remain in
      let i = Printf.sprintf "i_%d" remain in
      let acc2 = Printf.sprintf "acc_%d" remain in
      Cps_builder.letcont sp k_head [ hd ]
        (Cps_builder.letcont sp k_tail [ tl ]
           (Cps_builder.letcont sp k_uni [ i ]
              (Cps_builder.letcont sp k_add [ acc2 ]
                 (walk tl acc2 (remain - 1))
                 (Cps_builder.prim sp Cps_ast.PAdd
                    [ Cps_builder.var sp acc_var; Cps_builder.var sp i ]
                    k_add))
              (Cps_builder.prim sp Cps_ast.PUnIData
                 [ Cps_builder.var sp hd ] k_uni))
           (Cps_builder.prim sp Cps_ast.PTailList
              [ Cps_builder.var sp lst_var ] k_tail))
        (Cps_builder.prim sp Cps_ast.PHeadList
           [ Cps_builder.var sp lst_var ] k_head)
  in
  (* Build the [List Data] right-nested: mkNilData at the tail, each element
     wrapped iData then mkCons'd onto the accumulating tail. *)
  let rec build_list (xs : int list) (i : int)
      (k_done : string -> Cps_ast.term) : Cps_ast.term =
    match xs with
    | [] ->
        let k_nil = Printf.sprintf "k_nil_%d" i in
        Cps_builder.letcont sp k_nil [ "nil" ] (k_done "nil")
          (Cps_builder.prim sp Cps_ast.PMkNilData [ Cps_builder.unit sp ]
             k_nil)
    | x :: rest ->
        let k_idata = Printf.sprintf "k_idata_%d" i in
        let k_cons = Printf.sprintf "k_cons_%d" i in
        let d = Printf.sprintf "d%d" i in
        build_list rest (i + 1) (fun tail_var ->
            Cps_builder.letcont sp k_idata [ d ]
              (Cps_builder.letcont sp k_cons [ "l" ] (k_done "l")
                 (Cps_builder.prim sp Cps_ast.PMkCons
                    [ Cps_builder.var sp d; Cps_builder.var sp tail_var ]
                    k_cons))
              (Cps_builder.prim sp Cps_ast.PIData [ Cps_builder.int sp x ]
                 k_idata))
  in
  let body =
    match items with
    | [] ->
        (* Empty list: sum is 0; threshold check runs directly on acc0 = 0. *)
        Cps_builder.let_ sp "acc0" (Cps_builder.int sp 0) (thr_check "acc0")
    | _ ->
        build_list items 0 (fun list_var ->
            Cps_builder.let_ sp "acc0" (Cps_builder.int sp 0)
              (walk list_var "acc0" n))
  in
  Cps_builder.program ~name:c.name ~params:[ "ctx" ] ~body ()

(** Backend config for residual compiles — adabasic id, No_fields-friendly,
    source map on to match the teaching artifact shape. *)
let config_for (name : string) : Backend_config.t =
  let c = Backend_config.default () in
  {
    c with
    language_id = "adabasic";
    language_version = "0.0.0";
    compiler_version = "adabasic-residual";
    deterministic_seed = "adabasic-residual-" ^ name;
    (* DEF-012: hand residual has no source_map_locs — do not emit empty map. *)
    emit_source_map = false;
    (* W5-008: every residual route ([compile_outcome] / [compile_lovelace_outcome]
       / [compile_c01_outcome] / [compile_tx_outputs_outcome] /
       [compile_tx_outputs_foreach_outcome]) reaches [config_for], so the
       emitted artifacts carry [Residual] — the accept/reject verdict is
       decided at UPLC runtime by the on-chain list walk, not a host fold. *)
    residual_mode = Some Backend_artifacts.Residual;
  }

(** Build a [Backend_input.t] for a residual program (No_fields, Spending). *)
let input_for (program : Cps_ast.program) : Backend_input.t =
  {
    program;
    source_files = [];
    field_strategy = No_fields;
    language_id = "adabasic";
    language_version = "0.0.0";
    purpose = Some Cabol_kernel.Script_context.Spending;
    source_map_locs = None;
  }

(** Compile a residual list-walk-sum [t] through the pure backend.

    Returns the full [Compile.compile_outcome]. On success [artifacts = Some _]
    and the UPLC text will contain the list builtins (headList / mkCons /
    mkNilData / iData) because the sum is not host-folded. [reject_message] is
    threaded into the CPS error term (defaults to [default_reject_message]). *)
let compile_outcome_with ?requested_optimization ?(reject_message = default_reject_message) ~(threshold : int)
    (c : t) : Compile.compile_outcome =
  let program =
    compile_bounded_sum_residual ~reject_message ~threshold c
  in
  Compile.compile_from_cps ?requested_optimization (config_for c.name) (input_for program)

(** BE-009 observational: compile then [Eval_reference.evaluate_validator].

    Accept (sum ≥ threshold) → unit success; reject (sum < threshold) →
    Failure (the error term). This is the residual counterpart of
    [Basic_ir.evaluate_program]: the decision is made by the on-chain list
    walk, not a host fold. [reject_message] is threaded into the CPS error
    term so a [Residual_sum] IR node can carry its own message. *)
let compile_outcome ?reject_message ~threshold __p1 =
  compile_outcome_with ?reject_message ~threshold __p1

let evaluate_with ?requested_optimization ?(reject_message = default_reject_message) ~(threshold : int)
    (c : t) : Eval_reference.t =
  let out = compile_outcome_with ?requested_optimization ~reject_message ~threshold c in
  match out.artifacts with
  | None -> Eval_reference.Failure "AdaBasic residual compile failed before eval"
  | Some arts -> Eval_reference.evaluate_validator arts

(** Convenience: a named single-element fixture, mainly for smoke. *)
let evaluate ?reject_message ~threshold __p1 =
  evaluate_with ?reject_message ~threshold __p1

let singleton ~name ~x : t = { name; items = [ x ] }

(* ========================================================================== *)
(* W10 — residual bounded FOR stand-in (range → residual list walk)            *)
(* ========================================================================== *)

(** Inclusive integer range [from_i..to_i] as an [int list].

    Returns [] when [from_i > to_i] (empty range). The list is the residual
    integer list the FOR walk sums at UPLC runtime: [FOR i = lo TO hi] becomes
    [lo; lo+1; …; hi]. *)
let range (from_i : int) (to_i : int) : int list =
  let rec build i acc =
    if i > to_i then List.rev acc else build (i + 1) (i :: acc)
  in
  build from_i []

(** Build a [t] from an inclusive FOR range [from_i..to_i].

    The range list is the residual integer list the FOR walk sums at UPLC
    runtime. Length-checked against [max_n] via [make]. Returns [Error] with a
    stable [ABAS-BOUND]-style message when the range length exceeds [max_n]. *)
let make_for ~name ~(from_i : int) ~(to_i : int) : (t, string) result =
  make ~name (range from_i to_i)

(** Build the residual bounded FOR CPS program (W10).

    This is the FOR counterpart of [compile_bounded_sum_residual]: instead of a
    host-supplied literal int list, the residual list is the inclusive range
    [from_i..to_i] — i.e. a [FOR i = lo TO hi] whose summed index reaches the
    threshold at UPLC runtime. The compiled CPS is identical to
    [compile_bounded_sum_residual] over [range from_i to_i]: the sum reductions
    (headList/tailList/unIData + PAdd) and the threshold ([PLte]) all happen at
    UPLC runtime, so BE-009 [Eval_reference] must actually walk the range to
    decide accept (halt unit) vs reject (error term). [threshold] is the
    integer the summed range must reach to accept (sum ≥ threshold).

    This is a residual-FOR {e stand-in}: it unrolls residual adds for the
    range, not a decoded on-chain outputs list. It is the entry a bounded FOR
    reaches when it compiles to a residual list walk (not only a host fold). *)
let compile_bounded_for_residual ?(reject_message = default_reject_message)
    ~(threshold : int) (c : t) : Cps_ast.program =
  compile_bounded_sum_residual ~reject_message ~threshold c

(* ========================================================================== *)
(* T12 / X6 — recursive (Z-combinator) FOR residual path (N may exceed 8)      *)
(* ========================================================================== *)

(** Default reject message for the X6 recursive FOR residual — stable
    [ABAS-RESIDUAL:] prefix so tests/explain can match the reject path,
    consistent with the W6/W9/C01/T12 defaults. The substrate X6 walk has its
    own [CABOL-RESIDUAL-LIST-REC:] default; this FE default keeps the
    [ABAS-RESIDUAL:] prefix when an AdaBasic caller does not pass one. *)
let default_for_rec_reject_message = "ABAS-RESIDUAL: FOR rec sum below threshold"

(** Compile the X6 recursive FOR residual through substrate X6.

    This is the {e recursive} counterpart of [compile_bounded_for_residual]
    (W10, N≤8 unroll): instead of an unrolled left-nested continuation chain,
    it lowers through the substrate X6 Z-combinator walk
    ([Cabol_backend.Residual_list_rec.compile_sum]) so the emitted UPLC walks
    the inclusive range [from_i..to_i] with a single recursive
    ([VBuiltin "fix"]) loop. N may exceed the historic [max_n = 8] unroll bound
    — that is the point of X6. The range list is built with the same [range]
    helper the W10 unrolled path uses.

    {b Language id (honesty note):} the walk body is substrate X6, whose
    backend [config] stamps [language_id = "cabol"] (see
    [Residual_list_rec]). This FE wrapper does {e not} re-stamp: re-stamping
    would require a backend edit, because X6 builds its own
    [Backend_config.t] internally and [recursive_sum_program] is not exposed
    in the backend [.mli] for FE-side re-config. The emitted artifacts
    therefore carry [language_id = "cabol"] on the walk body. Documented
    honestly here rather than silently stamped [adabasic].

    Returns the full [Compile.compile_outcome]. On success [artifacts = Some _]
    and the UPLC text mentions the recursive-walk markers ([nullList] and
    [headList]/[tailList]) because the fold is a Z-combinator loop, not an
    unroll — the same markers the backend X6 tests assert. [threshold] is the
    integer the summed range must reach to accept (sum ≥ threshold). This path
    is {e separate} from the W10 unrolled [compile_bounded_for_residual] and
    does not touch [max_n]. *)
let compile_for_residual_rec_with ?requested_optimization
    ?(reject_message = default_for_rec_reject_message)
    ?(name = "AdaBasic-residual-for-rec") ~(threshold : int) ~(from_i : int)
    ~(to_i : int) () : Compile.compile_outcome =
  let items = range from_i to_i in
  Cabol_backend.Residual_list_rec.compile_sum_with ?requested_optimization ~name ~reject_message ~threshold
    ~items ()

(** BE-009 observational (X6 recursive FOR residual): compile + evaluate.

    Mirrors the backend [Residual_list_rec.eval_sum] structure, but routes the
    compile through [compile_for_residual_rec] so [?name] / [?reject_message]
    thread through both the compile and the eval. Accept
    (sum(range) ≥ threshold) → unit success; reject (sum < threshold) →
    [Failure]. N may exceed the W10 [max_n = 8] bound. Returns both the compile
    outcome and the CEK result. The walk body is substrate X6 (see the
    [compile_for_residual_rec] honesty note on [language_id]). *)
let compile_for_residual_rec ?reject_message ?name ~threshold ~from_i ~to_i __p1 =
  compile_for_residual_rec_with ?reject_message ?name ~threshold ~from_i ~to_i __p1

let eval_for_residual_rec_with ?requested_optimization
    ?(reject_message = default_for_rec_reject_message)
    ?(name = "AdaBasic-residual-for-rec") ~(threshold : int) ~(from_i : int)
    ~(to_i : int) () : Compile.compile_outcome * Eval_reference.t =
  let out =
    compile_for_residual_rec_with ?requested_optimization ~reject_message ~name ~threshold ~from_i ~to_i ()
  in
  let ev =
    match out.artifacts with
    | None -> Eval_reference.Failure "AdaBasic X6 FOR residual compile failed"
    | Some arts -> Eval_reference.evaluate_validator arts
  in
  (out, ev)

(* ========================================================================== *)
(* W9 / NR-SC-DATA-CEK — residual lovelace axis from ScriptContext Data       *)
(* ========================================================================== *)

(** Default reject message for the lovelace residual — stable [ABAS-RESIDUAL:]
    prefix so tests/explain can match the reject path, consistent with
    [default_reject_message] above. *)
let eval_for_residual_rec ?reject_message ?name ~threshold ~from_i ~to_i __p1 =
  eval_for_residual_rec_with ?reject_message ?name ~threshold ~from_i ~to_i __p1

let default_lovelace_reject_message = "ABAS-RESIDUAL: lovelace_have below need"

(** Build the residual lovelace-from-ScriptContext CPS program (W9).

    This is the SC-Data counterpart of [compile_bounded_sum_residual]: instead
    of folding a host-built list at UPLC runtime, it projects the teaching
    [lovelace_have] integer out of a ScriptContext [Data] blob and accepts iff
    [need ≤ have] ([PLte]). The decision term is residual — every primop below
    is reduced by BE-009 [Eval_reference], so two SC Data blobs with different
    fee fields yield opposite outcomes (the anti-theater bar for
    field-dependent CEK).

    Teaching convention (see [Kernel.Sc_fixture.data_txinfo_stub] /
    commit {kernel(S1)}): the TxInfo [fee] field carries [I lovelace_have].
    Real chain fees are not this encoding — this is a fixture teaching layout
    shared with PasCard W9 / sc_fixture so CEK residuals can project a
    lovelace axis without a full multi-asset Value map decode.

    Primop walk (tags come from [Kernel.Plutus_v3] via sc_fixture, not
    guessed; SC=[Constr 0 …], TxInfo=[Constr 0 …], fee at TxInfo field 3):

{v
PUnConstrData ctx → Pair(0, [txInfo; redeemer; scriptInfo])
PSndPair           → [txInfo; redeemer; scriptInfo]
PHeadList          → txInfo              Constr 0 [inputs; refInputs; outputs; fee; …]
PUnConstrData      → Pair(0, [inputs; refInputs; outputs; fee; …])
PSndPair           → [inputs; refInputs; outputs; fee; …]
PTailList          → [refInputs; outputs; fee; …]      skip inputs
PTailList          → [outputs; fee; …]                  skip refInputs
PTailList          → [fee; …]                           skip outputs
PHeadList          → fee = I lovelace_have
PUnIData           → lovelace_have : Integer
PLte [need; have]  → ok            accept iff need ≤ have
TIf ok (halt unit) (error reject_message)
v}

    Uses only primops already in the BE-009 CEK fragment
    ([UnConstrData]/[SndPair]/[HeadList]/[TailList]/[UnIData]/
    [lessThanEqualsInteger]/[ifThenElse]) — the same fragment the PasCard
    redeemer (W6) and deadline (W7) residuals rely on. Works for both
    Spending and Minting fixtures because the walk only touches TxInfo (SC
    field 0), never scriptInfo. [need] is the integer lovelace amount the
    residual requires (the fixture's [lovelace_need]). *)
let compile_lovelace_residual_cps
    ?(name = "AdaBasic-residual-lovelace")
    ?(reject_message = default_lovelace_reject_message) ~need () :
    Cps_ast.program =
  let sp = span_for name in
  let body =
    (* ctx → Pair(0, [txInfo; redeemer; scriptInfo]) *)
    Cps_builder.letcont sp "k_sc_uc" [ "sc_pair" ]
      (* sc_pair → [txInfo; redeemer; scriptInfo] *)
      (Cps_builder.letcont sp "k_sc_snd" [ "sc_fields" ]
         (* txInfo = Constr 0 [inputs; refInputs; outputs; fee; …] *)
         (Cps_builder.letcont sp "k_txinfo" [ "txinfo" ]
            (* txinfo → Pair(0, [inputs; refInputs; outputs; fee; …]) *)
            (Cps_builder.letcont sp "k_ti_uc" [ "ti_pair" ]
               (* ti_pair → [inputs; refInputs; outputs; fee; …] *)
               (Cps_builder.letcont sp "k_ti_snd" [ "ti_fields" ]
                  (* skip inputs → [refInputs; outputs; fee; …] *)
                  (Cps_builder.letcont sp "k_skip_inputs" [ "after_inputs" ]
                     (* skip refInputs → [outputs; fee; …] *)
                     (Cps_builder.letcont sp "k_skip_refins" [ "after_refins" ]
                        (* skip outputs → [fee; …] *)
                        (Cps_builder.letcont sp "k_skip_outputs" [ "after_outputs" ]
                           (* fee = I lovelace_have *)
                           (Cps_builder.letcont sp "k_fee_data" [ "fee_data" ]
                              (* fee Data → Integer *)
                              (Cps_builder.letcont sp "k_fee_int" [ "have" ]
                                 (* accept iff need ≤ have *)
                                 (Cps_builder.letcont sp "k_le" [ "ok" ]
                                    (Cps_builder.if_ sp (Cps_builder.var sp "ok")
                                       (Cps_builder.halt sp (Cps_builder.unit sp))
                                       (Cps_builder.error sp reject_message))
                                    (Cps_builder.prim sp Cps_ast.PLte
                                       [ Cps_builder.int sp need;
                                         Cps_builder.var sp "have" ]
                                       "k_le"))
                                 (Cps_builder.prim sp Cps_ast.PUnIData
                                    [ Cps_builder.var sp "fee_data" ] "k_fee_int"))
                              (Cps_builder.prim sp Cps_ast.PHeadList
                                 [ Cps_builder.var sp "after_outputs" ]
                                 "k_fee_data"))
                           (Cps_builder.prim sp Cps_ast.PTailList
                              [ Cps_builder.var sp "after_refins" ]
                              "k_skip_outputs"))
                        (Cps_builder.prim sp Cps_ast.PTailList
                           [ Cps_builder.var sp "after_inputs" ] "k_skip_refins"))
                     (Cps_builder.prim sp Cps_ast.PTailList
                        [ Cps_builder.var sp "ti_fields" ] "k_skip_inputs"))
                  (Cps_builder.prim sp Cps_ast.PSndPair
                     [ Cps_builder.var sp "ti_pair" ] "k_ti_snd"))
               (Cps_builder.prim sp Cps_ast.PUnConstrData
                  [ Cps_builder.var sp "txinfo" ] "k_ti_uc"))
            (Cps_builder.prim sp Cps_ast.PHeadList
               [ Cps_builder.var sp "sc_fields" ] "k_txinfo"))
         (Cps_builder.prim sp Cps_ast.PSndPair
            [ Cps_builder.var sp "sc_pair" ] "k_sc_snd"))
      (Cps_builder.prim sp Cps_ast.PUnConstrData
         [ Cps_builder.var sp "ctx" ] "k_sc_uc")
  in
  Cps_builder.program ~name ~params:[ "ctx" ] ~body ()

(** Build a [Backend_input.t] for a residual program under an explicit purpose.
    Mirrors [input_for] but lets the lovelace residual compile against either
    Spending or Minting fixtures (the walk only touches TxInfo). *)
let input_for_purpose ~(purpose : Cabol_kernel.Script_context.purpose)
    (program : Cps_ast.program) : Backend_input.t =
  {
    program;
    source_files = [];
    field_strategy = No_fields;
    language_id = "adabasic";
    language_version = "0.0.0";
    purpose = Some purpose;
    source_map_locs = None;
  }

(** Compile the residual lovelace program through the pure backend ([No_fields]).

    Returns the full [Compile.compile_outcome]. On success [artifacts = Some _]
    and the UPLC text contains the projection builtins
    ([unConstrData]/[sndPair]/[headList]/[tailList]/[unIData]/
    [lessThanEqualsInteger]) because nothing is host-folded. [need] is the
    integer the projected [lovelace_have] must reach to accept. *)
let compile_lovelace_outcome_with ?requested_optimization
    ?(reject_message = default_lovelace_reject_message) ~need
    ~(purpose : Cabol_kernel.Script_context.purpose) () : Compile.compile_outcome =
  let program =
    compile_lovelace_residual_cps ~reject_message ~need ()
  in
  Compile.compile_from_cps ?requested_optimization (config_for "AdaBasic-residual-lovelace")
    (input_for_purpose ~purpose program)

(** BE-009 observational (NR-SC-DATA-CEK): compile the lovelace residual then
    evaluate it against a ScriptContext [Data] blob via
    [Eval_reference.evaluate_validator_with_data].

    [need] is the integer lovelace amount the residual requires; the fixture's
    [lovelace_have] is projected from the TxInfo fee field at UPLC runtime.
    Accept (need ≤ have) → unit success; reject (need > have) → [Failure]. *)
let compile_lovelace_outcome ?reject_message ~need ~purpose __p1 =
  compile_lovelace_outcome_with ?reject_message ~need ~purpose __p1

let eval_lovelace_with ?requested_optimization ?(reject_message = default_lovelace_reject_message) ~need
    (fx : Cabol_kernel.Sc_fixture.t) : Compile.compile_outcome * Eval_reference.t
  =
  let out = compile_lovelace_outcome_with ?requested_optimization ~reject_message ~need
              ~purpose:(Cabol_kernel.Sc_fixture.purpose fx) () in
  let ev =
    match out.artifacts with
    | None -> Eval_reference.Failure "AdaBasic lovelace residual compile failed"
    | Some arts ->
        let ctx = Cabol_kernel.Sc_fixture.to_script_context_data fx in
        Eval_reference.evaluate_validator_with_data arts ctx
  in
  (out, ev)

(* ========================================================================== *)
(* W11 / NR-SC-DATA-CEK product — C01 residual: redeemer AND lovelace axes    *)
(* ========================================================================== *)

(** Default reject message for the C01 product residual — stable
    [ABAS-RESIDUAL:] prefix, consistent with the lovelace and sum defaults. *)
let eval_lovelace ?reject_message ~need __p1 =
  eval_lovelace_with ?reject_message ~need __p1

let default_c01_reject_message = "ABAS-RESIDUAL: C01 product (redeemer/lovelace) failed"

(** Build the residual C01 product CPS program (W11).

    This is the product counterpart of [compile_lovelace_residual_cps]: it
    projects **both** the redeemer integer (SC field 1) and the
    [lovelace_have] integer (TxInfo fee field) off the ScriptContext [Data]
    blob and accepts iff both hold. The redeemer axis is checked first; only on
    redeemer-accept does the lovelace walk run — a genuine nested [ifThenElse]
    over two SC-Data projections, not two independent residuals.

    Primop walk (tags from [Kernel.Plutus_v3] via sc_fixture; SC = Constr 0
    [txInfo; redeemer; scriptInfo], redeemer = I redeemer_int, TxInfo fee =
    I lovelace_have):

{v
PUnConstrData ctx → Pair(0, [txInfo; redeemer; scriptInfo])
PSndPair           → [txInfo; redeemer; scriptInfo]   = sc_fields
   redeemer axis (sc_fields still in scope):
     PTailList sc_fields → [redeemer; scriptInfo]
     PHeadList           → redeemer (I redeemer_int)
     PUnIData            → redeemer_int
     PEq [redeemer_need; redeemer_int] → ok_red
     if ok_red then (lovelace axis) else error
   lovelace axis (sc_fields still in scope):
     PHeadList sc_fields → txInfo
     PUnConstrData       → Pair(0, [inputs; refInputs; outputs; fee; …])
     PSndPair            → [inputs; refInputs; outputs; fee; …]
     PTailList ×3        → [fee; …]
     PHeadList           → fee (I lovelace_have)
     PUnIData            → have
     PLte [need; have]   → ok_lov
     if ok_lov then halt unit else error
v}

    Only primops in the BE-009 CEK fragment ([UnConstrData]/[SndPair]/
    [HeadList]/[TailList]/[UnIData]/[equalsInteger]/
    [lessThanEqualsInteger]/[ifThenElse]) — the same fragment the W9 lovelace
    residual relies on, plus [equalsInteger] for the redeemer axis. Works for
    Spending and Minting fixtures because the walk only touches TxInfo (SC
    field 0) and redeemer (SC field 1). *)
let compile_c01_residual_cps
    ?(name = "AdaBasic-residual-c01")
    ?(reject_message = default_c01_reject_message) ?(redeemer_need = 0) ~need ()
    : Cps_ast.program =
  let sp = span_for name in
  (* lovelace axis: given sc_fields, project txInfo → fee → have and accept iff
     need ≤ have. [sc_fields_var] is the SC fields list (in scope from the
     enclosing k_sc_snd continuation). *)
  let lovelace_axis (sc_fields_var : string) : Cps_ast.term =
    (* txInfo = HeadList sc_fields *)
    Cps_builder.letcont sp "k_c01_txinfo" [ "txinfo" ]
      (* txinfo → Pair(0, [inputs; refInputs; outputs; fee; …]) *)
      (Cps_builder.letcont sp "k_c01_ti_uc" [ "ti_pair" ]
         (* ti_pair → [inputs; refInputs; outputs; fee; …] *)
         (Cps_builder.letcont sp "k_c01_ti_snd" [ "ti_fields" ]
            (* skip inputs → [refInputs; outputs; fee; …] *)
            (Cps_builder.letcont sp "k_c01_skip_in" [ "after_inputs" ]
               (* skip refInputs → [outputs; fee; …] *)
               (Cps_builder.letcont sp "k_c01_skip_ref" [ "after_refins" ]
                  (* skip outputs → [fee; …] *)
                  (Cps_builder.letcont sp "k_c01_skip_out" [ "after_outputs" ]
                     (* fee = I lovelace_have *)
                     (Cps_builder.letcont sp "k_c01_fee_data" [ "fee_data" ]
                        (* fee Data → Integer *)
                        (Cps_builder.letcont sp "k_c01_fee_int" [ "have" ]
                           (* accept iff need ≤ have *)
                           (Cps_builder.letcont sp "k_c01_le" [ "ok_lov" ]
                              (Cps_builder.if_ sp
                                 (Cps_builder.var sp "ok_lov")
                                 (Cps_builder.halt sp (Cps_builder.unit sp))
                                 (Cps_builder.error sp reject_message))
                              (Cps_builder.prim sp Cps_ast.PLte
                                 [ Cps_builder.int sp need;
                                   Cps_builder.var sp "have" ]
                                 "k_c01_le"))
                           (Cps_builder.prim sp Cps_ast.PUnIData
                              [ Cps_builder.var sp "fee_data" ] "k_c01_fee_int"))
                        (Cps_builder.prim sp Cps_ast.PHeadList
                           [ Cps_builder.var sp "after_outputs" ]
                           "k_c01_fee_data"))
                     (Cps_builder.prim sp Cps_ast.PTailList
                        [ Cps_builder.var sp "after_refins" ] "k_c01_skip_out"))
                  (Cps_builder.prim sp Cps_ast.PTailList
                     [ Cps_builder.var sp "after_inputs" ] "k_c01_skip_ref"))
               (Cps_builder.prim sp Cps_ast.PTailList
                  [ Cps_builder.var sp "ti_fields" ] "k_c01_skip_in"))
            (Cps_builder.prim sp Cps_ast.PSndPair
               [ Cps_builder.var sp "ti_pair" ] "k_c01_ti_snd"))
         (Cps_builder.prim sp Cps_ast.PUnConstrData
            [ Cps_builder.var sp "txinfo" ] "k_c01_ti_uc"))
      (Cps_builder.prim sp Cps_ast.PHeadList
         [ Cps_builder.var sp sc_fields_var ] "k_c01_txinfo")
  in
  (* Top-level chain: project SC, then redeemer axis (checked first), then —
     only on redeemer-accept — the lovelace axis. [sc_fields] is bound by
     [k_sc_snd] and stays in scope through the nested redeemer letconts and into
     [lovelace_axis], which re-projects txInfo from it. *)
  let body =
    (* ctx → Pair(0, [txInfo; redeemer; scriptInfo]) *)
    Cps_builder.letcont sp "k_sc_uc" [ "sc_pair" ]
      (* sc_pair → [txInfo; redeemer; scriptInfo] = sc_fields *)
      (Cps_builder.letcont sp "k_sc_snd" [ "sc_fields" ]
         (* redeemer axis: TailList sc_fields → [redeemer; scriptInfo] *)
         (Cps_builder.letcont sp "k_red_tail" [ "after_txinfo" ]
            (* HeadList → redeemer (I redeemer_int) *)
            (Cps_builder.letcont sp "k_red_head" [ "redeemer_data" ]
               (* redeemer Data → Integer *)
               (Cps_builder.letcont sp "k_red_int" [ "redeemer_int" ]
                  (* redeemer ok iff redeemer_need = redeemer_int *)
                  (Cps_builder.letcont sp "k_red_eq" [ "ok_red" ]
                     (* if redeemer ok → lovelace axis (sc_fields in scope)
                        else error *)
                     (Cps_builder.if_ sp (Cps_builder.var sp "ok_red")
                        (lovelace_axis "sc_fields")
                        (Cps_builder.error sp reject_message))
                     (Cps_builder.prim sp Cps_ast.PEq
                        [ Cps_builder.int sp redeemer_need;
                          Cps_builder.var sp "redeemer_int" ]
                        "k_red_eq"))
                  (Cps_builder.prim sp Cps_ast.PUnIData
                     [ Cps_builder.var sp "redeemer_data" ] "k_red_int"))
            (Cps_builder.prim sp Cps_ast.PHeadList
               [ Cps_builder.var sp "after_txinfo" ] "k_red_head"))
         (Cps_builder.prim sp Cps_ast.PTailList
            [ Cps_builder.var sp "sc_fields" ] "k_red_tail"))
      (Cps_builder.prim sp Cps_ast.PSndPair
         [ Cps_builder.var sp "sc_pair" ] "k_sc_snd"))
      (Cps_builder.prim sp Cps_ast.PUnConstrData
         [ Cps_builder.var sp "ctx" ] "k_sc_uc")
  in
  Cps_builder.program ~name ~params:[ "ctx" ] ~body ()

(** Compile the residual C01 product program through the pure backend
    ([No_fields]) under an explicit purpose. Mirrors [compile_lovelace_outcome]
    but for the two-axis C01 residual. On success [artifacts = Some _] and the
    UPLC text contains the projection builtins ([unConstrData]/[sndPair]/
    [headList]/[tailList]/[unIData]/[lessThanEqualsInteger]/[equalsInteger]). *)
let compile_c01_outcome_with ?requested_optimization
    ?(reject_message = default_c01_reject_message) ?(redeemer_need = 0) ~need
    ~(purpose : Cabol_kernel.Script_context.purpose) () : Compile.compile_outcome
  =
  let program =
    compile_c01_residual_cps ~reject_message ~redeemer_need ~need ()
  in
  Compile.compile_from_cps ?requested_optimization (config_for "AdaBasic-residual-c01")
    (input_for_purpose ~purpose program)

(** BE-009 observational (C01 product residual): compile then evaluate against a
    ScriptContext [Data] blob via [Eval_reference.evaluate_validator_with_data].

    Accepts iff the fixture's redeemer = [redeemer_need] (default 0) **and**
    [need ≤ lovelace_have], both projected at UPLC runtime. Returns both the
    compile outcome and the CEK result. This is the C01 product path: unlike the
    host-folded [Surface.c01_from_sc_fixture] (which injects concrete ints as
    DIMs), this residual reads both the redeemer and lovelace axes off the SC
    [Data] blob at UPLC runtime — the anti-theater upgrade for C01. *)
let compile_c01_outcome ?reject_message ?redeemer_need ~need ~purpose __p1 =
  compile_c01_outcome_with ?reject_message ?redeemer_need ~need ~purpose __p1

let eval_c01_residual_sc_with ?requested_optimization ?(reject_message = default_c01_reject_message)
    ?(redeemer_need = 0) ~need (fx : Cabol_kernel.Sc_fixture.t) :
    Compile.compile_outcome * Eval_reference.t =
  let out =
    compile_c01_outcome_with ?requested_optimization ~reject_message ~redeemer_need ~need
      ~purpose:(Cabol_kernel.Sc_fixture.purpose fx) ()
  in
  let ev =
    match out.artifacts with
    | None -> Eval_reference.Failure "AdaBasic C01 residual compile failed"
    | Some arts ->
        let ctx = Cabol_kernel.Sc_fixture.to_script_context_data fx in
        Eval_reference.evaluate_validator_with_data arts ctx
  in
  (out, ev)

(* ========================================================================== *)
(* T12 / NR-SC-DATA-CEK — Tx.Outputs residual: head TxOut Value from SC Data  *)
(* ========================================================================== *)

(** Default reject message for the Tx.Outputs residual — stable [ABAS-RESIDUAL:]
    prefix so tests/explain can match the reject path, consistent with the
    lovelace and C01 defaults. *)
let eval_c01_residual_sc ?reject_message ?redeemer_need ~need __p1 =
  eval_c01_residual_sc_with ?reject_message ?redeemer_need ~need __p1

let default_tx_outputs_reject_message =
  "ABAS-RESIDUAL: Tx.Outputs lovelace below need"

(** Default reject for multi-output FOR EACH sum residual. *)
let default_tx_outputs_foreach_reject_message =
  "ABAS-RESIDUAL: SC outputs FOR EACH sum below need"

(* -------------------------------------------------------------------------- *)
(* S1 ABI port (2026-08-22): REAL V3 Map-Value Ada projection.                 *)
(* -------------------------------------------------------------------------- *)

(* The teaching Value decode [Constr 0 [I lovelace]] (UnConstrData/SndPair/
   HeadList/UnIData) is GONE: these walks now decode the REAL Plutus V3
   Value [Map CurrencySymbol (Map TokenName Integer)] — the same Map-Value
   walk the shared backend fragment
   [Backend.Residual_sc_fragment.bounded_value_paid_to_at_least_core] uses.

   Why a local re-encode instead of calling the fragment: the fragment family
   answers a different question. It filters outputs by a beneficiary PubKey
   credential and Set-dedups identical outputs before summing Ada; the
   AdaBasic constructs have no beneficiary — T12 observes the HEAD output's
   Ada and A1 sums Ada across EVERY output (duplicates counted). Reusing the
   fragment would silently change accept/reject (reject a fully-funded
   context paid to any other credential, drop identical outputs). The Value
   decode below mirrors the fragment's nested walk primop-for-primop so the
   two decoders cannot drift semantically; only the surrounding fold
   differs. *)

(** Project the Ada quantity of a REAL V3 Value into continuation [k_have].

    [Value = Map CurrencySymbol (Map TokenName Integer)] decoded by two
    nested Z-combinator walks (mirroring the shared fragment's value walk):

    - outer: over currency-symbol entries [Pair (B sym) inner_map]; an entry
      whose symbol is NOT the empty Ada symbol [B ""] is skipped, not an
      error — a multi-asset Value contributes exactly its lovelace;
    - inner: over the Ada symbol's token map; entries whose token name is
      not the empty [B ""] are skipped; matching quantities are summed.

    The outer walk delivers its accumulator to [k_have] (binding [have]) on
    null. [value_var] names the Data term holding the Value. Malformed
    shapes fail closed: a non-Map Value fails the [PUnMapData] builtin at
    UPLC runtime and the validator errors. *)
let project_value_ada_into (sp : Cps_builder.span) ~(value_var : string)
    ~(k_have : string) (have_body : Cps_ast.term) : Cps_ast.term =
  let ada_symbol =
    Cps_builder.value sp (Cps_ast.VByteString (Bytes.of_string ""))
  in
  (* inner: fold the Ada symbol's token map, resuming the outer walk with
     the token total via [k_a1v_resume] (introduced inside the outer body
     below, so it is in scope for both walks). *)
  let inner_walk_body =
    Cps_builder.letcont sp "k_a1v_tn_nil" [ "a1v_tn_nil" ]
      (Cps_builder.if_ sp (Cps_builder.var sp "a1v_tn_nil")
         (Cps_builder.cont_app sp "k_a1v_resume"
            [ Cps_builder.var sp "a1v_tn_acc" ])
         (Cps_builder.letcont sp "k_a1v_tn_head" [ "a1v_tn_head" ]
            (Cps_builder.letcont sp "k_a1v_tn_tail" [ "a1v_tn_tail" ]
               (Cps_builder.letcont sp "k_a1v_tn_data" [ "a1v_tn_data" ]
                  (Cps_builder.letcont sp "k_a1v_tn" [ "a1v_tn" ]
                     (Cps_builder.letcont sp "k_a1v_tn_ok" [ "a1v_tn_ok" ]
                        (Cps_builder.if_ sp (Cps_builder.var sp "a1v_tn_ok")
                           (Cps_builder.letcont sp "k_a1v_qty_data"
                              [ "a1v_qty_data" ]
                              (Cps_builder.letcont sp "k_a1v_qty" [ "a1v_qty" ]
                                 (Cps_builder.letcont sp "k_a1v_tn_add"
                                    [ "a1v_tn_acc2" ]
                                    (Cps_ast.TApp
                                       ( Cps_ast.TVar "a1v_tn_self",
                                         [
                                           Cps_builder.var sp "a1v_tn_tail";
                                           Cps_builder.var sp "a1v_tn_acc2";
                                         ] ))
                                    (Cps_builder.prim sp Cps_ast.PAdd
                                       [
                                         Cps_builder.var sp "a1v_tn_acc";
                                         Cps_builder.var sp "a1v_qty";
                                       ]
                                       "k_a1v_tn_add"))
                                 (Cps_builder.prim sp Cps_ast.PUnIData
                                    [ Cps_builder.var sp "a1v_qty_data" ]
                                    "k_a1v_qty"))
                              (Cps_builder.prim sp Cps_ast.PSndPair
                                 [ Cps_builder.var sp "a1v_tn_head" ]
                                 "k_a1v_qty_data"))
                           (Cps_ast.TApp
                              ( Cps_ast.TVar "a1v_tn_self",
                                [
                                  Cps_builder.var sp "a1v_tn_tail";
                                  Cps_builder.var sp "a1v_tn_acc";
                                ] )))
                        (Cps_builder.prim sp Cps_ast.PEqualsByteString
                           [ ada_symbol; Cps_builder.var sp "a1v_tn" ]
                           "k_a1v_tn_ok"))
                     (Cps_builder.prim sp Cps_ast.PUnBData
                        [ Cps_builder.var sp "a1v_tn_data" ] "k_a1v_tn"))
                  (Cps_builder.prim sp Cps_ast.PFstPair
                     [ Cps_builder.var sp "a1v_tn_head" ] "k_a1v_tn_data"))
               (Cps_builder.prim sp Cps_ast.PTailList
                  [ Cps_builder.var sp "a1v_tn_xs" ] "k_a1v_tn_tail"))
            (Cps_builder.prim sp Cps_ast.PHeadList
               [ Cps_builder.var sp "a1v_tn_xs" ] "k_a1v_tn_head")))
      (Cps_builder.prim sp Cps_ast.PNullList
         [ Cps_builder.var sp "a1v_tn_xs" ] "k_a1v_tn_nil")
  in
  let inner_walk =
    Cps_ast.TApp
      ( Cps_ast.TValue (Cps_ast.VBuiltin "fix"),
        [
          Cps_ast.TApp
            ( Cps_ast.TValue (Cps_ast.VBuiltin "lambda"),
              [
                Cps_ast.TVar "a1v_tn_self";
                Cps_ast.TApp
                  ( Cps_ast.TValue (Cps_ast.VBuiltin "lambda"),
                    [
                      Cps_ast.TVar "a1v_tn_xs";
                      Cps_ast.TApp
                        ( Cps_ast.TValue (Cps_ast.VBuiltin "lambda"),
                          [ Cps_ast.TVar "a1v_tn_acc"; inner_walk_body ] );
                    ] );
              ] );
        ] )
  in
  let outer_walk_body =
    Cps_builder.letcont sp "k_a1v_sym_nil" [ "a1v_sym_nil" ]
      (Cps_builder.if_ sp (Cps_builder.var sp "a1v_sym_nil")
         (* deliver the summed Ada to the consumer's continuation *)
         (Cps_builder.cont_app sp k_have [ Cps_builder.var sp "a1v_sym_acc" ])
         (Cps_builder.letcont sp "k_a1v_sym_head" [ "a1v_sym_head" ]
            (Cps_builder.letcont sp "k_a1v_sym_tail" [ "a1v_sym_tail" ]
               (Cps_builder.letcont sp "k_a1v_resume" [ "a1v_inner_total" ]
                  (Cps_builder.letcont sp "k_a1v_sym_add" [ "a1v_sym_acc2" ]
                     (Cps_ast.TApp
                        ( Cps_ast.TVar "a1v_sym_self",
                          [
                            Cps_builder.var sp "a1v_sym_tail";
                            Cps_builder.var sp "a1v_sym_acc2";
                          ] ))
                     (Cps_builder.prim sp Cps_ast.PAdd
                        [
                          Cps_builder.var sp "a1v_sym_acc";
                          Cps_builder.var sp "a1v_inner_total";
                        ]
                        "k_a1v_sym_add"))
                  (Cps_builder.letcont sp "k_a1v_sym_data" [ "a1v_sym_data" ]
                     (Cps_builder.letcont sp "k_a1v_sym" [ "a1v_sym" ]
                        (Cps_builder.letcont sp "k_a1v_inner_map"
                          [ "a1v_inner_map" ]
                          (Cps_builder.letcont sp "k_a1v_sym_ok"
                             [ "a1v_sym_ok" ]
                             (Cps_builder.if_ sp
                                (Cps_builder.var sp "a1v_sym_ok")
                                (Cps_builder.letcont sp "k_a1v_inner"
                                   [ "a1v_inner" ]
                                   (Cps_ast.TLet
                                      ( "a1v_tn_loop",
                                        inner_walk,
                                        Cps_ast.TApp
                                          ( Cps_ast.TVar "a1v_tn_loop",
                                            [
                                              Cps_builder.var sp "a1v_inner";
                                              Cps_builder.int sp 0;
                                            ] ) ))
                                   (Cps_builder.prim sp Cps_ast.PUnMapData
                                      [ Cps_builder.var sp "a1v_inner_map" ]
                                      "k_a1v_inner"))
                                (Cps_ast.TApp
                                   ( Cps_ast.TVar "a1v_sym_self",
                                     [
                                       Cps_builder.var sp "a1v_sym_tail";
                                       Cps_builder.var sp "a1v_sym_acc";
                                     ] )))
                             (Cps_builder.prim sp Cps_ast.PEqualsByteString
                                [ ada_symbol; Cps_builder.var sp "a1v_sym" ]
                                "k_a1v_sym_ok"))
                          (Cps_builder.prim sp Cps_ast.PSndPair
                             [ Cps_builder.var sp "a1v_sym_head" ]
                             "k_a1v_inner_map"))
                        (Cps_builder.prim sp Cps_ast.PUnBData
                           [ Cps_builder.var sp "a1v_sym_data" ] "k_a1v_sym"))
                     (Cps_builder.prim sp Cps_ast.PFstPair
                        [ Cps_builder.var sp "a1v_sym_head" ] "k_a1v_sym_data")))
               (Cps_builder.prim sp Cps_ast.PTailList
                  [ Cps_builder.var sp "a1v_sym_xs" ] "k_a1v_sym_tail"))
            (Cps_builder.prim sp Cps_ast.PHeadList
               [ Cps_builder.var sp "a1v_sym_xs" ] "k_a1v_sym_head")))
      (Cps_builder.prim sp Cps_ast.PNullList
         [ Cps_builder.var sp "a1v_sym_xs" ] "k_a1v_sym_nil")
  in
  let outer_walk =
    Cps_ast.TApp
      ( Cps_ast.TValue (Cps_ast.VBuiltin "fix"),
        [
          Cps_ast.TApp
            ( Cps_ast.TValue (Cps_ast.VBuiltin "lambda"),
              [
                Cps_ast.TVar "a1v_sym_self";
                Cps_ast.TApp
                  ( Cps_ast.TValue (Cps_ast.VBuiltin "lambda"),
                    [
                      Cps_ast.TVar "a1v_sym_xs";
                      Cps_ast.TApp
                        ( Cps_ast.TValue (Cps_ast.VBuiltin "lambda"),
                          [ Cps_ast.TVar "a1v_sym_acc"; outer_walk_body ] );
                    ] );
              ] );
        ] )
  in
  (* Consumer continuation first ([k_have]/[have]/[have_body]), then the
     entry: unwrap the Value's outer Map and start the symbol walk. *)
  Cps_builder.letcont sp k_have [ "have" ]
    have_body
    (Cps_builder.letcont sp "k_a1v_value_map" [ "a1v_value_map" ]
       (Cps_ast.TLet
          ( "a1v_sym_loop",
            outer_walk,
            Cps_ast.TApp
              ( Cps_ast.TVar "a1v_sym_loop",
                [
                  Cps_builder.var sp "a1v_value_map";
                  Cps_builder.int sp 0;
                ] ) ))
       (Cps_builder.prim sp Cps_ast.PUnMapData
          [ Cps_builder.var sp value_var ] "k_a1v_value_map"))

(** Project a TxOut's Ada lovelace into continuation [k_have] binding [have].

    REAL V3 TxOut = [Constr 0 [Address, Value, Datum, ReferenceScript]]:
    unwrap the constr, skip field 0 (Address — these walks do not filter by
    beneficiary, so the address is never decoded), take field 1 (Value), and
    decode the Value with {!project_value_ada_into}. A non-Constr TxOut
    fails [PUnConstrData] and the validator fails closed. *)
let project_txout_lovelace_into (sp : Cps_builder.span) ~(txout_var : string)
    ~(k_have : string) (have_body : Cps_ast.term) : Cps_ast.term =
  Cps_builder.letcont sp "k_a1to_uc" [ "a1to_pair" ]
    (Cps_builder.letcont sp "k_a1to_snd" [ "a1to_fields" ]
       (Cps_builder.letcont sp "k_a1to_skip_addr" [ "a1to_after_addr" ]
          (Cps_builder.letcont sp "k_a1to_value" [ "a1to_value" ]
             (project_value_ada_into sp ~value_var:"a1to_value" ~k_have
                have_body)
             (Cps_builder.prim sp Cps_ast.PHeadList
                [ Cps_builder.var sp "a1to_after_addr" ] "k_a1to_value"))
          (Cps_builder.prim sp Cps_ast.PTailList
             [ Cps_builder.var sp "a1to_fields" ] "k_a1to_skip_addr"))
       (Cps_builder.prim sp Cps_ast.PSndPair
          [ Cps_builder.var sp "a1to_pair" ] "k_a1to_snd"))
    (Cps_builder.prim sp Cps_ast.PUnConstrData
       [ Cps_builder.var sp txout_var ] "k_a1to_uc")

(** Build the residual Tx.Outputs CPS program (T12).

    This is the A1 residual: instead of the W15 host [DIM outs AS TX_OUTPUTS =
    [..]] stand-in (which injects the host amounts as a literal list), it walks
    the ScriptContext [Data] blob itself to the TxInfo [outputs] field (field 2
    — a [List Data] of TxOut), takes the head TxOut, projects its REAL V3
    Value [Map CurrencySymbol (Map TokenName Integer)] with
    [project_txout_lovelace_into] and accepts iff [need ≤ Ada-of-head-output]
    ([PLte]). Every primop is reduced at UPLC runtime, so two SC Data blobs
    with differently-funded outputs yield opposite outcomes (the anti-theater
    bar for outputs-dependent CEK).

    REAL shape (S1 ABI port, 2026-08-22; tags from [Kernel.Plutus_v3] via
    sc_fixture; SC=[Constr 0 …], TxInfo=[Constr 0 …], outputs at TxInfo field
    2, TxOut=[Constr 0 [Address; Value; …]], Value=Map CS (Map TN Int)):

{v
PUnConstrData ctx → Pair(0, [txInfo; redeemer; scriptInfo])
PSndPair           → [txInfo; redeemer; scriptInfo]
PHeadList          → txInfo              Constr 0 [inputs; refInputs; outputs; fee; …]
PUnConstrData      → Pair(0, [inputs; refInputs; outputs; fee; …])
PSndPair           → [inputs; refInputs; outputs; fee; …]
PTailList          → [refInputs; outputs; fee; …]   skip inputs
PTailList          → [outputs; fee; …]              skip refInputs
PHeadList          → outputs (Data (List Data of TxOut))
PUnListData        → List Data of TxOut              unwrap Data → raw List
PHeadList          → head TxOut (Constr 0 [Address; Value; …])
PUnConstrData/PSndPair/PTailList/PHeadList
                   → Value = Map CurrencySymbol (Map TokenName Integer)
PUnMapData         → outer symbol list  (non-Map Value FAILS CLOSED here)
  per symbol entry: PFstPair → PUnBData → PEqualsByteString "" (Ada?)
    skip non-Ada symbols; for the Ada symbol:
    PSndPair → PUnMapData → inner token list
      per token entry: PFstPair → PUnBData → PEqualsByteString "" (lovelace?)
        skip non-Ada tokens; PSndPair → PUnIData → add quantity
PLte [need; have]  → ok            accept iff need ≤ have
TIf ok (halt unit) (error reject_message)
v}

    Uses the W9 primop fragment ([UnConstrData]/[SndPair]/[HeadList]/
    [TailList]/[UnIData]/[lessThanEqualsInteger]/[ifThenElse]) — the same
    fragment the W9 lovelace and W11 C01 residuals rely on — **plus**
    [PUnListData] ([unListData]) to unwrap the [outputs] field from
    [Data (DataList …)] into a walkable raw [List], and the S1 Map-Value
    primops ([unMapData]/[fstPair]/[unBData]/[equalsByteString]) to decode
    the Value. This mirrors how real Plutus validators decode
    [txInfo.outputs]. BE-009 reduces [UnListData] as of backend T12, so
    [eval_tx_outputs_residual] is full CEK observational (accept/reject on
    fixtures that differ on head-output Ada). Works for Spending and Minting
    fixtures because the walk only touches TxInfo (SC field 0). [need] is
    the integer lovelace amount the residual requires. *)
let compile_tx_outputs_residual_cps
    ?(name = "AdaBasic-residual-tx-outputs")
    ?(reject_message = default_tx_outputs_reject_message) ~need () :
    Cps_ast.program =
  let sp = span_for name in
  let body =
    (* ctx → Pair(0, [txInfo; redeemer; scriptInfo]) *)
    Cps_builder.letcont sp "k_t12_sc_uc" [ "sc_pair" ]
      (* sc_pair → [txInfo; redeemer; scriptInfo] *)
      (Cps_builder.letcont sp "k_t12_sc_snd" [ "sc_fields" ]
         (* txInfo = HeadList sc_fields (Constr 0 [inputs; refInputs; outputs; fee; …]) *)
         (Cps_builder.letcont sp "k_t12_txinfo" [ "txinfo" ]
            (* txinfo → Pair(0, [inputs; refInputs; outputs; fee; …]) *)
            (Cps_builder.letcont sp "k_t12_ti_uc" [ "ti_pair" ]
               (* ti_pair → [inputs; refInputs; outputs; fee; …] *)
               (Cps_builder.letcont sp "k_t12_ti_snd" [ "ti_fields" ]
                  (* skip inputs → [refInputs; outputs; fee; …] *)
                  (Cps_builder.letcont sp "k_t12_skip_in" [ "after_inputs" ]
                     (* skip refInputs → [outputs; fee; …] *)
                     (Cps_builder.letcont sp "k_t12_skip_ref" [ "after_refins" ]
                        (* outputs = HeadList = Data (List Data of TxOut) *)
                        (Cps_builder.letcont sp "k_t12_outputs" [ "outputs" ]
                           (* outputs → unListData → raw List Data of TxOut *)
                           (Cps_builder.letcont sp "k_t12_outputs_unlist" [ "outputs_list" ]
                              (* head TxOut = Constr 0 [Address; Value; …] →
                                 Value (field 1) → Map Ada decode → have;
                                 accept iff need ≤ have. S1 real-shape port:
                                 the TxOut→Value→Ada projection is shared
                                 with the A1 FOR EACH walk below. *)
                              (Cps_builder.letcont sp "k_t12_txout" [ "txout" ]
                                 (project_txout_lovelace_into sp
                                    ~txout_var:"txout" ~k_have:"k_t12_lov"
                                    (Cps_builder.letcont sp "k_t12_le" [ "ok" ]
                                       (Cps_builder.if_ sp
                                          (Cps_builder.var sp "ok")
                                          (Cps_builder.halt sp
                                             (Cps_builder.unit sp))
                                          (Cps_builder.error sp
                                             reject_message))
                                       (Cps_builder.prim sp Cps_ast.PLte
                                          [
                                            Cps_builder.int sp need;
                                            Cps_builder.var sp "have";
                                          ]
                                          "k_t12_le")))
                                 (Cps_builder.prim sp Cps_ast.PHeadList
                                    [ Cps_builder.var sp "outputs_list" ]
                                    "k_t12_txout"))
                        (* outputs (Data (List Data of TxOut)) → unListData → raw List *)
                        (Cps_builder.prim sp Cps_ast.PUnListData
                           [ Cps_builder.var sp "outputs" ] "k_t12_outputs_unlist"))
                     (Cps_builder.prim sp Cps_ast.PHeadList
                        [ Cps_builder.var sp "after_refins" ] "k_t12_outputs"))
                  (Cps_builder.prim sp Cps_ast.PTailList
                     [ Cps_builder.var sp "after_inputs" ] "k_t12_skip_ref"))
               (Cps_builder.prim sp Cps_ast.PTailList
                  [ Cps_builder.var sp "ti_fields" ] "k_t12_skip_in"))
            (Cps_builder.prim sp Cps_ast.PSndPair
               [ Cps_builder.var sp "ti_pair" ] "k_t12_ti_snd"))
         (Cps_builder.prim sp Cps_ast.PUnConstrData
            [ Cps_builder.var sp "txinfo" ] "k_t12_ti_uc"))
      (Cps_builder.prim sp Cps_ast.PHeadList
         [ Cps_builder.var sp "sc_fields" ] "k_t12_txinfo"))
      (Cps_builder.prim sp Cps_ast.PSndPair
         [ Cps_builder.var sp "sc_pair" ] "k_t12_sc_snd"))
      (Cps_builder.prim sp Cps_ast.PUnConstrData
         [ Cps_builder.var sp "ctx" ] "k_t12_sc_uc")
  in
  Cps_builder.program ~name ~params:[ "ctx" ] ~body ()

(** Compile the residual Tx.Outputs program through the pure backend
    ([No_fields]) under an explicit purpose. Mirrors [compile_lovelace_outcome]
    but for the A1 outputs axis. On success [artifacts = Some _] and the UPLC
    text contains the projection builtins ([unConstrData]/[sndPair]/
    [headList]/[tailList]/[unIData]/[lessThanEqualsInteger]). *)
let compile_tx_outputs_outcome_with ?requested_optimization
    ?(reject_message = default_tx_outputs_reject_message) ~need
    ~(purpose : Cabol_kernel.Script_context.purpose) () : Compile.compile_outcome
  =
  let program = compile_tx_outputs_residual_cps ~reject_message ~need () in
  Compile.compile_from_cps ?requested_optimization (config_for "AdaBasic-residual-tx-outputs")
    (input_for_purpose ~purpose program)

(** BE-009 observational (T12): compile the Tx.Outputs residual then evaluate it
    against a ScriptContext [Data] blob via
    [Eval_reference.evaluate_validator_with_data].

    [need] is the integer lovelace amount the residual requires; the fixture's
    head-output lovelace is projected from the TxInfo outputs field at UPLC
    runtime. Accept (need ≤ projected) → unit success; reject (need > projected)
    → [Failure]. Returns both the compile outcome and the CEK result. *)
let compile_tx_outputs_outcome ?reject_message ~need ~purpose __p1 =
  compile_tx_outputs_outcome_with ?reject_message ~need ~purpose __p1

let eval_tx_outputs_residual_with ?requested_optimization ?(reject_message = default_tx_outputs_reject_message)
    ~need (fx : Cabol_kernel.Sc_fixture.t) :
    Compile.compile_outcome * Eval_reference.t =
  let out =
    compile_tx_outputs_outcome_with ?requested_optimization ~reject_message ~need
      ~purpose:(Cabol_kernel.Sc_fixture.purpose fx) ()
  in
  let ev =
    match out.artifacts with
    | None ->
        Eval_reference.Failure "AdaBasic Tx.Outputs residual compile failed"
    | Some arts ->
        let ctx = Cabol_kernel.Sc_fixture.to_script_context_data fx in
        Eval_reference.evaluate_validator_with_data arts ctx
  in
  (out, ev)


(* ========================================================================== *)
(* T12 A1 — FOR EACH residual: sum all Tx.Outputs lovelace from SC Data        *)
(* ========================================================================== *)


(** A1 residual: FOR EACH over TxInfo.outputs — recursive sum of each
    output's REAL V3 Value Ada ([project_txout_lovelace_into] decodes
    [Map CurrencySymbol (Map TokenName Integer)]) via Z combinator (not
    head-only). Every output is counted — duplicates too: unlike the shared
    backend fragment's [bounded_value_paid_to_at_least] (which filters by a
    beneficiary credential and Set-dedups identical outputs), this construct
    observes the total across ALL outputs. Accept iff sum ≥ [need]. *)
let eval_tx_outputs_residual ?reject_message ~need __p1 =
  eval_tx_outputs_residual_with ?reject_message ~need __p1

let compile_tx_outputs_foreach_cps
    ?(name = "AdaBasic-residual-tx-outputs-foreach")
    ?(reject_message = default_tx_outputs_foreach_reject_message) ~need () :
    Cps_ast.program =
  let sp = span_for name in
  let walk_body : Cps_ast.term =
    Cps_builder.letcont sp "k_a1fe_null" [ "is_nil" ]
      (Cps_builder.if_ sp (Cps_builder.var sp "is_nil")
         (Cps_builder.letcont sp "k_a1fe_ge" [ "ok" ]
            (Cps_builder.if_ sp (Cps_builder.var sp "ok")
               (Cps_builder.halt sp (Cps_builder.unit sp))
               (Cps_builder.error sp reject_message))
            (Cps_builder.prim sp Cps_ast.PLte
               [ Cps_builder.int sp need; Cps_builder.var sp "acc" ]
               "k_a1fe_ge"))
         (Cps_builder.letcont sp "k_a1fe_hd" [ "txout" ]
            (project_txout_lovelace_into sp ~txout_var:"txout" ~k_have:"k_a1fe_lov"
               (Cps_builder.letcont sp "k_a1fe_tl" [ "tl" ]
                  (Cps_builder.letcont sp "k_a1fe_add" [ "acc2" ]
                     (Cps_ast.TApp
                        ( Cps_ast.TVar "self",
                          [
                            Cps_builder.var sp "tl";
                            Cps_builder.var sp "acc2";
                          ] ))
                     (Cps_builder.prim sp Cps_ast.PAdd
                        [
                          Cps_builder.var sp "acc";
                          Cps_builder.var sp "have";
                        ]
                        "k_a1fe_add"))
                  (Cps_builder.prim sp Cps_ast.PTailList
                     [ Cps_builder.var sp "outs" ] "k_a1fe_tl")))
            (Cps_builder.prim sp Cps_ast.PHeadList
               [ Cps_builder.var sp "outs" ] "k_a1fe_hd")))
      (Cps_builder.prim sp Cps_ast.PNullList
         [ Cps_builder.var sp "outs" ] "k_a1fe_null")
  in
  let fix_term : Cps_ast.term =
    Cps_ast.TApp
      ( Cps_ast.TValue (Cps_ast.VBuiltin "fix"),
        [
          Cps_ast.TApp
            ( Cps_ast.TValue (Cps_ast.VBuiltin "lambda"),
              [
                Cps_ast.TVar "self";
                Cps_ast.TApp
                  ( Cps_ast.TValue (Cps_ast.VBuiltin "lambda"),
                    [
                      Cps_ast.TVar "outs";
                      Cps_ast.TApp
                        ( Cps_ast.TValue (Cps_ast.VBuiltin "lambda"),
                          [ Cps_ast.TVar "acc"; walk_body ] );
                    ] );
              ] );
        ] )
  in
  let body =
    Cps_builder.letcont sp "k_a1fe_sc_uc" [ "sc_pair" ]
      (Cps_builder.letcont sp "k_a1fe_sc_snd" [ "sc_fields" ]
         (Cps_builder.letcont sp "k_a1fe_txinfo" [ "txinfo" ]
            (Cps_builder.letcont sp "k_a1fe_ti_uc" [ "ti_pair" ]
               (Cps_builder.letcont sp "k_a1fe_ti_snd" [ "ti_fields" ]
                  (Cps_builder.letcont sp "k_a1fe_skip_in" [ "after_inputs" ]
                     (Cps_builder.letcont sp "k_a1fe_skip_ref" [ "after_refins" ]
                        (Cps_builder.letcont sp "k_a1fe_outputs" [ "outputs" ]
                           (Cps_builder.letcont sp "k_a1fe_unlist" [ "outs_list" ]
                              (Cps_ast.TLet
                                 ( "loop",
                                   fix_term,
                                   Cps_ast.TApp
                                     ( Cps_ast.TVar "loop",
                                       [
                                         Cps_builder.var sp "outs_list";
                                         Cps_builder.int sp 0;
                                       ] ) ))
                              (Cps_builder.prim sp Cps_ast.PUnListData
                                 [ Cps_builder.var sp "outputs" ]
                                 "k_a1fe_unlist"))
                           (Cps_builder.prim sp Cps_ast.PHeadList
                              [ Cps_builder.var sp "after_refins" ]
                              "k_a1fe_outputs"))
                        (Cps_builder.prim sp Cps_ast.PTailList
                           [ Cps_builder.var sp "after_inputs" ]
                           "k_a1fe_skip_ref"))
                     (Cps_builder.prim sp Cps_ast.PTailList
                        [ Cps_builder.var sp "ti_fields" ] "k_a1fe_skip_in"))
                  (Cps_builder.prim sp Cps_ast.PSndPair
                     [ Cps_builder.var sp "ti_pair" ] "k_a1fe_ti_snd"))
               (Cps_builder.prim sp Cps_ast.PUnConstrData
                  [ Cps_builder.var sp "txinfo" ] "k_a1fe_ti_uc"))
            (Cps_builder.prim sp Cps_ast.PHeadList
               [ Cps_builder.var sp "sc_fields" ] "k_a1fe_txinfo"))
         (Cps_builder.prim sp Cps_ast.PSndPair
            [ Cps_builder.var sp "sc_pair" ] "k_a1fe_sc_snd"))
      (Cps_builder.prim sp Cps_ast.PUnConstrData
         [ Cps_builder.var sp "ctx" ] "k_a1fe_sc_uc")
  in
  Cps_builder.program ~name ~params:[ "ctx" ] ~body ()

let compile_tx_outputs_foreach_outcome_with ?requested_optimization
    ?(reject_message = default_tx_outputs_foreach_reject_message) ~need
    ~(purpose : Cabol_kernel.Script_context.purpose) () : Compile.compile_outcome
  =
  let program =
    compile_tx_outputs_foreach_cps ~reject_message ~need ()
  in
  Compile.compile_from_cps ?requested_optimization (config_for "AdaBasic-residual-tx-outputs-foreach")
    (input_for_purpose ~purpose program)

(** A1 observational: FOR EACH sum over SC outputs via
    [evaluate_validator_with_data]. Multi-output fixtures → opposite CEK. *)
let compile_tx_outputs_foreach_outcome ?reject_message ~need ~purpose __p1 =
  compile_tx_outputs_foreach_outcome_with ?reject_message ~need ~purpose __p1

let eval_tx_outputs_foreach_sum_with ?requested_optimization
    ?(reject_message = default_tx_outputs_foreach_reject_message) ~need
    (ctx : Cabol_uplc.Uplc_ast.data) :
    Compile.compile_outcome * Eval_reference.t =
  let out =
    compile_tx_outputs_foreach_outcome_with ?requested_optimization ~reject_message ~need
      ~purpose:Cabol_kernel.Script_context.Spending ()
  in
  let ev =
    match out.artifacts with
    | None ->
        Eval_reference.Failure
          "AdaBasic Tx.Outputs FOR EACH residual compile failed"
    | Some arts -> Eval_reference.evaluate_validator_with_data arts ctx
  in
  (out, ev)

let eval_tx_outputs_foreach_sum ?reject_message ~need __p1 =
  eval_tx_outputs_foreach_sum_with ?reject_message ~need __p1

let eval_tx_outputs_foreach_sum_fx_with ?requested_optimization
    ?(reject_message = default_tx_outputs_foreach_reject_message) ~need
    ?output_lovelaces (fx : Cabol_kernel.Sc_fixture.t) :
    Compile.compile_outcome * Eval_reference.t =
  let ctx =
    Cabol_kernel.Sc_fixture.to_script_context_data ?output_lovelaces fx
  in
  eval_tx_outputs_foreach_sum_with ?requested_optimization ~reject_message ~need ctx

(* ========================================================================== *)
(* W11 (optional) — pluc ledger-cost measurement on residual UPLC             *)
(* ========================================================================== *)

(** Ledger execution cost reported by [pluc] (CPU steps + memory units).

    These are the Cardano execution units [pluc] reports via
    [--costs-stdout] — the metric CABOL performance is measured in (see the
    project README / [AGENTS.md] Performance Measurement). [None] fields when
    [pluc] is absent or the output could not be parsed. *)
let eval_tx_outputs_foreach_sum_fx ?reject_message ~need ?output_lovelaces __p1 =
  eval_tx_outputs_foreach_sum_fx_with ?reject_message ~need ?output_lovelaces __p1

type pluc_cost = {
  cpu : int option;
  mem : int option;
}

(** Is [pluc] on [PATH]? Honesty gate: cost measurement is only asserted when
    this is true — pluc-dependent tests skip (not fail) on machines without
    pluc, mirroring the PasCard [pluc_on_path] convention. *)
let pluc_on_path () : bool =
  Sys.command "command -v pluc >/dev/null 2>&1" = 0

(** Parse a [pluc] [--costs-stdout] line of the form
    [({cpu: 16100 | mem: 200})] into a [pluc_cost].

    Returns [{cpu = None; mem = None}] when the line does not match, so callers
    can distinguish "pluc ran but produced no costs" from a parse failure.
    Hand-rolled (no [Str] dependency) — scans for the [cpu:] / [mem:] markers
    and reads the following run of digits. *)
let parse_pluc_cost (line : string) : pluc_cost =
  let len = String.length line in
  (* Find the integer immediately following the marker [prefix] (e.g. "cpu:").
     Returns [Some n] when a run of ≥1 digits follows the marker, [None]
     otherwise. *)
  let find_int_after (prefix : string) : int option =
    let plen = String.length prefix in
    let rec scan i =
      if i + plen > len then None
      else if String.sub line i plen = prefix then begin
        let j = ref (i + plen) in
        while !j < len && (line.[!j] = ' ' || line.[!j] = '\t') do incr j done;
        let start = !j in
        while !j < len && line.[!j] >= '0' && line.[!j] <= '9' do incr j done;
        (* DEF-I-03: a >=19-digit pluc cost field overflows OCaml's int and
           [int_of_string] would raise [Failure], escaping the documented
           [pluc_cost] contract (None = unparsable, never an exception). *)
        if !j > start then int_of_string_opt (String.sub line start (!j - start))
        else None
      end
      else scan (i + 1)
    in
    scan 0
  in
  { cpu = find_int_after "cpu:"; mem = find_int_after "mem:" }

(** Measure the ledger cost of [uplc_text] via [pluc --costs-stdout].

    Writes the UPLC to a temp file, runs [pluc --costs-stdout], captures the
    trailing cost line, and parses it into a [pluc_cost]. Returns
    [Error] when [pluc] is missing, exits non-zero, or emits no cost line —
    callers must guard with [pluc_on_path]. Mirrors the PasCard
    [pluc_flat_encode] temp-file pattern (reimplemented under adabasic, not
    imported). *)
let pluc_cost_of_uplc (uplc_text : string) : (pluc_cost, string) result =
  let tmp_in = Filename.temp_file "adabasic_cost_" ".uplc" in
  let oc = open_out tmp_in in
  output_string oc uplc_text;
  close_out oc;
  let tmp_out = Filename.temp_file "adabasic_cost_" ".out" in
  let cmd =
    Printf.sprintf "pluc --costs-stdout %s > %s 2>/dev/null"
      (Filename.quote tmp_in) (Filename.quote tmp_out)
  in
  let rc = Sys.command cmd in
  let cost_opt =
    if Sys.file_exists tmp_out then (
      let ic = open_in tmp_out in
      let n = in_channel_length ic in
      let s = really_input_string ic n in
      close_in ic;
      (* The cost line is the last non-empty line: "({cpu: N | mem: N})". *)
      let lines = List.filter (fun l -> l <> "") (String.split_on_char '\n' s) in
      match List.rev lines with
      | last :: _ -> Some last
      | [] -> None)
    else None
  in
  (try Sys.remove tmp_in with _ -> ());
  (try Sys.remove tmp_out with _ -> ());
  match (rc, cost_opt) with
  | 0, Some line -> Ok (parse_pluc_cost line)
  | 0, None -> Error "pluc ran but emitted no cost line"
  | rc, _ ->
      Error
        (Printf.sprintf "pluc --costs-stdout failed (exit %d); ensure pluc on PATH"
           rc)

(** Measure the ledger cost of a residual compile outcome's UPLC via [pluc].
    [Error] when [artifacts = None] or [pluc] fails (see [pluc_cost_of_uplc]). *)
let pluc_cost_of_outcome (out : Compile.compile_outcome) :
    (pluc_cost, string) result =
  match out.artifacts with
  | None -> Error "no artifacts (compile failed before pluc)"
  | Some arts -> pluc_cost_of_uplc arts.uplc_text
