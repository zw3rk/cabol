(** G8 (lane 91): mint-exactly-one on the locked route.

    The locked schema gains `mints_exactly_one/2` (library builtin
    `mints_exactly_one`, controller ruling option B): the mint Value
    unwraps bare and the walk checks the policy's own entry holds
    exactly one token name with quantity exactly one — the same
    property the older route's `minting_exactly_one_token` core
    enforces. Other policies' entries are skipped; a missing own entry
    fails; a second own entry, a second token name, or a quantity other
    than one is the mode's ordinary failure (fail-closed). There is
    no nullary clause (import resolution is by name, so it would be
    shadowed by the primitive): the policy rides the minting head or
    `mint_policy_id/1`, the mint rides `tx_info_mint/2`.

    Cells: locked accept/reject/fault at default and -O1 through the
    pinned pluc binary (single-name qty-one with decoy policies,
    alternate token name, missing, wrong policy, second token name,
    zero/two/negative quantity, malformed mint); a direct
    `mints_exactly_one/2` call; a twin on the enrolled FC04 port
    (older residual route, minting) with identical verdicts;
    check-time refusals (E3009 unbound / E3010 mistyped / E3017 arity;
    E3014 bad hex and atoms at check time, r28). *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module F = Cabol_kernel.Sc_fixture
module E = Cabol_backend.Eval_reference
module Pluc = Cabol_backend.Pluc_process
module LL = Cabol_cardalog.Locked_lower
module Compile = Cabol_backend.Compile
module Arts = Cabol_backend.Backend_artifacts

(* The FC04 one-shot policy id (28 bytes, same as the G4 twin so the
   older-route twin below reads the same own policy). *)
let current_policy =
  let hex = "717796d2566de37baac32a5fe85fe32c04219fe990675b1438c76" in
  let n = String.length hex in
  Bytes.init (n / 2) (fun i ->
      Char.chr (int_of_string ("0x" ^ String.sub hex (i * 2) 2)))
  |> Bytes.to_string

let other_policy = String.make 28 (Char.chr 0x33)

(* The FC04 authority outref (32 bytes of 0x11 at index 0), for the
   older-route twin, which checks both residual legs. *)
let authority_txid = String.make 32 (Char.chr 0x11)

let mint_ctx entries =
  F.to_script_context_data
    ~mint:(F.data_mint_value entries)
    (F.Minting
       {
         currency_symbol = current_policy;
         redeemer_int = 0;
         lovelace_have = 0;
         lovelace_need = 0;
       })

let good_entries = [ (current_policy, [ ("bb", 1) ]) ]
let decoy_entries = [ (other_policy, [ ("zz", 9) ]); (current_policy, [ ("bb", 1) ]) ]
let alternate_entries = [ (current_policy, [ ("cc", 1) ]) ]
let missing_entries = []
let wrong_policy_entries = [ (other_policy, [ ("bb", 1) ]) ]
let extra_name_entries = [ (current_policy, [ ("bb", 1); ("cc", 0) ]) ]
let zero_entries = [ (current_policy, [ ("bb", 0) ]) ]
let two_entries = [ (current_policy, [ ("bb", 2) ]) ]
let negative_entries = [ (current_policy, [ ("bb", -1) ]) ]

(* A malformed mint field: TxInfo field 4 is a Data list, not a Map, so
   the walk's unMapData raises a builtin fault, fail-closed. *)
let malformed_ctx =
  match mint_ctx good_entries with
  | U.Constr (ctag, [ U.Constr (ttag, f0 :: f1 :: f2 :: f3 :: _ :: rest); redeemer; info ]) ->
      U.Constr
        (ctag, [ U.Constr (ttag, [ f0; f1; f2; f3; U.DataList [] ] @ rest); redeemer; info ])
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
    Pluc.with_temp_files ~prefix:"clog_mint_once_" (fun input _output ->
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

(* A malformed-mint fault: the walk's unMapData raises a builtin fault
   (fail-closed), never a script error term. *)
let assert_fault ~label program data =
  let result = pluc_run ~label program data in
  let output = pluc_blob result in
  assert_bool
    (Printf.sprintf "%s: expected an evaluator fault, output %s" label
       (String.escaped output))
    (result.Pluc.status <> Pluc.Exited 0
    && not (contains_sub ~sub:"(con unit ())" output)
    && not (contains_sub ~sub:"Encountered error term" output))

(* There is no nullary clause: import resolution is by name, so a
   `mints_exactly_one/0` clause would be shadowed by the primitive
   (E3017). The policy rides the minting head here and
   `mint_policy_id/1` in the direct probe. *)
let locked_source =
  {|:- module(mint_once_probe, [go/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(go/1).

go(script_context(Tx, _, minting_script(Policy))) :-
    tx_info_mint(Tx, Mint),
    mints_exactly_one(Policy, Mint).
|}

let locked_direct_source =
  {|:- module(mint_once_direct_probe, [go/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(go/1).

go(script_context(Tx, _, minting_script(_))) :-
    mint_policy_id(Policy),
    tx_info_mint(Tx, Mint),
    mints_exactly_one(Policy, Mint).
|}

let compile_locked ?(level = None) ~label source =
  match LL.compile_with ?requested_optimization:level ~filename:"<locked-mint-once>" source with
  | Error error ->
      assert_failure
        (Printf.sprintf "%s: locked compile refused %s: %s" label error.LL.code
           error.LL.message)
  | Ok lowered -> (
      match lowered.LL.outcome.Compile.artifacts with
      | Some arts -> arts.Arts.uplc_text
      | None -> assert_failure (label ^ ": locked lowering produced no artifacts"))

(** {1 Locked accept/reject/fault cells} *)

let test_locked_accept_default _ =
  assert_accept ~label:"locked mint-once accept default"
    (compile_locked ~label:"default" locked_source)
    (mint_ctx decoy_entries)

let test_locked_accept_o1 _ =
  assert_accept ~label:"locked mint-once accept O1"
    (compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
       locked_source)
    (mint_ctx decoy_entries)

let test_locked_direct_accept_default _ =
  assert_accept ~label:"locked direct mint-once accept default"
    (compile_locked ~label:"default" locked_direct_source)
    (mint_ctx good_entries)

let test_locked_direct_accept_o1 _ =
  assert_accept ~label:"locked direct mint-once accept O1"
    (compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
       locked_direct_source)
    (mint_ctx good_entries)

let test_locked_alternate_default _ =
  assert_accept ~label:"locked alternate token name accepts default"
    (compile_locked ~label:"default" locked_source)
    (mint_ctx alternate_entries)

let test_locked_alternate_o1 _ =
  assert_accept ~label:"locked alternate token name accepts O1"
    (compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
       locked_source)
    (mint_ctx alternate_entries)

let test_locked_missing_default _ =
  assert_reject ~label:"locked missing own entry rejects default"
    (compile_locked ~label:"default" locked_source)
    (mint_ctx missing_entries)

let test_locked_missing_o1 _ =
  assert_reject ~label:"locked missing own entry rejects O1"
    (compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
       locked_source)
    (mint_ctx missing_entries)

let test_locked_wrong_policy_default _ =
  assert_reject ~label:"locked wrong-policy-only rejects default"
    (compile_locked ~label:"default" locked_source)
    (mint_ctx wrong_policy_entries)

let test_locked_wrong_policy_o1 _ =
  assert_reject ~label:"locked wrong-policy-only rejects O1"
    (compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
       locked_source)
    (mint_ctx wrong_policy_entries)

let test_locked_extra_name_default _ =
  assert_reject ~label:"locked second token name rejects default"
    (compile_locked ~label:"default" locked_source)
    (mint_ctx extra_name_entries)

let test_locked_extra_name_o1 _ =
  assert_reject ~label:"locked second token name rejects O1"
    (compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
       locked_source)
    (mint_ctx extra_name_entries)

let test_locked_zero_default _ =
  assert_reject ~label:"locked zero quantity rejects default"
    (compile_locked ~label:"default" locked_source)
    (mint_ctx zero_entries)

let test_locked_zero_o1 _ =
  assert_reject ~label:"locked zero quantity rejects O1"
    (compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
       locked_source)
    (mint_ctx zero_entries)

let test_locked_two_default _ =
  assert_reject ~label:"locked quantity two rejects default"
    (compile_locked ~label:"default" locked_source)
    (mint_ctx two_entries)

let test_locked_two_o1 _ =
  assert_reject ~label:"locked quantity two rejects O1"
    (compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
       locked_source)
    (mint_ctx two_entries)

let test_locked_negative_default _ =
  assert_reject ~label:"locked negative quantity rejects default"
    (compile_locked ~label:"default" locked_source)
    (mint_ctx negative_entries)

let test_locked_negative_o1 _ =
  assert_reject ~label:"locked negative quantity rejects O1"
    (compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
       locked_source)
    (mint_ctx negative_entries)

let test_locked_malformed_default _ =
  assert_fault ~label:"locked malformed mint faults default"
    (compile_locked ~label:"default" locked_source)
    malformed_ctx

let test_locked_malformed_o1 _ =
  assert_fault ~label:"locked malformed mint faults O1"
    (compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
       locked_source)
    malformed_ctx

(** {1 Older-route twin (enrolled FC04 port, residual minting legs)} *)

(* The shipped port.clog is a locked module since the FAM-1 Item-4
   rewrite; the twin cells run on this byte-identical pre-rewrite
   program (md5 28e769332b3906d3ef70ea1b34fb1d4c, verified against the
   HEAD blob) on the older public route until parity. *)
let legacy_fc04_port =
  "% FC04 one-shot mint \xe2\x80\x94 residual minting legs.\n"
  ^ "% Exact 64-hex authority TxId (32 bytes of 0x11) at index 0; no teaching label.\n"
  ^ "authority_spent(\"1111111111111111111111111111111111111111111111111111111111111111\", 0).\n"
  ^ "mints_exactly_one.\n"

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

let twin_ctx ~entries =
  F.to_script_context_data
    ~mint:(F.data_mint_value entries)
    ~input_refs:[ (authority_txid, 0) ]
    (F.Minting
       {
         currency_symbol = current_policy;
         redeemer_int = 0;
         lovelace_have = 0;
         lovelace_need = 0;
       })

let test_twin_accept _ =
  let arts = compile_older ~label:"twin" legacy_fc04_port in
  assert_bool "older twin one-shot accept"
    (E.is_unit_success
       (E.evaluate_validator_with_data arts (twin_ctx ~entries:decoy_entries)))

let test_twin_alternate_accept _ =
  let arts = compile_older ~label:"twin" legacy_fc04_port in
  assert_bool "older twin alternate token name accepts"
    (E.is_unit_success
       (E.evaluate_validator_with_data arts (twin_ctx ~entries:alternate_entries)))

let test_twin_missing _ =
  let arts = compile_older ~label:"twin" legacy_fc04_port in
  assert_bool "older twin missing mint rejects"
    (E.is_failure
       (E.evaluate_validator_with_data arts (twin_ctx ~entries:missing_entries)))

let test_twin_zero _ =
  let arts = compile_older ~label:"twin" legacy_fc04_port in
  assert_bool "older twin zero quantity rejects"
    (E.is_failure
       (E.evaluate_validator_with_data arts (twin_ctx ~entries:zero_entries)))

let test_twin_extra_name _ =
  let arts = compile_older ~label:"twin" legacy_fc04_port in
  assert_bool "older twin second token name rejects"
    (E.is_failure
       (E.evaluate_validator_with_data arts (twin_ctx ~entries:extra_name_entries)))

let test_twin_wrong_policy _ =
  let arts = compile_older ~label:"twin" legacy_fc04_port in
  assert_bool "older twin wrong policy rejects"
    (E.is_failure
       (E.evaluate_validator_with_data arts (twin_ctx ~entries:wrong_policy_entries)))

let test_twin_negative _ =
  let arts = compile_older ~label:"twin" legacy_fc04_port in
  assert_bool "older twin negative quantity rejects"
    (E.is_failure
       (E.evaluate_validator_with_data arts (twin_ctx ~entries:negative_entries)))

(** {1 Check-time and lower-time refusals} *)

let header =
  {|:- module(mint_once_cells, [go/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(go/1).
|}

let refusal_code ~label source =
  match LL.compile_with ~filename:"<locked-mint-once>" source with
  | Ok _ -> assert_failure (label ^ ": expected a refusal, compiled instead")
  | Error error -> error.LL.code

let test_unbound_policy_refused _ =
  let source =
    header
    ^ {|go(script_context(_Tx, _, minting_script(_))) :-
    tx_info_mint(_Tx, Mint),
    mints_exactly_one(Policy, Mint).
|}
  in
  assert_equal ~msg:"unbound policy" "CLOG-E3009" (refusal_code ~label:"unbound" source)

let test_unbound_mint_refused _ =
  let source =
    header
    ^ {|go(script_context(_Tx, _, minting_script(Policy))) :-
    mints_exactly_one(Policy, Mint).
|}
  in
  assert_equal ~msg:"unbound mint" "CLOG-E3009" (refusal_code ~label:"unbound" source)

let test_integer_policy_refused _ =
  let source =
    header
    ^ {|go(script_context(Tx, _, minting_script(_))) :-
    tx_info_mint(Tx, Mint),
    mints_exactly_one(7, Mint).
|}
  in
  assert_equal ~msg:"integer policy" "CLOG-E3010" (refusal_code ~label:"int" source)

let test_short_policy_refused _ =
  let source =
    header
    ^ Printf.sprintf
        {|go(script_context(Tx, _, minting_script(_))) :-
    tx_info_mint(Tx, Mint),
    mints_exactly_one("%s", Mint).
|}
        (String.make 55 '1')
  in
  assert_equal ~msg:"short policy" "CLOG-E3014" (refusal_code ~label:"short" source)

let test_nonhex_policy_refused _ =
  let source =
    header
    ^ Printf.sprintf
        {|go(script_context(Tx, _, minting_script(_))) :-
    tx_info_mint(Tx, Mint),
    mints_exactly_one("%s", Mint).
|}
        (String.make 56 'g')
  in
  assert_equal ~msg:"non-hex policy" "CLOG-E3014" (refusal_code ~label:"nonhex" source)

let test_integer_mint_refused _ =
  let source =
    header
    ^ {|go(script_context(Tx, _, minting_script(Policy))) :-
    mints_exactly_one(Policy, 7).
|}
  in
  assert_equal ~msg:"integer mint" "CLOG-E3010" (refusal_code ~label:"int" source)

let test_atom_policy_refused_at_check _ =
  (* R28: an atom at a currency-symbol position refuses at check time
     (CLOG-E3014): atoms denote no ledger bytes, and the lowerer cannot
     render them. *)
  let source =
    header
    ^ {|go(script_context(Tx, _, minting_script(_))) :-
    tx_info_mint(Tx, Mint),
    mints_exactly_one(auth_policy, Mint).
|}
  in
  assert_equal ~msg:"atom policy" "CLOG-E3014"
    (refusal_code ~label:"atom" source)

let test_wrong_arity_refused _ =
  (* There is no nullary clause: a `mints_exactly_one()` goal resolves
     by name to the imported `/2` primitive and refuses (E3017). *)
  let source =
    header
    ^ {|go(script_context(_Tx, _, minting_script(_))) :-
    mints_exactly_one().
|}
  in
  assert_equal ~msg:"wrong arity" "CLOG-E3017" (refusal_code ~label:"arity" source)

(** {1 Ledger-context-off prefix projection (lane 91 r5)} *)

(* With ledger-context off, a constructor pattern that reads only an
   early field of a wide ledger record must not walk the full width:
   trailing ignored fields bind nothing, so the skip-arity walk stops
   at the last field the pattern reads (here TxInfo field 4, mint, of
   16). Verdicts match the older residual route's mint-only
   specialization: the leg alone accepts a one-shot mint and rejects
   zero/two quantities. *)
let prefix_probe_source =
  {|:- module(mint_prefix_probe, [go/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(go/1).
:- unchecked(ledger_context).

go(script_context(Tx, _, minting_script(Policy))) :-
    tx_info_mint(Tx, Mint),
    mints_exactly_one(Policy, Mint).
|}

let flat_bytes ~label program =
  assert_bool (label ^ ": pluc is required")
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  match
    Pluc.with_temp_files ~prefix:"clog_prefix_probe_" (fun input _output ->
        match Pluc.try_write_text input program with
        | Error message -> Error message
        | Ok () -> (
            match
              Pluc.run_contained ~program:"pluc"
                ~argv:[| "pluc"; "--echo"; "--output-format"; "flat"; input |]
                ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
                ~stdin:Pluc.Dev_null_stdin ~wall_seconds:30.0
                ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
                ~output_bytes:Pluc.max_output_bytes
            with
            | Error failure -> Error (Pluc.contained_failure_message failure)
            | Ok result -> (
                match result.Pluc.status with
                | Pluc.Exited 0 when Bytes.length result.stdout > 0 ->
                    Ok result.stdout
                | Pluc.Exited code ->
                    Error (Printf.sprintf "pluc flat encoding exited %d" code)
                | Pluc.Signaled signal ->
                    Error (Printf.sprintf "pluc flat encoding signal %d" signal))))
  with
  | Error message -> assert_failure (label ^ ": " ^ message)
  | Ok flat -> flat

let witness_bytes ~label program =
  let flat = flat_bytes ~label program in
  String.length (Cabol_common.Cip57.double_cbor_wrap_hex flat) / 2

let test_prefix_probe_verdicts _ =
  let program = compile_locked ~label:"prefix probe" prefix_probe_source in
  assert_accept ~label:"prefix probe one-shot accepts"
    program (mint_ctx decoy_entries);
  assert_accept ~label:"prefix probe one-shot accepts, no decoys"
    program (mint_ctx good_entries);
  assert_reject ~label:"prefix probe zero quantity rejects"
    program (mint_ctx zero_entries);
  assert_reject ~label:"prefix probe quantity two rejects"
    program (mint_ctx two_entries)

let test_prefix_probe_bytes _ =
  let program = compile_locked ~label:"prefix probe" prefix_probe_source in
  let bytes = witness_bytes ~label:"prefix probe" program in
  (* Pre-fix the walk covered all 16 TxInfo fields (407 witness
     bytes); the prefix walk stops at the mint field (308). The bound
     keeps headroom for unrelated lowering shifts while failing on a
     full-width regression. *)
  assert_bool
    (Printf.sprintf "prefix walk must skip trailing tx_info fields: %d bytes" bytes)
    (bytes <= 340)

let suite =
  "locked-mint-once"
  >::: [
         "locked accept default" >:: test_locked_accept_default;
         "locked accept O1" >:: test_locked_accept_o1;
         "locked direct accept default" >:: test_locked_direct_accept_default;
         "locked direct accept O1" >:: test_locked_direct_accept_o1;
         "locked alternate token name accepts default" >:: test_locked_alternate_default;
         "locked alternate token name accepts O1" >:: test_locked_alternate_o1;
         "locked missing own entry rejects default" >:: test_locked_missing_default;
         "locked missing own entry rejects O1" >:: test_locked_missing_o1;
         "locked wrong-policy-only rejects default" >:: test_locked_wrong_policy_default;
         "locked wrong-policy-only rejects O1" >:: test_locked_wrong_policy_o1;
         "locked second token name rejects default" >:: test_locked_extra_name_default;
         "locked second token name rejects O1" >:: test_locked_extra_name_o1;
         "locked zero quantity rejects default" >:: test_locked_zero_default;
         "locked zero quantity rejects O1" >:: test_locked_zero_o1;
         "locked quantity two rejects default" >:: test_locked_two_default;
         "locked quantity two rejects O1" >:: test_locked_two_o1;
         "locked negative quantity rejects default" >:: test_locked_negative_default;
         "locked negative quantity rejects O1" >:: test_locked_negative_o1;
         "locked malformed mint faults default" >:: test_locked_malformed_default;
         "locked malformed mint faults O1" >:: test_locked_malformed_o1;
         "older twin one-shot accept" >:: test_twin_accept;
         "older twin alternate token name accepts" >:: test_twin_alternate_accept;
         "older twin missing mint rejects" >:: test_twin_missing;
         "older twin zero quantity rejects" >:: test_twin_zero;
         "older twin second token name rejects" >:: test_twin_extra_name;
         "older twin wrong policy rejects" >:: test_twin_wrong_policy;
         "older twin negative quantity rejects" >:: test_twin_negative;
         "unbound policy refused E3009" >:: test_unbound_policy_refused;
         "unbound mint refused E3009" >:: test_unbound_mint_refused;
         "integer policy refused E3010" >:: test_integer_policy_refused;
         "short policy refused E3014" >:: test_short_policy_refused;
         "non-hex policy refused E3014" >:: test_nonhex_policy_refused;
         "integer mint refused E3010" >:: test_integer_mint_refused;
         "atom policy refused E3014" >:: test_atom_policy_refused_at_check;
         "wrong arity refused E3017" >:: test_wrong_arity_refused;
         "prefix probe verdicts" >:: test_prefix_probe_verdicts;
         "prefix probe bytes" >:: test_prefix_probe_bytes;
       ]

let () = run_test_tt_main suite
