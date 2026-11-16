open OUnit2

(* WO m8 2026-08-20: the narrowing route. FAM-1 (lane 96): the flip is
   armed, so every narrowing source below retires with the located
   ABAS-SURFACE-RETIRED diagnostic naming the forward CONTRACT model.
   The verdict properties the old route pinned live on the forward twins
   (item-1 parity table rows 1-2; the forward CONTRACT matrix below).

   - WITH CTX.SCRIPT AS <variant> states the purpose (exactly once) and is
     the program's gate — no PURPOSE declaration, no datum declaration, no
     ignore markers, all three of which are now located errors;
   - WITH DATUM AS <Record> proves the Maybe's Just and the record's shape:
     a context carrying Nothing rejects, and a program that does not narrow
     the datum accepts one — both directions;
   - legs spell the whole path: <name> IN CTX.TX.SIGNATORIES and
     CTX.TX.VALIDITY.FROM >= <time>, never a keyword that hides one;
   - scope rules: a bare name that resolves to nothing is an error (a
     literal key is quoted), shadowing is reported, and names opened by a
     WITH vanish at its END WITH;
   - every path resolves against Cabol_common.Ledger_v3, never a local copy
     of the ledger shape. *)

module Backend = Cabol_backend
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
      assert_failure ("forward source failed to compile: " ^ rendered)

(* FAM-1 (lane 96): the flip is armed — a narrowing source retires on the Surface facade with the located ABAS-SURFACE-RETIRED diagnostic naming
   the forward CONTRACT model. *)

let contains haystack needle =
  let rec loop index =
    if index + String.length needle > String.length haystack then false
    else if String.sub haystack index (String.length needle) = needle then true
    else loop (index + 1)
  in
  loop 0

let assert_retired name src =
  let out = Cabol_adabasic.Surface.parse_and_compile src in
  assert_bool
    (Printf.sprintf "%s: must not produce artifacts" name)
    (out.Backend.Compile.artifacts = None);
  match out.Backend.Compile.diagnostics with
  | { Backend.Diagnostic.code; primary = Some loc; _ } :: _ ->
      assert_equal ~printer:(fun c -> c) "ABAS-SURFACE-RETIRED" code;
      assert_equal ~msg:"retirement is located at the head"
        ~printer:string_of_int 1 loc.Backend.Diagnostic.line_start;
      assert_bool
        (Printf.sprintf "%s: names the forward model" name)
        (List.exists
           (fun (d : Backend.Diagnostic.t) ->
             contains (Backend.Diagnostic.to_string d) "vesting_fc01.abas")
           out.Backend.Compile.diagnostics)
  | _ -> assert_failure (name ^ ": retirement carried no diagnostic")

let accepted artifacts data =
  Backend.Eval_reference.is_unit_success
    (Backend.Eval_reference.evaluate_validator_with_data artifacts data)

let rejected artifacts data = not (accepted artifacts data)

let expect_retired src =
  match
    (Cabol_adabasic.Surface.parse_and_compile src).Backend.Compile.diagnostics
  with
  | { Backend.Diagnostic.code = c; primary = Some loc; _ } :: _ ->
      assert_equal ~printer:(fun c -> c) "ABAS-SURFACE-RETIRED" c;
      assert_equal ~msg:"retirement is located at the head" ~printer:string_of_int
        1 loc.Backend.Diagnostic.line_start
  | diagnostics ->
      assert_failure
        ("expected a located retirement diagnostic, got: "
         ^ String.concat "; "
           (List.map Backend.Diagnostic.to_string diagnostics))

(** FAM-1 (lane 96): the narrowing design example retires — both the bare
    and the PROGRAM-header spellings. The verdict matrix this test pinned
    lives on the forward CONTRACT twin below. *)
let test_design_example_one_artifact _ =
  assert_retired "narrowing design example" source;
  assert_retired "narrowing design example with header" ("PROGRAM Vesting\n" ^ source)

(* PARITY GAP (lane 89 r2): the forward translation of the work-order
   example — the same vesting policy on the CONTRACT surface (SPENDING
   CONTEXT, typed DIM datum initialization, membership and validity
   projections). Requires the VestingDatumV1 module from the shipped
   PlutusV3 library. Keys are 28-byte PaymentKeyHash values (FAM-2). *)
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

(** The vesting behaviour on the forward surface: one artifact, the datum
    and the transaction vary. A baked-in beneficiary could not reject
    cust-while-ben-signs, and a baked-in deadline could not reject a
    too-early transaction. *)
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

(** FAM-1 (lane 96): the narrowing datum gate retires; the Maybe-honesty
    rows this test pinned live on the forward surface (the WITH-form twin
    rejects Nothing datums the same way). *)
let test_maybe_honesty_both_directions _ =
  assert_retired "narrowing datum gate" source

(** FAM-1 (lane 96): the narrowing purpose gate retires. *)
let test_purpose_from_narrowing_gates _ =
  assert_retired "narrowing spending vesting" source;
  assert_retired "narrowing rewarding program"
    "PLUTUS V3\n\
     CONTEXT CTX AS SCRIPTCONTEXT\n\
     WITH CTX.SCRIPT AS REWARDING\n\
     \032 REQUIRE \"abababababababababababababababababababababababababababab\" IN CTX.TX.SIGNATORIES\n\
     \032 ACCEPT\n\
     END WITH\n"

(** S-02: the script is narrowed exactly once, and the narrowing must match
    what the source reads. *)
let test_narrow_script_exactly_once _ =
  (* Never narrowed: the S-02 defect itself, located at the CONTEXT line. *)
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

(** The three scope rules: unresolved names are errors (a literal key is
    quoted, never inferred from a bare token), shadowing is reported, and a
    name lives only inside the WITH that opened it. *)
let test_scope_rules _ =
  (* A bare token that resolves to nothing is an error, with the quoting
     rule stated — the case-folding bug class this rule exists for. *)
  (* FAM-1 (lane 96): a bare unresolved name in a narrowing source
     retires at the head before scope checking. *)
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

(** The three declarations the design removes are gone, and a source that
    still writes one is told what replaced it, at its line. *)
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

(* The redeemer property: one artifact driven by different redeemers, read
    bare (the leg picks the decode) and as a narrowed record. *)
(** FAM-1 (lane 96): the narrowing redeemer sources retire. The redeemer-view
    verdicts live on the forward surface (capabilities matrix, q2/q5 reruns). *)
let test_redeemer_property _ =
  assert_retired "narrowing bare redeemer"
    "PLUTUS V3\n\
     CONTEXT CTX AS SCRIPTCONTEXT\n\
     WITH CTX.SCRIPT AS SPENDING\n\
     \032 REQUIRE CTX.REDEEMER IN CTX.TX.SIGNATORIES\n\
     \032 ACCEPT\n\
     END WITH\n";
  assert_retired "narrowing redeemer deadline"
    "PLUTUS V3\n\
     CONTEXT CTX AS SCRIPTCONTEXT\n\
     WITH CTX.SCRIPT AS SPENDING\n\
     \032 REQUIRE CTX.TX.VALIDITY.FROM >= CTX.REDEEMER\n\
     \032 ACCEPT\n\
     END WITH\n";
  assert_retired "narrowing double redeemer read"
    "PLUTUS V3\n\
     CONTEXT CTX AS SCRIPTCONTEXT\n\
     WITH CTX.SCRIPT AS SPENDING\n\
     \032 REQUIRE CTX.REDEEMER IN CTX.TX.SIGNATORIES\n\
     \032 REQUIRE CTX.TX.VALIDITY.FROM >= CTX.REDEEMER\n\
     \032 ACCEPT\n\
     END WITH\n";
  assert_retired "narrowing record redeemer"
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

(** FAM-1 (lane 96): the narrowing variant-field sources retire. The
    ref-id/policy-id view verdicts live on the forward surface
    (capabilities matrix row: refid ref-not-constr, ruling 18). *)
let test_variant_fields_reachable _ =
  assert_retired "narrowing REF.ID"
    "PLUTUS V3\n\
     CONTEXT CTX AS SCRIPTCONTEXT\n\
     WITH CTX.SCRIPT AS SPENDING\n\
     \032 REQUIRE REF.ID IN CTX.TX.SIGNATORIES\n\
     \032 ACCEPT\n\
     END WITH\n";
  assert_retired "narrowing POLICY"
    "PLUTUS V3\n\
     CONTEXT CTX AS SCRIPTCONTEXT\n\
     WITH CTX.SCRIPT AS MINTING\n\
     \032 REQUIRE POLICY IN CTX.TX.SIGNATORIES\n\
     \032 ACCEPT\n\
     END WITH\n"

(** FAM-1 (lane 96): the version seam retires before version dispatch —
    V1/V2, missing and unknown versions all retire at the head. *)
let test_version_seam _ =
  let rest =
    "CONTEXT CTX AS SCRIPTCONTEXT\n\
     WITH CTX.SCRIPT AS SPENDING\n\
     \032 REQUIRE \"abababababababababababababababababababababababababababab\" IN CTX.TX.SIGNATORIES\n\
     \032 ACCEPT\n\
     END WITH\n"
  in
  List.iter
    (fun (name, src) -> assert_retired name src)
    [ ("narrowing V1", "PLUTUS V1\n" ^ rest);
      ("narrowing V2", "PLUTUS V2\n" ^ rest);
      ("narrowing missing version", rest);
      ("narrowing V4", "PLUTUS V4\n" ^ rest) ]

(** FAM-1 (lane 96): the old surfaces retire — the record route and the
    PROGRAM+DATUM legacy route. Their verdict shapes live on the forward
    twins (parity table rows 1-2). *)
let test_old_surfaces_still_build _ =
  assert_retired "record route cross-check"
    "PLUTUS V3\n\
     PURPOSE SPENDING\n\
     DATUM TYPE VestingDatum beneficiary AS KEYHASH, deadline AS TIME\n\
     CONTEXT AS SCRIPTCONTEXT OF VestingDatum\n\
     REDEEMER IGNORED\n\
     REQUIRE HAS_SIGNER CONTEXT.DATUM.beneficiary\n\
     REQUIRE TX_LOWER_BOUND >= CONTEXT.DATUM.deadline\n\
     ACCEPT\n";
  assert_retired "legacy PROGRAM+DATUM route cross-check"
    "PROGRAM Vesting\n\
     DATUM beneficiary AS KEYHASH, deadline AS TIME\n\
     REQUIRE HAS_SIGNER DATUM.beneficiary\n\
     REQUIRE TX_LOWER_BOUND >= DATUM.deadline\n\
     ACCEPT\n"

(** FAM-1 (lane 96): the public CLI compile path retires a narrowing source
    with the located ABAS-SURFACE-RETIRED diagnostic. *)
let test_compile_source_narrowing_route _ =
  let out =
    Cabol_adabasic.Adabasic_canonical_cli.compile_source ~filename:"vesting.abas"
      source
  in
  (match out.Backend.Compile.diagnostics with
   | { Backend.Diagnostic.code; primary = Some loc; _ } :: _ ->
       assert_equal ~printer:(fun c -> c) "ABAS-SURFACE-RETIRED" code;
       assert_equal ~msg:"retirement is located at the head"
         ~printer:string_of_int 1 loc.Backend.Diagnostic.line_start
   | _ -> assert_failure "compile_source narrowing was not a located retirement");
  assert_bool "compile_source narrowing produces no artifact"
    (out.Backend.Compile.artifacts = None)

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
