open OUnit2

(* FAM-1 (lane 89): the narrowing route is retired. Every narrowing source
   below is now refused with the located ABAS-SURFACE-RETIRED diagnostic
   naming the forward CONTRACT surface and produces no artifact — on the
   library route (Surface.parse_and_compile) and the CLI route
   (Adabasic_canonical_cli.compile_source) alike.

   The vesting behaviour the narrowing work-order example proved moved to
   the forward surface: test_forward_vesting_matrix runs the same
   accept/reject matrix on the CONTRACT/SPENDING-CONTEXT/DIM/REQUIRE
   translation (the locked FC01 shape). Purpose gating on the forward
   surface is proved per purpose by the ledger-shape general suite; the
   spent-reference boundary by the general second program of
   test_eq_spent_ref; datum-Maybe honesty by the FC01 datum tests. The
   narrowing-only mechanics (WITH nesting, S-02 exactly-once, scope and
   shadowing rules, removed declarations, the version seam, redeemer-as-key
   and REF.ID/POLICY path binds) have no forward spelling: their sources
   are pinned as retired, and the orphaned reads are listed in the lane
   report. *)

module Backend = Cabol_backend
module U = Cabol_uplc.Uplc_ast

(* The work-order example, verbatim including its indentation. *)
let source =
  "PLUTUS V3\n\
   TYPE VestingDatum beneficiary AS KEYHASH, deadline AS TIME\n\
   CONTEXT CTX AS SCRIPTCONTEXT\n\
   WITH CTX.SCRIPT AS SPENDING\n\
   \032 WITH DATUM AS VestingDatum\n\
   \032   REQUIRE beneficiary IN CTX.TX.SIGNATORIES\n\
   \032   REQUIRE CTX.TX.VALIDITY.FROM >= deadline\n\
   \032   ACCEPT\n\
   \032 END WITH\n\
   END WITH\n"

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

(* The CLI route retires narrowing identically: no artifacts, one located
   ABAS-SURFACE-RETIRED diagnostic. *)
let expect_cli_retired ~filename src =
  match Cabol_adabasic.Adabasic_canonical_cli.compile_source ~filename src with
  | { Backend.Compile.artifacts = None; diagnostics = [ diagnostic ] } ->
      assert_equal ~msg:"CLI retirement code" "ABAS-SURFACE-RETIRED"
        diagnostic.Backend.Diagnostic.code;
      (match diagnostic.Backend.Diagnostic.primary with
      | Some loc ->
          assert_equal ~msg:"CLI retirement located at the PLUTUS line"
            ~printer:string_of_int 1 loc.Backend.Diagnostic.line_start
      | None -> assert_failure "CLI retirement diagnostic has no location")
  | outcome ->
      assert_failure
        ("CLI: expected exactly one retirement diagnostic, got: "
        ^ String.concat "; "
            (List.map Backend.Diagnostic.to_string
               outcome.Backend.Compile.diagnostics))

(* The forward translation of the work-order example: the same vesting
   policy on the CONTRACT surface (SPENDING CONTEXT, typed DIM datum
   initialization, membership and validity projections). Requires the
   VestingDatumV1 module from the shipped PlutusV3 library. *)
let forward_source =
  "CONTRACT FamilyVestingClaim\n\
   TARGET PlutusV3\n\
   USES VestingDatumV1\n\
   VALIDATOR Claim\n\
   \032 SPENDING CONTEXT Ctx\n\
   \032 DIM ClaimDatum AS VestingDatum = Ctx.Datum\n\
   \032 REQUIRE ClaimDatum.Beneficiary IN Ctx.Signers\n\
   \032 REQUIRE Ctx.ValidityStart >= ClaimDatum.Deadline\n\
   \032 ACCEPT\n\
   END VALIDATOR\n\
   END CONTRACT\n"

(** FAM-1 (lane 89): the narrowing work-order example is retired — both
    routes refuse it with the located retirement diagnostic. A PROGRAM
    header classifies as legacy PROGRAM and is retired as legacy. *)
let test_design_example_one_artifact _ =
  expect_retired source;
  expect_cli_retired ~filename:"vesting.abas" source

(** The vesting behaviour moved to the forward surface: one artifact, the
    datum and the transaction vary. A baked-in beneficiary could not reject
    cust-while-ben-signs, and a baked-in deadline could not reject a
    too-early transaction. Keys are 28-byte PaymentKeyHash values (FAM-2):
    the narrowing route's short labels have no forward spelling. *)
let test_forward_vesting_matrix _ =
  let ben = String.make 28 'b' in
  let cust = String.make 28 'c' in
  let artifacts = compile_of forward_source in
  assert_bool "ben datum, ben signs: accept"
    (accepted artifacts
       (vesting_context ~beneficiary:ben ~deadline:1000
          ~signatories:[ ben ] ~validity_lower:2000));
  assert_bool "cust datum, ben signs: reject"
    (rejected artifacts
       (vesting_context ~beneficiary:cust ~deadline:1000
          ~signatories:[ ben ] ~validity_lower:2000));
  assert_bool "cust datum, cust signs: accept"
    (accepted artifacts
       (vesting_context ~beneficiary:cust ~deadline:1000
          ~signatories:[ cust ] ~validity_lower:2000));
  assert_bool "raised datum deadline, unchanged transaction: reject"
    (rejected artifacts
       (vesting_context ~beneficiary:ben ~deadline:5000
          ~signatories:[ ben ] ~validity_lower:2000));
  assert_bool "raised datum deadline, caught-up transaction: accept"
    (accepted artifacts
       (vesting_context ~beneficiary:ben ~deadline:5000
          ~signatories:[ ben ] ~validity_lower:5000));
  assert_bool "one millisecond early: reject"
    (rejected artifacts
       (vesting_context ~beneficiary:ben ~deadline:5000
          ~signatories:[ ben ] ~validity_lower:4999));
  (* No test key is baked in: the comparisons are live. *)
  let uplc = artifacts.Backend.Backend_artifacts.uplc_text in
  assert_bool "signer comparison is live" (contains uplc "equalsByteString");
  assert_bool "uplc must not bake in the test beneficiary"
    (not (contains uplc (String.concat "" (List.init 28 (fun _ -> "62")))));
  assert_equal ~msg:"same source compiles to the same bytes"
    ~printer:(fun text -> string_of_int (String.length text))
    uplc (compile_of forward_source).Backend.Backend_artifacts.uplc_text

(* FAM-1 (lane 89): datum-Maybe honesty on the narrowing surface is
   retired with the surface. The forward behaviour (a missing or malformed
   datum rejects at the DIM statement) is proved by the FC01 datum tests. *)
let test_maybe_honesty_both_directions _ =
  expect_retired source;
  expect_retired
    "PLUTUS V3\n\
     CONTEXT CTX AS SCRIPTCONTEXT\n\
     WITH CTX.SCRIPT AS SPENDING\n\
     \032 REQUIRE \"ben\" IN CTX.TX.SIGNATORIES\n\
     \032 ACCEPT\n\
     END WITH\n"

(* FAM-1 (lane 89): purpose gating on the narrowing surface is retired
   with the surface. Forward purpose gating is proved per purpose by the
   ledger-shape general suite (valid contexts accept, payload mutants and
   cross-purpose contexts reject, at default and -O1). *)
let test_purpose_from_narrowing_gates _ =
  expect_retired source;
  expect_retired
    "PLUTUS V3\n\
     CONTEXT CTX AS SCRIPTCONTEXT\n\
     WITH CTX.SCRIPT AS REWARDING\n\
     \032 REQUIRE \"ben\" IN CTX.TX.SIGNATORIES\n\
     \032 ACCEPT\n\
     END WITH\n"

(* FAM-1 (lane 89): the S-02 exactly-once mechanics have no forward
   spelling — WITH no longer exists. Each source is retired at its first
   token. *)
let test_narrow_script_exactly_once _ =
  (* Never narrowed. *)
  expect_retired
    "PLUTUS V3\n\
     CONTEXT CTX AS SCRIPTCONTEXT\n\
     WITH CTX.TX.VALIDITY.FROM >= 1000\n\
     \032 ACCEPT\n\
     END WITH\n";
  (* Narrowed twice: a program cannot state two purposes. *)
  expect_retired
    "PLUTUS V3\n\
     CONTEXT CTX AS SCRIPTCONTEXT\n\
     WITH CTX.SCRIPT AS SPENDING\n\
     \032 WITH CTX.SCRIPT AS MINTING\n\
     \032   ACCEPT\n\
     \032 END WITH\n\
     END WITH\n";
  (* The wrong variant for what the source then reads: DATUM exists only on
     the Spending variant, so the narrowing that needs it is the offence. *)
  expect_retired
    "PLUTUS V3\n\
     TYPE VestingDatum beneficiary AS KEYHASH\n\
     CONTEXT CTX AS SCRIPTCONTEXT\n\
     WITH CTX.SCRIPT AS MINTING\n\
     \032 WITH DATUM AS VestingDatum\n\
     \032   REQUIRE beneficiary IN CTX.TX.SIGNATORIES\n\
     \032   ACCEPT\n\
     \032 END WITH\n\
     END WITH\n";
  (* An unknown variant names none of the six the ledger defines. *)
  expect_retired
    "PLUTUS V3\n\
     CONTEXT CTX AS SCRIPTCONTEXT\n\
     WITH CTX.SCRIPT AS STAKING\n\
     \032 ACCEPT\n\
     END WITH\n"

(* FAM-1 (lane 89): the WITH scope rules have no forward spelling. A
   bare unresolved name was refused with a quoting lesson; now the whole
   surface is retired at its first token. *)
let test_scope_rules _ =
  (* A bare token that resolves to nothing: retired with the surface. *)
  expect_retired
    "PLUTUS V3\n\
     CONTEXT CTX AS SCRIPTCONTEXT\n\
     WITH CTX.SCRIPT AS SPENDING\n\
     \032 REQUIRE ben IN CTX.TX.SIGNATORIES\n\
     \032 ACCEPT\n\
     END WITH\n";
  (* Shadowing: the record's field collides with the variant field the
     enclosing WITH opened, and that is reported, not silently rebound. *)
  expect_retired
    "PLUTUS V3\n\
     TYPE VestingDatum datum AS KEYHASH\n\
     CONTEXT CTX AS SCRIPTCONTEXT\n\
     WITH CTX.SCRIPT AS SPENDING\n\
     \032 WITH DATUM AS VestingDatum\n\
     \032   REQUIRE datum IN CTX.TX.SIGNATORIES\n\
     \032   ACCEPT\n\
     \032 END WITH\n\
     END WITH\n";
  (* Bounded scope: the datum's fields die at the inner END WITH, so a leg
     in a later body that reads one is an error at its line, never a silent
     literal. *)
  expect_retired
    "PLUTUS V3\n\
     TYPE VestingDatum beneficiary AS KEYHASH\n\
     CONTEXT CTX AS SCRIPTCONTEXT\n\
     WITH CTX.SCRIPT AS SPENDING\n\
     \032 WITH DATUM AS VestingDatum\n\
     \032 END WITH\n\
     \032 REQUIRE beneficiary IN CTX.TX.SIGNATORIES\n\
     \032 ACCEPT\n\
     END WITH\n";
  (* A REQUIRE outside every WITH body has read nothing by path. *)
  expect_retired
    "PLUTUS V3\n\
     CONTEXT CTX AS SCRIPTCONTEXT\n\
     REQUIRE \"ben\" IN CTX.TX.SIGNATORIES\n\
     WITH CTX.SCRIPT AS SPENDING\n\
     \032 ACCEPT\n\
     END WITH\n"

(* FAM-1 (lane 89): the removed declarations are gone with the surface.
   Each source is retired at its first token. *)
let test_removed_declarations_refused _ =
  expect_retired
    "PLUTUS V3\n\
     PURPOSE SPENDING\n\
     CONTEXT CTX AS SCRIPTCONTEXT\n\
     WITH CTX.SCRIPT AS SPENDING\n\
     \032 ACCEPT\n\
     END WITH\n";
  expect_retired
    "PLUTUS V3\n\
     DATUM TYPE VestingDatum beneficiary AS KEYHASH\n\
     CONTEXT CTX AS SCRIPTCONTEXT\n\
     WITH CTX.SCRIPT AS SPENDING\n\
     \032 ACCEPT\n\
     END WITH\n";
  expect_retired
    "PLUTUS V3\n\
     CONTEXT CTX AS SCRIPTCONTEXT\n\
     REDEEMER IGNORED\n\
     WITH CTX.SCRIPT AS SPENDING\n\
     \032 ACCEPT\n\
     END WITH\n"

(* FAM-1 (lane 89): redeemer reads on the narrowing surface (bare key,
   deadline, record) have no forward spelling — the forward surface reads
   the redeemer only through TRANSACTION_REDEEMER_MESSAGE and MATCH on
   declared Constr types. The sources are retired; the orphaned reads are
   listed in the lane report. *)
let test_redeemer_property _ =
  expect_retired
    "PLUTUS V3\n\
     CONTEXT CTX AS SCRIPTCONTEXT\n\
     WITH CTX.SCRIPT AS SPENDING\n\
     \032 REQUIRE CTX.REDEEMER IN CTX.TX.SIGNATORIES\n\
     \032 ACCEPT\n\
     END WITH\n";
  (* The redeemer as the announced deadline. *)
  expect_retired
    "PLUTUS V3\n\
     CONTEXT CTX AS SCRIPTCONTEXT\n\
     WITH CTX.SCRIPT AS SPENDING\n\
     \032 REQUIRE CTX.TX.VALIDITY.FROM >= CTX.REDEEMER\n\
     \032 ACCEPT\n\
     END WITH\n";
  (* Reading the redeemer two ways was a shape contradiction; retired. *)
  expect_retired
    "PLUTUS V3\n\
     CONTEXT CTX AS SCRIPTCONTEXT\n\
     WITH CTX.SCRIPT AS SPENDING\n\
     \032 REQUIRE CTX.REDEEMER IN CTX.TX.SIGNATORIES\n\
     \032 REQUIRE CTX.TX.VALIDITY.FROM >= CTX.REDEEMER\n\
     \032 ACCEPT\n\
     END WITH\n";
  (* A narrowed record redeemer: the WITH proves the Constr and opens its
     fields, one artifact serving any beneficiary the spender names. *)
  expect_retired
    "PLUTUS V3\n\
     TYPE VestingDatum beneficiary AS KEYHASH, deadline AS TIME\n\
     CONTEXT CTX AS SCRIPTCONTEXT\n\
     WITH CTX.SCRIPT AS SPENDING\n\
     \032 WITH CTX.REDEEMER AS VestingDatum\n\
     \032   REQUIRE beneficiary IN CTX.TX.SIGNATORIES\n\
     \032   REQUIRE CTX.TX.VALIDITY.FROM >= deadline\n\
     \032   ACCEPT\n\
     \032 END WITH\n\
     END WITH\n"

(* FAM-1 (lane 89): the REF.ID / POLICY path binds have no forward
   spelling — the forward spent-reference boundary checks the shape but
   never binds it for comparison (proved by the general second program of
   test_eq_spent_ref), and the minting currency is proved by the FC04
   port tests. The sources are retired. *)
let test_variant_fields_reachable _ =
  (* The fixture's spent output is tx "tx" index 0. *)
  expect_retired
    "PLUTUS V3\n\
     CONTEXT CTX AS SCRIPTCONTEXT\n\
     WITH CTX.SCRIPT AS SPENDING\n\
     \032 REQUIRE REF.ID IN CTX.TX.SIGNATORIES\n\
     \032 ACCEPT\n\
     END WITH\n";
  (* The fixture's own policy id is "pol". *)
  expect_retired
    "PLUTUS V3\n\
     CONTEXT CTX AS SCRIPTCONTEXT\n\
     WITH CTX.SCRIPT AS MINTING\n\
     \032 REQUIRE POLICY IN CTX.TX.SIGNATORIES\n\
     \032 ACCEPT\n\
     END WITH\n"

(* FAM-1 (lane 89): the version seam is gone with the surface — V1/V2 no
   longer reach the backend (no BE-E011), and a missing or unknown version
   is retired like every other narrowing source: one located
   ABAS-SURFACE-RETIRED diagnostic at the first token. *)
let test_version_seam _ =
  let rest =
    "CONTEXT CTX AS SCRIPTCONTEXT\n\
     WITH CTX.SCRIPT AS SPENDING\n\
     \032 REQUIRE \"ben\" IN CTX.TX.SIGNATORIES\n\
     \032 ACCEPT\n\
     END WITH\n"
  in
  (* A missing version classifies as Narrowing (CONTEXT first): retired. *)
  expect_retired rest;
  List.iter
    (fun version -> expect_retired ("PLUTUS " ^ version ^ "\n" ^ rest))
    [ "V1"; "V2"; "V4" ]

(* FAM-1 (lane 89): the record route is retired with the narrowing route;
   only the legacy PROGRAM route still compiles through Surface (its CLI
   retirement is a previous lane's scope). *)
let test_old_surfaces_still_build _ =
  expect_retired
    "PLUTUS V3\n\
     PURPOSE SPENDING\n\
     DATUM TYPE VestingDatum beneficiary AS KEYHASH, deadline AS TIME\n\
     CONTEXT AS SCRIPTCONTEXT OF VestingDatum\n\
     REDEEMER IGNORED\n\
     REQUIRE HAS_SIGNER CONTEXT.DATUM.beneficiary\n\
     REQUIRE TX_LOWER_BOUND >= CONTEXT.DATUM.deadline\n\
     ACCEPT\n";
  let legacy =
    "PROGRAM Vesting\n\
     DATUM beneficiary AS KEYHASH, deadline AS TIME\n\
     REQUIRE HAS_SIGNER DATUM.beneficiary\n\
     REQUIRE TX_LOWER_BOUND >= DATUM.deadline\n\
     ACCEPT\n"
  in
  let legacy_artifacts = compile_of legacy in
  assert_bool "legacy route: ben datum, ben signs: accept"
    (accepted legacy_artifacts
       (vesting_context ~beneficiary:"ben" ~deadline:1000
          ~signatories:[ "ben" ] ~validity_lower:2000));
  assert_bool "legacy route: cust datum, ben signs: reject"
    (rejected legacy_artifacts
       (vesting_context ~beneficiary:"cust" ~deadline:1000
          ~signatories:[ "ben" ] ~validity_lower:2000))

(* FAM-1 (lane 89): the public CLI compile path retires narrowing sources
   identically to the library route. *)
let test_compile_source_narrowing_route _ =
  expect_cli_retired ~filename:"vesting.abas" source

let suite =
  "a4l-narrowing"
  >::: [
         "design-example-one-artifact" >:: test_design_example_one_artifact;
         "forward-vesting-matrix" >:: test_forward_vesting_matrix;
         "maybe-honesty-both-directions" >:: test_maybe_honesty_both_directions;
         "purpose-from-narrowing-gates" >:: test_purpose_from_narrowing_gates;
         "narrow-script-exactly-once" >:: test_narrow_script_exactly_once;
         "scope-rules" >:: test_scope_rules;
         "removed-declarations-refused" >:: test_removed_declarations_refused;
         "redeemer-property" >:: test_redeemer_property;
         "variant-fields-reachable" >:: test_variant_fields_reachable;
         "version-seam" >:: test_version_seam;
         "old-surfaces-still-build" >:: test_old_surfaces_still_build;
         "compile-source-narrowing-route" >:: test_compile_source_narrowing_route;
       ]

let () = run_test_tt_main suite
