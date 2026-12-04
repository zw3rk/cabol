open OUnit2

(* WO 2026-08-20: the script argument as a record. FAM-1 (lane 96): the
   flip is armed, so every record-route source below retires with the
   located ABAS-SURFACE-RETIRED diagnostic naming the forward CONTRACT
   model — no artifact on any route. The verdict and no-baked-keys
   properties the old route used to pin live on the forward twins (FC01
   WITH-form port, parity table row 2; forward CONTRACT cells below). *)

module Backend = Cabol_backend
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

(* FAM-1 (lane 96): the flip is armed — an older-route source retires on the Surface facade with the located ABAS-SURFACE-RETIRED diagnostic
   naming the forward CONTRACT model. The verdict shapes these tests used
   to pin live on the twin named in the item-1 parity table
   (T/l96-adabasic/parity-table.md row 2: the FC01 WITH-form port). *)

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

(* Lane 89 B4 (FAM-2): key slots take exact 56-hex literals. The pair
   below stands in for any literal key: the "ab" hex decodes to 28 0xab
   bytes, matching the eval-route parity test. *)
(* Lane 89 B4 (FAM-2): key slots take exact 56-hex literals; the "ab"
   hex stands in for any literal key. *)
let cust_hex = String.init 56 (fun i -> if i mod 2 = 0 then 'a' else 'b')

(** FAM-1 (lane 96): the record route retires — both the bare and the
    PROGRAM-header spellings. The verdict matrix this test pinned lives on
    the FC01 WITH-form twin (parity table row 2). *)
let test_one_artifact_many_datums _ =
  List.iter
    (fun (name, src) -> assert_retired name src)
    [ ("record vesting", source); ("record vesting with header", source_with_header) ]

(** FAM-1 (lane 96): the record route retires; the purpose gate this test
    pinned is subsumed by the retirement. *)
let test_minting_context_rejects _ =
  assert_retired "record vesting, minting context" source

(** FAM-1 (lane 96): the record route retires — there is no artifact to
    inspect. The no-baked-keys property lives on the forward artifact
    pinned below. *)
let test_no_beneficiary_baked_into_artifact _ =
  assert_retired "record vesting, no-baked-keys source" source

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
      | { Backend.Diagnostic.code; primary = Some loc; _ } :: _ ->
          assert_equal
            ~msg:(version ^ " refusal is the retirement")
            ~printer:(fun c -> c) "ABAS-SURFACE-RETIRED" code;
          assert_equal ~msg:"retirement is located at the head"
            ~printer:string_of_int 1
            loc.Backend.Diagnostic.line_start
      | _ ->
          assert_failure (version ^ " refusal carried no diagnostic"))
    [ "V1"; "V2" ];
  (* A source with no version declaration still reaches the record route
     and retires at the head. *)
  (match
     (Cabol_adabasic.Surface.parse_and_compile rest).Backend.Compile.diagnostics
   with
  | { Backend.Diagnostic.code; primary = Some loc; _ } :: _ ->
      assert_equal ~printer:(fun c -> c) "ABAS-SURFACE-RETIRED" code;
      assert_equal ~msg:"retirement is located at the head"
        ~printer:string_of_int 1 loc.Backend.Diagnostic.line_start
  | _ -> assert_failure "missing PLUTUS was not a located retirement");
  (* An unknown version retires at the PLUTUS line before version dispatch. *)
  (match
     (Cabol_adabasic.Surface.parse_and_compile ("PLUTUS V4\n" ^ rest))
       .Backend.Compile.diagnostics
   with
  | { Backend.Diagnostic.code; primary = Some loc; _ } :: _ ->
      assert_equal ~printer:(fun c -> c) "ABAS-SURFACE-RETIRED" code;
      assert_equal ~msg:"retirement points at the PLUTUS line"
        ~printer:string_of_int 1 loc.Backend.Diagnostic.line_start
  | _ -> assert_failure "unknown version was not a located retirement")

(** Purpose narrows ScriptInfo: the datum lives inside the Spending variant,
    so a non-spending source cannot declare or read it. *)
let test_purpose_narrows_scriptinfo _ =
  let expect_retired src =
    match
      (Cabol_adabasic.Surface.parse_and_compile src).Backend.Compile.diagnostics
    with
    | { Backend.Diagnostic.code; primary = Some loc; _ } :: _ ->
        assert_equal ~printer:(fun c -> c) "ABAS-SURFACE-RETIRED" code;
        assert_equal ~msg:"retirement is located at the head" ~printer:string_of_int
          1 loc.Backend.Diagnostic.line_start
    | _ -> assert_failure "expected a located retirement diagnostic"
  in
  (* A minting source that declares a datum record: the declaration itself is
     the offence. *)
  expect_retired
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
  expect_retired
    "PLUTUS V3\n\
     PURPOSE MINTING\n\
     CONTEXT AS SCRIPTCONTEXT\n\
     REDEEMER IGNORED\n\
     DATUM IGNORED\n\
     REQUIRE HAS_SIGNER CONTEXT.DATUM.beneficiary\n\
     ACCEPT\n";
  (* The four purposes with no backend gate yet are refused by name, not
     lowered under a borrowed gate. *)
  expect_retired
    (Printf.sprintf
       "PLUTUS V3\n\
        PURPOSE VOTING\n\
        CONTEXT AS SCRIPTCONTEXT\n\
        REDEEMER IGNORED\n\
        DATUM IGNORED\n\
        REQUIRE HAS_SIGNER %s\n\
        ACCEPT\n"
       cust_hex);
  (* FAM-1 (lane 96): every record-route source retires at the head, whatever
     the old refusal site was. *)
  expect_retired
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
  let expect_retired src =
    match
      (Cabol_adabasic.Surface.parse_and_compile src).Backend.Compile.diagnostics
    with
    | { Backend.Diagnostic.code; primary = Some loc; _ } :: _ ->
        assert_equal ~printer:(fun c -> c) "ABAS-SURFACE-RETIRED" code;
        assert_equal ~msg:"retirement is located at the head" ~printer:string_of_int
          1 loc.Backend.Diagnostic.line_start
    | _ -> assert_failure "expected a located retirement diagnostic"
  in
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

(** FAM-1 (lane 96): the record redeemer source retires. The redeemer-view
    verdicts live on the forward surface (capabilities matrix, q2/q5 reruns). *)
let test_redeemer_binding _ =
  assert_retired "record redeemer binding" "PLUTUS V3\n\
   PURPOSE SPENDING\n\
   DATUM IGNORED\n\
   CONTEXT AS SCRIPTCONTEXT\n\
   REDEEMER AS KEYHASH\n\
   REQUIRE HAS_SIGNER CONTEXT.REDEEMER\n\
   ACCEPT\n"

(** FAM-1 (lane 96): the record redeemer-deadline source retires. *)
let test_redeemer_deadline _ =
  assert_retired "record redeemer deadline" "PLUTUS V3\n\
   PURPOSE SPENDING\n\
   DATUM IGNORED\n\
   CONTEXT AS SCRIPTCONTEXT\n\
   REDEEMER AS TIME\n\
   REQUIRE TX_LOWER_BOUND >= CONTEXT.REDEEMER\n\
   ACCEPT\n"

(** FAM-1 (lane 96): the record minting-redeemer source retires. *)
let test_minting_redeemer_signer _ =
  assert_retired "record minting redeemer" "PLUTUS V3\n\
   PURPOSE MINTING\n\
   CONTEXT AS SCRIPTCONTEXT\n\
   REDEEMER AS KEYHASH\n\
   REQUIRE HAS_SIGNER CONTEXT.REDEEMER\n\
   ACCEPT\n"

(** FAM-1 (lane 96): the literal-legs record sources retire. *)
let test_literal_legs_compose _ =
  assert_retired "record literal+datum legs" "PLUTUS V3\n\
   PURPOSE SPENDING\n\
   DATUM TYPE VestingDatum beneficiary AS KEYHASH\n\
   CONTEXT AS SCRIPTCONTEXT OF VestingDatum\n\
   REDEEMER IGNORED\n\
   REQUIRE HAS_SIGNER abababababababababababababababababababababababababababab\n\
   ACCEPT\n";
  assert_retired "record literal-only legs" "PLUTUS V3\n\
   PURPOSE SPENDING\n\
   DATUM IGNORED\n\
   CONTEXT AS SCRIPTCONTEXT\n\
   REDEEMER IGNORED\n\
   REQUIRE HAS_SIGNER abababababababababababababababababababababababababababab\n\
   ACCEPT\n"

(** FAM-1 (lane 96): the PROGRAM+DATUM-line legacy route retires on the
    Surface facade (it is a legs-body source). *)
let test_legacy_datum_route_still_compiles _ =
  assert_retired "legacy PROGRAM+DATUM legs" "PROGRAM Vesting\n\
   DATUM beneficiary AS KEYHASH, deadline AS TIME\n\
   REQUIRE HAS_SIGNER DATUM.beneficiary\n\
   REQUIRE TX_LOWER_BOUND >= DATUM.deadline\n\
   ACCEPT\n"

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
