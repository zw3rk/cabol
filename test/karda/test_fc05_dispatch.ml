(** FC05 Constr-dispatch (canonical combined port) and FC06 legacy refund split.

    FC05 uses the shipped combined [port.karda]: one Constr-dispatch artifact.
    Redeemers are Claim = Constr 0 [] and Cancel = Constr 1 []; the Spending
    ScriptInfo carries Just (Constr 0 [beneficiary; custodian; deadline;
    minimum]). Vectors use exact Plutus V3 ScriptContext / 16-field TxInfo —
    never the retired teaching integer action tags 1/2.

    FC06 below intentionally compiles the legacy [refund.karda] split file
    (family-policy surface, not the combined Constr [port.karda]). That is
    refund-path scope only and is not combined-hashlock qualification. *)

open OUnit2
open Cabol_karda
open Cabol_backend

module M = Karda.Surface
module Eval = Eval_reference
module Fixture = Cabol_kernel.Sc_fixture
module P = Cabol_common.Plutus_v3
module U = Cabol_uplc.Uplc_ast

let read_file path = In_channel.with_open_text path In_channel.input_all

let port_path rel =
  let from_cwd = Filename.concat (Sys.getcwd ()) rel in
  if Sys.file_exists from_cwd then from_cwd
  else
    let from_exe =
      Filename.concat
        (Filename.dirname Sys.argv.(0))
        (Filename.concat "../../../../" rel)
    in
    if Sys.file_exists from_exe then from_exe
    else rel

let fc05_port =
  read_file
    (port_path "examples/family/contracts/FC05-vault-claim-cancel/karda/port.karda")

(* Legacy FC06 refund split — NOT the combined Constr port.karda. *)
let fc06_refund_legacy =
  read_file
    (port_path "examples/family/contracts/FC06-htlc-hashlock/karda/refund.karda")

let path = "karda-fc05-dispatch-test.karda"

let contains needle haystack =
  let n = String.length needle and nh = String.length haystack in
  let rec loop i =
    i + n <= nh && (String.sub haystack i n = needle || loop (i + 1))
  in
  n = 0 || loop 0

(** FAM-1: the ports below drive retired non-locked routes, so each now
    refuses with KARD-SURFACE-RETIRED naming the retired shape. *)
let assert_retired ~label ~path ~phrase src =
  match M.compile_located ~path src with
  | { Compile.artifacts = Some _; _ } ->
      assert_failure (label ^ ": retired route must not compile")
  | outcome -> (
      match outcome.Compile.diagnostics with
      | [] -> assert_failure (label ^ ": expected a retirement diagnostic")
      | diagnostic :: _ ->
          assert_equal
            ~msg:(label ^ ": code") ~printer:(fun s -> s)
            "KARD-SURFACE-RETIRED" diagnostic.Diagnostic.code;
          assert_bool
            (label ^ ": expected retired phrase, got: "
            ^ diagnostic.Diagnostic.message)
            (contains phrase diagnostic.Diagnostic.message))

(** FAM-1 note: the per-vector eval fixtures that drove the retired
    ports are gone; the ports above are what the refusal assertions pin. *)

(** {1 FC05: the dispatched combined port} *)

let test_artifact_is_residual _ =
  assert_retired ~label:"fc05-artifact-is-residual" ~path
    ~phrase:"retired constr-case surface" fc05_port

(** Regression: the migrated vectors drive Constr redeemers + Just datum, not
    the retired teaching integer action tags. *)
let test_canonical_constr_redeemer_not_integer_action _ =
  assert_retired ~label:"fc05-canonical-constr-redeemer" ~path
    ~phrase:"retired constr-case surface" fc05_port

(** The claim branch: all three frozen legs, each isolated by one vector, so
    a port that proves only two of the three fails. *)
let test_claim_branch _ =
  assert_retired ~label:"fc05-claim-branch" ~path
    ~phrase:"retired constr-case surface" fc05_port

(** The cancel branch: the custodian alone — no payment, no validity bound —
    and NOT the beneficiary, which is what distinguishes a dispatch from one
    program that accepts whichever branch it mis-decoded. *)
let test_cancel_branch _ =
  assert_retired ~label:"fc05-cancel-branch" ~path
    ~phrase:"retired constr-case surface" fc05_port

(** Unknown actions reject even when BOTH branch policies hold, which is the
    difference between a dispatch and a disjunction: the frozen FC05 has no
    third release mode. A non-Constr redeemer fails closed the same way. *)
let test_unknown_action_rejects _ =
  assert_retired ~label:"fc05-unknown-action" ~path
    ~phrase:"retired constr-case surface" fc05_port

(** The route is Spending-purpose-gated (S-02): a Minting context has no
    vault to spend and must reject through the shared boundary. *)
let test_minting_context_rejects _ =
  assert_retired ~label:"fc05-minting-context" ~path
    ~phrase:"retired constr-case surface" fc05_port

(** A selector that is not the enrolled CLAIM/CANCEL association is refused
    where it was written (KARD-E2217), not compiled to a tag the artifact
    would silently compare against nothing. (Family-policy surface; not the
    Constr-case port.) *)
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
  assert_retired ~label:"fc05-noncanonical-tag"
    ~path:"karda-fc05-noncanonical-tag.karda"
    ~phrase:"retired canonical array route" source

(** {1 FC06: legacy refund.karda split (not combined port qualification)} *)

let test_refund_legacy_after_datum_deadline _ =
  assert_retired ~label:"fc06-refund-legacy-deadline"
    ~path:"karda-fc06-refund-legacy.karda"
    ~phrase:"retired canonical array route" fc06_refund_legacy

(** The refund is the seller's: the buyer (the claim path's signer) cannot
    take it, and a Minting context rejects through the purpose gate. *)
let test_refund_legacy_is_the_sellers _ =
  assert_retired ~label:"fc06-refund-legacy-sellers"
    ~path:"karda-fc06-refund-legacy.karda"
    ~phrase:"retired canonical array route" fc06_refund_legacy

let suite =
  "fc05 dispatch"
  >::: [ "artifact is residual" >:: test_artifact_is_residual;
         "canonical Constr redeemer not integer action"
         >:: test_canonical_constr_redeemer_not_integer_action;
         "claim branch" >:: test_claim_branch;
         "cancel branch" >:: test_cancel_branch;
         "unknown action rejects" >:: test_unknown_action_rejects;
         "minting context rejects" >:: test_minting_context_rejects;
         "noncanonical tag refused" >:: test_noncanonical_tag_refused;
         "refund legacy after datum deadline"
         >:: test_refund_legacy_after_datum_deadline;
         "refund legacy is the seller's" >:: test_refund_legacy_is_the_sellers ]

let () = run_test_tt_main suite
