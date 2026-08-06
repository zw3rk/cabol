(** CardaLog ground fact store + deterministic query fixture.

    Host-evaluates [query_holds]; if true, emit accept CPS else reject
    via [Cps_builder]. Not a Prolog VM — finite ground atoms only
    (see [PARALLEL-FE-TRACKS.md] D1). *)

open Cabol_backend

(** Ground atom: predicate name + string arguments. *)
type atom = {
  pred : string;
  args : string list;
}

type store = atom list

let empty : store = []

let assert_fact (store : store) ~(pred : string) ~(args : string list) : store =
  { pred; args } :: store

(** Deterministic membership query (no search, no rules yet). *)
let query_holds (store : store) ~(pred : string) ~(args : string list) : bool =
  List.exists
    (fun (a : atom) ->
      String.equal a.pred pred && List.equal String.equal a.args args)
    store

let span_for (name : string) : Cps_builder.span =
  Cps_builder.synthetic_span ~filename:("cardalog:" ^ name) ()

(** Build accept or reject CPS from a host query result. *)
let decision_program ~(name : string) ~(holds : bool) ~(reject_message : string)
    : Cabol_cps.Cps_ast.program =
  let sp = span_for name in
  let body =
    if holds then Cps_builder.halt sp (Cps_builder.unit sp)
    else Cps_builder.error sp reject_message
  in
  Cps_builder.program ~name ~params:[ "ctx" ] ~body ()

(** Host-query [store], then compile accept (holds) or reject (¬holds). *)
let compile_query ?config ~(name : string) (store : store) ~(pred : string)
    ~(args : string list) ~(reject_message : string) : Compile.compile_outcome =
  let config =
    Option.value config ~default:(
      let c = Backend_config.default () in
      {
        c with
        language_id = "cardalog";
        language_version = "0.0.0";
        compiler_version = "cardalog-facts";
        deterministic_seed = "cardalog-facts";
        emit_source_map = false;
      })
  in
  let holds = query_holds store ~pred ~args in
  let program = decision_program ~name ~holds ~reject_message in
  let input : Backend_input.t =
    {
      program;
      source_files = [];
      field_strategy = No_fields;
      language_id = "cardalog";
      language_version = "0.0.0";
      purpose = Some Cabol_kernel.Script_context.Spending;
      source_map_locs = None;
    }
  in
  Compile.compile_from_cps config input

(** Fixture store: [authorized("alice")]. *)
let fixture_authorized_alice () : store =
  assert_fact empty ~pred:"authorized" ~args:[ "alice" ]
