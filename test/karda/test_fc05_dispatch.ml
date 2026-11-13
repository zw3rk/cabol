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

let artifacts_of (outcome : Compile.compile_outcome) =
  match outcome.artifacts with
  | Some arts -> arts
  | None ->
      assert_failure
        ("compile produced no artifacts: "
         ^ String.concat "; "
             (List.map Diagnostic.to_string outcome.diagnostics))

(* Compile each port exactly once; every vector below evaluates that
   artifact, so a frontend that recompiled per case could not pass by
   constant-folding the branch it was asked about. *)
let fc05_artifact () = artifacts_of (M.compile_located ~path fc05_port)

let fc06_refund_legacy_artifact () =
  artifacts_of (M.compile_located ~path:"karda-fc06-refund-legacy.karda"
                  fc06_refund_legacy)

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

let data_i n = U.I (Z.of_int n)
let data_constr tag fields = U.Constr (Z.of_int tag, fields)

let pkh_string label =
  let raw =
    Digestif.SHA256.to_raw_string (Digestif.SHA256.digest_string label)
  in
  String.sub raw 0 28

let just_datum datum = data_constr P.Maybe.just_tag [ datum ]

let spending_script_info datum =
  data_constr P.ScriptInfo.spending_tag
    [ data_constr 0 [ U.B (Bytes.of_string (String.make 32 't')); data_i 0 ];
      just_datum datum ]

let output ~pkh ~lovelace =
  Fixture.data_teaching_txout ~address:pkh ~lovelace ()

let with_redeemer_and_script_info ~redeemer ~script_info = function
  | U.Constr (tag, [ txinfo; _; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | _ ->
      assert_failure
        "expected ScriptContext Constr [TxInfo; Redeemer; ScriptInfo]"

let with_outputs outputs = function
  | U.Constr (tag, [ U.Constr (ti_tag, fields); redeemer; script_info ])
    when List.length fields = 16 ->
      let fields =
        List.mapi
          (fun index field ->
            if index = P.TxInfo.outputs then U.DataList outputs else field)
          fields
      in
      U.Constr (tag, [ U.Constr (ti_tag, fields); redeemer; script_info ])
  | _ -> assert_failure "expected ScriptContext with 16-field TxInfo"

(* Canonical FC05 datum / redeemers. *)
let claim_redeemer = data_constr 0 []
let cancel_redeemer = data_constr 1 []
let unknown_redeemer = data_constr 99 []

let vault_datum ~ben ~cust ~deadline ~minimum =
  data_constr 0
    [ U.B (Bytes.of_string ben); U.B (Bytes.of_string cust); data_i deadline;
      data_i minimum ]

let fc05_ctx ~redeemer ~ben ~cust ~deadline ~minimum ~signatories ~lower ~outputs =
  let datum = vault_datum ~ben ~cust ~deadline ~minimum in
  let base =
    Fixture.to_script_context_data ~signatories ~validity_lower:lower
      (Fixture.Spending
         { tx_id = "fc05";
           out_index = 0;
           redeemer_int = 0;
           deadline_posix_ms = deadline;
           lovelace_have = 0;
           lovelace_need = 0;
           datum_beneficiary = "" })
  in
  base
  |> with_outputs outputs
  |> with_redeemer_and_script_info ~redeemer
       ~script_info:(spending_script_info datum)

(** {1 FC05: the dispatched combined port} *)

let test_artifact_is_residual _ =
  let arts = fc05_artifact () in
  assert_bool "artifact stamped residual"
    (arts.Backend_artifacts.residual_mode = Some Backend_artifacts.Residual);
  assert_bool "uplc text present"
    (String.length arts.Backend_artifacts.uplc_text > 0)

(** Regression: the migrated vectors drive Constr redeemers + Just datum, not
    the retired teaching integer action tags. *)
let test_canonical_constr_redeemer_not_integer_action _ =
  let arts = fc05_artifact () in
  let ben = pkh_string "ben" in
  let cust = pkh_string "cust" in
  let outputs = [ output ~pkh:ben ~lovelace:50 ] in
  accepts arts
    (fc05_ctx ~redeemer:claim_redeemer ~ben ~cust ~deadline:1000 ~minimum:50
       ~signatories:[ ben ] ~lower:1000 ~outputs);
  (* Teaching-era integer tags 1/2 must not be treated as Claim/Cancel. *)
  rejects arts
    (fc05_ctx ~redeemer:(data_i 1) ~ben ~cust ~deadline:1000 ~minimum:50
       ~signatories:[ ben ] ~lower:1000 ~outputs);
  rejects arts
    (fc05_ctx ~redeemer:(data_i 2) ~ben ~cust ~deadline:1000 ~minimum:50
       ~signatories:[ cust ] ~lower:0 ~outputs:[])

(** The claim branch: all three frozen legs, each isolated by one vector, so
    a port that proves only two of the three fails. *)
let test_claim_branch _ =
  let arts = fc05_artifact () in
  let ben = pkh_string "ben" in
  let cust = pkh_string "cust" in
  accepts arts
    (fc05_ctx ~redeemer:claim_redeemer ~ben ~cust ~deadline:1000 ~minimum:50
       ~signatories:[ ben ] ~lower:1000
       ~outputs:[ output ~pkh:ben ~lovelace:50 ]);
  rejects arts
    (fc05_ctx ~redeemer:claim_redeemer ~ben ~cust ~deadline:1000 ~minimum:50
       ~signatories:[ ben ] ~lower:1000
       ~outputs:[ output ~pkh:ben ~lovelace:5 ]);
  rejects arts
    (fc05_ctx ~redeemer:claim_redeemer ~ben ~cust ~deadline:1000 ~minimum:50
       ~signatories:[ ben ] ~lower:500
       ~outputs:[ output ~pkh:ben ~lovelace:50 ]);
  rejects arts
    (fc05_ctx ~redeemer:claim_redeemer ~ben ~cust ~deadline:1000 ~minimum:50
       ~signatories:[ pkh_string "other" ] ~lower:1000
       ~outputs:[ output ~pkh:ben ~lovelace:50 ])

(** The cancel branch: the custodian alone — no payment, no validity bound —
    and NOT the beneficiary, which is what distinguishes a dispatch from one
    program that accepts whichever branch it mis-decoded. *)
let test_cancel_branch _ =
  let arts = fc05_artifact () in
  let ben = pkh_string "ben" in
  let cust = pkh_string "cust" in
  accepts arts
    (fc05_ctx ~redeemer:cancel_redeemer ~ben ~cust ~deadline:1000 ~minimum:50
       ~signatories:[ cust ] ~lower:0 ~outputs:[]);
  rejects arts
    (fc05_ctx ~redeemer:cancel_redeemer ~ben ~cust ~deadline:1000 ~minimum:50
       ~signatories:[ ben ] ~lower:0 ~outputs:[]);
  (* The claim policy fully satisfied but the cancel tag selected: the claim
     legs must not leak across the dispatch. *)
  rejects arts
    (fc05_ctx ~redeemer:cancel_redeemer ~ben ~cust ~deadline:1000 ~minimum:50
       ~signatories:[ ben ] ~lower:1000
       ~outputs:[ output ~pkh:ben ~lovelace:50 ])

(** Unknown actions reject even when BOTH branch policies hold, which is the
    difference between a dispatch and a disjunction: the frozen FC05 has no
    third release mode. A non-Constr redeemer fails closed the same way. *)
let test_unknown_action_rejects _ =
  let arts = fc05_artifact () in
  let ben = pkh_string "ben" in
  let cust = pkh_string "cust" in
  rejects arts
    (fc05_ctx ~redeemer:unknown_redeemer ~ben ~cust ~deadline:1000 ~minimum:50
       ~signatories:[ ben; cust ] ~lower:1000
       ~outputs:[ output ~pkh:ben ~lovelace:50 ]);
  rejects arts
    (fc05_ctx
       ~redeemer:(U.B (Bytes.of_string "CLAIM"))
       ~ben ~cust ~deadline:1000 ~minimum:50 ~signatories:[ ben ] ~lower:1000
       ~outputs:[ output ~pkh:ben ~lovelace:50 ])

(** The route is Spending-purpose-gated (S-02): a Minting context has no
    vault to spend and must reject through the shared boundary. *)
let test_minting_context_rejects _ =
  let arts = fc05_artifact () in
  rejects arts
    (Fixture.to_script_context_data ~signatories:[ pkh_string "ben" ]
       ~validity_lower:1000
       (Fixture.Minting
          { currency_symbol = "pol"; redeemer_int = 0; lovelace_have = 0;
            lovelace_need = 0 }))

(** A selector that is not the enrolled CLAIM/CANCEL association is refused
    where it was written (KARD-E2217), not compiled to a tag the artifact
    would silently compare against nothing. (Family-policy surface; not the
    Constr-case port.) *)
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
            diagnostic.Diagnostic.code;
          assert_bool "message names the offending selector"
            (contains "CLOSE" diagnostic.Diagnostic.message);
          (match diagnostic.Diagnostic.primary with
           | Some loc ->
               assert_equal ~msg:"located on the selector line"
                 ~printer:string_of_int 13 loc.Diagnostic.line_start
           | None -> assert_failure "diagnostic not located")
      | [] -> assert_failure "expected a diagnostic")

(** {1 FC06: legacy refund.karda split (not combined port qualification)} *)

let fc06_legacy_context ~deadline ~signatories ~validity_lower =
  Fixture.to_script_context_data ~signatories ~validity_lower ~output_addrs:[]
    (Fixture.Spending
       { tx_id = "fc06-refund-legacy";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = deadline;
         lovelace_have = 0;
         lovelace_need = 0;
         datum_beneficiary = "ben" })

let test_refund_legacy_after_datum_deadline _ =
  let arts = fc06_refund_legacy_artifact () in
  (* The seller, after the deadline the datum carries. *)
  accepts arts
    (fc06_legacy_context ~deadline:1000 ~signatories:[ "seller" ]
       ~validity_lower:2000);
  (* Too early: the same datum, an earlier transaction. *)
  rejects arts
    (fc06_legacy_context ~deadline:1000 ~signatories:[ "seller" ]
       ~validity_lower:999);
  (* The deadline is read from the datum, so raising it makes the same
     transaction too early and a later one acceptable — one artifact, every
     agreement, which a baked deadline could not do. *)
  rejects arts
    (fc06_legacy_context ~deadline:5000 ~signatories:[ "seller" ]
       ~validity_lower:2000);
  accepts arts
    (fc06_legacy_context ~deadline:5000 ~signatories:[ "seller" ]
       ~validity_lower:5000)

(** The refund is the seller's: the buyer (the claim path's signer) cannot
    take it, and a Minting context rejects through the purpose gate. *)
let test_refund_legacy_is_the_sellers _ =
  let arts = fc06_refund_legacy_artifact () in
  rejects arts
    (fc06_legacy_context ~deadline:1000 ~signatories:[ "buyer" ]
       ~validity_lower:2000);
  rejects arts
    (Fixture.to_script_context_data ~signatories:[ "seller" ]
       ~validity_lower:2000
       (Fixture.Minting
          { currency_symbol = "pol"; redeemer_int = 0; lovelace_have = 0;
            lovelace_need = 0 }))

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
