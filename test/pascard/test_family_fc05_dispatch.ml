(* WO-POSTL4-PASCARD-FC05-FC06 — FC05 family dispatch execution.

   The FC05 cell ships claim.pascard and cancel.pascard as separate stems,
   which the census records as not satisfying the declared
   `vault-claim-cancel' implementation on its own. vault.pascard is the
   dispatch layer: one programme whose Context.Redeemer case selects Claim
   (beneficiary signed, validity at/after the deadline, minimum paid to the
   beneficiary) or Cancel (custodian signed), with every other action and
   every malformed redeemer rejecting at runtime.

   This module executes that contract through the public compile route —
   the same Cabol_pascard.Pascard.compile_source the portfolio harness and
   the pascard CLI use — against live ScriptContext Data, including the
   unknown-action and malformed-redeemer negatives the frozen policy
   requires to be executed rather than only stated. *)

open OUnit2

module Eval = Cabol_backend.Eval_reference
module Arts = Cabol_backend.Backend_artifacts
module Fx = Cabol_kernel.Sc_fixture
module U = Cabol_uplc.Uplc_ast

let project_root =
  let rec search dir =
    let dune_project = Filename.concat dir "dune-project" in
    let git = Filename.concat dir ".git" in
    if Sys.file_exists dune_project && Sys.file_exists git then dir
    else
      let parent = Filename.dirname dir in
      if parent = dir then
        failwith
          "pascard test: could not find source root (dune-project + .git)"
      else search parent
  in
  search (Filename.dirname Sys.executable_name)

let fc05_cell = Filename.concat project_root "examples/family/contracts/FC05-vault-claim-cancel/pascard"

let fc06_cell = Filename.concat project_root "examples/family/contracts/FC06-htlc-hashlock/pascard"

let read_file path = In_channel.with_open_text path In_channel.input_all

let vault_source () =
  read_file (Filename.concat fc05_cell "vault.pascard")

let vault_artifact () =
  let out = Cabol_pascard.Pascard.compile_source (vault_source ()) in
  match out.Cabol_backend.Compile.artifacts with
  | Some artifact -> artifact
  | None ->
      assert_failure
        ("vault.pascard did not compile through the public route: "
        ^ String.concat "\n"
            (List.map Cabol_backend.Diagnostic.to_string
               out.Cabol_backend.Compile.diagnostics))

let spending_data ~redeemer:_ ~signatories ~validity_lower ~outputs =
  Fx.to_script_context_data
    ~output_addrs:outputs ~signatories ~validity_lower
    (Fx.Spending
       { tx_id = "fc05-family-vault"; out_index = 0; redeemer_int = 0;
         deadline_posix_ms = 0; lovelace_have = 100; lovelace_need = 0;
         datum_beneficiary = "ben" })

module Pv3 = Cabol_common.Plutus_v3

let data_i n = U.I (Z.of_int n)
let data_constr tag fields = U.Constr (Z.of_int tag, fields)

let just_datum datum = data_constr Pv3.Maybe.just_tag [ datum ]

(* FAM-2 (user decision 2026-11-03, extended r2 item 4): the FC05 stems and
   the enrolled vault declare [ben]/[cust] as the family's frozen
   credentials. Stem vectors carry the decoded 28-byte keys; the vault
   path now does too — the vault is locked surface since the r2 rewrite,
   so its PaymentKeyHash datum fields and signatories must be
   ledger-shaped (the short UTF-8 datum strings the older route tolerated
   reject as malformed). The frozen Constr 0 [beneficiary, custodian,
   deadline, minimum] ABI is unchanged. *)
let ben_hex = "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b"
let cust_hex = "08b1ca5b493e2d4ef6ae737a9e518d17db494d82f1718016436459f4"

let decode_frozen_hex hex =
  match Cabol_backend.Residual_line_dsl.decode_hex hex with
  | Some bytes -> Bytes.to_string bytes
  | None -> assert_failure ("bad frozen hex " ^ hex)

let ben_key = decode_frozen_hex ben_hex
let cust_key = decode_frozen_hex cust_hex
let other_key = String.make 28 'o'

let vault_datum ?(ben = ben_key) ?(cust = cust_key) ?(deadline = 1000)
    ?(minimum = 40) () =
  data_constr 0
    [ U.B (Bytes.of_string ben); U.B (Bytes.of_string cust);
      data_i deadline; data_i minimum ]

let spending_script_info datum =
  data_constr Pv3.ScriptInfo.spending_tag
    [ data_constr 0 [ U.B (Bytes.of_string (String.make 32 't')); data_i 0 ];
      just_datum datum ]

let with_redeemer_and_script_info ~redeemer ~script_info = function
  | U.Constr (tag, [ txinfo; _; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | data -> data

let with_outputs_data outputs = function
  | U.Constr (tag, [ U.Constr (ti_tag, fields); redeemer; script_info ])
    when List.length fields = 16 ->
      let fields =
        List.mapi
          (fun index field ->
            if index = Pv3.TxInfo.outputs then U.DataList outputs else field)
          fields
      in
      U.Constr (tag, [ U.Constr (ti_tag, fields); redeemer; script_info ])
  | data -> data

let vault_ctx ~redeemer ~datum ~signatories ~validity_lower ~outputs =
  let output_data =
    List.map
      (fun (pkh, lovelace) ->
        Cabol_kernel.Sc_fixture.data_teaching_txout ~address:pkh ~lovelace ())
      outputs
  in
  spending_data ~redeemer:0 ~signatories ~validity_lower ~outputs
  |> with_outputs_data output_data
  |> with_redeemer_and_script_info ~redeemer
       ~script_info:(spending_script_info datum)

let alter_redeemer value = function
  | U.Constr (context_tag, [ txinfo; _; purpose ]) ->
      U.Constr (context_tag, [ txinfo; value; purpose ])
  | data -> data

(* A Rewarding ScriptInfo: Constr 2 [credential]. The vault declares the
   Spending purpose, so it must refuse this context outright. *)
let rewarding_purpose = function
  | U.Constr (context_tag, fields) ->
      U.Constr
        ( context_tag,
          List.mapi
            (fun index field ->
               if index = 2 then U.Constr (Z.of_int 2, [ U.B (Bytes.of_string "cred") ])
               else field)
            fields )
  | data -> data

let claim_redeemer = data_constr 0 []
let cancel_redeemer = data_constr 1 []

let claim outputs signers lower =
  vault_ctx ~redeemer:claim_redeemer ~datum:(vault_datum ~deadline:1000 ~minimum:40 ())
    ~signatories:signers ~validity_lower:lower ~outputs

let cancel outputs signers lower =
  vault_ctx ~redeemer:cancel_redeemer ~datum:(vault_datum ())
    ~signatories:signers ~validity_lower:lower ~outputs

let accept artifact label data =
  match Eval.evaluate_validator_with_data artifact data with
  | Eval.Success (Eval.VConst U.Unit) -> ()
  | Eval.Failure message -> assert_failure (label ^ " rejected: " ^ message)
  | Eval.Unsupported message -> assert_failure (label ^ " unsupported: " ^ message)
  | Eval.Success _ -> assert_failure (label ^ " returned non-unit success")

let reject artifact label data =
  match Eval.evaluate_validator_with_data artifact data with
  | Eval.Failure _ -> ()
  | Eval.Unsupported message -> assert_failure (label ^ " unsupported: " ^ message)
  | Eval.Success _ -> assert_failure (label ^ " unexpectedly accepted")

let test_public_compile_artifact _ =
  let compiled = vault_artifact () in
  assert_bool "vault.pascard compiles in residual mode"
    (compiled.residual_mode = Some Arts.Residual);
  assert_bool "vault.pascard produced UPLC"
    (String.length compiled.uplc_text > 0);
  assert_bool "vault.pascard produced a source map"
    (Option.is_some compiled.source_map_v3)

let test_claim_arm _ =
  let compiled = vault_artifact () in
  accept compiled "claim" (claim [ (ben_key, 40) ] [ ben_key ] 1000);
  accept compiled "claim at extra payment"
    (claim [ (ben_key, 50); (other_key, 1) ] [ ben_key ] 1000);
  reject compiled "claim wrong signer" (claim [ (ben_key, 40) ] [ cust_key ] 1000);
  reject compiled "claim missing signer" (claim [ (ben_key, 40) ] [] 1000);
  reject compiled "claim early" (claim [ (ben_key, 40) ] [ ben_key ] 999);
  reject compiled "claim underpayment" (claim [ (ben_key, 39) ] [ ben_key ] 1000);
  reject compiled "claim paid to wrong address"
    (claim [ (cust_key, 40) ] [ ben_key ] 1000)

let test_cancel_arm _ =
  let compiled = vault_artifact () in
  accept compiled "cancel" (cancel [ (other_key, 0) ] [ cust_key ] 0);
  (* Cancel does not read time or payment, exactly like the cancel stem. *)
  accept compiled "cancel ignores payment and time"
    (cancel [ (ben_key, 40) ] [ cust_key ] 5000);
  reject compiled "cancel wrong signer" (cancel [ (other_key, 0) ] [ ben_key ] 0);
  reject compiled "cancel unsigned" (cancel [ (other_key, 0) ] [] 0)

(* The frozen policy: an action outside the declared Claim/Cancel tags is a
   runtime rejection, not a fallthrough to either arm. Both arms' evidence is
   supplied so the rejection can only come from the dispatch itself. *)
let test_unknown_action _ =
  let compiled = vault_artifact () in
  let unknown = data_constr 9 [] in
  reject compiled "unknown action 9 (claim evidence)"
    (claim [ (ben_key, 40) ] [ ben_key ] 1000 |> alter_redeemer unknown);
  reject compiled "unknown action 9 (cancel evidence)"
    (cancel [ (other_key, 0) ] [ cust_key ] 0 |> alter_redeemer unknown);
  reject compiled "unknown action 2"
    (claim [ (ben_key, 40) ] [ ben_key ] 1000 |> alter_redeemer (data_constr 2 []));
  reject compiled "unknown action via int redeemer"
    (claim [ (ben_key, 40) ] [ ben_key ] 1000
     |> alter_redeemer (U.I (Z.of_int 0)));
  reject compiled "unknown action large tag"
    (claim [ (ben_key, 40) ] [ ben_key ] 1000
     |> alter_redeemer (data_constr 123456789 []))

(* Constr redeemer ABI: Claim is Constr 0 []; Cancel is Constr 1 []. Wrong
   arity, bare bytes, maps, and lists must fail closed. *)
let test_malformed_redeemer _ =
  let compiled = vault_artifact () in
  reject compiled "wrong-arity Constr redeemer C(0, I 1)"
    (alter_redeemer (U.Constr (Z.zero, [ U.I Z.one ]))
       (claim [ (ben_key, 40) ] [ ben_key ] 1000));
  reject compiled "wrong-arity Cancel Constr C(1, I 0)"
    (alter_redeemer (U.Constr (Z.one, [ U.I Z.zero ]))
       (cancel [ (other_key, 0) ] [ cust_key ] 0));
  reject compiled "bytes redeemer" (claim [ (ben_key, 40) ] [ ben_key ] 1000
    |> alter_redeemer (U.B (Bytes.of_string "not-an-action")));
  reject compiled "map redeemer" (claim [ (ben_key, 40) ] [ ben_key ] 1000
    |> alter_redeemer
         (U.Map ((U.B (Bytes.of_string "k"), U.I Z.zero) :: [])));
  reject compiled "list redeemer" (claim [ (ben_key, 40) ] [ ben_key ] 1000
    |> alter_redeemer (U.DataList [ U.I Z.zero ]));
  reject compiled "empty bytes redeemer" (claim [ (ben_key, 40) ] [ ben_key ] 1000
    |> alter_redeemer (U.B Bytes.empty))

let test_purpose_gate _ =
  let compiled = vault_artifact () in
  reject compiled "Rewarding ScriptInfo refused"
    (rewarding_purpose (claim [ (ben_key, 40) ] [ ben_key ] 1000));
  reject compiled "Rewarding ScriptInfo refused on cancel"
    (rewarding_purpose (cancel [ (other_key, 0) ] [ cust_key ] 0))

(* Stems declare their credentials (FAM-2); vault is Constr+Just-datum.
   Both keep their own acceptance, without requiring a shared
   ScriptContext shape. *)
(* Stem vectors (below) reuse the frozen 28-byte keys declared above. *)

let test_stems_agree_with_dispatch _ =
  let compiled = vault_artifact () in
  let compile_stem name =
    let out =
      Cabol_pascard.Pascard.compile_source
        (read_file (Filename.concat fc05_cell name))
    in
    match out.Cabol_backend.Compile.artifacts with
    | Some artifact -> artifact
    | None ->
        assert_failure
          (name ^ " no longer compiles through the public route: "
          ^ String.concat "; "
              (List.map Cabol_backend.Diagnostic.to_string
                 out.Cabol_backend.Compile.diagnostics))
  in
  let claim_stem = compile_stem "claim.pascard" in
  let cancel_stem = compile_stem "cancel.pascard" in
  let stem_claim =
    spending_data ~redeemer:0 ~signatories:[ ben_key ] ~validity_lower:1000
      ~outputs:[ (ben_key, 40) ]
  in
  let stem_cancel =
    spending_data ~redeemer:1 ~signatories:[ cust_key ] ~validity_lower:0
      ~outputs:[ ("other", 0) ]
  in
  accept claim_stem "claim stem accepts literal claim evidence" stem_claim;
  accept cancel_stem "cancel stem accepts literal cancel evidence" stem_cancel;
  reject claim_stem "claim stem rejects cancel evidence" stem_cancel;
  reject cancel_stem "cancel stem rejects claim evidence" stem_claim;
  accept compiled "dispatch claim Constr+Just-datum"
    (claim [ (ben_key, 40) ] [ ben_key ] 1000);
  accept compiled "dispatch cancel Constr+Just-datum"
    (cancel [ (other_key, 0) ] [ cust_key ] 0)

type cli_process_status =
  | Cli_process_exited of int
  | Cli_process_signaled of int
  | Cli_process_unavailable of string

type cli_process_result = {
  status : cli_process_status;
  stdout : (bytes, string) result;
  stderr : (bytes, string) result;
  timed_out : bool;
}

let cli_process_status_description = function
  | Cli_process_exited code -> Printf.sprintf "exit %d" code
  | Cli_process_signaled signal -> Printf.sprintf "signal %d" signal
  | Cli_process_unavailable reason -> reason

let cli_process_run ~command argv =
  let close_fd fd = try Unix.close fd with Unix.Unix_error _ -> () in
  let remove_file path = try Sys.remove path with Sys_error _ -> () in
  let exception_message exn =
    match exn with
    | Unix.Unix_error (error, function_name, argument) ->
        Printf.sprintf "%s(%s): %s" function_name argument
          (Unix.error_message error)
    | exn -> Printexc.to_string exn
  in
  let read_output path stream =
    try
      let fd = Unix.openfile path [ Unix.O_RDONLY ] 0 in
      Fun.protect ~finally:(fun () -> close_fd fd) (fun () ->
          let buffer = Buffer.create 256 in
          let chunk = Bytes.create 4096 in
          let rec read () =
            try
              match Unix.read fd chunk 0 (Bytes.length chunk) with
              | 0 -> Ok (Bytes.of_string (Buffer.contents buffer))
              | count ->
                  Buffer.add_subbytes buffer chunk 0 count;
                  read ()
            with
            | Unix.Unix_error (Unix.EINTR, _, _) -> read ()
          in
          read ())
    with exn -> Error (stream ^ " output unavailable: " ^ exception_message exn)
  in
  let process_status_of_unix = function
    | Unix.WEXITED code -> Cli_process_exited code
    | Unix.WSIGNALED signal -> Cli_process_signaled signal
    | Unix.WSTOPPED signal -> Cli_process_signaled signal
  in
  let wait_blocking pid =
    let rec loop () =
      try Some (snd (Unix.waitpid [] pid)) with
      | Unix.Unix_error (Unix.EINTR, _, _) -> loop ()
      | Unix.Unix_error (Unix.ECHILD, _, _) -> None
    in
    loop ()
  in
  let kill_and_reap pid =
    (try Unix.kill pid Sys.sigkill with Unix.Unix_error _ -> ());
    wait_blocking pid
  in
  let stdout_path = ref None in
  let stderr_path = ref None in
  let stdout_fd = ref None in
  let stderr_fd = ref None in
  let stdin_fd = ref None in
  let child_pid = ref None in
  let close_ref fd =
    Option.iter close_fd !fd;
    fd := None
  in
  let cleanup () =
    close_ref stdout_fd;
    close_ref stderr_fd;
    close_ref stdin_fd;
    Option.iter remove_file !stdout_path;
    Option.iter remove_file !stderr_path
  in
  let unavailable reason =
    { status = Cli_process_unavailable reason;
      stdout = Error ("stdout unavailable: " ^ reason);
      stderr = Error ("stderr unavailable: " ^ reason);
      timed_out = false }
  in
  Fun.protect ~finally:cleanup (fun () ->
      try
        stdout_path := Some (Filename.temp_file "pascard-family-stdout-" ".tmp");
        stderr_path := Some (Filename.temp_file "pascard-family-stderr-" ".tmp");
        let stdout_path =
          match !stdout_path with
          | Some path -> path
          | None -> failwith "CLI stdout path unavailable"
        in
        let stderr_path =
          match !stderr_path with
          | Some path -> path
          | None -> failwith "CLI stderr path unavailable"
        in
        stdout_fd :=
          Some (Unix.openfile stdout_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600);
        stderr_fd :=
          Some (Unix.openfile stderr_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600);
        stdin_fd := Some (Unix.openfile "/dev/null" [ Unix.O_RDONLY ] 0);
        let pid =
          match (!stdin_fd, !stdout_fd, !stderr_fd) with
          | Some input, Some output, Some error ->
              Unix.create_process command argv input output error
          | _ -> failwith "CLI process descriptors unavailable"
        in
        child_pid := Some pid;
        close_ref stdout_fd;
        close_ref stderr_fd;
        close_ref stdin_fd;
        let deadline = Unix.gettimeofday () +. 30.0 in
        let rec wait () =
          try
            match Unix.waitpid [ Unix.WNOHANG ] pid with
            | 0, _ when Unix.gettimeofday () < deadline ->
                (try ignore (Unix.select [] [] [] 0.01) with
                 | Unix.Unix_error (Unix.EINTR, _, _) -> ());
                wait ()
            | 0, _ ->
                let status = kill_and_reap pid in
                (match status with
                 | Some status -> process_status_of_unix status, true
                 | None ->
                     Cli_process_unavailable
                       "timed-out CLI child could not be reaped", true)
            | _, status -> process_status_of_unix status, false
          with
          | Unix.Unix_error (Unix.EINTR, _, _) -> wait ()
        in
        let status, timed_out = wait () in
        child_pid := None;
        let stdout = read_output stdout_path "stdout" in
        let stderr = read_output stderr_path "stderr" in
        let status =
          match (stdout, stderr) with
          | Error reason, _ | _, Error reason -> Cli_process_unavailable reason
          | Ok _, Ok _ -> status
        in
        { status; stdout; stderr; timed_out }
      with exn ->
        Option.iter
          (fun pid ->
             ignore (kill_and_reap pid);
             child_pid := None)
          !child_pid;
        unavailable (exception_message exn))

let result_exit_code result =
  match result.status with
  | Cli_process_exited code -> code
  | status ->
      assert_failure ("CLI did not exit cleanly: "
                      ^ cli_process_status_description status)

(* Acceptance 1 of the work order: every FC05/FC06 family source — the
   legacy stems and the new dispatch layer — compiles and checks through the
   public pascard CLI. *)
let test_family_sources_through_public_cli _ =
  let executable =
    Filename.concat project_root "_build/default/src/pascard/pascard_main.exe"
  in
  if not (Sys.file_exists executable) then
    assert_failure
      "pascard_main.exe not built — the lane suite builds this dependency
       (L32: a missing injected exe is a real failure, not a skip)";
  let sources =
    [ "FC05 claim stem", Filename.concat fc05_cell "claim.pascard";
      "FC05 cancel stem", Filename.concat fc05_cell "cancel.pascard";
      "FC05 dispatch vault", Filename.concat fc05_cell "vault.pascard";
      "FC06 claim port", Filename.concat fc06_cell "port.pascard" ]
  in
  let outputs = ref [] in
  Fun.protect
    ~finally:(fun () -> List.iter (fun path -> try Sys.remove path with _ -> ()) !outputs)
    (fun () ->
       List.iter
         (fun (label, path) ->
            if not (Sys.file_exists path) then
              assert_failure
                (label ^ " absent — the dune stanza injects this dependency (L32)");
            let outcome = Filename.temp_file "pascard-family-cli-" ".uplc" in
            outputs := outcome :: !outputs;
            let compile_result =
              cli_process_run ~command:executable
                (Array.of_list
                   [ executable; "compile"; path; "-o"; outcome ])
            in
            assert_equal ~msg:(label ^ ": pascard compile exit")
              ~printer:string_of_int 0
              (result_exit_code compile_result);
            assert_bool (label ^ ": pascard compile emitted UPLC")
              (Sys.file_exists outcome
               && (Unix.stat outcome).Unix.st_size > 0);
            let check_result =
              cli_process_run ~command:executable
                (Array.of_list [ executable; "check"; path ])
            in
            assert_equal ~msg:(label ^ ": pascard check exit")
              ~printer:string_of_int 0
              (result_exit_code check_result))
         sources)

(** {1 FC03/FC04 exact hex bindings (public route)}

    Ports must carry exact 56/64-hex literals; [Pascard.compile_source] must
    decode them to 28/32 bytes before lowering. No ASCII teaching labels in
    the artifact. Lives here so [test/pascard/dune] stays untouched. *)

let a1_hex = "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"
let a2_hex = "36609c44a8228264507cbfd4d08edb1df8ce2c9609ddc83967fbbf15"
let a3_hex = "92f78a99e5220ef81eb5ec2a3dd38e8107c03bba2ea7ea83b47e59eb"
let authority_txid_hex = String.make 64 '1'
let current_policy_hex = "717796d2566de37baac32a515e85fe32a0c14219fe990675b1438c76"

let includes text part =
  let n = String.length part in
  if n = 0 then true
  else
    let rec loop i =
      i + n <= String.length text
      && (String.sub text i n = part || loop (i + 1))
    in
    loop 0

let decode_hex hex =
  match Cabol_backend.Residual_line_dsl.decode_hex hex with
  | Some bytes -> Bytes.to_string bytes
  | None -> assert_failure ("bad hex " ^ hex)

let a1 = decode_hex a1_hex
let a2 = decode_hex a2_hex
let a3 = decode_hex a3_hex

let authority_txid = decode_hex authority_txid_hex
let current_policy = decode_hex current_policy_hex

let hex_of_ascii label =
  let buf = Buffer.create (String.length label * 2) in
  String.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    label;
  Buffer.contents buf

let fc03_port_path =
  Filename.concat project_root
    "examples/family/contracts/FC03-multisig-threshold/pascard/port.pascard"

let fc04_port_path =
  Filename.concat project_root
    "examples/family/contracts/FC04-nft-mint-one-shot/pascard/port.pascard"

let assert_public_arts ~label src =
  let out = Cabol_pascard.Pascard.compile_source src in
  match out.Cabol_backend.Compile.artifacts with
  | Some arts -> arts
  | None ->
      assert_failure
        (label ^ ": public compile failed: "
        ^ String.concat "; "
            (List.map Cabol_backend.Diagnostic.to_string
               out.Cabol_backend.Compile.diagnostics))

let spending_ctx signatories =
  Fx.to_script_context_data ~signatories ~validity_lower:0
    ~output_addrs:[ ("ben", 1) ]
    (Fx.c01_accept_fixture ())

let minting_ctx ~entries ~input_refs =
  Fx.to_script_context_data
    ~mint:(Fx.data_mint_value entries)
    ~input_refs
    (Fx.Minting
       {
         currency_symbol = current_policy;
         redeemer_int = 0;
         lovelace_have = 0;
         lovelace_need = 0;
       })

let minting_ctx_policy ~policy ~entries ~input_refs =
  Fx.to_script_context_data
    ~mint:(Fx.data_mint_value entries)
    ~input_refs
    (Fx.Minting
       {
         currency_symbol = policy;
         redeemer_int = 0;
         lovelace_have = 0;
         lovelace_need = 0;
       })

(* FAM-1 retirement (lane 88 r9): a canonical-shaped source retires at
   the product route with located 1:1 [PASC-SURFACE-RETIRED] naming the
   canonical v2 surface and the locked form, and no artifact — the old
   per-construct located refusal never runs. *)
let assert_retired_refusal ~label src =
  let out = Cabol_pascard.Pascard.compile_source src in
  assert_equal ~msg:(label ^ ": no artifacts") None
    out.Cabol_backend.Compile.artifacts;
  assert_bool (label ^ ": reports an error")
    (let has_error =
       List.exists
         (fun (d : Cabol_backend.Diagnostic.t) ->
           d.Cabol_backend.Diagnostic.severity = Cabol_backend.Diagnostic.Error)
         out.Cabol_backend.Compile.diagnostics
     in
     has_error);
  match
    List.find_opt
      (fun (d : Cabol_backend.Diagnostic.t) ->
        String.equal d.Cabol_backend.Diagnostic.code "PASC-SURFACE-RETIRED")
      out.Cabol_backend.Compile.diagnostics
  with
  | None ->
      assert_failure
        (label ^ ": missing PASC-SURFACE-RETIRED among "
        ^ String.concat "; "
            (List.map Cabol_backend.Diagnostic.to_string
               out.Cabol_backend.Compile.diagnostics))
  | Some diag -> (
      (match diag.Cabol_backend.Diagnostic.primary with
      | None -> assert_failure (label ^ ": retire diagnostic unlocated")
      | Some loc ->
          assert_equal ~msg:(label ^ ": retire line") 1
            loc.Cabol_backend.Diagnostic.line_start;
          assert_equal ~msg:(label ^ ": retire column") 1
            loc.Cabol_backend.Diagnostic.col_start);
      let msg = diag.Cabol_backend.Diagnostic.message in
      let has sub =
        let n = String.length sub and m = String.length msg in
        let rec go i =
          if i + n > m then false
          else if String.sub msg i n = sub then true
          else go (i + 1)
        in
        go 0
      in
      assert_bool (label ^ ": names the canonical v2 surface")
        (has "canonical v2 surface is retired");
      assert_bool (label ^ ": names the locked form") (has "locked surface"))

let fc03_set_program quoted_member =
  Printf.sprintf
    "program FamilyMultisigThreshold;\n\
     params Context\n\
     type AuthorizerSet = set of PaymentKeyHash max 3;\n\
     const Authorizers: AuthorizerSet = set(\"%s\");\n\
     begin\n\
       require CountUnique(Context.Tx.Signatories bounded 8 in Authorizers) >= 1;\n\
       accept\n\
     end.\n"
    quoted_member

let fc04_authority_program quoted_txid =
  Printf.sprintf
    "program FamilyOneShotMint;\n\
     params Context\n\
     purpose minting\n\
     begin\n\
       require Context.Tx.AuthoritySpent(\"%s\", 0);\n\
       require Context.Tx.MintsExactlyOne();\n\
       accept\n\
     end.\n"
    quoted_txid

let test_fc03_exact_hex_public_route _ =
  let src = read_file fc03_port_path in
  assert_bool "port carries a1 hex" (includes src a1_hex);
  assert_bool "port carries a2 hex" (includes src a2_hex);
  assert_bool "port carries a3 hex" (includes src a3_hex);
  assert_bool "port has no bare teaching set(a1, a2, a3)"
    (not (includes src "set(a1, a2, a3)"));
  let arts = assert_public_arts ~label:"FC03" src in
  let uplc = arts.Arts.uplc_text in
  assert_bool "artifact embeds decoded a1 hex" (includes uplc a1_hex);
  assert_bool "artifact embeds decoded a2 hex" (includes uplc a2_hex);
  assert_bool "artifact embeds decoded a3 hex" (includes uplc a3_hex);
  assert_bool "artifact excludes ASCII a1 bytestring"
    (not (includes uplc "#6131"));
  assert_bool "artifact excludes ASCII a2 bytestring"
    (not (includes uplc ("#" ^ hex_of_ascii "a2")));
  assert_bool "artifact excludes ASCII a3 bytestring"
    (not (includes uplc ("#" ^ hex_of_ascii "a3")));
  assert_bool "2-of-3 accept"
    (Eval.is_unit_success
       (Eval.evaluate_validator_with_data arts (spending_ctx [ a1; a2 ])));
  assert_bool "a1+a2+a3 accept"
    (Eval.is_unit_success
       (Eval.evaluate_validator_with_data arts
          (spending_ctx [ a1; a2; a3 ])));
  assert_bool "duplicate a1 counts once → reject"
    (Eval.is_failure
       (Eval.evaluate_validator_with_data arts (spending_ctx [ a1; a1 ])));
  assert_bool "1-of-3 reject"
    (Eval.is_failure
       (Eval.evaluate_validator_with_data arts (spending_ctx [ a1 ])));
  assert_bool ">8 signatories reject"
    (Eval.is_failure
       (Eval.evaluate_validator_with_data arts
          (spending_ctx (List.init 9 (fun _ -> a1)))))

let alternate_policy_hex = String.make 56 'a'
let alternate_policy = decode_hex alternate_policy_hex

let test_fc04_exact_hex_public_route _ =
  let src = read_file fc04_port_path in
  assert_bool "port carries authority TxId hex" (includes src authority_txid_hex);
  assert_bool "port uses exact AuthoritySpent spelling"
    (includes src ("AuthoritySpent(ctx.TxInfo, '" ^ authority_txid_hex ^ "', 0)"));
  assert_bool "port has no auth-tx teaching token"
    (not (includes src "auth-tx"));
  let arts = assert_public_arts ~label:"FC04" src in
  let uplc = arts.Arts.uplc_text in
  assert_bool "artifact embeds decoded authority TxId hex"
    (includes uplc authority_txid_hex);
  assert_bool "artifact excludes ASCII auth-tx"
    (not (includes uplc ("#" ^ hex_of_ascii "auth-tx")));
  assert_bool "artifact has no hardcoded current-policy digest"
    (not (includes uplc current_policy_hex));
  assert_bool "artifact has no hardcoded alternate-policy digest"
    (not (includes uplc alternate_policy_hex));
  let good = [ (current_policy, [ ("nft", 1) ]) ] in
  let two = [ (current_policy, [ ("nft", 2) ]) ] in
  let alt_good = [ (alternate_policy, [ ("nft", 1) ]) ] in
  assert_bool "authority+mint-one accept"
    (Eval.is_unit_success
       (Eval.evaluate_validator_with_data arts
          (minting_ctx ~entries:good
             ~input_refs:[ (authority_txid, 0) ])));
  assert_bool "dynamic alternate ScriptInfo policy accepts"
    (Eval.is_unit_success
       (Eval.evaluate_validator_with_data arts
          (minting_ctx_policy ~policy:alternate_policy ~entries:alt_good
             ~input_refs:[ (authority_txid, 0) ])));
  assert_bool "wrong authority index reject"
    (Eval.is_failure
       (Eval.evaluate_validator_with_data arts
          (minting_ctx ~entries:good
             ~input_refs:[ (authority_txid, 1) ])));
  assert_bool "mint quantity 2 reject"
    (Eval.is_failure
       (Eval.evaluate_validator_with_data arts
          (minting_ctx ~entries:two
             ~input_refs:[ (authority_txid, 0) ])));
  assert_bool "missing authority reject"
    (Eval.is_failure
       (Eval.evaluate_validator_with_data arts
          (minting_ctx ~entries:good ~input_refs:[])));
  assert_bool "wrong purpose (spending) reject"
    (Eval.is_failure
       (Eval.evaluate_validator_with_data arts
          (spending_ctx [ a1 ])))

let test_quoted_keyhash_wrong_length_located _ =
  (* FAM-1 retirement: the malformed literal never reaches the old E005
     check — the canonical shape retires at 1:1 first. *)
  let bad = String.make 55 '0' in
  assert_retired_refusal ~label:"pkh wrong length" (fc03_set_program bad)

let test_quoted_keyhash_nonhex_located _ =
  (* FAM-1 retirement: the malformed literal never reaches the old E005
     check — the canonical shape retires at 1:1 first. *)
  let bad = String.make 55 '0' ^ "g" in
  assert_retired_refusal ~label:"pkh nonhex" (fc03_set_program bad)

let test_quoted_txid_wrong_length_located _ =
  (* FAM-1 retirement: the malformed literal never reaches the old E010
     check — the canonical shape retires at 1:1 first. *)
  let bad = String.make 63 '1' in
  assert_retired_refusal ~label:"txid wrong length"
    (fc04_authority_program bad)

let test_quoted_txid_nonhex_located _ =
  (* FAM-1 retirement: the malformed literal never reaches the old E010
     check — the canonical shape retires at 1:1 first. *)
  let bad = String.make 63 '1' ^ "g" in
  assert_retired_refusal ~label:"txid nonhex" (fc04_authority_program bad)

let suite =
  "family-fc05-dispatch" >:::
  [ "public compile artifact" >:: test_public_compile_artifact;
    "claim arm executes" >:: test_claim_arm;
    "cancel arm executes" >:: test_cancel_arm;
    "unknown action rejects" >:: test_unknown_action;
    "malformed redeemer rejects" >:: test_malformed_redeemer;
    "spending purpose gate" >:: test_purpose_gate;
    "stems agree with dispatch" >:: test_stems_agree_with_dispatch;
    "family sources through public cli" >:: test_family_sources_through_public_cli;
    "FC03 exact hex public route" >:: test_fc03_exact_hex_public_route;
    "FC04 exact hex public route" >:: test_fc04_exact_hex_public_route;
    "quoted keyhash wrong length located"
    >:: test_quoted_keyhash_wrong_length_located;
    "quoted keyhash nonhex located" >:: test_quoted_keyhash_nonhex_located;
    "quoted txid wrong length located"
    >:: test_quoted_txid_wrong_length_located;
    "quoted txid nonhex located" >:: test_quoted_txid_nonhex_located ]

let () = run_test_tt_main suite
