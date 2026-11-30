(** Lane 94 r25 (ADDENDUM 12(3)(7)): value proof for the three locked-surface
    rewrites of the retired CardaLog examples (examples/cardalog/
    bounded_auth.clog, shared_paid_to.clog, shared_signer_count.clog).

    Each cell compiles the ENROLLED file from disk at default and -O1 and
    evaluates it through the pinned pluc binary. Accept/reject verdicts
    match the retired originals on original-shaped data: bounded_auth
    accepts alice (allow-listed, unblocked) and rejects bob (blocked) and
    mallory (unlisted); shared_paid_to accepts outputs paying ben totalling
    >= 40 and rejects shortfalls and other-key outputs; shared_signer_count
    accepts any 2 of the frozen a1/a2/a3 keys and rejects a lone signer.
    Minting and Rewarding contexts reject on all three files (B1 purpose
    gate), even when the value conditions hold.
    Keys are the same 28-byte values the retired sources spell as 56-hex;
    signatory and output contexts carry those exact bytes. *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module F = Cabol_kernel.Sc_fixture
module Pluc = Cabol_backend.Pluc_process
module LL = Cabol_cardalog.Locked_lower
module Compile = Cabol_backend.Compile
module Arts = Cabol_backend.Backend_artifacts

(* The only evaluator (common rules): pinned store path, not PATH. *)
let pluc_bin =
  "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"

let project_root =
  let rec loop directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then directory
    else
      let parent = Filename.dirname directory in
      if parent = directory then failwith "could not find project root"
      else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

let read_file path =
  let channel = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr channel)
    (fun () -> really_input_string channel (in_channel_length channel))

let enrolled name =
  read_file
    (Filename.concat project_root
       (Filename.concat "examples/cardalog" name))

(* B1 (review r25): the locked heads gate on Spending
   (spending_script), exactly as the retired originals. Minting and
   Rewarding contexts reject at default and -O1 even when every
   value condition holds (alice/ba paid/signer quorum present). *)

(* 28-byte printable-name keys (short name padded with '_'): the same bytes
   the retired sources spell as 56-hex in facts. *)
let pad name = name ^ String.make (28 - String.length name) '_'

let alice_key = pad "alice"
let bob_key = pad "bob"
let mallory_key = pad "mallory"
let ben_key = pad "ben"

let key_of_hex hex =
  Bytes.init (String.length hex / 2) (fun i ->
      Char.chr (int_of_string ("0x" ^ String.sub hex (i * 2) 2)))
  |> Bytes.to_string

(* Frozen FC03 keys a1/a2/a3 (no teaching atoms). *)
let a1_key = key_of_hex "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"
let a2_key = key_of_hex "36609c44a8228264507cbfd4d08edb1df8ce2c9609ddc83967fbbf15"
let a3_key = key_of_hex "92f78a99e5220ef81eb5ec2a3dd38e8107c03bba2ea7ea83b47e59eb"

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

let ctx ?(signatories = []) ?output_addrs () =
  F.to_script_context_data ?output_addrs ~signatories spending_fixture

let minting_fixture =
  F.Minting
    {
      currency_symbol = String.make 28 'd';
      redeemer_int = 0;
      lovelace_have = 0;
      lovelace_need = 0;
    }

let mint_ctx ?(signatories = []) ?output_addrs () =
  F.to_script_context_data ?output_addrs ~signatories minting_fixture

(* No Rewarding fixture exists: take a Spending context and swap the
   ScriptInfo for a script-credential Rewarding purpose. Mirrors the
   datum-swap style of test_locked_claim_preimage.ml. *)
let rewarding_of = function
  | U.Constr (context_tag, [ txinfo; redeemer; U.Constr _ ]) ->
      U.Constr
        ( context_tag,
          [ txinfo;
            redeemer;
            U.Constr
              ( Z.of_int 2,
                [ U.Constr
                    (Z.of_int 1, [ U.B (Bytes.of_string (String.make 28 'd')) ])
                ] )
          ] )
  | _ -> failwith "script context shape"

let reward_ctx ?(signatories = []) ?output_addrs () =
  rewarding_of (ctx ~signatories ?output_addrs ())

let contains_sub ~sub text =
  let rec find idx =
    idx + String.length sub <= String.length text
    && (String.sub text idx (String.length sub) = sub || find (idx + 1))
  in
  find 0

let pluc_run ~label program data =
  assert_bool (label ^ ": pinned pluc is required")
    (Sys.file_exists pluc_bin);
  match
    Pluc.with_temp_files ~prefix:"clog_r25_" (fun input _output ->
        match Pluc.try_write_text input program with
        | Error message -> Error message
        | Ok () -> (
            match
              Pluc.run_contained ~program:pluc_bin
                ~argv:[| pluc_bin; "--arg"; Pluc.data_constant data; input |]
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

(* N9: a named check fires the script error term; a builtin fault never
   carries the error term. *)
let assert_check ~label program data =
  let result = pluc_run ~label program data in
  let output = pluc_blob result in
  assert_bool
    (Printf.sprintf "%s: expected the script error term, output %s" label
       (String.escaped output))
    (result.Pluc.status <> Pluc.Exited 0
    && contains_sub ~sub:"Encountered error term" output
    && not (contains_sub ~sub:"Type mismatch:" output))

let o1 = Some Cabol_common.Optimization_level.O1

let compile_enrolled ?(level = None) ~label name =
  match
    LL.compile_with ?requested_optimization:level
      ~filename:("examples/cardalog/" ^ name)
      (enrolled name)
  with
  | Error error ->
      assert_failure
        (Printf.sprintf "%s: locked compile refused %s: %s" label error.LL.code
           error.LL.message)
  | Ok lowered -> (
      match lowered.LL.outcome.Compile.artifacts with
      | Some arts -> arts.Arts.uplc_text
      | None -> assert_failure (label ^ ": locked lowering produced no artifacts"))

let program_default name = compile_enrolled ~label:"default" name
let program_o1 name = compile_enrolled ~level:o1 ~label:"o1" name

(* {1 bounded_auth: alice accepts; bob blocked rejects; mallory unlisted rejects} *)

let test_ba_alice_default _ =
  assert_accept ~label:"bounded_auth alice accepts default"
    (program_default "bounded_auth.clog")
    (ctx ~signatories:[ alice_key ] ())

let test_ba_alice_o1 _ =
  assert_accept ~label:"bounded_auth alice accepts O1"
    (program_o1 "bounded_auth.clog")
    (ctx ~signatories:[ alice_key ] ())

let test_ba_bob_default _ =
  assert_check ~label:"bounded_auth bob rejects default"
    (program_default "bounded_auth.clog")
    (ctx ~signatories:[ bob_key ] ())

let test_ba_bob_o1 _ =
  assert_check ~label:"bounded_auth bob rejects O1"
    (program_o1 "bounded_auth.clog")
    (ctx ~signatories:[ bob_key ] ())

let test_ba_mallory_default _ =
  assert_check ~label:"bounded_auth mallory rejects default"
    (program_default "bounded_auth.clog")
    (ctx ~signatories:[ mallory_key ] ())

let test_ba_mallory_o1 _ =
  assert_check ~label:"bounded_auth mallory rejects O1"
    (program_o1 "bounded_auth.clog")
    (ctx ~signatories:[ mallory_key ] ())

(* B1: a Minting transaction with alice signing rejects (purpose gate),
   default and -O1. *)
let test_ba_mint_default _ =
  assert_check ~label:"bounded_auth minting rejects default"
    (program_default "bounded_auth.clog")
    (mint_ctx ~signatories:[ alice_key ] ())

let test_ba_mint_o1 _ =
  assert_check ~label:"bounded_auth minting rejects O1"
    (program_o1 "bounded_auth.clog")
    (mint_ctx ~signatories:[ alice_key ] ())

(* B1: a Rewarding transaction with alice signing rejects (purpose gate),
   default and -O1. *)
let test_ba_reward_default _ =
  assert_check ~label:"bounded_auth rewarding rejects default"
    (program_default "bounded_auth.clog")
    (reward_ctx ~signatories:[ alice_key ] ())

let test_ba_reward_o1 _ =
  assert_check ~label:"bounded_auth rewarding rejects O1"
    (program_o1 "bounded_auth.clog")
    (reward_ctx ~signatories:[ alice_key ] ())

(* {1 shared_paid_to: outputs paying ben totalling >= 40 accept} *)

let test_pt_accept_default _ =
  assert_accept ~label:"shared_paid_to 45 accepts default"
    (program_default "shared_paid_to.clog")
    (ctx ~output_addrs:[ (ben_key, 25); (ben_key, 20) ] ())

let test_pt_accept_o1 _ =
  assert_accept ~label:"shared_paid_to 45 accepts O1"
    (program_o1 "shared_paid_to.clog")
    (ctx ~output_addrs:[ (ben_key, 25); (ben_key, 20) ] ())

let test_pt_short_default _ =
  assert_check ~label:"shared_paid_to 25 rejects default"
    (program_default "shared_paid_to.clog")
    (ctx ~output_addrs:[ (ben_key, 25) ] ())

let test_pt_short_o1 _ =
  assert_check ~label:"shared_paid_to 25 rejects O1"
    (program_o1 "shared_paid_to.clog")
    (ctx ~output_addrs:[ (ben_key, 25) ] ())

let test_pt_other_key_default _ =
  assert_check ~label:"shared_paid_to other-key outputs reject default"
    (program_default "shared_paid_to.clog")
    (ctx ~output_addrs:[ (alice_key, 100) ] ())

(* B1: ben paid 40 on a Minting transaction rejects (purpose gate),
   default and -O1. *)
let test_pt_mint_default _ =
  assert_check ~label:"shared_paid_to minting rejects default"
    (program_default "shared_paid_to.clog")
    (mint_ctx ~output_addrs:[ (ben_key, 40) ] ())

let test_pt_mint_o1 _ =
  assert_check ~label:"shared_paid_to minting rejects O1"
    (program_o1 "shared_paid_to.clog")
    (mint_ctx ~output_addrs:[ (ben_key, 40) ] ())

(* B1: ben paid 40 on a Rewarding transaction rejects (purpose gate),
   default and -O1. *)
let test_pt_reward_default _ =
  assert_check ~label:"shared_paid_to rewarding rejects default"
    (program_default "shared_paid_to.clog")
    (reward_ctx ~output_addrs:[ (ben_key, 40) ] ())

let test_pt_reward_o1 _ =
  assert_check ~label:"shared_paid_to rewarding rejects O1"
    (program_o1 "shared_paid_to.clog")
    (reward_ctx ~output_addrs:[ (ben_key, 40) ] ())

(* {1 shared_signer_count: 2-of-3 over a1/a2/a3 accepts, 1-of-3 rejects} *)

let test_sc_pair_default _ =
  assert_accept ~label:"shared_signer_count a1+a2 accepts default"
    (program_default "shared_signer_count.clog")
    (ctx ~signatories:[ a1_key; a2_key ] ())

let test_sc_pair_o1 _ =
  assert_accept ~label:"shared_signer_count a1+a2 accepts O1"
    (program_o1 "shared_signer_count.clog")
    (ctx ~signatories:[ a1_key; a2_key ] ())

let test_sc_single_default _ =
  assert_check ~label:"shared_signer_count a1 alone rejects default"
    (program_default "shared_signer_count.clog")
    (ctx ~signatories:[ a1_key ] ())

let test_sc_single_o1 _ =
  assert_check ~label:"shared_signer_count a1 alone rejects O1"
    (program_o1 "shared_signer_count.clog")
    (ctx ~signatories:[ a1_key ] ())

let test_sc_triple_default _ =
  assert_accept ~label:"shared_signer_count a1+a2+a3 accepts default"
    (program_default "shared_signer_count.clog")
    (ctx ~signatories:[ a1_key; a2_key; a3_key ] ())

(* N3 (review r25): the declarative count is order-insensitive and
   distinct — a3+a1 accepts, a1 twice rejects. *)
let test_sc_reversed_pair_default _ =
  assert_accept ~label:"shared_signer_count a3+a1 accepts default"
    (program_default "shared_signer_count.clog")
    (ctx ~signatories:[ a3_key; a1_key ] ())

let test_sc_duplicate_default _ =
  assert_check ~label:"shared_signer_count a1+a1 rejects default"
    (program_default "shared_signer_count.clog")
    (ctx ~signatories:[ a1_key; a1_key ] ())

let test_sc_duplicate_o1 _ =
  assert_check ~label:"shared_signer_count a1+a1 rejects O1"
    (program_o1 "shared_signer_count.clog")
    (ctx ~signatories:[ a1_key; a1_key ] ())

(* B1: the a1+a2 quorum on a Minting transaction rejects (purpose gate),
   default and -O1. *)
let test_sc_mint_default _ =
  assert_check ~label:"shared_signer_count minting rejects default"
    (program_default "shared_signer_count.clog")
    (mint_ctx ~signatories:[ a1_key; a2_key ] ())

let test_sc_mint_o1 _ =
  assert_check ~label:"shared_signer_count minting rejects O1"
    (program_o1 "shared_signer_count.clog")
    (mint_ctx ~signatories:[ a1_key; a2_key ] ())

(* B1: the a1+a2 quorum on a Rewarding transaction rejects (purpose gate),
   default and -O1. *)
let test_sc_reward_default _ =
  assert_check ~label:"shared_signer_count rewarding rejects default"
    (program_default "shared_signer_count.clog")
    (reward_ctx ~signatories:[ a1_key; a2_key ] ())

let test_sc_reward_o1 _ =
  assert_check ~label:"shared_signer_count rewarding rejects O1"
    (program_o1 "shared_signer_count.clog")
    (reward_ctx ~signatories:[ a1_key; a2_key ] ())

let suite =
  "locked-r25-retired-examples"
  >::: [
         "bounded_auth alice accepts default" >:: test_ba_alice_default;
         "bounded_auth alice accepts O1" >:: test_ba_alice_o1;
         "bounded_auth bob rejects default" >:: test_ba_bob_default;
         "bounded_auth bob rejects O1" >:: test_ba_bob_o1;
         "bounded_auth mallory rejects default" >:: test_ba_mallory_default;
         "bounded_auth mallory rejects O1" >:: test_ba_mallory_o1;
         "bounded_auth minting rejects default" >:: test_ba_mint_default;
         "bounded_auth minting rejects O1" >:: test_ba_mint_o1;
         "bounded_auth rewarding rejects default" >:: test_ba_reward_default;
         "bounded_auth rewarding rejects O1" >:: test_ba_reward_o1;
         "shared_paid_to 45 accepts default" >:: test_pt_accept_default;
         "shared_paid_to 45 accepts O1" >:: test_pt_accept_o1;
         "shared_paid_to 25 rejects default" >:: test_pt_short_default;
         "shared_paid_to 25 rejects O1" >:: test_pt_short_o1;
         "shared_paid_to other-key outputs reject default"
         >:: test_pt_other_key_default;
         "shared_paid_to minting rejects default" >:: test_pt_mint_default;
         "shared_paid_to minting rejects O1" >:: test_pt_mint_o1;
         "shared_paid_to rewarding rejects default" >:: test_pt_reward_default;
         "shared_paid_to rewarding rejects O1" >:: test_pt_reward_o1;
         "shared_signer_count a1+a2 accepts default" >:: test_sc_pair_default;
         "shared_signer_count a1+a2 accepts O1" >:: test_sc_pair_o1;
         "shared_signer_count a1 alone rejects default"
         >:: test_sc_single_default;
         "shared_signer_count a1 alone rejects O1" >:: test_sc_single_o1;
         "shared_signer_count a1+a2+a3 accepts default" >:: test_sc_triple_default;
         "shared_signer_count a3+a1 accepts default"
         >:: test_sc_reversed_pair_default;
         "shared_signer_count a1+a1 rejects default" >:: test_sc_duplicate_default;
         "shared_signer_count a1+a1 rejects O1" >:: test_sc_duplicate_o1;
         "shared_signer_count minting rejects default" >:: test_sc_mint_default;
         "shared_signer_count minting rejects O1" >:: test_sc_mint_o1;
         "shared_signer_count rewarding rejects default"
         >:: test_sc_reward_default;
         "shared_signer_count rewarding rejects O1" >:: test_sc_reward_o1;
       ]

let () = run_test_tt_main suite
