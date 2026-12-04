(** G4 (lane 91): input outref equality on the locked route.

    The locked schema gains `input_authority_spent/3` (library builtin
    `input_authority_spent`, controller ruling option B): the inputs list
    unwraps bare and every TxInInfo projects its TxOutRef (field 0), then
    the TxId bytes (field 0) and the index (field 1); each match counts
    one and the goal succeeds iff the count is exactly one — the same
    exactly-once property the older route's
    `minting_authority_input_spent` core enforces (a second occurrence
    rejects; a mismatch or an absent authority fails the goal
    fail-closed). The `authority_spent/2` clause mirrors the older
    `authority_spent("64-hex", idx)` spelling over the transaction
    context, and the 64-hex literal rule (G3, r28 CLOG-E3014) carries the txid bytes.

    Cells: locked accept/reject at default and -O1 through the pinned
    pluc binary (authority present among decoys, absent, wrong txid,
    wrong index, double spend, malformed input); a direct
    `input_authority_spent/3` call; a twin on the enrolled FC04 port
    (older residual route, minting) with identical verdicts; check-time
    refusals (E3009 unbound, E3010 mistyped, E3017 arity; E3014 bad hex
    and atoms at check time, r28). Every locked
    reject carries its kind pin (N9: count misses fire the script error
    term, the malformed walk faults). *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module F = Cabol_kernel.Sc_fixture
module E = Cabol_backend.Eval_reference
module Pluc = Cabol_backend.Pluc_process
module LL = Cabol_cardalog.Locked_lower
module Compile = Cabol_backend.Compile
module Arts = Cabol_backend.Backend_artifacts

let bytes text = U.B (Bytes.of_string text)

(* 32 bytes of 0x11: the FC04 authority TxId ("1111..." 64-hex). *)
let authority_txid = String.make 32 (Char.chr 0x11)
let other_txid = String.make 32 (Char.chr 0x22)
let authority_txid_hex = String.make 64 '1'

let spending_fixture =
  F.Spending
    {
      tx_id = "tx";
      out_index = 0;
      redeemer_int = 0;
      deadline_posix_ms = 0;
      lovelace_have = 0;
      lovelace_need = 0;
      datum_beneficiary = "cust";
    }

let ctx_with_inputs refs =
  F.to_script_context_data ~input_refs:refs spending_fixture

let accept_ctx = ctx_with_inputs [ (authority_txid, 0); (other_txid, 5) ]
let missing_ctx = ctx_with_inputs []
let wrong_txid_ctx = ctx_with_inputs [ (other_txid, 0) ]
let wrong_index_ctx = ctx_with_inputs [ (authority_txid, 1) ]
let double_ctx = ctx_with_inputs [ (authority_txid, 0); (authority_txid, 0) ]

(* A malformed inputs list: one entry is raw bytes, not a TxInInfo Constr.
   The walk's unConstrData faults, fail-closed. *)
let malformed_ctx =
  match ctx_with_inputs [ (authority_txid, 0) ] with
  | U.Constr (ctag, [ U.Constr (ttag, _ :: trest); redeemer; info ]) ->
      U.Constr
        (ctag, [ U.Constr (ttag, U.DataList [ bytes "junk" ] :: trest); redeemer; info ])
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
    Pluc.with_temp_files ~prefix:"clog_authority_" (fun input _output ->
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

(* N9 (lane 91 r7): a count≠1 miss fires the script error term
   (fail-closed; probed: missing/wrong/double all evaluate the error
   term, exit 6). A builtin fault never carries the error term. *)
let assert_check ~label program data =
  let result = pluc_run ~label program data in
  let output = pluc_blob result in
  assert_bool
    (Printf.sprintf "%s: expected the script error term, output %s" label
       (String.escaped output))
    (result.Pluc.status <> Pluc.Exited 0
    && contains_sub ~sub:"Encountered error term" output
    && not (contains_sub ~sub:"Type mismatch:" output))

(* A malformed-input fault: the walk's unConstrData raises a builtin
   fault (fail-closed), never a script error term. The fault marker is
   positive: pluc names the failing builtin (`Type mismatch:`) or the
   evaluation failure (`Evaluation error:`) without the error term. *)
let assert_fault ~label program data =
  let result = pluc_run ~label program data in
  let output = pluc_blob result in
  assert_bool
    (Printf.sprintf "%s: expected an evaluator fault, output %s" label
       (String.escaped output))
    (result.Pluc.status <> Pluc.Exited 0
    && not (contains_sub ~sub:"(con unit ())" output)
    && not (contains_sub ~sub:"Encountered error term" output)
    && (contains_sub ~sub:"Type mismatch:" output
       || contains_sub ~sub:"Evaluation error:" output))

let locked_source =
  Printf.sprintf
    {|:- module(authority_probe, [go/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(go/1).

go(script_context(Tx, _, spending_script(_, _))) :-
    tx_info_inputs(Tx, Ins),
    authority_spent("%s", 0).
|}
    authority_txid_hex

let locked_direct_source =
  Printf.sprintf
    {|:- module(authority_direct_probe, [go/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(go/1).

go(script_context(Tx, _, spending_script(_, _))) :-
    tx_info_inputs(Tx, Ins),
    input_authority_spent(Ins, "%s", 0).
|}
    authority_txid_hex

let compile_locked ?(level = None) ~label source =
  match LL.compile_with ?requested_optimization:level ~filename:"<locked-authority>" source with
  | Error error ->
      assert_failure
        (Printf.sprintf "%s: locked compile refused %s: %s" label error.LL.code
           error.LL.message)
  | Ok lowered -> (
      match lowered.LL.outcome.Compile.artifacts with
      | Some arts -> arts.Arts.uplc_text
      | None -> assert_failure (label ^ ": locked lowering produced no artifacts"))

let test_locked_accept_default _ =
  assert_accept ~label:"locked authority accept default"
    (compile_locked ~label:"default" locked_source)
    accept_ctx

let test_locked_accept_o1 _ =
  assert_accept ~label:"locked authority accept O1"
    (compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
       locked_source)
    accept_ctx

let test_locked_direct_accept_default _ =
  assert_accept ~label:"locked direct authority accept default"
    (compile_locked ~label:"default" locked_direct_source)
    (ctx_with_inputs [ (authority_txid, 0) ])

let test_locked_direct_accept_o1 _ =
  assert_accept ~label:"locked direct authority accept O1"
    (compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
       locked_direct_source)
    (ctx_with_inputs [ (authority_txid, 0) ])

let test_locked_missing_default _ =
  assert_check ~label:"locked missing authority rejects default"
    (compile_locked ~label:"default" locked_source)
    missing_ctx

let test_locked_missing_o1 _ =
  assert_check ~label:"locked missing authority rejects O1"
    (compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
       locked_source)
    missing_ctx

let test_locked_wrong_txid_default _ =
  assert_check ~label:"locked wrong txid rejects default"
    (compile_locked ~label:"default" locked_source)
    wrong_txid_ctx

let test_locked_wrong_txid_o1 _ =
  assert_check ~label:"locked wrong txid rejects O1"
    (compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
       locked_source)
    wrong_txid_ctx

let test_locked_wrong_index_default _ =
  assert_check ~label:"locked wrong index rejects default"
    (compile_locked ~label:"default" locked_source)
    wrong_index_ctx

let test_locked_wrong_index_o1 _ =
  assert_check ~label:"locked wrong index rejects O1"
    (compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
       locked_source)
    wrong_index_ctx

let test_locked_double_default _ =
  assert_check ~label:"locked double spend rejects default"
    (compile_locked ~label:"default" locked_source)
    double_ctx

let test_locked_double_o1 _ =
  assert_check ~label:"locked double spend rejects O1"
    (compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
       locked_source)
    double_ctx

let test_locked_malformed_default _ =
  assert_fault ~label:"locked malformed input faults default"
    (compile_locked ~label:"default" locked_source)
    malformed_ctx

let test_locked_malformed_o1 _ =
  assert_fault ~label:"locked malformed input faults O1"
    (compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
       locked_source)
    malformed_ctx

let test_locked_embeds_authority _ =
  let uplc = compile_locked ~label:"default" locked_source in
  assert_bool "default UPLC embeds the authority TxId"
    (contains_sub ~sub:("#" ^ authority_txid_hex) uplc);
  let uplc_o1 =
    compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
      locked_source
  in
  assert_bool "O1 UPLC embeds the authority TxId"
    (contains_sub ~sub:("#" ^ authority_txid_hex) uplc_o1)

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

let current_policy =
  let hex = "717796d2566de37baac32a5fe85fe32c04219fe990675b1438c76" in
  let n = String.length hex in
  Bytes.init (n / 2) (fun i ->
      Char.chr (int_of_string ("0x" ^ String.sub hex (i * 2) 2)))
  |> Bytes.to_string

let twin_ctx ~entries ~input_refs =
  F.to_script_context_data
    ~mint:(F.data_mint_value entries)
    ~input_refs
    (F.Minting
       {
         currency_symbol = current_policy;
         redeemer_int = 0;
         lovelace_have = 0;
         lovelace_need = 0;
       })

let good_entries = [ (current_policy, [ ("bb", 1) ]) ]
let twin_authority = [ (authority_txid, 0) ]

let test_twin_accept _ =
  let arts = compile_older ~label:"twin" legacy_fc04_port in
  assert_bool "older twin one-shot accept"
    (E.is_unit_success
       (E.evaluate_validator_with_data arts
          (twin_ctx ~entries:good_entries ~input_refs:twin_authority)))

let test_twin_missing _ =
  let arts = compile_older ~label:"twin" legacy_fc04_port in
  assert_bool "older twin missing authority rejects"
    (E.is_failure
       (E.evaluate_validator_with_data arts
          (twin_ctx ~entries:good_entries ~input_refs:[])))

let test_twin_wrong_txid _ =
  let arts = compile_older ~label:"twin" legacy_fc04_port in
  assert_bool "older twin wrong txid rejects"
    (E.is_failure
       (E.evaluate_validator_with_data arts
          (twin_ctx ~entries:good_entries ~input_refs:[ (other_txid, 0) ])))

let test_twin_wrong_index _ =
  let arts = compile_older ~label:"twin" legacy_fc04_port in
  assert_bool "older twin wrong index rejects"
    (E.is_failure
       (E.evaluate_validator_with_data arts
          (twin_ctx ~entries:good_entries ~input_refs:[ (authority_txid, 1) ])))

let test_twin_double _ =
  let arts = compile_older ~label:"twin" legacy_fc04_port in
  assert_bool "older twin double spend rejects"
    (E.is_failure
       (E.evaluate_validator_with_data arts
          (twin_ctx ~entries:good_entries
             ~input_refs:[ (authority_txid, 0); (authority_txid, 0) ])))

(** {1 Check-time and lower-time refusals} *)

let header =
  {|:- module(authority_cells, [go/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(go/1).
|}

let refusal_code ~label source =
  match LL.compile_with ~filename:"<locked-authority>" source with
  | Ok _ -> assert_failure (label ^ ": expected a refusal, compiled instead")
  | Error error -> error.LL.code

let test_unbound_txid_refused _ =
  let source =
    header
    ^ {|go(script_context(Tx, _, spending_script(_, _))) :-
    tx_info_inputs(Tx, Ins),
    input_authority_spent(Ins, TxId, 0).
|}
  in
  assert_equal ~msg:"unbound txid" "CLOG-E3009" (refusal_code ~label:"unbound" source)

let test_integer_txid_refused _ =
  let source =
    header
    ^ {|go(script_context(Tx, _, spending_script(_, _))) :-
    tx_info_inputs(Tx, Ins),
    input_authority_spent(Ins, 7, 0).
|}
  in
  assert_equal ~msg:"integer txid" "CLOG-E3010" (refusal_code ~label:"int" source)

let test_atom_txid_refused_at_check _ =
  (* R28: an atom at a txid position refuses at check time (CLOG-E3014):
     atoms denote no ledger bytes, and the lowerer cannot render them. *)
  let source =
    header
    ^ {|go(script_context(Tx, _, spending_script(_, _))) :-
    tx_info_inputs(Tx, Ins),
    input_authority_spent(Ins, auth_tx, 0).
|}
  in
  assert_equal ~msg:"atom txid" "CLOG-E3014"
    (refusal_code ~label:"atom" source)

let test_short_txid_refused _ =
  let source =
    header
    ^ Printf.sprintf
        {|go(script_context(Tx, _, spending_script(_, _))) :-
    tx_info_inputs(Tx, Ins),
    input_authority_spent(Ins, "%s", 0).
|}
        (String.make 63 '1')
  in
  assert_equal ~msg:"short txid" "CLOG-E3014" (refusal_code ~label:"short" source)

let test_nonhex_txid_refused _ =
  let source =
    header
    ^ Printf.sprintf
        {|go(script_context(Tx, _, spending_script(_, _))) :-
    tx_info_inputs(Tx, Ins),
    input_authority_spent(Ins, "%s", 0).
|}
        (String.make 64 'g')
  in
  assert_equal ~msg:"non-hex txid" "CLOG-E3014"
    (refusal_code ~label:"nonhex" source)

let test_wrong_arity_refused _ =
  let source =
    header
    ^ Printf.sprintf
        {|go(script_context(Tx, _, spending_script(_, _))) :-
    tx_info_inputs(Tx, Ins),
    input_authority_spent(Ins, "%s").
|}
        authority_txid_hex
  in
  assert_equal ~msg:"wrong arity" "CLOG-E3017" (refusal_code ~label:"arity" source)

let suite =
  "locked-authority"
  >::: [
         "locked accept default" >:: test_locked_accept_default;
         "locked accept O1" >:: test_locked_accept_o1;
         "locked direct accept default" >:: test_locked_direct_accept_default;
         "locked direct accept O1" >:: test_locked_direct_accept_o1;
         "locked missing authority rejects default" >:: test_locked_missing_default;
         "locked missing authority rejects O1" >:: test_locked_missing_o1;
         "locked wrong txid rejects default" >:: test_locked_wrong_txid_default;
         "locked wrong txid rejects O1" >:: test_locked_wrong_txid_o1;
         "locked wrong index rejects default" >:: test_locked_wrong_index_default;
         "locked wrong index rejects O1" >:: test_locked_wrong_index_o1;
         "locked double spend rejects default" >:: test_locked_double_default;
         "locked double spend rejects O1" >:: test_locked_double_o1;
         "locked malformed input faults default" >:: test_locked_malformed_default;
         "locked malformed input faults O1" >:: test_locked_malformed_o1;
         "locked UPLC embeds authority TxId" >:: test_locked_embeds_authority;
         "older twin one-shot accept" >:: test_twin_accept;
         "older twin missing authority rejects" >:: test_twin_missing;
         "older twin wrong txid rejects" >:: test_twin_wrong_txid;
         "older twin wrong index rejects" >:: test_twin_wrong_index;
         "older twin double spend rejects" >:: test_twin_double;
         "unbound txid refused E3009" >:: test_unbound_txid_refused;
         "integer txid refused E3010" >:: test_integer_txid_refused;
         "atom txid refused E3014" >:: test_atom_txid_refused_at_check;
         "short txid refused E3014" >:: test_short_txid_refused;
         "non-hex txid refused E3014" >:: test_nonhex_txid_refused;
         "wrong arity refused E3017" >:: test_wrong_arity_refused;
       ]

let () = run_test_tt_main suite
