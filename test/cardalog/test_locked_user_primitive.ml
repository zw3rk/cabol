(** G7 (lane 91): program-level `:- primitive` wirings on the locked route.

    A user program can wire a locally declared relation to a UPLC
    builtin, naming its own nominal casts and readers instead of
    waiting on the library. The wiring needs complete
    predicate/argument/determinism declarations, no source clauses (a
    relation has clauses or a primitive, never both — the library
    schema invariant), a known builtin (E3015), and a matching arity
    (E3017, against the table in Locked_primitive). Wired calls check
    like imports (the user's declared signature) and lower through
    [lower_primitive]/[fold_primitive], the same code path as library
    primitives.

    Cells: a user `copy_bytes/2` wired to `bytes_identity` threads
    redeemer bytes through the cast into a `=` test, accept/reject at
    default and -O1 through the pinned pluc binary; the pre-rewrite
    FC02 port (inlined below) as the older-route twin with identical
    verdicts (the cast is transparent on both sides: a dropping or
    corrupting wiring would flip the verdicts); refusal cells for
    unknown builtins (E3015),
    arity mismatches (E3017), undeclared/duplicated/incomplete wirings
    (E3006), clauses with a wiring in either order (E3015), and a
    mistyped wired call (E3010, proving the user signature is
    enforced). *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module F = Cabol_kernel.Sc_fixture
module E = Cabol_backend.Eval_reference
module Pluc = Cabol_backend.Pluc_process
module LL = Cabol_cardalog.Locked_lower
module Compile = Cabol_backend.Compile
module Arts = Cabol_backend.Backend_artifacts

let bytes text = U.B (Bytes.of_string text)
let message = "Hello, World!"

let base_ctx =
  F.to_script_context_data (F.Spending
     {
       tx_id = "tx";
       out_index = 0;
       redeemer_int = 0;
       deadline_posix_ms = 0;
       lovelace_have = 0;
       lovelace_need = 0;
       datum_beneficiary = "cust";
     })

let with_redeemer redeemer = function
  | U.Constr (tag, [ txinfo; _; info ]) -> U.Constr (tag, [ txinfo; redeemer; info ])
  | _ -> failwith "script context shape"

let hello_ctx = with_redeemer (bytes message) base_ctx
let goodbye_ctx = with_redeemer (bytes "Goodbye, World!") base_ctx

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
    Pluc.with_temp_files ~prefix:"clog_userprim_" (fun input _output ->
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

(* N9 (lane 91 r7): a locked `=` miss fires the script error term
   (fail-closed; probed on the same `=` lowering in test_locked_equal).
   A builtin fault never carries the error term. The older-route twin
   keeps its verdict-level pin (cast transparency, both sides). *)
let assert_check ~label program data =
  let result = pluc_run ~label program data in
  let output = pluc_blob result in
  assert_bool
    (Printf.sprintf "%s: expected the script error term, output %s" label
       (String.escaped output))
    (result.Pluc.status <> Pluc.Exited 0
    && contains_sub ~sub:"Encountered error term" output
    && not (contains_sub ~sub:"Type mismatch:" output))

let header =
  {|:- module(copy_probe, [go/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(go/1).
:- predicate(copy_bytes/2).
:- argument(copy_bytes/2, 1, string, in).
:- argument(copy_bytes/2, 2, string, out).
:- determinism(copy_bytes/2, det).
:- primitive(copy_bytes/2, bytes_identity).
|}

let locked_source =
  header
  ^ {|go(script_context(_, R, spending_script(_, _))) :-
    redeemer_as_bytes(R, Msg),
    copy_bytes(Msg, Copy),
    Copy = "Hello, World!".
|}

let compile_locked ?(level = None) ~label source =
  match LL.compile_with ?requested_optimization:level ~filename:"<locked-userprim>" source with
  | Error error ->
      assert_failure
        (Printf.sprintf "%s: locked compile refused %s: %s" label error.LL.code
           error.LL.message)
  | Ok lowered -> (
      match lowered.LL.outcome.Compile.artifacts with
      | Some arts -> arts.Arts.uplc_text
      | None -> assert_failure (label ^ ": locked lowering produced no artifacts"))

let test_accept_default _ =
  assert_accept ~label:"locked wired cast accept default"
    (compile_locked ~label:"default" locked_source)
    hello_ctx

let test_accept_o1 _ =
  assert_accept ~label:"locked wired cast accept O1"
    (compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
       locked_source)
    hello_ctx

let test_reject_default _ =
  assert_check ~label:"locked wired cast wrong message rejects default"
    (compile_locked ~label:"default" locked_source)
    goodbye_ctx

let test_reject_o1 _ =
  assert_check ~label:"locked wired cast wrong message rejects O1"
    (compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
       locked_source)
    goodbye_ctx

(* bytes_identity lowers to a pass-through (no primop): the pipeline
   markers are the unwrap and the test around it. The verdict cells
   carry the wiring evidence — a dropping or corrupting wiring would
   flip them. *)
let test_embeds_pipeline _ =
  let uplc = compile_locked ~label:"default" locked_source in
  assert_bool "default UPLC unwraps bytes" (contains_sub ~sub:"unBData" uplc);
  assert_bool "default UPLC tests bytes" (contains_sub ~sub:"equalsByteString" uplc)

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

let owner_key_hex = "0ee8ca78eff349572602f0a40c7937d8e4f8af60d8d039aeb3dcf898"

let owner_key =
  Bytes.init (String.length owner_key_hex / 2) (fun i ->
      Char.chr (int_of_string ("0x" ^ String.sub owner_key_hex (i * 2) 2)))
  |> Bytes.to_string

let twin_ctx ~signatories ~redeemer =
  with_redeemer redeemer
    (F.to_script_context_data ~signatories ~validity_lower:0 ~output_addrs:[]
       (F.Spending
          {
            tx_id = "tx";
            out_index = 0;
            redeemer_int = 0;
            deadline_posix_ms = 0;
            lovelace_have = 0;
            lovelace_need = 0;
            datum_beneficiary = "cust";
          }))

let test_twin_accept _ =
  let arts = compile_older ~label:"twin" legacy_fc02_port in
  assert_bool "older twin FC02 accept"
    (E.is_unit_success
       (E.evaluate_validator_with_data arts
          (twin_ctx ~signatories:[ owner_key ] ~redeemer:(bytes message))))

let test_twin_reject _ =
  let arts = compile_older ~label:"twin" legacy_fc02_port in
  assert_bool "older twin FC02 wrong message rejects"
    (E.is_failure
       (E.evaluate_validator_with_data arts
          (twin_ctx ~signatories:[ owner_key ] ~redeemer:(bytes "Goodbye, World!"))))

(** {1 Refusals} *)

let refusal_code ~label source =
  match LL.compile_with ~filename:"<locked-userprim>" source with
  | Ok _ -> assert_failure (label ^ ": expected a refusal, compiled instead")
  | Error error -> error.LL.code

let decls =
  {|:- module(wire_probe, [go/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(go/1).
:- predicate(copy_bytes/2).
:- argument(copy_bytes/2, 1, string, in).
:- argument(copy_bytes/2, 2, string, out).
:- determinism(copy_bytes/2, det).
|}

let test_unknown_builtin_refused _ =
  let source =
    decls
    ^ {|:- primitive(copy_bytes/2, no_such_builtin).

go(script_context(_, R, spending_script(_, _))) :-
    redeemer_as_bytes(R, Msg),
    copy_bytes(Msg, Copy),
    Copy = "Hello, World!".
|}
  in
  assert_equal ~msg:"unknown builtin" "CLOG-E3015" (refusal_code ~label:"unknown" source)

let test_arity_mismatch_refused _ =
  let source =
    {|:- module(wire_probe, [go/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(go/1).
:- predicate(three_bytes/3).
:- argument(three_bytes/3, 1, string, in).
:- argument(three_bytes/3, 2, string, in).
:- argument(three_bytes/3, 3, string, out).
:- determinism(three_bytes/3, det).
:- primitive(three_bytes/3, bytes_identity).

go(script_context(_, R, spending_script(_, _))) :-
    redeemer_as_bytes(R, Msg),
    three_bytes(Msg, Msg, Copy),
    Copy = "Hello, World!".
|}
  in
  assert_equal ~msg:"arity mismatch" "CLOG-E3017" (refusal_code ~label:"arity" source)

let test_undeclared_refused _ =
  let source =
    {|:- module(wire_probe, [go/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(go/1).
:- primitive(ghost/2, bytes_identity).

go(script_context(_, R, spending_script(_, _))) :-
    redeemer_as_bytes(R, Msg),
    ghost(Msg, Copy),
    Copy = "Hello, World!".
|}
  in
  assert_equal ~msg:"undeclared" "CLOG-E3006" (refusal_code ~label:"undeclared" source)

let test_duplicate_refused _ =
  let source =
    decls
    ^ {|:- primitive(copy_bytes/2, bytes_identity).
:- primitive(copy_bytes/2, bytes_identity).

go(script_context(_, R, spending_script(_, _))) :-
    redeemer_as_bytes(R, Msg),
    copy_bytes(Msg, Copy),
    Copy = "Hello, World!".
|}
  in
  assert_equal ~msg:"duplicate" "CLOG-E3006" (refusal_code ~label:"duplicate" source)

let test_clause_after_wiring_refused _ =
  let source =
    decls
    ^ {|:- primitive(copy_bytes/2, bytes_identity).

copy_bytes(A, A).

go(script_context(_, R, spending_script(_, _))) :-
    redeemer_as_bytes(R, Msg),
    copy_bytes(Msg, Copy),
    Copy = "Hello, World!".
|}
  in
  assert_equal ~msg:"clause after wiring" "CLOG-E3015"
    (refusal_code ~label:"clause-after" source)

let test_wiring_after_clause_refused _ =
  let source =
    decls
    ^ {|copy_bytes(A, A).

:- primitive(copy_bytes/2, bytes_identity).

go(script_context(_, R, spending_script(_, _))) :-
    redeemer_as_bytes(R, Msg),
    copy_bytes(Msg, Copy),
    Copy = "Hello, World!".
|}
  in
  assert_equal ~msg:"wiring after clause" "CLOG-E3015"
    (refusal_code ~label:"wiring-after" source)

let test_incomplete_decls_refused _ =
  let source =
    {|:- module(wire_probe, [go/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(go/1).
:- predicate(copy_bytes/2).
:- determinism(copy_bytes/2, det).
:- primitive(copy_bytes/2, bytes_identity).

go(script_context(_, R, spending_script(_, _))) :-
    redeemer_as_bytes(R, Msg),
    copy_bytes(Msg, Copy),
    Copy = "Hello, World!".
|}
  in
  assert_equal ~msg:"incomplete" "CLOG-E3006" (refusal_code ~label:"incomplete" source)

let test_mistyped_call_refused _ =
  let source =
    decls
    ^ {|:- primitive(copy_bytes/2, bytes_identity).

go(script_context(_, R, spending_script(_, _))) :-
    redeemer_as_bytes(R, Msg),
    copy_bytes(Msg, 0).
|}
  in
  assert_equal ~msg:"mistyped wired call" "CLOG-E3010"
    (refusal_code ~label:"mistyped" source)

let suite =
  "locked-user-primitive"
  >::: [
         "locked wired cast accept default" >:: test_accept_default;
         "locked wired cast accept O1" >:: test_accept_o1;
         "locked wired cast wrong message rejects default" >:: test_reject_default;
         "locked wired cast wrong message rejects O1" >:: test_reject_o1;
         "locked pipeline embeds" >:: test_embeds_pipeline;
         "older twin FC02 accept" >:: test_twin_accept;
         "older twin FC02 wrong message rejects" >:: test_twin_reject;
         "unknown builtin refused E3015" >:: test_unknown_builtin_refused;
         "arity mismatch refused E3017" >:: test_arity_mismatch_refused;
         "undeclared wiring refused E3006" >:: test_undeclared_refused;
         "duplicate wiring refused E3006" >:: test_duplicate_refused;
         "clause after wiring refused E3015" >:: test_clause_after_wiring_refused;
         "wiring after clause refused E3015" >:: test_wiring_after_clause_refused;
         "incomplete decls refused E3006" >:: test_incomplete_decls_refused;
         "mistyped wired call refused E3010" >:: test_mistyped_call_refused;
       ]

let () = run_test_tt_main suite
