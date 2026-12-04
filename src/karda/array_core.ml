(** Karda ArrayCore host module — M3 prototype.

    Bulk algebra over keyed rows carrying [Cabol_kernel.Value.t]:
    [map] / [filter] / [group_by] / [reduce] plus monoidal aggregation
    ([sum_lovelace], [sum_values]). Two host proofs lower to the existing
    accept/reject CPS path under [Backend_input.No_fields]:

    - C05-shaped {e conservation}: total value in == total value out.
    - C02-shaped {e obligation}: an aggregated bag covers a required value.

    This is a host IR, not PasCard [Ast]/[Lower] and not a UPLC emitter —
    the compile path is the shared [Compile.compile_from_cps] smoke route. *)

open Cabol_kernel

(** {1 Row / table} *)

(** One keyed row: group key + sparse multi-asset [Value.t] payload. *)
type row = {
  key : string;
  value : Value.t;
}

type t = row list

let empty : t = []

let make_row ~(key : string) ~(value : Value.t) : row = { key; value }

(** Row carrying only lovelace. *)
let row_of_lovelace ~(key : string) ~(lovelace : int) : row =
  {
    key;
    value = Value.of_lovelace (Types.Lovelace.of_z (Z.of_int lovelace));
  }

(** Asset class from policy + token name strings (fixtures). *)
let asset_class ~(policy : string) ~(name : string) : Value.asset_class =
  {
    policy = Types.Policy_id.of_string policy;
    name = Types.Token_name.of_string name;
  }

(** Row with lovelace + optional non-ADA assets [(policy, name, amount)]. *)
let row_of_value ~(key : string) ~(lovelace : int)
    ?(assets : (string * string * int) list = []) () : row =
  let base =
    Value.of_lovelace (Types.Lovelace.of_z (Z.of_int lovelace))
  in
  let value =
    List.fold_left
      (fun v (policy, name, amt) ->
        let ac = asset_class ~policy ~name in
        let qty = Types.Token_amount.of_z (Z.of_int amt) in
        Value.add v (Value.singleton ac qty))
      base assets
  in
  { key; value }

(** Append a row to the end (preserves insertion order for map/filter/group). *)
let add (tbl : t) (r : row) : t = tbl @ [ r ]

(** {1 Bulk ops} *)

(** Map a pure row→row function across a table (order preserved). *)
let map (f : row -> row) (tbl : t) : t = List.map f tbl

(** Filter rows by a pure predicate (order preserved). *)
let filter (f : row -> bool) (tbl : t) : t = List.filter f tbl

(** Left fold over rows (ArrayCore reduce). *)
let reduce (f : 'acc -> row -> 'acc) (acc : 'acc) (tbl : t) : 'acc =
  List.fold_left f acc tbl

(** Group rows by a key extractor, preserving first-appearance order.

    Returns [(group_key, rows)] pairs in insertion order; each group's rows
    keep their original relative order. *)
let group_by (key_of : row -> string) (tbl : t) : (string * t) list =
  let rec insert acc grp =
    match acc with
    | [] -> [ (grp, []) ]
    | (g, rs) :: rest when String.equal g grp -> (g, rs) :: rest
    | other :: rest -> other :: insert rest grp
  in
  let rec push_front grp r acc =
    match acc with
    | [] -> [ (grp, [ r ]) ]
    | (g, rs) :: rest when String.equal g grp -> (g, r :: rs) :: rest
    | other :: rest -> other :: push_front grp r rest
  in
  let acc = ref [] in
  List.iter
    (fun r ->
      let k = key_of r in
      acc := (if List.mem_assoc k !acc then push_front k r !acc
              else insert !acc k |> push_front k r))
    tbl;
  (* Rows were pushed front-first; reverse each group to restore order. *)
  List.map (fun (k, rs) -> (k, List.rev rs)) !acc

(** Count rows. *)
let length (tbl : t) : int = List.length tbl

(** {1 Aggregation} *)

(** Sum lovelace across all rows (as [Z.t]). *)
let sum_lovelace (tbl : t) : Z.t =
  List.fold_left (fun z r -> Z.add z (Types.Lovelace.to_z (Value.lovelace r.value)))
    Z.zero tbl

(** Monoidal sum of all row values (lovelace + every asset class). *)
let sum_values (tbl : t) : Value.t =
  List.fold_left (fun acc r -> Value.add acc r.value) Value.zero tbl

(** Total quantity of one asset class across the table (as [Z.t]). *)
let sum_asset (ac : Value.asset_class) (tbl : t) : Z.t =
  List.fold_left
    (fun z r -> Z.add z (Types.Token_amount.to_z (Value.get r.value ac)))
    Z.zero tbl

(** Extract a row's lovelace as [int] (fixtures use small amounts). *)
let row_lovelace_int (r : row) : int =
  Z.to_int (Types.Lovelace.to_z (Value.lovelace r.value))

(** {1 Keyed lookup (KARD-1)}

    Tables are keyed rows; lookup is first-match / all-match by [row.key]
    (or a custom extractor). Missing keys are explicit [None] / empty list —
    no ambient null. *)

(** First row whose [key_of] equals [key], or [None]. Default key is
    [row.key]. *)
let lookup ?(key_of : row -> string = fun r -> r.key) ~(key : string) (tbl : t) :
    row option =
  List.find_opt (fun r -> String.equal (key_of r) key) tbl

(** All rows whose [key_of] equals [key], preserving table order. *)
let lookup_all ?(key_of : row -> string = fun r -> r.key) ~(key : string)
    (tbl : t) : t =
  List.filter (fun r -> String.equal (key_of r) key) tbl

(** Lovelace of the first matching row, or [None] if the key is absent. *)
let lookup_lovelace ?(key_of : row -> string = fun r -> r.key) ~(key : string)
    (tbl : t) : int option =
  match lookup ~key_of ~key tbl with
  | Some r -> Some (row_lovelace_int r)
  | None -> None

(** Full multi-asset [Value.t] of the first matching row, or [None].

    This is the keyed {b Value} lookup host: unlike [lookup_lovelace] (lovelace
    only), it returns the entire sparse multi-asset bag at [key], so a
    mint/payout example can read a recipient's token obligation — not just
    lovelace — off a keyed table. Missing key is explicit [None]. *)
let lookup_value ?(key_of : row -> string = fun r -> r.key) ~(key : string)
    (tbl : t) : Value.t option =
  match lookup ~key_of ~key tbl with
  | Some r -> Some r.value
  | None -> None

(** Amount of one asset class at [key], via [lookup_value], as [int] (or
    [None] when the key is absent). Used by the mint/payout residual to read a
    keyed token due off a multi-asset table. *)
let lookup_token_amount ?(key_of : row -> string = fun r -> r.key) ~(key : string)
    ~(asset_class : Value.asset_class) (tbl : t) : int option =
  match lookup_value ~key_of ~key tbl with
  | Some v ->
      Some (Z.to_int (Types.Token_amount.to_z (Value.get v asset_class)))
  | None -> None

(** {1 Host proofs: conservation (C05-shaped) / obligation (C02-shaped)} *)

(** C05 lovelace conservation: total lovelace in == total lovelace out. *)
let lovelace_conserved ~(inputs : t) ~(outputs : t) : bool =
  Z.equal (sum_lovelace inputs) (sum_lovelace outputs)

(** C05 full multi-asset conservation: aggregated value in == out. *)
let value_conserved ~(inputs : t) ~(outputs : t) : bool =
  Value.equal (sum_values inputs) (sum_values outputs)

(** C02 obligation: aggregated [bag] covers [required]. *)
let obligation_covered ~(bag : Value.t) ~(required : Value.t) : bool =
  Value.contains bag required

(** {1 Compile decision — accept/reject CPS via shared backend} *)

open Cabol_backend

let span_for (name : string) : Cps_builder.span =
  Cps_builder.synthetic_span ~filename:("karda:array_core:" ^ name) ()

let default_config () : Backend_config.t =
  let c = Backend_config.default () in
  {
    c with
    language_id = "karda";
    language_version = "0.0.0";
    compiler_version = "karda-array_core";
    deterministic_seed = "karda-array_core";
    (* KARD-4 fusion / residual bulk: emit source-map skeleton (audit-normal).
       Locs may be empty; map JSON is still present when artifacts succeed. *)
    emit_source_map = true;
  }

(** Shared accept/reject CPS builder used by both proofs. *)
let decision_program ~(name : string) ~(accept : bool) ~(reject_message : string)
    : Cabol_cps.Cps_ast.program =
  let sp = span_for name in
  let body =
    if accept then Cps_builder.halt sp (Cps_builder.unit sp)
    else Cps_builder.error sp reject_message
  in
  Cps_builder.program ~name ~params:[ "ctx" ] ~body:(Cabol_cps.Cps_ast.strip_locations body) ()

let compile_decision_with ?requested_optimization ?config ~(name : string) ~(accept : bool)
    ~(reject_message : string) () : Compile.compile_outcome =
  let config = Option.value config ~default:(default_config ()) in
  let program = decision_program ~name ~accept ~reject_message in
  let input : Backend_input.t =
    {
      program;
      source_files = [];
      field_strategy = No_fields;
      language_id = "karda";
      language_version = "0.0.0";
      purpose = Some Script_context.Spending;
      source_map_locs = None;
    }
  in
  Compile.compile_from_cps ?requested_optimization config input

(** Compile a C05-shaped conservation proof.

    [full] selects multi-asset [value_conserved] over lovelace-only. *)
let compile_decision ?config ~name ~accept ~reject_message __p1 =
  compile_decision_with ?config ~name ~accept ~reject_message __p1

let compile_conservation_decision_with ?requested_optimization ?config ?(full = false) ~(name : string)
    ~(inputs : t) ~(outputs : t) ~(reject_message : string) () :
    Compile.compile_outcome =
  let accept =
    if full then value_conserved ~inputs ~outputs
    else lovelace_conserved ~inputs ~outputs
  in
  compile_decision_with ?requested_optimization ?config ~name ~accept ~reject_message ()

(** Compile a C02-shaped obligation proof: [bag] must cover [required]. *)
let compile_conservation_decision ?config ?full ~name ~inputs ~outputs ~reject_message __p1 =
  compile_conservation_decision_with ?config ?full ~name ~inputs ~outputs ~reject_message __p1

let compile_obligation_decision_with ?requested_optimization ?config ~(name : string) ~(bag : Value.t)
    ~(required : Value.t) ~(reject_message : string) () :
    Compile.compile_outcome =
  let accept = obligation_covered ~bag ~required in
  compile_decision_with ?requested_optimization ?config ~name ~accept ~reject_message ()

(** {1 Non-host bulk residual — multi-step integer reduction (KARD-2)}

    Host may prepare a bounded integer list (N ≤ 8). The emitted CPS does
    residual [PAdd] chaining (identity-cont idiom) then residual [PLte]
    of [threshold ≤ sum]; accept/reject is [TIf] on that residual bool.
    This is deliberately stronger than [compile_decision] after a host fold. *)

let compile_obligation_decision ?config ~name ~bag ~required ~reject_message __p1 =
  compile_obligation_decision_with ?config ~name ~bag ~required ~reject_message __p1

open Cabol_cps

(* Name allocation is deliberately construction-local. The residual builders
   are pure from their callers' point of view: each public program builder
   creates one supply and threads it through its private helpers. A local ref
   is safe here because it never escapes one construction and is not shared
   between domains or interleaved builds. *)
let make_fresh_name = Array_live_impl.Residual_cps.make_fresh_name

(** Build a [List Data] of [IData] integers right-to-left: start from
    [PMkNilData] (empty list), then for each int (innermost-first) wrap with
    [PIData] (int→Data) + [PMkCons] (cons cell). [k_done] receives the variable
    name of the fully-built list. Shared by the W6 bulk-sum and W7
    filter-then-sum list-walk builders.

    Each [PMkCons] uses the literal continuation name ["l"] for the bound cons
    cell, which is then threaded as [tail_var] / passed to [k_done]. The
    continuation names for the empty list and each iData cell are freshened. *)
let build_int_list_data_with = Array_live_impl.Residual_cps.build_int_list_data_with

(** Host prep only: extract each row's lovelace as [int] (fixtures stay small). *)
let lovelace_amounts (tbl : t) : int list = List.map row_lovelace_int tbl

(** Bound for residual bulk lists (full unbounded UPLC fold still open). *)
let max_bulk_residual_n = 8

(** Build residual CPS: multi-step [PAdd] over [amounts], then
    [PLte threshold sum] → halt unit / [TError].

    [PLte t s] means [t ≤ s] i.e. sum reaches the threshold. Empty list
    sums to 0 (no [PAdd]). Singleton skips [PAdd] and residual-compares. *)
let bulk_sum_residual_program ~(name : string) ~(amounts : int list)
    ~(threshold : int) ~(reject_message : string) : Cps_ast.program =
  let n = List.length amounts in
  if n > max_bulk_residual_n then
    invalid_arg
      (Printf.sprintf
         "Array_core.bulk_sum_residual_program: N=%d exceeds bound %d" n
         max_bulk_residual_n);
  let sp = span_for name in
  let fresh_name = make_fresh_name () in
  let halt_ok = Cps_builder.halt sp (Cps_builder.unit sp) in
  let fail = Cps_builder.error sp reject_message in
  (* Residual [PLte threshold sum_term] under identity-cont, then TIf. *)
  let compare_sum (sum_term : Cps_ast.term) : Cps_ast.term =
    let k = fresh_name "k_le" in
    let r = fresh_name "r_le" in
    Cps_builder.letcont sp k [ r ]
      (Cps_builder.if_ sp (Cps_builder.var sp r) halt_ok fail)
      (Cps_builder.prim sp Cps_ast.PLte
         [ Cps_builder.int sp threshold; sum_term ]
         k)
  in
  (* Left-associated residual sum via chained identity-cont [PAdd]. *)
  let rec add_chain (acc : Cps_ast.term) (rest : int list) : Cps_ast.term =
    match rest with
    | [] -> compare_sum acc
    | n :: ns ->
        let k = fresh_name "k_add" in
        let r = fresh_name "r_add" in
        Cps_builder.letcont sp k [ r ]
          (add_chain (Cps_builder.var sp r) ns)
          (Cps_builder.prim sp Cps_ast.PAdd
             [ acc; Cps_builder.int sp n ]
             k)
  in
  let body =
    match amounts with
    | [] -> compare_sum (Cps_builder.int sp 0)
    | n0 :: rest -> add_chain (Cps_builder.int sp n0) rest
  in
  Cps_builder.program ~name ~params:[ "ctx" ] ~body:(Cabol_cps.Cps_ast.strip_locations body) ()

(** Compile residual bulk-sum threshold proof (not host-fold + bool). *)
let compile_bulk_sum_residual_with ?requested_optimization ?config ~(name : string) ~(amounts : int list)
    ~(threshold : int) ~(reject_message : string) () : Compile.compile_outcome =
  let config = Option.value config ~default:(default_config ()) in
  let program =
    bulk_sum_residual_program ~name ~amounts ~threshold ~reject_message
  in
  let input : Backend_input.t =
    {
      program;
      source_files = [];
      field_strategy = No_fields;
      language_id = "karda";
      language_version = "0.0.0";
      purpose = Some Script_context.Spending;
      source_map_locs = None;
    }
  in
  Compile.compile_from_cps ?requested_optimization config input

(** {1 KARD-1 — mint/payout example residual (keyed Value lookup host)}

    A self-contained mint/payout example: the {b due} for recipient [key] is
    read off a keyed table via the host [lookup_lovelace] / [lookup_value] (the
    KARD-1 keyed lookup host), and the {b paid} amounts are residual-folded
    ([PAdd] + [PLte] under [TIf]) and accepted iff the on-chain sum reaches the
    keyed due. This packages the KARD-1 example as one builder rather than
    leaving it inline in a test, and threads [Script_context.purpose] so the
    same example models a {b Minting} policy payout (not only Spending).

    The residual itself is the existing [bulk_sum_residual_program] (multi-step
    [PAdd] + [PLte threshold sum]); the KARD-1 contribution is the keyed-lookup
    host read of the threshold and the named, purpose-parameterised wrapper. *)

(** Build the KARD-1 mint/payout residual CPS: fold [paid_amounts] with
    residual [PAdd], then residual [PLte due sum] under [TIf]. The [due] is
    expected to come from a keyed [lookup_lovelace] read (the caller does the
    host lookup; this builder is pure CPS over the two int lists). *)
let compile_bulk_sum_residual ?config ~name ~amounts ~threshold ~reject_message __p1 =
  compile_bulk_sum_residual_with ?config ~name ~amounts ~threshold ~reject_message __p1

let mint_payout_residual_program ~(name : string) ~(key : string)
    ~(paid_amounts : int list) ~(due : int) ~(reject_message : string) :
    Cabol_cps.Cps_ast.program =
  bulk_sum_residual_program
    ~name:(Printf.sprintf "%s:mint-payout=%s" name key)
    ~amounts:paid_amounts ~threshold:due ~reject_message

(** Compile a KARD-1 mint/payout example residual. [due_tbl] + [key] select the
    keyed due via [lookup_lovelace] (the host keyed lookup); [paid_amounts] are
    the per-payment lovelace folded at UPLC runtime. [purpose] defaults to
    [Spending] but may be [Minting] to model a minting-policy payout. Raises
    [invalid_arg] when [key] is absent from [due_tbl]. *)
let compile_mint_payout_residual_with ?requested_optimization ?config ?(purpose : Script_context.purpose option =
                                             Some Script_context.Spending)
    ~(name : string) ~(key : string) ~(due_tbl : t) ~(paid_amounts : int list)
    ~(reject_message : string) () : Compile.compile_outcome =
  let due =
    match lookup_lovelace ~key due_tbl with
    | Some n -> n
    | None ->
        invalid_arg
          (Printf.sprintf
             "Array_core.compile_mint_payout_residual: key %S absent from due_tbl"
             key)
  in
  let config = Option.value config ~default:(default_config ()) in
  let program =
    mint_payout_residual_program ~name ~key ~paid_amounts ~due ~reject_message
  in
  let input : Backend_input.t =
    {
      program;
      source_files = [];
      field_strategy = No_fields;
      language_id = "karda";
      language_version = "0.0.0";
      purpose;
      source_map_locs = None;
    }
  in
  Compile.compile_from_cps ?requested_optimization config input

(** {1 W6 — list-walk bulk sum residual (NR-BULK-UPLC rung)}

    Stronger than [bulk_sum_residual_program]: instead of chaining integer
    constants with [PAdd] only, this builder first emits a real [List Data]
    via [PMkNilData] + [PIData] + [PMkCons], then folds it with unrolled
    [PHeadList] / [PTailList] / [PUnIData] / [PAdd], and finally residual-
    compares [PLte threshold sum] under [TIf]. The amount integers therefore
    travel through Plutus list Data on-chain (the NR-BULK-UPLC rung).

    Same bound as the int-chain residual: N ≤ [max_bulk_residual_n] = 8.
    The int-chain [bulk_sum_residual_program] is kept for compatibility;
    this list-walk builder is the W6 bar. Reimplemented under karda from
    the PasCard [Bound_coll.to_list_walk_sum_cps] pattern (read-only
    reference), not imported. *)

(** Build residual CPS: emit a fixed [List Data] of [IData] integers, walk
    it with head/tail/unI and accumulate with [PAdd], then residual-compare
    [PLte threshold sum] → halt unit / [TError].

    Empty [amounts] sums to 0 (the built empty list is walked zero times,
    so the threshold check runs against a literal [int 0]). N ≤
    [max_bulk_residual_n]. The walk is unrolled (no recursive letcont —
    codegen forbids a free recursive continuation). *)
let compile_mint_payout_residual ?config ?purpose ~name ~key ~due_tbl ~paid_amounts ~reject_message __p1 =
  compile_mint_payout_residual_with ?config ?purpose ~name ~key ~due_tbl ~paid_amounts ~reject_message __p1

let bulk_sum_list_walk_residual_program ~name ~amounts ~threshold ~reject_message =
  let sp = span_for name in
  let program = Array_live_impl.Residual_cps.bulk_sum_list_walk_residual_program
    ~max_bulk_residual_n ~sp ~threshold_sp:sp ~name ~amounts ~threshold ~reject_message in
  { program with body = Cabol_cps.Cps_ast.strip_locations program.body }

(** Compile a list-walk bulk-sum threshold proof (NR-BULK-UPLC rung).

    Same signature shape as [compile_bulk_sum_residual]; the emitted UPLC
    contains real list builtins ([mkNilData]/[iData]/[mkCons]/[headList]/
    [tailList]/[unIData]) plus the residual [PAdd] fold and [PLte] check. *)
let compile_bulk_sum_list_walk_residual_with ?requested_optimization ?config ~(name : string)
    ~(amounts : int list) ~(threshold : int) ~(reject_message : string) () :
    Compile.compile_outcome =
  let config = Option.value config ~default:(default_config ()) in
  let program =
    bulk_sum_list_walk_residual_program ~name ~amounts ~threshold
      ~reject_message
  in
  let input : Backend_input.t =
    {
      program;
      source_files = [];
      field_strategy = No_fields;
      language_id = "karda";
      language_version = "0.0.0";
      purpose = Some Script_context.Spending;
      source_map_locs = None;
    }
  in
  Compile.compile_from_cps ?requested_optimization config input

(** {1 W7 — residual filter-then-sum list walk (map/filter rung)}

    Stronger than the W6 [bulk_sum_list_walk_residual_program]: instead of
    unconditionally summing every walked element, this builder **filters on
    chain** — each element is compared against [min_keep] with residual
    [PLte min_keep i], and added to the accumulator only when it passes
    ([TIf] selects [PAdd acc i] vs. the old accumulator). The filter is real
    residual UPLC, not a host [List.filter] feeding an int chain. After the
    walk, a final residual [PLte threshold sum] selects accept/reject.

    Same [List Data] build (via [build_int_list_data]) and the same N ≤
    [max_bulk_residual_n] bound. The per-element [PLte min_keep] + [TIf] is
    the W7 bar — the filter bulk rung. *)

(** Build residual CPS: emit a fixed [List Data] of [IData] integers, walk
    it with head/tail/unI, **filter** each element against [min_keep]
    ([PLte min_keep i] → [TIf]: keep ⇒ add, drop ⇒ carry), then residual-
    compare [PLte threshold sum] → halt unit / [TError].

    [min_keep] is the inclusive lower bound for keeping an element: an
    element [x] is kept iff [min_keep ≤ x]. N ≤ [max_bulk_residual_n]. The
    walk is unrolled (no recursive letcont — codegen forbids a free
    recursive continuation). Empty [amounts] sums to 0 (empty list walked
    zero times) and the threshold check runs against a literal [int 0]. *)
let compile_bulk_sum_list_walk_residual ?config ~name ~amounts ~threshold ~reject_message __p1 =
  compile_bulk_sum_list_walk_residual_with ?config ~name ~amounts ~threshold ~reject_message __p1

let bulk_filter_sum_list_walk_residual_program ~(name : string)
    ~(amounts : int list) ~(min_keep : int) ~(threshold : int)
    ~(reject_message : string) : Cps_ast.program =
  let n = List.length amounts in
  if n > max_bulk_residual_n then
    invalid_arg
      (Printf.sprintf
         "Array_core.bulk_filter_sum_list_walk_residual_program: N=%d exceeds \
          bound %d"
         n max_bulk_residual_n);
  let sp = span_for name in
  let fresh_name = make_fresh_name () in
  let halt_ok = Cps_builder.halt sp (Cps_builder.unit sp) in
  let fail = Cps_builder.error sp reject_message in
  (* Residual [PLte threshold sum_var] under identity-cont, then TIf. *)
  let thr_check (sum_var : string) : Cps_ast.term =
    let k = fresh_name "k_le" in
    let r = fresh_name "r_le" in
    Cps_builder.letcont sp k [ r ]
      (Cps_builder.if_ sp (Cps_builder.var sp r) halt_ok fail)
      (Cps_builder.prim sp Cps_ast.PLte
         [ Cps_builder.int sp threshold; Cps_builder.var sp sum_var ]
         k)
  in
  (* After [List Data] is bound to [lst_var], unroll N head/tail/unI steps.
     Each step peels one IData element, unwraps it to an integer, and
     **filters**: [PLte min_keep i] under identity-cont → [keep] bool, then
     [TIf keep (PAdd acc i) acc]: the keep branch computes [acc+i] and
     proceeds; the drop branch carries [acc] unchanged. Both branches reach
     the next step, so dropped elements do not affect the running sum. *)
  let rec walk (lst_var : string) (acc_var : string) (remain : int) :
      Cps_ast.term =
    if remain = 0 then thr_check acc_var
    else
      let k_head = fresh_name "k_h" in
      let k_tail = fresh_name "k_t" in
      let k_uni = fresh_name "k_u" in
      let k_keep = fresh_name "k_kp" in
      let k_added = fresh_name "k_ad" in
      let hd = fresh_name "hd" in
      let tl = fresh_name "tl" in
      let i = fresh_name "i" in
      let keep = fresh_name "keep" in
      let acc2 = fresh_name "acc2" in
      Cps_builder.letcont sp k_head [ hd ]
        (Cps_builder.letcont sp k_tail [ tl ]
           (Cps_builder.letcont sp k_uni [ i ]
              (* Body of k_uni: bind k_keep (the filter continuation). *)
              (Cps_builder.letcont sp k_keep [ keep ]
                 (* Body of k_keep: TIf selects keep vs. drop. *)
                 (Cps_builder.if_ sp (Cps_builder.var sp keep)
                    (* keep: compute acc+i, bind [acc2], then walk the tail. *)
                    (Cps_builder.letcont sp k_added [ acc2 ]
                       (walk tl acc2 (remain - 1))
                       (Cps_builder.prim sp Cps_ast.PAdd
                          [ Cps_builder.var sp acc_var; Cps_builder.var sp i ]
                          k_added))
                    (* drop: carry [acc] unchanged, walk the tail. *)
                    (walk tl acc_var (remain - 1)))
                 (* Rest of k_keep: compute the keep bool, jump to k_keep. *)
                 (Cps_builder.prim sp Cps_ast.PLte
                    [ Cps_builder.int sp min_keep; Cps_builder.var sp i ]
                    k_keep))
              (* Rest of k_uni: unI the head Data, jump to k_uni. *)
              (Cps_builder.prim sp Cps_ast.PUnIData
                 [ Cps_builder.var sp hd ] k_uni))
           (Cps_builder.prim sp Cps_ast.PTailList
              [ Cps_builder.var sp lst_var ] k_tail))
        (Cps_builder.prim sp Cps_ast.PHeadList
           [ Cps_builder.var sp lst_var ] k_head)
  in
  (* Build [List Data] via the shared [build_int_list_data] helper, then walk
     it unrolled with the per-element filter. *)
  let body =
    build_int_list_data_with ~fresh_name sp amounts (fun list_var ->
        Cps_builder.let_ sp "acc0" (Cps_builder.int sp 0)
          (walk list_var "acc0" n))
  in
  Cps_builder.program ~name ~params:[ "ctx" ] ~body:(Cabol_cps.Cps_ast.strip_locations body) ()

(** Compile a residual filter-then-sum list-walk threshold proof (W7 rung).

    [min_keep] is the inclusive lower bound for keeping an element
    ([x] kept iff [min_keep ≤ x]); the filter is residual UPLC, not host
    [List.filter]. Same signature shape as [compile_bulk_sum_list_walk_residual]
    plus [min_keep]; the emitted UPLC contains list builtins, the per-element
    [lessThanEqualsInteger] filter, [ifThenElse], [addInteger], and the final
    threshold [lessThanEqualsInteger]. *)
let compile_bulk_filter_sum_list_walk_residual_with ?requested_optimization ?config ~(name : string)
    ~(amounts : int list) ~(min_keep : int) ~(threshold : int)
    ~(reject_message : string) () : Compile.compile_outcome =
  let config = Option.value config ~default:(default_config ()) in
  let program =
    bulk_filter_sum_list_walk_residual_program ~name ~amounts ~min_keep
      ~threshold ~reject_message
  in
  let input : Backend_input.t =
    {
      program;
      source_files = [];
      field_strategy = No_fields;
      language_id = "karda";
      language_version = "0.0.0";
      purpose = Some Script_context.Spending;
      source_map_locs = None;
    }
  in
  Compile.compile_from_cps ?requested_optimization config input

(** {1 W8 — residual-native tagged list walk (group rung, residual select)}

    Distinct from the W6 list-walk bulk sum and the W7 filter-then-sum: both
    of those sum (or filter-then-sum) a flat amount list whose contents the
    host has already pre-selected. The W8 rung is a **residual-native
    select**: the host emits a flat list of [(tag, amount)] pairs and the
    residual UPLC walks it, matching each pair's tag against a [want_tag]
    on chain with residual [PEq], and summing only the amounts whose tag
    matches. Group selection (which pool's total reaches the threshold) is
    therefore performed by residual UPLC, not by a host [group_pool] pick
    feeding a flat amount list.

    The [(tag, amount)] pairs are encoded as **alternating ints**
    ([tag0; amt0; tag1; amt1; …]) in one [List Data] of [IData]. This avoids
    [Constr]/[Pair] Data, because the CEK reference evaluator
    ([Eval_reference]) reduces saturated [MkPairData]/[ConstrData] but does
    not reduce saturated [PEqualsData]; the alternating-int encoding keeps
    the whole walk CEK-evaluable with the existing primops
    ([PMkNilData]/[PIData]/[PMkCons]/[PHeadList]/[PTailList]/[PUnIData]/
    [PEq]/[PAdd]/[PLte] + [TIf]). The walk is unrolled for
    pairs ≤ [max_bulk_residual_n] (same bound family). *)

(** Build a flat [List Data] of [IData] integers from an already-interleaved
    [tag0; amt0; tag1; amt1; …] list, right-to-left. This is the same shape as
    [build_int_list_data] (and would reuse it) but takes an explicit flat int
    list so the caller controls the interleaving. [k_done] receives the bound
    variable name of the fully-built list. *)

(** Build residual CPS: emit a flat [List Data] of alternating [IData] ints
    ([tag0; amt0; tag1; amt1; …]) and walk it pair-by-pair. For each pair:
    head (tag) + tail + head (amount) + tail; unwrap the tag with [PUnIData],
    compare [PEq want_tag tag] → [keep]; under [TIf], the keep branch adds the
    amount ([PAdd acc amt]) and the drop branch carries [acc]; both proceed to
    the next pair. A final residual [PLte threshold sum] selects accept/reject.

    [pairs] is [(tag, amount)] with [List.length pairs ≤ max_bulk_residual_n];
    [want_tag] is the tag the residual selects. Empty [pairs] sums to 0 (the
    empty list is walked zero times). The walk is unrolled — no recursive
    letcont (codegen forbids a free recursive continuation). *)
let compile_bulk_filter_sum_list_walk_residual ?config ~name ~amounts ~min_keep ~threshold ~reject_message __p1 =
  compile_bulk_filter_sum_list_walk_residual_with ?config ~name ~amounts ~min_keep ~threshold ~reject_message __p1

let tagged_sum_list_walk_residual_program ~name ~pairs ~want_tag ~threshold ~reject_message =
  let sp = span_for name in
  let program = Array_live_impl.Residual_cps.tagged_sum_list_walk_residual_program
    ~max_bulk_residual_n ~sp ~projection_sp:sp ~filter_sp:sp ~sum_sp:sp
    ~threshold_sp:sp ~name ~pairs ~want_tag ~threshold ~reject_message in
  { program with body = Cabol_cps.Cps_ast.strip_locations program.body }

(** Compile a residual-native tagged list-walk threshold proof (W8 rung).

    [pairs] is [(tag, amount)] with [List.length pairs ≤ max_bulk_residual_n];
    [want_tag] is the tag the residual UPLC selects on chain. The emitted UPLC
    contains the list builtins, the per-pair [equalsInteger] tag match,
    [ifThenElse], [addInteger], and the final threshold [lessThanEqualsInteger].
    This is the residual-native group-select path: the host does NOT pick the
    pool — the residual walks the tagged list and selects the matching tag. *)
let compile_tagged_sum_list_walk_residual_with ?requested_optimization ?config ~(name : string)
    ~(pairs : (int * int) list) ~(want_tag : int) ~(threshold : int)
    ~(reject_message : string) () : Compile.compile_outcome =
  let config = Option.value config ~default:(default_config ()) in
  let program =
    tagged_sum_list_walk_residual_program ~name ~pairs ~want_tag ~threshold
      ~reject_message
  in
  let input : Backend_input.t =
    {
      program;
      source_files = [];
      field_strategy = No_fields;
      language_id = "karda";
      language_version = "0.0.0";
      purpose = Some Script_context.Spending;
      source_map_locs = None;
    }
  in
  Compile.compile_from_cps ?requested_optimization config input

(** {1 W9 — residual map-then-sum list walk (transform rung)}

    Distinct from the W6 list-walk bulk sum (sum every walked element), the
    W7 filter-then-sum (keep/drop each element), and the W8 tagged select
    (match a tag on chain): the W9 rung **transforms each walked element on
    chain** with a residual map function before summing. The host emits a
    [List Data] of [IData] integers and the residual UPLC walks it, maps each
    element with residual [PAdd] (either [f(x) = x + delta] or [f(x) = x + x]),
    accumulates the mapped values with [PAdd] into the running sum, and finally
    residual-compares [PLte threshold sum] under [TIf]. The map is real
    residual UPLC, not host [List.map] feeding an int chain.

    Same [List Data] build (via [build_int_list_data]) and the same N ≤
    [max_bulk_residual_n] bound. The per-element map [PAdd] is the W9 bar —
    the transform-each rung. *)

(** Residual map function applied to each walked element on chain.
    - [Map_add_delta delta]: residual [f(x) = x + delta] via [PAdd x delta].
    - [Map_double]: residual [f(x) = x + x] via [PAdd x x] (no host multiply). *)
let compile_tagged_sum_list_walk_residual ?config ~name ~pairs ~want_tag ~threshold ~reject_message __p1 =
  compile_tagged_sum_list_walk_residual_with ?config ~name ~pairs ~want_tag ~threshold ~reject_message __p1

type map_mode =
  | Map_add_delta of int
  | Map_double

(** Build residual CPS: emit a fixed [List Data] of [IData] integers, walk it
    with head/tail/unI, **map** each element with residual [PAdd] (per
    [map_mode]), accumulate the mapped values with [PAdd] into [acc], then
    residual-compare [PLte threshold sum] → halt unit / [TError].

    N ≤ [max_bulk_residual_n]. Empty [amounts] maps+sums to 0 (the empty list
    is walked zero times); the threshold check runs against a literal [int 0].
    The walk is unrolled (no recursive letcont — codegen forbids a free
    recursive continuation). *)
let bulk_map_sum_list_walk_residual_program ~(name : string)
    ~(amounts : int list) ~(mode : map_mode) ~(threshold : int)
    ~(reject_message : string) : Cps_ast.program =
  let n = List.length amounts in
  if n > max_bulk_residual_n then
    invalid_arg
      (Printf.sprintf
         "Array_core.bulk_map_sum_list_walk_residual_program: N=%d exceeds \
          bound %d"
         n max_bulk_residual_n);
  let sp = span_for name in
  let fresh_name = make_fresh_name () in
  let halt_ok = Cps_builder.halt sp (Cps_builder.unit sp) in
  let fail = Cps_builder.error sp reject_message in
  (* Residual [PLte threshold sum_var] under identity-cont, then TIf. *)
  let thr_check (sum_var : string) : Cps_ast.term =
    let k = fresh_name "k_mle" in
    let r = fresh_name "r_mle" in
    Cps_builder.letcont sp k [ r ]
      (Cps_builder.if_ sp (Cps_builder.var sp r) halt_ok fail)
      (Cps_builder.prim sp Cps_ast.PLte
         [ Cps_builder.int sp threshold; Cps_builder.var sp sum_var ]
         k)
  in
  (* Residual map of element [i_var] → [k_mapped], per [mode]. Both modes are
     a single [PAdd]; [Map_double] reuses [i_var] as both operands. *)
  let map_step (i_var : string) (k_mapped : string) : Cps_ast.term =
    match mode with
    | Map_add_delta delta ->
        Cps_builder.prim sp Cps_ast.PAdd
          [ Cps_builder.var sp i_var; Cps_builder.int sp delta ]
          k_mapped
    | Map_double ->
        Cps_builder.prim sp Cps_ast.PAdd
          [ Cps_builder.var sp i_var; Cps_builder.var sp i_var ]
          k_mapped
  in
  (* After [List Data] is bound to [lst_var], unroll N head/tail/unI/map/add
     steps. Each step peels one IData element, unwraps it to [i], maps it to
     [mapped], and adds [mapped] onto [acc_var]. *)
  let rec walk (lst_var : string) (acc_var : string) (remain : int) :
      Cps_ast.term =
    if remain = 0 then thr_check acc_var
    else
      let k_head = fresh_name "k_mh" in
      let k_tail = fresh_name "k_mt" in
      let k_uni = fresh_name "k_mu" in
      let k_map = fresh_name "k_mm" in
      let k_add = fresh_name "k_ma" in
      let hd = fresh_name "mhd" in
      let tl = fresh_name "mtl" in
      let i = fresh_name "mi" in
      let mapped = fresh_name "mapped" in
      let acc2 = fresh_name "macc" in
      Cps_builder.letcont sp k_head [ hd ]
        (Cps_builder.letcont sp k_tail [ tl ]
           (Cps_builder.letcont sp k_uni [ i ]
              (Cps_builder.letcont sp k_map [ mapped ]
                 (Cps_builder.letcont sp k_add [ acc2 ]
                    (walk tl acc2 (remain - 1))
                    (Cps_builder.prim sp Cps_ast.PAdd
                       [ Cps_builder.var sp acc_var;
                         Cps_builder.var sp mapped ]
                       k_add))
                 (map_step i k_map))
              (Cps_builder.prim sp Cps_ast.PUnIData
                 [ Cps_builder.var sp hd ] k_uni))
           (Cps_builder.prim sp Cps_ast.PTailList
              [ Cps_builder.var sp lst_var ] k_tail))
        (Cps_builder.prim sp Cps_ast.PHeadList
           [ Cps_builder.var sp lst_var ] k_head)
  in
  (* Build [List Data] via the shared [build_int_list_data] helper, then walk
     it unrolled with the per-element map. *)
  let body =
    build_int_list_data_with ~fresh_name sp amounts (fun list_var ->
        Cps_builder.let_ sp "macc0" (Cps_builder.int sp 0)
          (walk list_var "macc0" n))
  in
  Cps_builder.program ~name ~params:[ "ctx" ] ~body:(Cabol_cps.Cps_ast.strip_locations body) ()

(** Compile a residual map-then-sum list-walk threshold proof (W9 rung).

    [mode] selects the residual map applied per element
    ([Map_add_delta delta] or [Map_double]); the map is residual UPLC, not
    host [List.map]. Same signature shape as
    [compile_bulk_sum_list_walk_residual] plus [mode]; the emitted UPLC
    contains the list builtins ([mkNilData]/[iData]/[mkCons]/[headList]/
    [tailList]/[unIData]), the per-element map [addInteger] (and a second
    [addInteger] to fold into the accumulator), and the final threshold
    [lessThanEqualsInteger]. *)
let compile_bulk_map_sum_list_walk_residual_with ?requested_optimization ?config ~(name : string)
    ~(amounts : int list) ~(mode : map_mode) ~(threshold : int)
    ~(reject_message : string) () : Compile.compile_outcome =
  let config = Option.value config ~default:(default_config ()) in
  let program =
    bulk_map_sum_list_walk_residual_program ~name ~amounts ~mode ~threshold
      ~reject_message
  in
  let input : Backend_input.t =
    {
      program;
      source_files = [];
      field_strategy = No_fields;
      language_id = "karda";
      language_version = "0.0.0";
      purpose = Some Script_context.Spending;
      source_map_locs = None;
    }
  in
  Compile.compile_from_cps ?requested_optimization config input

(** {1 W10 — residual filter+map fusion list walk (fusion rung)}

    Fuses the W7 filter and the W9 map into a single unrolled list walk:
    each walked element is first **filtered on chain** ([PLte min_keep i] →
    [keep] bool), and on the keep branch it is **mapped on chain** with
    residual [PAdd] (per [map_mode]) before the mapped value is folded into
    the accumulator with a second [PAdd]. The drop branch carries [acc]
    unchanged. After the walk, a final residual [PLte threshold sum] selects
    accept/reject. Both the filter and the map are real residual UPLC, not
    host [List.filter] + [List.map] feeding an int chain — this is the
    fusion rung the W7/W9 notes call out as a future step.

    Same [List Data] build (via [build_int_list_data]) and the same N ≤
    [max_bulk_residual_n] bound. The per-element [PLte] + map [PAdd] +
    accumulator [PAdd] is the W10 bar. *)

(** Build residual CPS: emit a fixed [List Data] of [IData] integers, walk it
    with head/tail/unI, and for each element **filter then map on chain**:
    [PLte min_keep i] → [keep] bool ([TIf] keep/drop); on keep, map [i] with
    residual [PAdd] (per [map_mode]) → [mapped], then [PAdd acc mapped] into
    the running sum; on drop, carry [acc] unchanged. Finally residual-compare
    [PLte threshold sum] → halt unit / [TError].

    [min_keep] is the inclusive lower bound for keeping an element
    ([x] kept iff [min_keep ≤ x]). N ≤ [max_bulk_residual_n]. Empty
    [amounts] filters+maps+sums to 0 (the empty list is walked zero times);
    the threshold check runs against a literal [int 0]. The walk is unrolled
    (no recursive letcont — codegen forbids a free recursive continuation). *)
let compile_bulk_map_sum_list_walk_residual ?config ~name ~amounts ~mode ~threshold ~reject_message __p1 =
  compile_bulk_map_sum_list_walk_residual_with ?config ~name ~amounts ~mode ~threshold ~reject_message __p1

let bulk_filter_map_sum_list_walk_residual_program ~(name : string)
    ~(amounts : int list) ~(min_keep : int) ~(mode : map_mode)
    ~(threshold : int) ~(reject_message : string) : Cps_ast.program =
  let n = List.length amounts in
  if n > max_bulk_residual_n then
    invalid_arg
      (Printf.sprintf
         "Array_core.bulk_filter_map_sum_list_walk_residual_program: N=%d \
          exceeds bound %d"
         n max_bulk_residual_n);
  let sp = span_for name in
  let fresh_name = make_fresh_name () in
  let halt_ok = Cps_builder.halt sp (Cps_builder.unit sp) in
  let fail = Cps_builder.error sp reject_message in
  (* Residual [PLte threshold sum_var] under identity-cont, then TIf. *)
  let thr_check (sum_var : string) : Cps_ast.term =
    let k = fresh_name "k_fle" in
    let r = fresh_name "r_fle" in
    Cps_builder.letcont sp k [ r ]
      (Cps_builder.if_ sp (Cps_builder.var sp r) halt_ok fail)
      (Cps_builder.prim sp Cps_ast.PLte
         [ Cps_builder.int sp threshold; Cps_builder.var sp sum_var ]
         k)
  in
  (* Residual map of element [i_var] → [k_mapped], per [mode]. Both modes are
     a single [PAdd]; [Map_double] reuses [i_var] as both operands. *)
  let map_step (i_var : string) (k_mapped : string) : Cps_ast.term =
    match mode with
    | Map_add_delta delta ->
        Cps_builder.prim sp Cps_ast.PAdd
          [ Cps_builder.var sp i_var; Cps_builder.int sp delta ]
          k_mapped
    | Map_double ->
        Cps_builder.prim sp Cps_ast.PAdd
          [ Cps_builder.var sp i_var; Cps_builder.var sp i_var ]
          k_mapped
  in
  (* After [List Data] is bound to [lst_var], unroll N head/tail/unI/filter/map/
     add steps. Each step peels one IData element, unwraps it to [i], filters
     it ([PLte min_keep i] → [keep]), and on keep maps it ([PAdd] → [mapped])
     and folds [mapped] into [acc]; on drop, carries [acc]. *)
  let rec walk (lst_var : string) (acc_var : string) (remain : int) :
      Cps_ast.term =
    if remain = 0 then thr_check acc_var
    else
      let k_head = fresh_name "k_fh" in
      let k_tail = fresh_name "k_ft" in
      let k_uni = fresh_name "k_fu" in
      let k_keep = fresh_name "k_fk" in
      let k_map = fresh_name "k_fm" in
      let k_add = fresh_name "k_fa" in
      let hd = fresh_name "fhd" in
      let tl = fresh_name "ftl" in
      let i = fresh_name "fi" in
      let keep = fresh_name "fkeep" in
      let mapped = fresh_name "fmapped" in
      let acc2 = fresh_name "facc" in
      Cps_builder.letcont sp k_head [ hd ]
        (Cps_builder.letcont sp k_tail [ tl ]
           (Cps_builder.letcont sp k_uni [ i ]
              (* Body of k_uni: bind k_keep (the filter continuation). *)
              (Cps_builder.letcont sp k_keep [ keep ]
                 (* Body of k_keep: TIf selects keep vs. drop. *)
                 (Cps_builder.if_ sp (Cps_builder.var sp keep)
                    (* keep: map [i] → [mapped], then add onto [acc], then walk. *)
                    (Cps_builder.letcont sp k_map [ mapped ]
                       (Cps_builder.letcont sp k_add [ acc2 ]
                          (walk tl acc2 (remain - 1))
                          (Cps_builder.prim sp Cps_ast.PAdd
                             [ Cps_builder.var sp acc_var;
                               Cps_builder.var sp mapped ]
                             k_add))
                       (map_step i k_map))
                    (* drop: carry [acc] unchanged, walk the tail. *)
                    (walk tl acc_var (remain - 1)))
                 (* Rest of k_keep: compute the keep bool, jump to k_keep. *)
                 (Cps_builder.prim sp Cps_ast.PLte
                    [ Cps_builder.int sp min_keep; Cps_builder.var sp i ]
                    k_keep))
              (* Rest of k_uni: unI the head Data, jump to k_uni. *)
              (Cps_builder.prim sp Cps_ast.PUnIData
                 [ Cps_builder.var sp hd ] k_uni))
           (Cps_builder.prim sp Cps_ast.PTailList
              [ Cps_builder.var sp lst_var ] k_tail))
        (Cps_builder.prim sp Cps_ast.PHeadList
           [ Cps_builder.var sp lst_var ] k_head)
  in
  (* Build [List Data] via the shared [build_int_list_data] helper, then walk
     it unrolled with the per-element filter+map fusion. *)
  let body =
    build_int_list_data_with ~fresh_name sp amounts (fun list_var ->
        Cps_builder.let_ sp "facc0" (Cps_builder.int sp 0)
          (walk list_var "facc0" n))
  in
  Cps_builder.program ~name ~params:[ "ctx" ] ~body:(Cabol_cps.Cps_ast.strip_locations body) ()

(** Compile a residual filter+map fusion list-walk threshold proof (W10 rung).

    [min_keep] is the inclusive lower bound for keeping an element
    ([x] kept iff [min_keep ≤ x]); the filter is residual UPLC, not host
    [List.filter]. [mode] selects the residual map applied to each kept
    element ([Map_add_delta delta] or [Map_double]); the map is residual UPLC,
    not host [List.map]. The emitted UPLC contains the list builtins
    ([mkNilData]/[iData]/[mkCons]/[headList]/[tailList]/[unIData]), the
    per-element filter [lessThanEqualsInteger], [ifThenElse], the per-element
    map [addInteger], a second [addInteger] to fold into the accumulator, and
    the final threshold [lessThanEqualsInteger].

    Programmatic Array_core has no parsed source, so the map is unavailable
    rather than a fabricated [karda:fusion:<name>] table. *)
let compile_bulk_filter_map_sum_list_walk_residual_with ?requested_optimization ?config ~(name : string)
    ~(amounts : int list) ~(min_keep : int) ~(mode : map_mode)
    ~(threshold : int) ~(reject_message : string) () : Compile.compile_outcome =
  let config = Option.value config ~default:(default_config ()) in
  let config = { config with emit_source_map = false } in
  let program =
    bulk_filter_map_sum_list_walk_residual_program ~name ~amounts ~min_keep
      ~mode ~threshold ~reject_message
  in
  let input : Backend_input.t =
    {
      program;
      source_files = [];
      field_strategy = No_fields;
      language_id = "karda";
      language_version = "0.0.0";
      purpose = Some Script_context.Spending;
      source_map_locs = None;
    }
  in
  Compile.compile_from_cps ?requested_optimization config input

(** {1 W11 — table→list-walk residual bridge (table bulk rung)}

    Host extracts each row's lovelace as [int] (via [lovelace_amounts]) into
    a fixed [int list] — the only host step — then the residual UPLC is the
    **same** [List Data] walk as the W6 list-walk bulk sum. The threshold
    check therefore runs over a real on-chain sum of table-derived amounts,
    not a host-computed [Z.t] feeding [compile_decision]. This is the
    documented table→residual bridge; the residual is the existing W6
    list-walk sum, not a new fold. Same N ≤ [max_bulk_residual_n] bound. *)

(** Build a W11 table→list-walk residual CPS program: read [table]'s row
    lovelace amounts on the host into a bounded [int list]
    ([lovelace_amounts]), then delegate to the W6
    [bulk_sum_list_walk_residual_program] over that list. The residual UPLC
    is therefore the real W6 [List Data] walk (not a host fold +
    [compile_decision]). Raises [invalid_arg] when the table has more than
    [max_bulk_residual_n] rows (the bound is enforced by the delegated
    builder). *)
let compile_bulk_filter_map_sum_list_walk_residual ?config ~name ~amounts ~min_keep ~mode ~threshold ~reject_message __p1 =
  compile_bulk_filter_map_sum_list_walk_residual_with ?config ~name ~amounts ~min_keep ~mode ~threshold ~reject_message __p1

let table_sum_list_walk_residual_program ~(name : string) ~(table : t)
    ~(threshold : int) ~(reject_message : string) : Cps_ast.program =
  let amounts = lovelace_amounts table in
  bulk_sum_list_walk_residual_program ~name ~amounts ~threshold
    ~reject_message

(** Compile a W11 table→list-walk residual threshold proof. Host reads the
    table's row lovelace amounts (pure OCaml, via [lovelace_amounts]); the
    residual UPLC is the W6 list-walk bulk sum ([mkNilData]/[iData]/
    [mkCons]/[headList]/[tailList]/[unIData]/[addInteger] + residual
    [lessThanEqualsInteger] under [ifThenElse]). Not a host [sum_lovelace]
    + [compile_decision] bool. *)
let compile_table_sum_list_walk_residual_with ?requested_optimization ?config ~(name : string) ~(table : t)
    ~(threshold : int) ~(reject_message : string) () :
    Compile.compile_outcome =
  let config = Option.value config ~default:(default_config ()) in
  let program =
    table_sum_list_walk_residual_program ~name ~table ~threshold
      ~reject_message
  in
  let input : Backend_input.t =
    {
      program;
      source_files = [];
      field_strategy = No_fields;
      language_id = "karda";
      language_version = "0.0.0";
      purpose = Some Script_context.Spending;
      source_map_locs = None;
    }
  in
  Compile.compile_from_cps ?requested_optimization config input

(** {1 W14 — residual scan-then-threshold list walk (scan rung, KARD-5)}

    Distinct from the W6 list-walk bulk sum (which checks only the {b final}
    sum against the threshold): this builder walks [amounts] left-to-right
    maintaining a running {b prefix sum}, and accepts as soon as {b any
    non-empty prefix sum} reaches [threshold] (scan-then-threshold / "first
    cumulative hit"). The per-step prefix check is real residual UPLC — a
    [PLte threshold prefix] at each step — and the walk short-circuits to
    [halt unit] on the first prefix that hits; if no prefix hits, it walks
    the whole list and rejects.

    This is a genuinely different decision shape than W6: with negative
    amounts a mid-list prefix can hit the threshold while the final sum falls
    short — W6 (final-only) rejects, W14 (some-prefix) accepts. The residual
    therefore proves a scan, not a host-precomputed bool: the on-chain
    outcome is the runtime result of walking [amounts], never a host
    [compile_decision] of a precomputed accept bool.

    Same [List Data] build (via [build_int_list_data]) and the same N ≤
    [max_bulk_residual_n] bound. The per-step [PAdd] (running prefix) +
    per-step [PLte threshold prefix] under [TIf] is the W14 bar — the
    scan-then-threshold rung. Full higher-rank ArrayCore scan kernels remain
    OPEN (KARD-5). *)

(** Build residual CPS: emit a fixed [List Data] of [IData] integers, walk it
    with head/tail/unI, and at each step compute the running {b prefix sum}
    ([PAdd acc i]) then check [PLte threshold prefix] (threshold ≤ prefix).
    On the first prefix that satisfies the threshold, short-circuit to
    [halt unit] (accept); otherwise continue the scan on the tail with the new
    prefix as the accumulator. If the walk completes with no prefix hitting,
    [TError reject_message].

    Prefixes are the {b non-empty} prefix sums [s_k = a_0+…+a_{k-1}] for
    [k ≥ 1]; the initial accumulator is [0] and is {b not} checked before the
    first element. Empty [amounts] therefore has no non-empty prefix and
    always rejects (zero walk steps, no per-step [PLte]). N ≤
    [max_bulk_residual_n]. The walk is unrolled (no recursive letcont —
    codegen forbids a free recursive continuation). *)
let compile_table_sum_list_walk_residual ?config ~name ~table ~threshold ~reject_message __p1 =
  compile_table_sum_list_walk_residual_with ?config ~name ~table ~threshold ~reject_message __p1

let bulk_scan_sum_list_walk_residual_program ~(name : string) ~(amounts : int list)
    ~(threshold : int) ~(reject_message : string) : Cps_ast.program =
  let n = List.length amounts in
  if n > max_bulk_residual_n then
    invalid_arg
      (Printf.sprintf
         "Array_core.bulk_scan_sum_list_walk_residual_program: N=%d exceeds \
          bound %d"
         n max_bulk_residual_n);
  let sp = span_for name in
  let fresh_name = make_fresh_name () in
  let halt_ok = Cps_builder.halt sp (Cps_builder.unit sp) in
  let fail = Cps_builder.error sp reject_message in
  (* After [List Data] is bound to [lst_var], unroll N head/tail/unI/prefix/
     check steps. Each step peels one IData element, unwraps it to [i], forms
     the running prefix [prefix = acc + i] with [PAdd], and checks
     [PLte threshold prefix] (threshold ≤ prefix): on hit, short-circuit to
     [halt_ok]; on miss, continue the scan on the tail with [prefix] as the
     new accumulator. *)
  let rec walk (lst_var : string) (acc_var : string) (remain : int) :
      Cps_ast.term =
    if remain = 0 then fail
    else
      let k_head = fresh_name "k_sh" in
      let k_tail = fresh_name "k_st" in
      let k_uni = fresh_name "k_su" in
      let k_prefix = fresh_name "k_sp" in
      let k_reached = fresh_name "k_sr" in
      let hd = fresh_name "shd" in
      let tl = fresh_name "stl" in
      let i = fresh_name "si" in
      let prefix = fresh_name "sprefix" in
      let reached = fresh_name "sreached" in
      Cps_builder.letcont sp k_head [ hd ]
        (Cps_builder.letcont sp k_tail [ tl ]
           (Cps_builder.letcont sp k_uni [ i ]
              (Cps_builder.letcont sp k_prefix [ prefix ]
                 (Cps_builder.letcont sp k_reached [ reached ]
                    (* On first prefix hit, short-circuit accept; else scan on. *)
                    (Cps_builder.if_ sp (Cps_builder.var sp reached) halt_ok
                       (walk tl prefix (remain - 1)))
                    (* Per-step prefix threshold check: PLte threshold prefix. *)
                    (Cps_builder.prim sp Cps_ast.PLte
                       [ Cps_builder.int sp threshold;
                         Cps_builder.var sp prefix ]
                       k_reached))
                 (* Running prefix sum: prefix = acc + i. *)
                 (Cps_builder.prim sp Cps_ast.PAdd
                    [ Cps_builder.var sp acc_var; Cps_builder.var sp i ]
                    k_prefix))
              (* Unwrap the head Data → integer. *)
              (Cps_builder.prim sp Cps_ast.PUnIData
                 [ Cps_builder.var sp hd ] k_uni))
           (* Peel the tail. *)
           (Cps_builder.prim sp Cps_ast.PTailList
              [ Cps_builder.var sp lst_var ] k_tail))
        (* Peel the head. *)
        (Cps_builder.prim sp Cps_ast.PHeadList
           [ Cps_builder.var sp lst_var ] k_head)
  in
  (* Build [List Data] via the shared [build_int_list_data] helper, then scan
     it unrolled with the per-step prefix check. The initial accumulator is
     the literal [0]; the first prefix is [0 + a_0 = a_0]. *)
  let body =
    build_int_list_data_with ~fresh_name sp amounts (fun list_var ->
        Cps_builder.let_ sp "sacc0" (Cps_builder.int sp 0)
          (walk list_var "sacc0" n))
  in
  Cps_builder.program ~name ~params:[ "ctx" ] ~body:(Cabol_cps.Cps_ast.strip_locations body) ()

(** Compile a residual scan-then-threshold list-walk proof (W14 rung).

    The residual walks [amounts] left-to-right, maintaining a running prefix
    sum, and accepts iff {b some non-empty prefix sum} reaches [threshold]
    (short-circuits on the first hit). Empty [amounts] always rejects. The
    emitted UPLC contains the list builtins ([mkNilData]/[iData]/[mkCons]/
    [headList]/[tailList]/[unIData]), a per-step [addInteger] (running
    prefix), a per-step [lessThanEqualsInteger] (prefix threshold check),
    and [ifThenElse]. Not a host [compile_decision] bool: the outcome is the
    runtime result of walking [amounts] on chain. *)
let compile_bulk_scan_sum_list_walk_residual_with ?requested_optimization ?config ~(name : string)
    ~(amounts : int list) ~(threshold : int) ~(reject_message : string) () :
    Compile.compile_outcome =
  let config = Option.value config ~default:(default_config ()) in
  let program =
    bulk_scan_sum_list_walk_residual_program ~name ~amounts ~threshold
      ~reject_message
  in
  let input : Backend_input.t =
    {
      program;
      source_files = [];
      field_strategy = No_fields;
      language_id = "karda";
      language_version = "0.0.0";
      purpose = Some Script_context.Spending;
      source_map_locs = None;
    }
  in
  Compile.compile_from_cps ?requested_optimization config input

(** {1 W15 — table-row Constr residual (KARD-2 table-shaped bulk)}

    Stronger table-shaped evidence than [bulk_sum_list_walk_residual_program]:
    instead of walking a flat [List Data] of [IData] integers, this builder
    emits a [List Data] of {b row-shaped Data} — each row is
    [Constr 0 [IData lovelace]] via [PConstrData] (tag 0) over a one-element
    field list ([PMkCons]/[PIData]/[PMkNilData]). The walk then destructures
    each row on chain — [PHeadList] peels a row, [PUnConstrData] splits it to
    [Pair tag (List Data fields)], [PSndPair] selects the fields list,
    [PHeadList] peels the first field, [PUnIData] unwraps it to an integer,
    and [PAdd] folds it into the accumulator. A final [PLte threshold sum]
    selects accept/reject under [TIf].

    This is the W15 table-row residual: the lovelace travels through real
    row-shaped [Constr] Data on chain, not a flat int list. N ≤
    [max_bulk_residual_n].

    {b Honest CEK note:} the in-tree reference evaluator
    ([Eval_reference]) implements the {e walk} builtins
    ([UnConstrData]/[SndPair]/[HeadList]/[UnIData]) but does {e not}
    implement [ConstrData] (it falls to [Unsupported]); so a residual built
    here evaluates to [Unsupported] under [Eval_reference], not unit. The
    residual is still real UPLC — [pluc] (0.2.0) supports [constrData] and
    measures the residual in real Cardano execution units (the KARD-2
    table-shaped measured-residual bar). Do {e not} fake unit/Failure under
    the in-tree CEK; assert [is_unsupported]. *)

(** Build a [List Data] of row-shaped Data: each row is
    [Constr 0 [IData x]]. Right-to-left: start from [PMkNilData] (empty list),
    then for each lovelace [x] (innermost-first) build the one-element field
    list [mkCons (iData x) mkNilData], wrap it as a [Constr 0] row with
    [PConstrData], and cons it onto the running tail with [PMkCons]. [k_done]
    receives the bound variable name of the fully-built list.

    Each [PMkCons] uses the literal continuation name ["trow"] for the bound
    cons cell, threaded as [tail_var] / passed to [k_done]; continuation names
    for the empty list, the inner field list, the idata, and each constr row
    are freshened. Tag is the literal [0]. *)
let compile_bulk_scan_sum_list_walk_residual ?config ~name ~amounts ~threshold ~reject_message __p1 =
  compile_bulk_scan_sum_list_walk_residual_with ?config ~name ~amounts ~threshold ~reject_message __p1

let build_constr_rows_data_with ~(fresh_name : string -> string)
    (sp : Cps_builder.span) (xs : int list)
    (k_done : string -> Cps_ast.term) : Cps_ast.term =
  (* Build one [Constr 0 [IData x]] row bound to [row_k]; a fresh
     [k_done] receives the bound row variable. The row is [constrData 0
     (mkCons (iData x) mkNilData)]. *)
  let build_row (x : int) (k_done : string -> Cps_ast.term) : Cps_ast.term =
    (* mkNilData → empty field list. *)
    let k_fnil = fresh_name "k_tfnil" in
    let fv = fresh_name "tfnil" in
    let k_idata = fresh_name "k_tidata" in
    let d = fresh_name "td" in
    (* mkCons (iData x) mkNilData → one-element field list bound to [fl]. *)
    let k_fcons = fresh_name "k_tfcons" in
    let fl = fresh_name "tfl" in
    (* constrData 0 fl → row Data bound to [row]. *)
    let k_constr = fresh_name "k_tconstr" in
    let row = fresh_name "trow_data" in
    Cps_builder.letcont sp k_fnil [ fv ]
      (Cps_builder.letcont sp k_idata [ d ]
         (Cps_builder.letcont sp k_fcons [ fl ]
            (Cps_builder.letcont sp k_constr [ row ] (k_done row)
               (Cps_builder.prim sp Cps_ast.PConstrData
                  [ Cps_builder.int sp 0; Cps_builder.var sp fl ]
                  k_constr))
            (Cps_builder.prim sp Cps_ast.PMkCons
               [ Cps_builder.var sp d; Cps_builder.var sp fv ]
               k_fcons))
         (Cps_builder.prim sp Cps_ast.PIData [ Cps_builder.int sp x ] k_idata))
      (Cps_builder.prim sp Cps_ast.PMkNilData [ Cps_builder.unit sp ] k_fnil)
  in
  (* Cons rows right-to-left onto the tail; the outer cons cell uses the
     literal continuation name ["trow"] for the bound list, matching
     [build_int_list_data]'s "l" convention. *)
  let rec build (xs : int list) (k_done : string -> Cps_ast.term) :
      Cps_ast.term =
    match xs with
    | [] ->
        let k_nil = fresh_name "k_rownil" in
        let v = fresh_name "rownil" in
        Cps_builder.letcont sp k_nil [ v ] (k_done v)
          (Cps_builder.prim sp Cps_ast.PMkNilData [ Cps_builder.unit sp ] k_nil)
    | x :: rest ->
        let k_cons = fresh_name "k_rowcons" in
        build rest (fun tail_var ->
            Cps_builder.letcont sp k_cons [ "trow" ] (k_done "trow")
              (build_row x (fun row_var ->
                   Cps_builder.prim sp Cps_ast.PMkCons
                     [ Cps_builder.var sp row_var;
                       Cps_builder.var sp tail_var ]
                     k_cons)))
  in
  build xs k_done

(** Build residual CPS: emit a [List Data] of [Constr 0 [IData lovelace]] rows,
    walk it unrolled, destructuring each row on chain
    ([headList]→[unConstrData]→[sndPair]→[headList]→[unIData]→[addInteger]),
    then residual-compare [PLte threshold sum] → halt unit / [TError].

    Empty [amounts] sums to 0 (the built empty list is walked zero times, so
    the threshold check runs against a literal [int 0]). N ≤
    [max_bulk_residual_n]. The walk is unrolled (no recursive letcont —
    codegen forbids a free recursive continuation). *)
let bulk_table_row_sum_residual_program ~(name : string) ~(amounts : int list)
    ~(threshold : int) ~(reject_message : string) : Cps_ast.program =
  let n = List.length amounts in
  if n > max_bulk_residual_n then
    invalid_arg
      (Printf.sprintf
         "Array_core.bulk_table_row_sum_residual_program: N=%d exceeds bound %d"
         n max_bulk_residual_n);
  let sp = span_for name in
  let fresh_name = make_fresh_name () in
  let halt_ok = Cps_builder.halt sp (Cps_builder.unit sp) in
  let fail = Cps_builder.error sp reject_message in
  (* Residual [PLte threshold sum_var] under identity-cont, then TIf. *)
  let thr_check (sum_var : string) : Cps_ast.term =
    let k = fresh_name "k_trle" in
    let r = fresh_name "r_trle" in
    Cps_builder.letcont sp k [ r ]
      (Cps_builder.if_ sp (Cps_builder.var sp r) halt_ok fail)
      (Cps_builder.prim sp Cps_ast.PLte
         [ Cps_builder.int sp threshold; Cps_builder.var sp sum_var ]
         k)
  in
  (* Walk [lst_var] row-by-row, [remain] rows left. Each row:
     headList lst → row; tailList lst → rest; unConstrData row →
     Pair tag fields; sndPair pair → fields; headList fields → field0;
     unIData field0 → i; addInteger acc i → acc2; walk rest acc2. *)
  let rec walk (lst_var : string) (acc_var : string) (remain : int) :
      Cps_ast.term =
    if remain = 0 then thr_check acc_var
    else
      let k_head = fresh_name "k_trh" in
      let k_tail = fresh_name "k_trt" in
      let k_unconstr = fresh_name "k_truc" in
      let k_fields = fresh_name "k_trflds" in
      let k_field0 = fresh_name "k_trf0" in
      let k_uni = fresh_name "k_truni" in
      let k_add = fresh_name "k_tradd" in
      let row = fresh_name "trrow" in
      let rest = fresh_name "trrest" in
      let pair = fresh_name "trpair" in
      let fields = fresh_name "trfields" in
      let field0 = fresh_name "trfield0" in
      let i = fresh_name "tri" in
      let acc2 = fresh_name "tracc" in
      Cps_builder.letcont sp k_head [ row ]
        (Cps_builder.letcont sp k_tail [ rest ]
           (Cps_builder.letcont sp k_unconstr [ pair ]
              (Cps_builder.letcont sp k_fields [ fields ]
                 (Cps_builder.letcont sp k_field0 [ field0 ]
                    (Cps_builder.letcont sp k_uni [ i ]
                       (Cps_builder.letcont sp k_add [ acc2 ]
                          (walk rest acc2 (remain - 1))
                          (Cps_builder.prim sp Cps_ast.PAdd
                             [ Cps_builder.var sp acc_var;
                               Cps_builder.var sp i ]
                             k_add))
                       (* unIData field0 → i. *)
                       (Cps_builder.prim sp Cps_ast.PUnIData
                          [ Cps_builder.var sp field0 ] k_uni))
                    (* headList fields → field0. *)
                    (Cps_builder.prim sp Cps_ast.PHeadList
                       [ Cps_builder.var sp fields ] k_field0))
                 (* sndPair pair → fields. *)
                 (Cps_builder.prim sp Cps_ast.PSndPair
                    [ Cps_builder.var sp pair ] k_fields))
              (* unConstrData row → pair. *)
              (Cps_builder.prim sp Cps_ast.PUnConstrData
                 [ Cps_builder.var sp row ] k_unconstr))
           (* tailList lst → rest. *)
           (Cps_builder.prim sp Cps_ast.PTailList
              [ Cps_builder.var sp lst_var ] k_tail))
        (* headList lst → row. *)
        (Cps_builder.prim sp Cps_ast.PHeadList
           [ Cps_builder.var sp lst_var ] k_head)
  in
  (* Build the row list via the shared [build_constr_rows_data] helper, then
     walk it unrolled. *)
  let body =
    build_constr_rows_data_with ~fresh_name sp amounts (fun list_var ->
        Cps_builder.let_ sp "tracc0" (Cps_builder.int sp 0)
          (walk list_var "tracc0" n))
  in
  Cps_builder.program ~name ~params:[ "ctx" ] ~body:(Cabol_cps.Cps_ast.strip_locations body) ()

(** Compile a W15 table-row Constr residual threshold proof. The emitted UPLC
    contains real row builtins ([mkNilData]/[iData]/[mkCons]/[constrData] for
    the row build; [headList]/[tailList]/[unConstrData]/[sndPair]/[unIData]
    for the walk), a residual [addInteger] fold, and the [PLte] check. The
    in-tree [Eval_reference] does not reduce [constrData], so the residual is
    [Unsupported] there; [pluc] (0.2.0) measures it in real ledger units. *)
let compile_bulk_table_row_sum_residual_with ?requested_optimization ?config ~(name : string)
    ~(amounts : int list) ~(threshold : int) ~(reject_message : string) () :
    Compile.compile_outcome =
  let config = Option.value config ~default:(default_config ()) in
  let program =
    bulk_table_row_sum_residual_program ~name ~amounts ~threshold
      ~reject_message
  in
  let input : Backend_input.t =
    {
      program;
      source_files = [];
      field_strategy = No_fields;
      language_id = "karda";
      language_version = "0.0.0";
      purpose = Some Script_context.Spending;
      source_map_locs = None;
    }
  in
  Compile.compile_from_cps ?requested_optimization config input

(** {1 T12 K2 — multi-column row Constr (≥2 fields)}

    A K2 row is [Constr 0 [IData key_id; IData lovelace]] — a genuine ≥2-field
    Constr row, not a renamed single-field row. The host supplies
    [(key_id, lovelace)] pairs. The build emits two [IData] fields per row
    (one [PMkCons] per field, so a two-field row has one more [PMkCons] cell
    than the W15 single-field row). The walk destructures each row and
    {b projects field1 (lovelace)} by skipping field0: after [unConstrData]
    → [sndPair] → the field list, it does [tailList fields] (drop field0,
    the key column) then [headList] (field1, lovelace) → [unIData] → [add].

    Why two integer fields rather than [BData key; IData lovelace]? The
    in-tree [Eval_reference] (BE-009) reduces [constrData]/[iData]/[mkCons]/
    [headList]/[tailList]/[unConstrData]/[sndPair]/[unIData] but does {e not}
    reduce [bData]; so a byte key would make the build [Unsupported] and the
    residual could not honestly be observed as unit/Failure. A second integer
    column keeps the residual CEK-reducible while still exercising the
    "second [headList]/[tailList] on fields" ≥2-field path. The primop
    multiset therefore differs from the single-field W15 row (extra
    [PMkCons] per row in the build + extra [PTailList] per walk step). *)

(** Build a [List Data] of two-field row Data: each row is
    [Constr 0 [IData key_id; IData lovelace]]. Right-to-left: start from
    [PMkNilData], then for each (innermost-first) pair build the field list
    [mkCons (iData lovelace) (mkCons (iData key_id) mkNilData)], wrap it as a
    [Constr 0] row with [PConstrData], and cons it onto the running tail with
    [PMkCons]. [k_done] receives the bound variable name of the fully-built
    list. The two-field build emits {b two} [PIData] + {b two} [PMkCons]
    field cells per row (the second [PMkCons] is the K2 bar). *)
let compile_bulk_table_row_sum_residual ?config ~name ~amounts ~threshold ~reject_message __p1 =
  compile_bulk_table_row_sum_residual_with ?config ~name ~amounts ~threshold ~reject_message __p1

let build_constr_multicol_rows_data_with ~(fresh_name : string -> string)
    (sp : Cps_builder.span)
    (rows : (int * int) list) (k_done : string -> Cps_ast.term) :
    Cps_ast.term =
  (* Build one [Constr 0 [IData key_id; IData lovelace]] row; a fresh [k_done]
     receives the bound row variable. The field list is the right fold to
     produce [key_id; lovelace]: mkCons (iData key_id) (mkCons (iData
     lovelace) mkNilData). *)
  let build_row (key_id, lovelace) (k_done : string -> Cps_ast.term) :
      Cps_ast.term =
    let k_fnil = fresh_name "k_mcfn" in
    let fv = fresh_name "mcfn" in
    (* field list build, innermost-first: [lovelace] then cons key_id on top. *)
    let k_idata_love = fresh_name "k_mcidlo" in
    let d_love = fresh_name "mcdlo" in
    let k_cons_love = fresh_name "k_mccslo" in
    let fl_love = fresh_name "mcfllo" in
    let k_idata_key = fresh_name "k_mcidkey" in
    let d_key = fresh_name "mcdkey" in
    let k_cons_key = fresh_name "k_mccskey" in
    let fl = fresh_name "mcfl" in
    (* constrData 0 fl → row Data *)
    let k_constr = fresh_name "k_mcconstr" in
    let row = fresh_name "mcrow" in
    Cps_builder.letcont sp k_fnil [ fv ]
      (Cps_builder.letcont sp k_idata_love [ d_love ]
         (Cps_builder.letcont sp k_cons_love [ fl_love ]
            (Cps_builder.letcont sp k_idata_key [ d_key ]
               (Cps_builder.letcont sp k_cons_key [ fl ]
                  (Cps_builder.letcont sp k_constr [ row ] (k_done row)
                     (Cps_builder.prim sp Cps_ast.PConstrData
                        [ Cps_builder.int sp 0; Cps_builder.var sp fl ]
                        k_constr))
                  (* mkCons (iData key_id) fl_love → [key_id; lovelace] bound
                     [fl]. Field0 = key_id (dropped by the walk); field1 =
                     lovelace (projected). *)
                  (Cps_builder.prim sp Cps_ast.PMkCons
                     [ Cps_builder.var sp d_key; Cps_builder.var sp fl_love ]
                     k_cons_key))
               (Cps_builder.prim sp Cps_ast.PIData
                  [ Cps_builder.int sp key_id ] k_idata_key))
            (* mkCons (iData lovelace) mkNilData → [lovelace] bound [fl_love]. *)
            (Cps_builder.prim sp Cps_ast.PMkCons
               [ Cps_builder.var sp d_love; Cps_builder.var sp fv ]
               k_cons_love))
         (Cps_builder.prim sp Cps_ast.PIData
            [ Cps_builder.int sp lovelace ] k_idata_love))
      (Cps_builder.prim sp Cps_ast.PMkNilData [ Cps_builder.unit sp ] k_fnil)
  in
  let rec build (rs : (int * int) list) (k_done : string -> Cps_ast.term) :
      Cps_ast.term =
    match rs with
    | [] ->
        let k_nil = fresh_name "k_mcrownil" in
        let v = fresh_name "mcrownil" in
        Cps_builder.letcont sp k_nil [ v ] (k_done v)
          (Cps_builder.prim sp Cps_ast.PMkNilData [ Cps_builder.unit sp ] k_nil)
    | r :: rest ->
        let k_cons = fresh_name "k_mcrowcons" in
        build rest (fun tail_var ->
            Cps_builder.letcont sp k_cons [ "mcrow" ] (k_done "mcrow")
              (build_row r (fun row_var ->
                   Cps_builder.prim sp Cps_ast.PMkCons
                     [ Cps_builder.var sp row_var;
                       Cps_builder.var sp tail_var ]
                     k_cons)))
  in
  build rows k_done

(** Build residual CPS: emit a [List Data] of two-field
    [Constr 0 [IData key_id; IData lovelace]] rows, walk it unrolled, and for
    each row {b project field1 (lovelace)} by skipping field0 on chain
    ([unConstrData]→[sndPair]→fields; [tailList fields] drops the key column;
    [headList] takes lovelace; [unIData]→[addInteger]), then residual-compare
    [PLte threshold sum] → halt unit / [TError].

    Empty [rows] sums to 0 (the built empty list is walked zero times, so the
    threshold check runs against a literal [int 0]). N ≤
    [max_bulk_residual_n]. The walk is unrolled (no recursive letcont). *)
let bulk_table_row_multicol_sum_residual_program ~(name : string)
    ~(rows : (int * int) list) ~(threshold : int) ~(reject_message : string) :
    Cps_ast.program =
  let n = List.length rows in
  if n > max_bulk_residual_n then
    invalid_arg
      (Printf.sprintf
         "Array_core.bulk_table_row_multicol_sum_residual_program: N=%d \
          exceeds bound %d"
         n max_bulk_residual_n);
  let sp = span_for name in
  let fresh_name = make_fresh_name () in
  let halt_ok = Cps_builder.halt sp (Cps_builder.unit sp) in
  let fail = Cps_builder.error sp reject_message in
  (* Residual [PLte threshold sum_var] under identity-cont, then TIf. *)
  let thr_check (sum_var : string) : Cps_ast.term =
    let k = fresh_name "k_mctrle" in
    let r = fresh_name "r_mctrle" in
    Cps_builder.letcont sp k [ r ]
      (Cps_builder.if_ sp (Cps_builder.var sp r) halt_ok fail)
      (Cps_builder.prim sp Cps_ast.PLte
         [ Cps_builder.int sp threshold; Cps_builder.var sp sum_var ]
         k)
  in
  (* Walk [lst_var] row-by-row, [remain] rows left. Each two-field row:
     headList lst → row; tailList lst → rest; unConstrData row →
     Pair tag fields; sndPair pair → fields; tailList fields → rest_fields
     (drop field0 / key column); headList rest_fields → field1 (lovelace);
     unIData field1 → i; addInteger acc i → acc2; walk rest acc2. *)
  let rec walk (lst_var : string) (acc_var : string) (remain : int) :
      Cps_ast.term =
    if remain = 0 then thr_check acc_var
    else
      let k_head = fresh_name "k_mcth" in
      let k_tail = fresh_name "k_mctt" in
      let k_unconstr = fresh_name "k_mctuc" in
      let k_fields = fresh_name "k_mctflds" in
      let k_tailf = fresh_name "k_mcttf" in
      let rest_fields = fresh_name "mcrestf" in
      let k_field1 = fresh_name "k_mctf1" in
      let field1 = fresh_name "mcfield1" in
      let k_uni = fresh_name "k_mctuni" in
      let i = fresh_name "mci" in
      let k_add = fresh_name "k_mctadd" in
      let acc2 = fresh_name "mcacc" in
      let row = fresh_name "mctrow" in
      let rest = fresh_name "mctrest" in
      let pair = fresh_name "mctpair" in
      let fields = fresh_name "mctfields" in
      Cps_builder.letcont sp k_head [ row ]
        (Cps_builder.letcont sp k_tail [ rest ]
           (Cps_builder.letcont sp k_unconstr [ pair ]
              (Cps_builder.letcont sp k_fields [ fields ]
                 (Cps_builder.letcont sp k_tailf [ rest_fields ]
                    (Cps_builder.letcont sp k_field1 [ field1 ]
                       (Cps_builder.letcont sp k_uni [ i ]
                          (Cps_builder.letcont sp k_add [ acc2 ]
                             (walk rest acc2 (remain - 1))
                             (Cps_builder.prim sp Cps_ast.PAdd
                                [ Cps_builder.var sp acc_var;
                                  Cps_builder.var sp i ]
                                k_add))
                          (* unIData field1 → i. *)
                          (Cps_builder.prim sp Cps_ast.PUnIData
                             [ Cps_builder.var sp field1 ] k_uni))
                       (* headList rest_fields → field1 (lovelace). *)
                       (Cps_builder.prim sp Cps_ast.PHeadList
                          [ Cps_builder.var sp rest_fields ] k_field1))
                    (* tailList fields → rest_fields (drop key column). *)
                    (Cps_builder.prim sp Cps_ast.PTailList
                       [ Cps_builder.var sp fields ] k_tailf))
                 (* sndPair pair → fields. *)
                 (Cps_builder.prim sp Cps_ast.PSndPair
                    [ Cps_builder.var sp pair ] k_fields))
              (* unConstrData row → pair. *)
              (Cps_builder.prim sp Cps_ast.PUnConstrData
                 [ Cps_builder.var sp row ] k_unconstr))
           (* tailList lst → rest. *)
           (Cps_builder.prim sp Cps_ast.PTailList
              [ Cps_builder.var sp lst_var ] k_tail))
        (* headList lst → row. *)
        (Cps_builder.prim sp Cps_ast.PHeadList
           [ Cps_builder.var sp lst_var ] k_head)
  in
  let body =
    build_constr_multicol_rows_data_with ~fresh_name sp rows (fun list_var ->
        Cps_builder.let_ sp "mcacc0" (Cps_builder.int sp 0)
          (walk list_var "mcacc0" n))
  in
  Cps_builder.program ~name ~params:[ "ctx" ] ~body:(Cabol_cps.Cps_ast.strip_locations body) ()

(** Compile a K2 multi-column row Constr residual threshold proof. The emitted
    UPLC contains real two-field row builtins (two [iData]/[mkCons] cells per
    row + [constrData] for the build; [headList]/[tailList]/[unConstrData]/
    [sndPair]/[tailList]/[headList]/[unIData] for the field1 projection walk),
    a residual [addInteger] fold, and the [PLte] check. Two integer fields keep
    the residual CEK-reducible ([bData] is not in [Eval_reference]); both
    accept (sum≥thr → unit) and reject (sum<thr → Failure) are observable
    under BE-009. *)
let compile_bulk_table_row_multicol_sum_residual_with ?requested_optimization ?config ~(name : string)
    ~(rows : (int * int) list) ~(threshold : int) ~(reject_message : string) () :
    Compile.compile_outcome =
  let config = Option.value config ~default:(default_config ()) in
  let program =
    bulk_table_row_multicol_sum_residual_program ~name ~rows ~threshold
      ~reject_message
  in
  let input : Backend_input.t =
    {
      program;
      source_files = [];
      field_strategy = No_fields;
      language_id = "karda";
      language_version = "0.0.0";
      purpose = Some Script_context.Spending;
      source_map_locs = None;
    }
  in
  Compile.compile_from_cps ?requested_optimization config input

(** {1 DEF-008 MED — multi-column B-key + I-lovelace row Constr}

    The K2 multicol above is two integer fields ([Constr 0 [IData key_id; IData
    lovelace]]) — both fields are [IData]. DEF-008 is the byte-key variant: a
    row is [Constr 0 [BData key_bytes; IData lovelace]] — the key column is a
    real {b byte string}, so the build emits genuine [bData] (not a second
    [iData]). The walk projects field1 (lovelace) by dropping field0 (the byte
    key) on chain: [tailList fields] drops the key column, then [headList]
    takes lovelace → [unIData] → [addInteger].

    Product-hard bar (DEF-008): BE-009 reduces [bData], so the residual is
    observational under [Eval_reference] — accept (sum ≥ threshold) → unit,
    reject → Failure. Walk projects field1 (lovelace) after [tailList] drops
    the byte key column. *)

(** Build a [List Data] of two-field row Data: each row is
    [Constr 0 [BData key_bytes; IData lovelace]]. Right-to-left: start from
    [PMkNilData], then for each (innermost-first) pair build the field list
    [mkCons (bData key_bytes) (mkCons (iData lovelace) mkNilData)], wrap it as
    a [Constr 0] row with [PConstrData], and cons it onto the running tail with
    [PMkCons]. [k_done] receives the bound variable name of the fully-built
    list. The two-field B+I build emits one [PBData] + one [PIData] + two
    [PMkCons] field cells per row (the [PBData] is the DEF-008 bar). *)
let compile_bulk_table_row_multicol_sum_residual ?config ~name ~rows ~threshold ~reject_message __p1 =
  compile_bulk_table_row_multicol_sum_residual_with ?config ~name ~rows ~threshold ~reject_message __p1

let build_constr_b_iloc_rows_data_with ~(fresh_name : string -> string)
    (sp : Cps_builder.span)
    (rows : (string * int) list) (k_done : string -> Cps_ast.term) :
    Cps_ast.term =
  (* Build one [Constr 0 [BData key_bytes; IData lovelace]] row; a fresh
     [k_done] receives the bound row variable. The field list is the right
     fold to produce [key_bytes; lovelace]:
     mkCons (bData key_bytes) (mkCons (iData lovelace) mkNilData). *)
  let build_row (key_bytes, lovelace) (k_done : string -> Cps_ast.term) :
      Cps_ast.term =
    let k_fnil = fresh_name "k_bifn" in
    let fv = fresh_name "bifn" in
    (* field list build, innermost-first: [lovelace] then cons key_bytes on top. *)
    let k_idata_love = fresh_name "k_biidlo" in
    let d_love = fresh_name "biidlo" in
    let k_cons_love = fresh_name "k_bicslo" in
    let fl_love = fresh_name "biifllo" in
    let k_bdata_key = fresh_name "k_bibdkey" in
    let d_key = fresh_name "biibdkey" in
    let k_cons_key = fresh_name "k_bicskey" in
    let fl = fresh_name "biifl" in
    (* constrData 0 fl → row Data *)
    let k_constr = fresh_name "k_biconstr" in
    let row = fresh_name "birow" in
    Cps_builder.letcont sp k_fnil [ fv ]
      (Cps_builder.letcont sp k_idata_love [ d_love ]
         (Cps_builder.letcont sp k_cons_love [ fl_love ]
            (Cps_builder.letcont sp k_bdata_key [ d_key ]
               (Cps_builder.letcont sp k_cons_key [ fl ]
                  (Cps_builder.letcont sp k_constr [ row ] (k_done row)
                     (Cps_builder.prim sp Cps_ast.PConstrData
                        [ Cps_builder.int sp 0; Cps_builder.var sp fl ]
                        k_constr))
                  (* mkCons (bData key_bytes) fl_love → [key_bytes; lovelace]
                     bound [fl]. Field0 = key_bytes (dropped by the walk);
                     field1 = lovelace (projected). *)
                  (Cps_builder.prim sp Cps_ast.PMkCons
                     [ Cps_builder.var sp d_key; Cps_builder.var sp fl_love ]
                     k_cons_key))
               (* bData key_bytes → Data bound [d_key] (DEF-008 byte key bar). *)
               (Cps_builder.prim sp Cps_ast.PBData
                  [ Cps_builder.value sp
                      (Cps_ast.VByteString (Bytes.of_string key_bytes))
                  ]
                  k_bdata_key))
            (* mkCons (iData lovelace) mkNilData → [lovelace] bound [fl_love]. *)
            (Cps_builder.prim sp Cps_ast.PMkCons
               [ Cps_builder.var sp d_love; Cps_builder.var sp fv ]
               k_cons_love))
         (Cps_builder.prim sp Cps_ast.PIData
            [ Cps_builder.int sp lovelace ] k_idata_love))
      (Cps_builder.prim sp Cps_ast.PMkNilData [ Cps_builder.unit sp ] k_fnil)
  in
  let rec build (rs : (string * int) list) (k_done : string -> Cps_ast.term) :
      Cps_ast.term =
    match rs with
    | [] ->
        let k_nil = fresh_name "k_birownil" in
        let v = fresh_name "birownil" in
        Cps_builder.letcont sp k_nil [ v ] (k_done v)
          (Cps_builder.prim sp Cps_ast.PMkNilData [ Cps_builder.unit sp ] k_nil)
    | r :: rest ->
        let k_cons = fresh_name "k_birowcons" in
        build rest (fun tail_var ->
            Cps_builder.letcont sp k_cons [ "birow" ] (k_done "birow")
              (build_row r (fun row_var ->
                   Cps_builder.prim sp Cps_ast.PMkCons
                     [ Cps_builder.var sp row_var;
                       Cps_builder.var sp tail_var ]
                     k_cons)))
  in
  build rows k_done

(** Build residual CPS: emit a [List Data] of two-field
    [Constr 0 [BData key_bytes; IData lovelace]] rows, walk it unrolled, and
    for each row {b project field1 (lovelace)} by dropping field0 (the byte key)
    on chain ([unConstrData]→[sndPair]→fields; [tailList fields] drops the key
    column; [headList] takes lovelace; [unIData]→[addInteger]), then
    residual-compare [PLte threshold sum] → halt unit / [TError].

    Empty [rows] sums to 0 (the built empty list is walked zero times, so the
    threshold check runs against a literal [int 0]). N ≤
    [max_bulk_residual_n]. The walk is unrolled (no recursive letcont). The
    build emits real [bData] for the key column (DEF-008 bar). *)
let bulk_table_row_biloc_sum_residual_program ~(name : string)
    ~(rows : (string * int) list) ~(threshold : int) ~(reject_message : string) :
    Cps_ast.program =
  let n = List.length rows in
  if n > max_bulk_residual_n then
    invalid_arg
      (Printf.sprintf
         "Array_core.bulk_table_row_biloc_sum_residual_program: N=%d \
          exceeds bound %d"
         n max_bulk_residual_n);
  let sp = span_for name in
  let fresh_name = make_fresh_name () in
  let halt_ok = Cps_builder.halt sp (Cps_builder.unit sp) in
  let fail = Cps_builder.error sp reject_message in
  (* Residual [PLte threshold sum_var] under identity-cont, then TIf. *)
  let thr_check (sum_var : string) : Cps_ast.term =
    let k = fresh_name "k_bitrle" in
    let r = fresh_name "r_bitrle" in
    Cps_builder.letcont sp k [ r ]
      (Cps_builder.if_ sp (Cps_builder.var sp r) halt_ok fail)
      (Cps_builder.prim sp Cps_ast.PLte
         [ Cps_builder.int sp threshold; Cps_builder.var sp sum_var ]
         k)
  in
  (* Walk [lst_var] row-by-row, [remain] rows left. Each B+I row: headList lst
     → row; tailList lst → rest; unConstrData row → Pair tag fields; sndPair
     pair → fields; tailList fields → rest_fields (drop field0 / byte key
     column); headList rest_fields → field1 (lovelace); unIData field1 → i;
     addInteger acc i → acc2; walk rest acc2. *)
  let rec walk (lst_var : string) (acc_var : string) (remain : int) :
      Cps_ast.term =
    if remain = 0 then thr_check acc_var
    else
      let k_head = fresh_name "k_bith" in
      let k_tail = fresh_name "k_bitt" in
      let k_unconstr = fresh_name "k_bituc" in
      let k_fields = fresh_name "k_bitflds" in
      let k_tailf = fresh_name "k_bittf" in
      let rest_fields = fresh_name "birestf" in
      let k_field1 = fresh_name "k_bitf1" in
      let field1 = fresh_name "bifield1" in
      let k_uni = fresh_name "k_bituni" in
      let i = fresh_name "bii" in
      let k_add = fresh_name "k_bitadd" in
      let acc2 = fresh_name "biacc" in
      let row = fresh_name "bitrow" in
      let rest = fresh_name "bitrest" in
      let pair = fresh_name "bitpair" in
      let fields = fresh_name "bitfields" in
      Cps_builder.letcont sp k_head [ row ]
        (Cps_builder.letcont sp k_tail [ rest ]
           (Cps_builder.letcont sp k_unconstr [ pair ]
              (Cps_builder.letcont sp k_fields [ fields ]
                 (Cps_builder.letcont sp k_tailf [ rest_fields ]
                    (Cps_builder.letcont sp k_field1 [ field1 ]
                       (Cps_builder.letcont sp k_uni [ i ]
                          (Cps_builder.letcont sp k_add [ acc2 ]
                             (walk rest acc2 (remain - 1))
                             (Cps_builder.prim sp Cps_ast.PAdd
                                [ Cps_builder.var sp acc_var;
                                  Cps_builder.var sp i ]
                                k_add))
                          (* unIData field1 → i. *)
                          (Cps_builder.prim sp Cps_ast.PUnIData
                             [ Cps_builder.var sp field1 ] k_uni))
                       (* headList rest_fields → field1 (lovelace). *)
                       (Cps_builder.prim sp Cps_ast.PHeadList
                          [ Cps_builder.var sp rest_fields ] k_field1))
                    (* tailList fields → rest_fields (drop byte key column). *)
                    (Cps_builder.prim sp Cps_ast.PTailList
                       [ Cps_builder.var sp fields ] k_tailf))
                 (* sndPair pair → fields. *)
                 (Cps_builder.prim sp Cps_ast.PSndPair
                    [ Cps_builder.var sp pair ] k_fields))
              (* unConstrData row → pair. *)
              (Cps_builder.prim sp Cps_ast.PUnConstrData
                 [ Cps_builder.var sp row ] k_unconstr))
           (* tailList lst → rest. *)
           (Cps_builder.prim sp Cps_ast.PTailList
              [ Cps_builder.var sp lst_var ] k_tail))
        (* headList lst → row. *)
        (Cps_builder.prim sp Cps_ast.PHeadList
           [ Cps_builder.var sp lst_var ] k_head)
  in
  let body =
    build_constr_b_iloc_rows_data_with ~fresh_name sp rows (fun list_var ->
        Cps_builder.let_ sp "biacc0" (Cps_builder.int sp 0)
          (walk list_var "biacc0" n))
  in
  Cps_builder.program ~name ~params:[ "ctx" ] ~body:(Cabol_cps.Cps_ast.strip_locations body) ()

(** Compile a DEF-008 B-key + I-lovelace multi-column row Constr residual
    threshold proof. The emitted UPLC contains real two-field row builtins —
    one [bData] + one [iData] per row, two [mkCons] field cells per row, and
    [constrData] for the build; the field1-projection walk uses
    [headList]/[tailList]/[unConstrData]/[sndPair]/[tailList]/[headList]/
    [unIData] — plus a residual [addInteger] fold and the [PLte] check.

    BE-009 reduces [bData] (DEF-008 product-hard): observational accept/reject
    under [Eval_reference]. N ≤ [max_bulk_residual_n]. *)
let compile_bulk_table_row_biloc_sum_residual_with ?requested_optimization ?config ~(name : string)
    ~(rows : (string * int) list) ~(threshold : int) ~(reject_message : string) () :
    Compile.compile_outcome =
  (* DEF-012: hand residual has no locs — do not emit empty source-map skeleton. *)
  let config =
    match config with
    | Some c -> c
    | None ->
        let c = default_config () in
        { c with emit_source_map = false }
  in
  let program =
    bulk_table_row_biloc_sum_residual_program ~name ~rows ~threshold
      ~reject_message
  in
  let input : Backend_input.t =
    {
      program;
      source_files = [];
      field_strategy = No_fields;
      language_id = "karda";
      language_version = "0.0.0";
      purpose = Some Script_context.Spending;
      source_map_locs = None;
    }
  in
  Compile.compile_from_cps ?requested_optimization config input

(** {1 W7 SCHEMA — named-column N-field Constr row residual (column projection)}

    The W6-040 SCHEMA residual: the surface [SCHEMA T = { id : INT, val : INT }]
    declares {e named columns}; the residual UPLC carries each row as a real
    multi-field [Constr 0 [IData c0; IData c1; …]] row and projects a {e named
    amount column} on chain by skipping the preceding columns with
    [PTailList]. This generalises the K2 two-field / DEF-008 B+I residuals from
    a fixed two-field shape to {e N} columns with a selected projection index,
    so the on-chain sum folds the {e named} amount column rather than the
    implicit last column. The residual is therefore genuinely column-aware, not
    a renamed last-column fold.

    Two integer columns are CEK-reducible ([Eval_reference] reduces [iData]/
    [mkCons]/[constrData]/[headList]/[tailList]/[unConstrData]/[sndPair]/
    [unIData]), so accept (sum≥thr → unit) and reject (sum<thr → Failure) are
    observable under BE-009 — the same honesty as K2/DEF-008. N rows bounded by
    [max_bulk_residual_n] (the surface bound family); projection index
    [amount_col] ∈ [0, ncols). *)

(** Build the field list [c0; c1; …; c_{n-1}] as a right fold of [IData]
    cells consed onto [mkNilData]. The cells are consed innermost-first
    (innermost cell first, outermost cell last) so the resulting field list has
    the declared order [c0; c1; …]. [k_done] receives the bound variable name
    of the fully-built field list. Emits one [PIData] + one [PMkCons] per cell. *)
let compile_bulk_table_row_biloc_sum_residual ?config ~name ~rows ~threshold ~reject_message __p1 =
  compile_bulk_table_row_biloc_sum_residual_with ?config ~name ~rows ~threshold ~reject_message __p1

let build_ncol_field_list_with ~(fresh_name : string -> string)
    (sp : Cps_builder.span) (cells : int list)
    (k_done : string -> Cps_ast.term) : Cps_ast.term =
  (* Bind the empty field list [fv], then cons cells right-to-left onto it. *)
  let k_fnil = fresh_name "k_ncfn" in
  let fv = fresh_name "ncfn" in
  (* [cons_cells remaining tail_var k_next]: cons each cell of [remaining]
     (already innermost-first, i.e. reversed) onto [tail_var], threading the
     newly-bound field-list var; when exhausted, call [k_next] with the final
     field-list var. *)
  let rec cons_cells (remaining : int list) (tail_var : string)
      (k_next : string -> Cps_ast.term) : Cps_ast.term =
    match remaining with
    | [] -> k_next tail_var
    | x :: xs ->
        let k_idata = fresh_name "k_ncid" in
        let d = fresh_name "ncd" in
        let k_cons = fresh_name "k_nccs" in
        let fl = fresh_name "ncfl" in
        Cps_builder.letcont sp k_idata [ d ]
          (Cps_builder.letcont sp k_cons [ fl ]
             (cons_cells xs fl k_next)
             (Cps_builder.prim sp Cps_ast.PMkCons
                [ Cps_builder.var sp d; Cps_builder.var sp tail_var ] k_cons))
          (Cps_builder.prim sp Cps_ast.PIData [ Cps_builder.int sp x ] k_idata)
  in
  (* Cells are innermost-first: reverse the declared order so the first cell
     consed is the {e last} declared column, leaving the declared order in the
     final list. *)
  Cps_builder.letcont sp k_fnil [ fv ]
    (cons_cells (List.rev cells) fv k_done)
    (Cps_builder.prim sp Cps_ast.PMkNilData [ Cps_builder.unit sp ] k_fnil)

let build_ncol_field_list (sp : Cps_builder.span) (cells : int list)
    (k_done : string -> Cps_ast.term) : Cps_ast.term =
  build_ncol_field_list_with ~fresh_name:(make_fresh_name ()) sp cells k_done

(** Build a [List Data] of N-field row Data: each row is
    [Constr 0 [IData c0; …; IData c_{ncols-1}]]. For each row, build the field
    list with [build_ncol_field_list], wrap it as a [Constr 0] row with
    [PConstrData], and cons it onto the running tail with [PMkCons]. [k_done]
    receives the bound variable name of the fully-built row list. The N-field
    build emits [ncols] [PIData] + [ncols] [PMkCons] field cells per row. *)
let build_constr_ncol_rows_data_with ~(fresh_name : string -> string)
    (sp : Cps_builder.span) ~(ncols : int)
    (rows : int list list) (k_done : string -> Cps_ast.term) : Cps_ast.term =
  if ncols < 1 then
    invalid_arg "Array_core.build_constr_ncol_rows_data: ncols < 1";
  let build_row (cells : int list) (k_done : string -> Cps_ast.term) :
      Cps_ast.term =
    build_ncol_field_list_with ~fresh_name sp cells (fun fl ->
        let k_constr = fresh_name "k_ncconstr" in
        let row = fresh_name "ncrow" in
        Cps_builder.letcont sp k_constr [ row ] (k_done row)
          (Cps_builder.prim sp Cps_ast.PConstrData
             [ Cps_builder.int sp 0; Cps_builder.var sp fl ] k_constr))
  in
  let rec build (rs : int list list) (k_done : string -> Cps_ast.term) :
      Cps_ast.term =
    match rs with
    | [] ->
        let k_nil = fresh_name "k_ncrownil" in
        let v = fresh_name "ncrownil" in
        Cps_builder.letcont sp k_nil [ v ] (k_done v)
          (Cps_builder.prim sp Cps_ast.PMkNilData [ Cps_builder.unit sp ] k_nil)
    | r :: rest ->
        let k_cons = fresh_name "k_ncrowcons" in
        build rest (fun tail_var ->
            Cps_builder.letcont sp k_cons [ "ncrow" ] (k_done "ncrow")
              (build_row r (fun row_var ->
                   Cps_builder.prim sp Cps_ast.PMkCons
                     [ Cps_builder.var sp row_var;
                       Cps_builder.var sp tail_var ]
                     k_cons)))
  in
  build rows k_done

let build_constr_ncol_rows_data (sp : Cps_builder.span) ~(ncols : int)
    (rows : int list list) (k_done : string -> Cps_ast.term) : Cps_ast.term =
  build_constr_ncol_rows_data_with ~fresh_name:(make_fresh_name ()) sp ~ncols
    rows k_done

(** Build residual CPS for the named-column N-field SCHEMA residual: emit a
    [List Data] of N-field [Constr 0 [IData c0; …; IData c_{ncols-1}]] rows,
    walk it unrolled, and for each row {b project the amount column} on chain.
    The projection does [amount_col] [PTailList]s to skip the leading columns,
    then [PHeadList] takes the amount field, [PUnIData] unwraps it to an int,
    and [PAdd] folds it into the accumulator. A final [PLte threshold sum]
    selects accept/reject under [TIf].

    [rows] are full row cell lists (length [ncols] each); [amount_col] is the
    0-indexed column whose integer value is summed (must be in [0, ncols)).
    Empty [rows] sums to 0 (the built empty list is walked zero times, so the
    threshold check runs against a literal [int 0]). N rows ≤
    [max_bulk_residual_n]. The walk is unrolled (no recursive letcont — codegen
    forbids a free recursive continuation). Raises [invalid_arg] on a bad
    [amount_col] or when any row does not have exactly [ncols] cells. *)
let ncol_column_sum_residual_program ~(name : string) ~(ncols : int)
    ~(amount_col : int) ~(rows : int list list) ~(threshold : int)
    ~(reject_message : string) : Cps_ast.program =
  if ncols < 1 then
    invalid_arg
      (Printf.sprintf "Array_core.ncol_column_sum_residual_program: ncols=%d < 1"
         ncols);
  if amount_col < 0 || amount_col >= ncols then
    invalid_arg
      (Printf.sprintf
         "Array_core.ncol_column_sum_residual_program: amount_col=%d out of \
          range [0,%d) (ncols=%d)"
         amount_col ncols ncols);
  List.iteri
    (fun i r ->
      let len = List.length r in
      if len <> ncols then
        invalid_arg
          (Printf.sprintf
             "Array_core.ncol_column_sum_residual_program: row %d has %d cells, \
              expected %d"
             i len ncols))
    rows;
  let n = List.length rows in
  if n > max_bulk_residual_n then
    invalid_arg
      (Printf.sprintf
         "Array_core.ncol_column_sum_residual_program: N=%d rows exceeds bound %d"
         n max_bulk_residual_n);
  let sp = span_for name in
  let fresh_name = make_fresh_name () in
  let halt_ok = Cps_builder.halt sp (Cps_builder.unit sp) in
  let fail = Cps_builder.error sp reject_message in
  (* Residual [PLte threshold sum_var] under identity-cont, then TIf. *)
  let thr_check (sum_var : string) : Cps_ast.term =
    let k = fresh_name "k_ncle" in
    let r = fresh_name "r_ncle" in
    Cps_builder.letcont sp k [ r ]
      (Cps_builder.if_ sp (Cps_builder.var sp r) halt_ok fail)
      (Cps_builder.prim sp Cps_ast.PLte
         [ Cps_builder.int sp threshold; Cps_builder.var sp sum_var ] k)
  in
  (* Project the amount column from [fields_var] by doing [amount_col]
     [tailList]s (skip leading columns) then a final [headList] (take the
     amount field). The field variable is produced by [sndPair] of the
     [unConstrData] pair. Binds the projected field, then [unIData]→int. *)
  let project_amount ~(k_field : string -> Cps_ast.term) (fields_var : string) :
      Cps_ast.term =
    (* Skip [amount_col] leading columns with [tailList], binding a fresh
       field-list var each step; then [headList] takes the amount field. *)
    let rec skip i (fv : string) (k_rest : string -> Cps_ast.term) =
      if i = 0 then k_rest fv
      else
        let k_t = fresh_name "k_nctf" in
        let rest_fields = fresh_name "ncrestf" in
        Cps_builder.letcont sp k_t [ rest_fields ]
          (skip (i - 1) rest_fields k_rest)
          (Cps_builder.prim sp Cps_ast.PTailList
             [ Cps_builder.var sp fv ] k_t)
    in
    let k_f0 = fresh_name "k_ncf" in
    let field0 = fresh_name "ncfield" in
    let k_head_field fv =
      Cps_builder.letcont sp k_f0 [ field0 ]
        (k_field field0)
        (Cps_builder.prim sp Cps_ast.PHeadList
           [ Cps_builder.var sp fv ] k_f0)
    in
    skip amount_col fields_var k_head_field
  in
  (* Walk [lst_var] row-by-row, [remain] rows left. Each row:
     headList lst → row; tailList lst → rest; unConstrData row → Pair tag
     fields; sndPair pair → fields; project the amount column; unIData → i;
     addInteger acc i → acc2; walk rest acc2. *)
  let rec walk (lst_var : string) (acc_var : string) (remain : int) :
      Cps_ast.term =
    if remain = 0 then thr_check acc_var
    else
      let k_head = fresh_name "k_ncth" in
      let k_tail = fresh_name "k_nctt" in
      let k_unconstr = fresh_name "k_nctuc" in
      let k_fields = fresh_name "k_nctflds" in
      let k_uni = fresh_name "k_nctuni" in
      let k_add = fresh_name "k_nctadd" in
      let row = fresh_name "nctrow" in
      let rest = fresh_name "nctrest" in
      let pair = fresh_name "nctpair" in
      let fields = fresh_name "nctfields" in
      let i = fresh_name "nci" in
      let acc2 = fresh_name "ncacc" in
      (* Inner continuation after the amount field is bound to [field0]:
         unIData → i; addInteger acc i → acc2; walk rest acc2. *)
      let after_field (field0 : string) : Cps_ast.term =
        Cps_builder.letcont sp k_uni [ i ]
          (Cps_builder.letcont sp k_add [ acc2 ]
             (walk rest acc2 (remain - 1))
             (Cps_builder.prim sp Cps_ast.PAdd
                [ Cps_builder.var sp acc_var; Cps_builder.var sp i ] k_add))
          (Cps_builder.prim sp Cps_ast.PUnIData
             [ Cps_builder.var sp field0 ] k_uni)
      in
      Cps_builder.letcont sp k_head [ row ]
        (Cps_builder.letcont sp k_tail [ rest ]
           (Cps_builder.letcont sp k_unconstr [ pair ]
              (Cps_builder.letcont sp k_fields [ fields ]
                 (project_amount ~k_field:after_field fields)
                 (* sndPair pair → fields. *)
                 (Cps_builder.prim sp Cps_ast.PSndPair
                    [ Cps_builder.var sp pair ] k_fields))
              (* unConstrData row → pair. *)
              (Cps_builder.prim sp Cps_ast.PUnConstrData
                 [ Cps_builder.var sp row ] k_unconstr))
           (* tailList lst → rest. *)
           (Cps_builder.prim sp Cps_ast.PTailList
              [ Cps_builder.var sp lst_var ] k_tail))
        (* headList lst → row. *)
        (Cps_builder.prim sp Cps_ast.PHeadList
           [ Cps_builder.var sp lst_var ] k_head)
  in
  let body =
    build_constr_ncol_rows_data_with ~fresh_name sp ~ncols rows (fun list_var ->
        Cps_builder.let_ sp "ncacc0" (Cps_builder.int sp 0)
          (walk list_var "ncacc0" n))
  in
  Cps_builder.program ~name ~params:[ "ctx" ] ~body:(Cabol_cps.Cps_ast.strip_locations body) ()

(** Compile a named-column N-field SCHEMA residual threshold proof. The emitted
    UPLC contains real N-field row builtins ([ncols] [iData]/[mkCons] field
    cells + [constrData] per row for the build;
    [headList]/[tailList]/[unConstrData]/[sndPair]/[tailList]*[amount_col]/
    [headList]/[unIData] for the amount-column projection walk), a residual
    [addInteger] fold, and the [PLte] check. Two-or-more integer columns keep
    the residual CEK-reducible ([bData] is not in [Eval_reference]); accept
    (sum≥thr → unit) and reject (sum<thr → Failure) are observable under
    BE-009. N rows ≤ [max_bulk_residual_n]. *)
let compile_ncol_column_sum_residual_with ?requested_optimization ?config ~(name : string) ~(ncols : int)
    ~(amount_col : int) ~(rows : int list list) ~(threshold : int)
    ~(reject_message : string) () : Compile.compile_outcome =
  (* DEF-012: hand residual has no locs — do not emit empty source-map skeleton. *)
  let config =
    match config with
    | Some c -> c
    | None ->
        let c = default_config () in
        { c with emit_source_map = false }
  in
  let program =
    ncol_column_sum_residual_program ~name ~ncols ~amount_col ~rows ~threshold
      ~reject_message
  in
  let input : Backend_input.t =
    {
      program;
      source_files = [];
      field_strategy = No_fields;
      language_id = "karda";
      language_version = "0.0.0";
      purpose = Some Script_context.Spending;
      source_map_locs = None;
    }
  in
  Compile.compile_from_cps ?requested_optimization config input

(** {1 T12 K1 — recursive table bulk N>8 via X6 substrate (TEACHING ALIAS)}

    {b This flat K1 is a teaching alias / X6 substrate adapter, kept for
    instruction.} It proves the Z-combinator recursion bar (N>8, O(1) UPLC
    size) but walks a {e flat} [List Data] of [IData] ints — the lovelace
    travels as a bare int, not inside a row. The product-hard path is
    DEF-004 below ([constr_row_recursive_sum_residual_program]), which walks
    real [Constr 0 [IData lovelace]] rows with the same Z combinator. Do not
    break the existing K1 tests.

    The W15 table-row and K2 multicol residuals are unrolled at compile time
    and bounded by [max_bulk_residual_n] = 8. For table-shaped bulk {b beyond}
    that bound, K1 adapts the X6 substrate recursive list-sum residual
    ([Cabol_backend.Residual_list_rec]) — a Z-combinator CEK loop whose UPLC
    size is O(1) in N and whose step count is O(N). The list length is {e not}
    unrolled into a fixed continuation chain.

    The K1 adapter extracts the lovelace amounts from a table/rows on the host
    and delegates the residual to [Residual_list_rec.compile_sum] /
    [Residual_list_rec.eval_sum]. The [amounts] list may exceed the N≤8 unroll
    bound — that is the point of K1 (X6 BE-009). The CEK step budget
    ([Eval_reference.max_steps]) bounds the actual walk. *)

(** Compile a K1 recursive table-sum residual that is {e not} subject to the
    N≤[max_bulk_residual_n] unroll bound: the walk is a Z-combinator loop, so
    [amounts] may carry 9, 12, or more lovelace values without raising
    [invalid_arg]. Host extracts the amounts; the residual delegates to the X6
    substrate ([Cabol_backend.Residual_list_rec.compile_sum]). Accept iff
    sum(amounts) ≥ threshold.

    Note: unlike the W15/K2 Constr residuals, the X6 list is a flat [List Data]
    of [IData] ints (no [constrData] row shape); the recursion bar is the
    Z-combinator walk, not multi-column schema. This is the {b teaching} K1;
    see DEF-004 ([compile_constr_row_recursive_sum_residual]) for the
    product-hard Constr-row recursive path. *)
let compile_ncol_column_sum_residual ?config ~name ~ncols ~amount_col ~rows ~threshold ~reject_message __p1 =
  compile_ncol_column_sum_residual_with ?config ~name ~ncols ~amount_col ~rows ~threshold ~reject_message __p1

let compile_table_sum_recursive_residual_with ?requested_optimization ?config ?(name = "Karda-k1-table-rec")
    ?(reject_message = Residual_list_rec.default_reject) ~(amounts : int list)
    ~(threshold : int) () : Compile.compile_outcome =
  let _ = config in
  (* Delegate to the X6 substrate recursive residual. The substrate stamps
     [language_id = "cabol"]; the karda residual is the same Z-combinator walk,
     so we pass the karda [name] through (no re-stamp needed for the residual
     body — the language_id only affects compile config defaults, not the
     emitted walk). *)
  Residual_list_rec.compile_sum_with ?requested_optimization ~name ~reject_message ~threshold ~items:amounts
    ()

(** Compile + BE-009 evaluate the K1 recursive table-sum residual (Unit arg;
    the list is closed in the program). [amounts] may exceed N≤8. Returns
    [is_unit_success] on accept (sum≥thr) and [is_failure] on reject.

    The substrate [Residual_list_rec.eval_sum] does not take a [?name], so the
    karda [name] is threaded only through the compile-side wrapper. *)
let compile_table_sum_recursive_residual ?config ?name ?reject_message ~amounts ~threshold __p1 =
  compile_table_sum_recursive_residual_with ?config ?name ?reject_message ~amounts ~threshold __p1

let eval_table_sum_recursive_residual_with ?requested_optimization ?(name = "Karda-k1-table-rec")
    ?(reject_message = Residual_list_rec.default_reject) ~(amounts : int list)
    ~(threshold : int) () : Compile.compile_outcome * Eval_reference.t =
  let out =
    compile_table_sum_recursive_residual_with ?requested_optimization ~name ~reject_message ~amounts
      ~threshold ()
  in
  let ev =
    match out.artifacts with
    | None -> Eval_reference.Failure "K1 recursive table-sum compile failed"
    | Some arts -> Eval_reference.evaluate_validator arts
  in
  (out, ev)

(** {1 DEF-004 HIGH — product-hard Constr-row recursive bulk (Z combinator)}

    The flat K1 above ([compile_table_sum_recursive_residual] /
    [eval_table_sum_recursive_residual]) is a {b teaching alias}: it walks a
    flat [List Data] of [IData] ints by delegating to the X6 substrate
    ([Cabol_backend.Residual_list_rec]). That path proves the Z-combinator
    recursion bar (N>8, O(1) UPLC size) but does not exercise row-shaped
    [Constr] Data — the lovelace travels as a bare int, not inside a row.

    DEF-004 is the {b product-hard} path: the lovelace travels inside real
    [Constr 0 [IData lovelace]] rows, and the walk is a {b genuine recursive
    Z-combinator CEK loop} ([VBuiltin "fix"] + [PNullList]/[PHeadList]/
    [PTailList]) — not an N-unrolled [letcont] chain. Each step destructures
    a row on chain ([unConstrData]→[sndPair]→[headList]→[unIData]) and folds
    field0 (lovelace) into the accumulator with [addInteger]. A final
    [PLte threshold sum] selects accept/reject under [TIf].

    This is {e not} subject to the N≤[max_bulk_residual_n] unroll bound:
    [amounts] may carry 9, 12, or more lovelace values. The CEK step budget
    ([Eval_reference.max_steps]) bounds the actual walk.

    {b CEK honesty:} unlike the flat K1 list, the rows are built with
    [constrData], which [Eval_reference] {e does} reduce (since the table-row
    builtin landed in BE-009). So accept (sum≥thr → unit) and reject
    (sum<thr → Failure) are {e observable} under the in-tree CEK at N≥9. *)

(** Build residual CPS for the product-hard Constr-row recursive bulk: emit a
    [List Data] of [Constr 0 [IData lovelace]] rows (reusing
    [build_constr_rows_data]), then walk it with a strict Z combinator. Each
    step: [nullList] tests the loop; on a cons cell, [headList] takes a row,
    [tailList] advances, [unConstrData]→[sndPair]→[headList]→[unIData]
    projects field0 (lovelace), and [addInteger] folds it into the
    accumulator before recursing. On nil, [PLte threshold sum] selects
    halt unit / [TError].

    No [max_bulk_residual_n] bound and no [invalid_arg]: the walk is a
    Z-combinator loop, so [amounts] may carry any length (the CEK step
    budget is the only bound). Empty [amounts] sums to 0 (the built empty
    list walks zero times; the threshold check runs against a literal
    [int 0]). *)
let eval_table_sum_recursive_residual ?name ?reject_message ~amounts ~threshold __p1 =
  eval_table_sum_recursive_residual_with ?name ?reject_message ~amounts ~threshold __p1

let constr_row_recursive_sum_residual_program ~(name : string)
    ~(amounts : int list) ~(threshold : int) ~(reject_message : string) :
    Cps_ast.program =
  let sp = span_for name in
  let fresh_name = make_fresh_name () in
  (* Body of (self, xs, acc) →
     if null xs then (threshold ≤ acc ? halt : error)
     else let row = head xs; rest = tail xs in
          unConstrData row → Pair tag fields;
          sndPair → fields; headList fields → field0;
          unIData field0 → i; addInteger acc i → acc';
          self rest acc' *)
  let walk_body : Cps_ast.term =
    Cps_builder.letcont sp "d4_knull" [ "d4_isnil" ]
      (Cps_builder.if_ sp (Cps_builder.var sp "d4_isnil")
         (* nil: accept iff threshold ≤ acc *)
         (Cps_builder.letcont sp "d4_kge" [ "d4_ok" ]
            (Cps_builder.if_ sp (Cps_builder.var sp "d4_ok")
               (Cps_builder.halt sp (Cps_builder.unit sp))
               (Cps_builder.error sp reject_message))
            (Cps_builder.prim sp Cps_ast.PLte
               [ Cps_builder.int sp threshold; Cps_builder.var sp "acc" ]
               "d4_kge"))
         (* cons: project field0 (lovelace) from the head row and recurse. *)
         (Cps_builder.letcont sp "d4_khead" [ "d4_row" ]
            (Cps_builder.letcont sp "d4_ktail" [ "d4_rest" ]
               (Cps_builder.letcont sp "d4_kunc" [ "d4_pair" ]
                  (Cps_builder.letcont sp "d4_kfields" [ "d4_fields" ]
                     (Cps_builder.letcont sp "d4_kf0" [ "d4_field0" ]
                        (Cps_builder.letcont sp "d4_kuni" [ "d4_i" ]
                           (Cps_builder.letcont sp "d4_kadd" [ "d4_acc2" ]
                              (* self rest acc2 — recurse. *)
                              (Cps_ast.TApp
                                 ( Cps_ast.TVar "self",
                                   [
                                     Cps_builder.var sp "d4_rest";
                                     Cps_builder.var sp "d4_acc2";
                                   ] ))
                              (Cps_builder.prim sp Cps_ast.PAdd
                                 [
                                   Cps_builder.var sp "acc";
                                   Cps_builder.var sp "d4_i";
                                 ]
                                 "d4_kadd"))
                           (* unIData field0 → i. *)
                           (Cps_builder.prim sp Cps_ast.PUnIData
                              [ Cps_builder.var sp "d4_field0" ] "d4_kuni"))
                        (* headList fields → field0. *)
                        (Cps_builder.prim sp Cps_ast.PHeadList
                           [ Cps_builder.var sp "d4_fields" ] "d4_kf0"))
                     (* sndPair pair → fields. *)
                     (Cps_builder.prim sp Cps_ast.PSndPair
                        [ Cps_builder.var sp "d4_pair" ] "d4_kfields"))
                  (* unConstrData row → pair. *)
                  (Cps_builder.prim sp Cps_ast.PUnConstrData
                     [ Cps_builder.var sp "d4_row" ] "d4_kunc"))
               (* tailList xs → rest. *)
               (Cps_builder.prim sp Cps_ast.PTailList
                  [ Cps_builder.var sp "xs" ] "d4_ktail"))
            (* headList xs → row. *)
            (Cps_builder.prim sp Cps_ast.PHeadList
               [ Cps_builder.var sp "xs" ] "d4_khead"))
         )
      (Cps_builder.prim sp Cps_ast.PNullList
         [ Cps_builder.var sp "xs" ] "d4_knull")
  in
  (* fix (λself. λxs. λacc. walk_body) list 0 — strict Z combinator. *)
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
                      Cps_ast.TVar "xs";
                      Cps_ast.TApp
                        ( Cps_ast.TValue (Cps_ast.VBuiltin "lambda"),
                          [ Cps_ast.TVar "acc"; walk_body ] );
                    ] );
              ] );
        ] )
  in
  let body =
    build_constr_rows_data_with ~fresh_name sp amounts (fun list_var ->
        Cps_builder.let_ sp "d4_loop" fix_term
          (Cps_ast.TApp
             ( Cps_ast.TVar "d4_loop",
               [ Cps_builder.var sp list_var; Cps_builder.int sp 0 ] )))
  in
  Cps_builder.program ~name ~params:[ "ctx" ] ~body:(Cabol_cps.Cps_ast.strip_locations body) ()

(** Compile a DEF-004 product-hard Constr-row recursive bulk residual. The
    emitted UPLC contains real row builtins ([mkNilData]/[iData]/[mkCons]/
    [constrData] for the row build; [nullList]/[headList]/[tailList]/
    [unConstrData]/[sndPair]/[unIData] for the Z-combinator walk), a residual
    [addInteger] fold, and the [PLte] check. The walk is a genuine recursive
    Z combinator — UPLC size O(1) in N — so [amounts] may carry N≥9 without
    raising [invalid_arg]. Accept (sum≥thr → unit) and reject (sum<thr →
    Failure) are observable under BE-009 ([constrData] reduced). *)
let compile_constr_row_recursive_sum_residual_with ?requested_optimization ?config ~(name : string)
    ~(amounts : int list) ~(threshold : int) ~(reject_message : string) () :
    Compile.compile_outcome =
  (* DEF-012: hand residual, no locs — no empty source-map skeleton. *)
  let config =
    match config with
    | Some c -> c
    | None ->
        let c = default_config () in
        { c with emit_source_map = false }
  in
  let program =
    constr_row_recursive_sum_residual_program ~name ~amounts ~threshold
      ~reject_message
  in
  let input : Backend_input.t =
    {
      program;
      source_files = [];
      field_strategy = No_fields;
      language_id = "karda";
      language_version = "0.0.0";
      purpose = Some Script_context.Spending;
      source_map_locs = None;
    }
  in
  Compile.compile_from_cps ?requested_optimization config input

(** Compile + BE-009 evaluate the DEF-004 product-hard Constr-row recursive
    bulk residual (Unit arg; the row list is closed in the program). Accept
    iff sum(amounts) ≥ threshold. [amounts] may exceed N≤8. *)
let compile_constr_row_recursive_sum_residual ?config ~name ~amounts ~threshold ~reject_message __p1 =
  compile_constr_row_recursive_sum_residual_with ?config ~name ~amounts ~threshold ~reject_message __p1

let eval_constr_row_recursive_sum_residual_with ?requested_optimization ?(name = "Karda-d4-constr-rec")
    ~(amounts : int list) ~(threshold : int) ~(reject_message : string) () :
    Compile.compile_outcome * Eval_reference.t =
  let out =
    compile_constr_row_recursive_sum_residual_with ?requested_optimization ~name ~amounts ~threshold
      ~reject_message ()
  in
  let ev =
    match out.artifacts with
    | None -> Eval_reference.Failure "DEF-004 constr-row recursive compile failed"
    | Some arts -> Eval_reference.evaluate_validator arts
  in
  (out, ev)

(** {1 KARD-3 — group-then-residual bulk sum (host group_by + residual)}

    Host may [group_by] rows and select one pool (by group key). The
    selected pool's lovelace amounts feed the **same** [bulk_sum_residual_program]
    residual builder — a bounded multi-step [PAdd] chain + [PLte] threshold
    under [TIf]. This reuses the bulk-sum residual builder rather than
    forking a second CPS builder, and is deliberately stronger than
    [compile_decision] after a host fold. *)

(** Select one pool from a [group_by] result by group key.

    Returns the rows of the first matching group (insertion order), or []
    if no such key is present. *)
let eval_constr_row_recursive_sum_residual ?name ~amounts ~threshold ~reject_message __p1 =
  eval_constr_row_recursive_sum_residual_with ?name ~amounts ~threshold ~reject_message __p1

let group_pool ~(groups : (string * t) list) ~(key : string) : t =
  match List.assoc_opt key groups with
  | Some rows -> rows
  | None -> []

(** Host prep: [group_by] a table, select the [key] pool, and extract each
    of its rows' lovelace as [int] (the bounded per-group amount list for
    the residual builder). Empty pool → empty amount list. *)
let group_pool_amounts ~(key : string) (tbl : t) : int list =
  let groups = group_by (fun (r : row) -> r.key) tbl in
  let pool = group_pool ~groups ~key in
  List.map row_lovelace_int pool

(** Build residual CPS for a grouped pool: reuses
    [bulk_sum_residual_program] over the selected pool's amounts. The
    residual program is named [name:group=<key>] so the compiled artifact
    is self-describing about which pool was summed. *)
let group_sum_residual_program ~(name : string) ~(key : string) ~(amounts : int list)
    ~(threshold : int) ~(reject_message : string) : Cps_ast.program =
  bulk_sum_residual_program
    ~name:(Printf.sprintf "%s:group=%s" name key)
    ~amounts ~threshold ~reject_message

(** Compile a group-then-residual bulk-sum threshold proof.

    [key] selects the host [group_by] pool; [amounts] is that pool's
    per-row lovelace list (e.g. from [group_pool_amounts]). Residual CPS
    is the same multi-step [PAdd] + [PLte] chain as the flat bulk sum —
    not host-fold + [compile_decision] alone. *)
let compile_group_sum_residual_with ?requested_optimization ?config ~(name : string) ~(key : string)
    ~(amounts : int list) ~(threshold : int) ~(reject_message : string) () :
    Compile.compile_outcome =
  let config = Option.value config ~default:(default_config ()) in
  let program =
    group_sum_residual_program ~name ~key ~amounts ~threshold ~reject_message
  in
  let input : Backend_input.t =
    {
      program;
      source_files = [];
      field_strategy = No_fields;
      language_id = "karda";
      language_version = "0.0.0";
      purpose = Some Script_context.Spending;
      source_map_locs = None;
    }
  in
  Compile.compile_from_cps ?requested_optimization config input

(** W6 list-walk group variant: the selected pool's amounts feed
    [bulk_sum_list_walk_residual_program] (real [List Data] walk) instead of
    the int-chain [bulk_sum_residual_program]. Named [name:group=<key>:list]. *)
let compile_group_sum_residual ?config ~name ~key ~amounts ~threshold ~reject_message __p1 =
  compile_group_sum_residual_with ?config ~name ~key ~amounts ~threshold ~reject_message __p1

let group_sum_list_walk_residual_program ~(name : string) ~(key : string)
    ~(amounts : int list) ~(threshold : int) ~(reject_message : string) :
    Cps_ast.program =
  bulk_sum_list_walk_residual_program
    ~name:(Printf.sprintf "%s:group=%s:list" name key)
    ~amounts ~threshold ~reject_message

let compile_group_sum_list_walk_residual_with ?requested_optimization ?config ~(name : string) ~(key : string)
    ~(amounts : int list) ~(threshold : int) ~(reject_message : string) () :
    Compile.compile_outcome =
  let config = Option.value config ~default:(default_config ()) in
  let program =
    group_sum_list_walk_residual_program ~name ~key ~amounts ~threshold
      ~reject_message
  in
  let input : Backend_input.t =
    {
      program;
      source_files = [];
      field_strategy = No_fields;
      language_id = "karda";
      language_version = "0.0.0";
      purpose = Some Script_context.Spending;
      source_map_locs = None;
    }
  in
  Compile.compile_from_cps ?requested_optimization config input

(** {1 KARD-3 — group treasury residual + cost report}

    The {b treasury payout} residual: a payment table is grouped by recipient
    (host [group_by]); each pool's lovelace is summed on the host into a
    per-pool total; the per-pool totals are then residual-folded
    ([PAdd] + [PLte] under [TIf]) into a single treasury-wide sum and accepted
    iff it covers the treasury [obligation]. This is the KARD-3 treasury
    scenario — distinct from a single-pool [group_sum_residual_program] in that
    it folds across {e all} grouped pools, not one selected pool.

    The host per-pool summation is permitted (rows carry [Value.t]; summing a
    pool is pure OCaml, not a host fold that replaces the residual). The
    residual fold over per-pool totals is the on-chain decision term. Full
    on-chain group/table fusion remains OPEN (see KARD-4/5). *)

(** Host prep for the treasury residual: group [tbl] by [row.key], and for each
    pool (in first-appearance order) return its total lovelace as [int]. This
    is the bounded per-pool-total list the residual folds on chain. *)
let compile_group_sum_list_walk_residual ?config ~name ~key ~amounts ~threshold ~reject_message __p1 =
  compile_group_sum_list_walk_residual_with ?config ~name ~key ~amounts ~threshold ~reject_message __p1

let group_pool_totals (tbl : t) : int list =
  group_by (fun (r : row) -> r.key) tbl
  |> List.map (fun (_, rows) -> Z.to_int (sum_lovelace rows))

(** Build the KARD-3 treasury residual CPS: residual-fold [pool_totals]
    ([PAdd]) and accept iff the on-chain sum covers [obligation]
    ([PLte obligation sum] under [TIf]). The host has already collapsed each
    pool to one total; the residual is the cross-pool treasury decision. *)
let treasury_residual_program ~(name : string) ~(pool_totals : int list)
    ~(obligation : int) ~(reject_message : string) : Cps_ast.program =
  bulk_sum_residual_program
    ~name:(Printf.sprintf "%s:treasury" name)
    ~amounts:pool_totals ~threshold:obligation ~reject_message

(** Compile a KARD-3 group treasury residual. [tbl] is grouped by key; each
    pool's lovelace is host-summed to a total; the per-pool totals are
    residual-folded and accepted iff their sum ≥ [obligation]. [purpose]
    defaults to [Spending]. *)
let compile_treasury_residual_with ?requested_optimization ?config
    ?(purpose : Script_context.purpose option = Some Script_context.Spending)
    ~(name : string) ~(tbl : t) ~(obligation : int) ~(reject_message : string) () :
    Compile.compile_outcome =
  let pool_totals = group_pool_totals tbl in
  let config = Option.value config ~default:(default_config ()) in
  let program =
    treasury_residual_program ~name ~pool_totals ~obligation ~reject_message
  in
  let input : Backend_input.t =
    {
      program;
      source_files = [];
      field_strategy = No_fields;
      language_id = "karda";
      language_version = "0.0.0";
      purpose;
      source_map_locs = None;
    }
  in
  Compile.compile_from_cps ?requested_optimization config input

(** The KARD-3 cost report helpers ([pluc_cost_of_group_residual],
    [string_of_pluc_cost]) are defined after the [pluc_cost] type below (W12),
    since they return [pluc_cost]. *)

(** {1 KARD-4 — bounded host join + residual sum over joined amounts}

    Host **inner equi-join** of two tables on key extractors produces a bounded
    list of joined rows; each joined row contributes one int amount (left
    lovelace + right lovelace on the match) to the **existing**
    [bulk_sum_residual_program] residual builder (multi-step [PAdd] + [PLte]
    threshold under [TIf]). This reuses the bulk-sum residual builder rather
    than forking a second CPS builder, and is deliberately stronger than
    [compile_decision] after a host fold of the join.

    Bounds: joined cardinality ≤ [max_join_cardinality] (== [max_bulk_residual_n]
    = 8); [join_on] raises [invalid_arg] if the bounded unroll would exceed it.
    Full on-chain join UPLC / unbounded join cardinality remain open — this is a
    host join feeding a residual, not on-chain join fusion. *)

(** One joined row from an inner equi-join: the matched key + both sides. *)
let compile_treasury_residual ?config ?purpose ~name ~tbl ~obligation ~reject_message __p1 =
  compile_treasury_residual_with ?config ?purpose ~name ~tbl ~obligation ~reject_message __p1

type joined_row = {
  join_key : string;
  left : row;
  right : row;
}

type joined = joined_row list

(** Dedicated bound for join cardinality. Equal to [max_bulk_residual_n] so a
    joined amount list always fits the residual bulk-sum builder. *)
let max_join_cardinality = max_bulk_residual_n

(** Inner equi-join of [left] and [right] on key extractors.

    For each left row (in order) and each right row (in order) whose
    [key_of_left] / [key_of_right] keys are equal, emit one [joined_row]. This
    is a bounded nested-loop join; it raises [invalid_arg] if the result would
    exceed [max_join_cardinality] (use a smaller fixture or [filter] first).
    Order is left-major, then right-intra-order within each left row. *)
let join_on ~(key_of_left : row -> string) ~(key_of_right : row -> string)
    ~(left : t) ~(right : t) : joined =
  let acc = ref [] in
  let count = ref 0 in
  List.iter
    (fun l ->
      let kl = key_of_left l in
      List.iter
        (fun r ->
          let kr = key_of_right r in
          if String.equal kl kr then begin
            incr count;
            if !count > max_join_cardinality then
              invalid_arg
                (Printf.sprintf
                   "Array_core.join_on: joined cardinality exceeds bound %d"
                   max_join_cardinality);
            acc := { join_key = kl; left = l; right = r } :: !acc
          end)
        right)
    left;
  List.rev !acc

(** Per-match contribution rule: each joined row contributes
    [left lovelace + right lovelace] as one int amount. Documented + tested;
    order follows [join_on] (left-major). *)
let join_amounts (js : joined) : int list =
  List.map
    (fun jr -> row_lovelace_int jr.left + row_lovelace_int jr.right)
    js

(** Host prep convenience: [join_on] then [join_amounts] in one step. *)
let join_amounts_on ~(key_of_left : row -> string) ~(key_of_right : row -> string)
    ~(left : t) ~(right : t) : int list =
  join_amounts (join_on ~key_of_left ~key_of_right ~left ~right)

(** Build residual CPS for a join-then-sum: reuses [bulk_sum_residual_program]
    over the joined amounts. The residual program is named [name:join] so the
    compiled artifact is self-describing about the join residual path. *)
let join_sum_residual_program ~(name : string) ~(amounts : int list)
    ~(threshold : int) ~(reject_message : string) : Cps_ast.program =
  bulk_sum_residual_program
    ~name:(Printf.sprintf "%s:join" name)
    ~amounts ~threshold ~reject_message

(** Compile a join-then-residual-sum threshold proof.
    [amounts] is the joined per-match amount list (e.g. from [join_amounts]).
    Residual CPS is the same multi-step [PAdd] + [PLte] chain as the flat bulk
    sum — not host-fold + [compile_decision] alone. *)
let compile_join_sum_residual_with ?requested_optimization ?config ~(name : string) ~(amounts : int list)
    ~(threshold : int) ~(reject_message : string) () : Compile.compile_outcome =
  let config = Option.value config ~default:(default_config ()) in
  let program =
    join_sum_residual_program ~name ~amounts ~threshold ~reject_message
  in
  let input : Backend_input.t =
    {
      program;
      source_files = [];
      field_strategy = No_fields;
      language_id = "karda";
      language_version = "0.0.0";
      purpose = Some Script_context.Spending;
      source_map_locs = None;
    }
  in
  Compile.compile_from_cps ?requested_optimization config input

(** W6 list-walk join variant: the joined amounts feed
    [bulk_sum_list_walk_residual_program] (real [List Data] walk) instead of
    the int-chain [bulk_sum_residual_program]. Named [name:join:list]. *)
let compile_join_sum_residual ?config ~name ~amounts ~threshold ~reject_message __p1 =
  compile_join_sum_residual_with ?config ~name ~amounts ~threshold ~reject_message __p1

let join_sum_list_walk_residual_program ~(name : string) ~(amounts : int list)
    ~(threshold : int) ~(reject_message : string) : Cps_ast.program =
  bulk_sum_list_walk_residual_program
    ~name:(Printf.sprintf "%s:join:list" name)
    ~amounts ~threshold ~reject_message

let compile_join_sum_list_walk_residual_with ?requested_optimization ?config ~(name : string)
    ~(amounts : int list) ~(threshold : int) ~(reject_message : string) () :
    Compile.compile_outcome =
  let config = Option.value config ~default:(default_config ()) in
  let program =
    join_sum_list_walk_residual_program ~name ~amounts ~threshold
      ~reject_message
  in
  let input : Backend_input.t =
    {
      program;
      source_files = [];
      field_strategy = No_fields;
      language_id = "karda";
      language_version = "0.0.0";
      purpose = Some Script_context.Spending;
      source_map_locs = None;
    }
  in
  Compile.compile_from_cps ?requested_optimization config input

(** {1 KARD-5 — dense matrix row-sum residual (seed, N/M ≤ 4)}

    A fixed **small dense matrix** of ints (lovelace or plain amounts):
    host prep computes per-row sums (or one selected row's cells) as a bounded
    [int list] of length ≤ 4, then feeds the **existing**
    [bulk_sum_residual_program] residual builder (multi-step [PAdd] + [PLte]
    threshold under [TIf]). This reuses the bulk-sum residual builder rather
    than forking a second CPS builder, and is deliberately stronger than
    [compile_decision] after a host fold.

    This is a **seed**: fixed dimensions, not unbounded; not full higher-rank
    ArrayCore matrix kernels. N/M ≤ [max_matrix_dim] = 4 enforced by
    [matrix_row_sums] / [matrix_row_cells]. *)

(** Dense matrix of ints: rows × cols. Fixed dims (N rows, M cols) with
    N, M ≤ [max_matrix_dim]. *)
let compile_join_sum_list_walk_residual ?config ~name ~amounts ~threshold ~reject_message __p1 =
  compile_join_sum_list_walk_residual_with ?config ~name ~amounts ~threshold ~reject_message __p1

type matrix = int list list

(** Bound for matrix dimensions (rows and cols). *)
let max_matrix_dim = 4

(** Validate a fixed dense matrix: rectangular, N rows ≤ [max_matrix_dim],
    M cols ≤ [max_matrix_dim]. Raises [invalid_arg] with a precise message
    otherwise. Empty matrix ([]) is rejected (no residual to build). *)
let validate_matrix ~(context : string) (m : matrix) : unit =
  let n = List.length m in
  if n = 0 then
    invalid_arg
      (Printf.sprintf "Array_core.%s: empty matrix (no rows)" context);
  if n > max_matrix_dim then
    invalid_arg
      (Printf.sprintf "Array_core.%s: %d rows exceed bound %d" context n
         max_matrix_dim);
  let cols = List.length (List.hd m) in
  if cols > max_matrix_dim then
    invalid_arg
      (Printf.sprintf "Array_core.%s: %d cols exceed bound %d" context cols
         max_matrix_dim);
  List.iteri
    (fun i row ->
      let c = List.length row in
      if c <> cols then
        invalid_arg
          (Printf.sprintf
             "Array_core.%s: row %d has %d cols, expected %d (not rectangular)"
             context i c cols))
    m

(** Per-row sums of a dense matrix: each row → sum of its cells.
    Returns an [int list] of length N (rows). Validates the matrix first
    (N, M ≤ [max_matrix_dim], rectangular, non-empty). *)
let matrix_row_sums (m : matrix) : int list =
  validate_matrix ~context:"matrix_row_sums" m;
  List.map (List.fold_left ( + ) 0) m

(** Cells of one selected row (0-indexed) of a dense matrix. Validates the
    matrix first, then bounds-checks the row index. Returns the row's cells
    as an [int list] of length M. *)
let matrix_row_cells ~(row : int) (m : matrix) : int list =
  validate_matrix ~context:"matrix_row_cells" m;
  let n = List.length m in
  if row < 0 || row >= n then
    invalid_arg
      (Printf.sprintf
         "Array_core.matrix_row_cells: row index %d out of bounds [0,%d)" row n);
  List.nth m row

(** Build residual CPS for a matrix row-sum (or row-cells) proof: reuses
    [bulk_sum_residual_program] over the prepared amount list. The residual
    program is named [name:matrix] so the compiled artifact is self-describing
    about the matrix residual path. *)
let matrix_row_sum_residual_program ~(name : string) ~(amounts : int list)
    ~(threshold : int) ~(reject_message : string) : Cps_ast.program =
  bulk_sum_residual_program
    ~name:(Printf.sprintf "%s:matrix" name)
    ~amounts ~threshold ~reject_message

(** Compile a matrix row-sum residual threshold proof.
    [amounts] is the per-row-sum list (e.g. from [matrix_row_sums]) or one
    row's cells (e.g. from [matrix_row_cells]). Residual CPS is the same
    multi-step [PAdd] + [PLte] chain as the flat bulk sum — not host-fold +
    [compile_decision] alone. *)
let compile_matrix_row_sum_residual_with ?requested_optimization ?config ~(name : string) ~(amounts : int list)
    ~(threshold : int) ~(reject_message : string) () : Compile.compile_outcome =
  let config = Option.value config ~default:(default_config ()) in
  let program =
    matrix_row_sum_residual_program ~name ~amounts ~threshold ~reject_message
  in
  let input : Backend_input.t =
    {
      program;
      source_files = [];
      field_strategy = No_fields;
      language_id = "karda";
      language_version = "0.0.0";
      purpose = Some Script_context.Spending;
      source_map_locs = None;
    }
  in
  Compile.compile_from_cps ?requested_optimization config input

(** W6 list-walk matrix variant: the row-sums/cells feed
    [bulk_sum_list_walk_residual_program] (real [List Data] walk) instead of
    the int-chain [bulk_sum_residual_program]. Named [name:matrix:list]. *)
let compile_matrix_row_sum_residual ?config ~name ~amounts ~threshold ~reject_message __p1 =
  compile_matrix_row_sum_residual_with ?config ~name ~amounts ~threshold ~reject_message __p1

let matrix_row_sum_list_walk_residual_program ~(name : string)
    ~(amounts : int list) ~(threshold : int) ~(reject_message : string) :
    Cps_ast.program =
  bulk_sum_list_walk_residual_program
    ~name:(Printf.sprintf "%s:matrix:list" name)
    ~amounts ~threshold ~reject_message

let compile_matrix_row_sum_list_walk_residual_with ?requested_optimization ?config ~(name : string)
    ~(amounts : int list) ~(threshold : int) ~(reject_message : string) () :
    Compile.compile_outcome =
  let config = Option.value config ~default:(default_config ()) in
  let program =
    matrix_row_sum_list_walk_residual_program ~name ~amounts ~threshold
      ~reject_message
  in
  let input : Backend_input.t =
    {
      program;
      source_files = [];
      field_strategy = No_fields;
      language_id = "karda";
      language_version = "0.0.0";
      purpose = Some Script_context.Spending;
      source_map_locs = None;
    }
  in
  Compile.compile_from_cps ?requested_optimization config input

(** {1 Pretty / surface (KARD-0)} *)

(** One-line pretty for a row (key + lovelace). *)
let compile_matrix_row_sum_list_walk_residual ?config ~name ~amounts ~threshold ~reject_message __p1 =
  compile_matrix_row_sum_list_walk_residual_with ?config ~name ~amounts ~threshold ~reject_message __p1

let string_of_row (r : row) : string =
  Printf.sprintf "%s:%d" r.key (row_lovelace_int r)

(** Stable table pretty: rows joined by ["; "], empty → ["(empty)"]. *)
let string_of_table (tbl : t) : string =
  match tbl with
  | [] -> "(empty)"
  | _ -> String.concat "; " (List.map string_of_row tbl)

(** Parse a single [key:lovelace] cell back into a lovelace-only row.
    [key] may not contain [:]; [lovelace] must be a non-negative int. *)
let row_of_string (s : string) : row option =
  match String.split_on_char ':' s with
  | [ key; nstr ] when String.length nstr > 0 && String.length key > 0 ->
      (try
         let n = int_of_string nstr in
         if n >= 0 then Some (row_of_lovelace ~key ~lovelace:n) else None
       with Failure _ -> None)
  | _ -> None

(** Parse [string_of_table]'s output. ["(empty)"] → [[empty]]; otherwise each
    ["; "]-separated cell via [row_of_string], dropping any that fail. *)
let table_of_string (s : string) : t =
  if s = "(empty)" then empty
  else
    let cells =
      List.map String.trim (String.split_on_char ';' (String.trim s))
    in
    List.filter_map row_of_string cells

(** Decision label pretty (accept/reject residual tag). *)
let string_of_decision ~(name : string) ~(accept : bool) : string =
  Printf.sprintf "%s → %s" name (if accept then "ACCEPT" else "REJECT")

(* ========================================================================== *)
(* {1 W12 — measured residual cost (KARD-2 evidence bar)}                     *)
(* ========================================================================== *)

(** Ledger execution cost reported by [pluc] (CPU steps + memory units).
    [None] fields when [pluc] is absent or the output could not be parsed. *)
type pluc_cost = {
  cpu : int option;
  mem : int option;
}

(** Is [pluc] on [PATH]? Cost measurement is only asserted when this is true —
    pluc-dependent tests skip (not fail) on machines without pluc. *)
let pluc_on_path () : bool =
  Sys.command "command -v pluc >/dev/null 2>&1" = 0

(** Parse a [pluc] [--costs-stdout] line of the form [({cpu: N | mem: N})]
    into a [pluc_cost]. Returns [{cpu = None; mem = None}] when the line does
    not match, so callers can tell "pluc ran but produced no costs" from a
    parse failure. Hand-rolled (no [Str] dependency) — scans for the [cpu:] /
    [mem:] markers and reads the following run of digits. *)
let parse_pluc_cost (line : string) : pluc_cost =
  let len = String.length line in
  (* Find the integer immediately following the marker [prefix]. Returns
     [Some n] when a run of digits follows the marker, [None] otherwise. *)
  let find_int_after (prefix : string) : int option =
    let plen = String.length prefix in
    let rec scan i =
      if i + plen > len then None
      else if String.sub line i plen = prefix then begin
        let j = ref (i + plen) in
        while !j < len && (line.[!j] = ' ' || line.[!j] = '\t') do incr j done;
        let start = !j in
        while !j < len && line.[!j] >= '0' && line.[!j] <= '9' do incr j done;
        (* L42: bounded parse. An implausible run of digits (>15) is not a
           cost line — refuse to match it instead of tripping
           [int_of_string] overflow ([Failure] on the host). *)
        let digits = !j - start in
        if digits = 0 then None
        else if digits > 15 then None
        else Some (int_of_string (String.sub line start digits))
      end
      else scan (i + 1)
    in
    scan 0
  in
  { cpu = find_int_after "cpu:"; mem = find_int_after "mem:" }

(** First non-empty line of [text] — surfaces pluc's own diagnostic in
    bounded-failure messages (M38). *)
let first_nonempty_line (text : string) : string =
  match
    List.filter (fun line -> line <> "") (String.split_on_char '\n' text)
  with
  | line :: _ -> line
  | [] -> ""

(** Measure the ledger cost of [uplc_text] via [pluc --costs-stdout]. Writes
    the UPLC to a temp file, runs [pluc] through the contained bounded
    runner, captures the trailing cost line, and parses it into a
    [pluc_cost]. [apply], when given, is passed to pluc via [--arg] as its
    own argv element — shell-free, so quotes in [apply] cannot break the
    command (M38) — to execute the program body (residuals are
    [program (lam ctx body)] and need a dummy argument to run the walk).
    A missing, failing, or hung [pluc] is bounded with a diagnostic naming
    the tool phase and, where available, pluc's own first stderr line.
    Callers must guard with [pluc_on_path]. *)
let pluc_cost_of_uplc ?(apply : string option) (uplc_text : string) :
    (pluc_cost, string) result =
  let module Pluc = Cabol_backend.Pluc_process in
  if String.length uplc_text > Pluc.max_input_bytes then
    Error
      (Printf.sprintf "pluc cost input exceeds %d-byte cap"
         Pluc.max_input_bytes)
  else
    Pluc.with_temp_files ~prefix:"karda_cost_"
      (fun input _output ->
        match Pluc.try_write_text input uplc_text with
        | Error _ as error -> error
        | Ok () -> (
            let argv =
              match apply with
              | None -> [| "pluc"; "--costs-stdout"; input |]
              | Some a -> Array.of_list (Pluc.argv_costs_stdout ~arg:a ~input)
            in
            match
              Pluc.run_contained ~program:"pluc" ~argv
                ~environment:(Unix.environment ())
                ~cwd:(Sys.getcwd ())
                ~stdin:Pluc.Dev_null_stdin ~wall_seconds:120.0
                ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
                ~output_bytes:Pluc.max_output_bytes
            with
            | Error failure -> Error (Pluc.contained_failure_message failure)
            | Ok result -> (
                match result.Pluc.status with
                | Pluc.Exited 0 ->
                    (* pluc echoes the program to stdout; the cost line
                       "({cpu: N | mem: N})" lands on stdout when run without
                       [--arg] and on stderr when the applied run executes —
                       scan both, last match wins. *)
                    let lines_of text =
                      List.filter (fun line -> line <> "")
                        (String.split_on_char '\n' text)
                    in
                    let contains needle line =
                      let n = String.length needle in
                      let limit = String.length line - n in
                      let rec loop i =
                        i <= limit
                        && (String.sub line i n = needle || loop (i + 1))
                      in
                      n = 0 || loop 0
                    in
                    let cost_line =
                      List.find_opt (contains "cpu:")
                        (List.rev
                           (lines_of (Bytes.to_string result.Pluc.stdout)
                           @ lines_of (Bytes.to_string result.Pluc.stderr)))
                    in
                    (match cost_line with
                     | Some line -> Ok (parse_pluc_cost line)
                     | None -> Error "pluc ran but emitted no cost line")
                | Pluc.Exited code ->
                    (* pluc reports parse errors on stderr but evaluation
                       diagnostics (e.g. type mismatch) on stdout — surface
                       whichever carries the cause. *)
                    let cause =
                      match
                        first_nonempty_line (Bytes.to_string result.Pluc.stderr)
                      with
                      | "" -> first_nonempty_line (Bytes.to_string result.Pluc.stdout)
                      | line -> line
                    in
                    if cause = "" then
                      Error
                        (Printf.sprintf
                           "pluc --costs-stdout failed (exit %d); ensure pluc on PATH"
                           code)
                    else
                      Error
                        (Printf.sprintf "pluc --costs-stdout failed (exit %d): %s"
                           code cause)
                | Pluc.Signaled signal ->
                    Error
                      (Printf.sprintf
                         "pluc --costs-stdout was killed by signal %d" signal))))

(** Measure the ledger cost of a bulk list-walk residual built from
    [amounts]/[threshold] (same builder as
    [bulk_sum_list_walk_residual_program]). The residual is
    [program (lam ctx body)], so pluc is given [--arg '(con unit ())'] — a
    dummy ScriptContext stand-in — to force the walk to execute; without it
    pluc reports only the parse+wrap baseline. Use an accepting threshold
    (sum ≥ threshold) so the walk returns unit rather than hitting [TError].
    [Error] when the residual fails to compile or [pluc] fails. *)
let pluc_cost_of_residual_with ?requested_optimization ?(config = default_config ()) ~(name : string)
    ~(amounts : int list) ~(threshold : int) ~(reject_message : string) () :
    (pluc_cost, string) result =
  let out =
    compile_bulk_sum_list_walk_residual_with ?requested_optimization ~config ~name ~amounts ~threshold
      ~reject_message ()
  in
  match out.Compile.artifacts with
  | None -> Error "no artifacts (residual compile failed before pluc)"
  | Some arts ->
      pluc_cost_of_uplc ~apply:"(con unit ())"
        arts.Backend_artifacts.uplc_text

(** {2 W15 table-row cost report (pluc)}

    The measured ledger cost of the W15 table-row residual in real Cardano
    execution units via [pluc --costs-stdout] — the KARD-2 {b table-shaped}
    measured-residual bar. Mirrors [pluc_cost_of_residual] (W12, KARD-2) but
    measures the [Constr 0 [IData lovelace]] table-row walk, not the flat
    int-list walk. [pluc] (0.2.0) supports [constrData], so the residual
    measures even though the in-tree [Eval_reference] does not reduce
    [constrData]. *)

(** Measure the ledger cost of a W15 table-row residual built from
    [amounts]/[threshold] (same builder as
    [bulk_table_row_sum_residual_program]). The residual is
    [program (lam ctx body)], so pluc is given [--arg '(con unit ())'] to
    force the row build + walk to execute. Use an accepting [threshold] so the
    walk returns unit rather than hitting [TError] (pluc exits non-zero on
    [TError]). [Error] when the residual fails to compile or [pluc] fails. *)
let pluc_cost_of_residual ?config ~name ~amounts ~threshold ~reject_message __p1 =
  pluc_cost_of_residual_with ?config ~name ~amounts ~threshold ~reject_message __p1

let pluc_cost_of_table_row_residual_with ?requested_optimization ?(config = default_config ()) ~(name : string)
    ~(amounts : int list) ~(threshold : int) ~(reject_message : string) () :
    (pluc_cost, string) result =
  let out =
    compile_bulk_table_row_sum_residual_with ?requested_optimization ~config ~name ~amounts ~threshold
      ~reject_message ()
  in
  match out.Compile.artifacts with
  | None -> Error "no artifacts (table-row residual compile failed before pluc)"
  | Some arts ->
      pluc_cost_of_uplc ~apply:"(con unit ())"
        arts.Backend_artifacts.uplc_text

(** {2 KARD-3 cost report (pluc)}

    The measured ledger cost of the KARD-3 group residual in real Cardano
    execution units via [pluc --costs-stdout] — the KARD-3 "cost report".
    Mirrors [pluc_cost_of_residual] (W12, KARD-2) but measures the list-walk
    group residual (the W11 bridge residual the group pool delegates to). *)

(** Measure the ledger cost of a group-sum list-walk residual built from
    [amounts]/[threshold] (same builder as
    [group_sum_list_walk_residual_program]). The residual is
    [program (lam ctx body)], so pluc is given [--arg '(con unit ())'] to
    force the walk to execute. Use an accepting [threshold]. [Error] when the
    residual fails to compile or [pluc] fails. *)
let pluc_cost_of_table_row_residual ?config ~name ~amounts ~threshold ~reject_message __p1 =
  pluc_cost_of_table_row_residual_with ?config ~name ~amounts ~threshold ~reject_message __p1

let pluc_cost_of_group_residual_with ?requested_optimization ?(config = default_config ()) ~(name : string)
    ~(key : string) ~(amounts : int list) ~(threshold : int)
    ~(reject_message : string) () : (pluc_cost, string) result =
  let out =
    compile_group_sum_list_walk_residual_with ?requested_optimization ~config ~name ~key ~amounts ~threshold
      ~reject_message ()
  in
  match out.Compile.artifacts with
  | None -> Error "no artifacts (group residual compile failed before pluc)"
  | Some arts ->
      pluc_cost_of_uplc ~apply:"(con unit ())"
        arts.Backend_artifacts.uplc_text

(** KARD-4: measure filter+map fusion residual under pluc (accepting thr). *)
let pluc_cost_of_group_residual ?config ~name ~key ~amounts ~threshold ~reject_message __p1 =
  pluc_cost_of_group_residual_with ?config ~name ~key ~amounts ~threshold ~reject_message __p1

let pluc_cost_of_fusion_residual_with ?requested_optimization ?(config = default_config ()) ~(name : string)
    ~(amounts : int list) ~(min_keep : int) ~(mode : map_mode)
    ~(threshold : int) ~(reject_message : string) () : (pluc_cost, string) result
    =
  let out =
    compile_bulk_filter_map_sum_list_walk_residual_with ?requested_optimization ~config ~name ~amounts
      ~min_keep ~mode ~threshold ~reject_message ()
  in
  match out.Compile.artifacts with
  | None -> Error "no artifacts (fusion residual compile failed before pluc)"
  | Some arts ->
      pluc_cost_of_uplc ~apply:"(con unit ())"
        arts.Backend_artifacts.uplc_text

(** KARD-5: measure scan residual under pluc (accepting thr). *)
let pluc_cost_of_fusion_residual ?config ~name ~amounts ~min_keep ~mode ~threshold ~reject_message __p1 =
  pluc_cost_of_fusion_residual_with ?config ~name ~amounts ~min_keep ~mode ~threshold ~reject_message __p1

let pluc_cost_of_scan_residual_with ?requested_optimization ?(config = default_config ()) ~(name : string)
    ~(amounts : int list) ~(threshold : int) ~(reject_message : string) () :
    (pluc_cost, string) result =
  let out =
    compile_bulk_scan_sum_list_walk_residual_with ?requested_optimization ~config ~name ~amounts ~threshold
      ~reject_message ()
  in
  match out.Compile.artifacts with
  | None -> Error "no artifacts (scan residual compile failed before pluc)"
  | Some arts ->
      pluc_cost_of_uplc ~apply:"(con unit ())"
        arts.Backend_artifacts.uplc_text

(** Render a single-line KARD-3 cost report from a [pluc_cost]: the form an
    audit pack / plan viewer prints. ["cpu=N mem=N"] when both present,
    ["cpu=N mem=?"] / ["?"] fragments when partial, ["unmeasured"] when both
    [None]. Pure (no pluc call); pairs with
    [pluc_cost_of_group_residual]. *)
let pluc_cost_of_scan_residual ?config ~name ~amounts ~threshold ~reject_message __p1 =
  pluc_cost_of_scan_residual_with ?config ~name ~amounts ~threshold ~reject_message __p1

let string_of_pluc_cost (c : pluc_cost) : string =
  let cpu = match c.cpu with Some n -> string_of_int n | None -> "?" in
  let mem = match c.mem with Some n -> string_of_int n | None -> "?" in
  if c.cpu = None && c.mem = None then "unmeasured"
  else Printf.sprintf "cpu=%s mem=%s" cpu mem

(** {1 KARD-6 — axis/key diagnostic helper (seed)}

    A pure-string diagnostic over a [group_by] axis: surfaces missing-key,
    duplicate-key, and empty-axis conditions a plan viewer / audit pack
    would want to flag. Not a compiler [Diagnostic] yet — seed only. *)

(** Diagnostic severity for an axis/key finding. *)
type axis_severity = Axis_info | Axis_warn

let string_of_axis_severity = function
  | Axis_info -> "INFO"
  | Axis_warn -> "WARN"

(** One axis/key diagnostic finding: severity + human-readable message. *)
type axis_finding = {
  severity : axis_severity;
  message : string;
}

(** Build axis/key findings for a table grouped by [key_of].

    Reports, in order:
    - empty axis (no rows)
    - duplicate keys (a group with more than one row) — one finding per
      such key, keyed WARN
    - missing key (a [want] key absent from the axis) — one finding per
      such key, keyed WARN *)
let axis_findings ?(want : string list = []) ~(key_of : row -> string)
    (tbl : t) : axis_finding list =
  let groups = group_by key_of tbl in
  let present_keys = List.map fst groups in
  let has_dup =
    List.filter_map
      (fun (k, rs) ->
        if List.length rs > 1 then
          Some
            {
              severity = Axis_warn;
              message =
                Printf.sprintf "duplicate key %S: %d rows" k (List.length rs);
            }
        else None)
      groups
  in
  let missing =
    List.filter_map
      (fun k ->
        if List.mem k present_keys then None
        else
          Some
            {
              severity = Axis_warn;
              message = Printf.sprintf "missing key %S" k;
            })
      want
  in
  let empty_axis =
    if groups = [] then
      [ { severity = Axis_info; message = "empty axis: no rows" } ]
    else []
  in
  empty_axis @ has_dup @ missing

(** Single-line axis/key diagnostic summary: [severity: message] lines joined
    by ["; "], or ["axis ok"] when there are no findings. *)
let diagnostic_axis_key ?(want : string list = []) ~(key_of : row -> string)
    (tbl : t) : string =
  let findings = axis_findings ~want ~key_of tbl in
  if findings = [] then "axis ok"
  else
    String.concat "; "
      (List.map
         (fun f ->
           Printf.sprintf "%s: %s" (string_of_axis_severity f.severity)
             f.message)
         findings)

(** {1 Fixtures} *)

(** Two input rows: 2 ADA + 1 ADA (total 3 ADA). *)
let fixture_inputs () : t =
  empty
  |> fun t -> add t (row_of_lovelace ~key:"utxo-in-0" ~lovelace:2_000_000)
  |> fun t -> add t (row_of_lovelace ~key:"utxo-in-1" ~lovelace:1_000_000)

(** Two output rows totalling 3 ADA (conserved), different split. *)
let fixture_outputs_conserved () : t =
  empty
  |> fun t -> add t (row_of_lovelace ~key:"utxo-out-0" ~lovelace:1_500_000)
  |> fun t -> add t (row_of_lovelace ~key:"utxo-out-1" ~lovelace:1_500_000)

(** Two output rows totalling 4 ADA — breaks conservation. *)
let fixture_outputs_minted () : t =
  empty
  |> fun t -> add t (row_of_lovelace ~key:"utxo-out-0" ~lovelace:3_000_000)
  |> fun t -> add t (row_of_lovelace ~key:"utxo-out-1" ~lovelace:1_000_000)

(** Required obligation bag: 2 ADA + 3 of [deadbeef/MyToken]. *)
let fixture_obligation () : Value.t =
  (row_of_value ~key:"_" ~lovelace:2_000_000
     ~assets:[ ("deadbeef", "MyToken", 3) ] ())
  .value

(** A covering bag: 3 ADA + 5 tokens. *)
let fixture_covering_bag () : Value.t =
  (row_of_value ~key:"_" ~lovelace:3_000_000
     ~assets:[ ("deadbeef", "MyToken", 5) ] ())
  .value

(** A short bag: 1 ADA + 1 token (covers neither lovelace nor tokens). *)
let fixture_short_bag () : Value.t =
  (row_of_value ~key:"_" ~lovelace:1_000_000
     ~assets:[ ("deadbeef", "MyToken", 1) ] ())
  .value
