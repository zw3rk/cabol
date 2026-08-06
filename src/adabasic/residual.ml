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
    emit_source_map = true;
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
let compile_outcome ?(reject_message = default_reject_message) ~(threshold : int)
    (c : t) : Compile.compile_outcome =
  let program =
    compile_bounded_sum_residual ~reject_message ~threshold c
  in
  Compile.compile_from_cps (config_for c.name) (input_for program)

(** BE-009 observational: compile then [Eval_reference.evaluate_validator].

    Accept (sum ≥ threshold) → unit success; reject (sum < threshold) →
    Failure (the error term). This is the residual counterpart of
    [Basic_ir.evaluate_program]: the decision is made by the on-chain list
    walk, not a host fold. [reject_message] is threaded into the CPS error
    term so a [Residual_sum] IR node can carry its own message. *)
let evaluate ?(reject_message = default_reject_message) ~(threshold : int)
    (c : t) : Eval_reference.t =
  let out = compile_outcome ~reject_message ~threshold c in
  match out.artifacts with
  | None -> Eval_reference.Failure "AdaBasic residual compile failed before eval"
  | Some arts -> Eval_reference.evaluate_validator arts

(** Convenience: a named single-element fixture, mainly for smoke. *)
let singleton ~name ~x : t = { name; items = [ x ] }
