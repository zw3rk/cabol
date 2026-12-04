(** G9 (lane 91): the htlc_datum_v1 schema module on the locked route.

    The locked schema gains `htlc_datum/4` over `htlc_datum_v1`
    (seller/buyer as payment_key_hash, hashlock digest as string,
    deadline as integer, Constr 0 with exactly four fields — the
    family's FC06 datum shape). Typed seller/buyer fields enforce the
    FAM-2 key discipline at the datum match; a wrong tag or field
    count fails the match fail-closed (datum-shape strictness,
    ADDENDUM 2).

    Cells: locked accept/reject at default and -O1 through the pinned
    pluc binary; a twin on the enrolled FC06 dispatch (same claim-leg
    rows over the same contexts, preimage redeemer) with identical
    verdicts; check-time refusals (E3010 field conflict, wrong-arity
    head). The full claim leg (sha256 over the redeemer preimage)
    needs G9b and lands there; the refund leg (seller + deadline)
    lands with the FC06 dispatch rewrite. Every locked reject carries
    its kind pin (N9: the script error term). *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module F = Cabol_kernel.Sc_fixture
module Pluc = Cabol_backend.Pluc_process
module LL = Cabol_cardalog.Locked_lower
module Compile = Cabol_backend.Compile
module Arts = Cabol_backend.Backend_artifacts

(* The only evaluator (common rules): pinned store path, not PATH. *)
let pluc_bin = "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"

let constr tag fields = U.Constr (Z.of_int tag, fields)
let bytes text = U.B (Bytes.of_string text)

let seller_key = "ssssssssssssssssssssssssssss"
let buyer_key = "bbbbbbbbbbbbbbbbbbbbbbbbbbbb"

let preimage = "lane91-g9-preimage"
let digest = Cabol_common.Sha256.sha256_bytes (Bytes.of_string preimage)

let htlc_datum =
  constr 0 [ bytes seller_key; bytes buyer_key; U.B digest; U.I (Z.of_int 1000) ]

let with_datum datum = function
  | U.Constr (context_tag, [ txinfo; redeemer; U.Constr (info_tag, [ out_ref; _ ]) ])
    ->
      U.Constr
        (context_tag, [ txinfo; redeemer; U.Constr (info_tag, [ out_ref; constr 0 [ datum ] ]) ])
  | _ -> failwith "script context shape"

let ctx_with_datum_and_signers datum signers =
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

(* The accept context carries both signers; the buyer-unsigned row
   carries only the seller. *)
let good_ctx = ctx_with_datum_and_signers htlc_datum [ seller_key; buyer_key ]
let unsigned_ctx = ctx_with_datum_and_signers htlc_datum [ seller_key ]
let wrong_tag_ctx =
  ctx_with_datum_and_signers
    (constr 1 [ bytes seller_key; bytes buyer_key; U.B digest; U.I (Z.of_int 1000) ])
    [ seller_key; buyer_key ]
let short_ctx =
  ctx_with_datum_and_signers
    (constr 0 [ bytes seller_key; bytes buyer_key; U.B digest ])
    [ seller_key; buyer_key ]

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
    Pluc.with_temp_files ~prefix:"clog_htlc_" (fun input _output ->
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

(* N9 (lane 91 r7): a named check fires the script error term (the
   fail-closed miss mechanism on the locked route, probed per cell);
   a builtin fault never carries the error term. *)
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
  {|:- module(htlc_probe, [go/1]).
:- use_module(cardano_plutus_v3).
:- use_module(htlc_datum_v1).
:- plutus(v3).
:- export_validator(go/1).
:- traversal_bound(tx_signer/2, signatories_of(1)).
go(script_context(TxInfo, _, spending_script(_, just(htlc_datum(Seller, Buyer, _Hashlock, _Deadline))))) :-
    tx_signer(TxInfo, Seller),
    tx_signer(TxInfo, Buyer).
|}

let compile_locked ?(level = None) ~label source =
  match LL.compile_with ?requested_optimization:level ~filename:"<locked-htlc>" source with
  | Error error ->
      assert_failure
        (Printf.sprintf "%s: locked compile refused %s: %s" label error.LL.code
           error.LL.message)
  | Ok lowered -> (
      match lowered.LL.outcome.Compile.artifacts with
      | Some arts -> arts.Arts.uplc_text
      | None -> assert_failure (label ^ ": locked lowering produced no artifacts"))

let test_locked_accept_default _ =
  assert_accept ~label:"locked htlc accept default"
    (compile_locked ~label:"default" locked_source)
    good_ctx

let test_locked_accept_o1 _ =
  assert_accept ~label:"locked htlc accept O1"
    (compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
       locked_source)
    good_ctx

let test_locked_reject_unsigned_default _ =
  assert_check ~label:"locked htlc buyer-unsigned rejects default"
    (compile_locked ~label:"default" locked_source)
    unsigned_ctx

let test_locked_reject_unsigned_o1 _ =
  assert_check ~label:"locked htlc buyer-unsigned rejects O1"
    (compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
       locked_source)
    unsigned_ctx

let test_locked_reject_wrong_tag_default _ =
  assert_check ~label:"locked htlc wrong-tag datum rejects default"
    (compile_locked ~label:"default" locked_source)
    wrong_tag_ctx

let test_locked_reject_wrong_tag_o1 _ =
  assert_check ~label:"locked htlc wrong-tag datum rejects O1"
    (compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
       locked_source)
    wrong_tag_ctx

let test_locked_reject_short_default _ =
  assert_check ~label:"locked htlc short datum rejects default"
    (compile_locked ~label:"default" locked_source)
    short_ctx

let test_locked_reject_short_o1 _ =
  assert_check ~label:"locked htlc short datum rejects O1"
    (compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
       locked_source)
    short_ctx

(** {1 Older-route twin (the pre-rewrite FC06 dispatch)} *)

(* The shipped dispatch.clog is a locked module since the FAM-1 Item-4
   rewrite; the twin cells run on this byte-identical pre-rewrite
   program (md5 6b20d97d8b02fb33e9bab14689b80d64, verified against the
   HEAD blob) on the older public route until parity. Its claim leg
   decides the same rows (signers, datum shape, preimage/digest) over
   the same contexts, with a Constr-0 preimage redeemer. *)
let legacy_fc06_dispatch =
  "% FC06 HTLC — one Constr claim/refund Horn program (marker: selected_claim/selected_refund).\n"
  ^ "% Redeemer: Constr 0 [preimage bytes] Claim, Constr 1 [] Refund. Spending Just-datum:\n"
  ^ "% Constr 0 [seller bytes, buyer bytes, hashlock bytes, deadline int].\n"
  ^ "% Claim: sha2_256(preimage)=hashlock and buyer signed. Refund: lower > deadline and seller signed.\n"
  ^ "pred tx_signatory(payment_key_hash::out) is nondet.\n"
  ^ "pred tx_redeemer_constr(integer::out) is semidet.\n"
  ^ "pred claim_tag(integer::in) is semidet.\n"
  ^ "pred refund_tag(integer::in) is semidet.\n"
  ^ "pred claim_preimage(string::out) is semidet.\n"
  ^ "pred htlc_datum(payment_key_hash::out, payment_key_hash::out, string::out, integer::out) is semidet.\n"
  ^ "pred tx_validity_strict_after(integer::in) is semidet.\n"
  ^ "pred sha256_eq(string::in, string::in) is semidet.\n"
  ^ "pred selected_claim(integer::out) is semidet.\n"
  ^ "pred selected_refund(integer::out) is semidet.\n"
  ^ "pred fc06_claim(payment_key_hash::out) is semidet.\n"
  ^ "pred fc06_refund(payment_key_hash::out) is semidet.\n"
  ^ "\n"
  ^ "claim_tag(0).\n"
  ^ "refund_tag(1).\n"
  ^ "\n"
  ^ "selected_claim(Action) :- tx_redeemer_constr(Action), claim_tag(Action).\n"
  ^ "selected_refund(Action) :- tx_redeemer_constr(Action), refund_tag(Action).\n"
  ^ "fc06_claim(Buyer) :- selected_claim(Action), claim_preimage(Preimage), htlc_datum(Seller, Buyer, Hashlock, Deadline), sha256_eq(Preimage, Hashlock), tx_signatory(Buyer).\n"
  ^ "fc06_refund(Seller) :- selected_refund(Action), htlc_datum(Seller, Buyer, Hashlock, Deadline), tx_signatory(Seller), tx_validity_strict_after(Deadline).\n"

let claim_redeemer = constr 0 [ bytes preimage ]

let with_redeemer redeemer = function
  | U.Constr (tag, [ txinfo; _; info ]) -> U.Constr (tag, [ txinfo; redeemer; info ])
  | _ -> failwith "script context shape"

let twin_ctx ctx = with_redeemer claim_redeemer ctx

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
  assert_accept ~label:"older twin htlc accept"
    (compile_older ~label:"twin" legacy_fc06_dispatch)
    (twin_ctx good_ctx)

let test_twin_reject_unsigned _ =
  assert_reject ~label:"older twin htlc buyer-unsigned rejects"
    (compile_older ~label:"twin" legacy_fc06_dispatch)
    (twin_ctx unsigned_ctx)

let test_twin_reject_wrong_tag _ =
  assert_reject ~label:"older twin htlc wrong-tag datum rejects"
    (compile_older ~label:"twin" legacy_fc06_dispatch)
    (twin_ctx wrong_tag_ctx)

let test_twin_reject_short _ =
  assert_reject ~label:"older twin htlc short datum rejects"
    (compile_older ~label:"twin" legacy_fc06_dispatch)
    (twin_ctx short_ctx)

(** {1 Check-time refusals} *)

let header =
  {|:- module(htlc_cells, [go/1]).
:- use_module(cardano_plutus_v3).
:- use_module(htlc_datum_v1).
:- plutus(v3).
:- export_validator(go/1).
:- traversal_bound(tx_signer/2, signatories_of(1)).
|}

let refusal_code ~label source =
  match LL.compile_with ~filename:"<locked-htlc>" source with
  | Ok _ -> assert_failure (label ^ ": expected a refusal, compiled instead")
  | Error error -> error.LL.code

let test_field_conflict_refused _ =
  (* Field 1 is a payment_key_hash: using it as an integer conflicts. *)
  let source =
    header
    ^ {|go(script_context(TxInfo, _, spending_script(_, just(htlc_datum(Seller, Buyer, _H, _D))))) :-
    tx_signer(TxInfo, Buyer),
    tx_validity_start(TxInfo, From),
    From >= Seller.
|}
  in
  assert_equal ~msg:"seller as integer" ~printer:(fun s -> s) "CLOG-E3010"
    (refusal_code ~label:"conflict" source)

let test_wrong_arity_refused _ =
  (* htlc_datum/2 is not declared: check keeps the pre-library
     inference (the CU-041/CU-164 corpus posture, as for
     vesting_datum/3) and the lowerer refuses the unknown head shape
     (E3103, same family as the G6 atom refusals). *)
  let source =
    header
    ^ {|go(script_context(TxInfo, _, spending_script(_, just(htlc_datum(Seller, Buyer))))) :-
    tx_signer(TxInfo, Buyer),
    tx_signer(TxInfo, Seller).
|}
  in
  assert_equal ~msg:"htlc_datum/2" ~printer:(fun s -> s) "CLOG-E3103"
    (refusal_code ~label:"arity" source)

let suite =
  "locked-htlc-datum"
  >::: [
         "locked accept default" >:: test_locked_accept_default;
         "locked accept O1" >:: test_locked_accept_o1;
         "locked buyer-unsigned rejects default" >:: test_locked_reject_unsigned_default;
         "locked buyer-unsigned rejects O1" >:: test_locked_reject_unsigned_o1;
         "locked wrong-tag rejects default" >:: test_locked_reject_wrong_tag_default;
         "locked wrong-tag rejects O1" >:: test_locked_reject_wrong_tag_o1;
         "locked short datum rejects default" >:: test_locked_reject_short_default;
         "locked short datum rejects O1" >:: test_locked_reject_short_o1;
         "older twin accept" >:: test_twin_accept;
         "older twin buyer-unsigned rejects" >:: test_twin_reject_unsigned;
         "older twin wrong-tag rejects" >:: test_twin_reject_wrong_tag;
         "older twin short datum rejects" >:: test_twin_reject_short;
         "seller-as-integer refused E3010" >:: test_field_conflict_refused;
         "htlc_datum/2 refused E3103" >:: test_wrong_arity_refused;
       ]

let () = run_test_tt_main suite
