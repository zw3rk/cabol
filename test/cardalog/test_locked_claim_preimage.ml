(** G9b (lane 91): the HTLC claim leg on the locked route.

    The claim leg needs one small extension (G9b):
    redeemer_field_bytes/3 reads the redeemer payload as bytes
    through the data_constr_field builtin path, modelled on the
    older route's Datum_bytes redeemer-field read. The head binds
    the opaque redeemer and the htlc_datum/4 match (G9);
    redeemer_constr_tag/2 pins tag 0; redeemer_field_bytes/3 takes
    field 0 as the preimage; sha256_eq/2 (G5) tests it against the
    datum hashlock; tx_signer/2 binds the buyer. ADDENDUM-3
    redeemer-shape strictness applies (a tag-1 refund redeemer or a
    field-less Constr 0 fails the leg fail-closed); ADDENDUM-2
    datum-shape strictness applies to the htlc_datum/4 match.

    Cells: locked accept/reject at default and -O1 through the pinned
    pluc binary; a twin on the enrolled FC06 dispatch (same claim-leg
    rows over the same contexts) with identical verdicts. No library
    change, so the fingerprint stands. *)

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

let constr tag fields = U.Constr (Z.of_int tag, fields)
let bytes text = U.B (Bytes.of_string text)

let seller_key = "ssssssssssssssssssssssssssss"
let buyer_key = "bbbbbbbbbbbbbbbbbbbbbbbbbbbb"

let preimage = "lane91-g9-preimage"
let bad_preimage = "lane91-g9b-wrong-preimage"
let digest = Cabol_common.Sha256.sha256_bytes (Bytes.of_string preimage)

let htlc_datum =
  constr 0 [ bytes seller_key; bytes buyer_key; U.B digest; U.I (Z.of_int 1000) ]

let with_datum datum = function
  | U.Constr (context_tag, [ txinfo; redeemer; U.Constr (info_tag, [ out_ref; _ ]) ])
    ->
      U.Constr
        (context_tag, [ txinfo; redeemer; U.Constr (info_tag, [ out_ref; constr 0 [ datum ] ]) ])
  | _ -> failwith "script context shape"

let base_ctx datum signers =
  let ctx =
    F.to_script_context_data ~signatories:signers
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
  in
  with_datum datum ctx

(* Datum variants; both signer rows carry seller+buyer, the unsigned row
   carries the seller only. *)
let b_good = base_ctx htlc_datum [ seller_key; buyer_key ]
let b_unsigned = base_ctx htlc_datum [ seller_key ]
let b_wrong_tag =
  base_ctx
    (constr 1 [ bytes seller_key; bytes buyer_key; U.B digest; U.I (Z.of_int 1000) ])
    [ seller_key; buyer_key ]
let b_short =
  base_ctx
    (constr 0 [ bytes seller_key; bytes buyer_key; U.B digest ])
    [ seller_key; buyer_key ]

(* Redeemer variants: the claim redeemer is Constr 0 [preimage bytes];
   the refund selector is Constr 1 []. *)
let claim_ok_red = constr 0 [ bytes preimage ]
let claim_bad_red = constr 0 [ bytes bad_preimage ]
let refund_red = constr 1 []
let short_red = constr 0 []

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
  assert_bool (label ^ ": pinned pluc is required")
    (Sys.file_exists pluc_bin);
  match
    Pluc.with_temp_files ~prefix:"clog_claim_" (fun input _output ->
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

let locked_source =
  {|:- module(htlc_claim_probe, [go/1]).
:- use_module(cardano_plutus_v3).
:- use_module(htlc_datum_v1).
:- plutus(v3).
:- export_validator(go/1).
:- traversal_bound(tx_signer/2, signatories_of(1)).
go(script_context(TxInfo, Redeemer, spending_script(_, just(htlc_datum(Seller, Buyer, Hashlock, _Deadline))))) :-
    redeemer_constr_tag(Redeemer, 0),
    redeemer_field_bytes(Redeemer, 0, Preimage),
    sha256_eq(Preimage, Hashlock),
    tx_signer(TxInfo, Buyer).
|}

let compile_locked ?(level = None) ~label source =
  match LL.compile_with ?requested_optimization:level ~filename:"<locked-claim>" source with
  | Error error ->
      assert_failure
        (Printf.sprintf "%s: locked compile refused %s: %s" label error.LL.code
           error.LL.message)
  | Ok lowered -> (
      match lowered.LL.outcome.Compile.artifacts with
      | Some arts -> arts.Arts.uplc_text
      | None -> assert_failure (label ^ ": locked lowering produced no artifacts"))

(* Locked contexts: the datum variant crossed with the redeemer variant. *)
let locked_ctx base redeemer = with_redeemer redeemer base

let test_locked_accept_default _ =
  assert_accept ~label:"locked claim accept default"
    (compile_locked ~label:"default" locked_source)
    (locked_ctx b_good claim_ok_red)

let test_locked_accept_o1 _ =
  assert_accept ~label:"locked claim accept O1"
    (compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
       locked_source)
    (locked_ctx b_good claim_ok_red)

let test_locked_reject_bad_preimage_default _ =
  assert_reject ~label:"locked claim wrong-preimage rejects default"
    (compile_locked ~label:"default" locked_source)
    (locked_ctx b_good claim_bad_red)

let test_locked_reject_bad_preimage_o1 _ =
  assert_reject ~label:"locked claim wrong-preimage rejects O1"
    (compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
       locked_source)
    (locked_ctx b_good claim_bad_red)

let test_locked_reject_unsigned_default _ =
  assert_reject ~label:"locked claim buyer-unsigned rejects default"
    (compile_locked ~label:"default" locked_source)
    (locked_ctx b_unsigned claim_ok_red)

let test_locked_reject_unsigned_o1 _ =
  assert_reject ~label:"locked claim buyer-unsigned rejects O1"
    (compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
       locked_source)
    (locked_ctx b_unsigned claim_ok_red)

let test_locked_reject_refund_tag_default _ =
  assert_reject ~label:"locked claim refund-tag redeemer rejects default"
    (compile_locked ~label:"default" locked_source)
    (locked_ctx b_good refund_red)

let test_locked_reject_refund_tag_o1 _ =
  assert_reject ~label:"locked claim refund-tag redeemer rejects O1"
    (compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
       locked_source)
    (locked_ctx b_good refund_red)

let test_locked_reject_short_red_default _ =
  assert_reject ~label:"locked claim short redeemer rejects default"
    (compile_locked ~label:"default" locked_source)
    (locked_ctx b_good short_red)

let test_locked_reject_short_red_o1 _ =
  assert_reject ~label:"locked claim short redeemer rejects O1"
    (compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
       locked_source)
    (locked_ctx b_good short_red)

let test_locked_reject_wrong_tag_default _ =
  assert_reject ~label:"locked claim wrong-tag datum rejects default"
    (compile_locked ~label:"default" locked_source)
    (locked_ctx b_wrong_tag claim_ok_red)

let test_locked_reject_wrong_tag_o1 _ =
  assert_reject ~label:"locked claim wrong-tag datum rejects O1"
    (compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
       locked_source)
    (locked_ctx b_wrong_tag claim_ok_red)

let test_locked_reject_short_datum_default _ =
  assert_reject ~label:"locked claim short datum rejects default"
    (compile_locked ~label:"default" locked_source)
    (locked_ctx b_short claim_ok_red)

let test_locked_reject_short_datum_o1 _ =
  assert_reject ~label:"locked claim short datum rejects O1"
    (compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
       locked_source)
    (locked_ctx b_short claim_ok_red)

(** {1 Older-route twin (the enrolled FC06 dispatch)} *)

(* The dispatch claim leg decides the same rows (signers, datum shape,
   preimage/digest) over the same contexts; verdicts must agree. *)
let project_root =
  let rec loop directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then directory
    else
      let parent = Filename.dirname directory in
      if parent = directory then failwith "could not find project root"
      else loop parent
  in
  loop (Sys.getcwd ())

let read_file path = In_channel.with_open_bin path In_channel.input_all

let fc06_dispatch_path =
  Filename.concat project_root
    (Filename.concat "examples"
       (Filename.concat "family"
          (Filename.concat "contracts"
             (Filename.concat "FC06-htlc-hashlock" (Filename.concat "cardalog" "dispatch.clog")))))

let compile_older ~label source =
  match Cabol_cardalog.Surface.compile ~name:label source with
  | out -> (
      match out.Compile.artifacts with
      | Some arts -> arts.Arts.uplc_text
      | None ->
          assert_failure
            (label ^ ": older route refused: "
            ^ String.concat "; "
                (List.map Cabol_backend.Diagnostic.to_string out.Compile.diagnostics)))

let test_twin_accept _ =
  assert_accept ~label:"older twin claim accept"
    (compile_older ~label:"twin" (read_file fc06_dispatch_path))
    (locked_ctx b_good claim_ok_red)

let test_twin_reject_bad_preimage _ =
  assert_reject ~label:"older twin claim wrong-preimage rejects"
    (compile_older ~label:"twin" (read_file fc06_dispatch_path))
    (locked_ctx b_good claim_bad_red)

let test_twin_reject_unsigned _ =
  assert_reject ~label:"older twin claim buyer-unsigned rejects"
    (compile_older ~label:"twin" (read_file fc06_dispatch_path))
    (locked_ctx b_unsigned claim_ok_red)

let test_twin_reject_wrong_tag _ =
  assert_reject ~label:"older twin claim wrong-tag datum rejects"
    (compile_older ~label:"twin" (read_file fc06_dispatch_path))
    (locked_ctx b_wrong_tag claim_ok_red)

let test_twin_reject_short_datum _ =
  assert_reject ~label:"older twin claim short datum rejects"
    (compile_older ~label:"twin" (read_file fc06_dispatch_path))
    (locked_ctx b_short claim_ok_red)

let suite =
  "locked-claim-preimage"
  >::: [
         "locked accept default" >:: test_locked_accept_default;
         "locked accept O1" >:: test_locked_accept_o1;
         "locked wrong-preimage rejects default" >:: test_locked_reject_bad_preimage_default;
         "locked wrong-preimage rejects O1" >:: test_locked_reject_bad_preimage_o1;
         "locked buyer-unsigned rejects default" >:: test_locked_reject_unsigned_default;
         "locked buyer-unsigned rejects O1" >:: test_locked_reject_unsigned_o1;
         "locked refund-tag redeemer rejects default"
         >:: test_locked_reject_refund_tag_default;
         "locked refund-tag redeemer rejects O1" >:: test_locked_reject_refund_tag_o1;
         "locked short redeemer rejects default" >:: test_locked_reject_short_red_default;
         "locked short redeemer rejects O1" >:: test_locked_reject_short_red_o1;
         "locked wrong-tag datum rejects default" >:: test_locked_reject_wrong_tag_default;
         "locked wrong-tag datum rejects O1" >:: test_locked_reject_wrong_tag_o1;
         "locked short datum rejects default" >:: test_locked_reject_short_datum_default;
         "locked short datum rejects O1" >:: test_locked_reject_short_datum_o1;
         "older twin accept" >:: test_twin_accept;
         "older twin wrong-preimage rejects" >:: test_twin_reject_bad_preimage;
         "older twin buyer-unsigned rejects" >:: test_twin_reject_unsigned;
         "older twin wrong-tag datum rejects" >:: test_twin_reject_wrong_tag;
         "older twin short datum rejects" >:: test_twin_reject_short_datum;
       ]

let () = run_test_tt_main suite
