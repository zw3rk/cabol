(** Lane 94 r27 B2: the FC06 claim is a faithful port of the older-route
    original, not a different contract.

    The locked module
    (examples/family/contracts/FC06-htlc-hashlock/cardalog/claim.clog)
    keeps the original's policy: a Spending-only program over the RAW
    redeemer bytes (redeemer_as_bytes/2), sha256 of the live bytes
    against the deployed hashlock, and the enrolled buyer signing. The
    buyer stays a frozen source fact (spellable pkh/1); the 32-byte
    digest has no locked literal spelling, so it is the declared
    deployment parameter hashlock/1 bound from claim.params.json
    (SUB-PARAM-1; the sidecar pins sha256("open-sesame"), the
    d7ecdf25… value the original froze — asserted below).

    Each cell compiles the ENROLLED files from disk (source + sidecar),
    applies the sidecar, and evaluates the applied instance through the
    pinned pluc binary at default and -O1. Verdicts match the
    BASE-compiled original on original-shaped data: the original's
    three accepts accept; every original reject (wrong preimage,
    unsigned, digest-as-preimage, Constr-0 attacker redeemers against
    attacker- or buyer-chosen datum locks, Minting purpose) rejects. *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module F = Cabol_kernel.Sc_fixture
module Pluc = Cabol_backend.Pluc_process
module LL = Cabol_cardalog.Locked_lower
module Compile = Cabol_backend.Compile
module A = Cabol_backend.Apply_params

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

let claim_dir =
  Filename.concat project_root
    (Filename.concat
       (Filename.concat "examples"
          (Filename.concat "family"
             (Filename.concat "contracts"
                (Filename.concat "FC06-htlc-hashlock" "cardalog"))))
       "")

let enrolled name = read_file (Filename.concat claim_dir name)

let constr tag fields = U.Constr (Z.of_int tag, fields)
let bytes s = U.B (Bytes.of_string s)

(* The deployed digest is sha256("open-sesame"): the exact 32 bytes the
   retired original froze in its hashlock fact. *)
let frozen_hex = "d7ecdf25eaf3deba0f2628771dbdd22d4138ab6cf38f91ed02a2ca0dec7c8ab7"

let key_of_hex hex =
  Bytes.init (String.length hex / 2) (fun i ->
      Char.chr (int_of_string ("0x" ^ String.sub hex (i * 2) 2)))
  |> Bytes.to_string

let buyer_key = key_of_hex "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b"
let alice_key = "alice" ^ String.make 23 '_'
let attacker_key = String.make 28 'e'
let cust_key = String.make 28 'c'

let preimage = "open-sesame"
let bad_preimage = "open-sesame?"
let attacker_preimage = "attacker"

let digest_hex text =
  let digest = Cabol_common.Sha256.sha256_bytes (Bytes.of_string text) in
  let hex_of bytes =
    let hex = Buffer.create (2 * Bytes.length bytes) in
    Bytes.iter
      (fun c ->
        Buffer.add_char hex "0123456789abcdef".[Char.code c lsr 4];
        Buffer.add_char hex "0123456789abcdef".[Char.code c land 15])
      bytes;
    Buffer.contents hex
  in
  hex_of digest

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

let htlc_datum seller buyer hashlock =
  constr 0 [ bytes seller; bytes buyer; U.B hashlock; U.I (Z.of_int 100) ]

let with_redeemer_data redeemer = function
  | U.Constr (tag, [ txinfo; _; info ]) ->
      U.Constr (tag, [ txinfo; redeemer; info ])
  | _ -> failwith "script context shape"

let with_datum_data datum = function
  | U.Constr (context_tag, [ txinfo; redeemer; U.Constr (info_tag, [ out_ref; _ ]) ]) ->
      U.Constr (context_tag, [ txinfo; redeemer; U.Constr (info_tag, [ out_ref; datum ]) ])
  | _ -> failwith "script context shape"

(* Spending context with an explicit redeemer datum and an explicit
   datum option: [None] (no datum), or [Some d] (Just d). *)
let spend_ctx_data ?(signatories = []) redeemer datum_opt =
  let base = F.to_script_context_data ~signatories spending_fixture in
  let datum =
    match datum_opt with
    | None -> constr 1 []
    | Some d -> constr 0 [ d ]
  in
  with_datum_data datum (with_redeemer_data redeemer base)

(* Raw-bytes redeemer spelling (the original's wire shape). *)
let spend_ctx ?(signatories = []) redeemer datum_opt =
  spend_ctx_data ~signatories (U.B (Bytes.of_string redeemer)) datum_opt

let mint_ctx ?(signatories = []) redeemer =
  let base =
    F.to_script_context_data ~signatories
      (F.Minting
         {
           currency_symbol = String.make 28 'd';
           redeemer_int = 0;
           lovelace_have = 0;
           lovelace_need = 0;
         })
  in
  (match base with
  | U.Constr (tag, [ txinfo; _; info ]) ->
      U.Constr (tag, [ txinfo; U.B (Bytes.of_string redeemer); info ])
  | _ -> failwith "script context shape")

let reward_ctx ?(signatories = []) redeemer =
  let base = spend_ctx ~signatories redeemer None in
  (match base with
  | U.Constr (context_tag, [ txinfo; red; U.Constr _ ]) ->
      U.Constr
        (context_tag,
         [ txinfo; red; constr 2 [ constr 1 [ U.B (Bytes.of_string (String.make 28 'd')) ] ] ])
  | _ -> failwith "script context shape")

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
    Pluc.with_temp_files ~prefix:"clog_fc06_" (fun input _output ->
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

let assert_reject ~label program data =
  let result = pluc_run ~label program data in
  let output = pluc_blob result in
  assert_bool
    (Printf.sprintf "%s: expected rejection, output %s" label
       (String.escaped output))
    (result.Pluc.status <> Pluc.Exited 0
    && not (contains_sub ~sub:"(con unit ())" output))

let o1 = Some Cabol_common.Optimization_level.O1

let bind_sidecar ~declared text =
  match A.parse_and_bind ~declared ~path:"<fc06-sidecar>" ~text with
  | Ok params -> params
  | Error diagnostics ->
      assert_failure
        ("fc06 sidecar bind failed: "
        ^ String.concat "; "
            (List.map Cabol_backend.Diagnostic.to_string diagnostics))

let compile_applied ?(level = None) ~label source sidecar =
  match
    LL.compile_with ?requested_optimization:level
      ~script_params:(bind_sidecar ~declared:[ "hashlock" ] sidecar)
      ~filename:"fc06-claim.clog" source
  with
  | Error error ->
      assert_failure
        (Printf.sprintf "%s: locked compile refused %s: %s" label error.LL.code
           error.LL.message)
  | Ok lowered -> (
      match lowered.LL.outcome.Compile.artifacts with
      | Some arts -> arts.Cabol_backend.Backend_artifacts.uplc_text
      | None -> assert_failure (label ^ ": locked lowering produced no artifacts"))

let source = enrolled "claim.clog"
let sidecar = enrolled "claim.params.json"

let program_default = compile_applied ~label:"default" source sidecar
let program_o1 = compile_applied ~level:o1 ~label:"o1" source sidecar

let digest = Cabol_common.Sha256.sha256_bytes (Bytes.of_string preimage)
let attacker_digest =
  Cabol_common.Sha256.sha256_bytes (Bytes.of_string attacker_preimage)

let no_datum = None
let just_int = Some (U.I Z.zero)
let htlc_datum_frozen = Some (htlc_datum cust_key buyer_key digest)

(* The original's rows, on the original's wire shapes. *)
let test_digest_provenance _ =
  assert_equal ~msg:"deployed digest is sha256(open-sesame)" frozen_hex
    (digest_hex preimage)

let test_orig_ok_default _ =
  assert_accept ~label:"fc06 original accept default"
    program_default
    (spend_ctx ~signatories:[ buyer_key ] preimage no_datum)

let test_orig_ok_o1 _ =
  assert_accept ~label:"fc06 original accept O1"
    program_o1
    (spend_ctx ~signatories:[ buyer_key ] preimage no_datum)

let test_orig_ok_just_default _ =
  assert_accept ~label:"fc06 Just-datum accept default"
    program_default
    (spend_ctx ~signatories:[ buyer_key ] preimage just_int)

let test_orig_ok_just_o1 _ =
  assert_accept ~label:"fc06 Just-datum accept O1"
    program_o1
    (spend_ctx ~signatories:[ buyer_key ] preimage just_int)

let test_orig_ok_htlc_datum_default _ =
  assert_accept ~label:"fc06 HTLC-datum accept default"
    program_default
    (spend_ctx ~signatories:[ buyer_key ] preimage htlc_datum_frozen)

let test_orig_ok_htlc_datum_o1 _ =
  assert_accept ~label:"fc06 HTLC-datum accept O1"
    program_o1
    (spend_ctx ~signatories:[ buyer_key ] preimage htlc_datum_frozen)

let test_bad_preimage_default _ =
  assert_reject ~label:"fc06 wrong preimage rejects default"
    program_default
    (spend_ctx ~signatories:[ buyer_key ] bad_preimage no_datum)

let test_bad_preimage_o1 _ =
  assert_reject ~label:"fc06 wrong preimage rejects O1"
    program_o1
    (spend_ctx ~signatories:[ buyer_key ] bad_preimage no_datum)

let test_unsigned_default _ =
  assert_reject ~label:"fc06 unsigned rejects default"
    program_default
    (spend_ctx ~signatories:[ alice_key ] preimage no_datum)

let test_unsigned_o1 _ =
  assert_reject ~label:"fc06 unsigned rejects O1"
    program_o1
    (spend_ctx ~signatories:[ alice_key ] preimage no_datum)

let test_digest_as_preimage_default _ =
  assert_reject ~label:"fc06 digest-as-preimage rejects default"
    program_default
    (spend_ctx_data ~signatories:[ buyer_key ] (U.B digest) no_datum)

let test_digest_as_preimage_o1 _ =
  assert_reject ~label:"fc06 digest-as-preimage rejects O1"
    program_o1
    (spend_ctx_data ~signatories:[ buyer_key ] (U.B digest) no_datum)

(* The r25 rewrite's contract: Constr-0 redeemers against datum-carried
   locks. Every one rejects here, exactly as on the original. *)
let claim_red pre = constr 0 [ bytes pre ]

let test_constr_same_parties_default _ =
  assert_reject ~label:"fc06 Constr-0 same-parties rejects default"
    program_default
    (spend_ctx_data ~signatories:[ buyer_key ] (claim_red preimage)
       htlc_datum_frozen)

let test_constr_same_parties_o1 _ =
  assert_reject ~label:"fc06 Constr-0 same-parties rejects O1"
    program_o1
    (spend_ctx_data ~signatories:[ buyer_key ] (claim_red preimage)
       htlc_datum_frozen)

let test_constr_attacker_datum_default _ =
  assert_reject ~label:"fc06 Constr-0 attacker-datum rejects default"
    program_default
    (spend_ctx_data ~signatories:[ attacker_key ]
       (claim_red attacker_preimage)
       (Some (htlc_datum cust_key attacker_key attacker_digest)))

let test_constr_attacker_datum_o1 _ =
  assert_reject ~label:"fc06 Constr-0 attacker-datum rejects O1"
    program_o1
    (spend_ctx_data ~signatories:[ attacker_key ]
       (claim_red attacker_preimage)
       (Some (htlc_datum cust_key attacker_key attacker_digest)))

let test_constr_buyer_otherlock_default _ =
  assert_reject ~label:"fc06 Constr-0 buyer-otherlock rejects default"
    program_default
    (spend_ctx_data ~signatories:[ buyer_key ]
       (claim_red attacker_preimage)
       (Some (htlc_datum cust_key buyer_key attacker_digest)))

let test_constr_buyer_otherlock_o1 _ =
  assert_reject ~label:"fc06 Constr-0 buyer-otherlock rejects O1"
    program_o1
    (spend_ctx_data ~signatories:[ buyer_key ]
       (claim_red attacker_preimage)
       (Some (htlc_datum cust_key buyer_key attacker_digest)))

let test_constr_bad_preimage_default _ =
  assert_reject ~label:"fc06 Constr-0 bad-preimage rejects default"
    program_default
    (spend_ctx_data ~signatories:[ buyer_key ] (claim_red bad_preimage)
       htlc_datum_frozen)

let test_constr_bad_preimage_o1 _ =
  assert_reject ~label:"fc06 Constr-0 bad-preimage rejects O1"
    program_o1
    (spend_ctx_data ~signatories:[ buyer_key ] (claim_red bad_preimage)
       htlc_datum_frozen)

(* The purpose gate: the original rejects non-Spending purposes. *)
let test_minting_default _ =
  assert_reject ~label:"fc06 Minting rejects default"
    program_default
    (mint_ctx ~signatories:[ buyer_key ] preimage)

let test_minting_o1 _ =
  assert_reject ~label:"fc06 Minting rejects O1"
    program_o1
    (mint_ctx ~signatories:[ buyer_key ] preimage)

let test_rewarding_default _ =
  assert_reject ~label:"fc06 Rewarding rejects default"
    program_default
    (reward_ctx ~signatories:[ buyer_key ] preimage)

let test_rewarding_o1 _ =
  assert_reject ~label:"fc06 Rewarding rejects O1"
    program_o1
    (reward_ctx ~signatories:[ buyer_key ] preimage)

let suite =
  "fc06-claim-faithful"
  >::: [
         "digest-provenance" >:: test_digest_provenance;
         "original-accept default" >:: test_orig_ok_default;
         "original-accept O1" >:: test_orig_ok_o1;
         "just-datum-accept default" >:: test_orig_ok_just_default;
         "just-datum-accept O1" >:: test_orig_ok_just_o1;
         "htlc-datum-accept default" >:: test_orig_ok_htlc_datum_default;
         "htlc-datum-accept O1" >:: test_orig_ok_htlc_datum_o1;
         "bad-preimage default" >:: test_bad_preimage_default;
         "bad-preimage O1" >:: test_bad_preimage_o1;
         "unsigned default" >:: test_unsigned_default;
         "unsigned O1" >:: test_unsigned_o1;
         "digest-as-preimage default" >:: test_digest_as_preimage_default;
         "digest-as-preimage O1" >:: test_digest_as_preimage_o1;
         "constr-same-parties default" >:: test_constr_same_parties_default;
         "constr-same-parties O1" >:: test_constr_same_parties_o1;
         "constr-attacker-datum default"
         >:: test_constr_attacker_datum_default;
         "constr-attacker-datum O1" >:: test_constr_attacker_datum_o1;
         "constr-buyer-otherlock default"
         >:: test_constr_buyer_otherlock_default;
         "constr-buyer-otherlock O1" >:: test_constr_buyer_otherlock_o1;
         "constr-bad-preimage default" >:: test_constr_bad_preimage_default;
         "constr-bad-preimage O1" >:: test_constr_bad_preimage_o1;
         "minting default" >:: test_minting_default;
         "minting O1" >:: test_minting_o1;
         "rewarding default" >:: test_rewarding_default;
         "rewarding O1" >:: test_rewarding_o1;
       ]

let () = run_test_tt_main suite
