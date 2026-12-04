(** Karda ArrayCore host module — M3 prototype.

    Bulk algebra over keyed rows carrying [Cabol_kernel.Value.t]:
    map / filter / group_by / reduce plus monoidal aggregation, and two
    host proofs (C05 conservation, C02 obligation) that lower to the
    shared accept/reject CPS path under [Backend_input.No_fields].

    Host IR only — not PasCard [Ast]/[Lower], not a UPLC emitter. *)

open Cabol_kernel

(** {1 Row / table} *)

(** One keyed row: group key + sparse multi-asset [Value.t] payload. *)
type row = {
  key : string;
  value : Value.t;
}

type t = row list

val empty : t

val make_row : key:string -> value:Value.t -> row

val row_of_lovelace : key:string -> lovelace:int -> row

val asset_class : policy:string -> name:string -> Value.asset_class

val row_of_value :
  key:string -> lovelace:int -> ?assets:(string * string * int) list -> unit -> row

val add : t -> row -> t

(** {1 Bulk ops} *)

val map : (row -> row) -> t -> t

val filter : (row -> bool) -> t -> t

val reduce : ('acc -> row -> 'acc) -> 'acc -> t -> 'acc

(** Group rows by key, preserving first-appearance order of groups and
    original order within each group. *)
val group_by : (row -> string) -> t -> (string * t) list

val length : t -> int

(** {1 Aggregation} *)

val sum_lovelace : t -> Z.t

val sum_values : t -> Value.t

val sum_asset : Value.asset_class -> t -> Z.t

val row_lovelace_int : row -> int

(** {1 Keyed lookup (KARD-1)}

    First-match / all-match by key. Missing keys are explicit [None] / [].
    Default extractor is [fun r -> r.key]. *)

val lookup : ?key_of:(row -> string) -> key:string -> t -> row option

val lookup_all : ?key_of:(row -> string) -> key:string -> t -> t

val lookup_lovelace : ?key_of:(row -> string) -> key:string -> t -> int option

(** Full multi-asset [Value.t] at [key] (the keyed {b Value} lookup host, KARD-1).
    [None] when the key is absent. Pairs with [lookup_lovelace] for token
    obligations in a mint/payout example. *)
val lookup_value : ?key_of:(row -> string) -> key:string -> t -> Value.t option

(** Amount of one asset class at [key] as [int], or [None] (keyed token read
    via [lookup_value]). *)
val lookup_token_amount :
  ?key_of:(row -> string) ->
  key:string ->
  asset_class:Value.asset_class ->
  t ->
  int option

(** {1 Host proofs} *)

val lovelace_conserved : inputs:t -> outputs:t -> bool

val value_conserved : inputs:t -> outputs:t -> bool

val obligation_covered : bag:Value.t -> required:Value.t -> bool

(** {1 Compile decision — accept/reject CPS via shared backend}

    All proof compilers reuse [Compile.compile_from_cps] under
    [Backend_input.No_fields]; they only differ in the host [bool] that
    selects accept vs. reject CPS. *)

val compile_decision :
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  accept:bool ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** [compile_decision] with an explicit optimization request for this call. *)
val compile_decision_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  accept:bool ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** C05-shaped conservation proof. [full = true] checks full multi-asset
    value conservation; default is lovelace-only. *)
val compile_conservation_decision :
  ?config:Cabol_backend.Backend_config.t ->
  ?full:bool ->
  name:string ->
  inputs:t ->
  outputs:t ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** [compile_conservation_decision] with an explicit optimization request for this call. *)
val compile_conservation_decision_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  ?full:bool ->
  name:string ->
  inputs:t ->
  outputs:t ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** C02-shaped obligation proof: [bag] must cover [required]. *)
val compile_obligation_decision :
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  bag:Value.t ->
  required:Value.t ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** [compile_obligation_decision] with an explicit optimization request for this call. *)
val compile_obligation_decision_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  bag:Value.t ->
  required:Value.t ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** {1 KARD-1 — mint/payout example residual (keyed Value lookup host)}

    A self-contained mint/payout example: the {b due} for [key] is read off a
    keyed table via the host [lookup_lovelace] (KARD-1 keyed lookup host), and
    the {b paid} amounts are residual-folded ([PAdd] + [PLte] under [TIf]) and
    accepted iff the on-chain sum reaches the keyed due. Threads
    [Script_context.purpose] so the example can model a {b Minting} policy
    payout, not only Spending. The residual is the existing
    [bulk_sum_residual_program]; the KARD-1 contribution is the keyed host read
    of the threshold and the named, purpose-parameterised wrapper. *)

val mint_payout_residual_program :
  name:string ->
  key:string ->
  paid_amounts:int list ->
  due:int ->
  reject_message:string ->
  Cabol_cps.Cps_ast.program

(** Compile a KARD-1 mint/payout example residual. [due_tbl] + [key] select the
    keyed due via [lookup_lovelace]; [paid_amounts] are folded at UPLC runtime.
    [purpose] defaults to [Spending]; pass [Some Minting] to model a minting
    payout. Raises [invalid_arg] when [key] is absent from [due_tbl]. *)
val compile_mint_payout_residual :
  ?config:Cabol_backend.Backend_config.t ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  name:string ->
  key:string ->
  due_tbl:t ->
  paid_amounts:int list ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** [compile_mint_payout_residual] with an explicit optimization request for this call. *)
val compile_mint_payout_residual_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  name:string ->
  key:string ->
  due_tbl:t ->
  paid_amounts:int list ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** {1 Non-host bulk residual — multi-step integer reduction (KARD-2)}

    Host may prepare [amounts] (N ≤ [max_bulk_residual_n]); residual CPS
    chains [PAdd] then [PLte threshold sum] under [TIf]. Not host-fold +
    [compile_decision]. *)

val max_bulk_residual_n : int

val lovelace_amounts : t -> int list

val bulk_sum_residual_program :
  name:string ->
  amounts:int list ->
  threshold:int ->
  reject_message:string ->
  Cabol_cps.Cps_ast.program

val compile_bulk_sum_residual :
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  amounts:int list ->
  threshold:int ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** [compile_bulk_sum_residual] with an explicit optimization request for this call. *)
val compile_bulk_sum_residual_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  amounts:int list ->
  threshold:int ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** {1 W6 — list-walk bulk sum residual (NR-BULK-UPLC rung)}

    Stronger than the int-chain residual: emits a real [List Data] via
    [PMkNilData]/[PIData]/[PMkCons] and folds it with [PHeadList]/
    [PTailList]/[PUnIData]/[PAdd], then residual [PLte] under [TIf]. Same
    N ≤ [max_bulk_residual_n] bound; the int-chain builder is retained for
    compatibility. This is the W6 bar. *)

val bulk_sum_list_walk_residual_program :
  name:string ->
  amounts:int list ->
  threshold:int ->
  reject_message:string ->
  Cabol_cps.Cps_ast.program

val compile_bulk_sum_list_walk_residual :
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  amounts:int list ->
  threshold:int ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** [compile_bulk_sum_list_walk_residual] with an explicit optimization request for this call. *)
val compile_bulk_sum_list_walk_residual_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  amounts:int list ->
  threshold:int ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** {1 W7 — residual filter-then-sum list walk (map/filter rung)}

    Stronger than the W6 list-walk bulk sum: instead of summing every walked
    element, this builder **filters on chain** — each element is compared
    against [min_keep] with residual [PLte min_keep i] and added only when it
    passes ([TIf] keep ⇒ [PAdd acc i], drop ⇒ carry [acc]). The filter is real
    residual UPLC, not host [List.filter]. Same N ≤ [max_bulk_residual_n]
    bound; the per-element [PLte] + [TIf] is the W7 bar (the filter rung). *)

val bulk_filter_sum_list_walk_residual_program :
  name:string ->
  amounts:int list ->
  min_keep:int ->
  threshold:int ->
  reject_message:string ->
  Cabol_cps.Cps_ast.program

val compile_bulk_filter_sum_list_walk_residual :
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  amounts:int list ->
  min_keep:int ->
  threshold:int ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** [compile_bulk_filter_sum_list_walk_residual] with an explicit optimization request for this call. *)
val compile_bulk_filter_sum_list_walk_residual_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  amounts:int list ->
  min_keep:int ->
  threshold:int ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** {1 W8 — residual-native tagged list walk (group rung, residual select)}

    Distinct from the W6 list-walk bulk sum and the W7 filter-then-sum:
    both sum (or filter-then-sum) a flat amount list the host has already
    pre-selected. The W8 rung is a **residual-native select**: the host emits
    a flat list of [(tag, amount)] pairs encoded as alternating ints, and the
    residual UPLC walks it, matching each pair's tag against [want_tag] on
    chain with residual [PEq] and summing only the matching amounts. Group
    selection is therefore performed by residual UPLC, not a host
    [group_pool] pick feeding a flat amount list.

    The alternating-int encoding (not Constr/Pair Data) keeps the whole walk
    CEK-evaluable with existing primops. Same [List Data] build and the same
    N ≤ [max_bulk_residual_n] bound (on pairs). The per-pair [PEq] tag match +
    [TIf] is the W8 bar — the residual-native group-select rung. *)

val tagged_sum_list_walk_residual_program :
  name:string ->
  pairs:(int * int) list ->
  want_tag:int ->
  threshold:int ->
  reject_message:string ->
  Cabol_cps.Cps_ast.program

val compile_tagged_sum_list_walk_residual :
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  pairs:(int * int) list ->
  want_tag:int ->
  threshold:int ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** [compile_tagged_sum_list_walk_residual] with an explicit optimization request for this call. *)
val compile_tagged_sum_list_walk_residual_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  pairs:(int * int) list ->
  want_tag:int ->
  threshold:int ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** {1 W9 — residual map-then-sum list walk (transform rung)}

    Distinct from the W6 list-walk bulk sum, the W7 filter-then-sum, and the
    W8 tagged select: the W9 rung **transforms each walked element on chain**
    with a residual map function ([PAdd] — either [f(x)=x+delta] or
    [f(x)=x+x]) before accumulating. The map is real residual UPLC, not host
    [List.map]. Same [List Data] build and the same N ≤ [max_bulk_residual_n]
    bound. The per-element map [PAdd] is the W9 bar — the transform-each rung. *)

(** Residual map function applied to each walked element on chain.
    - [Map_add_delta delta]: residual [f(x) = x + delta] via [PAdd x delta].
    - [Map_double]: residual [f(x) = x + x] via [PAdd x x] (no host multiply). *)
type map_mode =
  | Map_add_delta of int
  | Map_double

val bulk_map_sum_list_walk_residual_program :
  name:string ->
  amounts:int list ->
  mode:map_mode ->
  threshold:int ->
  reject_message:string ->
  Cabol_cps.Cps_ast.program

val compile_bulk_map_sum_list_walk_residual :
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  amounts:int list ->
  mode:map_mode ->
  threshold:int ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** [compile_bulk_map_sum_list_walk_residual] with an explicit optimization request for this call. *)
val compile_bulk_map_sum_list_walk_residual_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  amounts:int list ->
  mode:map_mode ->
  threshold:int ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** {1 W10 — residual filter+map fusion list walk (fusion rung)}

    Fuses the W7 filter and the W9 map into a single unrolled list walk: each
    element is filtered on chain ([PLte min_keep i]) and, on the keep branch,
    mapped on chain with residual [PAdd] (per [map_mode]) before folding into
    the accumulator; the drop branch carries [acc]. Both filter and map are
    residual UPLC, not host [List.filter] + [List.map]. Same [List Data] build
    and the same N ≤ [max_bulk_residual_n] bound. The per-element [PLte] + map
    [PAdd] + accumulator [PAdd] is the W10 bar — the fusion rung. *)

val bulk_filter_map_sum_list_walk_residual_program :
  name:string ->
  amounts:int list ->
  min_keep:int ->
  mode:map_mode ->
  threshold:int ->
  reject_message:string ->
  Cabol_cps.Cps_ast.program

val compile_bulk_filter_map_sum_list_walk_residual :
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  amounts:int list ->
  min_keep:int ->
  mode:map_mode ->
  threshold:int ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** [compile_bulk_filter_map_sum_list_walk_residual] with an explicit optimization request for this call. *)
val compile_bulk_filter_map_sum_list_walk_residual_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  amounts:int list ->
  min_keep:int ->
  mode:map_mode ->
  threshold:int ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** {1 W11 — table→list-walk residual bridge (table bulk rung)}

    Host extracts each row's lovelace as [int] (via [lovelace_amounts]) into
    a fixed [int list] — this is the only host step — then the residual UPLC
    is the **same** [List Data] walk as the W6 list-walk bulk sum
    ([PMkNilData]/[PIData]/[PMkCons] build, unrolled [PHeadList]/[PTailList]/
    [PUnIData]/[PAdd] fold, residual [PLte threshold sum] under [TIf]). The
    threshold check therefore runs over a real on-chain sum of table-derived
    amounts, not a host-computed [Z.t] feeding [compile_decision].

    The host read is permitted (rows carry [Value.t]; extracting their
    lovelace is pure OCaml, not a host [List.fold] over [Value]). The
    residual is the existing list-walk sum — this builder is the documented
    table→residual bridge, not a new fold.

    Same N ≤ [max_bulk_residual_n] bound. Empty table sums to 0 (the built
    empty list is walked zero times); the threshold check runs against a
    literal [int 0].

    {b Not full table fusion.} Full recursive ArrayCore map/filter/group
    table UPLC (real row [Constr] Data, multi-column schema, table-level
    fusion) is still OPEN — see [test/karda/W11-TABLE-RESIDUAL.md]. This
    rung reduces a host-prepared flat lovelace list, not table rows. *)

(** Build a W11 table→list-walk residual CPS program: read [table]'s row
    lovelace amounts on the host into a bounded [int list], then emit the
    W6 list-walk bulk-sum residual over that list. [name] is the program
    name; [threshold] is the residual [PLte] lower bound the sum must reach
    (accept iff [threshold ≤ sum]); [reject_message] is the [TError] text.

    Raises [invalid_arg] when the table has more than [max_bulk_residual_n]
    rows (same bound family as the other residuals). *)
val table_sum_list_walk_residual_program :
  name:string ->
  table:t ->
  threshold:int ->
  reject_message:string ->
  Cabol_cps.Cps_ast.program

(** Compile a W11 table→list-walk residual threshold proof. Host reads the
    table's row lovelace amounts (pure OCaml); the residual UPLC is the W6
    list-walk bulk sum (real [List Data] + [PAdd] fold + residual [PLte]
    under [TIf]). Not a host [sum_lovelace] + [compile_decision] bool. *)
val compile_table_sum_list_walk_residual :
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  table:t ->
  threshold:int ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** [compile_table_sum_list_walk_residual] with an explicit optimization request for this call. *)
val compile_table_sum_list_walk_residual_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  table:t ->
  threshold:int ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** {1 W14 — residual scan-then-threshold list walk (scan rung, KARD-5)}

    Distinct from the W6 list-walk bulk sum (which checks only the {b final}
    sum against [threshold]): this builder walks [amounts] left-to-right
    maintaining a running {b prefix sum}, and accepts as soon as {b some
    non-empty prefix sum} reaches [threshold] (scan-then-threshold / "first
    cumulative hit"). The per-step prefix check is real residual UPLC, and
    the walk short-circuits to [halt unit] on the first prefix that hits; if
    no prefix hits, it walks the whole list and rejects.

    Genuinely different from W6 (final-only): with negative amounts a
    mid-list prefix can hit while the final sum falls short. Same [List Data]
    build and N ≤ [max_bulk_residual_n] bound. Full higher-rank ArrayCore
    scan kernels remain OPEN (KARD-5). *)

(** Build a W14 scan-then-threshold residual CPS program: emit a real
    [List Data] of [IData] integers, walk it unrolled head/tail/unI, maintain
    a running prefix sum ([PAdd acc i] each step), and accept iff some
    {b non-empty} prefix sum [s_k = a_0+…+a_{k-1}] satisfies
    [threshold ≤ s_k] (short-circuits on the first hit via [TIf]). Empty
    [amounts] has no non-empty prefix and always rejects.

    [name] is the program name; [threshold] is the lower bound a prefix sum
    must reach; [reject_message] is the [TError] text when no prefix hits.
    Raises [invalid_arg] when N > [max_bulk_residual_n] (same bound family
    as the other bulk residuals). *)
val bulk_scan_sum_list_walk_residual_program :
  name:string ->
  amounts:int list ->
  threshold:int ->
  reject_message:string ->
  Cabol_cps.Cps_ast.program

(** Compile a W14 scan-then-threshold list-walk proof. Host may prepare flat
    [amounts] (N ≤ [max_bulk_residual_n]); the residual UPLC walks them
    on-chain, maintaining a running prefix sum, and accepts iff some
    non-empty prefix reaches [threshold]. Not a host [compile_decision] of a
    precomputed accept bool — the outcome is the runtime result of the walk.
    Same builtins as the W6 list-walk residual ([mkNilData]/[iData]/
    [mkCons]/[headList]/[tailList]/[unIData]) plus a per-step [addInteger]
    (running prefix) and a per-step [lessThanEqualsInteger] (prefix check). *)
val compile_bulk_scan_sum_list_walk_residual :
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  amounts:int list ->
  threshold:int ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** [compile_bulk_scan_sum_list_walk_residual] with an explicit optimization request for this call. *)
val compile_bulk_scan_sum_list_walk_residual_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  amounts:int list ->
  threshold:int ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** {1 W15 — table-row Constr residual (KARD-2 table-shaped bulk)}

    Stronger table-shaped evidence than the W6 list-walk bulk sum: instead of
    walking a flat [List Data] of [IData] integers, this builder emits a
    [List Data] of {b row-shaped Data} — each row is
    [Constr 0 [IData lovelace]] built via [PConstrData] (tag 0) over a
    one-element field list ([PMkCons]/[PIData]/[PMkNilData]). The walk then
    destructures each row on chain — [PHeadList]→[PUnConstrData]→[PSndPair]
    →[PHeadList]→[PUnIData]→[PAdd] — and a final [PLte threshold sum] selects
    accept/reject under [TIf]. N ≤ [max_bulk_residual_n].

    The in-tree reference evaluator ([Eval_reference]) implements the walk
    builtins but does {e not} implement [ConstrData]; so a residual built here
    evaluates to [Unsupported] under [Eval_reference], not unit. It is still
    real UPLC — [pluc] (0.2.0) supports [constrData] and measures the residual
    in real Cardano execution units (the KARD-2 table-shaped measured-residual
    bar). Do {e not} fake unit/Failure under the in-tree CEK; assert
    [is_unsupported]. Full recursive ArrayCore table kernels (unbounded fold,
    multi-column schema, table-level fusion) remain OPEN (KARD-4/5). *)

(** Build a W15 table-row residual CPS program: emit a real [List Data] of
    [Constr 0 [IData lovelace]] rows, walk it unrolled destructuring each row
    on chain, and accept iff [threshold ≤ sum]. Empty [amounts] sums to 0.
    Raises [invalid_arg] when N > [max_bulk_residual_n]. *)
val bulk_table_row_sum_residual_program :
  name:string ->
  amounts:int list ->
  threshold:int ->
  reject_message:string ->
  Cabol_cps.Cps_ast.program

(** Compile a W15 table-row Constr residual threshold proof. The emitted UPLC
    contains the row builtins ([mkNilData]/[iData]/[mkCons]/[constrData] for
    the build; [headList]/[tailList]/[unConstrData]/[sndPair]/[unIData] for
    the walk), a residual [addInteger] fold, and the [PLte] check. The in-tree
    [Eval_reference] returns [Unsupported] (no [constrData]); [pluc] measures
    it in real ledger units. *)
val compile_bulk_table_row_sum_residual :
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  amounts:int list ->
  threshold:int ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** [compile_bulk_table_row_sum_residual] with an explicit optimization request for this call. *)
val compile_bulk_table_row_sum_residual_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  amounts:int list ->
  threshold:int ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** {1 T12 K2 — multi-column row Constr (≥2 fields)}

    A K2 row is [Constr 0 [IData key_id; IData lovelace]] — a genuine ≥2-field
    Constr row. The walk projects field1 (lovelace) by skipping the key column
    via a second [tailList]/[headList] on the field list. Two integer fields
    (not [bData]) keep the residual CEK-reducible, so accept/reject are
    observable as unit/Failure under [Eval_reference] (BE-009). *)

(** Build a K2 multi-column table-row residual CPS program: emit a real
    [List Data] of two-field [Constr 0 [IData key_id; IData lovelace]] rows,
    walk it unrolled projecting field1 on chain, and accept iff
    [threshold ≤ sum] of lovelace. Empty [rows] sums to 0. Raises
    [invalid_arg] when N > [max_bulk_residual_n]. *)
val bulk_table_row_multicol_sum_residual_program :
  name:string ->
  rows:(int * int) list ->
  threshold:int ->
  reject_message:string ->
  Cabol_cps.Cps_ast.program

(** Compile a K2 multi-column row Constr residual threshold proof. The emitted
    UPLC has two [iData]/[mkCons] field cells per row + [constrData] for the
    build and [headList]/[tailList]/[unConstrData]/[sndPair]/[tailList]/
    [headList]/[unIData] for the field1 projection walk, plus a residual
    [addInteger] fold and [PLte] check. Accept (sum≥thr → unit) and reject
    (sum<thr → Failure) are both observable under BE-009. *)
val compile_bulk_table_row_multicol_sum_residual :
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  rows:(int * int) list ->
  threshold:int ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** [compile_bulk_table_row_multicol_sum_residual] with an explicit optimization request for this call. *)
val compile_bulk_table_row_multicol_sum_residual_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  rows:(int * int) list ->
  threshold:int ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** {1 DEF-008 MED — multi-column B-key + I-lovelace row Constr}

    A K2 row variant where the key column is a real {b byte string}
    ([Constr 0 [BData key_bytes; IData lovelace]]) instead of a second [IData].
    The build emits genuine [bData] (not a second [iData]); the walk projects
    field1 (lovelace) by dropping the byte key on chain ([tailList fields]).

    BE-009 reduces [bData]: observational accept (sum ≥ thr → unit) / reject
    (Failure). N ≤ [max_bulk_residual_n]. *)

(** Build residual CPS for the DEF-008 B-key + I-lovelace multi-column row
    Constr residual: [List Data] of [Constr 0 [BData key_bytes; IData
    lovelace]] rows, unrolled walk that drops field0 (byte key) and projects
    field1 (lovelace). Empty [rows] sums to 0. N ≤ [max_bulk_residual_n]. *)
val bulk_table_row_biloc_sum_residual_program :
  name:string ->
  rows:(string * int) list ->
  threshold:int ->
  reject_message:string ->
  Cabol_cps.Cps_ast.program

(** Compile a DEF-008 B-key + I-lovelace row residual threshold proof. The
    emitted UPLC carries one [bData] + one [iData] + two [mkCons] per row +
    [constrData] (build), and the [headList]/[tailList]/[unConstrData]/
    [sndPair]/[tailList]/[headList]/[unIData] field1-projection walk, plus a
    residual [addInteger] fold and [PLte] check. Observational under BE-009
    (unit / Failure). *)
val compile_bulk_table_row_biloc_sum_residual :
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  rows:(string * int) list ->
  threshold:int ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** [compile_bulk_table_row_biloc_sum_residual] with an explicit optimization request for this call. *)
val compile_bulk_table_row_biloc_sum_residual_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  rows:(string * int) list ->
  threshold:int ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** {1 W7 SCHEMA — named-column N-field Constr row residual}

    The W6-040 SCHEMA residual: rows carry {e named columns}, and the residual
    UPLC projects a {b named amount column} on chain by skipping the leading
    columns with [tailList], then summing the projected field with [addInteger]
    and comparing with [lessThanEqualsInteger]. This generalises the K2
    two-field / DEF-008 B+I residuals from a fixed two-field shape to {e N}
    columns with a selected projection index — the on-chain sum folds the named
    amount column, not the implicit last column.

    Two-or-more integer columns keep the residual CEK-reducible, so accept
    (sum≥thr → unit) and reject (sum<thr → Failure) are observable under
    BE-009 — the same honesty as K2/DEF-008. N rows bounded by
    [max_bulk_residual_n]; projection index [amount_col] ∈ [0, ncols). *)

(** Build the field list [c0; …; c_{n-1}] as a right fold of [IData] cells
    consed onto [mkNilData] (innermost-first, leaving the declared order in
    the final list). [k_done] receives the bound variable name of the
    fully-built field list. One [PIData] + one [PMkCons] per cell. *)
val build_ncol_field_list :
  Cabol_backend.Cps_builder.span ->
  int list ->
  (string -> Cabol_cps.Cps_ast.term) ->
  Cabol_cps.Cps_ast.term

(** Build a [List Data] of N-field row Data: each row is
    [Constr 0 [IData c0; …; IData c_{ncols-1}]]. [k_done] receives the bound
    variable name of the fully-built row list. [ncols] must be ≥ 1 (raises
    [invalid_arg] otherwise). *)
val build_constr_ncol_rows_data :
  Cabol_backend.Cps_builder.span ->
  ncols:int ->
  int list list ->
  (string -> Cabol_cps.Cps_ast.term) ->
  Cabol_cps.Cps_ast.term

(** Build residual CPS for the named-column N-field SCHEMA residual: a
    [List Data] of N-field [Constr 0 […]] rows walked unrolled, projecting the
    [amount_col]-th column on chain and accepting iff [threshold ≤ sum] of that
    column. Empty [rows] sums to 0. Raises [invalid_arg] on a bad
    [amount_col] / row arity / N > [max_bulk_residual_n]. *)
val ncol_column_sum_residual_program :
  name:string ->
  ncols:int ->
  amount_col:int ->
  rows:int list list ->
  threshold:int ->
  reject_message:string ->
  Cabol_cps.Cps_ast.program

(** Compile a named-column N-field SCHEMA residual threshold proof. The emitted
    UPLC carries real N-field row builtins ([ncols] [iData]/[mkCons] field
    cells + [constrData] per row for the build;
    [headList]/[tailList]/[unConstrData]/[sndPair]/[tailList]*[amount_col]/
    [headList]/[unIData] for the amount-column projection walk) + a residual
    [addInteger] fold + [PLte] check. Accept (sum≥thr → unit) and reject
    (sum<thr → Failure) are observable under BE-009 (integer columns). N rows ≤
    [max_bulk_residual_n]. *)
val compile_ncol_column_sum_residual :
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  ncols:int ->
  amount_col:int ->
  rows:int list list ->
  threshold:int ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** [compile_ncol_column_sum_residual] with an explicit optimization request for this call. *)
val compile_ncol_column_sum_residual_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  ncols:int ->
  amount_col:int ->
  rows:int list list ->
  threshold:int ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** {1 T12 K1 — recursive table bulk N>8 via X6 substrate}

    A recursive table-sum residual that is {e not} subject to the N≤
    [max_bulk_residual_n] unroll bound. The walk is a Z-combinator CEK loop
    (X6 substrate [Cabol_backend.Residual_list_rec]), so [amounts] may carry
    9, 12, or more lovelace values without raising [invalid_arg]. The CEK step
    budget ([Eval_reference.max_steps]) bounds the actual walk. *)

(** Compile a K1 recursive table-sum residual: accept iff sum(amounts) ≥
    threshold. [amounts] may exceed N≤8. The list is a flat [List Data] of
    [IData] ints (no [constrData] row shape); the recursion bar is the
    Z-combinator walk, not multi-column schema. *)
val compile_table_sum_recursive_residual :
  ?config:Cabol_backend.Backend_config.t ->
  ?name:string ->
  ?reject_message:string ->
  amounts:int list ->
  threshold:int ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** [compile_table_sum_recursive_residual] with an explicit optimization request for this call. *)
val compile_table_sum_recursive_residual_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  ?name:string ->
  ?reject_message:string ->
  amounts:int list ->
  threshold:int ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** Compile + BE-009 evaluate the K1 recursive table-sum residual (Unit arg;
    the list is closed in the program). [amounts] may exceed N≤8. *)
val eval_table_sum_recursive_residual :
  ?name:string ->
  ?reject_message:string ->
  amounts:int list ->
  threshold:int ->
  unit ->
  Cabol_backend.Compile.compile_outcome * Cabol_backend.Eval_reference.t

(** [eval_table_sum_recursive_residual] with an explicit optimization request for this call. *)
val eval_table_sum_recursive_residual_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?name:string ->
  ?reject_message:string ->
  amounts:int list ->
  threshold:int ->
  unit ->
  Cabol_backend.Compile.compile_outcome * Cabol_backend.Eval_reference.t

(** {1 DEF-004 HIGH — product-hard Constr-row recursive bulk (Z combinator)}

    The {b product-hard} recursive bulk: the lovelace travels inside real
    [Constr 0 [IData lovelace]] rows, and the walk is a genuine recursive
    Z-combinator CEK loop ([VBuiltin "fix"] + [PNullList]/[PHeadList]/
    [PTailList]) — not an N-unrolled [letcont] chain, and not the flat
    [IData]-only list of the teaching K1 above. Each step destructures a row
    ([unConstrData]→[sndPair]→[headList]→[unIData]) and folds field0
    (lovelace) with [addInteger]; a final [PLte threshold sum] selects
    accept/reject.

    Not subject to the N≤[max_bulk_residual_n] bound: [amounts] may carry
    N≥9. Accept (sum≥thr → unit) and reject (sum<thr → Failure) are
    observable under BE-009 ([constrData] is reduced by [Eval_reference]). *)

(** Build residual CPS for the DEF-004 product-hard Constr-row recursive bulk:
    [List Data] of [Constr 0 [IData lovelace]] rows, walked by a strict
    Z combinator that projects field0 (lovelace) per row. No N bound —
    [amounts] may carry any length (CEK step budget is the only bound).
    Empty [amounts] sums to 0. *)
val constr_row_recursive_sum_residual_program :
  name:string ->
  amounts:int list ->
  threshold:int ->
  reject_message:string ->
  Cabol_cps.Cps_ast.program

(** Compile a DEF-004 product-hard Constr-row recursive bulk residual. The
    emitted UPLC contains real row builtins ([mkNilData]/[iData]/[mkCons]/
    [constrData] build; [nullList]/[headList]/[tailList]/[unConstrData]/
    [sndPair]/[unIData] Z-combinator walk) + a residual [addInteger] fold +
    [PLte] check. [amounts] may carry N≥9 (no [invalid_arg]). *)
val compile_constr_row_recursive_sum_residual :
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  amounts:int list ->
  threshold:int ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** [compile_constr_row_recursive_sum_residual] with an explicit optimization request for this call. *)
val compile_constr_row_recursive_sum_residual_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  amounts:int list ->
  threshold:int ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** Compile + BE-009 evaluate the DEF-004 product-hard Constr-row recursive
    bulk residual (Unit arg; the row list is closed in the program). Accept
    iff sum(amounts) ≥ threshold. [amounts] may exceed N≤8. *)
val eval_constr_row_recursive_sum_residual :
  ?name:string ->
  amounts:int list ->
  threshold:int ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome * Cabol_backend.Eval_reference.t

(** [eval_constr_row_recursive_sum_residual] with an explicit optimization request for this call. *)
val eval_constr_row_recursive_sum_residual_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?name:string ->
  amounts:int list ->
  threshold:int ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome * Cabol_backend.Eval_reference.t

(** {1 KARD-3 — group-then-residual bulk sum}

    Host [group_by] selects a pool by key; that pool's amounts feed the
    same residual [bulk_sum_residual_program] builder (multi-step [PAdd]
    + [PLte] under [TIf]). Not host-fold + [compile_decision] alone. *)

val group_pool : groups:(string * t) list -> key:string -> t

val group_pool_amounts : key:string -> t -> int list

val group_sum_residual_program :
  name:string ->
  key:string ->
  amounts:int list ->
  threshold:int ->
  reject_message:string ->
  Cabol_cps.Cps_ast.program

val compile_group_sum_residual :
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  key:string ->
  amounts:int list ->
  threshold:int ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** [compile_group_sum_residual] with an explicit optimization request for this call. *)
val compile_group_sum_residual_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  key:string ->
  amounts:int list ->
  threshold:int ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** W6 list-walk group variant: pool amounts feed the list-walk residual
    builder instead of the int-chain builder. Named [name:group=<key>:list]. *)
val group_sum_list_walk_residual_program :
  name:string ->
  key:string ->
  amounts:int list ->
  threshold:int ->
  reject_message:string ->
  Cabol_cps.Cps_ast.program

val compile_group_sum_list_walk_residual :
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  key:string ->
  amounts:int list ->
  threshold:int ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** [compile_group_sum_list_walk_residual] with an explicit optimization request for this call. *)
val compile_group_sum_list_walk_residual_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  key:string ->
  amounts:int list ->
  threshold:int ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** {1 KARD-3 — group treasury residual + cost report}

    The {b treasury payout} residual: a payment table is grouped by recipient
    (host [group_by]); each pool's lovelace is host-summed to a per-pool total;
    the per-pool totals are residual-folded ([PAdd] + [PLte] under [TIf]) into a
    treasury-wide sum and accepted iff it covers the treasury [obligation].
    Distinct from a single-pool [group_sum_residual_program]: folds across {e
    all} grouped pools, not one selected pool. Full on-chain group/table fusion
    remains OPEN (KARD-4/5). *)

(** Host prep: group [tbl] by [row.key] and return each pool's total lovelace
    as [int] (first-appearance order). The per-pool-total list the treasury
    residual folds on chain. *)
val group_pool_totals : t -> int list

val treasury_residual_program :
  name:string ->
  pool_totals:int list ->
  obligation:int ->
  reject_message:string ->
  Cabol_cps.Cps_ast.program

(** Compile a KARD-3 group treasury residual. [tbl] is grouped by key; each
    pool's lovelace is host-summed; the per-pool totals are residual-folded and
    accepted iff their sum ≥ [obligation]. *)
val compile_treasury_residual :
  ?config:Cabol_backend.Backend_config.t ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  name:string ->
  tbl:t ->
  obligation:int ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** [compile_treasury_residual] with an explicit optimization request for this call. *)
val compile_treasury_residual_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  ?purpose:Cabol_kernel.Script_context.purpose option ->
  name:string ->
  tbl:t ->
  obligation:int ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** KARD-3 cost report (pluc) signatures appear after the [pluc_cost] type
    declaration in the W12 section below. *)

(** {1 KARD-4 — bounded host join + residual sum over joined amounts}

    Host inner equi-join of two tables → bounded joined rows → per-match int
    amounts → **same** residual [bulk_sum_residual_program] builder
    (multi-step [PAdd] + [PLte] under [TIf]). Not host-fold +
    [compile_decision] alone, and not on-chain join fusion. Bounded; full
    on-chain join UPLC / unbounded join cardinality remain open. *)

(** One joined row from an inner equi-join: the matched key + both sides. *)
type joined_row = {
  join_key : string;
  left : row;
  right : row;
}

type joined = joined_row list

val max_join_cardinality : int

(** Inner equi-join of [left] and [right] on key extractors. Bounded by
    [max_join_cardinality] (raises [invalid_arg] over bound). Left-major,
    intra-right order preserved. *)
val join_on :
  key_of_left:(row -> string) ->
  key_of_right:(row -> string) ->
  left:t ->
  right:t ->
  joined

(** Per-match contribution rule: joined row → left lovelace + right lovelace. *)
val join_amounts : joined -> int list

(** [join_on] then [join_amounts] in one step. *)
val join_amounts_on :
  key_of_left:(row -> string) ->
  key_of_right:(row -> string) ->
  left:t ->
  right:t ->
  int list

val join_sum_residual_program :
  name:string ->
  amounts:int list ->
  threshold:int ->
  reject_message:string ->
  Cabol_cps.Cps_ast.program

val compile_join_sum_residual :
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  amounts:int list ->
  threshold:int ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** [compile_join_sum_residual] with an explicit optimization request for this call. *)
val compile_join_sum_residual_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  amounts:int list ->
  threshold:int ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** W6 list-walk join variant: joined amounts feed the list-walk residual
    builder instead of the int-chain builder. Named [name:join:list]. *)
val join_sum_list_walk_residual_program :
  name:string ->
  amounts:int list ->
  threshold:int ->
  reject_message:string ->
  Cabol_cps.Cps_ast.program

val compile_join_sum_list_walk_residual :
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  amounts:int list ->
  threshold:int ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** [compile_join_sum_list_walk_residual] with an explicit optimization request for this call. *)
val compile_join_sum_list_walk_residual_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  amounts:int list ->
  threshold:int ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** {1 KARD-5 — dense matrix row-sum residual (seed, N/M ≤ 4)}

    A fixed small dense matrix of ints: host prep computes per-row sums (or
    one selected row's cells) as a bounded [int list] of length ≤ 4, then
    feeds the **same** residual [bulk_sum_residual_program] builder
    (multi-step [PAdd] + [PLte] under [TIf]). Not host-fold +
    [compile_decision] alone, and not full higher-rank ArrayCore matrix
    kernels. Seed: fixed dims only. *)

(** Dense matrix of ints: rows × cols. Fixed dims (N rows, M cols), N, M ≤
    [max_matrix_dim]. *)
type matrix = int list list

val max_matrix_dim : int

(** Validate a dense matrix: rectangular, non-empty, N/M ≤ [max_matrix_dim].
    Raises [invalid_arg] otherwise. *)
val validate_matrix : context:string -> matrix -> unit

(** Per-row sums: each row → sum of its cells. Length N. Validates first. *)
val matrix_row_sums : matrix -> int list

(** Cells of one selected row (0-indexed). Length M. Validates first and
    bounds-checks the index. *)
val matrix_row_cells : row:int -> matrix -> int list

val matrix_row_sum_residual_program :
  name:string ->
  amounts:int list ->
  threshold:int ->
  reject_message:string ->
  Cabol_cps.Cps_ast.program

val compile_matrix_row_sum_residual :
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  amounts:int list ->
  threshold:int ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** [compile_matrix_row_sum_residual] with an explicit optimization request for this call. *)
val compile_matrix_row_sum_residual_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  amounts:int list ->
  threshold:int ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** W6 list-walk matrix variant: row-sums/cells feed the list-walk residual
    builder instead of the int-chain builder. Named [name:matrix:list]. *)
val matrix_row_sum_list_walk_residual_program :
  name:string ->
  amounts:int list ->
  threshold:int ->
  reject_message:string ->
  Cabol_cps.Cps_ast.program

val compile_matrix_row_sum_list_walk_residual :
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  amounts:int list ->
  threshold:int ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** [compile_matrix_row_sum_list_walk_residual] with an explicit optimization request for this call. *)
val compile_matrix_row_sum_list_walk_residual_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  amounts:int list ->
  threshold:int ->
  reject_message:string ->
  unit ->
  Cabol_backend.Compile.compile_outcome

(** {1 Pretty / surface (KARD-0)}

    Stable single-line pretty printers for rows, tables, and decisions.
    [string_of_table] is round-trippable against a fixed schema
    ([key:lovelace] rows), which the surface test asserts. *)

(** One-line pretty for a row: [key:lovelace]. *)
val string_of_row : row -> string

(** Stable table pretty: rows joined by ["; "], empty → ["(empty)"]. *)
val string_of_table : t -> string

(** Parse a single [key:lovelace] row back out of [string_of_row]'s output.
    Returns [None] on a malformed cell. Pairs with [string_of_row] for the
    surface round-trip test; only the lovelace-carrying schema is parseable
    (multi-asset rows have no stable single-line form). *)
val row_of_string : string -> row option

(** Parse [string_of_table]'s output back into a table (in order). Empty
    marker ["(empty)"] → [[empty]]. Cells that fail to parse are dropped. *)
val table_of_string : string -> t

(** Decision label pretty (accept/reject residual tag). *)
val string_of_decision : name:string -> accept:bool -> string

(** {1 W12 — measured residual cost (KARD-2 evidence bar)}

    The KARD-2 measured-residual-emission bar (Goal §3.4): the bulk
    list-walk residual must be measurable in real Cardano execution units
    via [pluc --costs-stdout], not a [uplc_text]-length proxy. These helpers
    wrap [pluc] the same way the sibling lanes do (reimplemented under
    karda — no cross-package import); [pluc]-dependent tests skip (not fail)
    when [pluc] is absent via [pluc_on_path]. *)

(** Ledger execution cost reported by [pluc] (CPU steps + memory units).
    [None] fields when [pluc] is absent or the output could not be parsed. *)
type pluc_cost = {
  cpu : int option;
  mem : int option;
}

(** Is [pluc] on [PATH]? Cost measurement is only asserted when this is true. *)
val pluc_on_path : unit -> bool

(** Parse a [pluc] [--costs-stdout] line of the form [({cpu: N | mem: N})]
    into a [pluc_cost]. Returns [{cpu = None; mem = None}] when the line
    does not match, so callers can tell "pluc ran but produced no costs"
    from a parse failure. Pure; runs unconditionally in tests. *)
val parse_pluc_cost : string -> pluc_cost

(** Measure the ledger cost of [uplc_text] via [pluc --costs-stdout].
    Writes the UPLC to a temp file, runs [pluc] through the contained
    bounded runner (shell-free, wall-clock bounded, byte-capped), finds the
    cost line on pluc's stdout or stderr, and parses it. [apply], when
    given, is applied to the program via [--arg] as its own argv element —
    quoting cannot break the command (M38) — residuals are
    [program (lam ctx body)] and need a dummy argument applied to actually
    execute the body (a bare lambda only incurs pluc's parse+wrap baseline).
    Returns [Error] when [pluc] is missing, fails, is killed, exceeds a
    byte cap, or emits no cost line; failure messages carry pluc's own
    diagnostic where available — guard with [pluc_on_path]. *)
val pluc_cost_of_uplc :
  ?apply:string -> string -> (pluc_cost, string) result

(** Measure the ledger cost of a bulk list-walk residual's UPLC. The
    residual is built from [amounts] and [threshold] exactly as
    [bulk_sum_list_walk_residual_program] builds it, then compiled and
    measured. The residual is [program (lam ctx body)], so [pluc] is given
    [--arg '(con unit ())'] (a dummy ScriptContext stand-in) to force the
    walk to execute — without it pluc reports only the parse+wrap baseline.
    Use an accepting [threshold] (sum ≥ threshold) so the walk returns unit
    rather than hitting [TError]; a rejecting config returns [Error].
    [Error] when the residual fails to compile or [pluc] fails
    (see [pluc_cost_of_uplc]). This is the measured-residual-emission
    evidence bar. *)
val pluc_cost_of_residual :
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  amounts:int list ->
  threshold:int ->
  reject_message:string ->
  unit ->
  (pluc_cost, string) result

(** [pluc_cost_of_residual] with an explicit optimization request for this call. *)
val pluc_cost_of_residual_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  amounts:int list ->
  threshold:int ->
  reject_message:string ->
  unit ->
  (pluc_cost, string) result

(** {2 W15 table-row cost report (pluc)}

    The measured ledger cost of the W15 table-row residual via
    [pluc --costs-stdout] — the KARD-2 {b table-shaped} measured-residual
    bar. Mirrors [pluc_cost_of_residual] (W12, KARD-2) but measures the
    [Constr 0 [IData lovelace]] row walk. [pluc] (0.2.0) supports
    [constrData], so the residual measures even though the in-tree
    [Eval_reference] does not reduce [constrData]. *)

(** Measure the ledger cost of a W15 table-row residual via
    [pluc --costs-stdout]. pluc-dependent: guard with [pluc_on_path]; [Error]
    when pluc is missing or the residual rejects. Use an accepting
    [threshold]. *)
val pluc_cost_of_table_row_residual :
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  amounts:int list ->
  threshold:int ->
  reject_message:string ->
  unit ->
  (pluc_cost, string) result

(** [pluc_cost_of_table_row_residual] with an explicit optimization request for this call. *)
val pluc_cost_of_table_row_residual_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  amounts:int list ->
  threshold:int ->
  reject_message:string ->
  unit ->
  (pluc_cost, string) result

(** {2 KARD-3 cost report (pluc)}

    The measured ledger cost of the KARD-3 group residual via
    [pluc --costs-stdout] — the KARD-3 cost report. Mirrors
    [pluc_cost_of_residual] (W12, KARD-2) but measures the list-walk group
    residual. *)

(** Measure the ledger cost of a group-sum list-walk residual via
    [pluc --costs-stdout]. pluc-dependent: guard with [pluc_on_path]; [Error]
    when pluc is missing or the residual rejects. *)
val pluc_cost_of_group_residual :
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  key:string ->
  amounts:int list ->
  threshold:int ->
  reject_message:string ->
  unit ->
  (pluc_cost, string) result

(** [pluc_cost_of_group_residual] with an explicit optimization request for this call. *)
val pluc_cost_of_group_residual_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  key:string ->
  amounts:int list ->
  threshold:int ->
  reject_message:string ->
  unit ->
  (pluc_cost, string) result

(** KARD-4: pluc cost of filter+map fusion residual (accepting thr). *)
val pluc_cost_of_fusion_residual :
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  amounts:int list ->
  min_keep:int ->
  mode:map_mode ->
  threshold:int ->
  reject_message:string ->
  unit ->
  (pluc_cost, string) result

(** [pluc_cost_of_fusion_residual] with an explicit optimization request for this call. *)
val pluc_cost_of_fusion_residual_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  amounts:int list ->
  min_keep:int ->
  mode:map_mode ->
  threshold:int ->
  reject_message:string ->
  unit ->
  (pluc_cost, string) result

(** KARD-5: pluc cost of scan residual (accepting thr). *)
val pluc_cost_of_scan_residual :
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  amounts:int list ->
  threshold:int ->
  reject_message:string ->
  unit ->
  (pluc_cost, string) result

(** [pluc_cost_of_scan_residual] with an explicit optimization request for this call. *)
val pluc_cost_of_scan_residual_with :
  ?requested_optimization:Cabol_common.Optimization_level.t ->
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  amounts:int list ->
  threshold:int ->
  reject_message:string ->
  unit ->
  (pluc_cost, string) result

(** Single-line cost report from a [pluc_cost] (["cpu=N mem=N"]; ["unmeasured"]
    when both [None]). Pure; pairs with [pluc_cost_of_group_residual]. *)
val string_of_pluc_cost : pluc_cost -> string

(** {1 KARD-6 — axis/key diagnostic helper (seed)}

    Pure-string diagnostics over a [group_by] axis (missing key, duplicate
    key, empty axis). Seed only — not a compiler [Diagnostic] list. *)

type axis_severity = Axis_info | Axis_warn

val string_of_axis_severity : axis_severity -> string

type axis_finding = {
  severity : axis_severity;
  message : string;
}

val axis_findings :
  ?want:string list ->
  key_of:(row -> string) ->
  t ->
  axis_finding list

val diagnostic_axis_key :
  ?want:string list ->
  key_of:(row -> string) ->
  t ->
  string

(** {1 Fixtures} *)

val fixture_inputs : unit -> t

val fixture_outputs_conserved : unit -> t

val fixture_outputs_minted : unit -> t

val fixture_obligation : unit -> Value.t

val fixture_covering_bag : unit -> Value.t

val fixture_short_bag : unit -> Value.t
