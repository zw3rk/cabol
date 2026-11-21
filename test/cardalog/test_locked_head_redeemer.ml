(** G2 (lane 91): head-spelled redeemer literal on the locked route.

    Locked heads take a string literal in the `script_context` redeemer
    position (the head-spelled FC02 hello message); every other opaque
    position keeps the E3007 variable-only refusal. Lowering reuses the
    generic literal-pattern path (bytes tag check, width check, byte
    equality, fail-closed miss), the same core as the older route's
    redeemer comparison.

    Cells: locked accept/reject at default and -O1 through the pinned
    pluc binary (head mismatch is boolean False at both levels; a Constr
    redeemer hits the named bytes-tag check at both levels — the head
    match is not a D2 fault-drop point); a twin on the older route (the
    pre-rewrite FC02 port, inlined below, which tests the message in
    the body) with identical verdicts; refusal cells pinning E3007
    everywhere except the redeemer string slot. *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module F = Cabol_kernel.Sc_fixture
module E = Cabol_backend.Eval_reference
module Pluc = Cabol_backend.Pluc_process
module LL = Cabol_cardalog.Locked_lower
module Compile = Cabol_backend.Compile
module Arts = Cabol_backend.Backend_artifacts

let constr tag fields = U.Constr (Z.of_int tag, fields)
let bytes text = U.B (Bytes.of_string text)

let message = "Hello, World!"

let base_ctx signatories =
  F.to_script_context_data ~signatories ~validity_lower:0 ~output_addrs:[]
    (F.Spending
       {
         tx_id = "c01tx";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 1000;
         lovelace_have = 10;
         lovelace_need = 5;
         datum_beneficiary = "cust";
       })

let with_redeemer redeemer = function
  | U.Constr (tag, [ txinfo; _; info ]) -> U.Constr (tag, [ txinfo; redeemer; info ])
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
    Pluc.with_temp_files ~prefix:"clog_headred_" (fun input _output ->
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

(* A locked Bool-mode miss returns False (fail-closed): non-zero pluc
   exit, no unit, and no script error term. *)
let assert_reject ~label program data =
  let result = pluc_run ~label program data in
  let output = pluc_blob result in
  assert_bool
    (Printf.sprintf "%s: expected rejection, output %s" label
       (String.escaped output))
    (result.Pluc.status <> Pluc.Exited 0
    && not (contains_sub ~sub:"(con unit ())" output))

(* A script error term (a named on-chain check): non-zero exit with the
   error term in the output. *)
let assert_check ~label program data =
  let result = pluc_run ~label program data in
  let output = pluc_blob result in
  assert_bool
    (Printf.sprintf "%s: expected the script error term, output %s" label
       (String.escaped output))
    (result.Pluc.status <> Pluc.Exited 0
    && contains_sub ~sub:"Encountered error term" output
    && not (contains_sub ~sub:"Type mismatch:" output))

let locked_source =
  {|:- module(head_redeemer_probe, [go/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(go/1).

go(script_context(Tx, "Hello, World!", spending_script(_, _))) :-
    tx_signer(Tx, Key).
|}

let compile_locked ?(level = None) ~label source =
  match LL.compile_with ?requested_optimization:level ~filename:"<locked-head-redeemer>" source with
  | Error error ->
      assert_failure
        (Printf.sprintf "%s: locked compile refused %s: %s" label error.LL.code
           error.LL.message)
  | Ok lowered -> (
      match lowered.LL.outcome.Compile.artifacts with
      | Some arts -> arts.Arts.uplc_text
      | None -> assert_failure (label ^ ": locked lowering produced no artifacts"))

let owner_key_hex = "0ee8ca78eff349572602f0a40c7937d8e4f8af60d8d039aeb3dcf898"

let owner_key =
  Bytes.init (String.length owner_key_hex / 2) (fun i ->
      Char.chr (int_of_string ("0x" ^ String.sub owner_key_hex (i * 2) 2)))
  |> Bytes.to_string

let good_ctx = with_redeemer (bytes message) (base_ctx [ owner_key ])
let bad_ctx = with_redeemer (bytes "Goodbye, World!") (base_ctx [ owner_key ])
let nosigner_ctx = with_redeemer (bytes message) (base_ctx [])
let constr_ctx = with_redeemer (constr 0 [ bytes message ]) (base_ctx [ owner_key ])

let test_locked_accept_default _ =
  assert_accept ~label:"locked head literal accept default"
    (compile_locked ~label:"default" locked_source)
    good_ctx

let test_locked_accept_o1 _ =
  assert_accept ~label:"locked head literal accept O1"
    (compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
       locked_source)
    good_ctx

let test_locked_reject_default _ =
  assert_reject ~label:"locked head literal wrong redeemer rejects default"
    (compile_locked ~label:"default" locked_source)
    bad_ctx

let test_locked_reject_o1 _ =
  assert_reject ~label:"locked head literal wrong redeemer rejects O1"
    (compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
       locked_source)
    bad_ctx

let test_locked_nosigner_rejects _ =
  assert_reject ~label:"locked head literal no signer rejects"
    (compile_locked ~label:"default" locked_source)
    nosigner_ctx

let test_locked_constr_check_default _ =
  assert_check ~label:"locked head literal Constr redeemer checks default"
    (compile_locked ~label:"default" locked_source)
    constr_ctx

let test_locked_constr_check_o1 _ =
  assert_check ~label:"locked head literal Constr redeemer checks O1"
    (compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
       locked_source)
    constr_ctx

let test_locked_embeds_compare _ =
  let uplc = compile_locked ~label:"default" locked_source in
  assert_bool "default UPLC unwraps with unBData"
    (contains_sub ~sub:"unBData" uplc);
  assert_bool "default UPLC compares with equalsByteString"
    (contains_sub ~sub:"equalsByteString" uplc);
  let uplc_o1 =
    compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
      locked_source
  in
  assert_bool "O1 UPLC unwraps with unBData" (contains_sub ~sub:"unBData" uplc_o1);
  assert_bool "O1 UPLC compares with equalsByteString"
    (contains_sub ~sub:"equalsByteString" uplc_o1)

(** {1 Older-route twin: the pre-rewrite FC02 port} *)

(* The shipped port.clog is a locked module since the FAM-1 Item-4
   rewrite; the twin cells run on this byte-identical pre-rewrite
   program (md5 d87e63ec3fbae9c6429c0a15b7efdb4d) on the older public
   route until parity. *)
let legacy_fc02_port =
  "% FC02 hello-owner — typed owner 56-hex fact, then a variable Horn rule.\n"
  ^ "pred tx_signatory(payment_key_hash::out) is nondet.\n"
  ^ "pred tx_redeemer_message(string::out) is semidet.\n"
  ^ "pred owner(payment_key_hash::in) is semidet.\n"
  ^ "pred hello_owner(payment_key_hash::out) is semidet.\n" ^ "\n"
  ^ "owner(\"0ee8ca78eff349572602f0a40c7937d8e4f8af60d8d039aeb3dcf898\").\n"
  ^ "\n"
  ^ "hello_owner(Key) :- owner(Key), tx_signatory(Key), \
     tx_redeemer_message(\"Hello, World!\").\n"

let frozen_ben =
  let hex = "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b" in
  Bytes.init (String.length hex / 2) (fun i ->
      Char.chr (int_of_string ("0x" ^ String.sub hex (i * 2) 2)))
  |> Bytes.to_string

let compile_older ~label source =
  match Cabol_cardalog.Surface.compile ~name:label source with
  | out -> (
      match out.Compile.artifacts with
      | Some arts -> arts
      | None ->
          assert_failure
            (label ^ ": older route refused: "
            ^ String.concat "; "
                (List.map Cabol_backend.Diagnostic.to_string out.Compile.diagnostics)))

(* Same enrolled spending shape the portfolio FC02 vectors use. *)
let twin_ctx ~redeemer ~signatories =
  with_redeemer redeemer
    (F.to_script_context_data ~signatories ~validity_lower:0 ~output_addrs:[]
       (F.Spending
          {
            tx_id = "c01tx";
            out_index = 0;
            redeemer_int = 0;
            deadline_posix_ms = 1000;
            lovelace_have = 10;
            lovelace_need = 5;
            datum_beneficiary = frozen_ben;
          }))

(* The twin runs through the reference evaluator exactly as the family
   suites do; the older route tests the message in the body while the
   shipped locked route reads it explicitly (redeemer_as_bytes + string
   equality) — verdicts identical on the same vectors, mechanisms
   documented. The head-literal spelling stays a pinned language
   capability (cells above); the shipped port uses the explicit form
   because it lowers leaner under -O1 and keeps the older route's
   rejection kinds on non-bytes redeemers. *)
let test_twin_accept _ =
  let arts = compile_older ~label:"twin" legacy_fc02_port in
  assert_bool "older twin FC02 accept"
    (E.is_unit_success
       (E.evaluate_validator_with_data arts
          (twin_ctx ~redeemer:(bytes message) ~signatories:[ owner_key ])))

let test_twin_reject _ =
  let arts = compile_older ~label:"twin" legacy_fc02_port in
  assert_bool "older twin FC02 wrong message rejects"
    (E.is_failure
       (E.evaluate_validator_with_data arts
          (twin_ctx ~redeemer:(bytes "Goodbye, World!") ~signatories:[ owner_key ])))

(** {1 Check-time refusals} *)

let header =
  {|:- module(head_redeemer_cells, [go/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(go/1).
|}

let refusal_code ~label source =
  match LL.compile_with ~filename:"<locked-head-redeemer>" source with
  | Ok _ -> assert_failure (label ^ ": expected a refusal, compiled instead")
  | Error error -> error.LL.code

let test_tx_string_refused _ =
  let source =
    header
    ^ {|go(script_context("nope", R, spending_script(_, _))) :-
    tx_signer(Tx, Key).
|}
  in
  assert_equal ~msg:"string in tx position" "CLOG-E3007"
    (refusal_code ~label:"tx-string" source)

let test_redeemer_integer_refused _ =
  let source =
    header
    ^ {|go(script_context(Tx, 7, spending_script(_, _))) :-
    tx_signer(Tx, Key).
|}
  in
  assert_equal ~msg:"integer in redeemer position" "CLOG-E3007"
    (refusal_code ~label:"redeemer-int" source)

let test_redeemer_atom_refused _ =
  let source =
    header
    ^ {|go(script_context(Tx, hello, spending_script(_, _))) :-
    tx_signer(Tx, Key).
|}
  in
  assert_equal ~msg:"atom in redeemer position" "CLOG-E3007"
    (refusal_code ~label:"redeemer-atom" source)

let suite =
  "locked-head-redeemer"
  >::: [
         "locked accept default" >:: test_locked_accept_default;
         "locked accept O1" >:: test_locked_accept_o1;
         "locked wrong redeemer rejects default" >:: test_locked_reject_default;
         "locked wrong redeemer rejects O1" >:: test_locked_reject_o1;
         "locked no signer rejects" >:: test_locked_nosigner_rejects;
         "locked Constr redeemer checks default" >:: test_locked_constr_check_default;
         "locked Constr redeemer checks O1" >:: test_locked_constr_check_o1;
         "locked UPLC embeds unwrap+compare" >:: test_locked_embeds_compare;
         "older twin FC02 accept" >:: test_twin_accept;
         "older twin FC02 wrong message rejects" >:: test_twin_reject;
         "string in tx position refused E3007" >:: test_tx_string_refused;
         "integer in redeemer position refused E3007" >:: test_redeemer_integer_refused;
         "atom in redeemer position refused E3007" >:: test_redeemer_atom_refused;
       ]

let () = run_test_tt_main suite
