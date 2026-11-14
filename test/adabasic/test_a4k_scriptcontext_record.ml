open OUnit2

(* WO 2026-08-20: the script argument as a record. CONTEXT AS SCRIPTCONTEXT
   names the one V3 argument, PLUTUS states the version, PURPOSE narrows
   ScriptInfo, and the arguments are read by projection (CONTEXT.DATUM.<f>,
   CONTEXT.REDEEMER) or explicitly marked IGNORED. The properties under test:

   - ONE ARTIFACT: compile once, let only the datum / redeemer / transaction
     vary (recompiling per case would pass with a constant-folding frontend
     and prove nothing);
   - THE VERSION SEAM: a V1/V2 source carries its declaration into
     Backend_config.target and is refused by the backend's BE-E011 — the
     refusal is the backend's, not ours, which is what makes "wired"
     distinguishable from "always V3";
   - PURPOSE NARROWS SCRIPTINFO: the datum is reachable only under SPENDING;
   - every argument is bound or IGNORED, and a declared-but-unused binding is
     reported. *)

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
      assert_failure ("record source failed to compile: " ^ rendered)

let accepted artifacts data =
  Backend.Eval_reference.is_unit_success
    (Backend.Eval_reference.evaluate_validator_with_data artifacts data)

let rejected artifacts data = not (accepted artifacts data)

(* Lane 89 B4 (FAM-2): key slots take exact 56-hex literals. The pair
   below stands in for any literal key: the "ab" hex decodes to 28 0xab
   bytes, matching the eval-route parity test. *)
let cust_hex = String.init 56 (fun i -> if i mod 2 = 0 then 'a' else 'b')
let cust_bytes = String.make 28 '\xab'

let contains haystack needle =
  let rec loop index =
    if index + String.length needle > String.length haystack then false
    else if String.sub haystack index (String.length needle) = needle then true
    else loop (index + 1)
  in
  loop 0

(* Substitute the ScriptContext redeemer (field 1 of the Constr) with raw
   data, so one compiled artifact can be driven by different redeemers. *)
let with_redeemer data = function
  | U.Constr (tag, fields) ->
      U.Constr (tag, List.mapi (fun i f -> if i = 1 then data else f) fields)
  | other -> other

let with_redeemer_bytes text = with_redeemer (U.B (Bytes.of_string text))
let with_redeemer_int n = with_redeemer (U.I (Z.of_int n))

(** Compile once; the datum and the transaction are the only things that
    change from here on. The header-tolerant spelling compiles too. *)
let test_one_artifact_many_datums _ =
  List.iter
    (fun src ->
      let artifacts = compile_of src in
      assert_equal ~printer:(fun stamp -> stamp) "[RESIDUAL-SC]"
        (Backend.Backend_artifacts.cli_stamp_of_option
           artifacts.Backend.Backend_artifacts.residual_mode);
      (* The work-order matrix: accept for ben/ben; a datum naming cust while
         ben signs must reject, which a baked-in "ben" could not do; accept
         once the signature follows the datum. *)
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
      (* The deadline is read the same way: raising it in the datum makes the
         same transaction too early, and catching up accepts again. *)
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
              ~signatories:[ "ben" ] ~validity_lower:4999)))
    [ source; source_with_header ]

(** The route reads a spending datum, so a Minting context must fail closed:
    the purpose gate rejects before any field is walked. *)
let test_minting_context_rejects _ =
  let artifacts = compile_of source in
  assert_bool "a Minting context must reject"
    (rejected artifacts (minting_context ~signatories:[ "ben" ]))

(** Neither test key may be baked into the artifact — that is what makes one
    script serve every agreement. "ben" = 62656e, "cust" = 63757374. *)
let test_no_beneficiary_baked_into_artifact _ =
  let artifacts = compile_of source in
  let uplc = artifacts.Backend.Backend_artifacts.uplc_text in
  assert_bool "signer comparison is live" (contains uplc "equalsByteString");
  assert_bool "uplc must not bake in the test beneficiary"
    (not (contains uplc "62656e"));
  assert_bool "uplc must not bake in the alternate beneficiary"
    (not (contains uplc "63757374"));
  assert_equal ~msg:"same source compiles to the same bytes"
    ~printer:(fun text -> string_of_int (String.length text))
    uplc (compile_of source).Backend.Backend_artifacts.uplc_text

(* PARITY GAP (lane 89 r2): the same no-baked-keys property on the forward
   CONTRACT surface (USES VestingDatumV1, SPENDING CONTEXT, DIM datum).
   Keys are 28-byte PaymentKeyHash values (FAM-2). *)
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

let test_no_beneficiary_baked_into_forward_artifact _ =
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
let test_version_seam _ =
  (* The source from line 2 on, so each case can state its own version. *)
  let rest = String.sub source 10 (String.length source - 10) in
  List.iter
    (fun version ->
      let out =
        Cabol_adabasic.Surface.parse_and_compile
          ("PLUTUS " ^ version ^ "\n" ^ rest)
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
  (* The missing declaration is ours to enforce, located at the head. *)
  (match
     (Cabol_adabasic.Surface.parse_and_compile rest).Backend.Compile.diagnostics
   with
  | { Backend.Diagnostic.code; primary = Some loc; _ } :: _ ->
      assert_equal ~printer:(fun c -> c) "ABAS-SC-RECORD" code;
      assert_equal ~msg:"missing PLUTUS is located at the head"
        ~printer:string_of_int 1 loc.Backend.Diagnostic.line_start
  | _ -> assert_failure "missing PLUTUS was not a located record error");
  (* An unknown version is a located error at the PLUTUS line. *)
  (match
     (Cabol_adabasic.Surface.parse_and_compile ("PLUTUS V4\n" ^ rest))
       .Backend.Compile.diagnostics
   with
  | { Backend.Diagnostic.primary = Some loc; _ } :: _ ->
      assert_equal ~msg:"unknown version points at the PLUTUS line"
        ~printer:string_of_int 1 loc.Backend.Diagnostic.line_start
  | _ -> assert_failure "unknown version was not a located error")

(** Purpose narrows ScriptInfo: the datum lives inside the Spending variant,
    so a non-spending source cannot declare or read it. *)
let test_purpose_narrows_scriptinfo _ =
  let expect_error_line expected src =
    match
      (Cabol_adabasic.Surface.parse_and_compile src).Backend.Compile.diagnostics
    with
    | { Backend.Diagnostic.code; primary = Some loc; _ } :: _ ->
        assert_equal ~printer:(fun c -> c) "ABAS-SC-RECORD" code;
        assert_equal ~msg:"located diagnostic line" ~printer:string_of_int
          expected loc.Backend.Diagnostic.line_start
    | _ -> assert_failure "expected a located record-route error"
  in
  (* A minting source that declares a datum record: the declaration itself is
     the offence. *)
  expect_error_line 3
    (Printf.sprintf
       "PLUTUS V3\n\
        PURPOSE MINTING\n\
        DATUM TYPE VestingDatum beneficiary AS KEYHASH\n\
        CONTEXT AS SCRIPTCONTEXT OF VestingDatum\n\
        REDEEMER IGNORED\n\
        REQUIRE HAS_SIGNER %s\n\
        ACCEPT\n"
       cust_hex);
  (* A minting source that reads a datum field without declaring the record:
     the REQUIRE is the offence. *)
  expect_error_line 6
    "PLUTUS V3\n\
     PURPOSE MINTING\n\
     CONTEXT AS SCRIPTCONTEXT\n\
     REDEEMER IGNORED\n\
     DATUM IGNORED\n\
     REQUIRE HAS_SIGNER CONTEXT.DATUM.beneficiary\n\
     ACCEPT\n";
  (* The four purposes with no backend gate yet are refused by name, not
     lowered under a borrowed gate. *)
  expect_error_line 2
    (Printf.sprintf
       "PLUTUS V3\n\
        PURPOSE VOTING\n\
        CONTEXT AS SCRIPTCONTEXT\n\
        REDEEMER IGNORED\n\
        DATUM IGNORED\n\
        REQUIRE HAS_SIGNER %s\n\
        ACCEPT\n"
       cust_hex);
  (* DATUM IGNORED under a non-spending purpose addresses an argument that
     purpose does not have — Minting's ScriptInfo carries only a
     CurrencySymbol — so the line itself is refused, at its own line. *)
  expect_error_line 5
    (Printf.sprintf
       "PLUTUS V3\n\
        PURPOSE MINTING\n\
        CONTEXT AS SCRIPTCONTEXT\n\
        REDEEMER IGNORED\n\
        DATUM IGNORED\n\
        REQUIRE HAS_SIGNER %s\n\
        ACCEPT\n"
       cust_hex)

(** Every argument is bound or explicitly ignored, and a declared binding no
    leg reads is reported at its declaration. *)
let test_explicit_ignore_and_unused_bindings _ =
  let expect_error_line expected src =
    match
      (Cabol_adabasic.Surface.parse_and_compile src).Backend.Compile.diagnostics
    with
    | { Backend.Diagnostic.code; primary = Some loc; _ } :: _ ->
        assert_equal ~printer:(fun c -> c) "ABAS-SC-RECORD" code;
        assert_equal ~msg:"located diagnostic line" ~printer:string_of_int
          expected loc.Backend.Diagnostic.line_start
    | _ -> assert_failure "expected a located record-route error"
  in
  (* No REDEEMER statement at all: the record has a field nobody addressed. *)
  expect_error_line 4
    "PLUTUS V3\n\
     PURPOSE SPENDING\n\
     DATUM TYPE VestingDatum beneficiary AS KEYHASH\n\
     CONTEXT AS SCRIPTCONTEXT OF VestingDatum\n\
     REQUIRE HAS_SIGNER CONTEXT.DATUM.beneficiary\n\
     ACCEPT\n";
  (* A bound redeemer no leg reads. *)
  expect_error_line 5
    "PLUTUS V3\n\
     PURPOSE SPENDING\n\
     DATUM TYPE VestingDatum beneficiary AS KEYHASH\n\
     CONTEXT AS SCRIPTCONTEXT OF VestingDatum\n\
     REDEEMER AS KEYHASH\n\
     REQUIRE HAS_SIGNER CONTEXT.DATUM.beneficiary\n\
     ACCEPT\n";
  (* A declared datum field no leg reads. *)
  expect_error_line 3
    "PLUTUS V3\n\
     PURPOSE SPENDING\n\
     DATUM TYPE VestingDatum beneficiary AS KEYHASH, deadline AS TIME\n\
     CONTEXT AS SCRIPTCONTEXT OF VestingDatum\n\
     REDEEMER IGNORED\n\
     REQUIRE HAS_SIGNER CONTEXT.DATUM.beneficiary\n\
     ACCEPT\n";
  (* An ignored redeemer cannot be read. *)
  expect_error_line 6
    "PLUTUS V3\n\
     PURPOSE SPENDING\n\
     DATUM IGNORED\n\
     CONTEXT AS SCRIPTCONTEXT\n\
     REDEEMER IGNORED\n\
     REQUIRE HAS_SIGNER CONTEXT.REDEEMER\n\
     ACCEPT\n";
  (* An ignored datum cannot be read either. *)
  expect_error_line 6
    "PLUTUS V3\n\
     PURPOSE SPENDING\n\
     DATUM IGNORED\n\
     CONTEXT AS SCRIPTCONTEXT\n\
     REDEEMER AS KEYHASH\n\
     REQUIRE TX_LOWER_BOUND >= CONTEXT.DATUM.deadline\n\
     ACCEPT\n";
  (* TYPE and IGNORED contradict each other, at the second one. *)
  expect_error_line 5
    "PLUTUS V3\n\
     PURPOSE SPENDING\n\
     DATUM TYPE VestingDatum beneficiary AS KEYHASH\n\
     CONTEXT AS SCRIPTCONTEXT OF VestingDatum\n\
     DATUM IGNORED\n\
     REDEEMER IGNORED\n\
     REQUIRE HAS_SIGNER CONTEXT.DATUM.beneficiary\n\
     ACCEPT\n";
  (* A spending source must address the datum one way or the other. *)
  expect_error_line 3
    "PLUTUS V3\n\
     PURPOSE SPENDING\n\
     CONTEXT AS SCRIPTCONTEXT\n\
     REDEEMER AS KEYHASH\n\
     REQUIRE HAS_SIGNER CONTEXT.REDEEMER\n\
     ACCEPT\n";
  (* OF names a record the source then ignores. *)
  expect_error_line 4
    (Printf.sprintf
       "PLUTUS V3\n\
        PURPOSE SPENDING\n\
        DATUM IGNORED\n\
        CONTEXT AS SCRIPTCONTEXT OF VestingDatum\n\
        REDEEMER IGNORED\n\
        REQUIRE HAS_SIGNER %s\n\
        ACCEPT\n"
       cust_hex);
  (* A declared record the context does not tie. *)
  expect_error_line 4
    "PLUTUS V3\n\
     PURPOSE SPENDING\n\
     DATUM TYPE VestingDatum beneficiary AS KEYHASH\n\
     CONTEXT AS SCRIPTCONTEXT\n\
     REDEEMER IGNORED\n\
     REQUIRE HAS_SIGNER CONTEXT.DATUM.beneficiary\n\
     ACCEPT\n";
  (* The legacy DATUM.<field> spelling is guided to the record spelling. *)
  expect_error_line 6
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
let test_redeemer_binding _ =
  let redeemer_source =
    "PLUTUS V3\n\
     PURPOSE SPENDING\n\
     DATUM IGNORED\n\
     CONTEXT AS SCRIPTCONTEXT\n\
     REDEEMER AS KEYHASH\n\
     REQUIRE HAS_SIGNER CONTEXT.REDEEMER\n\
     ACCEPT\n"
  in
  let artifacts = compile_of redeemer_source in
  let spending ~signatories =
    vesting_context ~beneficiary:"unused" ~deadline:0 ~signatories
      ~validity_lower:2000
  in
  (* The fixture redeemer is an integer: the KEYHASH decode fails closed. *)
  assert_bool "an integer redeemer is not a key: reject"
    (rejected artifacts (spending ~signatories:[ "ben" ]));
  (* The redeemer names who must sign. *)
  assert_bool "redeemer names ben, ben signs: accept"
    (accepted
       artifacts
       (with_redeemer_bytes "ben" (spending ~signatories:[ "ben" ])));
  assert_bool "redeemer names ben, cust signs: reject"
    (rejected
       artifacts
       (with_redeemer_bytes "ben" (spending ~signatories:[ "cust" ])));
  (* Same artifact, different redeemer: now cust is the one who must sign. *)
  assert_bool "redeemer names cust, cust signs: accept"
    (accepted
       artifacts
       (with_redeemer_bytes "cust" (spending ~signatories:[ "cust" ])));
  assert_bool "redeemer names cust, ben signs: reject"
    (rejected
       artifacts
       (with_redeemer_bytes "cust" (spending ~signatories:[ "ben" ])));
  (* No key is baked in — the comparison is live. *)
  let uplc = artifacts.Backend.Backend_artifacts.uplc_text in
  assert_bool "redeemer comparison is live" (contains uplc "equalsByteString");
  assert_bool "uplc must not bake in ben" (not (contains uplc "62656e"));
  assert_bool "uplc must not bake in cust" (not (contains uplc "63757374"))

(** The redeemer as TIME: the spender announces the deadline, and the same
    artifact enforces whatever it announces. *)
let test_redeemer_deadline _ =
  let redeemer_source =
    "PLUTUS V3\n\
     PURPOSE SPENDING\n\
     DATUM IGNORED\n\
     CONTEXT AS SCRIPTCONTEXT\n\
     REDEEMER AS TIME\n\
     REQUIRE TX_LOWER_BOUND >= CONTEXT.REDEEMER\n\
     ACCEPT\n"
  in
  let artifacts = compile_of redeemer_source in
  let spending ~validity_lower =
    vesting_context ~beneficiary:"unused" ~deadline:0
      ~signatories:[ "anyone" ] ~validity_lower
  in
  assert_bool "redeemer says 2000, tx at 2000: accept"
    (accepted artifacts
       (with_redeemer_int 2000 (spending ~validity_lower:2000)));
  assert_bool "redeemer says 2000, tx at 1999: reject"
    (rejected artifacts
       (with_redeemer_int 2000 (spending ~validity_lower:1999)));
  assert_bool "redeemer says 5000, tx at 2000: reject"
    (rejected artifacts
       (with_redeemer_int 5000 (spending ~validity_lower:2000)))

(** A minting policy that requires the signature its redeemer names: the
    outermost declared purpose is the program's, and it stays minting even
    though a signature check records Spending of its own. *)
let test_minting_redeemer_signer _ =
  let minting_source =
    "PLUTUS V3\n\
     PURPOSE MINTING\n\
     CONTEXT AS SCRIPTCONTEXT\n\
     REDEEMER AS KEYHASH\n\
     REQUIRE HAS_SIGNER CONTEXT.REDEEMER\n\
     ACCEPT\n"
  in
  let artifacts = compile_of minting_source in
  assert_bool "minting: redeemer names ben, ben signs: accept"
    (accepted
       artifacts
       (with_redeemer_bytes "ben" (minting_context ~signatories:[ "ben" ])));
  assert_bool "minting: redeemer names ben, cust signs: reject"
    (rejected
       artifacts
       (with_redeemer_bytes "ben" (minting_context ~signatories:[ "cust" ])));
  (* The purpose gate is the declared one: the spending context the program
     was not declared for fails closed. *)
  assert_bool "minting policy must reject a spending context"
    (rejected
       artifacts
       (with_redeemer_bytes "ben"
          (vesting_context ~beneficiary:"unused" ~deadline:0
             ~signatories:[ "ben" ] ~validity_lower:2000)))

(** Literal legs compose with projections on the record route: both the
    literal custodian and the datum's beneficiary must sign. *)
let test_literal_legs_compose _ =
  let mixed =
    Printf.sprintf
      "PLUTUS V3\n\
       PURPOSE SPENDING\n\
       DATUM TYPE VestingDatum beneficiary AS KEYHASH\n\
       CONTEXT AS SCRIPTCONTEXT OF VestingDatum\n\
       REDEEMER IGNORED\n\
       REQUIRE HAS_SIGNER %s\n\
       REQUIRE HAS_SIGNER CONTEXT.DATUM.beneficiary\n\
       ACCEPT\n"
      cust_hex
  in
  let artifacts = compile_of mixed in
  assert_bool "literal and datum signers both present: accept"
    (accepted artifacts
       (vesting_context ~beneficiary:"ben" ~deadline:1000
          ~signatories:[ "ben"; cust_bytes ] ~validity_lower:2000));
  assert_bool "literal signer missing: reject"
    (rejected artifacts
       (vesting_context ~beneficiary:"ben" ~deadline:1000
          ~signatories:[ "ben" ] ~validity_lower:2000));
  (* A literal-only record source carries its declared purpose gate too: the
     minting context fails closed even though no datum or redeemer is read. *)
  let literal_only =
    Printf.sprintf
      "PLUTUS V3\n\
       PURPOSE SPENDING\n\
       DATUM IGNORED\n\
       CONTEXT AS SCRIPTCONTEXT\n\
       REDEEMER IGNORED\n\
       REQUIRE HAS_SIGNER %s\n\
       ACCEPT\n"
      cust_hex
  in
  let literal_artifacts = compile_of literal_only in
  assert_bool "literal-only: custodian signs on a spending context: accept"
    (accepted literal_artifacts
       (vesting_context ~beneficiary:"ben" ~deadline:1000
          ~signatories:[ cust_bytes ] ~validity_lower:2000));
  assert_bool "literal-only: a minting context fails the spending gate"
    (rejected literal_artifacts (minting_context ~signatories:[ cust_bytes ]))

(** The previous round's DATUM-line route still compiles unchanged: the
    record route is additive, not a replacement. *)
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
         "no-beneficiary-baked-into-forward-artifact"
         >:: test_no_beneficiary_baked_into_forward_artifact;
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
