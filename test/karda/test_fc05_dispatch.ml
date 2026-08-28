(** FC05 action dispatch and FC06 refund — the shipped family ports.

    The FC05 port is ONE program: the integer redeemer selects the claim
    branch (tag 1, "CLAIM") or the cancel branch (tag 2, "CANCEL"), and any
    other tag rejects at the dispatch, so the separate claim/cancel files are
    no longer the only qualification evidence for vault-claim-cancel. The
    FC06 refund port is the hashlock's counterpart: the seller reclaims once
    the validity starts at or after the deadline the locked output's DATUM
    carries — one artifact, every agreement.

    Both compile from the checked-in bytes through [Surface.compile_located],
    the canonical route (parse → family-policy typed check → recogniser →
    shared fragment legs), never a line scanner. *)

open OUnit2
open Cabol_karda

module M = Karda.Surface
module Eval = Cabol_backend.Eval_reference
module Fixture = Cabol_kernel.Sc_fixture

let read_file path = In_channel.with_open_text path In_channel.input_all

let fc05_port =
  read_file
    "../../examples/family/contracts/FC05-vault-claim-cancel/karda/port.karda"

let fc06_refund =
  read_file "../../examples/family/contracts/FC06-htlc-hashlock/karda/refund.karda"

let path = "karda-fc05-dispatch-test.karda"

let artifacts_of (outcome : Cabol_backend.Compile.compile_outcome) =
  match outcome.artifacts with
  | Some arts -> arts
  | None ->
      assert_failure
        ("compile produced no artifacts: "
         ^ String.concat "; "
             (List.map Cabol_backend.Diagnostic.to_string
                outcome.diagnostics))

(* Compile each port exactly once; every vector below evaluates that
   artifact, so a frontend that recompiled per case could not pass by
   constant-folding the branch it was asked about. *)
let fc05_artifact () = artifacts_of (M.compile_located ~path fc05_port)
let fc06_artifact () = artifacts_of (M.compile_located ~path fc06_refund)

let accepts arts ctx =
  let outcome = Eval.evaluate_validator_with_data arts ctx in
  assert_bool
    (Printf.sprintf "expected accept, got: %s" (Eval.string_of_outcome outcome))
    (Eval.is_unit_success outcome)

let rejects arts ctx =
  let outcome = Eval.evaluate_validator_with_data arts ctx in
  assert_bool
    (Printf.sprintf "expected reject, got: %s" (Eval.string_of_outcome outcome))
    (Eval.is_failure outcome)

(* The teaching ABI's integer redeemer: CLAIM=1, CANCEL=2, anything else is
   an unknown action. *)
let claim_tag = 1
let cancel_tag = 2
let unknown_tag = 99

let fc05_context ~action ~signatories ~validity_lower ~output_addrs =
  Fixture.to_script_context_data ~signatories ~validity_lower ~output_addrs
    (Fixture.Spending
       { tx_id = "fc05"; out_index = 0; redeemer_int = action;
         deadline_posix_ms = 1000; lovelace_have = 0; lovelace_need = 0;
         datum_beneficiary = "ben" })

let fc06_context ~deadline ~signatories ~validity_lower =
  Fixture.to_script_context_data ~signatories ~validity_lower
    ~output_addrs:[]
    (Fixture.Spending
       { tx_id = "fc06"; out_index = 0; redeemer_int = 0;
         deadline_posix_ms = deadline; lovelace_have = 0; lovelace_need = 0;
         datum_beneficiary = "ben" })

(* Substitute a raw ScriptContext field 1, for the non-integer-redeemer
   vector: a dispatched program must fail closed on a redeemer it cannot
   decode, not error into an accept. *)
let with_raw_redeemer data = function
  | Cabol_uplc.Uplc_ast.Constr (tag, fields) ->
      Cabol_uplc.Uplc_ast.Constr
        (tag, List.mapi (fun i f -> if i = 1 then data else f) fields)
  | other -> other

(** {1 FC05: the dispatched port} *)

let test_artifact_is_residual _ =
  let arts = fc05_artifact () in
  assert_bool "artifact stamped residual"
    (arts.Cabol_backend.Backend_artifacts.residual_mode
     = Some Cabol_backend.Backend_artifacts.Residual);
  assert_bool "uplc text present"
    (String.length arts.Cabol_backend.Backend_artifacts.uplc_text > 0)

(** The claim branch: all three frozen legs, each isolated by one vector, so
    a port that proves only two of the three fails. *)
let test_claim_branch _ =
  let arts = fc05_artifact () in
  accepts arts
    (fc05_context ~action:claim_tag ~signatories:[ "ben" ] ~validity_lower:1000
       ~output_addrs:[ ("ben", 50) ]);
  rejects arts
    (fc05_context ~action:claim_tag ~signatories:[ "ben" ] ~validity_lower:1000
       ~output_addrs:[ ("ben", 5) ]);
  rejects arts
    (fc05_context ~action:claim_tag ~signatories:[ "ben" ] ~validity_lower:500
       ~output_addrs:[ ("ben", 50) ]);
  rejects arts
    (fc05_context ~action:claim_tag ~signatories:[ "other" ]
       ~validity_lower:1000 ~output_addrs:[ ("ben", 50) ])

(** The cancel branch: the custodian alone — no payment, no validity bound —
    and NOT the beneficiary, which is what distinguishes a dispatch from one
    program that accepts whichever branch it mis-decoded. *)
let test_cancel_branch _ =
  let arts = fc05_artifact () in
  accepts arts
    (fc05_context ~action:cancel_tag ~signatories:[ "cust" ]
       ~validity_lower:0 ~output_addrs:[]);
  rejects arts
    (fc05_context ~action:cancel_tag ~signatories:[ "ben" ] ~validity_lower:0
       ~output_addrs:[]);
  (* The claim policy fully satisfied but the cancel tag selected: the claim
     legs must not leak across the dispatch. *)
  rejects arts
    (fc05_context ~action:cancel_tag ~signatories:[ "ben" ]
       ~validity_lower:1000 ~output_addrs:[ ("ben", 50) ])

(** Unknown actions reject even when BOTH branch policies hold, which is the
    difference between a dispatch and a disjunction: the frozen FC05 has no
    third release mode. A non-integer redeemer fails closed the same way. *)
let test_unknown_action_rejects _ =
  let arts = fc05_artifact () in
  rejects arts
    (fc05_context ~action:unknown_tag
       ~signatories:[ "ben"; "cust" ] ~validity_lower:1000
       ~output_addrs:[ ("ben", 50) ]);
  rejects arts
    (with_raw_redeemer
       (Cabol_uplc.Uplc_ast.B (Bytes.of_string "CLAIM"))
       (fc05_context ~action:claim_tag ~signatories:[ "ben" ]
          ~validity_lower:1000 ~output_addrs:[ ("ben", 50) ]))

(** The route is Spending-purpose-gated (S-02): a Minting context has no
    vault to spend and must reject through the shared boundary. *)
let test_minting_context_rejects _ =
  let arts = fc05_artifact () in
  rejects arts
    (Fixture.to_script_context_data ~signatories:[ "ben" ] ~validity_lower:1000
       (Fixture.Minting
          { currency_symbol = "pol"; redeemer_int = claim_tag;
            lovelace_have = 0; lovelace_need = 0 }))

(** A selector that is not the enrolled CLAIM/CANCEL association is refused
    where it was written (KARD-E2217), not compiled to a tag the artifact
    would silently compare against nothing. *)
let contains needle haystack =
  let n = String.length needle and nh = String.length haystack in
  let rec loop i =
    i + n <= nh && (String.sub haystack i n = needle || loop (i + 1))
  in
  n = 0 || loop 0

let test_noncanonical_tag_refused _ =
  let source =
    String.concat "\n"
      [ "claim_authorized: [\"ben\"]";
        "claim_signed: claim_authorized in tx`signatories";
        "claim_flags: int' claim_signed";
        "claim_count: +/ claim_flags";
        "claim_ok: claim_count >= 1";
        "claim_action: redeemer`action = \"CLAIM\"";
        "claim_branch: claim_action & claim_ok";
        "cancel_authorized: [\"cust\"]";
        "cancel_signed: cancel_authorized in tx`signatories";
        "cancel_flags: int' cancel_signed";
        "cancel_count: +/ cancel_flags";
        "cancel_ok: cancel_count >= 1";
        "cancel_action: redeemer`action = \"CLOSE\"";
        "cancel_branch: cancel_action & cancel_ok";
        "authorized: claim_branch | cancel_branch";
        "require[\"x\"] authorized" ]
  in
  match M.compile_located ~path source with
  | { artifacts = Some _; _ } ->
      assert_failure "non-canonical tag unexpectedly compiled"
  | outcome -> (
      match outcome.diagnostics with
      | diagnostic :: _ ->
          assert_equal ~msg:"code" ~printer:(fun s -> s) "KARD-E2217"
            diagnostic.Cabol_backend.Diagnostic.code;
          assert_bool "message names the offending selector"
            (contains "CLOSE" diagnostic.Cabol_backend.Diagnostic.message);
          (match diagnostic.Cabol_backend.Diagnostic.primary with
           | Some loc ->
               assert_equal ~msg:"located on the selector line"
                 ~printer:string_of_int 13 loc.Cabol_backend.Diagnostic.line_start
           | None -> assert_failure "diagnostic not located")
      | [] -> assert_failure "expected a diagnostic")

(** {1 FC06: the refund port} *)

let test_refund_after_datum_deadline _ =
  let arts = fc06_artifact () in
  (* The seller, after the deadline the datum carries. *)
  accepts arts (fc06_context ~deadline:1000 ~signatories:[ "seller" ] ~validity_lower:2000);
  (* Too early: the same datum, an earlier transaction. *)
  rejects arts (fc06_context ~deadline:1000 ~signatories:[ "seller" ] ~validity_lower:999);
  (* The deadline is read from the datum, so raising it makes the same
     transaction too early and a later one acceptable — one artifact, every
     agreement, which a baked deadline could not do. *)
  rejects arts (fc06_context ~deadline:5000 ~signatories:[ "seller" ] ~validity_lower:2000);
  accepts arts (fc06_context ~deadline:5000 ~signatories:[ "seller" ] ~validity_lower:5000)

(** The refund is the seller's: the buyer (the claim path's signer) cannot
    take it, and a Minting context rejects through the purpose gate. *)
let test_refund_is_the_sellers _ =
  let arts = fc06_artifact () in
  rejects arts (fc06_context ~deadline:1000 ~signatories:[ "buyer" ] ~validity_lower:2000);
  rejects arts
    (Fixture.to_script_context_data ~signatories:[ "seller" ]
       ~validity_lower:2000
       (Fixture.Minting
          { currency_symbol = "pol"; redeemer_int = 0; lovelace_have = 0;
            lovelace_need = 0 }))

let suite =
  "fc05 dispatch" >::: [
    "artifact is residual" >:: test_artifact_is_residual;
    "claim branch" >:: test_claim_branch;
    "cancel branch" >:: test_cancel_branch;
    "unknown action rejects" >:: test_unknown_action_rejects;
    "minting context rejects" >:: test_minting_context_rejects;
    "noncanonical tag refused" >:: test_noncanonical_tag_refused;
    "refund after datum deadline" >:: test_refund_after_datum_deadline;
    "refund is the seller's" >:: test_refund_is_the_sellers;
  ]

let () = run_test_tt_main suite
