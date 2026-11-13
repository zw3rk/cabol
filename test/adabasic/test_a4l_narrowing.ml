open OUnit2

(* WO m8 2026-08-20: the narrowing route. One named argument, paths from it,
   and narrowing as the single operation that proves a constructor:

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

let minting_context ~signatories =
  Cabol_kernel.Sc_fixture.to_script_context_data
    ~signatories ~validity_lower:2000
    (Cabol_kernel.Sc_fixture.Minting
       { currency_symbol = "pol"; redeemer_int = 0; lovelace_have = 1;
         lovelace_need = 1 })

let compile_of src =
  let out = Cabol_adabasic.Surface.parse_and_compile src in
  match out.Backend.Compile.artifacts with
  | Some artifacts -> artifacts
  | None ->
      let rendered =
        String.concat "; "
          (List.map Backend.Diagnostic.to_string out.Backend.Compile.diagnostics)
      in
      assert_failure ("narrowing source failed to compile: " ^ rendered)

(* Lane 89 B4 (FAM-2): key slots take exact 56-hex literals. The pair
   below stands in for any literal key: the "ab" hex decodes to 28 0xab
   bytes, matching the eval-route parity test. *)
let cust_hex = String.init 56 (fun i -> if i mod 2 = 0 then 'a' else 'b')
let cust_bytes = String.make 28 '\xab'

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

(* Substitute one field of the ScriptContext Constr so a single compiled
   artifact can be driven by different ScriptInfos, redeemers, … *)
let with_script_context_field ~index value = function
  | U.Constr (tag, fields) ->
      U.Constr
        (tag, List.mapi (fun i field -> if i = index then value else field) fields)
  | other -> other

let with_redeemer data = with_script_context_field ~index:1 data
let with_redeemer_bytes text = with_redeemer (U.B (Bytes.of_string text))
let with_redeemer_int n = with_redeemer (U.I (Z.of_int n))

(* A record redeemer shaped like the declared VestingDatum:
   Constr 0 [B beneficiary; I deadline]. *)
let with_redeemer_record who deadline =
  with_redeemer
    (U.Constr (Z.of_int 0, [ U.B (Bytes.of_string who); U.I (Z.of_int deadline) ]))

(* A spending context whose ScriptInfo carries Nothing: the Maybe is honest
   only if a program that narrows the datum rejects this, and a program that
   does not narrow it accepts it. *)
let with_no_datum = function
  | U.Constr (tag, fields) ->
      U.Constr
        ( tag,
          List.mapi
            (fun i field ->
              if i = 2 then
                Cabol_kernel.Sc_fixture.data_script_info_spending_no_datum
                  ~tx_id:"tx" ~index:0
              else field)
            fields )
  | other -> other

(* A Rewarding context: ScriptInfo = Constr 2 [Credential], with a
   well-formed PubKey credential (the lane-61 payload gate walks past
   the tag into the credential envelope). *)
let rewarding_script_info =
  U.Constr
    ( Z.of_int Cabol_common.Plutus_v3.ScriptInfo.rewarding_tag,
      [ U.Constr
          (Z.of_int 0, [ U.B (Bytes.of_string (String.make 28 'c')) ]) ] )

let as_rewarding = with_script_context_field ~index:2 rewarding_script_info

let expect_error_line ?(code = "ABAS-SC-NARROW") expected src =
  match
    (Cabol_adabasic.Surface.parse_and_compile src).Backend.Compile.diagnostics
  with
  | { Backend.Diagnostic.code = c; primary = Some loc; _ } :: _ ->
      assert_equal ~printer:(fun c -> c) code c;
      assert_equal ~msg:"located diagnostic line" ~printer:string_of_int
        expected loc.Backend.Diagnostic.line_start
  | diagnostics ->
      assert_failure
        ("expected a located narrowing error, got: "
         ^ String.concat "; "
           (List.map Backend.Diagnostic.to_string diagnostics))

(** The design's example: one artifact, the datum and the transaction vary.
    A baked-in beneficiary could not reject cust-while-ben-signs, and a
    baked-in deadline could not reject a too-early transaction. A PROGRAM
    header is tolerated, the teaching shape of every other AdaBasic source. *)
let test_design_example_one_artifact _ =
  let artifacts = compile_of source in
  let _header_artifacts = compile_of ("PROGRAM Vesting\n" ^ source) in
  assert_equal ~printer:(fun stamp -> stamp) "[RESIDUAL-SC]"
    (Backend.Backend_artifacts.cli_stamp_of_option
       artifacts.Backend.Backend_artifacts.residual_mode);
  assert_bool "ben datum, ben signs: accept"
    (accepted artifacts
       (vesting_context ~beneficiary:"ben" ~deadline:1000
          ~signatories:[ "ben" ] ~validity_lower:2000));
  assert_bool "cust datum, ben signs: reject"
    (rejected artifacts
       (vesting_context ~beneficiary:"cust" ~deadline:1000
          ~signatories:[ "ben" ] ~validity_lower:2000));
  assert_bool "cust datum, cust signs: accept"
    (accepted artifacts
       (vesting_context ~beneficiary:"cust" ~deadline:1000
          ~signatories:[ "cust" ] ~validity_lower:2000));
  assert_bool "raised datum deadline, unchanged transaction: reject"
    (rejected artifacts
       (vesting_context ~beneficiary:"ben" ~deadline:5000
          ~signatories:[ "ben" ] ~validity_lower:2000));
  assert_bool "raised datum deadline, caught-up transaction: accept"
    (accepted artifacts
       (vesting_context ~beneficiary:"ben" ~deadline:5000
          ~signatories:[ "ben" ] ~validity_lower:5000));
  assert_bool "one millisecond early: reject"
    (rejected artifacts
       (vesting_context ~beneficiary:"ben" ~deadline:5000
          ~signatories:[ "ben" ] ~validity_lower:4999));
  (* No test key is baked in: the comparisons are live. "ben" = 62656e. *)
  let uplc = artifacts.Backend.Backend_artifacts.uplc_text in
  assert_bool "signer comparison is live" (contains uplc "equalsByteString");
  assert_bool "uplc must not bake in the test beneficiary"
    (not (contains uplc "62656e"));
  assert_bool "uplc must not bake in the alternate beneficiary"
    (not (contains uplc "63757374"));
  assert_equal ~msg:"same source compiles to the same bytes"
    ~printer:(fun text -> string_of_int (String.length text))
    uplc (compile_of source).Backend.Backend_artifacts.uplc_text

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

(** The Maybe is honest, both directions, against the same Nothing-carrying
    context: narrowing the datum rejects it, not narrowing it accepts it. *)
let test_maybe_honesty_both_directions _ =
  let narrowed = compile_of source in
  assert_bool "a narrowed datum rejects a Nothing ScriptInfo"
    (rejected narrowed
       (with_no_datum
          (vesting_context ~beneficiary:"ben" ~deadline:1000
             ~signatories:[ "ben" ] ~validity_lower:2000)));
  let unnarrowed =
    compile_of
      (Printf.sprintf
         "PLUTUS V3\n\
          CONTEXT CTX AS SCRIPTCONTEXT\n\
          WITH CTX.SCRIPT AS SPENDING\n\
          \032 REQUIRE \"%s\" IN CTX.TX.SIGNATORIES\n\
          \032 ACCEPT\n\
          END WITH\n"
         cust_hex)
  in
  assert_bool "an unnarrowed datum accepts a Nothing ScriptInfo"
    (accepted unnarrowed
       (with_no_datum
          (vesting_context ~beneficiary:"ben" ~deadline:1000
             ~signatories:[ cust_bytes ] ~validity_lower:2000)));
  assert_bool "the signer still gates the unnarrowed program"
    (rejected unnarrowed
       (with_no_datum
          (vesting_context ~beneficiary:"ben" ~deadline:1000
             ~signatories:[ "cust" ] ~validity_lower:2000)))

(** The narrowing is the gate: the spending program rejects a minting
    context, and a rewarding program — a purpose no earlier route could
    state — both accepts its own context and rejects a spending one. *)
let test_purpose_from_narrowing_gates _ =
  let vesting = compile_of source in
  assert_bool "the vesting program is gated spending"
    (rejected vesting (minting_context ~signatories:[ "ben" ]));
  let rewarding =
    compile_of
      (Printf.sprintf
         "PLUTUS V3\n\
          CONTEXT CTX AS SCRIPTCONTEXT\n\
          WITH CTX.SCRIPT AS REWARDING\n\
          \032 REQUIRE \"%s\" IN CTX.TX.SIGNATORIES\n\
          \032 ACCEPT\n\
          END WITH\n"
         cust_hex)
  in
  let spending_ctx ~signatories =
    vesting_context ~beneficiary:"unused" ~deadline:0 ~signatories
      ~validity_lower:2000
  in
  assert_bool "a rewarding program accepts a rewarding context"
    (accepted rewarding
       (as_rewarding (spending_ctx ~signatories:[ cust_bytes ])));
  assert_bool "a rewarding program rejects a spending context"
    (rejected rewarding (spending_ctx ~signatories:[ "ben" ]));
  assert_bool "the signer still gates under rewarding"
    (rejected rewarding
       (as_rewarding (spending_ctx ~signatories:[ "cust" ])))

(** S-02: the script is narrowed exactly once, and the narrowing must match
    what the source reads. *)
let test_narrow_script_exactly_once _ =
  (* Never narrowed: the S-02 defect itself, located at the CONTEXT line. *)
  expect_error_line 3
    "PLUTUS V3\n\
     CONTEXT CTX AS SCRIPTCONTEXT\n\
     WITH CTX.TX.VALIDITY.FROM >= 1000\n\
     \032 ACCEPT\n\
     END WITH\n";
  (* Narrowed twice: a program cannot state two purposes. *)
  expect_error_line 4
    "PLUTUS V3\n\
     CONTEXT CTX AS SCRIPTCONTEXT\n\
     WITH CTX.SCRIPT AS SPENDING\n\
     \032 WITH CTX.SCRIPT AS MINTING\n\
     \032   ACCEPT\n\
     \032 END WITH\n\
     END WITH\n";
  (* The wrong variant for what the source then reads: DATUM exists only on
     the Spending variant, so the narrowing that needs it is the offence. *)
  expect_error_line 5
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
  expect_error_line 3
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
  (match
     (Cabol_adabasic.Surface.parse_and_compile
        "PLUTUS V3\n\
         CONTEXT CTX AS SCRIPTCONTEXT\n\
         WITH CTX.SCRIPT AS SPENDING\n\
         \032 REQUIRE ben IN CTX.TX.SIGNATORIES\n\
         \032 ACCEPT\n\
         END WITH\n")
       .Backend.Compile.diagnostics
   with
  | { Backend.Diagnostic.message; primary = Some loc; _ } :: _ ->
      assert_equal ~printer:string_of_int 4 loc.Backend.Diagnostic.line_start;
      assert_bool "the error says the name is not in scope"
        (contains message "is not a name in scope");
      assert_bool "the error teaches the literal spelling"
        (contains message "quote")
  | _ -> assert_failure "a bare unresolved name was not a located error");
  (* Shadowing: the record's field collides with the variant field the
     enclosing WITH opened, and that is reported, not silently rebound. *)
  expect_error_line 5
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
  expect_error_line 7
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
  expect_error_line 3
    "PLUTUS V3\n\
     CONTEXT CTX AS SCRIPTCONTEXT\n\
     REQUIRE \"ben\" IN CTX.TX.SIGNATORIES\n\
     WITH CTX.SCRIPT AS SPENDING\n\
     \032 ACCEPT\n\
     END WITH\n"

(** The three declarations the design removes are gone, and a source that
    still writes one is told what replaced it, at its line. *)
let test_removed_declarations_refused _ =
  expect_error_line 2
    "PLUTUS V3\n\
     PURPOSE SPENDING\n\
     CONTEXT CTX AS SCRIPTCONTEXT\n\
     WITH CTX.SCRIPT AS SPENDING\n\
     \032 ACCEPT\n\
     END WITH\n";
  expect_error_line 2
    "PLUTUS V3\n\
     DATUM TYPE VestingDatum beneficiary AS KEYHASH\n\
     CONTEXT CTX AS SCRIPTCONTEXT\n\
     WITH CTX.SCRIPT AS SPENDING\n\
     \032 ACCEPT\n\
     END WITH\n";
  expect_error_line 3
    "PLUTUS V3\n\
     CONTEXT CTX AS SCRIPTCONTEXT\n\
     REDEEMER IGNORED\n\
     WITH CTX.SCRIPT AS SPENDING\n\
     \032 ACCEPT\n\
     END WITH\n"

(** The redeemer property: one artifact driven by different redeemers, read
    bare (the leg picks the decode) and as a narrowed record. *)
let test_redeemer_property _ =
  let bare =
    compile_of
      "PLUTUS V3\n\
       CONTEXT CTX AS SCRIPTCONTEXT\n\
       WITH CTX.SCRIPT AS SPENDING\n\
       \032 REQUIRE CTX.REDEEMER IN CTX.TX.SIGNATORIES\n\
       \032 ACCEPT\n\
       END WITH\n"
  in
  let spending ~signatories =
    vesting_context ~beneficiary:"unused" ~deadline:0 ~signatories
      ~validity_lower:2000
  in
  (* The fixture's redeemer is an integer: the key decode fails closed. *)
  assert_bool "an integer redeemer is not a key: reject"
    (rejected bare (spending ~signatories:[ "ben" ]));
  assert_bool "redeemer names ben, ben signs: accept"
    (accepted bare (with_redeemer_bytes "ben" (spending ~signatories:[ "ben" ])));
  assert_bool "redeemer names ben, cust signs: reject"
    (rejected bare (with_redeemer_bytes "ben" (spending ~signatories:[ "cust" ])));
  assert_bool "redeemer names cust, cust signs: accept"
    (accepted
       bare (with_redeemer_bytes "cust" (spending ~signatories:[ "cust" ])));
  let uplc = bare.Backend.Backend_artifacts.uplc_text in
  assert_bool "redeemer comparison is live" (contains uplc "equalsByteString");
  assert_bool "uplc must not bake in ben" (not (contains uplc "62656e"));
  assert_bool "uplc must not bake in cust" (not (contains uplc "63757374"));
  (* The redeemer as the announced deadline: same artifact, other redeemers. *)
  let as_deadline =
    compile_of
      "PLUTUS V3\n\
       CONTEXT CTX AS SCRIPTCONTEXT\n\
       WITH CTX.SCRIPT AS SPENDING\n\
       \032 REQUIRE CTX.TX.VALIDITY.FROM >= CTX.REDEEMER\n\
       \032 ACCEPT\n\
       END WITH\n"
  in
  let at ~validity_lower =
    vesting_context ~beneficiary:"unused" ~deadline:0
      ~signatories:[ "anyone" ] ~validity_lower
  in
  assert_bool "redeemer says 2000, tx at 2000: accept"
    (accepted as_deadline (with_redeemer_int 2000 (at ~validity_lower:2000)));
  assert_bool "redeemer says 2000, tx at 1999: reject"
    (rejected as_deadline (with_redeemer_int 2000 (at ~validity_lower:1999)));
  assert_bool "redeemer says 5000, tx at 2000: reject"
    (rejected as_deadline (with_redeemer_int 5000 (at ~validity_lower:2000)));
  (* Reading the redeemer two ways is a shape contradiction, located at the
     second read. *)
  expect_error_line 5
    "PLUTUS V3\n\
     CONTEXT CTX AS SCRIPTCONTEXT\n\
     WITH CTX.SCRIPT AS SPENDING\n\
     \032 REQUIRE CTX.REDEEMER IN CTX.TX.SIGNATORIES\n\
     \032 REQUIRE CTX.TX.VALIDITY.FROM >= CTX.REDEEMER\n\
     \032 ACCEPT\n\
     END WITH\n";
  (* A narrowed record redeemer: the WITH proves the Constr and opens its
     fields, one artifact serving any beneficiary the spender names. *)
  let record_src =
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
  in
  let record_artifacts = compile_of record_src in
  let signed_by_ben ~validity_lower =
    vesting_context ~beneficiary:"unused" ~deadline:0 ~signatories:[ "ben" ]
      ~validity_lower
  in
  assert_bool "record redeemer: ben named, ben signs, in time: accept"
    (accepted record_artifacts
       (with_redeemer_record "ben" 2000 (signed_by_ben ~validity_lower:2000)));
  assert_bool "record redeemer: cust named, ben signs: reject"
    (rejected record_artifacts
       (with_redeemer_record "cust" 2000 (signed_by_ben ~validity_lower:2000)));
  assert_bool "record redeemer: deadline not met: reject"
    (rejected record_artifacts
       (with_redeemer_record "ben" 5000 (signed_by_ben ~validity_lower:2000)))

(** Every ScriptInfo variant field is reachable: the spending TxOutRef's id
    and the minting CurrencySymbol bind and compare, where earlier rounds
    could only check them against constants. *)
let test_variant_fields_reachable _ =
  let ref_id =
    compile_of
      "PLUTUS V3\n\
       CONTEXT CTX AS SCRIPTCONTEXT\n\
       WITH CTX.SCRIPT AS SPENDING\n\
       \032 REQUIRE REF.ID IN CTX.TX.SIGNATORIES\n\
       \032 ACCEPT\n\
       END WITH\n"
  in
  (* The fixture's spent output is tx "tx" index 0. *)
  assert_bool "the spent tx id signs: accept"
    (accepted ref_id
       (vesting_context ~beneficiary:"unused" ~deadline:0
          ~signatories:[ "tx" ] ~validity_lower:2000));
  assert_bool "someone else signs: reject"
    (rejected ref_id
       (vesting_context ~beneficiary:"unused" ~deadline:0
          ~signatories:[ "ben" ] ~validity_lower:2000));
  let policy =
    compile_of
      "PLUTUS V3\n\
       CONTEXT CTX AS SCRIPTCONTEXT\n\
       WITH CTX.SCRIPT AS MINTING\n\
       \032 REQUIRE POLICY IN CTX.TX.SIGNATORIES\n\
       \032 ACCEPT\n\
       END WITH\n"
  in
  (* The fixture's own policy id is "pol". *)
  assert_bool "the policy id signs: accept"
    (accepted policy (minting_context ~signatories:[ "pol" ]));
  assert_bool "someone else signs: reject"
    (rejected policy (minting_context ~signatories:[ "ben" ]))

(** The version seam: a V1/V2 source is refused by the backend's BE-E011
    (the declaration rode into Backend_config.target untouched), a missing
    or unknown version is ours to report, located. *)
let test_version_seam _ =
  let rest =
    Printf.sprintf
      "CONTEXT CTX AS SCRIPTCONTEXT\n\
       WITH CTX.SCRIPT AS SPENDING\n\
       \032 REQUIRE \"%s\" IN CTX.TX.SIGNATORIES\n\
       \032 ACCEPT\n\
       END WITH\n"
      cust_hex
  in
  List.iter
    (fun version ->
      let out =
        Cabol_adabasic.Surface.parse_and_compile ("PLUTUS " ^ version ^ "\n" ^ rest)
      in
      assert_bool (version ^ " must not produce artifacts")
        (out.Backend.Compile.artifacts = None);
      match out.Backend.Compile.diagnostics with
      | { Backend.Diagnostic.code; _ } :: _ ->
          assert_equal ~msg:(version ^ " refusal is the backend's BE-E011")
            ~printer:(fun c -> c) "BE-E011" code
      | [] ->
          assert_failure (version ^ " refusal carried no diagnostic"))
    [ "V1"; "V2" ];
  expect_error_line 1 rest;
  expect_error_line 1 ("PLUTUS V4\n" ^ rest)

(** The previous surfaces still compile and still evaluate: the narrowing
    route is additive. The whole a4k suite covers the record route; this is
    the local cross-check. *)
let test_old_surfaces_still_build _ =
  let record_route =
    "PLUTUS V3\n\
     PURPOSE SPENDING\n\
     DATUM TYPE VestingDatum beneficiary AS KEYHASH, deadline AS TIME\n\
     CONTEXT AS SCRIPTCONTEXT OF VestingDatum\n\
     REDEEMER IGNORED\n\
     REQUIRE HAS_SIGNER CONTEXT.DATUM.beneficiary\n\
     REQUIRE TX_LOWER_BOUND >= CONTEXT.DATUM.deadline\n\
     ACCEPT\n"
  in
  let record_artifacts = compile_of record_route in
  assert_bool "record route: ben datum, ben signs: accept"
    (accepted record_artifacts
       (vesting_context ~beneficiary:"ben" ~deadline:1000
          ~signatories:[ "ben" ] ~validity_lower:2000));
  assert_bool "record route: cust datum, ben signs: reject"
    (rejected record_artifacts
       (vesting_context ~beneficiary:"cust" ~deadline:1000
          ~signatories:[ "ben" ] ~validity_lower:2000));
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

(** m8: the public CLI compile path shares [compile_source], not only
    [Surface.parse_and_compile]. *)
let test_compile_source_narrowing_route _ =
  let out =
    Cabol_adabasic.Adabasic_canonical_cli.compile_source ~filename:"vesting.abas"
      source
  in
  match out.Backend.Compile.artifacts with
  | Some artifacts ->
      assert_bool "compile_source narrowing accepts ben/ben/late"
        (accepted artifacts
           (vesting_context ~beneficiary:"ben" ~deadline:1000
              ~signatories:[ "ben" ] ~validity_lower:2000))
  | None ->
      let rendered =
        String.concat "; "
          (List.map Backend.Diagnostic.to_string out.Backend.Compile.diagnostics)
      in
      assert_failure ("compile_source narrowing failed: " ^ rendered)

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
