(* Source-order entry clauses stay first-clause-first. A library read
   of a redeemer or an inline datum whose kind the program did not
   choose is a plain false on the wrong kind, so the next entry clause
   can accept. A real constructor is still read. A one-clause program
   rejects a miss with the script error, not an evaluator fault. *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module F = Cabol_kernel.Sc_fixture
module Pluc = Cabol_backend.Pluc_process

let constr tag fields = U.Constr (Z.of_int tag, fields)
let integer n = U.I (Z.of_int n)
let bytes text = U.B (Bytes.of_string text)

let base_ctx =
  F.to_script_context_data
    (F.Spending
       { tx_id = "tx"; out_index = 0; redeemer_int = 0;
         deadline_posix_ms = 0; lovelace_have = 0; lovelace_need = 0;
         datum_beneficiary = "cust" })

let with_redeemer redeemer = function
  | U.Constr (context_tag, [ txinfo; _; info ]) ->
      U.Constr (context_tag, [ txinfo; redeemer; info ])
  | _ -> failwith "script context shape"

let with_datum datum = function
  | U.Constr (context_tag, [ txinfo; redeemer; U.Constr (info_tag, [ out_ref; _ ]) ])
    ->
      U.Constr
        (context_tag, [
           txinfo; redeemer; U.Constr (info_tag, [ out_ref; constr 0 [ datum ] ]);
         ])
  | _ -> failwith "script context shape"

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
    Pluc.with_temp_files ~prefix:"clog_order_" (fun input _output ->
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
  let path = Filename.temp_file "clog_order_" ".clog" in
  let channel = open_out path in
  Fun.protect ~finally:(fun () -> close_out_noerr channel) (fun () ->
      output_string channel source);
  Fun.protect ~finally:(fun () -> Sys.remove path) (fun () ->
      match Cabol_cardalog.Cardalog_tooling.compile_bounded_auth ~input_file:path with
      | Ok artifact -> artifact.Cabol_cardalog.Cardalog_tooling.uplc_text
      | Error message -> assert_failure (label ^ ": compile failed: " ^ message))

let order_fault =
  {|:- module(order_fault, [go/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(go/1).
go(script_context(_, _, spending_script(_, _))) :- tx_redeemer_constr(0).
go(script_context(_, _, spending_script(_, _))).
|}

let redeemer_only =
  {|:- module(redeemer_only, [go/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(go/1).
go(script_context(_, _, spending_script(_, _))) :- tx_redeemer_constr(0).
|}

let datum_field_fallback =
  {|:- module(datum_field_fallback, [go/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(go/1).
go(script_context(_, _, spending_script(_, just(D)))) :- datum_field_integer(D, 0, 7).
go(script_context(_, _, spending_script(_, _))).
|}

let datum_field_only =
  {|:- module(datum_field_only, [go/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(go/1).
go(script_context(_, _, spending_script(_, just(D)))) :- datum_field_integer(D, 0, 7).
|}

let datum_tag_fallback =
  {|:- module(datum_tag_fallback, [go/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(go/1).
go(script_context(_, _, spending_script(_, just(D)))) :- datum_constr_tag(D, 0).
go(script_context(_, _, spending_script(_, _))).
|}

let test_order_fault _ =
  let program = compile ~label:"order fault" order_fault in
  assert_accept ~label:"integer redeemer" program
    (with_redeemer (integer 42) base_ctx);
  assert_accept ~label:"bytes redeemer" program
    (with_redeemer (bytes "ab") base_ctx);
  assert_accept ~label:"constructor redeemer" program
    (with_redeemer (constr 0 []) base_ctx)

let test_redeemer_only _ =
  let program = compile ~label:"redeemer only" redeemer_only in
  assert_accept ~label:"constructor tag 0" program
    (with_redeemer (constr 0 []) base_ctx);
  assert_check ~label:"constructor tag 1" program
    (with_redeemer (constr 1 []) base_ctx);
  assert_check ~label:"integer redeemer" program
    (with_redeemer (integer 42) base_ctx);
  assert_check ~label:"bytes redeemer" program
    (with_redeemer (bytes "ab") base_ctx)

let test_datum_field _ =
  let fallback = compile ~label:"datum field fallback" datum_field_fallback in
  let only = compile ~label:"datum field only" datum_field_only in
  let seven = constr 0 [ integer 7 ] in
  assert_accept ~label:"field fallback integer datum" fallback
    (with_datum (integer 42) base_ctx);
  assert_accept ~label:"field fallback bytes datum" fallback
    (with_datum (bytes "ab") base_ctx);
  assert_accept ~label:"field fallback constructor" fallback
    (with_datum seven base_ctx);
  assert_accept ~label:"field only constructor" only (with_datum seven base_ctx);
  assert_check ~label:"field only integer datum" only
    (with_datum (integer 42) base_ctx)

let test_datum_tag _ =
  let program = compile ~label:"datum tag fallback" datum_tag_fallback in
  assert_accept ~label:"tag fallback integer datum" program
    (with_datum (integer 42) base_ctx);
  assert_accept ~label:"tag fallback constructor" program
    (with_datum (constr 0 []) base_ctx)

let suite =
  "order safe"
  >::: [
         "order fault" >:: test_order_fault;
         "redeemer only" >:: test_redeemer_only;
         "datum field" >:: test_datum_field;
         "datum tag" >:: test_datum_tag;
       ]

let () = run_test_tt_main suite
