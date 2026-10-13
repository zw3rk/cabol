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
let compile_query_with ?requested_optimization ?config ~(name : string) (store : store) ~(pred : string)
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
  Compile.compile_from_cps ?requested_optimization config input

(** Fixture store: [authorized("alice")]. *)
let compile_query ?config ~name __p1 ~pred ~args ~reject_message =
  compile_query_with ?config ~name __p1 ~pred ~args ~reject_message

let fixture_authorized_alice () : store =
  assert_fact empty ~pred:"authorized" ~args:[ "alice" ]

(** D2 — one nonrecursive Horn rule evaluated on the host.

    Rule shape: [head(args) :- body1(args), body2(args), ... ]
    (same arity on every atom; shared arg vector — finite, det, no search). *)

type rule = {
  head : string;
  body : string list;
      (** Body predicate names; each applied to the same [args] as the head. *)
}

(** Does every body atom hold for [args] in [store]? *)
let body_holds (store : store) (body : string list) ~(args : string list) : bool
    =
  List.for_all (fun pred -> query_holds store ~pred ~args) body

(** Derive [head(args)] when the rule body holds; otherwise leave store. *)
let apply_rule (store : store) (rule : rule) ~(args : string list) : store =
  if body_holds store rule.body ~args then
    assert_fact store ~pred:rule.head ~args
  else store

(** Fixed rule: [allowed(X) :- authorized(X), active(X)]. *)
let rule_allowed : rule = { head = "allowed"; body = [ "authorized"; "active" ] }

(** Fixture: alice authorized+active → derive allowed(alice);
    bob authorized only → allowed(bob) does not hold. *)
let fixture_allowed_rule () : store =
  let s =
    empty
    |> fun s -> assert_fact s ~pred:"authorized" ~args:[ "alice" ]
    |> fun s -> assert_fact s ~pred:"active" ~args:[ "alice" ]
    |> fun s -> assert_fact s ~pred:"authorized" ~args:[ "bob" ]
  in
  let s = apply_rule s rule_allowed ~args:[ "alice" ] in
  apply_rule s rule_allowed ~args:[ "bob" ]

(** Compile from a derived (or missing) head after applying [rule]. *)
let compile_from_rule_with ?requested_optimization ?config ~(name : string) (store : store) (rule : rule)
    ~(args : string list) ~(reject_message : string) : Compile.compile_outcome =
  let store' = apply_rule store rule ~args in
  compile_query_with ?requested_optimization ?config ~name store' ~pred:rule.head ~args ~reject_message

(** D3 — host witness / proof label (not on-chain yet).

    Stable string form for tests and reject messages:
    [witness:<pred>(<arg1>,…)] when the ground atom holds;
    [witness:missing:<pred>(…)] when it does not. *)

let compile_from_rule ?config ~name __p1 __p2 ~args ~reject_message =
  compile_from_rule_with ?config ~name __p1 __p2 ~args ~reject_message

let format_atom ~(pred : string) ~(args : string list) : string =
  let args_s = String.concat "," args in
  Printf.sprintf "%s(%s)" pred args_s

let witness_label (store : store) ~(pred : string) ~(args : string list) :
    string =
  let atom = format_atom ~pred ~args in
  if query_holds store ~pred ~args then "witness:" ^ atom
  else "witness:missing:" ^ atom

(** Reject message that embeds the witness label (stable). *)
let reject_with_witness (store : store) ~(pred : string) ~(args : string list)
    : string =
  "not proven: " ^ witness_label store ~pred ~args

(** Compile accept/reject; reject message always includes the witness label. *)
let compile_query_with_witness_with ?requested_optimization ?config ~(name : string) (store : store)
    ~(pred : string) ~(args : string list) : Compile.compile_outcome =
  let holds = query_holds store ~pred ~args in
  let reject_message = reject_with_witness store ~pred ~args in
  (* Accept path still uses decision_program; label only on reject message. *)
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
  Compile.compile_from_cps ?requested_optimization config input
let compile_query_with_witness ?config ~name __p1 ~pred ~args =
  compile_query_with_witness_with ?config ~name __p1 ~pred ~args

