(** FC05 Constr-dispatch and FC06 legacy refund (FAM-1 item 4/5; lane 90
    r20). The shipped FC05/FC06 ports are locked rewrites (item 4): every
    test below evaluates the real locked port in both states. The retired
    constr-case/array shapes survive only as the embedded samples below
    (pre-item-4 port shape), pinned by additional KARD-SURFACE-RETIRED
    checks when the switch is ON. Live dispatch coverage is in
    locked_route + the item-4 twins. *)

open OUnit2
open Cabol_karda
open Cabol_backend

module M = Karda.Surface
module Eval = Eval_reference
module Fixture = Cabol_kernel.Sc_fixture
module P = Cabol_common.Plutus_v3
module U = Cabol_uplc.Uplc_ast

(** FAM-1 item 5: the FC05/FC06 ports above are locked rewrites (item 4),
    so they compile — the retired-shape pins below use embedded retired
    samples instead. The constr-case sample keeps the pre-item-4 port
    shape (plutus: header, declared Constr, Spending narrow, on arms);
    the array sample keeps the canonical retired array shape. Live
    FC05/FC06 coverage is in locked_route + the item-4 twins. *)
let retired_constr_case_sample =
  {|plutus: v3
ctx: ScriptContext
VaultDatum: [beneficiary: PaymentKeyHash; custodian: PaymentKeyHash; deadline: PosixTime; minimum: Lovelace]
Claim: Constr 0 []
Cancel: Constr 1 []

s: Spending $ ctx`script
d: VaultDatum $ s`datum

on Claim:
  ok: 1 = 1
  require["x"] ok
on Cancel:
  ok: 1 = 1
  require["y"] ok
other: reject "nope"
|}

let retired_array_sample = {|threshold: 2
authorized: ["aa"]
|}

let fc05_port = retired_constr_case_sample

(* Legacy FC06 refund split shape — the retired canonical array route. *)
let fc06_refund_legacy = retired_array_sample

let path = "karda-fc05-dispatch-test.karda"

let contains needle haystack =
  if !Surface.retirement_enabled then (

    let n = String.length needle and nh = String.length haystack in
    let rec loop i =
      i + n <= nh && (String.sub haystack i n = needle || loop (i + 1))
    in
    n = 0 || loop 0
  ) else (

    let n = String.length needle and nh = String.length haystack in
    let rec loop i =
      i + n <= nh && (String.sub haystack i n = needle || loop (i + 1))
    in
    n = 0 || loop 0
  )


(** FAM-1: the ports below drive retired non-locked routes, so each now
    refuses with KARD-SURFACE-RETIRED naming the retired shape. *)
let assert_retired ~label ~path ~phrase src =
  if !Surface.retirement_enabled then (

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
  ) else (

    (* Retirement OFF: the older route runs as on main — it never reports
       KARD-SURFACE-RETIRED. Callers with main counterparts pin the exact
       legacy behaviour in their own OFF branches; this generic pin covers
       the lane-new callers. *)
    match M.compile_located ~path src with
    | { Compile.diagnostics; _ } ->
        List.iter
          (fun diagnostic ->
            assert_bool
              (label ^ ": older route must not retire with retirement OFF, got: "
             ^ Diagnostic.to_string diagnostic)
              (diagnostic.Diagnostic.code <> "KARD-SURFACE-RETIRED"))
          diagnostics
  )

(** FAM-1 note: the per-vector eval fixtures that drove the retired
    ports are gone; the ports above are what the refusal assertions pin. *)

(** {1 FC05: the dispatched combined port} *)

(** File/port helpers for the older-route OFF branches below (main's
    verbatim bodies); the transplanter restores helpers referenced by
    main's test bodies, so these two — needed only by the aliased port
    helpers — are restored here by hand. *)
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

let fc05_port_base =
  read_file
    (port_path "examples/family/contracts/FC05-vault-claim-cancel/karda/port.karda")

(* Legacy FC06 refund split — NOT the combined Constr port.karda. *)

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

(* FAM-1 rule 4 (lane 90 r20): the forward artifact is always the real
   locked FC05 port in both states; the retired constr-case sample is
   only what the additional ON-state refusal assertions pin. *)
let fc05_artifact () =
  artifacts_of (M.compile_located ~path fc05_port_base)

let test_artifact_is_residual _ =
  (* FAM-1 rule 4 (lane 90 r20): the forward residual/stamp assertions run
     in both states; the retirement diagnostic is additional when ON. *)
  (let arts = fc05_artifact () in
   assert_bool "artifact stamped residual"
     (arts.Backend_artifacts.residual_mode = Some Backend_artifacts.Residual);
   assert_bool "uplc text present"
     (String.length arts.Backend_artifacts.uplc_text > 0)
  );
  if !Surface.retirement_enabled then
    assert_retired ~label:"fc05-artifact-is-residual" ~path
      ~phrase:"retired constr-case surface" fc05_port


(** Regression: the migrated vectors drive Constr redeemers + Just datum, not
    the retired teaching integer action tags. *)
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

let test_canonical_constr_redeemer_not_integer_action _ =
  (* FAM-1 rule 4 (lane 90 r20): forward dispatch assertions run in both
     states; the retirement diagnostic is additional when ON. *)
  (let arts = fc05_artifact () in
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
  );
  if !Surface.retirement_enabled then
    assert_retired ~label:"fc05-canonical-constr-redeemer" ~path
      ~phrase:"retired constr-case surface" fc05_port


(** The claim branch: all three frozen legs, each isolated by one vector, so
    a port that proves only two of the three fails. *)
let test_claim_branch _ =
  (* FAM-1 rule 4 (lane 90 r20): forward dispatch assertions run in both
     states; the retirement diagnostic is additional when ON. *)
  (let arts = fc05_artifact () in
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
  );
  if !Surface.retirement_enabled then
    assert_retired ~label:"fc05-claim-branch" ~path
      ~phrase:"retired constr-case surface" fc05_port


(** The cancel branch: the custodian alone — no payment, no validity bound —
    and NOT the beneficiary, which is what distinguishes a dispatch from one
    program that accepts whichever branch it mis-decoded. *)
let cancel_redeemer = data_constr 1 []

let test_cancel_branch _ =
  (* FAM-1 rule 4 (lane 90 r20): forward dispatch assertions run in both
     states; the retirement diagnostic is additional when ON. *)
  (let arts = fc05_artifact () in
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
  );
  if !Surface.retirement_enabled then
    assert_retired ~label:"fc05-cancel-branch" ~path
      ~phrase:"retired constr-case surface" fc05_port


(** Unknown actions reject even when BOTH branch policies hold, which is the
    difference between a dispatch and a disjunction: the frozen FC05 has no
    third release mode. A non-Constr redeemer fails closed the same way. *)
let unknown_redeemer = data_constr 99 []

let test_unknown_action_rejects _ =
  (* FAM-1 rule 4 (lane 90 r20): forward dispatch assertions run in both
     states; the retirement diagnostic is additional when ON. *)
  (let arts = fc05_artifact () in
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
  );
  if !Surface.retirement_enabled then
    assert_retired ~label:"fc05-unknown-action" ~path
      ~phrase:"retired constr-case surface" fc05_port


(** The route is Spending-purpose-gated (S-02): a Minting context has no
    vault to spend and must reject through the shared boundary. *)
let test_minting_context_rejects _ =
  (* FAM-1 rule 4 (lane 90 r20): the forward purpose-gate assertion runs in
     both states; the retirement diagnostic is additional when ON. *)
  (let arts = fc05_artifact () in
   rejects arts
     (Fixture.to_script_context_data ~signatories:[ pkh_string "ben" ]
        ~validity_lower:1000
        (Fixture.Minting
           { currency_symbol = "pol"; redeemer_int = 0; lovelace_have = 0;
             lovelace_need = 0 }))
  );
  if !Surface.retirement_enabled then
    assert_retired ~label:"fc05-minting-context" ~path
      ~phrase:"retired constr-case surface" fc05_port


(** A selector that is not the enrolled CLAIM/CANCEL association is refused
    where it was written (KARD-E2217), not compiled to a tag the artifact
    would silently compare against nothing. (Family-policy surface; not the
    Constr-case port.) *)
let test_noncanonical_tag_refused _ =
  if !Surface.retirement_enabled then (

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
  ) else (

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
  )


(** {1 FC06: legacy refund.karda split (not combined port qualification)} *)

let fc06_refund_legacy_base =
  read_file
    (port_path "examples/family/contracts/FC06-htlc-hashlock/karda/refund.karda")

let fc06_refund_legacy_artifact () =
  artifacts_of (M.compile_located ~path:"karda-fc06-refund-legacy.karda"
                  fc06_refund_legacy_base)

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
  (* FAM-1 rule 4 (lane 90 r20): the forward FC04 source-semantics
     assertions run in both states; the retirement diagnostic is
     additional when ON. *)
  (let arts = fc06_refund_legacy_artifact () in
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
  );
  if !Surface.retirement_enabled then
    assert_retired ~label:"fc06-refund-legacy-deadline"
      ~path:"karda-fc06-refund-legacy.karda"
      ~phrase:"retired canonical array route" fc06_refund_legacy


(** The refund is the seller's: the buyer (the claim path's signer) cannot
    take it, and a Minting context rejects through the purpose gate. *)
let test_refund_legacy_is_the_sellers _ =
  (* FAM-1 rule 4 (lane 90 r20): the forward seller/purpose assertions run
     in both states; the retirement diagnostic is additional when ON. *)
  (let arts = fc06_refund_legacy_artifact () in
   rejects arts
     (fc06_legacy_context ~deadline:1000 ~signatories:[ "buyer" ]
        ~validity_lower:2000);
   rejects arts
     (Fixture.to_script_context_data ~signatories:[ "seller" ]
        ~validity_lower:2000
        (Fixture.Minting
           { currency_symbol = "pol"; redeemer_int = 0; lovelace_have = 0;
             lovelace_need = 0 }))
  );
  if !Surface.retirement_enabled then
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
