(* B05: truthful public source coordinates on shipped parameterized routes.

   RED regression: the installed public call
   [Cabol_adabasic.Adabasic.Adabasic_canonical_cli.compile_source_for_output]
   must map every leading UPLC parameter binder of a parameterized validator
   to that parameter's own PARAMETER declaration and every generated use to
   the real source expression that names the parameter. At the base tip the
   binder and its uses instead inherit the validator/program primary
   coordinate (decoded 2:1).

   Physical source lines are 1-based in the parser; Source Map v3
   [original_line] is 0-based, so an expected physical line N is asserted as
   N-1. Columns are the parser's 1-based [col_start], asserted as-is. Every
   assertion states its physical source line in a comment.

   Lane 96: the bare public compile no longer lowers parameterized
   catalog-named bodies (claim.abas, cancel.abas, and the single-Claim
   control shape refuse with the ABAS-E2401 contract-route hint,
   check == compile). Their public-route coordinate and UPLC-identity pins
   below become refusal pins; coordinate truth for the enrolled route is
   pinned by the factory source-map suites
   (test_a4g_fc05_residual "source map references"/"exact joins", and the
   FC03/FC06/FC01 equivalents), and byte-identity of the enrolled artifacts
   by the factory evidence suites. Refund is not a catalog name, so it stays
   on the public compile with its coordinates and identity intact. *)

open OUnit2

module Canonical = Cabol_adabasic.Adabasic.Adabasic_canonical_cli
module Compile = Cabol_backend.Compile
module Diagnostic = Cabol_backend.Diagnostic
module Arts = Cabol_backend.Backend_artifacts
module Source_map = Cabol_backend.Source_map_v3

let resolve ?(extra = []) name fallback =
  match Sys.getenv_opt name with
  | Some path when path <> "" -> path
  | _ ->
    (match List.find_opt Sys.file_exists (fallback :: extra) with
     | Some path -> path
     | None ->
       failwith
         (Printf.sprintf "B05 needs %s (env %s) to point at its fixture"
            fallback name))

let claim_path =
  resolve
    ~extra:
      [ "../../../../examples/family/contracts/FC05-vault-claim-cancel/adabasic/claim.abas" ]
    "ADABASIC_B05_CLAIM"
    "examples/family/contracts/FC05-vault-claim-cancel/adabasic/claim.abas"

let cancel_path =
  resolve
    ~extra:
      [ "../../../../examples/family/contracts/FC05-vault-claim-cancel/adabasic/cancel.abas" ]
    "ADABASIC_B05_CANCEL"
    "examples/family/contracts/FC05-vault-claim-cancel/adabasic/cancel.abas"

let refund_path =
  resolve
    ~extra:
      [ "../../../../examples/family/contracts/FC06-htlc-hashlock/adabasic/refund.abas" ]
    "ADABASIC_B05_REFUND"
    "examples/family/contracts/FC06-htlc-hashlock/adabasic/refund.abas"

let read_file path = In_channel.with_open_bin path In_channel.input_all

(* Compile through the shipped public entry point only; the test never
   reimplements lowering. *)
let compile_public_with ?requested_optimization ~filename source =
  let outcome =
    Canonical.compile_source_for_output_with ?requested_optimization
      ~output_file:"/tmp/b05-source.uplc" ~filename source
  in
  let diagnostics =
    String.concat "; "
      (List.map Diagnostic.to_string outcome.Compile.diagnostics)
  in
  assert_bool ("public compile has error diagnostics: " ^ diagnostics)
    (not (Diagnostic.has_error outcome.Compile.diagnostics));
  match outcome.Compile.artifacts with
  | None -> assert_failure "public compile produced no artifact"
  | Some artifacts -> artifacts

let compile_public ~filename source =
  compile_public_with ~filename source

(* Lane 96: Ruling 25's O1 coordinate pins lived on the claim/control
   shapes, which now refuse the bare public compile; the surviving
   coordinate pins (refund) stay on the O3 default. *)

let decode_of (artifacts : Arts.t) =
  match artifacts.Arts.source_map_v3 with
  | None -> assert_failure "artifact ships no Source Map v3"
  | Some json -> (
    match Source_map.decode ~empty_policy:Require_nonempty json with
    | Error error ->
        assert_failure ("shipped source map does not decode: " ^ error.message)
    | Ok decoded -> decoded)

(* Ordered (line, column) pairs with multiplicity, in generated order. *)
let coordinates_of name decoded =
  List.filter_map
    (fun (mapping : Source_map.named_mapping) ->
       if String.equal mapping.name name then
         Some (mapping.original_line, mapping.original_column)
       else None)
    decoded.Source_map.named_mappings

let pair_printer (line, column) = Printf.sprintf "(%d, %d)" line column

let list_printer pairs = String.concat " " (List.map pair_printer pairs)

(* Every mapping for a parameterized route must carry the exact input
   filename the caller chose, never a synthesized or empty path. *)
let assert_exact_filename name filename decoded =
  List.iter
    (fun (mapping : Source_map.named_mapping) ->
       if String.equal mapping.name name then
         assert_equal ~msg:(name ^ " mapping source path") filename
           mapping.source)
    decoded.Source_map.named_mappings

let assert_coordinates label name expected decoded =
  assert_equal ~msg:(label ^ ": " ^ name ^ " coordinates") ~printer:list_printer
    expected (coordinates_of name decoded)

let contains text needle =
  let found = ref false in
  for i = 0 to String.length text - String.length needle do
    if String.sub text i (String.length needle) = needle then found := true
  done;
  !found

(* Lane 96: the bare public compile of a parameterized catalog-named body
   refuses with the contract-route hint (check == compile). The refusal is
   the LOWER-wrapped ABAS-E2401 hint at the VALIDATOR construct span, with
   the exact [contract compile --validator ...] command the enrolled route
   runs. [validator_line] is the physical VALIDATOR line (1-based). *)
let assert_public_refuses label ~filename ~validator_hint ~validator_line
    source =
  let outcome =
    Canonical.compile_source_for_output_with ~output_file:"/tmp/b05-source.uplc"
      ~filename source
  in
  let text =
    String.concat "; "
      (List.map Diagnostic.to_string outcome.Compile.diagnostics)
  in
  assert_bool
    (label ^ " public compile produced an artifact: " ^ text)
    (Option.is_none outcome.Compile.artifacts);
  assert_bool
    (label ^ " refusal names ABAS-E2401: " ^ text)
    (contains text "[ABAS-E2401]");
  assert_bool
    (label ^ " refusal carries the contract-route hint: " ^ text)
    (contains text "carries PARAMETER bindings for the contract route");
  assert_bool
    (label ^ " refusal names the contract command: " ^ text)
    (contains text ("contract compile --validator " ^ validator_hint));
  assert_bool
    (label ^ " refusal at the validator span: " ^ text)
    (contains text (Printf.sprintf ":%d:1:" validator_line))

let assert_uplc_identity label (artifacts : Arts.t) pretty_sha compact_sha =
  assert_equal ~msg:(label ^ " pretty UPLC identity") ~printer:(fun v -> v)
    pretty_sha
    (Digest.to_hex (Digest.string artifacts.Arts.uplc_text));
  match artifacts.Arts.uplc_compact_text with
  | Some compact ->
      assert_equal ~msg:(label ^ " compact UPLC identity") ~printer:(fun v -> v)
        compact_sha
        (Digest.to_hex (Digest.string compact))
  | None -> assert_failure (label ^ " ships no compact UPLC")

(* FC05 Claim (claim.abas), physical lines (LD-A4, lane 89: the ELSE
   REQUIRE TRUE filler is gone, so downstream lines moved up by two):
   4 PARAMETER Beneficiary   5 PARAMETER Deadline   6 PARAMETER MinimumPaid
   9   IF OUTPUT_PAID_TO(Output, Beneficiary) THEN          [col 29]
   13 REQUIRE TRANSACTION_SIGNED_BY(Beneficiary)            [col 31]
   14 REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(Deadline) [col 49]
   15 REQUIRE Paid >= MinimumPaid                           [col 17] *)
(* Lane 96: the bare public compile of the FC05 Claim stem refuses with the
   contract-route hint (check == compile) instead of lowering. Coordinate
   truth for this shape on the enrolled route is pinned by the factory
   source-map suites; UPLC byte-identity of the enrolled artifact by the
   factory evidence suites. *)
let test_claim_bare_compile_refuses _ =
  let filename = claim_path in
  assert_public_refuses "claim" ~filename ~validator_hint:"Claim"
    ~validator_line:3 (read_file filename)

(* Lane 96: the bare check of the FC05 Claim stem refuses with the same
   ABAS-E2401 hint code, text and validator span the bare compile emits
   (R3-N3 option (a)). *)
let test_claim_bare_check_refuses _ =
  let filename = claim_path in
  (match Canonical.check_source ~filename (read_file filename) with
  | Ok _ -> assert_failure "claim bare check must refuse with ABAS-E2401"
  | Error error ->
      let text = Cabol_adabasic.Syntax.error_to_string error in
      assert_bool
        ("claim bare check names ABAS-E2401: " ^ text)
        (contains text "[ABAS-E2401]");
      assert_bool
        ("claim bare check carries the contract-route hint: " ^ text)
        (contains text "carries PARAMETER bindings for the contract route");
      assert_bool
        ("claim bare check at the validator span: " ^ text)
        (contains text ":3:1:"))

(* Control: the same supported Claim semantics with moved coordinates. Two
   leading REM lines shift every physical line down by two, and one extra
   space moves the paid-to Beneficiary use from column 29 to 30. Layout:
   6 PARAMETER Beneficiary   7 PARAMETER Deadline   8 PARAMETER MinimumPaid
   11   IF OUTPUT_PAID_TO(Output,  Beneficiary) THEN        [col 30]
   17 REQUIRE TRANSACTION_SIGNED_BY(Beneficiary)            [col 31]
   18 REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(Deadline) [col 49]
   19 REQUIRE Paid >= MinimumPaid                           [col 17] *)
let control_source =
  String.concat "\n"
    [ "REM B05 control: shifted physical layout";
      "REM second noise line";
      "CONTRACT FamilyVaultClaim";
      "TARGET Cardano.PlutusV3";
      "VALIDATOR Claim SPENDING";
      "PARAMETER Beneficiary AS PaymentKeyHash";
      "PARAMETER Deadline AS PosixTime";
      "PARAMETER MinimumPaid AS Lovelace";
      "DIM Paid AS Lovelace";
      "FOR EACH Output IN TRANSACTION OUTPUTS";
      "  IF OUTPUT_PAID_TO(Output,  Beneficiary) THEN";
      "    SUM Output.Lovelace INTO Paid";
      "  ELSE";
      "    REQUIRE TRUE";
      "  END IF";
      "NEXT Output";
      "REQUIRE TRANSACTION_SIGNED_BY(Beneficiary)";
      "REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(Deadline)";
      "REQUIRE Paid >= MinimumPaid";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT" ]

(* Lane 96: the single-Claim control shape is a catalog-named parameterized
   no-CONTEXT body, so the bare public compile refuses with the
   contract-route hint (VALIDATOR at physical line 5: two REM lines shift
   the layout) instead of lowering with moved coordinates. *)
let test_control_bare_compile_refuses _ =
  assert_public_refuses "control" ~filename:"claim-control.abas"
    ~validator_hint:"Claim" ~validator_line:5 control_source

(* Cancel (cancel.abas): Custodian declared physical line 4, used by the
   signer REQUIRE on physical line 5 at column 31. *)
(* Lane 96: the bare public compile of the FC05 Cancel stem refuses with the
   contract-route hint (check == compile) instead of lowering. Coordinate
   truth for this shape on the enrolled route is pinned by the factory
   source-map suites. *)
let test_cancel_bare_compile_refuses _ =
  let filename = cancel_path in
  assert_public_refuses "cancel" ~filename ~validator_hint:"Cancel"
    ~validator_line:3 (read_file filename)

(* Refund (refund.abas): Seller declared physical line 4 and used by the
   signer REQUIRE on physical line 7 (column 31); Deadline declared physical
   line 5 and used by the validity REQUIRE on physical line 6 (column 49). *)
let test_refund_parameter_truth _ =
  let filename = refund_path in
  let artifacts = compile_public ~filename (read_file filename) in
  let decoded = decode_of artifacts in
  (* Cost-exp run 4 (one-compare), 2026-10-25: the single deadline
     compare emits the downstream continuation once, so the O3 factoring
     no longer duplicates the shared call: one binder and one use-site
     mapping per parameter. No novel coordinates. *)
  assert_coordinates "refund" "adabasic_parameter_0"
    [ (3, 1); (6, 31) ]
    decoded;
  assert_coordinates "refund" "adabasic_parameter_1"
    [ (4, 1); (5, 49) ]
    decoded;
  (* Lane 48r3: same general spending purpose gate as cancel (SPENDING
     ACCEPT validator); O3 emits six (2, 1) ctx mappings instead of three,
     all at the validator span. *)
  assert_coordinates "refund" "ctx"
    [ (2, 1); (2, 1); (2, 1); (2, 1); (2, 1); (2, 1) ]
    decoded;
  assert_exact_filename "adabasic_parameter_1" filename decoded;
  (* Limit removal, 2026-10-14: pretty identity
     7f3f2a8b3ab5738b776a6c723f127376 -> ca8ffdddb7ecbac8d74b62582cfa5821.
     Compact 40eb068efdfacebf630eaaa95b9ed0b8 ->
     a944d7a146c2af1e0883468f9f7712e5.
     Default O3, 2026-10-15: pretty ca8ffdddb7ecbac8d74b62582cfa5821 ->
     acbc7cd6a935eb6b414316329743d4c7. Compact
     a944d7a146c2af1e0883468f9f7712e5 ->
     153c80e92d3ba5698fa206d2edf1b95d.
     PV11 case+dropList, 2026-10-19: pretty acbc7cd6a935eb6b414316329743d4c7
     -> b2a1654cc4da29feacca3d548d2e131c. Compact
     153c80e92d3ba5698fa206d2edf1b95d ->
     4a1fe35069b6d094dba2af5fade23afe.
     PV11b pair-case, 2026-10-19: pretty b2a1654cc4da29feacca3d548d2e131c
     -> 0923a586a28d547b4180f25d26db65cd. Compact
     4a1fe35069b6d094dba2af5fade23afe ->
     77d0e83971ab37120d96da35ff38a1f8.
     O3 code factoring, 2026-10-20: pretty 710850d5f131aba7dfd22831f6cf6fa5
     -> 225af39de907d871b27e1f99aae8ebbb. Compact
     9e8294a114b650e6164b128a7b605a58 ->
     c430e26d67edf3148576b3072a607696. Verdicts, fees and maps proven
     unchanged against baseline-r6 first.
     O3 bool-case delay elision, 2026-10-25: pretty
     225af39de907d871b27e1f99aae8ebbb ->
     8f9e34bee886926e29a028fa55345ac8. Compact c430e26d67edf3148576b3072a607696
     -> 87c7848c4a46a5eab7e2c7a57f2898db. Verdicts proven unchanged per campaign equality.
     Cost-exp run 4 (one-compare + const-bind), 2026-10-25: pretty
     8f9e34bee886926e29a028fa55345ac8 ->
     b0c9c3788b684a0af8c3e03355085546. Compact 87c7848c4a46a5eab7e2c7a57f2898db
     -> 2e8b17eb10b1c0bda699646a8baa6bb1. Validity compares 2 -> 1;
     verdicts unchanged per guard (8,963 rows, no flips) and review.
     O3 choosedata kind-test, 2026-10-25: pretty
     8f9e34bee886926e29a028fa55345ac8 ->
     92dbd423a5188c658c9756255c7d3632. Compact 87c7848c4a46a5eab7e2c7a57f2898db
     -> baff4ffb7bf01d686eff1d05c306b69a. Verdicts proven unchanged per campaign equality.
     Merge, 2026-10-25: pretty 8f9e34bee886926e29a028fa55345ac8 ->
     44041a48e804573f1827d17a256af0fc (one-compare + choosedata combined).
     Compact 87c7848c4a46a5eab7e2c7a57f2898db ->
     a0d2f4fe540b2fcc30318e24d3f45387. Verdicts unchanged.
     O3 beta2 single-shot cleanup, 2026-10-26: pretty
     44041a48e804573f1827d17a256af0fc ->
     43b68730cc5196730c0a2f64c37bcfec. Compact
     a0d2f4fe540b2fcc30318e24d3f45387 ->
     da4b2d44ee087c5f1b3d195577e82d13 (same beta2 cause;
     coordinates unchanged). *)
  (* Lane 48r2 (null-proven purpose gate): pretty
     43b68730cc5196730c0a2f64c37bcfec -> d367580202f8757846d502a9838687fd,
     compact da4b2d44ee087c5f1b3d195577e82d13 ->
     dee9f6ae8e21b829a107f6ea015842af. Coordinates unchanged.
     Lane 48r3 (same shared spending purpose gate as cancel): pretty
     d367580202f8757846d502a9838687fd -> 8e3a47f18ed5d133437ec2048e8f122f,
     compact dee9f6ae8e21b829a107f6ea015842af ->
     a901d92f916037f63eec67ab408a6d6f. Verdicts unchanged per matrix. *)
  assert_uplc_identity "refund" artifacts "8e3a47f18ed5d133437ec2048e8f122f"
    "a901d92f916037f63eec67ab408a6d6f"

let suite =
  "b05-source-coordinates"
  >::: [ "claim bare compile refuses with the contract-route hint"
         >:: test_claim_bare_compile_refuses;
         "claim bare check refuses with the contract-route hint"
         >:: test_claim_bare_check_refuses;
         "control bare compile refuses with the contract-route hint"
         >:: test_control_bare_compile_refuses;
         "cancel bare compile refuses with the contract-route hint"
         >:: test_cancel_bare_compile_refuses;
         "refund keeps truthful parameter coordinates"
         >:: test_refund_parameter_truth ]

let () = run_test_tt_main suite
