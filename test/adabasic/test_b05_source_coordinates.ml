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
   assertion states its physical source line in a comment. *)

open OUnit2

module Canonical = Cabol_adabasic.Adabasic.Adabasic_canonical_cli
module Compile = Cabol_backend.Compile
module Diagnostic = Cabol_backend.Diagnostic
module Arts = Cabol_backend.Backend_artifacts
module Source_map = Cabol_backend.Source_map_v3_reader
module Opt = Cabol_common.Optimization_level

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

(* Ruling 25: coordinate fidelity pins the O1 lowering; UPLC identity
   pins stay on the O3 default. *)
let compile_public_o1 ~filename source =
  compile_public_with ~requested_optimization:Opt.O1 ~filename source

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
let test_claim_parameter_truth _ =
  let filename = claim_path in
  let artifacts = compile_public_o1 ~filename (read_file filename) in
  let decoded = decode_of artifacts in
  (* Beneficiary: binder at its declaration, then the paid-to predicate use,
     then the signer REQUIRE use — one parameter, two distinct source
     sites. Cost-exp run 4 (one-compare), 2026-10-25: the validity join is
     gone, so the downstream continuation (and its use-site spans) is
     emitted once; one (8, 29) mapping instead of two. *)
  assert_coordinates "claim" "adabasic_parameter_0"
    [ (3, 1); (8, 29); (12, 31) ]
    decoded;
  (* Deadline: binder plus the single generated use of the validity
     REQUIRE. Cost-exp run 4 (one-compare), 2026-10-25: one deadline
     compare, so one (15, 49) mapping instead of two. *)
  assert_coordinates "claim" "adabasic_parameter_1"
    [ (4, 1); (13, 49) ]
    decoded;
  (* MinimumPaid: binder plus two generated uses of the threshold REQUIRE
     (nonnegative guard and threshold compare). Cost-exp run 4
     (one-compare), 2026-10-25: the halved downstream continuation keeps
     two (16, 17) mappings instead of four. *)
  assert_coordinates "claim" "adabasic_parameter_2"
    [ (5, 1); (14, 17); (14, 17) ]
    decoded;
  (* Beneficiary is genuinely used at two distinct source sites. *)
  assert_equal ~msg:"claim Beneficiary distinct use sites" ~printer:list_printer
    [ (8, 29); (12, 31) ]
    (List.sort_uniq compare
       (List.filter (fun (line, _) -> line <> 3)
          (coordinates_of "adabasic_parameter_0" decoded)));
  (* The synthetic context binder stays at the VALIDATOR declaration
     (physical line 3) and must not be disturbed by the repair.
     Lane 48r3 (N1 kind guards + B2 TxInfo envelope in the shared spending
     purpose gate): the gate binds ctx once more, so O1 claim emits four
     (2, 1) mappings instead of three. All uses stay at the validator
     span; only the multiplicity grows. *)
  assert_coordinates "claim" "ctx"
    [ (2, 1); (2, 1); (2, 1); (2, 1) ]
    decoded;
  assert_exact_filename "adabasic_parameter_0" filename decoded;
  assert_exact_filename "adabasic_parameter_1" filename decoded;
  assert_exact_filename "adabasic_parameter_2" filename decoded;
  assert_exact_filename "ctx" filename decoded

let test_claim_uplc_identity _ =
  let filename = claim_path in
  let artifacts = compile_public ~filename (read_file filename) in
  (* Limit removal, 2026-10-14: pretty identity
     80aebd2e3f9caed1cbe19e8dab6e09b2 -> bc9441bf827b148e1742c4274333b030.
     Compact 69cb7ab775909f23d90a6821f1a6bbc8 ->
     d9b5695b4ef110531b9e2ca2aa755cc2.
     Ruling 23, 2026-10-14: omitted UP TO. Pretty
     bc9441bf827b148e1742c4274333b030 -> 9425726e6234b94686dc334c20ec5bc3.
     Compact d9b5695b4ef110531b9e2ca2aa755cc2 ->
     d8f0179638cb60579d6686e23cc6323e.
     Default O3, 2026-10-15: pretty 9425726e6234b94686dc334c20ec5bc3 ->
     e578bfcd97b3a37312f9e520d7ca4471. Compact
     d8f0179638cb60579d6686e23cc6323e ->
     40a213500e44061680d5725b9c99487c.
     PV11 case+dropList, 2026-10-19: pretty e578bfcd97b3a37312f9e520d7ca4471
     -> 0cbce05adac8d5a5491167ab0d84f89f. Compact
     40a213500e44061680d5725b9c99487c ->
     36f6da5259de34b0a5c87fe229d22495.
     PV11b pair-case, 2026-10-19: pretty 0cbce05adac8d5a5491167ab0d84f89f
     -> eecae773b0901e65a3951fb2be80f3b4. Compact
     36f6da5259de34b0a5c87fe229d22495 ->
     948d0e71e3e22ce202ca0ce3243add20.
     PV11b-r2 destructuring, 2026-10-20: pretty
     eecae773b0901e65a3951fb2be80f3b4 ->
     b66ae44dc94ff5cdb568f0d9203610e7. Compact 948d0e71e3e22ce202ca0ce3243add20 ->
     e1a2c53a875100a021418607782d8aa1.
     O3 code factoring, 2026-10-20: pretty
     b66ae44dc94ff5cdb568f0d9203610e7 ->
     bfa829fda28d1d2bdb506bf24fb27e8c. Compact e1a2c53a875100a021418607782d8aa1
     -> a6dc0e1b74dadcf8481a930f5b0c151b. Verdicts, fees and maps proven
     unchanged against baseline-r6 first.
     O3 bool-case delay elision, 2026-10-25: pretty
     bfa829fda28d1d2bdb506bf24fb27e8c ->
     e7ef5876c0a9a64c4526e6eb4e8c5fff. Compact a6dc0e1b74dadcf8481a930f5b0c151b
     -> d7c8b260c8254b38aafc5a7099716b6a. Verdicts, fees and maps proven unchanged per
     measure+guard equality.
     Cost-exp run 4 (one-compare + const-bind), 2026-10-25: pretty
     e7ef5876c0a9a64c4526e6eb4e8c5fff ->
     cd674463c8e228aedaa574830b1ba8bd. Compact d7c8b260c8254b38aafc5a7099716b6a
     -> 891f76010efe50bc016519bcc8868268. Validity compares 2 -> 1
     (bound chosen by the closure flag); signer leaves unchanged; verdicts
     unchanged per guard (8,963 rows, no flips) and independent review.
     O3 choosedata kind-test, 2026-10-25: pretty
     e7ef5876c0a9a64c4526e6eb4e8c5fff ->
     a69b400a96d782492ddca72f709fde91. Compact d7c8b260c8254b38aafc5a7099716b6a
     -> abf3d9ea9aff15f0baefef334cb273cd. Verdicts and maps proven unchanged per
     measure+guard equality.
     Merge, 2026-10-25: pretty e7ef5876c0a9a64c4526e6eb4e8c5fff ->
     d6195309fe6db773858cc74e9e2528f3 (one-compare + choosedata combined).
     Compact d7c8b260c8254b38aafc5a7099716b6a ->
     927dc2ea3dced894f81206147df8e657. Coordinates unchanged (O1, this
     lane's single-mapping shape holds); verdicts unchanged.
     O3 beta2 single-shot cleanup, 2026-10-26: pretty
     d6195309fe6db773858cc74e9e2528f3 ->
     128916465e83fa2114229659bc49de17. Compact
     927dc2ea3dced894f81206147df8e657 ->
     f2945368783691af52e036e3c45ad9d8 (beta2 inlines the
     post-pv11 redexes; parameter coordinates unchanged;
     CABOL_DEBUG_UPLC_DISABLE=beta2 reproduces the old hashes).
     Lane 97 (paid-sum dedup fix, 2026-11-14): pretty
     7cc762335bd80d95262e87157d2f8f96 -> 23fe134fb5eb9c6fd56b19f446f40ffa,
     compact 70422bde084fb43a121a94dd61202e9d ->
     58de481ecb18e10a77b318740c94740c (the seen-list/dup-walk removal
     reshapes the claim UPLC; coordinates unchanged). *)
  (* Lane 48r2 (null-proven purpose gate): pretty
     128916465e83fa2114229659bc49de17 -> 52ec585a7199d8c9343d6a31e46555eb,
     compact f2945368783691af52e036e3c45ad9d8 ->
     da37f4709a05ac324690dcab521277a2. Coordinates unchanged.
     Lane 48r3 (N1 kind guards + B2 TxInfo envelope + B3 always-payload in
     the shared spending purpose gate): pretty
     52ec585a7199d8c9343d6a31e46555eb -> 7cc762335bd80d95262e87157d2f8f96,
     compact da37f4709a05ac324690dcab521277a2 ->
     70422bde084fb43a121a94dd61202e9d. Verdicts unchanged (matrix still
     accepts own-ok). *)
  (* Lane l98 r2 merge (lane 97 paid-sum dedup + lane 98 N2 fused
     spent-ref check both shape the Claim UPLC; coordinates unchanged):
     pretty 23fe134fb5eb9c6fd56b19f446f40ffa ->
     606763af85cbe1a4dd88fef59141be7b (Fable q1-merged.json + this lane's
     r2/claim-cost.py agree to the cent on the merged tree), compact
     58de481ecb18e10a77b318740c94740c -> a2a3f9c8a47d8a5e9764316538729698
     (merged-tree suite measurement, this run). *)
  (* Post-Batch-2 (d83f4c6e3 B4 UPLC linearization renumbered fresh names;
     values identical; fixtures unchanged): pretty
     606763af85cbe1a4dd88fef59141be7b ->
     8030cbd76eeac202e9b63f9363904da7, compact a2a3f9c8a47d8a5e9764316538729698
     -> 94da8315818ec5cee8b193d882103978. Coordinates unchanged (this
     test); semantics per skeleton (3 parameter binders + ctx, factor,
     PV11 gate) and verdicts per the purpose-evidence block. *)
  assert_uplc_identity "claim" artifacts "8030cbd76eeac202e9b63f9363904da7"
    "94da8315818ec5cee8b193d882103978"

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

let test_control_moves_coordinates _ =
  let filename = "claim-control.abas" in
  let control_artifacts = compile_public_o1 ~filename control_source in
  let decoded = decode_of control_artifacts in
  (* Cost-exp run 4 (one-compare), 2026-10-25: same single use-site
     accounting as claim; one (10, 30) mapping instead of two. *)
  assert_coordinates "control" "adabasic_parameter_0"
    [ (5, 1); (10, 30); (16, 31) ]
    decoded;
  assert_coordinates "control" "adabasic_parameter_1"
    [ (6, 1); (17, 49) ]
    decoded;
  assert_coordinates "control" "adabasic_parameter_2"
    [ (7, 1); (18, 17); (18, 17) ]
    decoded;
  assert_exact_filename "adabasic_parameter_0" filename decoded;
  (* Moving coordinates must not move semantics: identical UPLC text. *)
  let base_artifacts = compile_public_o1 ~filename:claim_path (read_file claim_path) in
  assert_equal ~msg:"control pretty UPLC unchanged"
    base_artifacts.Arts.uplc_text control_artifacts.Arts.uplc_text;
  assert_equal ~msg:"control compact UPLC unchanged"
    base_artifacts.Arts.uplc_compact_text
    control_artifacts.Arts.uplc_compact_text

(* Cancel (cancel.abas): Custodian declared physical line 4, used by the
   signer REQUIRE on physical line 5 at column 31. *)
let test_cancel_parameter_truth _ =
  let filename = cancel_path in
  let artifacts = compile_public ~filename (read_file filename) in
  let decoded = decode_of artifacts in
  assert_coordinates "cancel" "adabasic_parameter_0" [ (3, 1); (4, 31) ]
    decoded;
  (* Lane 48r3: cancel is a SPENDING ACCEPT validator through the general
     (non-enrolled) spending purpose gate — the source-map histogram names
     the parameterized-cancel_purpose_{context_fields,txinfo,signatories,
     shape_*} gate bindings. The gate binds ctx once per check (N1 kind
     guards + B2 TxInfo envelope + B3 payload), so O3 emits six (2, 1)
     mappings instead of three. All uses stay at the validator span. *)
  assert_coordinates "cancel" "ctx"
    [ (2, 1); (2, 1); (2, 1); (2, 1); (2, 1); (2, 1) ]
    decoded;
  assert_exact_filename "adabasic_parameter_0" filename decoded;
  (* Limit removal, 2026-10-14: pretty identity
     64a7fd32f979e1042948ba6ddad40826 -> 66d58f1ae00d06d3d7cdbb84aa9b9422.
     Compact 0b3b3936abdf635ad0b63aa420a7d844 ->
     250a846abed2a2817d16415b663209f3.
     Default O3, 2026-10-15: pretty 66d58f1ae00d06d3d7cdbb84aa9b9422 ->
     0e495091e72cf5a1c163523885dd9e4f. Compact
     250a846abed2a2817d16415b663209f3 ->
     44ca764b6787a670be96422af52dfaf0.
     PV11 case+dropList, 2026-10-19: pretty 0e495091e72cf5a1c163523885dd9e4f
     -> 6975698ecb23aaab5efd94b4ac6537c8. Compact
     44ca764b6787a670be96422af52dfaf0 ->
     0bfe05c0e90e2abd4bd5298fe3fed31b.
     PV11b pair-case, 2026-10-19: pretty 6975698ecb23aaab5efd94b4ac6537c8
     -> faa9b928240f6a78779c0e423cd09e94. Compact
     0bfe05c0e90e2abd4bd5298fe3fed31b ->
     439e26d6ba85d5e264675cc10add6374.
     O3 bool-case delay elision, 2026-10-25: pretty
     a4a605d925cb3a7ef9ff9edabf9dc8ef ->
     6abf9e4ea9f9b8758596a3a37b23895e. Compact 7310ffd5e8dee9f6170af10d9f49944e
     -> 3a6b8085ed82fae7f56253bd5c7e5a8c.
     O3 beta2 single-shot cleanup, 2026-10-26: pretty
     6abf9e4ea9f9b8758596a3a37b23895e ->
     eed7e76b4f8b4fd24ded8bb5fd22350c. Compact
     3a6b8085ed82fae7f56253bd5c7e5a8c ->
     15cec3c71bb125db283599017b3e8ee9 (same beta2 cause;
     coordinates unchanged). *)
  (* Lane 48r2 (null-proven purpose gate): pretty
     eed7e76b4f8b4fd24ded8bb5fd22350c -> 963626cf4c2d0eaf13e66487a7a7bc69,
     compact 15cec3c71bb125db283599017b3e8ee9 ->
     5a176a7b60dffee62843f360540abdb9. Coordinates unchanged.
     Lane 48r3 (N1 kind guards + B2 TxInfo envelope + B3 always-payload in
     the shared spending purpose gate): pretty
     963626cf4c2d0eaf13e66487a7a7bc69 -> 9b641de67e18f0bc1261264ffb018949,
     compact 5a176a7b60dffee62843f360540abdb9 ->
     05b4d477e56bb80d65e0b47454ebb7fc. Verdicts unchanged per matrix
     (own-ok accepts, malformed ScriptInfo/TxInfo reject). *)
  (* Lane l98 (Fable r3 N2, ruling 18): the Cancel plan checks the spent
     output reference too (fused into the gate walk): pretty
     9b641de67e18f0bc1261264ffb018949 ->
     e36d35966b0872991201a250cd89b18e, compact 05b4d477e56bb80d65e0b47454ebb7fc
     -> 6b38c2674f69728dc9dd5a5a17b1a5a2. Coordinates unchanged; verdicts agree with the
     pre-change artifact on every user cell and the six
     malformed-TxOutRef mutants now reject by name at default and -O1
     (T/l98-adabasic/probe/n2-post.json); the ledger-context-off build
     is byte-identical. *)
  (* Post-Batch-2 (d83f4c6e3 B4 UPLC linearization renumbered fresh names;
     values identical; fixtures unchanged): pretty
     e36d35966b0872991201a250cd89b18e ->
     65ab4628704587ccd941240b66014fe1, compact 6b38c2674f69728dc9dd5a5a17b1a5a2
     -> 22387d1a97b31932413869512d364895. Coordinates unchanged (this
     test); single parameter binder + ctx skeleton intact. *)
  assert_uplc_identity "cancel" artifacts "65ab4628704587ccd941240b66014fe1"
    "22387d1a97b31932413869512d364895"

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
  (* Lane l98 (Fable r3 N2, ruling 18): the Refund plan checks the spent
     output reference too (fused into the gate walk): pretty
     8e3a47f18ed5d133437ec2048e8f122f ->
     589965a439f7275400f6082cf8cabefc, compact a901d92f916037f63eec67ab408a6d6f
     -> 74f27f7ac184c82ab518215133d2eb0f. Coordinates unchanged; verdicts agree with the
     pre-change artifact on every user cell and the six
     malformed-TxOutRef mutants now reject by name at default and -O1
     (T/l98-adabasic/probe/n2-post.json); the ledger-context-off build
     is byte-identical. *)
  (* Post-Batch-2 (d83f4c6e3 B4 UPLC linearization renumbered fresh names;
     values identical; fixtures unchanged): pretty
     589965a439f7275400f6082cf8cabefc ->
     1c6ad51063a099bddfb61f161dd3475c, compact 74f27f7ac184c82ab518215133d2eb0f
     -> 897d097e7f60d470ebc9eeeed010aaf9. Coordinates unchanged (this
     test); two parameter binders + ctx skeleton intact. *)
  assert_uplc_identity "refund" artifacts "1c6ad51063a099bddfb61f161dd3475c"
    "897d097e7f60d470ebc9eeeed010aaf9"

let suite =
  "b05-source-coordinates"
  >::: [ "claim maps parameters to declarations and real uses"
         >:: test_claim_parameter_truth;
         "claim UPLC text is byte-identical"
         >:: test_claim_uplc_identity;
         "moved source moves the mappings"
         >:: test_control_moves_coordinates;
         "cancel keeps truthful parameter coordinates"
         >:: test_cancel_parameter_truth;
         "refund keeps truthful parameter coordinates"
         >:: test_refund_parameter_truth ]

let () = run_test_tt_main suite
