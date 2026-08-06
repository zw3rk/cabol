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
    emit_source_map = false;
  }

(** Shared accept/reject CPS builder used by both proofs. *)
let decision_program ~(name : string) ~(accept : bool) ~(reject_message : string)
    : Cabol_cps.Cps_ast.program =
  let sp = span_for name in
  let body =
    if accept then Cps_builder.halt sp (Cps_builder.unit sp)
    else Cps_builder.error sp reject_message
  in
  Cps_builder.program ~name ~params:[ "ctx" ] ~body ()

let compile_decision ?config ~(name : string) ~(accept : bool)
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
  Compile.compile_from_cps config input

(** Compile a C05-shaped conservation proof.

    [full] selects multi-asset [value_conserved] over lovelace-only. *)
let compile_conservation_decision ?config ?(full = false) ~(name : string)
    ~(inputs : t) ~(outputs : t) ~(reject_message : string) () :
    Compile.compile_outcome =
  let accept =
    if full then value_conserved ~inputs ~outputs
    else lovelace_conserved ~inputs ~outputs
  in
  compile_decision ?config ~name ~accept ~reject_message ()

(** Compile a C02-shaped obligation proof: [bag] must cover [required]. *)
let compile_obligation_decision ?config ~(name : string) ~(bag : Value.t)
    ~(required : Value.t) ~(reject_message : string) () :
    Compile.compile_outcome =
  let accept = obligation_covered ~bag ~required in
  compile_decision ?config ~name ~accept ~reject_message ()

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
