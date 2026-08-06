(** Karda table / Value-shaped host IR.

    Rows carry [Cabol_kernel.Value.t] (sparse multi-asset). Host checks
    (lovelace leq, map/filter) are pure functions; compile path for the
    prototype smoke remains C00 accept — decision→CPS is a later milestone
    (see [PARALLEL-FE-TRACKS.md] C2).

    Not a full ArrayCore language. *)

open Cabol_kernel

(** One table row: opaque id + sparse Value payload. *)
type row = {
  id : string;
  value : Value.t;
}

type t = row list

let empty : t = []

(** Row with only a lovelace component. *)
let row_of_lovelace ~(id : string) ~(lovelace : int) : row =
  {
    id;
    value = Value.of_lovelace (Types.Lovelace.of_z (Z.of_int lovelace));
  }

let add_row (tbl : t) (r : row) : t = r :: tbl

(** Host: does [have] cover at least [need] lovelace? Uses [Value.leq]. *)
let lovelace_leq ~(need : int) (have : Value.t) : bool =
  let need_v = Value.of_lovelace (Types.Lovelace.of_z (Z.of_int need)) in
  Value.leq need_v have

(** Same check on a row's value. *)
let row_lovelace_leq ~(need : int) (r : row) : bool =
  lovelace_leq ~need r.value

(** Pure host map over rows (ArrayCore map stub — no UPLC emit). *)
let map_rows (f : row -> row) (tbl : t) : t = List.map f tbl

(** Pure host filter (ArrayCore filter stub — no UPLC emit). *)
let filter_rows (f : row -> bool) (tbl : t) : t = List.filter f tbl

(** Extract lovelace as [int] for fixtures (truncates only if out of int range;
    test fixtures use small amounts). *)
let row_lovelace_int (r : row) : int =
  Z.to_int (Types.Lovelace.to_z (Value.lovelace r.value))

(** C2 — host decision from filtered rows → Accept/Reject CPS.

    [mode = `Any]: accept if at least one row passes [pred].
    [mode = `All]: accept if table non-empty and every row passes [pred].
    Empty table under [`All] rejects (no proof of coverage). *)

open Cabol_backend

type decision_mode = Any | All

let span_for (name : string) : Cps_builder.span =
  Cps_builder.synthetic_span ~filename:("karda:" ^ name) ()

let decision_program ~(name : string) ~(accept : bool) ~(reject_message : string)
    : Cabol_cps.Cps_ast.program =
  let sp = span_for name in
  let body =
    if accept then Cps_builder.halt sp (Cps_builder.unit sp)
    else Cps_builder.error sp reject_message
  in
  Cps_builder.program ~name ~params:[ "ctx" ] ~body ()

let rows_decide (mode : decision_mode) (pred : row -> bool) (tbl : t) : bool =
  match mode with
  | Any -> List.exists pred tbl
  | All -> tbl <> [] && List.for_all pred tbl

(** Filter-shaped host proof: if decision holds, accept CPS else reject. *)
let compile_filter_decision ?config ~(name : string) ~(mode : decision_mode)
    ~(pred : row -> bool) ~(reject_message : string) (tbl : t) :
    Compile.compile_outcome =
  let config =
    Option.value config ~default:(
      let c = Backend_config.default () in
      {
        c with
        language_id = "karda";
        language_version = "0.0.0";
        compiler_version = "karda-table";
        deterministic_seed = "karda-table";
        emit_source_map = false;
      })
  in
  let accept = rows_decide mode pred tbl in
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

(** Fixture: two lovelace rows (rich + poor). *)
let fixture_two_outputs () : t =
  empty
  |> fun t -> add_row t (row_of_lovelace ~id:"rich" ~lovelace:2_000_000)
  |> fun t -> add_row t (row_of_lovelace ~id:"poor" ~lovelace:100_000)

(** C3 — multi-asset host algebra via [Value.contains] / [singleton]. *)

(** Asset class from policy + token name strings (fixtures). *)
let asset_class ~(policy : string) ~(name : string) : Value.asset_class =
  {
    policy = Types.Policy_id.of_string policy;
    name = Types.Token_name.of_string name;
  }

(** Row with lovelace + optional non-ADA assets [(policy, name, amount)]. *)
let row_of_value ~(id : string) ~(lovelace : int)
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
  { id; value }

(** Obligation bag: lovelace + assets that [available] must cover. *)
let obligation ~(lovelace : int)
    ?(assets : (string * string * int) list = []) () : Value.t =
  (row_of_value ~id:"_" ~lovelace ~assets ()).value

(** [Value.contains available required] — true when available covers required. *)
let value_covers ~(available : Value.t) ~(required : Value.t) : bool =
  Value.contains available required

let row_covers ~(required : Value.t) (r : row) : bool =
  value_covers ~available:r.value ~required

(** Fixture: one row with 2 ADA + 5 of policy/token. *)
let fixture_token_row () : row =
  row_of_value ~id:"utxo0" ~lovelace:2_000_000
    ~assets:[ ("deadbeef", "MyToken", 5) ]
    ()

(** {1 Pretty / surface seed (KARD-0)} *)

let string_of_row (r : row) : string =
  Printf.sprintf "%s:%d" r.id (row_lovelace_int r)

let string_of_table (tbl : t) : string =
  match tbl with
  | [] -> "(empty)"
  | _ -> String.concat "; " (List.map string_of_row tbl)

let string_of_decision ~(name : string) ~(accept : bool) : string =
  Printf.sprintf "%s → %s" name (if accept then "ACCEPT" else "REJECT")

(** Compile accept/reject from a multi-asset contains decision on one row. *)
let compile_contains_decision ?config ~(name : string) ~(required : Value.t)
    ~(reject_message : string) (r : row) : Compile.compile_outcome =
  let accept = row_covers ~required r in
  let config =
    Option.value config ~default:(
      let c = Backend_config.default () in
      {
        c with
        language_id = "karda";
        language_version = "0.0.0";
        compiler_version = "karda-table";
        deterministic_seed = "karda-table";
        emit_source_map = false;
      })
  in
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
