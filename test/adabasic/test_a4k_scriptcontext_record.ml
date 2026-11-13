open OUnit2

(* FAM-1 (lane 89): the record route is retired. Every record source below
   is refused with the located ABAS-SURFACE-RETIRED diagnostic naming the
   forward CONTRACT surface and produces no artifact — on the library route
   (Surface.parse_and_compile) and the CLI route alike.

   The behaviours the record suite proved moved to the forward surface:
   datum-driven policy by the forward vesting matrix (test_a4l_narrowing),
   cross-purpose rejection by the ledger-shape general suite, and the
   artifact-shape properties (mode, determinism, no baked keys) by the
   forward check in test_no_beneficiary_baked_into_artifact below. The
   record-only mechanics (PURPOSE/DATUM TYPE/CONTEXT AS/REDEEMER AS-IGNORED
   declarations, record redeemer binds, the V1 seam) have no forward
   spelling: their sources are pinned as retired, and the orphaned reads
   are listed in the lane report. *)

module Backend = Cabol_backend
module U = Cabol_uplc.Uplc_ast

(* The work-order proposal, verbatim: version, purpose, datum record, named
   context, ignore marker, two projections. *)
let source =
  "PLUTUS V3\n\
   PURPOSE SPENDING\n\
   DATUM TYPE VestingDatum beneficiary AS KEYHASH, deadline AS TIME\n\
   CONTEXT AS SCRIPTCONTEXT OF VestingDatum\n\
   REDEEMER IGNORED\n\
   REQUIRE HAS_SIGNER CONTEXT.DATUM.beneficiary\n\
   REQUIRE TX_LOWER_BOUND >= CONTEXT.DATUM.deadline\n\
   ACCEPT\n"

(* The same source with a PROGRAM header — the record route tolerates one,
   the teaching shape of every other AdaBasic source. *)
let source_with_header =
  "PROGRAM Vesting\n" ^ source

let vesting_context ~beneficiary ~deadline ~signatories ~validity_lower =
  Cabol_kernel.Sc_fixture.to_script_context_data ~signatories ~validity_lower
    (Cabol_kernel.Sc_fixture.Spending
       { tx_id = "tx"; out_index = 0; redeemer_int = 0;
         deadline_posix_ms = deadline; lovelace_have = 1; lovelace_need = 1;
         datum_beneficiary = beneficiary })

let compile_of src =
  let out = Cabol_adabasic.Surface.parse_and_compile src in
  match out.Backend.Compile.artifacts with
  | Some artifacts -> artifacts
  | None ->
      let rendered =
        String.concat "; "
          (List.map Backend.Diagnostic.to_string out.Backend.Compile.diagnostics)
      in
      assert_failure ("source failed to compile: " ^ rendered)

let accepted artifacts data =
  Backend.Eval_reference.is_unit_success
    (Backend.Eval_reference.evaluate_validator_with_data artifacts data)

let rejected artifacts data = not (accepted artifacts data)

let contains haystack needle =
  let rec loop index =
    if index + String.length needle > String.length haystack then false
    else if String.sub haystack index (String.length needle) = needle then true
    else loop (index + 1)
  in
  loop 0

(* FAM-1 (lane 89): retired record sources report the located
   ABAS-SURFACE-RETIRED diagnostic naming the forward CONTRACT surface and
   produce no artifact. *)
let expect_retired src =
  match Cabol_adabasic.Surface.parse_and_compile src with
  | { Backend.Compile.artifacts = None; diagnostics = [ diagnostic ] } ->
      assert_equal ~msg:"retirement code" "ABAS-SURFACE-RETIRED"
        diagnostic.Backend.Diagnostic.code;
      let text = Backend.Diagnostic.to_string diagnostic in
      assert_bool ("retirement names the forward surface, got: " ^ text)
        (contains text "forward surface CONTRACT");
      (match diagnostic.Backend.Diagnostic.primary with
      | Some loc ->
          assert_equal ~msg:"retirement located at the PLUTUS line"
            ~printer:string_of_int 1 loc.Backend.Diagnostic.line_start
      | None -> assert_failure "retirement diagnostic has no location")
  | outcome ->
      assert_failure
        ("expected exactly one retirement diagnostic and no artifacts, got: "
        ^ String.concat "; "
            (List.map Backend.Diagnostic.to_string
               outcome.Backend.Compile.diagnostics))

(* The datum-driven vesting behaviour moved to the forward surface: the
   forward vesting matrix in test_a4l_narrowing runs the same
   datum-varies policy on the CONTRACT surface. *)
let test_one_artifact_many_datums _ =
  expect_retired source;
  expect_retired source_with_header

(* FAM-1 (lane 89): cross-purpose rejection on the record surface is
   retired with the surface. Forward cross-purpose rejection is proved per
   purpose by the ledger-shape general suite. *)
let test_minting_context_rejects _ =
  expect_retired source

(* FAM-1 (lane 89): neither test key may be baked into the forward
   artifact — that is what makes one script serve every agreement. Keys
   are 28-byte PaymentKeyHash values (FAM-2). *)
let forward_vesting_source =
  "CONTRACT T\n\
   TARGET PlutusV3\n\
   USES VestingDatumV1\n\
   VALIDATOR V\n\
   \032 SPENDING CONTEXT Ctx\n\
   \032 DIM D AS VestingDatum = Ctx.Datum\n\
   \032 REQUIRE D.Beneficiary IN Ctx.Signers\n\
   \032 REQUIRE Ctx.ValidityStart >= D.Deadline\n\
   \032 ACCEPT\n\
   END VALIDATOR\n\
   END CONTRACT\n"

let test_no_beneficiary_baked_into_artifact _ =
  let artifacts = compile_of forward_vesting_source in
  let uplc = artifacts.Backend.Backend_artifacts.uplc_text in
  assert_bool "signer comparison is live" (contains uplc "equalsByteString");
  assert_bool "uplc must not bake in the test beneficiary"
    (not (contains uplc (String.concat "" (List.init 28 (fun _ -> "62")))));
  assert_bool "uplc must not bake in the alternate beneficiary"
    (not (contains uplc (String.concat "" (List.init 28 (fun _ -> "63")))));
  assert_equal ~msg:"same source compiles to the same bytes"
    ~printer:(fun text -> string_of_int (String.length text))
    uplc
    (compile_of forward_vesting_source).Backend.Backend_artifacts.uplc_text

(** The version seam is real: a V1/V2 source sets Backend_config.target and
    the backend refuses it with BE-E011 — the frontend did not invent the
    refusal, and nothing distinguishes "wired" from "always V3" except this
    test. A source with no declaration is a located error of our own, since
    the backend cannot know whether a source said anything. *)
(* FAM-1 (lane 89): the version seam is gone with the record surface —
   V1/V2 no longer reach the backend (no BE-E011); a missing or unknown
   version is retired like every other record source. *)
let test_version_seam _ =
  (* The source from line 2 on, so each case can state its own version. *)
  let rest = String.sub source 10 (String.length source - 10) in
  expect_retired rest;
  List.iter
    (fun version -> expect_retired ("PLUTUS " ^ version ^ "\n" ^ rest))
    [ "V1"; "V2"; "V4" ]

(* FAM-1 (lane 89): purpose narrowing on the record surface is retired
   with the surface. Forward purpose gating is proved per purpose by the
   ledger-shape general suite. *)
let test_purpose_narrows_scriptinfo _ =
  (* A minting source that declares a datum record. *)
  expect_retired
    "PLUTUS V3\n\
     PURPOSE MINTING\n\
     DATUM TYPE VestingDatum beneficiary AS KEYHASH\n\
     CONTEXT AS SCRIPTCONTEXT OF VestingDatum\n\
     REDEEMER IGNORED\n\
     REQUIRE HAS_SIGNER ben\n\
     ACCEPT\n";
  (* A minting source that reads a datum field without declaring the record. *)
  expect_retired
    "PLUTUS V3\n\
     PURPOSE MINTING\n\
     CONTEXT AS SCRIPTCONTEXT\n\
     REDEEMER IGNORED\n\
     DATUM IGNORED\n\
     REQUIRE HAS_SIGNER CONTEXT.DATUM.beneficiary\n\
     ACCEPT\n";
  (* A purpose with no backend gate. *)
  expect_retired
    "PLUTUS V3\n\
     PURPOSE VOTING\n\
     CONTEXT AS SCRIPTCONTEXT\n\
     REDEEMER IGNORED\n\
     DATUM IGNORED\n\
     REQUIRE HAS_SIGNER ben\n\
     ACCEPT\n";
  (* DATUM IGNORED under a non-spending purpose. *)
  expect_retired
    "PLUTUS V3\n\
     PURPOSE MINTING\n\
     CONTEXT AS SCRIPTCONTEXT\n\
     REDEEMER IGNORED\n\
     DATUM IGNORED\n\
     REQUIRE HAS_SIGNER ben\n\
     ACCEPT\n"

(* FAM-1 (lane 89): the bound-or-ignored argument discipline on the record
   surface is retired with the surface. The forward surface reports unused
   bindings through its own checker. *)
let test_explicit_ignore_and_unused_bindings _ =
  (* No REDEEMER statement at all: the record has a field nobody addressed. *)
  expect_retired
    "PLUTUS V3\n\
     PURPOSE SPENDING\n\
     DATUM TYPE VestingDatum beneficiary AS KEYHASH\n\
     CONTEXT AS SCRIPTCONTEXT OF VestingDatum\n\
     REQUIRE HAS_SIGNER CONTEXT.DATUM.beneficiary\n\
     ACCEPT\n";
  (* A bound redeemer no leg reads. *)
  expect_retired
    "PLUTUS V3\n\
     PURPOSE SPENDING\n\
     DATUM TYPE VestingDatum beneficiary AS KEYHASH\n\
     CONTEXT AS SCRIPTCONTEXT OF VestingDatum\n\
     REDEEMER AS KEYHASH\n\
     REQUIRE HAS_SIGNER CONTEXT.DATUM.beneficiary\n\
     ACCEPT\n";
  (* A declared datum field no leg reads. *)
  expect_retired
    "PLUTUS V3\n\
     PURPOSE SPENDING\n\
     DATUM TYPE VestingDatum beneficiary AS KEYHASH, deadline AS TIME\n\
     CONTEXT AS SCRIPTCONTEXT OF VestingDatum\n\
     REDEEMER IGNORED\n\
     REQUIRE HAS_SIGNER CONTEXT.DATUM.beneficiary\n\
     ACCEPT\n";
  (* An ignored redeemer cannot be read. *)
  expect_retired
    "PLUTUS V3\n\
     PURPOSE SPENDING\n\
     DATUM IGNORED\n\
     CONTEXT AS SCRIPTCONTEXT\n\
     REDEEMER IGNORED\n\
     REQUIRE HAS_SIGNER CONTEXT.REDEEMER\n\
     ACCEPT\n";
  (* An ignored datum cannot be read either. *)
  expect_retired
    "PLUTUS V3\n\
     PURPOSE SPENDING\n\
     DATUM IGNORED\n\
     CONTEXT AS SCRIPTCONTEXT\n\
     REDEEMER AS KEYHASH\n\
     REQUIRE TX_LOWER_BOUND >= CONTEXT.DATUM.deadline\n\
     ACCEPT\n";
  (* TYPE and IGNORED contradict each other, at the second one. *)
  expect_retired
    "PLUTUS V3\n\
     PURPOSE SPENDING\n\
     DATUM TYPE VestingDatum beneficiary AS KEYHASH\n\
     CONTEXT AS SCRIPTCONTEXT OF VestingDatum\n\
     DATUM IGNORED\n\
     REDEEMER IGNORED\n\
     REQUIRE HAS_SIGNER CONTEXT.DATUM.beneficiary\n\
     ACCEPT\n";
  (* A spending source must address the datum one way or the other. *)
  expect_retired
    "PLUTUS V3\n\
     PURPOSE SPENDING\n\
     CONTEXT AS SCRIPTCONTEXT\n\
     REDEEMER AS KEYHASH\n\
     REQUIRE HAS_SIGNER CONTEXT.REDEEMER\n\
     ACCEPT\n";
  (* OF names a record the source then ignores. *)
  expect_retired
    "PLUTUS V3\n\
     PURPOSE SPENDING\n\
     DATUM IGNORED\n\
     CONTEXT AS SCRIPTCONTEXT OF VestingDatum\n\
     REDEEMER IGNORED\n\
     REQUIRE HAS_SIGNER ben\n\
     ACCEPT\n";
  (* A declared record the context does not tie. *)
  expect_retired
    "PLUTUS V3\n\
     PURPOSE SPENDING\n\
     DATUM TYPE VestingDatum beneficiary AS KEYHASH\n\
     CONTEXT AS SCRIPTCONTEXT\n\
     REDEEMER IGNORED\n\
     REQUIRE HAS_SIGNER CONTEXT.DATUM.beneficiary\n\
     ACCEPT\n";
  (* The legacy DATUM.<field> spelling is guided to the record spelling. *)
  expect_retired
    "PLUTUS V3\n\
     PURPOSE SPENDING\n\
     DATUM TYPE VestingDatum beneficiary AS KEYHASH\n\
     CONTEXT AS SCRIPTCONTEXT OF VestingDatum\n\
     REDEEMER IGNORED\n\
     REQUIRE HAS_SIGNER DATUM.beneficiary\n\
     ACCEPT\n"

(** The redeemer binding: one artifact, different redeemers, different
    verdicts, and none of the test keys in the emitted text. The fixture's
    redeemer is an integer, so the unsubstituted context also proves a
    wrongly-shaped redeemer fails closed. *)
(* FAM-1 (lane 89): the record redeemer-as-key bind has no forward
   spelling — the forward surface reads the redeemer only through
   TRANSACTION_REDEEMER_MESSAGE and MATCH on declared Constr types. The
   source is retired; the orphaned read is listed in the lane report. *)
let test_redeemer_binding _ =
  expect_retired
    "PLUTUS V3\n\
     PURPOSE SPENDING\n\
     DATUM IGNORED\n\
     CONTEXT AS SCRIPTCONTEXT\n\
     REDEEMER AS KEYHASH\n\
     REQUIRE HAS_SIGNER CONTEXT.REDEEMER\n\
     ACCEPT\n"

(* FAM-1 (lane 89): the record redeemer-as-deadline bind is retired
   with the surface (orphaned read, see the lane report). *)
let test_redeemer_deadline _ =
  expect_retired
    "PLUTUS V3\n\
     PURPOSE SPENDING\n\
     DATUM IGNORED\n\
     CONTEXT AS SCRIPTCONTEXT\n\
     REDEEMER AS TIME\n\
     REQUIRE TX_LOWER_BOUND >= CONTEXT.REDEEMER\n\
     ACCEPT\n"

(* FAM-1 (lane 89): the minting redeemer-as-key bind is retired with
   the surface (orphaned read, see the lane report). *)
let test_minting_redeemer_signer _ =
  expect_retired
    "PLUTUS V3\n\
     PURPOSE MINTING\n\
     CONTEXT AS SCRIPTCONTEXT\n\
     REDEEMER AS KEYHASH\n\
     REQUIRE HAS_SIGNER CONTEXT.REDEEMER\n\
     ACCEPT\n"

(* FAM-1 (lane 89): literal legs on the record surface are retired
   with the surface. Forward literal-policy checks live on the CONTRACT
   surface. *)
let test_literal_legs_compose _ =
  expect_retired
    "PLUTUS V3\n\
     PURPOSE SPENDING\n\
     DATUM TYPE VestingDatum beneficiary AS KEYHASH\n\
     CONTEXT AS SCRIPTCONTEXT OF VestingDatum\n\
     REDEEMER IGNORED\n\
     REQUIRE HAS_SIGNER cust\n\
     REQUIRE HAS_SIGNER CONTEXT.DATUM.beneficiary\n\
     ACCEPT\n";
  expect_retired
    "PLUTUS V3\n\
     PURPOSE SPENDING\n\
     DATUM IGNORED\n\
     CONTEXT AS SCRIPTCONTEXT\n\
     REDEEMER IGNORED\n\
     REQUIRE HAS_SIGNER ben\n\
     ACCEPT\n"

(* FAM-1 (lane 89): only the legacy PROGRAM route still compiles through
   Surface (its CLI retirement is a previous lane's scope). *)
let test_legacy_datum_route_still_compiles _ =
  let legacy =
    "PROGRAM Vesting\n\
     DATUM beneficiary AS KEYHASH, deadline AS TIME\n\
     REQUIRE HAS_SIGNER DATUM.beneficiary\n\
     REQUIRE TX_LOWER_BOUND >= DATUM.deadline\n\
     ACCEPT\n"
  in
  let artifacts = compile_of legacy in
  assert_bool "legacy route: ben datum, ben signs: accept"
    (accepted artifacts
       (vesting_context ~beneficiary:"ben" ~deadline:1000
          ~signatories:[ "ben" ] ~validity_lower:2000));
  assert_bool "legacy route: cust datum, ben signs: reject"
    (rejected artifacts
       (vesting_context ~beneficiary:"cust" ~deadline:1000
          ~signatories:[ "ben" ] ~validity_lower:2000))

let suite =
  "a4k-scriptcontext-record"
  >::: [
         "one-artifact-many-datums" >:: test_one_artifact_many_datums;
         "minting-context-rejects" >:: test_minting_context_rejects;
         "no-beneficiary-baked-into-artifact"
         >:: test_no_beneficiary_baked_into_artifact;
         "version-seam" >:: test_version_seam;
         "purpose-narrows-scriptinfo" >:: test_purpose_narrows_scriptinfo;
         "explicit-ignore-and-unused-bindings"
         >:: test_explicit_ignore_and_unused_bindings;
         "redeemer-binding" >:: test_redeemer_binding;
         "redeemer-deadline" >:: test_redeemer_deadline;
         "minting-redeemer-signer" >:: test_minting_redeemer_signer;
         "literal-legs-compose" >:: test_literal_legs_compose;
         "legacy-datum-route-still-compiles"
         >:: test_legacy_datum_route_still_compiles;
       ]

let () = run_test_tt_main suite
