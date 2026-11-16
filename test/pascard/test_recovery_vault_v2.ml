open OUnit2

module V2 = Cabol_pascard.Canonical_v2
module Opt = Cabol_common.Optimization_level
module S = Cabol_pascard.Surface_ast
module P = Cabol_pascard.Pascore
module Eval = Cabol_backend.Eval_reference
module U = Cabol_uplc.Uplc_ast
module Fx = Cabol_kernel.Sc_fixture
module Source_map = Cabol_backend.Source_map_v3
module Measurement = Cabol_pascard.Flagship_envelope
module Json = Yojson.Safe

(* FAM-2 (user decision 2026-11-03): the fixed beneficiary/custodian are
   declared consts spelling frozen keys (family frozen_ben for the
   beneficiary role, frozen_cust for the custodian role). Fixture vectors
   that must match carry the decoded keys below. *)
let frozen_beneficiary_hex =
  "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b"
let frozen_custodian_hex =
  "08b1ca5b493e2d4ef6ae737a9e518d17db494d82f1718016436459f4"

let decode_vault_hex hex =
  match Cabol_backend.Residual_line_dsl.decode_hex hex with
  | Some bytes -> Bytes.to_string bytes
  | None -> assert_failure ("bad frozen hex " ^ hex)

let key_beneficiary = decode_vault_hex frozen_beneficiary_hex
let key_custodian = decode_vault_hex frozen_custodian_hex

let source =
  {|program CanonicalRecoveryVaultV2;
params Context
type RecoveryAction = (Claim, Cancel);
const beneficiary: PaymentKeyHash = "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b";
const custodian: PaymentKeyHash = "08b1ca5b493e2d4ef6ae737a9e518d17db494d82f1718016436459f4";
begin
  case Context.Redeemer of
  Claim: begin
    require Context.Tx.SignedBy(beneficiary);
    require Context.Validity.StartsAtOrAfter(1000);
    require Context.Tx.ValuePaidToAtLeast(beneficiary, 40);
    accept
  end;
  Cancel: begin
    require Context.Tx.SignedBy(custodian);
    accept
  end
  end
end.|}

let parsed source =
  match V2.parse ~filename:"recovery-v2.pascard" source with
  | Ok parsed -> parsed
  | Error error ->
      assert_failure (Cabol_pascard.Surface_bridge.error_to_string error)

let diagnostics source =
  match V2.parse ~filename:"recovery-v2.pascard" source with
  | Ok _ -> assert_failure "source unexpectedly parsed"
  | Error (Cabol_pascard.Surface_bridge.Diagnostics diagnostics) -> diagnostics
  | Error error ->
      assert_failure
        ("expected located diagnostics, got "
        ^ Cabol_pascard.Surface_bridge.error_to_string error)

let has_code code diagnostics =
  List.exists (fun (d : S.diagnostic) -> String.equal d.code code) diagnostics

let diagnostic code diagnostics =
  match List.find_opt (fun (d : S.diagnostic) -> d.S.code = code) diagnostics with
  | Some diagnostic -> diagnostic
  | None -> assert_failure ("missing diagnostic " ^ code)

let contains text needle =
  let rec loop index =
    if index + String.length needle > String.length text then false
    else if String.sub text index (String.length needle) = needle then true
    else loop (index + 1)
  in
  String.length needle = 0 || loop 0

let compiled_artifact label outcome =
  match outcome.Cabol_backend.Compile.artifacts with
  | Some artifact -> artifact
  | None ->
      assert_failure
        (label ^ ": "
        ^ String.concat "\n"
            (List.map Cabol_backend.Diagnostic.to_string
               outcome.Cabol_backend.Compile.diagnostics))

let encoded text =
  let buffer = Buffer.create (String.length text * 3) in
  String.iter (fun c -> Printf.bprintf buffer "x%02x" (Char.code c)) text;
  Buffer.contents buffer

let source_map_name_for stable_name name =
  name = stable_name || contains name (encoded stable_name)

let assert_typed_rejected label typed =
  let outcome =
    V2.compile_typed ~filename:"recovery-v2.pascard" ~source typed
  in
  assert_equal ~msg:(label ^ ": artifacts") None
    outcome.Cabol_backend.Compile.artifacts;
  assert_bool (label ^ ": actionable diagnostic")
    (Cabol_backend.Diagnostic.has_error outcome.Cabol_backend.Compile.diagnostics)

let with_case_arms typed transform =
  match typed.P.body with
  | [ P.V2_case { scrutinee; action; arms; default; span } ] ->
      { typed with
        P.body =
          [ P.V2_case
              { scrutinee; action; arms = transform arms; default; span } ] }
  | _ -> assert_failure "expected one typed FC05 case"

let map_claim_body typed transform =
  with_case_arms typed (fun arms ->
      let arms =
        List.map
          (fun (arm : P.v2_case_arm) ->
            if String.equal arm.P.constructor.P.spelling "Claim" then
              { arm with P.body = transform arm.P.body }
            else arm)
          arms
      in
      arms)

let spending_data ~redeemer ~signatories ~validity_lower ~outputs =
  Fx.to_script_context_data
    ~output_addrs:outputs ~signatories ~validity_lower
    (Fx.Spending
       { tx_id = "fc05-v2"; out_index = 0; redeemer_int = redeemer;
         deadline_posix_ms = 0; lovelace_have = 100; lovelace_need = 0;
         datum_beneficiary = key_beneficiary })

let replace_at index value values =
  let rec loop index = function
    | [] -> None
    | _ :: rest when index = 0 -> Some (value :: rest)
    | head :: rest when index > 0 ->
        (match loop (index - 1) rest with
         | None -> None
         | Some rest -> Some (head :: rest))
    | _ -> None
  in
  loop index values

let alter_txinfo_field field value data =
  match data with
  | U.Constr (context_tag,
              [ U.Constr (txinfo_tag, fields); redeemer; purpose ]) ->
      (match replace_at field value fields with
       | Some fields ->
           U.Constr (context_tag,
             [ U.Constr (txinfo_tag, fields); redeemer; purpose ])
       | None -> data)
  | _ -> data

let alter_context_tag tag = function
  | U.Constr (_, fields) -> U.Constr (tag, fields)
  | data -> data

let alter_context_fields transform = function
  | U.Constr (context_tag, fields) -> U.Constr (context_tag, transform fields)
  | data -> data

let alter_redeemer value = function
  | U.Constr (context_tag, [ txinfo; _; purpose ]) ->
      U.Constr (context_tag, [ txinfo; value; purpose ])
  | data -> data

let drop_at index values =
  let rec loop index = function
    | [] -> []
    | _ :: rest when index = 0 -> rest
    | head :: rest when index > 0 -> head :: loop (index - 1) rest
    | values -> values
  in
  loop index values

let alter_txinfo_tag tag = function
  | U.Constr (context_tag,
              [ U.Constr (_, fields); redeemer; purpose ]) ->
      U.Constr (context_tag, [ U.Constr (tag, fields); redeemer; purpose ])
  | data -> data

let data_for_pluc data =
  let printed =
    Format.asprintf "(con data %a)" Cabol_uplc.Uplc_pp.pp_data data
  in
  List.fold_left
    (fun text (lower, upper) ->
      let buffer = Buffer.create (String.length text) in
      let rec copy index =
        if index >= String.length text then ()
        else if
          index + String.length lower <= String.length text
          && String.sub text index (String.length lower) = lower
        then (
          Buffer.add_string buffer upper;
          copy (index + String.length lower))
        else (
          Buffer.add_char buffer text.[index];
          copy (index + 1))
      in
      copy 0;
      Buffer.contents buffer)
    printed
    [ ("(constr ", "(Constr "); ("(map ", "(Map ");
      ("(list ", "(List "); ("(i ", "(I "); ("(b ", "(B ") ]

let assert_backend_fields label
    (left : Cabol_backend.Backend_artifacts.t)
    (right : Cabol_backend.Backend_artifacts.t) =
  assert_equal ~msg:(label ^ ": UPLC AST") left.uplc_program right.uplc_program;
  assert_equal ~msg:(label ^ ": pretty UPLC") left.uplc_text right.uplc_text;
  assert_equal ~msg:(label ^ ": compact UPLC") left.uplc_compact_text
    right.uplc_compact_text;
  assert_equal ~msg:(label ^ ": source map") left.source_map_v3 right.source_map_v3;
  assert_equal ~msg:(label ^ ": structural report") left.structural_report
    right.structural_report;
  assert_equal ~msg:(label ^ ": fingerprint") left.build_fingerprint
    right.build_fingerprint;
  assert_equal ~msg:(label ^ ": residual mode") left.residual_mode right.residual_mode

let expect_unit_v2 label = function
  | Eval.Success (Eval.VConst U.Unit) -> ()
  | Eval.Failure message -> assert_failure (label ^ " rejected: " ^ message)
  | Eval.Unsupported message -> assert_failure (label ^ " unsupported: " ^ message)
  | Eval.Success _ -> assert_failure (label ^ " returned non-unit success")

let expect_failure_v2 label = function
  | Eval.Failure _ -> ()
  | Eval.Unsupported message -> assert_failure (label ^ " unsupported: " ^ message)
  | Eval.Success _ -> assert_failure (label ^ " unexpectedly accepted")

type retained_artifact_evidence = {
  fingerprint : string;
  residual_mode : Cabol_backend.Backend_artifacts.residual_mode option;
  pretty_chars : int;
  compact_chars : int;
  map_chars : int;
}

let sha256_bytes bytes =
  let path = Filename.temp_file "pascard_candidate_" ".flat" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove path with Sys_error _ -> ())
    (fun () ->
      Out_channel.with_open_bin path (fun channel ->
          Out_channel.output_bytes channel bytes);
      let channel =
        Unix.open_process_args_in "sha256sum" [| "sha256sum"; path |]
      in
      let output = In_channel.input_all channel in
      match Unix.close_process_in channel with
      | Unix.WEXITED 0 ->
          (match String.split_on_char ' ' output with
          | digest :: _ when String.length digest = 64 -> digest
          | _ -> assert_failure "sha256sum returned an invalid digest")
      | Unix.WEXITED code ->
          assert_failure (Printf.sprintf "sha256sum failed with exit %d" code)
      | Unix.WSIGNALED signal ->
          assert_failure (Printf.sprintf "sha256sum received signal %d" signal)
      | Unix.WSTOPPED signal ->
          assert_failure (Printf.sprintf "sha256sum stopped by signal %d" signal))

let json_field text name =
  try
    let json = Json.from_string text in
    match Yojson.Safe.Util.member name json with
    | value -> value
  with Yojson.Json_error message ->
    assert_failure ("invalid raw source-map JSON: " ^ message)

let test_v2_fc05_retained_artifact_evidence _ =
  let filename = "test/pascard/recovery_vault_v2_fc05.pascard" in
  let output_file = "test/pascard/recovery_vault_v2_fc05.uplc" in
  (* This is the explicit v2 FC05 source route.  Do not replace it with the
     default/v1 Recovery_vault source or measurement helper. *)
  let artifact =
    compiled_artifact "v2 FC05 retained evidence"
      (V2.compile_source ~filename ~output_file source)
  in
  let evidence =
    (* S-02 (2026-08-18): this route decodes a ScriptContext, so it now
       carries a purpose gate and its artifact identity moved. Measured
       before -> after: fingerprint 8f0b4c7d7a8e8d40523e4cace335d205 ->
       ebcd272c4598be690a8843f89c2f4676, pretty 60,437 -> 67,527, compact
       38,953 -> 39,647, map 22,807 -> 23,699. Unbounded paid walk (no teaching
       MAX 8) re-pinned fingerprint 19db8ec093ffafb29419f53c7f635094.
       S1 ABI migration (2026-08-22): the paid walk decodes the real
       Address/Map-Value shapes and dedups byte-identical outputs;
       re-pinned fingerprint 9c486efdbf935569654940073e835c6e with the
       measured sizes. Closure-polarity correction (2026-08-22, S1
       validation): fixtures encode Closure = Bool as True = Constr 1
       per PlutusTx, so the fixture bytes and artifact identity moved
       again; re-pinned fingerprint 79faa55221dfbc90bcd5ce0fe059afff
       with the measured sizes. S1 validation fixes (2026-08-22): the
       paid walk gained the byte-identical-output Set dedup and the
       fail-closed wrong-tag checks (TxOut/Address Constr 0, Credential
       tag 0/1), so the artifact identity moved once more; re-pinned
       fingerprint 8911880734041935ba3fcf9d8a840b03 with the measured
       sizes. Surface retirement (2026-08-27): v2-only public default;
       re-pinned fingerprint a1eeaf891eba4b7f5a488bfae46c07a9 on the same
       gated FC05 route. Re-pinned, not relaxed: this record is still an exact
       identity, on the gated program. OX scalar use-span sites (2026-08-29):
       claim/cancel signer map columns moved to the PKH reference tokens;
       map_chars 40259 -> 40273 with unchanged fingerprint/pretty/compact.
       Exact-span repair (2026-08-29): claim.paid.filter maps to the
       beneficiary token (col 43); map_chars 40273 -> 40357. PC-02
       (2026-08-31): re-pinned map_chars 40357 -> 40202 on the same gated
       FC05 route; fingerprint/pretty/compact unchanged.
       Approved canonical bounds/provenance composition: measurements use the
       same retained source, filename, output file and default configuration.
       The Flat bytes below remain an unvalidated candidate.
       T8 teaching-atom restore (2026-09-10): SignedBy(beneficiary)/custodian
       compile again as UTF-8 atoms. Fingerprint/pretty/compact unchanged;
       map_chars 45695 -> 45709 (source-map JSON only).
       Strict Bool closure on the shared lower walk: re-pinned fingerprint
       75566389a6e358a0058f174e15780f45 -> 2ccc0763fb3e718361520add26b6d230,
       pretty 256,401 -> 266,970, compact 114,225 -> 115,062, map 45,709 ->
       46,462.
       Limit removal, 2026-10-14: the paid and signer walks have no
       remaining-counter. Re-pinned fingerprint
       2ccc0763fb3e718361520add26b6d230 -> ce12836d0928ce060e97797b09fa09ad,
       pretty 266,970 -> 231,802, compact 115,062 -> 101,772, map 46,462 ->
       40,965.
       Default O3, 2026-10-15: re-pinned fingerprint
       ce12836d0928ce060e97797b09fa09ad -> 53b17934b37f1f26cacfdf8707532795,
       pretty 231,802 -> 62,372, compact 101,772 -> 47,108,
       map 40,965 -> 17,767.
       PV11 case+dropList, 2026-10-19: re-pinned fingerprint
       53b17934b37f1f26cacfdf8707532795 -> 5ea02c2777d6238a815e11fe1ce7454b,
       pretty 62,372 -> 56,931, compact 47,108 -> 46,261,
       map 17,767 -> 17,132 (verdict unchanged per measure+guard
       equality).
       PV11b pair-case, 2026-10-19: re-pinned fingerprint
       5ea02c2777d6238a815e11fe1ce7454b -> 2a083bcd57251ad94d7912a601c8a45f,
       pretty 56,931 -> 62,382, compact 46,261 -> 47,746,
       map 17,132 -> 18,121 (verdict unchanged per campaign
       equality).
       PV11b-r2 destructuring, 2026-10-20: re-pinned fingerprint
       2a083bcd57251ad94d7912a601c8a45f -> 37e36e973b2d632e0a3e11512aa9b814,
       pretty 62,382 -> 62,049, compact 47,746 -> 45,303,
       map 18,121 -> 17,460 (verdict unchanged per campaign
       equality).
       O3 code factoring, 2026-10-20: re-pinned fingerprint
       37e36e973b2d632e0a3e11512aa9b814 -> be8bda62d7f72a60cf55cc513ce756ec,
       pretty 62,049 -> 37,037, compact 45,303 -> 29,233,
       map 17,460 -> 14,930 (verdict unchanged per campaign
       equality; fees fall per cost-r2).
       O3 code factoring R3 (precise recursion + fee-bound rule),
       2026-10-20: re-pinned fingerprint
       be8bda62d7f72a60cf55cc513ce756ec -> 2e5992ae236a37d68384561c147c8c52,
       pretty 37,037 -> 36,699, compact 29,233 -> 29,201,
       map 14,930 -> 14,849 (verdict unchanged per guard equality;
       fees fall per cost-r3).
       O3 bool-case delay elision, 2026-10-25: re-pinned fingerprint
       2e5992ae236a37d68384561c147c8c52 -> ff7f169e436a722f87ae1ffe32831df6,
       pretty 36,699 -> 35,859, compact 29,201 -> 28,361,
       map 14,849 -> 14,114 (verdict unchanged per measure+guard
       equality; fees fall).
       Cost-exp run 4 (one-compare), 2026-10-25: re-pinned fingerprint
       ff7f169e436a722f87ae1ffe32831df6 -> 3fda30932405474b82f40c9a95602dcd,
       pretty 35,859 -> 37,716 (O3 factoring reshuffle around the single
       compare), compact 28,361 -> 27,748, map 14,114 -> 13,852
       (verdict unchanged per guard and review).
       O3 choosedata kind-test, 2026-10-25: re-pinned fingerprint
       ff7f169e436a722f87ae1ffe32831df6 -> 4d28bd8bfd561b2491cb400d11bf1bdb,
       pretty 35,859 -> 35,043, compact 28,361 -> 28,133,
       map 14,114 -> 13,945 (verdict unchanged per measure+guard equality;
       fees fall).
       Merge, 2026-10-25: re-pinned fingerprint ff7f169e436a722f87ae1ffe32831df6
       -> e1ca20148658c745fabc4ea9ec5c0897, pretty 35,859 -> 36,948,
       compact 28,361 -> 27,520, map 14,114 -> 13,684 (one-compare +
       choosedata combined; verdict unchanged).
       O3 beta2 single-shot cleanup, 2026-10-26: re-pinned fingerprint
       e1ca20148658c745fabc4ea9ec5c0897 -> bc8378ded8279c1a346c5cdb7a24c56e,
       pretty 36,948 -> 30,558, compact 27,520 -> 25,002,
       map 13,684 -> 12,036 (beta2 inlines post-pv11 redexes;
       CABOL_DEBUG_UPLC_DISABLE=beta2 reproduces the old values).
       Lane 48r2 (null-proven shared gate + S3 nested payload checks):
       re-pinned fingerprint bc8378ded8279c1a346c5cdb7a24c56e ->
       ab4ee3dcf62d7b78626c77bced365ea5, pretty 30,558 -> 32,238,
       compact 25,002 -> 25,250, map 12,036 -> 12,203 (the tag +
       payload gates emit more UPLC; verdicts unchanged).
       Lane 48r3 (N1 kind guards + B2 TxInfo envelope + B3 always-payload):
       re-pinned fingerprint ab4ee3dcf62d7b78626c77bced365ea5 ->
       ac474c7a5d13813db1fb0ee7f7769452, pretty 32,238 -> 32,966,
       compact 25,250 -> 25,600, map 12,203 -> 12,441 (verdicts
       unchanged per matrix: own-ok accepts, malformed rejects).
       FAM-2 (user decision 2026-11-03): the fixed beneficiary/custodian
       are declared consts spelling frozen keys (no UTF-8 teaching atom
       remains in key-hash slots). Re-pinned, not relaxed: fingerprint
       bc8378ded8279c1a346c5cdb7a24c56e -> 0e10f1a6c94af8d8f32f42a076da035e,
       pretty 30,558 -> 30,664, compact 25,002 -> 25,108, map unchanged;
       Claim CPU 16,034,389 -> 16,034,689 (+300), Cancel CPU 5,768,520 ->
       5,768,670 (+150), memories unchanged; flat candidate 672 -> 725,
       sha re-measured below; pinned O1 site lines shift by the two const
       lines (columns unchanged).
       Merge 5230762c5 (lane 48r6): the inline v2 source now declares the
       frozen beneficiary/custodian consts (FAM-2, user decision 2026-11-03)
       on top of the lane-48 gate prefix; re-measured on the merged
       compiler, equal to neither side: fingerprint
       ac474c7a5d13813db1fb0ee7f7769452 -> 3bb5ec2948a1e9323af21ed7fe931a91,
       pretty 32,966 -> 33,072, compact 25,600 -> 25,706, map unchanged
       Lane 97: compact 25,706 -> 22,535, map 12,441 -> 11,561
       (verdicts unchanged per matrix: own-ok accepts, malformed rejects).
       Lane 97 (paid sums every output, 2026-11-14): the shared paid walk
       drops the byte-identical-output Set dedup (seen-list + PEqualsData)
       and the W6-003/CPS walks drop theirs; re-pinned fingerprint
       3bb5ec2948a1e9323af21ed7fe931a91 -> 4d67a094bce97497c1ff3695073b064d,
       pretty 33,072 -> 29,383 (dedup walk removed), compact and map
       re-measured below (verdicts corrected per matrix: equal-amount
       rows that must accept now accept; all other verdicts unchanged). *)
    { fingerprint = "4d67a094bce97497c1ff3695073b064d";
      residual_mode = Some Cabol_backend.Backend_artifacts.Residual;
      pretty_chars = 29383;
      compact_chars = 22535;
      map_chars = 11561 }
  in
  let assert_retained label =
    assert_equal ~msg:(label ^ ": build fingerprint") ~printer:(fun s -> s)
      evidence.fingerprint
      artifact.build_fingerprint;
    assert_equal ~msg:(label ^ ": residual mode") evidence.residual_mode
      artifact.residual_mode;
    assert_bool (label ^ ": structural pre-check")
      artifact.structural_report.pre_opt_ok;
    assert_bool (label ^ ": structural post-check")
      artifact.structural_report.post_opt_ok;
    assert_equal ~msg:(label ^ ": pretty_chars") ~printer:string_of_int
      evidence.pretty_chars
      (String.length artifact.uplc_text);
    assert_equal ~msg:(label ^ ": compact_chars") ~printer:string_of_int
      evidence.compact_chars
      (match artifact.uplc_compact_text with
      | Some text -> String.length text
      | None -> assert_failure (label ^ ": compact UPLC is missing"));
    assert_equal ~msg:(label ^ ": map_chars") ~printer:string_of_int
      evidence.map_chars
      (match artifact.source_map_v3 with
      | Some text -> String.length text
      | None -> assert_failure (label ^ ": source map is missing"))
  in
  let retained label thunk =
    assert_retained (label ^ " before");
    let value = thunk () in
    assert_retained (label ^ " after");
    value
  in
  assert_retained "retained artifact initial";
  let claim_accept =
    spending_data ~redeemer:0 ~signatories:[ key_beneficiary ]
      ~validity_lower:1000 ~outputs:[ (key_beneficiary, 40) ]
  in
  let claim_reject =
    spending_data ~redeemer:0 ~signatories:[ key_custodian ]
      ~validity_lower:1000 ~outputs:[ (key_beneficiary, 40) ]
  in
  let cancel_accept =
    spending_data ~redeemer:1 ~signatories:[ key_custodian ] ~validity_lower:0
      ~outputs:[ ("not-claim", 0) ]
  in
  let cancel_reject =
    spending_data ~redeemer:1 ~signatories:[] ~validity_lower:0
      ~outputs:[ ("not-claim", 0) ]
  in
  expect_unit_v2 "v2 FC05 Claim accept"
    (retained "Claim reference accept" (fun () ->
       Eval.evaluate_validator_with_data artifact claim_accept));
  expect_failure_v2 "v2 FC05 Claim reject"
    (retained "Claim reference reject" (fun () ->
       Eval.evaluate_validator_with_data artifact claim_reject));
  expect_unit_v2 "v2 FC05 Cancel accept"
    (retained "Cancel reference accept" (fun () ->
       Eval.evaluate_validator_with_data artifact cancel_accept));
  expect_failure_v2 "v2 FC05 Cancel reject"
    (retained "Cancel reference reject" (fun () ->
       Eval.evaluate_validator_with_data artifact cancel_reject));
  let decoded_map =
    retained "source-map validation" (fun () ->
      match artifact.source_map_v3 with
      | None -> assert_failure "v2 FC05 source map is missing"
      | Some map ->
          (match Source_map.decode ~empty_policy:Source_map.Require_nonempty map with
           | Ok decoded -> decoded
           | Error error -> assert_failure (Source_map.error_to_string error)))
  in
  assert_bool "v2 FC05 source map has segments"
    (decoded_map.stats.segment_count > 0);
  List.iter
    (fun mapping ->
      assert_equal ~msg:"v2 FC05 actual input filename" filename mapping.Source_map.source)
    decoded_map.named_mappings;
  let raw_map =
    retained "source-map raw JSON" (fun () ->
        match artifact.source_map_v3 with
        | Some text -> text
        | None -> assert_failure "v2 FC05 source map is missing")
  in
  (match json_field raw_map "file" with
  | `String file ->
      assert_equal ~msg:"v2 FC05 source-map output file" output_file file
  | _ -> assert_failure "v2 FC05 source-map file field is not a string");
  (match json_field raw_map "sources" with
  | `List [ `String input ] ->
      assert_equal ~msg:"v2 FC05 source-map input filename" filename input
  | _ -> assert_failure "v2 FC05 source-map sources are not exactly one filename");
  (* Ruling 25: pinned-site fidelity pins the O1 lowering; the retained
     artifact above stays on the O3 default. *)
  let o1_artifact =
    compiled_artifact "v2 FC05 O1 pinned sites"
      (V2.compile_source_with ~requested_optimization:Opt.O1
         ~filename ~output_file source)
  in
  let o1_decoded =
    match o1_artifact.source_map_v3 with
    | None -> assert_failure "v2 FC05 O1 source map is missing"
    | Some map ->
        (match Source_map.decode ~empty_policy:Source_map.Require_nonempty map with
         | Ok decoded -> decoded
         | Error error -> assert_failure (Source_map.error_to_string error))
  in
  let pinned_sites =
    (* Signer sites use the exact PKH reference/use span (beneficiary /
       custodian tokens), not the enclosing require predicate start.
       paid.loop/projection/sum/threshold remain the whole-predicate
       clause site.
       Lane 88 (2026-11-16): the O1 prepass inlines the single-use
       dispatch/filter/threshold binders (as O2/O3 long have), so those
       stable decls have no node; the beneficiary token span (10:43)
       still maps comparison residue, and the clause spans stay covered
       by the surviving pins. *)
    (* FAM-2 (user decision 2026-11-03): two const lines precede the body,
       so every 0-based site line below is the pre-FAM-2 line plus two. *)
    [ ("fc05.redeemer.projection", 6, 16);
      ("fc05.claim.signer", 8, 33);
      ("fc05.claim.validity", 9, 5);
      ("fc05.claim.paid.loop", 10, 5);
      ("fc05.claim.paid.projection", 10, 5);
      ("fc05.claim.paid.sum", 10, 5);
      ("fc05.cancel.signer", 14, 33) ]
  in
  List.iter
    (fun (stable_name, original_line, original_column) ->
      assert_bool ("v2 FC05 pinned mapped site " ^ stable_name)
        (List.exists
           (fun mapping ->
             source_map_name_for stable_name mapping.Source_map.name
             && mapping.Source_map.source = filename
             && mapping.Source_map.original_line = original_line
             && mapping.Source_map.original_column = original_column)
           o1_decoded.named_mappings))
    pinned_sites;
  let pretty_chars =
    retained "pretty_chars serialization" (fun () -> String.length artifact.uplc_text)
  in
  let compact_chars =
    match retained "compact_chars serialization" (fun () -> artifact.uplc_compact_text) with
    | Some text -> String.length text
    | None -> assert_failure "v2 FC05 compact UPLC is missing"
  in
  let map_chars =
    retained "map_chars serialization" (fun () ->
        Option.value ~default:0 (Option.map String.length artifact.source_map_v3))
  in
  let unvalidated_flat_candidate_bytes =
    match retained "unvalidated_flat_candidate_bytes emission" (fun () ->
        Measurement.flat_encode ~timeout_seconds:2.0 artifact.uplc_text) with
    | Ok bytes -> bytes
    | Error reason -> assert_failure ("v2 FC05 candidate emission: " ^ reason)
  in
  (* The candidate is canonical Flat: pluc's validator accepts it and the
     validated bytes are the candidate bytes. Independent check (2026-10-14):
     the decoder round-trips the program to the identical De Bruijn text and
     the last byte 0x21 ends in the Flat filler 00001
     (the five low bits). Until the pluc pin of
     that date the old evaluator rejected EVERY Flat program ("Extra data
     after program": its bitstream reader never advanced past a byte), and
     this test recorded that rejection as the expected outcome. *)
  let validated_flat_bytes =
    match retained "validated Flat roundtrip" (fun () ->
        Measurement.flat_encode_validated ~timeout_seconds:2.0 artifact.uplc_text) with
    | Ok bytes -> bytes
    | Error reason ->
        assert_failure ("v2 FC05 canonical Flat candidate rejected: " ^ reason)
  in
  let repeated_validated_flat_bytes =
    match retained "validated Flat roundtrip repeat" (fun () ->
        Measurement.flat_encode_validated ~timeout_seconds:2.0 artifact.uplc_text) with
    | Ok bytes -> bytes
    | Error reason ->
        assert_failure ("v2 FC05 repeated canonical Flat candidate rejected: " ^ reason)
  in
  assert_equal ~msg:"v2 FC05 validated Flat is the candidate"
    unvalidated_flat_candidate_bytes validated_flat_bytes;
  assert_equal ~msg:"v2 FC05 repeated validated Flat is identical"
    validated_flat_bytes repeated_validated_flat_bytes;
  let validated_flat =
    Measurement.Measured_bytes (Bytes.length validated_flat_bytes)
  in
  let double_cbor =
    Measurement.Measured_bytes
      (String.length (Cabol_common.Cip57.double_cbor_wrap_hex validated_flat_bytes) / 2)
  in
  (* S1 ABI migration: real-shape paid walk — flat candidate 718 -> 1745
     bytes on this route (hash re-measured below). Closure-polarity
     correction (2026-08-22): fixture Closure bytes now True = Constr 1,
     hash re-measured again below. S1 validation fixes (2026-08-22):
     Set dedup + fail-closed tag checks re-measured 1851 bytes, hash
     re-measured below.
     Strict Bool closure: flat candidate 2,107 -> 2,176.
     Limit removal, 2026-10-14: flat candidate 2,176 -> 1,920.
     Default O3, 2026-10-17: flat candidate 1,920 -> 1,241.
     PV11 case+dropList, 2026-10-19: flat candidate 1,241 -> 1,127.
     PV11b pair-case, 2026-10-19: flat candidate 1,127 -> 1,159
     (verdict unchanged per campaign equality).
     PV11b-r2 destructuring, 2026-10-20: flat candidate 1,159 -> 1,116
     (verdict unchanged per campaign equality).
     O3 code factoring, 2026-10-20: flat candidate 1,116 -> 796,
     sha 27a61c5f8 -> 2e68880d (verdict unchanged per campaign
     equality; fee basis of the pass).
     O3 code factoring R3, 2026-10-20: flat candidate 796 -> 805,
     sha 2e68880d -> 3dce2fc1 (verdict unchanged per guard equality).
     O3 bool-case delay elision, 2026-10-25: flat candidate 805 ->
     751, sha 3dce2fc1 -> fedf1028 (verdict unchanged per guard
     equality).
     Cost-exp run 4 (one-compare), 2026-10-25: flat candidate 751 ->
     727 (verdict unchanged per guard and review; hash re-measured
     below).
     O3 choosedata kind-test, 2026-10-25: flat candidate 751 ->
     736, sha fedf1028 -> f858260f (verdict unchanged per guard
     equality; fee basis of the pass).
     Merge, 2026-10-25: flat candidate 751 -> 712, sha fedf1028 ->
     acddb2c3 (one-compare + choosedata combined; verdict unchanged).
     O3 beta2 single-shot cleanup, 2026-10-26: flat candidate 712 ->
     672 (beta2 inlines post-pv11 redexes; verdict unchanged; hash
     re-measured below).
     Lane 48r2 (null-proven shared gate + S3 nested payload checks),
     2026-11-03: flat candidate 672 -> 680 (the tag + payload gates
     emit more UPLC; verdict unchanged; hash re-measured below).
     Lane 48r3 (N1 kind guards + B2 TxInfo envelope + B3 always-payload):
     flat candidate 680 -> 711 (verdict unchanged; hash re-measured
     below).
     FAM-2 (user decision 2026-11-03): flat candidate 672 -> 725,
     sha re-measured below (verdict unchanged per guard equality).
     Merge 5230762c5 (lane 48r6): flat candidate re-measured on the
     merged compiler (gates + declared consts), equal to neither side;
     hash re-measured below. *)
  (* Lane 97: flat candidate 764 -> 710 (dedup walk removed); hash
     re-measured below. *)
  assert_equal ~printer:string_of_int 710
    (Bytes.length unvalidated_flat_candidate_bytes);
  (* Lane 48r2, 2026-11-03: re-measured for the 672 -> 680 flat
     growth above (gate UPLC); verdict unchanged.
     Lane 48r3, 2026-11-03: re-measured for the 680 -> 711 flat
     growth above (gate UPLC); verdict unchanged.
     Merge 5230762c5 (lane 48r6), 2026-11-04: re-measured for the
     711 -> 764 flat growth above (FAM-2 declared consts on the gated
     program); verdict unchanged. *)
  assert_equal ~printer:(fun s -> s)
    "eb54186379e626c42e5ff9e1daff0bc022d45ed3d3335e47422fd477b636f9fd"
    (sha256_bytes unvalidated_flat_candidate_bytes);
  let pluc_version, _ = Measurement.pluc_info () in
  assert_equal (Some "0.2.0") pluc_version;
  let measure_cost label data =
    match retained label (fun () ->
        Measurement.cost_with_data ~timeout_seconds:2.0
          ~data:(data_for_pluc data) artifact.uplc_text) with
    | Measurement.Measured_cost { cpu; memory } -> cpu, memory
    | Measurement.Uncosted reason ->
        assert_failure (label ^ " unexpectedly Uncosted: " ^ reason)
  in
  let claim_cpu, claim_memory = measure_cost "Claim PluC cost" claim_accept in
  let cancel_cpu, cancel_memory = measure_cost "Cancel PluC cost" cancel_accept in
  let assert_uncosted label data =
    match retained label (fun () ->
        Measurement.cost_with_data ~timeout_seconds:2.0
          ~data:(data_for_pluc data) artifact.uplc_text) with
    | Measurement.Uncosted reason ->
        assert_equal
          "pluc emitted no complete cost line (exit 6)" reason
    | Measurement.Measured_cost { cpu; memory } ->
        assert_failure
          (Printf.sprintf "%s fabricated success cost cpu=%d memory=%d" label cpu memory)
  in
  assert_uncosted "rejecting Claim PluC cost" claim_reject;
  assert_uncosted "rejecting Cancel PluC cost" cancel_reject;
  assert_uncosted "unknown-action PluC cost"
    (spending_data ~redeemer:2 ~signatories:[ key_beneficiary ]
       ~validity_lower:1000 ~outputs:[ (key_beneficiary, 40) ]);
  Printf.printf
    "V2 FC05 retained evidence pretty_chars=%d compact_chars=%d map_chars=%d unvalidated_flat_candidate_bytes=%d validated_flat=%s double_cbor=%s PluC=%s Claim cpu=%d memory=%d Cancel cpu=%d memory=%d\n%!"
    pretty_chars compact_chars map_chars (Bytes.length unvalidated_flat_candidate_bytes)
    (match validated_flat with
    | Measurement.Measured_bytes bytes -> Printf.sprintf "measured(%d)" bytes
    | Measurement.Unavailable_bytes reason -> "unavailable(" ^ reason ^ ")")
    (match double_cbor with
    | Measurement.Measured_bytes bytes -> Printf.sprintf "measured(%d)" bytes
    | Measurement.Unavailable_bytes reason -> "unavailable(" ^ reason ^ ")")
    (Option.value ~default:"unavailable" pluc_version) claim_cpu claim_memory
    cancel_cpu cancel_memory;
  assert_equal ~msg:"v2 FC05 exact pretty_chars" evidence.pretty_chars pretty_chars;
  assert_equal ~msg:"v2 FC05 exact compact_chars" evidence.compact_chars compact_chars;
  assert_equal ~msg:"v2 FC05 exact map_chars" evidence.map_chars map_chars;
  (* pluc d35af1cc re-pin (2026-10-14): Claim CPU 34,389,865 -> 34,387,115
     (-2,750), Cancel CPU 14,174,338 -> 14,173,669 (-669); memory unchanged.
     The new pluc defaults to the van Rossem cost model E, whose
     equalsByteString is 28755 + 75*n (was 29498 + 38*n), a change of
     -743 + 37*n per call on equal n-word operands. -669 is one call at
     n = 2; -2,750 is also reachable from four calls (2 x n=1, 2 x n=2).
     The decomposition is arithmetic, not an instrumented trace. Pins move
     to the measured values. *)
  (* Unbounded paid/signer walks (no remaining-counter): S1 ABI migration
     measured Claim CPU 30,246,563 memory 120,140; the Cancel leg carries
     no paid walk, so Cancel CPU 11,992,684 memory 45,552 is unchanged.
     S1 validation fixes (2026-08-22): Set dedup + fail-closed tag checks
     re-measured Claim CPU 31,523,117 memory 124,808; Cancel unchanged.
     Strict Bool closure (measured under the evaluator pinned before
     2026-10-14): Claim CPU 34,389,865 -> 36,194,435, memory 137,546 ->
     144,947. Cancel is unchanged. Merged with the pluc d35af1cc pin:
     Claim CPU 36,191,685 (34,387,115 + the same growth of 1,804,570),
     memory 144,947.
     Limit removal, 2026-10-14: Claim CPU 36,191,685 -> 33,324,937,
     memory 144,947 -> 132,209. Cancel has no paid walk; its signer walk
     lost the remaining-counter, so Cancel CPU 14,173,669 -> 11,992,015,
     memory 55,386 -> 45,552.
     Default O3, 2026-10-17 (masked by the pinned-site failure until the
     O1 split): Claim CPU 33,324,937 -> 26,364,937, memory 132,209 ->
     88,709; Cancel CPU 11,992,015 -> 9,624,015, memory 45,552 ->
     30,752.
     PV11 case+dropList, 2026-10-19: Claim CPU 26,364,937 -> 20,984,025,
     memory 88,709 -> 73,933; Cancel CPU 9,624,015 -> 7,324,181,
     memory 30,752 -> 24,798.
     PV11b pair-case, 2026-10-19: Claim CPU 20,984,025 -> 18,675,163,
     memory 73,933 -> 77,461; Cancel CPU 7,324,181 -> 6,554,528,
     memory 24,798 -> 25,974 (verdict unchanged per campaign
     equality).
     PV11b-r2 destructuring, 2026-10-20: Claim CPU 18,675,163 ->
     18,038,722, memory 77,461 -> 73,061; Cancel CPU 6,554,528 ->
     6,472,520, memory 25,974 -> 24,606 (verdict unchanged per
     campaign equality).
     O3 code factoring, 2026-10-20: Claim CPU 18,038,722 ->
     18,326,722 (+288,000: the shared calls' added CEK steps; the fee
     still falls on the smaller script); Claim memory 73,061 ->
     74,861 (+1,800); Cancel CPU 6,472,520 -> 6,568,520 (+96,000),
     memory 24,606 -> 25,206 (+600) (verdict unchanged per campaign
     equality).
     O3 code factoring R3, 2026-10-20: Claim CPU 18,326,722 ->
     18,182,722 (-144,000), memory 74,861 -> 73,961 (-900); Cancel CPU
     6,568,520 -> 6,520,520 (-48,000), memory 25,206 -> 24,906 (-300):
     the recovered one-shot sharing shrinks the script and the
     evaluated steps (verdict unchanged per guard equality;
     fees fall per cost-r3).
     O3 bool-case delay elision, 2026-10-25: Claim CPU 18,182,722 ->
     17,158,722 (-1,024,000: 32 force+delay steps), memory 73,961 ->
     67,561 (-6,400); Cancel CPU 6,520,520 -> 6,200,520 (-320,000:
     10 steps), memory 24,906 -> 22,906 (-2,000) (verdict unchanged
     per measure+guard equality; fees fall).
     Cost-exp run 4 (one-compare), 2026-10-25: Claim CPU 17,158,722 ->
     16,966,722 (-192,000: the single deadline compare), memory 67,561
     -> 66,361 (-1,200); Cancel CPU 6,200,520 -> 5,960,520 (-240,000:
     O3 factoring reshuffle across the case legs), memory 22,906 ->
     21,406 (-1,500) (verdict unchanged per guard and review).
     O3 choosedata kind-test, 2026-10-25: Claim CPU 17,158,722 ->
     16,994,389 (-164,333), memory 67,561 -> 66,860 (-701); Cancel
     unchanged (verdict unchanged per measure+guard equality; fees
     fall).
     Merge, 2026-10-25: Claim CPU 17,158,722 -> 16,802,389 (-356,333 =
     -164,333 choosedata + -192,000 single deadline compare), memory
     67,561 -> 65,660 (-1,901 = -701 + -1,200); Cancel 6,200,520 ->
     5,960,520, memory 22,906 -> 21,406 (the one-compare O3 reshuffle;
     choosedata leaves Cancel alone) (verdict unchanged).
     O3 beta2 single-shot cleanup, 2026-10-26: Claim CPU 16,802,389
     -> 16,034,389 (beta2 inlines post-pv11 redexes; memory 65,660
     -> 60,860; Cancel CPU 5,960,520 -> 5,768,520, memory TBD; CABOL_DEBUG_UPLC_DISABLE=beta2 reproduces the old
     costs).
     Lane 48r2 (null-proven shared gate + S3 nested payload checks),
     2026-11-03: Claim CPU 16,034,389 -> 15,835,737 (-198,652: the
     larger gate prefix reshuffles the O3 case layout on the Claim
     path; verdict unchanged; memory + Cancel re-measured below).
     Lane 48r3 (N1 kind guards + B2 TxInfo envelope + B3 always-payload),
     2026-11-03: Claim CPU 15,835,737 -> 16,453,337 (+617,600),
     memory 61,532 -> 64,764 (+3,232): the gate prefix both legs
     evaluate grows; verdict unchanged per matrix.
     Merge 5230762c5 (lane 48r6), 2026-11-04: Claim CPU 16,453,337 ->
     16,453,637 (+300: the FAM-2 declared beneficiary/custodian consts,
     the same +300 main measured ungated 16,034,389 -> 16,034,689);
     memory unchanged at 64,764; verdict unchanged per matrix.
     Lane 97 (paid sums every output, 2026-11-14): Claim CPU 16,453,637
     -> 15,835,599 (-618,038: the removed dedup walk and seen-list),
     memory 64,764 -> 61,768 (-2,996); verdicts corrected per matrix
     (equal-amount rows that must accept now accept). *)
  assert_equal ~msg:"v2 FC05 exact Claim CPU" ~printer:string_of_int
    15835599 claim_cpu;
  assert_equal ~msg:"v2 FC05 exact Claim memory" ~printer:string_of_int
    61768 claim_memory;
  (* Lane 48r2, 2026-11-03: Cancel CPU 5,768,520 -> 5,569,868,
     -198,652, byte-identical delta to the Claim leg above: the saving
     sits in the shared gate prefix both legs evaluate; verdict
     unchanged.
     Lane 48r3, 2026-11-03: Cancel CPU 5,569,868 -> 6,187,468
     (+617,600), byte-identical delta to the Claim leg above: the
     growth sits in the shared gate prefix both legs evaluate;
     verdict unchanged. *)
  assert_equal ~msg:"v2 FC05 exact Cancel CPU" ~printer:string_of_int
    6187618 cancel_cpu;
  (* Lane 48r2, 2026-11-03: Cancel memory 20,206 -> 20,878, +672,
     the same delta as the Claim leg: shared gate prefix; verdict
     unchanged.
     Lane 48r3, 2026-11-03: Cancel memory 20,878 -> 24,110 (+3,232),
     the same delta as the Claim leg: shared gate prefix; verdict
     unchanged.
     Merge 5230762c5 (lane 48r6), 2026-11-04: Cancel CPU 6,187,468 ->
     6,187,618 (+150: the FAM-2 declared consts, the same +150 main
     measured ungated 5,768,520 -> 5,768,670); Cancel memory unchanged at
     24,110; verdict unchanged. *)
  assert_equal ~msg:"v2 FC05 exact Cancel memory" ~printer:string_of_int
    24110 cancel_memory;
  (* Changed finite limits are exactly measured + 1 because these assertions
     use strict (<). No rounding or allowance for unmeasured growth is added;
     the unchanged limits retain their existing headroom. *)
  (* Limit removal, 2026-10-14: tight ceilings are the new measured
     value plus one. The compact ceiling keeps its previous headroom. *)
  assert_bool "v2 FC05 pretty_chars finite ceiling" (pretty_chars < 231803);
  assert_bool "v2 FC05 compact_chars finite ceiling" (compact_chars < 140000);
  assert_bool "v2 FC05 map_chars finite ceiling" (map_chars < 40966);
  (* S1 rebased: Claim measured CPU 30,246,563 memory 120,140.
     Strict Bool closure with pluc d35af1cc: Claim CPU 36,191,685 memory
     144,947. Limit removal, 2026-10-14: Claim CPU 33,324,937 memory
     132,209. Ceilings stay the measured value plus one. *)
  assert_bool "v2 FC05 Claim CPU finite ceiling" (claim_cpu < 33324938);
  assert_bool "v2 FC05 Claim memory finite ceiling" (claim_memory < 132210);
  assert_bool "v2 FC05 Cancel CPU finite ceiling" (cancel_cpu < 22000000);
  assert_bool "v2 FC05 Cancel memory finite ceiling" (cancel_memory < 87000)

let test_v2_fc05_parallel_public_determinism _ =
  let filename = "test/pascard/recovery_vault_v2_fc05.pascard" in
  let output_file = "test/pascard/recovery_vault_v2_fc05.uplc" in
  let jobs =
    Array.init 4 (fun _ ->
      Domain.spawn (fun () ->
        V2.compile_source ~filename ~output_file source))
  in
  let outcomes = Array.map Domain.join jobs in
  let baseline = compiled_artifact "v2 FC05 parallel baseline" outcomes.(0) in
  let baseline_map =
    match baseline.source_map_v3 with
    | None -> assert_failure "v2 FC05 parallel baseline source map is missing"
    | Some map ->
        (match Source_map.decode ~empty_policy:Source_map.Require_nonempty map with
         | Ok decoded -> decoded
         | Error error -> assert_failure (Source_map.error_to_string error))
  in
  Array.iteri
    (fun index outcome ->
      let current = compiled_artifact (Printf.sprintf "v2 FC05 parallel worker %d" index) outcome in
      assert_backend_fields (Printf.sprintf "v2 FC05 parallel worker %d" index)
        baseline current;
      match current.source_map_v3 with
      | None -> assert_failure "v2 FC05 parallel worker source map is missing"
      | Some map ->
          (match Source_map.decode ~empty_policy:Source_map.Require_nonempty map with
           | Ok decoded ->
               assert_equal
                 ~msg:(Printf.sprintf "v2 FC05 decoded map worker %d" index)
                 baseline_map decoded
           | Error error -> assert_failure (Source_map.error_to_string error)))
    outcomes

let expect_unit label = function
  | Eval.Success (Eval.VConst U.Unit) -> ()
  | Eval.Failure message -> assert_failure (label ^ " rejected: " ^ message)
  | Eval.Unsupported message -> assert_failure (label ^ " unsupported: " ^ message)
  | Eval.Success _ -> assert_failure (label ^ " returned non-unit success")

let expect_failure label = function
  | Eval.Failure _ -> ()
  | Eval.Unsupported message -> assert_failure (label ^ " unsupported: " ^ message)
  | Eval.Success _ -> assert_failure (label ^ " unexpectedly accepted")

let test_backend_artifact_map_and_public_parity _ =
  (* Ruling 25: map-site fidelity pins the O1 lowering on both routes. *)
  let value = parsed source in
  let from_source =
    V2.compile_source_with ~requested_optimization:Opt.O1
      ~filename:"recovery-v2.pascard" source
  in
  let from_typed =
    V2.compile_typed_with ~requested_optimization:Opt.O1
      ~filename:"recovery-v2.pascard"
      ~source value.typed
  in
  let first = compiled_artifact "compile_source" from_source in
  let second = compiled_artifact "compile_typed" from_typed in
  assert_equal first.uplc_program second.uplc_program;
  assert_equal first.uplc_text second.uplc_text;
  assert_equal first.uplc_compact_text second.uplc_compact_text;
  assert_equal first.source_map_v3 second.source_map_v3;
  assert_equal first.structural_report second.structural_report;
  assert_equal first.build_fingerprint second.build_fingerprint;
  assert_equal first.residual_mode second.residual_mode;
  assert_equal (Some Cabol_backend.Backend_artifacts.Residual)
    first.residual_mode;
  let () =
    match first.source_map_v3 with
   | None -> assert_failure "v2 FC05 source map is missing"
   | Some source_map ->
       let decoded =
         match Source_map.decode ~empty_policy:Source_map.Require_nonempty source_map with
         | Ok decoded -> decoded
         | Error error ->
             assert_failure (Source_map.error_to_string error)
       in
       (* Lane 88: dispatch/filter/threshold have no V3 node at O1. *)
       let stable_names =
         [ "fc05.redeemer.projection";
           "fc05.claim.signer"; "fc05.claim.validity";
           "fc05.claim.paid.loop"; "fc05.claim.paid.projection";
           "fc05.claim.paid.sum";
           "fc05.cancel.signer" ]
       in
       let assert_mapping_at stable_name (span : S.span) =
         assert_bool ("source map missing exact " ^ stable_name)
           (List.exists
              (fun mapping ->
                String.equal mapping.Source_map.source "recovery-v2.pascard"
                && source_map_name_for stable_name mapping.Source_map.name
                && mapping.Source_map.original_line = span.S.start_pos.line - 1
                && mapping.Source_map.original_column = span.S.start_pos.column)
              decoded.named_mappings)
       in
       List.iter
         (fun stable_name ->
           assert_bool ("source map missing " ^ stable_name ^ " names="
                        ^ String.concat "," decoded.mapped_names)
             (List.exists
                (fun mapping ->
                  String.equal mapping.Source_map.source "recovery-v2.pascard"
                  && source_map_name_for stable_name mapping.Source_map.name)
                decoded.named_mappings))
         stable_names;
       (match value.typed.P.body with
        | [ P.V2_case { scrutinee; span = _case_span; _ } ] ->
            assert_mapping_at "fc05.redeemer.projection"
              (match scrutinee with
               | P.Context_redeemer { projection_span; _ } -> projection_span
               | _ -> assert_failure "missing typed redeemer projection")
            (* Lane 88: the dispatch binder is inlined at O1, so the
               case_span has no stable node (evidence marks it
               retained); the redeemer projection above still pins the
               dispatch site. *)
        | _ -> assert_failure "missing typed FC05 case for source map");
       (match value.typed.P.body with
        | [ P.V2_case { arms; _ } ] ->
            List.iter
              (fun (arm : P.v2_case_arm) ->
                let label =
                  if String.equal arm.P.constructor.P.spelling "Claim" then
                    "claim"
                  else "cancel"
                in
                match arm.P.body with
                | P.V2_require
                    (P.V2_signed_by
                       { signer = P.Bytes_lit (_, signer_use_span); _ }, _)
                  :: rest ->
                    assert_mapping_at ("fc05." ^ label ^ ".signer")
                      signer_use_span;
                    (match label, rest with
                     | "claim",
                       P.V2_require
                         (P.V2_validity_starts_at_or_after _, validity_span)
                       :: P.V2_require
                            (P.V2_value_paid_to_at_least _, paid_span) :: _ ->
                         assert_mapping_at "fc05.claim.validity" validity_span;
                         assert_mapping_at "fc05.claim.paid.loop" paid_span
                     | _ -> ())
                | _ -> assert_failure (label ^ " arm has no signer"))
              arms
        | _ -> assert_failure "missing typed FC05 arms for source map")
       in
  ignore value

let test_backend_live_evaluation_matrix _ =
  let artifact =
    compiled_artifact "live compile"
      (V2.compile_source ~filename:"recovery-v2.pascard" source)
  in
  let fingerprint = artifact.build_fingerprint in
  let retained () = assert_equal fingerprint artifact.build_fingerprint in
  let claim outputs signers lower =
    spending_data ~redeemer:0 ~signatories:signers ~validity_lower:lower ~outputs
  in
  let cancel =
    spending_data ~redeemer:1 ~signatories:[ key_custodian ] ~validity_lower:0
      ~outputs:[ ("not-claim", 0) ]
  in
  let accept label data =
    retained (); expect_unit label (Eval.evaluate_validator_with_data artifact data); retained ()
  in
  let reject label data =
    retained (); expect_failure label (Eval.evaluate_validator_with_data artifact data); retained ()
  in
  accept "claim" (claim [ (key_beneficiary, 40) ] [ key_beneficiary ] 1000);
  reject "wrong signer" (claim [ (key_beneficiary, 40) ] [ key_custodian ] 1000);
  reject "missing signer" (claim [ (key_beneficiary, 40) ] [] 1000);
  reject "early validity" (claim [ (key_beneficiary, 40) ] [ key_beneficiary ] 999);
  reject "underpayment" (claim [ (key_beneficiary, 39) ] [ key_beneficiary ] 1000);
  reject "wrong address" (claim [ (key_custodian, 40) ] [ key_beneficiary ] 1000);
  (* Lane 97: every output counts — including byte-identical ones. *)
  (* Limit removal, 2026-10-14: the paid walk reads output 9. *)
  accept "ninth output"
    (claim (List.init 9 (fun i -> (key_beneficiary, i + 5))) [ key_beneficiary ] 1000);
  accept "eight outputs"
    (claim (List.init 8 (fun i -> (key_beneficiary, i + 5))) [ key_beneficiary ] 1000);
  accept "eight identical outputs"
    (claim (List.init 8 (fun _ -> (key_beneficiary, 5))) [ key_beneficiary ] 1000);
  let eight_signers =
    key_beneficiary :: List.init 7 (fun i -> "claim-signer-" ^ string_of_int i)
  in
  accept "claim with eight signers" (claim [ (key_beneficiary, 40) ] eight_signers 1000);
  accept "claim with ninth signer after early beneficiary"
    (claim [ (key_beneficiary, 40) ] (eight_signers @ [ "extra" ]) 1000);
  reject "malformed Claim-only schema"
    (alter_txinfo_field 2 (U.DataList [ U.I Z.zero ])
       (claim [ (key_beneficiary, 40) ] [ key_beneficiary ] 1000));
  accept "cancel" cancel;
  let eight_cancel_signers =
    key_custodian :: List.init 7 (fun i -> "cancel-signer-" ^ string_of_int i)
  in
  let cancel_with signatories outputs =
    spending_data ~redeemer:1 ~signatories ~validity_lower:0 ~outputs
  in
  accept "cancel with eight signers"
    (cancel_with eight_cancel_signers [ ("other", 0) ]);
  accept "cancel with ninth signer after early custodian"
    (cancel_with (eight_cancel_signers @ [ "extra" ]) [ ("other", 0) ]);
  accept "cancel does not inspect nine outputs"
    (cancel_with [ key_custodian ] (List.init 9 (fun i -> ("other", i))));
  accept "cancel lazy over malformed outputs"
    (alter_txinfo_field 2 (U.B (Bytes.of_string "malformed")) cancel);
  accept "cancel lazy over malformed validity"
    (alter_txinfo_field 7 (U.B (Bytes.of_string "malformed")) cancel);
  reject "missing custodian"
    (spending_data ~redeemer:1 ~signatories:[] ~validity_lower:0
       ~outputs:[ ("not-claim", 0) ]);
  reject "unknown tag"
    (claim [ (key_beneficiary, 40) ] [ key_beneficiary ] 1000
     |> alter_redeemer (U.I (Z.of_int 2)));
  reject "non-integer redeemer"
    (alter_redeemer (U.B (Bytes.of_string "not-an-integer"))
       (claim [ (key_beneficiary, 40) ] [ key_beneficiary ] 1000));
  reject "wrong ScriptContext constructor"
    (alter_context_tag Z.one (claim [ (key_beneficiary, 40) ] [ key_beneficiary ] 1000));
  reject "missing ScriptContext field"
    (alter_context_fields (drop_at 2)
       (claim [ (key_beneficiary, 40) ] [ key_beneficiary ] 1000));
  reject "extra ScriptContext field"
    (alter_context_fields (fun fields -> fields @ [ U.I Z.zero ])
       (claim [ (key_beneficiary, 40) ] [ key_beneficiary ] 1000));
  reject "wrong TxInfo constructor"
    (alter_txinfo_tag Z.one (claim [ (key_beneficiary, 40) ] [ key_beneficiary ] 1000))

let test_constructor_order_is_semantic _ =
  let swapped = Str.global_replace (Str.regexp "(Claim, Cancel)")
      "(Cancel, Claim)" source
  in
  let swapped = Str.global_replace (Str.regexp "  Claim: begin")
      "  Claim: begin" swapped in
  let nominal = compiled_artifact "nominal compile"
      (V2.compile_source ~filename:"recovery-v2.pascard" source)
  in
  let reversed = compiled_artifact "swapped compile"
      (V2.compile_source ~filename:"recovery-v2.pascard"
         swapped)
  in
  assert_bool "constructor order changes artifact"
    (nominal.build_fingerprint <> reversed.build_fingerprint);
  expect_unit "swapped Cancel tag 0"
    (Eval.evaluate_validator_with_data reversed
       (spending_data ~redeemer:0 ~signatories:[ key_custodian ]
          ~validity_lower:0 ~outputs:[ ("not-claim", 0) ]));
  expect_unit "swapped Claim tag 1"
    (Eval.evaluate_validator_with_data reversed
       (spending_data ~redeemer:1 ~signatories:[ key_beneficiary ]
          ~validity_lower:1000 ~outputs:[ (key_beneficiary, 40) ]))

let test_public_typed_boundary_rejects_forged_tag _ =
  let value = parsed source in
  let action = List.hd value.typed.P.actions in
  let constructors =
    match action.P.constructors with
    | first :: rest -> { first with P.tag = 1 } :: rest
    | [] -> assert_failure "RecoveryAction has no constructors"
  in
  let typed = { value.typed with P.actions = [ { action with P.constructors } ] } in
  assert_typed_rejected "forged typed tag" typed

let test_literal_identity_is_byte_sensitive _ =
  let mixed_source =
    Str.global_replace (Str.regexp "SignedBy(beneficiary)")
      "SignedBy(Beneficiary)" source
  in
  (* FAM-2 interaction (user decision 2026-11-03): the signer is now a
     declared const, and const references normalize case at the surface
     (the nominals feature), so the mixed-case spelling compiles. It must
     resolve to the very same bytes; byte-sensitivity is enforced at the
     typed boundary below. *)
  let source_outcome =
    V2.compile_source ~filename:"recovery-v2.pascard" mixed_source
  in
  let nominal_outcome =
    V2.compile_source ~filename:"recovery-v2.pascard" source
  in
  (match
     ( source_outcome.Cabol_backend.Compile.artifacts,
       nominal_outcome.Cabol_backend.Compile.artifacts )
   with
   | Some mixed_arts, Some nominal_arts ->
       assert_equal
         ~msg:"mixed-case const ref resolves to the same bytes"
         nominal_arts.uplc_text mixed_arts.uplc_text
   | _ -> assert_failure "mixed-case and nominal sources must both compile");
  let mixed_typed =
    map_claim_body (parsed source).typed (function
      | P.V2_require
          (P.V2_signed_by ({ signer = _; _ } as predicate), span) :: rest ->
          P.V2_require
            (P.V2_signed_by
               { predicate with
                 signer = P.Bytes_lit ("Beneficiary", predicate.span) },
             span)
          :: rest
      | _ -> assert_failure "unexpected Claim shape")
  in
  assert_typed_rejected "forged mixed-case typed literal" mixed_typed

let test_public_typed_boundary_rejects_forged_identity _ =
  let value = parsed source in
  let action = List.hd value.typed.P.actions in
  let forged_owner =
    match action.P.constructors with
    | first :: rest ->
        { first with P.owner = { first.P.owner with P.kind = P.Variant } }
        :: rest
    | [] -> assert_failure "RecoveryAction has no constructors"
  in
  assert_typed_rejected "forged owner kind"
    { value.typed with P.actions = [ { action with P.constructors = forged_owner } ] };
  let forged_constructor_span =
    match action.P.constructors with
    | first :: rest -> { first with P.span = action.P.span } :: rest
    | [] -> assert_failure "RecoveryAction has no constructors"
  in
  assert_typed_rejected "forged constructor span"
    { value.typed with
      P.actions = [ { action with P.constructors = forged_constructor_span } ] };
  let forged_arm_constructor =
    with_case_arms value.typed (fun arms ->
        match arms with
        | first :: rest ->
            { first with
              P.constructor =
                { first.P.constructor with P.span = value.typed.P.span } }
            :: rest
        | [] -> assert_failure "FC05 case has no arms")
  in
  assert_typed_rejected "forged arm constructor span" forged_arm_constructor

let test_public_typed_boundary_rejects_forged_source_provenance _ =
  let value = parsed source in
  let forged_arm_span =
    with_case_arms value.typed (fun arms ->
        match arms with
        | first :: rest -> { first with P.span = value.typed.P.span } :: rest
        | [] -> assert_failure "FC05 case has no arms")
  in
  assert_typed_rejected "forged arm span" forged_arm_span;
  let invalid_location =
    map_claim_body value.typed (function
      | P.V2_require
          (P.V2_signed_by predicate, span) :: rest ->
          let bad_span =
            { span with
              S.start_pos =
                S.make_position ~offset:(String.length source + 1)
                  ~line:999999 ~column:999999 }
          in
          P.V2_require (P.V2_signed_by predicate, bad_span) :: rest
      | _ -> assert_failure "unexpected Claim shape")
  in
  assert_typed_rejected "out-of-range typed position" invalid_location;
  let unrelated_source =
    Str.global_replace (Str.regexp "CanonicalRecoveryVaultV2") "OtherVault" source
  in
  let unrelated =
    V2.compile_typed ~filename:"recovery-v2.pascard" ~source:unrelated_source
      value.typed
  in
  assert_equal None unrelated.Cabol_backend.Compile.artifacts;
  assert_bool "unrelated source has actionable diagnostic"
    (Cabol_backend.Diagnostic.has_error unrelated.Cabol_backend.Compile.diagnostics);
  let filename_mismatch =
    V2.compile_typed ~filename:"different.pascard" ~source value.typed
  in
  assert_equal None filename_mismatch.Cabol_backend.Compile.artifacts;
  assert_bool "filename mismatch has actionable diagnostic"
    (Cabol_backend.Diagnostic.has_error
       filename_mismatch.Cabol_backend.Compile.diagnostics)

let test_typed_action_case _ =
  let value = parsed source in
  assert_equal 1 (List.length value.surface.S.actions);
  let action = List.hd value.surface.S.actions in
  assert_equal "RecoveryAction" action.S.name.S.spelling;
  assert_equal 3 action.S.span.S.start_pos.line;
  assert_equal [ "Claim"; "Cancel" ]
    (List.map (fun (constructor : S.ident) -> constructor.S.spelling)
       action.S.constructors);
  assert_equal 1 (List.length value.typed.P.actions);
  let typed_action = List.hd value.typed.P.actions in
  assert_equal "RecoveryAction" typed_action.P.spelling;
  assert_equal [ ("Claim", 0); ("Cancel", 1) ]
    (List.map
       (fun (constructor : P.v2_action_constructor) ->
         constructor.P.spelling, constructor.P.tag)
       typed_action.P.constructors);
  match value.surface.S.body, value.typed.P.body with
  | [ S.V2_case { scrutinee; arms; _ } ],
    [ P.V2_case
        { scrutinee = typed_scrutinee; action = case_action; arms = typed_arms; _ } ] ->
      assert_equal 2 (List.length arms);
      assert_equal 2 (List.length typed_arms);
      (match scrutinee with
       | S.Context_redeemer { context; projection; action_type; span } ->
           assert_equal "Context" context.S.spelling;
           assert_equal "Redeemer" projection.S.spelling;
           assert_equal "RecoveryAction" action_type.S.spelling;
           assert_equal 7 span.S.start_pos.line
       | _ -> assert_failure "surface case scrutinee is not Context.Redeemer");
      (match typed_scrutinee with
       | P.Context_redeemer { context; action_type; _ } ->
           assert_bool "Context binding is immutable" context.P.immutable;
           assert_equal "Context" context.P.spelling;
           assert_equal P.ScriptContext
             (match context.P.typ with P.Scalar typ -> typ | P.Nominal _ -> P.Integer);
           assert_equal "RecoveryAction" action_type.P.spelling
       | _ -> assert_failure "typed case scrutinee is not Context.Redeemer");
      assert_equal [ "Claim"; "Cancel" ]
        (List.map (fun (arm : P.v2_case_arm) -> arm.P.constructor.P.spelling)
           typed_arms);
      assert_bool "typed case retains the unique action identity"
        (case_action.P.id = typed_action.P.id);
      assert_bool "typed scrutinee retains the unique action identity"
        (match typed_scrutinee with
         | P.Context_redeemer { action_type; _ } ->
             action_type.P.id = typed_action.P.id
         | _ -> false);
      List.iter
        (fun (arm : P.v2_case_arm) ->
          assert_equal typed_action.P.id arm.P.constructor.P.owner.P.id)
        typed_arms;
      let first_arm = List.hd arms in
      assert_equal 8 first_arm.S.span.S.start_pos.line;
      (match first_arm.S.body with
       | S.V2_require { span; _ } :: _ ->
           assert_equal 9 span.S.start_pos.line
       | _ -> assert_failure "Claim arm lost its first requirement span")
  | _ -> assert_failure "recovery source did not produce one typed case"

let test_pretty_roundtrip _ =
  let value = parsed source in
  let formatted = V2.pretty value.surface in
  assert_bool "pretty output retains action declaration"
    (String.contains formatted '(' && String.contains formatted ',');
  assert_bool "pretty output retains redeemer case"
    (String.length formatted > 0 &&
     let lower = String.lowercase_ascii formatted in
     try ignore (Str.search_forward (Str.regexp "case context.redeemer") lower 0); true
     with Not_found -> false);
  let reparsed = parsed formatted in
  assert_bool "pretty/reparse preserves typed semantics"
    (P.equal_v2_semantic value.typed reparsed.typed)

let test_mixed_keyword_case _ =
  let mixed =
    List.fold_left
      (fun text (lower, mixed) ->
        Str.global_replace (Str.regexp lower) mixed text)
      source
      [ ("program", "PrOgRaM"); ("params", "PaRaMs");
        ("type", "TyPe"); ("begin", "BeGiN"); ("case", "CaSe");
        ("of", "Of"); ("require", "ReQuIrE"); ("accept", "AcCePt");
        ("end", "EnD") ]
  in
  let value = parsed mixed in
  let constructors = (List.hd value.surface.S.actions).S.constructors in
  assert_equal "Claim" (List.hd constructors).S.spelling;
  assert_equal "Cancel" (List.hd (List.tl constructors)).S.spelling

let test_diagnostics _ =
  let check label replacement code line column =
    let changed =
      let needle, replacement = replacement in
      let index =
        try Some (Str.search_forward (Str.regexp_string needle) source 0)
        with Not_found -> None
      in
      match index with
      | None -> assert_failure (label ^ ": source needle missing")
      | Some index ->
          String.sub source 0 index ^ replacement
          ^ String.sub source (index + String.length needle)
              (String.length source - index - String.length needle)
    in
    let ds = diagnostics changed in
    assert_bool (label ^ ": diagnostic code") (has_code code ds);
    let diagnostic = List.find (fun (d : S.diagnostic) -> d.code = code) ds in
    assert_equal ~msg:(label ^ ": line") ~printer:string_of_int line
      diagnostic.S.primary.S.start_pos.line;
    assert_equal ~msg:(label ^ ": column") ~printer:string_of_int column
      diagnostic.S.primary.S.start_pos.column
  in
  check "unknown constructor" ("Claim:", "Unknown:") "PASC-P5-E017" 8 3;
  check "duplicate constructor" ("Claim, Cancel", "Claim, Claim") "PASC-P5-E015" 3 31;
  check "wrong projection" ("Context.Redeemer", "Context.Tx") "PASC-P5-E018" 7 16;
  check "wrong branch shape" ("    accept\n  end;\n  Cancel:", "  end;\n  Cancel:")
    "PASC-P5-E019" 8 3;
  let check_code label changed code =
    assert_bool (label ^ ": diagnostic code") (has_code code (diagnostics changed))
  in
  check_code "unknown action" (Str.global_replace
    (Str.regexp "type RecoveryAction = (Claim, Cancel);\n") "" source) "PASC-P5-E016";
  check_code "missing Claim arm" (Str.global_replace
    (Str.regexp
       "  Claim: begin\n    require Context.Tx.SignedBy(beneficiary);\n    require Context.Validity.StartsAtOrAfter(1000);\n    require Context.Tx.ValuePaidToAtLeast(beneficiary, 40);\n    accept\n  end;\n") "" source) "PASC-P5-E016";
  check_code "duplicate arm" (Str.global_replace
    (Str.regexp "  Cancel: begin") "  Claim: begin" source) "PASC-P5-E021";
  check_code "extra constructor" (Str.global_replace
    (Str.regexp "(Claim, Cancel)") "(Claim, Cancel, Other)" source) "PASC-P5-E016";
  check_code "extra arm" (Str.global_replace
    (Str.regexp "  Cancel: begin") "  Other: begin" source) "PASC-P5-E017"
  ; check_code "zero constructors"
      (Str.global_replace (Str.regexp "(Claim, Cancel)") "()" source) "PASC-P5-E010";
    check_code "one constructor"
      (Str.global_replace (Str.regexp "(Claim, Cancel)") "(Claim)" source)
      "PASC-P5-E016";
    check_code "invalid constructor set"
      (Str.global_replace (Str.regexp "(Claim, Cancel)") "(Foo, Bar)" source)
      "PASC-P5-E016";
    check_code "negative deadline"
      (Str.global_replace (Str.regexp "StartsAtOrAfter(1000)")
         "StartsAtOrAfter(-1)" source) "PASC-P5-E009";
    check_code "negative payout"
      (Str.global_replace (Str.regexp "ValuePaidToAtLeast(beneficiary, 40)")
         "ValuePaidToAtLeast(beneficiary, -1)" source) "PASC-P5-E009";
    check_code "out-of-range deadline"
      (Str.global_replace (Str.regexp "StartsAtOrAfter(1000)")
         "StartsAtOrAfter(999999999999999999999999999999999999999999)" source)
      "PASC-P5-E009";
    check_code "out-of-range payout"
      (Str.global_replace (Str.regexp "ValuePaidToAtLeast(beneficiary, 40)")
         "ValuePaidToAtLeast(beneficiary, 999999999999999999999999999999999999999999)"
         source) "PASC-P5-E009"

let test_declaration_order_is_typed _ =
  let swapped = Str.global_replace (Str.regexp "(Claim, Cancel)") "(Cancel, Claim)" source in
  let value = parsed swapped in
  let typed_action = List.hd value.typed.P.actions in
  assert_equal [ ("Cancel", 0); ("Claim", 1) ]
    (List.map
       (fun (constructor : P.v2_action_constructor) ->
         constructor.P.spelling, constructor.P.tag)
       typed_action.P.constructors);
  match value.typed.P.body with
  | [ P.V2_case
        { scrutinee = P.Context_redeemer { action_type; _ }; action; arms; _ } ] ->
      assert_equal ~printer:string_of_int typed_action.P.id action.P.id;
      assert_equal ~printer:string_of_int typed_action.P.id action_type.P.id;
      assert_equal
        ~printer:(fun values ->
          String.concat ";"
            (List.map
               (fun (name, tag, owner) ->
                 Printf.sprintf "%s/%d/%d" name tag owner)
               values))
        [ ("Claim", 1, typed_action.P.id); ("Cancel", 0, typed_action.P.id) ]
        (List.map
           (fun (arm : P.v2_case_arm) ->
             arm.P.constructor.P.spelling, arm.P.constructor.P.tag,
             arm.P.constructor.P.owner.P.id)
           arms)
  | _ -> assert_failure "swapped declaration did not produce one typed case"

let test_action_declaration_identity _ =
  (* Action type spelling is not a selector: any name with a valid
     (Claim, Cancel) or (Claim, Refund) pair is admitted at resolve. *)
  let renamed =
    Str.global_replace (Str.regexp "type RecoveryAction") "type WrongAction" source
  in
  let value = parsed renamed in
  assert_equal "WrongAction" (List.hd value.surface.S.actions).S.name.S.spelling;
  assert_equal "WrongAction" (List.hd value.typed.P.actions).P.spelling;
  let check label changed expected_line expected_column =
    let ds = diagnostics changed in
    assert_bool (label ^ ": action diagnostic") (has_code "PASC-P5-E016" ds);
    let found = diagnostic "PASC-P5-E016" ds in
    assert_equal ~msg:(label ^ ": precise declaration location")
      ~printer:string_of_int expected_line found.S.primary.S.start_pos.line;
    assert_equal ~msg:(label ^ ": declaration column") ~printer:string_of_int expected_column
      found.S.primary.S.start_pos.column
  in
  check "duplicate same-name declarations"
    (Str.global_replace (Str.regexp "type RecoveryAction = (Claim, Cancel);\n")
       "type RecoveryAction = (Claim, Cancel);\ntype recoveryaction = (Claim, Cancel);\n"
       source)
    4 6;
  check "multiple distinct declarations"
    (Str.global_replace (Str.regexp "type RecoveryAction = (Claim, Cancel);\n")
       "type RecoveryAction = (Claim, Cancel);\ntype OtherAction = (Claim, Cancel);\n"
       source)
    4 6;
  check "missing action declaration"
    (Str.global_replace
       (Str.regexp "type RecoveryAction = (Claim, Cancel);\n") "" source)
    6 3;
  check "three constructors rejected"
    (Str.global_replace (Str.regexp "(Claim, Cancel)") "(Claim, Cancel, Other)"
       source)
    3 6;
  check "invalid constructor pair rejected"
    (Str.global_replace (Str.regexp "(Claim, Cancel)") "(Alpha, Beta)" source)
    3 6

let test_case_separators _ =
  let missing =
    Str.global_replace (Str.regexp "  end;\n  Cancel:") "  end\n  Cancel:" source
  in
  let missing_diagnostic = diagnostic "PASC-P5-E010" (diagnostics missing) in
  assert_equal ~printer:string_of_int 14 missing_diagnostic.S.primary.S.start_pos.line;
  assert_equal ~printer:string_of_int 3 missing_diagnostic.S.primary.S.start_pos.column;
  let trailing =
    Str.global_replace (Str.regexp "  end\n  end\nend.")
      "  end;\n  end\nend." source
  in
  let trailing_diagnostic = diagnostic "PASC-P5-E010" (diagnostics trailing) in
  assert_equal ~printer:string_of_int 17 trailing_diagnostic.S.primary.S.start_pos.line;
  assert_equal ~printer:string_of_int 6 trailing_diagnostic.S.primary.S.start_pos.column;
  ignore (parsed source)

let test_eof_diagnostic_retains_filename _ =
  let truncated = String.sub source 0 (String.length source - 1) in
  let ds =
    match V2.parse ~filename:"caller-recovery.pascard" truncated with
    | Ok _ -> assert_failure "truncated source unexpectedly parsed"
    | Error (Cabol_pascard.Surface_bridge.Diagnostics diagnostics) -> diagnostics
    | Error error ->
        assert_failure (Cabol_pascard.Surface_bridge.error_to_string error)
  in
  let found = diagnostic "PASC-P5-E010" ds in
  assert_equal "caller-recovery.pascard" found.S.primary.S.filename;
  assert_equal ~printer:string_of_int 19 found.S.primary.S.start_pos.line;
  assert_equal ~printer:string_of_int 4 found.S.primary.S.start_pos.column

let test_missing_arm_location _ =
  let changed =
    Str.global_replace
      (Str.regexp
         "  Claim: begin\n    require Context.Tx.SignedBy(beneficiary);\n    require Context.Validity.StartsAtOrAfter(1000);\n    require Context.Tx.ValuePaidToAtLeast(beneficiary, 40);\n    accept\n  end;\n")
      "" source
  in
  let found = diagnostic "PASC-P5-E016" (diagnostics changed) in
  assert_equal 3 found.S.primary.S.start_pos.line;
  assert_equal 1 found.S.primary.S.start_pos.column

let test_backend_emits_artifact _ =
  let outcome = V2.compile_source ~filename:"recovery-v2.pascard" source in
  match outcome.Cabol_backend.Compile.artifacts with
  | Some artifact ->
      assert_bool "FC05 artifact has UPLC" (String.length artifact.uplc_text > 0);
      assert_bool "FC05 artifact has a source map"
        (Option.is_some artifact.source_map_v3);
      assert_bool "FC05 artifact has no error diagnostics"
        (not (Cabol_backend.Diagnostic.has_error
                outcome.Cabol_backend.Compile.diagnostics))
  | None ->
      assert_failure
        ("FC05 lowering did not produce an artifact: "
        ^ String.concat "\n"
            (List.map Cabol_backend.Diagnostic.to_string
               outcome.Cabol_backend.Compile.diagnostics))

let source_with_nominals ~action ~claim ~cancel =
  source
  |> Str.global_replace (Str.regexp "RecoveryAction") action
  |> Str.global_replace (Str.regexp "Claim") claim
  |> Str.global_replace (Str.regexp "Cancel") cancel

let assert_source_compiles label source =
  let outcome = V2.compile_source ~filename:"recovery-v2.pascard" source in
  match outcome.Cabol_backend.Compile.artifacts with
  | Some artifact ->
      assert_bool (label ^ ": lowered UPLC")
        (String.length artifact.uplc_text > 0);
      assert_bool (label ^ ": source map")
        (Option.is_some artifact.source_map_v3);
      outcome
  | None ->
      assert_failure
        (label ^ ": compile_source rejected nominal spelling: "
        ^ String.concat "\n"
            (List.map Cabol_backend.Diagnostic.to_string
               outcome.Cabol_backend.Compile.diagnostics))

let assert_source_rejected label expected_code source =
  let outcome = V2.compile_source ~filename:"recovery-v2.pascard" source in
  assert_equal ~msg:(label ^ ": artifacts") None
    outcome.Cabol_backend.Compile.artifacts;
  assert_bool (label ^ ": actionable diagnostic")
    (Cabol_backend.Diagnostic.has_error outcome.Cabol_backend.Compile.diagnostics);
  assert_bool (label ^ ": existing diagnostic code")
    (List.exists
       (fun (diagnostic : Cabol_backend.Diagnostic.t) ->
         String.equal diagnostic.code expected_code)
       outcome.Cabol_backend.Compile.diagnostics)

let test_compile_source_accepts_normalized_nominals _ =
  let spellings =
    [ "lower RecoveryAction", "recoveryaction", "Claim", "Cancel";
      "upper RecoveryAction", "RECOVERYACTION", "Claim", "Cancel";
      "mixed RecoveryAction", "rEcOvErYaCtIoN", "Claim", "Cancel";
      "lower Claim", "RecoveryAction", "claim", "Cancel";
      "upper Claim", "RecoveryAction", "CLAIM", "Cancel";
      "mixed Claim", "RecoveryAction", "cLaIm", "Cancel";
      "lower Cancel", "RecoveryAction", "Claim", "cancel";
      "upper Cancel", "RecoveryAction", "Claim", "CANCEL";
      "mixed Cancel", "RecoveryAction", "Claim", "cAnCeL";
      "all mixed", "rEcOvErYaCtIoN", "claim", "CANCEL" ]
  in
  List.iter
    (fun (label, action, claim, cancel) ->
      ignore
        (assert_source_compiles label
           (source_with_nominals ~action ~claim ~cancel)))
    spellings

let test_normalized_nominals_retain_provenance _ =
  let action_name = "rEcOvErYaCtIoN" in
  let claim_name = "cLaIm" in
  let cancel_name = "CANCEL" in
  let mixed = source_with_nominals ~action:action_name ~claim:claim_name
      ~cancel:cancel_name in
  ignore (assert_source_compiles "provenance" mixed);
  let value = parsed mixed in
  let surface_action = List.hd value.surface.S.actions in
  let typed_action = List.hd value.typed.P.actions in
  assert_equal action_name surface_action.S.name.S.spelling;
  assert_equal action_name typed_action.P.spelling;
  assert_equal surface_action.S.span typed_action.P.span;
  assert_equal [ claim_name; cancel_name ]
    (List.map (fun (constructor : S.ident) -> constructor.S.spelling)
       surface_action.S.constructors);
  assert_equal [ claim_name; cancel_name ]
    (List.map
       (fun (constructor : P.v2_action_constructor) ->
         constructor.P.spelling)
       typed_action.P.constructors);
  List.iter2
    (fun (surface_constructor : S.ident)
         (typed_constructor : P.v2_action_constructor) ->
      assert_equal surface_constructor.S.span typed_constructor.P.span;
      assert_equal surface_action.S.span typed_constructor.P.owner.P.span)
    surface_action.S.constructors typed_action.P.constructors;
  match value.surface.S.body, value.typed.P.body with
  | [ S.V2_case { scrutinee = S.Context_redeemer { action_type; _ }; arms; _ } ],
    [ P.V2_case
        { scrutinee = P.Context_redeemer { action_type = typed_action_type; _ };
          arms = typed_arms; _ } ] ->
      assert_equal action_name action_type.S.spelling;
      assert_equal action_name typed_action_type.P.spelling;
      assert_equal surface_action.S.span typed_action_type.P.span;
      List.iter2
        (fun (surface_arm : S.v2_case_arm)
             (typed_arm : P.v2_case_arm) ->
          assert_equal surface_arm.S.span typed_arm.P.span;
          assert_equal surface_arm.S.label.S.spelling
            typed_arm.P.constructor.P.spelling;
          let declaration_constructor =
            List.find
              (fun (constructor : S.ident) ->
                constructor.S.spelling = surface_arm.S.label.S.spelling)
              surface_action.S.constructors
          in
          assert_equal declaration_constructor.S.span
            typed_arm.P.constructor.P.span)
        arms typed_arms
  | _ -> assert_failure "normalized source did not produce one typed case"

let test_compile_source_rejects_nominal_near_misses _ =
  assert_source_rejected "RecoveryActions" "PASC-P5-E016"
    (source_with_nominals ~action:"RecoveryActions" ~claim:"Claim"
       ~cancel:"Cancel");
  assert_source_rejected "Claimed" "PASC-P5-E016"
    (source_with_nominals ~action:"RecoveryAction" ~claim:"Claimed"
       ~cancel:"Cancel");
  assert_source_rejected "Cancelled" "PASC-P5-E016"
    (source_with_nominals ~action:"RecoveryAction" ~claim:"Claim"
       ~cancel:"Cancelled")

let suite =
  "recovery-vault-v2" >:::
  [ "typed action case" >:: test_typed_action_case;
    "pretty roundtrip" >:: test_pretty_roundtrip;
    "mixed keyword case" >:: test_mixed_keyword_case;
    "located diagnostics" >:: test_diagnostics;
    "declaration order tags" >:: test_declaration_order_is_typed;
    "action declaration identity" >:: test_action_declaration_identity;
    "case separators" >:: test_case_separators;
    "eof filename" >:: test_eof_diagnostic_retains_filename;
    "missing arm location" >:: test_missing_arm_location;
    "backend emits artifact" >:: test_backend_emits_artifact;
    "compile_source normalized nominals" >::
      test_compile_source_accepts_normalized_nominals;
    "normalized nominal provenance" >::
      test_normalized_nominals_retain_provenance;
    "compile_source nominal near misses" >::
      test_compile_source_rejects_nominal_near_misses;
    "artifact map and public parity" >:: test_backend_artifact_map_and_public_parity;
    "live evaluation matrix" >:: test_backend_live_evaluation_matrix;
    "constructor order is semantic" >:: test_constructor_order_is_semantic;
    "typed boundary rejects forged tag" >:: test_public_typed_boundary_rejects_forged_tag;
    "literal identity is byte-sensitive" >:: test_literal_identity_is_byte_sensitive;
    "typed boundary rejects forged identity" >:: test_public_typed_boundary_rejects_forged_identity;
    "typed boundary rejects forged provenance" >::
      test_public_typed_boundary_rejects_forged_source_provenance;
    "v2 FC05 retained artifact evidence" >:: test_v2_fc05_retained_artifact_evidence;
    "v2 FC05 parallel public determinism" >::
      test_v2_fc05_parallel_public_determinism ]

let () = run_test_tt_main suite
