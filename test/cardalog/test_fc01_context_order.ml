(* Dual-invalid rejection order for the shared decoded context.

   The shared-context lowering must keep the baseline rejection order:
   purpose gate, ScriptContext/TxInfo tags and shapes, datum envelope,
   fields, signer, validity. Decoding the datum envelope before the
   context decode flips dual-invalid rejections between the explicit
   script error and an evaluator builtin fault (cardalog-fc01-context-once
   review F1: 110 rejection-kind changes, no acceptance flips).

   This test compiles the real FC01 claim contract and feeds one
   dual-invalid vector (integer datum plus wrong-tag TxInfo). The baseline
   order rejects with the explicit error term; the envelope-first lowering
   faults in unConstrData instead. *)

open OUnit2

module Tooling = Cabol_cardalog.Cardalog_tooling
module U = Cabol_uplc.Uplc_ast
module F = Cabol_kernel.Sc_fixture
module Pluc = Cabol_backend.Pluc_process

let project_root =
  let rec find directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then directory
    else
      let parent = Filename.dirname directory in
      if String.equal parent directory then failwith "project root not found"
      else find parent
  in
  find (Filename.dirname Sys.executable_name)

let source_path =
  match Sys.getenv_opt "CARDALOG_FC01_CLAIM" with
  | Some path -> path
  | None ->
      Filename.concat project_root
        "examples/family/contracts/FC01-vesting/cardalog/claim.clog"

(* FAM-1 (lane 91): the FC01 claim is a locked module enrolling the frozen
   ben key, so the vectors sign with key bytes, never teaching atoms. *)
let beneficiary =
  let hex = "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b" in
  Bytes.init (String.length hex / 2) (fun i ->
      Char.chr (int_of_string ("0x" ^ String.sub hex (i * 2) 2)))
  |> Bytes.to_string

let deadline_ms = 1000

let validity_lower = 2000

let base_ctx =
  F.to_script_context_data
    ~signatories:[ beneficiary ]
    ~validity_lower
    (F.Spending
       { tx_id = "tx"; out_index = 0; redeemer_int = 0;
         deadline_posix_ms = deadline_ms; lovelace_have = 0;
         lovelace_need = 0; datum_beneficiary = beneficiary })

(* Integer datum (was Constr 0 [beneficiary; deadline]) with the Just
   wrapper kept, exactly the reviewer's dual.integer mutation. *)
let with_integer_datum = function
  | U.Constr (context_tag,
      [ txinfo; redeemer; U.Constr (info_tag, [ out_ref; U.Constr (maybe_tag, [ _ ]) ]) ])
    ->
      U.Constr
        (context_tag,
          [ txinfo; redeemer;
            U.Constr
              (info_tag,
                [ out_ref; U.Constr (maybe_tag, [ U.I Z.zero ]) ]) ])
  | _ -> failwith "script context shape"

(* Wrong-tag TxInfo (was Constr 0 with sixteen fields), exactly the
   reviewer's dual wrong_tag mutation. *)
let with_wrong_tag_txinfo = function
  | U.Constr (context_tag, [ U.Constr (_, fields); redeemer; info ]) ->
      U.Constr
        (context_tag, [ U.Constr (Z.of_int 99, fields); redeemer; info ])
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
    Pluc.with_temp_files ~prefix:"clog_ctx_order_" (fun input _output ->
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

(* The locked claim publishes through the default product route. *)
let compile_claim ?(level = None) () =
  match
    Tooling.compile_bounded_auth_with ~requested_optimization:level
      ~input_file:source_path
  with
  | Ok artifact -> artifact.Tooling.uplc_text
  | Error message -> assert_failure ("FC01 claim must compile: " ^ message)

let test_accepting_vector _ =
  let program = compile_claim () in
  let result = pluc_run ~label:"accepting vector" program base_ctx in
  let output = pluc_blob result in
  assert_bool
    (Printf.sprintf "accepting vector: expected unit accept, output %s"
       (String.escaped output))
    (result.Pluc.status = Pluc.Exited 0
    && contains_sub ~sub:"(con unit ())" output)

let test_dual_invalid_keeps_context_first _ =
  (* D2 (user decision 2026-11-05) reorders the envelope before the context
     check at the default O3 level, so the integer datum faults in
     unConstrData instead of reaching the script error. The context-first
     order is pinned at explicit O1; the default-level D2 order is pinned
     as a fault. *)
  let program_o1 =
    compile_claim ~level:(Some Cabol_common.Optimization_level.O1) ()
  in
  let data = base_ctx |> with_integer_datum |> with_wrong_tag_txinfo in
  let result = pluc_run ~label:"dual invalid O1" program_o1 data in
  let output = pluc_blob result in
  (* The context/TxInfo shape check runs before the datum envelope, so a
     wrong-tag TxInfo rejects with the script error even though the datum
     is also malformed. An envelope-first lowering faults in unConstrData
     on the integer datum before reaching the context check. *)
  assert_bool
    (Printf.sprintf
       "dual invalid O1: expected the script error term, output %s"
       (String.escaped output))
    (result.Pluc.status <> Pluc.Exited 0
    && contains_sub ~sub:"Encountered error term" output
    && not (contains_sub ~sub:"Type mismatch:" output));
  let program = compile_claim () in
  let fault = pluc_run ~label:"dual invalid default (D2)" program data in
  let fault_output = pluc_blob fault in
  assert_bool
    (Printf.sprintf
       "dual invalid default: expected an evaluator fault, output %s"
       (String.escaped fault_output))
    (fault.Pluc.status <> Pluc.Exited 0
    && not (contains_sub ~sub:"(con unit ())" fault_output)
    && not (contains_sub ~sub:"Encountered error term" fault_output))

let suite =
  "fc01 context order"
  >::: [
         "accepting vector" >:: test_accepting_vector;
         "dual invalid keeps context first" >:: test_dual_invalid_keeps_context_first;
       ]

let () = run_test_tt_main suite
