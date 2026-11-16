(** G5 (lane 91): SHA-256 equality on the locked route.

    The locked schema gains `sha256_eq/2` (library primitive `sha256`,
    controller ruling option B): both sides are bound byte strings, the
    preimage hashes with SHA-256 and the digest compares equal through
    the same core the typed route lowers (C.PSha256, then
    C.PEqualsByteString). A mismatch fails the goal fail-closed.

    Cells: locked accept/reject at default and -O1 through the pinned
    pluc binary; a twin on the older typed route (GEN-6 sha256+signer
    shape) with identical verdicts; check-time refusals (E3009 unbound,
    E3010 mistyped, E3017 arity) and the lower-time atom refusal
    (E3103). The locked mismatch fires the script error term (N9, probed:
    `Evaluation error: Encountered error term`, exit 6); the older twin
    rejects with its named script error — verdicts identical, mechanisms
    documented. *)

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

let base_ctx =
  F.to_script_context_data
    (F.Spending
       {
         tx_id = "tx";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 0;
         lovelace_have = 0;
         lovelace_need = 0;
         datum_beneficiary = "cust";
       })

let with_datum datum = function
  | U.Constr (context_tag, [ txinfo; redeemer; U.Constr (info_tag, [ out_ref; _ ]) ])
    ->
      U.Constr
        (context_tag, [ txinfo; redeemer; U.Constr (info_tag, [ out_ref; constr 0 [ datum ] ]) ])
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
    Pluc.with_temp_files ~prefix:"clog_sha256_" (fun input _output ->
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

(* N9 (lane 91 r7): a locked miss fires the script error term
   (fail-closed; probed: wrong preimage evaluates the error term, exit 6).
   A builtin fault never carries the error term. *)
let assert_check ~label program data =
  let result = pluc_run ~label program data in
  let output = pluc_blob result in
  assert_bool
    (Printf.sprintf "%s: expected the script error term, output %s" label
       (String.escaped output))
    (result.Pluc.status <> Pluc.Exited 0
    && contains_sub ~sub:"Encountered error term" output
    && not (contains_sub ~sub:"Type mismatch:" output))

let preimage = "lane91-g5-probe"

let digest =
  Cabol_common.Sha256.sha256_bytes (Bytes.of_string preimage)

let locked_source =
  {|:- module(sha256_probe, [go/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(go/1).

go(script_context(_, _, spending_script(_, just(D)))) :-
    datum_field_bytes(D, 0, Pre),
    datum_field_bytes(D, 1, Lock),
    sha256_eq(Pre, Lock).
|}

let compile_locked ?(level = None) ~label source =
  match LL.compile_with ?requested_optimization:level ~filename:"<locked-sha256>" source with
  | Error error ->
      assert_failure
        (Printf.sprintf "%s: locked compile refused %s: %s" label error.LL.code
           error.LL.message)
  | Ok lowered -> (
      match lowered.LL.outcome.Compile.artifacts with
      | Some arts -> arts.Arts.uplc_text
      | None -> assert_failure (label ^ ": locked lowering produced no artifacts"))

let good_ctx = with_datum (constr 0 [ bytes preimage; U.B digest ]) base_ctx
let bad_ctx = with_datum (constr 0 [ bytes "wrong-guess"; U.B digest ]) base_ctx

let test_locked_accept_default _ =
  assert_accept ~label:"locked sha256 accept default"
    (compile_locked ~label:"default" locked_source)
    good_ctx

let test_locked_accept_o1 _ =
  assert_accept ~label:"locked sha256 accept O1"
    (compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
       locked_source)
    good_ctx

let test_locked_reject_default _ =
  assert_check ~label:"locked sha256 wrong preimage rejects default"
    (compile_locked ~label:"default" locked_source)
    bad_ctx

let test_locked_reject_o1 _ =
  assert_check ~label:"locked sha256 wrong preimage rejects O1"
    (compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
       locked_source)
    bad_ctx

let test_locked_embeds_builtin _ =
  let uplc = compile_locked ~label:"default" locked_source in
  assert_bool "default UPLC hashes with sha2_256" (contains_sub ~sub:"sha2_256" uplc);
  let uplc_o1 =
    compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
      locked_source
  in
  assert_bool "O1 UPLC hashes with sha2_256" (contains_sub ~sub:"sha2_256" uplc_o1)

(** {1 Older-route twin (GEN-6 sha256+signer shape)} *)

let twin_key_hex =
  "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"

let hex_of_bytes bytes =
  let buf = Buffer.create (Bytes.length bytes * 2) in
  Bytes.iter (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c))) bytes;
  Buffer.contents buf

let twin_source =
  Printf.sprintf
    "pred tx_signatory(payment_key_hash::out) is nondet.\n\
     pred payee(payment_key_hash::in) is semidet.\n\
     pred lock(string::in) is semidet.\n\
     pred go(payment_key_hash::out) is semidet.\n\
     payee(\"%s\").\n\
     lock(\"%s\").\n\
     go(X) :- payee(X), lock(Digest), tx_signatory(X).\n"
    twin_key_hex
    (hex_of_bytes digest)

let twin_key =
  let n = String.length twin_key_hex in
  Bytes.init (n / 2) (fun i ->
      Char.chr (int_of_string ("0x" ^ String.sub twin_key_hex (i * 2) 2)))
  |> Bytes.to_string

let twin_ctx ~preimage =
  let ctx =
    F.to_script_context_data ~signatories:[ twin_key ] ~output_addrs:[]
      ~validity_lower:0
      (F.c01_accept_fixture ())
  in
  match ctx with
  | U.Constr (tag, fields) ->
      U.Constr
        (tag, List.mapi (fun i f -> if i = 1 then U.B (Bytes.of_string preimage) else f) fields)
  | _ -> failwith "script context shape"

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

(* The twin runs through the reference evaluator exactly as the GEN-6
   suite does: the enrolled route's residual envelope is the pinned
   evaluation path there, as the pluc binary is here. *)
let test_twin_accept _ =
  let arts = compile_older ~label:"twin" twin_source in
  assert_bool "older twin sha256 accept"
    (E.is_unit_success (E.evaluate_validator_with_data arts (twin_ctx ~preimage)))

let test_twin_reject _ =
  (* N9: the twin's documented kind is its named script error; on the
     reference evaluator that is the error term. *)
  let arts = compile_older ~label:"twin" twin_source in
  match E.evaluate_validator_with_data arts (twin_ctx ~preimage:"wrong-guess") with
  | E.Failure "error term" -> ()
  | outcome ->
      assert_failure
        (Printf.sprintf "older twin sha256 wrong preimage: want named script error, got %s"
           (E.string_of_outcome outcome))

(** {1 Check-time and lower-time refusals} *)

let header =
  {|:- module(sha256_cells, [go/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(go/1).
|}

let refusal_code ~label source =
  match LL.compile_with ~filename:"<locked-sha256>" source with
  | Ok _ -> assert_failure (label ^ ": expected a refusal, compiled instead")
  | Error error -> error.LL.code

let test_unbound_preimage_refused _ =
  let source =
    header
    ^ {|go(script_context(_, _, spending_script(_, just(D)))) :-
    datum_field_bytes(D, 0, Lock),
    sha256_eq(Pre, Lock).
|}
  in
  assert_equal ~msg:"unbound preimage" "CLOG-E3009" (refusal_code ~label:"unbound" source)

let test_integer_preimage_refused _ =
  let source =
    header
    ^ {|go(script_context(_, _, spending_script(_, just(D)))) :-
    datum_field_bytes(D, 0, Lock),
    sha256_eq(7, Lock).
|}
  in
  assert_equal ~msg:"integer preimage" "CLOG-E3010" (refusal_code ~label:"int" source)

let test_atom_preimage_refused_on_lowering _ =
  let source =
    header
    ^ {|go(script_context(_, _, spending_script(_, just(D)))) :-
    datum_field_bytes(D, 0, Lock),
    sha256_eq(foo, Lock).
|}
  in
  assert_equal ~msg:"atom preimage" "CLOG-E3103" (refusal_code ~label:"atom" source)

let test_wrong_arity_refused _ =
  let source =
    header
    ^ {|go(script_context(_, _, spending_script(_, just(D)))) :-
    datum_field_bytes(D, 0, Lock),
    sha256_eq(Lock).
|}
  in
  assert_equal ~msg:"wrong arity" "CLOG-E3017" (refusal_code ~label:"arity" source)

let suite =
  "locked-sha256"
  >::: [
         "locked accept default" >:: test_locked_accept_default;
         "locked accept O1" >:: test_locked_accept_o1;
         "locked wrong preimage rejects default" >:: test_locked_reject_default;
         "locked wrong preimage rejects O1" >:: test_locked_reject_o1;
         "locked UPLC embeds sha2_256" >:: test_locked_embeds_builtin;
         "older twin accept" >:: test_twin_accept;
         "older twin wrong preimage rejects" >:: test_twin_reject;
         "unbound preimage refused E3009" >:: test_unbound_preimage_refused;
         "integer preimage refused E3010" >:: test_integer_preimage_refused;
         "atom preimage refused E3103" >:: test_atom_preimage_refused_on_lowering;
         "wrong arity refused E3017" >:: test_wrong_arity_refused;
       ]

let () = run_test_tt_main suite
