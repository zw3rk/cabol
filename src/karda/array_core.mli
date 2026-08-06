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

(** C02-shaped obligation proof: [bag] must cover [required]. *)
val compile_obligation_decision :
  ?config:Cabol_backend.Backend_config.t ->
  name:string ->
  bag:Value.t ->
  required:Value.t ->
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

(** {1 Pretty / surface seed (KARD-0)} *)

val string_of_row : row -> string

val string_of_table : t -> string

val string_of_decision : name:string -> accept:bool -> string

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
