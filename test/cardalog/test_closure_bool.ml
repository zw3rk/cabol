(* Value regressions for the owned validity readers. A malformed closure
   is the script error on a positive call, on a call that is followed by
   an accepting alternative, and under negation. A well-formed closure
   whose endpoint misses the comparison stays a plain false, so the
   alternative can accept and negation can succeed. An infinite bound
   does not read the closure. *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module F = Cabol_kernel.Sc_fixture
module Pluc = Cabol_backend.Pluc_process

let z n = Z.of_int n
let i n = U.I (z n)
let constr tag fields = U.Constr (z tag, fields)

let finite t = constr 1 [ i t ]
let neg_inf = constr 0 []
let pos_inf = constr 2 []
let opened = constr 0 []
let closed = constr 1 []
let bound extended closure = constr 0 [ extended; closure ]
let interval lower upper = constr 0 [ lower; upper ]

let base_ctx =
  F.to_script_context_data
    (F.Spending
       { tx_id = "tx"; out_index = 0; redeemer_int = 0;
         deadline_posix_ms = 0; lovelace_have = 0; lovelace_need = 0;
         datum_beneficiary = "cust" })

let with_range range =
  match base_ctx with
  | U.Constr (context_tag, [ U.Constr (txinfo_tag, fields); redeemer; info ]) ->
      let fields =
        List.mapi (fun index field -> if index = 7 then range else field) fields
      in
      U.Constr (context_tag, [ U.Constr (txinfo_tag, fields); redeemer; info ])
  | _ -> failwith "script context shape"

let lower_range lower_bound =
  with_range (interval lower_bound (bound (finite 9_000_000) closed))

let upper_range upper_bound =
  with_range (interval (bound (finite 0) closed) upper_bound)

let contains_sub ~sub text =
  let rec find idx =
    idx + String.length sub <= String.length text
    && (String.sub text idx (String.length sub) = sub || find (idx + 1))
  in
  find 0

let pluc_run ~label program data =
  assert_bool (label ^ ": pluc is required")
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  match
    Pluc.with_temp_files ~prefix:"clog_closure_" (fun input _output ->
        match Pluc.try_write_text input program with
        | Error message -> Error message
        | Ok () -> (
            match
              Pluc.run_contained ~program:"pluc"
                ~argv:[| "pluc"; "--arg"; Pluc.data_constant data; input |]
                ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
                ~stdin:Pluc.Dev_null_stdin ~wall_seconds:30.0
                ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
                ~output_bytes:Pluc.max_output_bytes
            with
            | Error failure -> Error (Pluc.contained_failure_message failure)
            | Ok result -> Ok result))
  with
  | Error message -> assert_failure (label ^ ": " ^ message)
  | Ok result -> result

let pluc_blob result =
  Bytes.to_string result.Pluc.stdout ^ Bytes.to_string result.Pluc.stderr

let assert_accept ~label program data =
  let result = pluc_run ~label program data in
  let output = pluc_blob result in
  assert_bool
    (Printf.sprintf "%s: expected unit accept, output %s" label
       (String.escaped output))
    (result.Pluc.status = Pluc.Exited 0 && contains_sub ~sub:"(con unit ())" output)

let assert_check ~label program data =
  let result = pluc_run ~label program data in
  let output = pluc_blob result in
  assert_bool
    (Printf.sprintf "%s: expected the script error term, output %s" label
       (String.escaped output))
    (result.Pluc.status <> Pluc.Exited 0
    && contains_sub ~sub:"Encountered error term" output
    && not (contains_sub ~sub:"Type mismatch:" output))

let compile ~label source =
  let path = Filename.temp_file "clog_closure_" ".clog" in
  let oc = open_out path in
  output_string oc source;
  close_out oc;
  Fun.protect ~finally:(fun () -> Sys.remove path) (fun () ->
      match Cabol_cardalog.Cardalog_tooling.compile_bounded_auth ~input_file:path with
      | Ok artifact -> artifact.Cabol_cardalog.Cardalog_tooling.uplc_text
      | Error message -> assert_failure (label ^ ": compile failed: " ^ message))

let lower_positive =
  {|:- module(closure_probe, [go/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(go/1).
go(script_context(Tx, _, spending_script(_, _))) :- tx_validity_start(Tx, 1000).
|}

let upper_positive =
  {|:- module(closure_probe, [go/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(go/1).
go(script_context(Tx, _, spending_script(_, _))) :- tx_validity_end(Tx, 2000).
|}

let lower_fallback =
  {|:- module(fallback_closure, [go/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(go/1).
:- predicate(raw_endpoint/2).
:- argument(raw_endpoint/2, 1, validity_range, in).
:- argument(raw_endpoint/2, 2, integer, out).
:- determinism(raw_endpoint/2, semidet).
raw_endpoint(interval(bound(finite(B), _), _), B).
go(script_context(Tx, _, spending_script(_, _))) :- tx_validity_start(Tx, 1000).
go(script_context(Tx, _, spending_script(_, _))) :- tx_info_range(Tx, Range), raw_endpoint(Range, 1000).
|}

let upper_fallback =
  {|:- module(fallback_closure, [go/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(go/1).
:- predicate(raw_endpoint/2).
:- argument(raw_endpoint/2, 1, validity_range, in).
:- argument(raw_endpoint/2, 2, integer, out).
:- determinism(raw_endpoint/2, semidet).
raw_endpoint(interval(_, bound(finite(B), _)), B).
go(script_context(Tx, _, spending_script(_, _))) :- tx_validity_end(Tx, 2000).
go(script_context(Tx, _, spending_script(_, _))) :- tx_info_range(Tx, Range), raw_endpoint(Range, 2000).
|}

let lower_negated =
  {|:- module(closure_probe, [go/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(go/1).
go(script_context(Tx, _, spending_script(_, _))) :- not(tx_validity_start(Tx, 1000)).
|}

let upper_negated =
  {|:- module(closure_probe, [go/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(go/1).
go(script_context(Tx, _, spending_script(_, _))) :- not(tx_validity_end(Tx, 2000)).
|}

let bad_bounds time =
  [
    ("tag 3", bound (finite time) (constr 3 []));
    ("tag 127", bound (finite time) (constr 127 []));
    ("constr 0 with a field", bound (finite time) (constr 0 [ i 5 ]));
    ("constr 1 with a field", bound (finite time) (constr 1 [ i 5 ]));
    ("integer closure", bound (finite time) (i 5));
  ]

let check_bad ~label program range_of time =
  List.iter
    (fun (name, bound_value) ->
      assert_check ~label:(label ^ " " ^ name) program (range_of bound_value))
    (bad_bounds time)

let test_lower_positive _ =
  let program = compile ~label:"lower positive" lower_positive in
  assert_accept ~label:"lower closed 1000" program
    (lower_range (bound (finite 1000) closed));
  assert_accept ~label:"lower open 999" program
    (lower_range (bound (finite 999) opened));
  assert_check ~label:"lower closed 999" program
    (lower_range (bound (finite 999) closed));
  assert_check ~label:"lower open 1000" program
    (lower_range (bound (finite 1000) opened));
  assert_check ~label:"lower neginf integer closure" program
    (lower_range (bound neg_inf (i 5)));
  check_bad ~label:"lower positive" program lower_range 1000

let test_upper_positive _ =
  let program = compile ~label:"upper positive" upper_positive in
  assert_accept ~label:"upper closed 2000" program
    (upper_range (bound (finite 2000) closed));
  assert_accept ~label:"upper open 2001" program
    (upper_range (bound (finite 2001) opened));
  assert_check ~label:"upper closed 2001" program
    (upper_range (bound (finite 2001) closed));
  assert_check ~label:"upper open 2000" program
    (upper_range (bound (finite 2000) opened));
  assert_check ~label:"upper posinf integer closure" program
    (upper_range (bound pos_inf (i 5)));
  check_bad ~label:"upper positive" program upper_range 2000

let test_lower_fallback _ =
  let program = compile ~label:"lower fallback" lower_fallback in
  assert_accept ~label:"fallback lower closed 1000" program
    (lower_range (bound (finite 1000) closed));
  assert_accept ~label:"fallback lower open 999" program
    (lower_range (bound (finite 999) opened));
  (* The library clause misses (effective 1001). The raw finite read of
     1000 accepts. A malformed closure must not reach that clause. *)
  assert_accept ~label:"fallback lower open 1000" program
    (lower_range (bound (finite 1000) opened));
  assert_check ~label:"fallback lower closed 999" program
    (lower_range (bound (finite 999) closed));
  assert_check ~label:"fallback lower neginf" program
    (lower_range (bound neg_inf (i 5)));
  check_bad ~label:"fallback lower" program lower_range 1000

let test_upper_fallback _ =
  let program = compile ~label:"upper fallback" upper_fallback in
  assert_accept ~label:"fallback upper closed 2000" program
    (upper_range (bound (finite 2000) closed));
  assert_accept ~label:"fallback upper open 2001" program
    (upper_range (bound (finite 2001) opened));
  assert_accept ~label:"fallback upper open 2000" program
    (upper_range (bound (finite 2000) opened));
  assert_check ~label:"fallback upper closed 2001" program
    (upper_range (bound (finite 2001) closed));
  assert_check ~label:"fallback upper posinf" program
    (upper_range (bound pos_inf (i 5)));
  check_bad ~label:"fallback upper" program upper_range 2000

let test_lower_negated _ =
  let program = compile ~label:"lower negated" lower_negated in
  assert_check ~label:"not lower closed 1000" program
    (lower_range (bound (finite 1000) closed));
  assert_check ~label:"not lower open 999" program
    (lower_range (bound (finite 999) opened));
  assert_accept ~label:"not lower open 1000" program
    (lower_range (bound (finite 1000) opened));
  assert_accept ~label:"not lower closed 999" program
    (lower_range (bound (finite 999) closed));
  assert_accept ~label:"not lower neginf tag 3" program
    (lower_range (bound neg_inf (constr 3 [])));
  assert_accept ~label:"not lower neginf integer" program
    (lower_range (bound neg_inf (i 5)));
  check_bad ~label:"not lower" program lower_range 1000

let test_upper_negated _ =
  let program = compile ~label:"upper negated" upper_negated in
  assert_check ~label:"not upper closed 2000" program
    (upper_range (bound (finite 2000) closed));
  assert_check ~label:"not upper open 2001" program
    (upper_range (bound (finite 2001) opened));
  assert_accept ~label:"not upper open 2000" program
    (upper_range (bound (finite 2000) opened));
  assert_accept ~label:"not upper closed 2001" program
    (upper_range (bound (finite 2001) closed));
  assert_accept ~label:"not upper posinf tag 127" program
    (upper_range (bound pos_inf (constr 127 [])));
  assert_accept ~label:"not upper posinf integer" program
    (upper_range (bound pos_inf (i 5)));
  check_bad ~label:"not upper" program upper_range 2000

let suite =
  "cardalog validity closure" >::: [
    "positive lower" >:: test_lower_positive;
    "positive upper" >:: test_upper_positive;
    "fallback lower" >:: test_lower_fallback;
    "fallback upper" >:: test_upper_fallback;
    "negated lower" >:: test_lower_negated;
    "negated upper" >:: test_upper_negated;
  ]

let () = run_test_tt_main suite
