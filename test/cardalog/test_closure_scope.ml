(* A user sum named closure is an ordinary semidet pattern. The fatal
   closure check belongs to the library readers lower_endpoint and
   upper_endpoint, and only to the closure Bool that schema owns.
   These programs never call those readers.

   Helper clauses stay last-source-first, so the catch-all is written
   before the clause that calls two/1. A fatal error inside two would
   skip the catch-all. A plain miss lets it accept. Count of a miss
   stays zero, so draft (a real match) must reject N <= 0. *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module F = Cabol_kernel.Sc_fixture
module Pluc = Cabol_backend.Pluc_process

let constr tag fields = U.Constr (Z.of_int tag, fields)

let draft = constr 0 []
let sealed = constr 1 []
let archived = constr 3 []
let package closure = constr 0 [ closure ]

let base_ctx =
  F.to_script_context_data
    (F.Spending
       { tx_id = "tx"; out_index = 0; redeemer_int = 0;
         deadline_posix_ms = 0; lovelace_have = 0; lovelace_need = 0;
         datum_beneficiary = "cust" })

(* Spending ScriptInfo is Constr spending [TxOutRef, Just datum].
   Just is tag 0. The datum is the user's package constructor. *)
let with_datum datum =
  match base_ctx with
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
    Pluc.with_temp_files ~prefix:"clog_scope_" (fun input _output ->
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

let write_file path text =
  let channel = open_out path in
  Fun.protect ~finally:(fun () -> close_out_noerr channel) (fun () ->
      output_string channel text)

let remove_tree dir =
  Array.iter
    (fun name ->
      try Sys.remove (Filename.concat dir name) with Sys_error _ -> ())
    (Sys.readdir dir);
  try Unix.rmdir dir with Unix.Unix_error _ -> ()

(* Sibling schemas sit next to the source. The importer checks that
   directory before the embedded library. *)
let compile ~label ~schemas source =
  let dir = Filename.temp_file "clog_scope_" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o700;
  Fun.protect ~finally:(fun () -> remove_tree dir) (fun () ->
      List.iter
        (fun (name, text) -> write_file (Filename.concat dir (name ^ ".clog")) text)
        schemas;
      let path = Filename.concat dir "probe.clog" in
      write_file path source;
      match Cabol_cardalog.Cardalog_tooling.compile_bounded_auth ~input_file:path with
      | Ok artifact -> artifact.Cabol_cardalog.Cardalog_tooling.uplc_text
      | Error message -> assert_failure (label ^ ": compile failed: " ^ message))

let workflow_schema =
  {|% This is a user sum type, unrelated to validity_range.
:- constructor(closure, 0, draft).
:- constructor(closure, 1, sealed).
:- constructor(closure, 3, archived).
:- constructor(datum, 0, package(closure)).
|}

let workflow_schema_other =
  {|% This is a user sum type, unrelated to validity_range.
:- constructor(workflow_state, 0, draft).
:- constructor(workflow_state, 1, sealed).
:- constructor(workflow_state, 3, archived).
:- constructor(datum, 0, package(workflow_state)).
|}

(* LD-D3 (lane 91, r3): choice/1 is honestly nondet — the catch-all
   fact plus the two(D) rule can both succeed, so a semidet
   declaration is a located refusal (CLOG-E3077). The assertions below
   (accept on draft/sealed/archived datums) are unchanged. *)
let header schema_module =
  Printf.sprintf
    {|:- module(scope_probe, [go/1]).
:- use_module(cardano_plutus_v3).
:- use_module(%s).
:- plutus(v3).
:- export_validator(go/1).
:- predicate(two/1).
:- argument(two/1, 1, datum, in).
:- determinism(two/1, semidet).
:- predicate(choice/1).
:- argument(choice/1, 1, datum, in).
:- determinism(choice/1, nondet).
|}
    schema_module

let shared =
  header "workflow_schema"
  ^ {|two(package(draft)).
two(package(sealed)).
choice(_).
choice(D) :- two(D).
go(script_context(_,_,spending_script(_,just(D)))) :- choice(D).
|}

let single =
  header "workflow_schema"
  ^ {|two(package(draft)).
choice(_).
choice(D) :- two(D).
go(script_context(_,_,spending_script(_,just(D)))) :- choice(D).
|}

let count =
  header "workflow_schema"
  ^ {|two(package(draft)).
choice(_).
choice(D) :- two(D).
go(script_context(_,_,spending_script(_,just(D)))) :- count(two(D), N), N <= 0.
|}

let renamed =
  header "workflow_schema_other"
  ^ {|two(package(draft)).
two(package(sealed)).
choice(_).
choice(D) :- two(D).
go(script_context(_,_,spending_script(_,just(D)))) :- choice(D).
|}

let schemas_closure = [ ("workflow_schema", workflow_schema) ]
let schemas_other = [ ("workflow_schema_other", workflow_schema_other) ]

let accept_tags ~label program tags =
  List.iter
    (fun (name, closure) ->
      assert_accept ~label:(label ^ " " ^ name) program (with_datum (package closure)))
    tags

let test_shared _ =
  let program = compile ~label:"shared" ~schemas:schemas_closure shared in
  accept_tags ~label:"shared" program
    [ ("archived", archived); ("draft", draft); ("sealed", sealed) ]

let test_single _ =
  let program = compile ~label:"single" ~schemas:schemas_closure single in
  accept_tags ~label:"single" program
    [ ("archived", archived); ("draft", draft); ("sealed", sealed) ]

let test_count _ =
  let program = compile ~label:"count" ~schemas:schemas_closure count in
  assert_accept ~label:"count archived" program (with_datum (package archived));
  assert_accept ~label:"count sealed" program (with_datum (package sealed));
  assert_check ~label:"count draft" program (with_datum (package draft))

let test_renamed _ =
  let program = compile ~label:"renamed" ~schemas:schemas_other renamed in
  accept_tags ~label:"renamed" program
    [ ("archived", archived); ("draft", draft); ("sealed", sealed) ]

let suite =
  "closure scope"
  >::: [
         "shared pattern" >:: test_shared;
         "single pattern" >:: test_single;
         "count" >:: test_count;
         "renamed type" >:: test_renamed;
       ]

let () = run_test_tt_main suite
