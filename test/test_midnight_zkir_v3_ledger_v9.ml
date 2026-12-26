(* WP6: focused OUnit suite for Midnight ZKIR v3 / ledger-v9 support.

   Covers WP1/WP2 (version authority, allowlist gating, fixtures),
   WP3/WP4 (field framing, v3 IrType, v3 emitter path, control-flow
   refusals) and WP5 (ledger-v9 transcript conformance). Default v2/v8
   behavior is pinned byte-identical by the byte_identity tests. *)

open OUnit2

(* ------------------------------------------------------------------ *)
(* Small helpers                                                       *)
(* ------------------------------------------------------------------ *)

let parse_source ~filename source =
  match Cabol_parser.Parse.parse_string ~filename source with
  | Ok program -> program
  | Error err -> assert_failure (Cabol_parser.Parse.format_error err)

let project_file path =
  if Sys.file_exists path then path
  else
    let from_dune_test = Filename.concat "../../.." path in
    if Sys.file_exists from_dune_test then from_dune_test else path

let json_assoc = function
  | `Assoc xs -> xs
  | _ -> assert_failure "expected JSON object"

let json_field name json =
  match List.assoc_opt name (json_assoc json) with
  | Some value -> value
  | None -> assert_failure ("missing JSON field " ^ name)

let json_string = function
  | `String s -> s
  | _ -> assert_failure "expected JSON string"

let json_int = function
  | `Int n -> n
  | _ -> assert_failure "expected JSON int"

let json_list = function
  | `List xs -> xs
  | _ -> assert_failure "expected JSON list"

let assert_contains name needle haystack =
  try ignore (Str.search_forward (Str.regexp_string needle) haystack 0)
  with Not_found ->
    assert_failure (Printf.sprintf "%s: missing %S" name needle)

let assert_not_contains name needle haystack =
  try
    ignore (Str.search_forward (Str.regexp_string needle) haystack 0);
    assert_failure (Printf.sprintf "%s: forbidden %S present" name needle)
  with Not_found -> ()

let with_env vars f =
  (* Env isolation via fork: OCaml cannot unset variables, and the
     harness fails the suite when the parent environment drifts. The
     child inherits the environment, applies the overrides, and runs
     the body; the parent only observes the exit status. *)
  (match Unix.fork () with
  | 0 ->
      List.iter (fun (key, value) -> Unix.putenv key value) vars;
      (try
         f ();
         exit 0
       with exn ->
         Printf.eprintf "wp6 env-isolated body failed: %s\n%!"
           (Printexc.to_string exn);
         exit 42)
  | pid -> (
      match Unix.waitpid [] pid with
      | _, Unix.WEXITED 0 -> ()
      | _, Unix.WEXITED code ->
          assert_failure
            (Printf.sprintf "env-isolated test exited %d" code)
      | _, Unix.WSIGNALED signal ->
          assert_failure
            (Printf.sprintf "env-isolated test signaled %d" signal)
      | _, Unix.WSTOPPED signal ->
          assert_failure
            (Printf.sprintf "env-isolated test stopped %d" signal))
  | exception Unix.Unix_error (error, _, _) ->
      assert_failure ("fork failed: " ^ Unix.error_message error))

let clear_version_env f =
  with_env
    [
      ("CABOL_MIDNIGHT_IR_MAJOR", "");
      ("CABOL_MIDNIGHT_IR_MINOR", "");
      ("CABOL_MIDNIGHT_ZKIR_VERSION", "");
      ("CABOL_MIDNIGHT_LEDGER_VERSION", "");
    ]
    f

let bulletin_board_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. PRIVACY-BULLETIN-BOARD.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.

WORKING-STORAGE SECTION.
01  DOMAIN-SEPARATOR      OCTET-VECTOR LENGTH 10
                           VALUE "bboard:pk:".

LEDGER-STORAGE SECTION.
01  BOARD-PUBLIC-STATE.
    05  BOARD-STATUS        PIC 9 VALUE 0.
        88  STATUS-VACANT   VALUE 0.
        88  STATUS-OCCUPIED VALUE 1.
    05  CURRENT-MESSAGE     PIC X(64) VALUE SPACES.
    05  AUTHOR-PUBLIC-KEY   OCTET-VECTOR LENGTH 32 VALUE LOW-VALUES.

WITNESS-STORAGE SECTION.
01  LOCAL-USER-SECRETS.
    05  SECRET-KEY          OCTET-VECTOR LENGTH 32.
    05  DERIVED-KEY         OCTET-VECTOR LENGTH 32.

LINKAGE SECTION.
01  POST-INPUTS.
    05  PASSING-MESSAGE     PIC X(64).

PROCEDURE DIVISION.

ENTRY-POINT POST-MESSAGE USING PASSING-MESSAGE.
    IF NOT STATUS-VACANT
        REJECT-TRANSACTION
            BECAUSE "BOARD IS OCCUPIED"
            CODE "BB-POST-001"
    END-IF.

    CALL "GET-LOCAL-WITNESS"
        RETURNING SECRET-KEY.

    MOVE FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SECRET-KEY)
        TO DERIVED-KEY.

    MOVE 1 TO BOARD-STATUS WITH DISCLOSURE.
    MOVE PASSING-MESSAGE TO CURRENT-MESSAGE WITH DISCLOSURE.
    MOVE DERIVED-KEY TO AUTHOR-PUBLIC-KEY WITH DISCLOSURE.

    EXIT-CIRCUIT.

ENTRY-POINT CLEAR-MESSAGE.
    IF NOT STATUS-OCCUPIED
        REJECT-TRANSACTION
            BECAUSE "BOARD IS VACANT"
            CODE "BB-CLEAR-001"
    END-IF.

    CALL "GET-LOCAL-WITNESS"
        RETURNING SECRET-KEY.

    MOVE FUNCTION PERSISTENT-HASH(DOMAIN-SEPARATOR, SECRET-KEY)
        TO DERIVED-KEY.

    IF DERIVED-KEY NOT EQUAL AUTHOR-PUBLIC-KEY
        REJECT-TRANSACTION
            BECAUSE "NOT THE AUTHOR"
            CODE "BB-AUTH-001"
    END-IF.

    MOVE 0 TO BOARD-STATUS WITH DISCLOSURE.
    MOVE SPACES TO CURRENT-MESSAGE WITH DISCLOSURE.
    MOVE LOW-VALUES TO AUTHOR-PUBLIC-KEY WITH DISCLOSURE.

    EXIT-CIRCUIT.

END CONTRACT PRIVACY-BULLETIN-BOARD.
|}

let lower_board () =
  let program = parse_source ~filename:"wp6_board.cabol" bulletin_board_source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal ~msg:"board lowers without diagnostics" [] ir.Cabol_midnight.Midnight_ir.diagnostics;
  ir

(* ------------------------------------------------------------------ *)
(* WP1: version authority                                              *)
(* ------------------------------------------------------------------ *)

let test_supported_sets _ =
  let module O = Cabol_midnight.Official_external_contract in
  assert_equal "2.1.0" O.default_zkir_version;
  assert_equal "8.0.3" O.default_ledger_version;
  List.iter
    (fun v ->
      assert_bool ("zkir supported: " ^ v) (O.is_supported_zkir_version v))
    [ "2.0"; "2.0.0"; "2.1"; "2.1.0"; "3.0"; "3.0.0"; "3.1"; "3.1.0" ];
  List.iter
    (fun v ->
      assert_bool ("ledger supported: " ^ v) (O.is_supported_ledger_version v))
    [ "8.0.3"; "8.1.0"; "8.1.2"; "8.1.3"; "9.1.0"; "9.1.0.0"; "9.1.0.1" ];
  assert_bool "stale 2.2.0 is not a supported zkir"
    (not (O.is_supported_zkir_version "2.2.0"));
  assert_bool "9.9.9 is not a supported ledger"
    (not (O.is_supported_ledger_version "9.9.9"));
  assert_equal [ "2.0"; "2.0.0"; "2.1"; "2.1.0"; "3.0"; "3.0.0"; "3.1"; "3.1.0" ]
    O.supported_zkir_versions;
  assert_equal
    [ "8.0.3"; "8.1.0"; "8.1.2"; "8.1.3"; "9.1.0"; "9.1.0.0"; "9.1.0.1" ]
    O.supported_ledger_versions

let test_eras _ =
  let module O = Cabol_midnight.Official_external_contract in
  let zkir era versions =
    List.iter
      (fun v -> assert_equal ~msg:("zkir era " ^ v) era (O.era_of_zkir_version v))
      versions
  in
  zkir (Some O.V2_ledger8) [ "2.0"; "2.0.0"; "2.1"; "2.1.0" ];
  zkir (Some O.V3_ledger9) [ "3.0"; "3.0.0"; "3.1"; "3.1.0" ];
  assert_equal None (O.era_of_zkir_version "2.2.0");
  assert_equal None (O.era_of_zkir_version "9.9.9");
  let ledger era versions =
    List.iter
      (fun v ->
        assert_equal ~msg:("ledger era " ^ v) era (O.era_of_ledger_version v))
      versions
  in
  ledger (Some O.V2_ledger8) [ "8.0.3"; "8.1.0"; "8.1.2"; "8.1.3" ];
  ledger (Some O.V3_ledger9) [ "9.1.0"; "9.1.0.0"; "9.1.0.1" ];
  assert_equal None (O.era_of_ledger_version "9.9.9");
  assert_equal "V2_ledger8" (O.string_of_era O.V2_ledger8);
  assert_equal "V3_ledger9" (O.string_of_era O.V3_ledger9)

let test_era_compatibility _ =
  let module O = Cabol_midnight.Official_external_contract in
  let ok zkir ledger =
    match O.check_compatible ~zkir_version:zkir ~ledger_version:ledger with
    | Ok _ -> ()
    | Error detail -> assert_failure (zkir ^ "+" ^ ledger ^ ": " ^ detail)
  in
  let bad zkir ledger =
    match O.check_compatible ~zkir_version:zkir ~ledger_version:ledger with
    | Ok _ -> assert_failure (zkir ^ "+" ^ ledger ^ " must be rejected")
    | Error _ -> ()
  in
  ok "2.1.0" "8.0.3";
  ok "2.1.0" "8.1.2";
  ok "2.1" "8.1.3";
  ok "3.0" "9.1.0";
  ok "3.0.0" "9.1.0.0";
  ok "3.1" "9.1.0.1";
  ok "3.1.0" "9.1.0";
  (* Cross-era mixes fail closed. *)
  bad "3.0.0" "8.0.3";
  bad "3.1.0" "8.1.2";
  bad "2.1.0" "9.1.0";
  bad "2.1.0" "9.1.0.1";
  (* Unknown versions fail closed with an actionable message. *)
  bad "2.2.0" "8.0.3";
  bad "2.1.0" "9.9.9";
  bad "9.9.9" "9.1.0.1";
  assert_bool "v2+v9 incompatible" (not (O.eras_compatible "2.1.0" "9.1.0.1"));
  assert_bool "v3+v8 incompatible" (not (O.eras_compatible "3.1.0" "8.0.3"))

let test_era_tags _ =
  let module O = Cabol_midnight.Official_external_contract in
  assert_equal
    [
      "contract-deploy[v4]";
      "contract-state[v6]";
      "contract-operation[v4]";
      "event[v9]";
      "ir-source[v2-generic]";
      "ir-instruction[v2]";
    ]
    O.v8_tags;
  assert_equal
    [
      "contract-deploy[v6]";
      "contract-state[v8]";
      "contract-operation[v6]";
      "event[v14]";
      "ir-source[v3-generic]";
      "ir-instruction[v3]";
      "VersionedVerifierKey V4";
    ]
    O.v9_tags;
  assert_equal O.v8_tags (O.tags_for_era O.V2_ledger8);
  assert_equal O.v9_tags (O.tags_for_era O.V3_ledger9);
  assert_equal "ir-source[v2-generic]" (O.ir_source_tag_for_era O.V2_ledger8);
  assert_equal "ir-source[v3-generic]" (O.ir_source_tag_for_era O.V3_ledger9);
  assert_equal "ir-instruction[v2]" (O.ir_instruction_tag_for_era O.V2_ledger8);
  assert_equal "ir-instruction[v3]" (O.ir_instruction_tag_for_era O.V3_ledger9)

let test_reconciled_observation _ =
  let module O = Cabol_midnight.Official_external_contract in
  (* The legacy v2 pre-release observation stays byte-identical to the
     node-2.0.0-alpha.1 record (zkir 2.2.0); the ledger-v9 / ZKIR v3 era
     lives in the dedicated v9_* descriptors. *)
  assert_equal "2.2.0" O.pre_release_zkir_crate_version;
  assert_equal "node-2.0.0-alpha.1" O.pre_release_observed_in;
  assert_equal "observed-not-selected" O.pre_release_selection_status;
  assert_equal "3.0.0" O.v9_selected_zkir_crate_version;
  assert_equal [ "3.0.0"; "3.1.0" ] O.v9_selected_zkir_crate_versions;
  assert_equal "@midnightntwrk/ledger-v9" O.v9_ledger_package;
  assert_equal "9.1.0.1" O.v9_ledger_package_version;
  assert_equal "onchain-runtime-v4" O.v9_runtime_family;
  assert_equal "4.0.1" O.v9_runtime_version;
  assert_equal "serde-json-ir-source-v3-generic" O.v9_ir_source_format;
  assert_equal "ir-source[v3-generic]" O.v9_ir_source_tag;
  assert_equal "ir-instruction[v3]" O.v9_ir_instruction_tag;
  assert_equal "0.36.0" O.v9_compact_version;
  (* Default selection is untouched. *)
  assert_equal "2.1.0" O.selected_zkir_crate_version;
  assert_equal "8.0.3" O.selected_ledger_package_version;
  assert_equal "serde-json-ir-source-v2-generic" O.selected_ir_source_format;
  assert_equal "ir-source-v2.1" O.selected_instruction_set_version

(* ------------------------------------------------------------------ *)
(* WP2: toolchain / CLI allowlist gating                               *)
(* ------------------------------------------------------------------ *)

let protocol_profile_json () =
  Yojson.Safe.from_file (project_file "test/midnight_product/fixtures/protocol-v1.json")
  |> Yojson.Safe.Util.member "profile"

let v9_profile_json () =
  Yojson.Safe.from_file
    (project_file "test/midnight_product/fixtures/profile-v9-zkir-v3.json")

let test_v8_profile_defaults _ =
  let module T = Cabol_midnight.Direct_toolchain in
  match T.profile_of_json (protocol_profile_json ()) with
  | Error e -> assert_failure ("v8 profile must parse: " ^ e.T.detail)
  | Ok profile ->
      assert_equal ~msg:"v8 ir_major" 2 profile.T.ir_major;
      assert_equal ~msg:"v8 ir_minor" 0 profile.T.ir_minor;
      assert_equal ~msg:"v8 zkir" "2.1.0" profile.T.zkir_version;
      assert_equal ~msg:"v8 ledger" "8.0.3" profile.T.ledger_version;
      assert_equal ~msg:"v8 runtime" "8.0.3" profile.T.runtime.T.proof_server

let test_v9_profile_fixture _ =
  let module T = Cabol_midnight.Direct_toolchain in
  match T.profile_of_json (v9_profile_json ()) with
  | Error e -> assert_failure ("v9 fixture must parse: " ^ e.T.detail)
  | Ok profile ->
      (* Upstream zkir-v3 only defines IrMinorVersion::V0 = 0, so the
         shipped v9 fixture pins irMinor 0 / serializer.minor 0. *)
      assert_equal ~msg:"v9 ir_major" 3 profile.T.ir_major;
      assert_equal ~msg:"v9 ir_minor" 0 profile.T.ir_minor;
      assert_equal ~msg:"v9 zkir" "3.1.0" profile.T.zkir_version;
      assert_equal ~msg:"v9 ledger" "9.1.0.1" profile.T.ledger_version;
      assert_equal ~msg:"v9 runtime" "9.0.0" profile.T.runtime.T.proof_server;
  (* A v9 profile still selecting minor 1 is rejected: the serializer
     only emits minor 0 on the v3 line. *)
  let minor1 =
    match v9_profile_json () with
    | `Assoc fields ->
        let ser =
          match List.assoc "serializer" fields with
          | `Assoc ser ->
              `Assoc (("minor", `Int 1) :: List.remove_assoc "minor" ser)
          | _ -> assert_failure "v9 serializer must be an object"
        in
        `Assoc (("irMinor", `Int 1) :: ("serializer", ser)
                :: List.filter
                     (fun (key, _) -> key <> "irMinor" && key <> "serializer")
                     fields)
    | _ -> assert_failure "v9 fixture must be an object"
  in
  (match T.profile_of_json minor1 with
  | Ok _ -> assert_failure "minor-1 v9 profile must be rejected"
  | Error e -> assert_equal ~msg:"minor-1 code" "profile-incompatible" e.T.code)

let test_pin_consistency _ =
  let module O = Cabol_midnight.Official_external_contract in
  let module T = Cabol_midnight.Direct_toolchain in
  (* In-tree version constants must not drift. *)
  assert_equal "2.1.0" O.selected_zkir_crate_version ~msg:"selected zkir";
  assert_equal "b3551952593f44e82308ca4802bfb849453ea199" T.serializer_revision;
  assert_equal O.supported_zkir_versions T.supported_zkir_versions;
  assert_equal O.supported_ledger_versions T.supported_ledger_versions;
  assert_equal "8.0.3" (T.ledger_version_of_runtime T.v8_runtime);
  assert_equal "9.1.0.1" (T.ledger_version_of_runtime T.v9_runtime);
  assert_equal 3 (T.ir_major_of_zkir_version "3.1.0");
  assert_equal 2 (T.ir_major_of_zkir_version "2.1.0");
  assert_equal "9.0.0" T.v9_runtime.T.proof_server;
  assert_equal "8.0.3" T.v8_runtime.T.proof_server

(* Read-only-sandbox safe: the running test binary itself is always an
   existing regular file, so Direct_toolchain.resolve's S_REG + 64-hex
   checks pass with zero temp-file writes. *)
let with_temp_tool f =
  let exec = Sys.executable_name in
  let path =
    if Filename.is_relative exec then Filename.concat (Sys.getcwd ()) exec
    else exec
  in
  match Cabol_midnight.Direct_toolchain.file_sha256 path with
  | Error e -> assert_failure ("sha256: " ^ e.Cabol_midnight.Direct_toolchain.detail)
  | Ok digest -> f path digest

let resolve_with ~cli profile =
  let module T = Cabol_midnight.Direct_toolchain in
  with_temp_tool (fun tool digest ->
      let installed = { T.zkir_path = tool; T.zkir_sha256 = digest } in
      T.resolve ~cli ~installed profile)

(* Era metadata coupling in the public package profile: v9 shape iff
   irMajor = 3, with era / eraTags / zkirVersion / ledgerVersion
   value-checked against the nested serializer/tool profile. *)
let test_package_era_coupling _ =
  let module T = Cabol_midnight.Direct_toolchain in
  let module P = Cabol_midnight.Direct_package_check in
  let resolve_ok json =
    match T.profile_of_json json with
    | Ok profile -> (
        match resolve_with ~cli:T.empty_overrides profile with
        | Ok resolved -> resolved
        | Error e -> assert_failure ("resolve: " ^ e.T.detail))
    | Error e -> assert_failure ("profile parse: " ^ e.T.detail)
  in
  let v9_public = P.public_profile (resolve_ok (v9_profile_json ())) in
  let v8_public = P.public_profile (resolve_ok (protocol_profile_json ())) in
  (* Positive cells: the producer's own shapes validate. *)
  (match P.validate_profile_result v9_public with
  | Ok profile -> assert_equal ~msg:"v9 public ir_major" 3 profile.T.ir_major
  | Error e -> assert_failure ("v9 public profile rejected: " ^ e.P.detail));
  (match P.validate_profile_result v8_public with
  | Ok profile -> assert_equal ~msg:"v8 public ir_major" 2 profile.T.ir_major
  | Error e -> assert_failure ("v8 public profile rejected: " ^ e.P.detail));
  let set_field key value json =
    match json with
    | `Assoc fields -> `Assoc ((key, value) :: List.remove_assoc key fields)
    | _ -> assert_failure "profile must be an object"
  in
  let expect_invalid label json =
    match P.validate_profile_result json with
    | Ok _ -> assert_failure (label ^ " must be rejected")
    | Error _ -> ()
  in
  expect_invalid "v9 shape with irMajor=2"
    (set_field "irMajor" (`Int 2) v9_public);
  expect_invalid "v9 shape with era=V2_ledger8"
    (set_field "era" (`String "V2_ledger8") v9_public);
  expect_invalid "v9 shape with bogus era"
    (set_field "era" (`String "bogus") v9_public);
  expect_invalid "v9 shape with empty eraTags"
    (set_field "eraTags" (`List []) v9_public);
  expect_invalid "v9 shape with v8 eraTags"
    (set_field "eraTags"
       (`List
          (List.map (fun t -> `String t)
             Cabol_midnight.Official_external_contract.v8_tags))
       v9_public);
  expect_invalid "v9 shape with zkirVersion=2.1.0"
    (set_field "zkirVersion" (`String "2.1.0") v9_public);
  expect_invalid "v9 shape with ledgerVersion=8.0.3"
    (set_field "ledgerVersion" (`String "8.0.3") v9_public)

let test_resolve_gating _ =
  let module T = Cabol_midnight.Direct_toolchain in
  let v8 =
    match T.profile_of_json (protocol_profile_json ()) with
    | Ok profile -> profile
    | Error e -> assert_failure ("v8 parse: " ^ e.T.detail)
  in
  let v9 =
    match T.profile_of_json (v9_profile_json ()) with
    | Ok profile -> profile
    | Error e -> assert_failure ("v9 parse: " ^ e.T.detail)
  in
  let bad_code ~cli profile code =
    match resolve_with ~cli profile with
    | Ok _ -> assert_failure ("expected " ^ code)
    | Error e -> assert_equal ~msg:"error code" code e.T.code
  in
  (* Defaults resolve. *)
  (match resolve_with ~cli:T.empty_overrides v8 with
  | Ok _ -> ()
  | Error e -> assert_failure ("v8 default resolve: " ^ e.T.detail));
  (* Unknown versions fail closed. *)
  bad_code
    ~cli:{ T.empty_overrides with T.zkir_version = Some "9.9.9" }
    v8 "profile-incompatible";
  bad_code
    ~cli:{ T.empty_overrides with T.ledger_version = Some "7.0.0" }
    v8 "profile-incompatible";
  bad_code
    ~cli:{ T.empty_overrides with T.zkir_version = Some "2.2.0" }
    v8 "profile-incompatible";
  (* Cross-era requests against a mismatched profile fail closed. *)
  bad_code
    ~cli:{ T.empty_overrides with T.zkir_version = Some "3.1.0" }
    v8 "profile-incompatible";
  bad_code
    ~cli:{ T.empty_overrides with T.ledger_version = Some "9.1.0.1" }
    v8 "profile-incompatible";
  bad_code
    ~cli:{ T.empty_overrides with T.zkir_version = Some "2.1.0" }
    v9 "profile-incompatible";
  bad_code
    ~cli:
      {
        T.empty_overrides with
        T.zkir_version = Some "2.1.0";
        T.ledger_version = Some "9.1.0.1";
      }
    v8 "profile-incompatible";
  (* Confirming overrides match the profile era. *)
  (match
     resolve_with
       ~cli:{ T.empty_overrides with T.zkir_version = Some "2.1.0" }
       v8
   with
  | Ok _ -> ()
  | Error e -> assert_failure ("confirming zkir: " ^ e.T.detail));
  (* v9 profile resolves once the tool probe is skipped: resolve itself
     does not probe --version, so the temp tool suffices. *)
  (match resolve_with ~cli:T.empty_overrides v9 with
  | Ok resolved ->
      assert_equal ~msg:"resolved v9 zkir" "3.1.0" resolved.T.profile.T.zkir_version
  | Error e -> assert_failure ("v9 default resolve: " ^ e.T.detail))

let test_product_cli_version_flags _ =
  let open Midnight_product_cli in
  (match
     parse [ "check"; "some.cabol"; "--zkir-version"; "3.1.0" ]
   with
  | Parsed (Check { common; _ }) ->
      assert_equal (Some "3.1.0") common.zkir_version
  | _ -> assert_failure "expected parsed check with --zkir-version");
  (match
     parse
       [
         "deploy";
         "bundle";
         "--ledger-version";
         "9.1.0.1";
         "--ir-major";
         "3";
       ]
   with
  | Parsed (Deploy { common; _ }) ->
      assert_equal (Some "9.1.0.1") common.ledger_version;
      assert_equal (Some 3) common.ir_major
  | _ -> assert_failure "expected parsed deploy with version flags");
  (match parse [ "check"; "some.cabol"; "--zkir-version"; "3.1.0"; "--zkir-version"; "3.0.0" ] with
  | Error _ -> ()
  | _ -> assert_failure "duplicate --zkir-version must be rejected");
  (match parse [ "check"; "some.cabol"; "--ir-major"; "4" ] with
  | Error _ -> ()
  | _ -> assert_failure "--ir-major 4 must be rejected")

(* ------------------------------------------------------------------ *)
(* WP3: field policy and v3 types                                       *)
(* ------------------------------------------------------------------ *)

let test_field_framing _ =
  let module F = Cabol_midnight.Field_policy in
  assert_equal 31 F.bytes_per_field_element;
  assert_equal 0 (F.field_elements_for_bytes 0);
  assert_equal 1 (F.field_elements_for_bytes 1);
  assert_equal 1 (F.field_elements_for_bytes 31);
  assert_equal 2 (F.field_elements_for_bytes 32);
  assert_equal 2 (F.field_elements_for_bytes 62);
  assert_equal 3 (F.field_elements_for_bytes 63);
  assert_bool "0 canonical" (F.decimal_string_is_canonical_scalar "0");
  assert_bool "42 canonical" (F.decimal_string_is_canonical_scalar "42");
  assert_bool "modulus-1 canonical"
    (F.decimal_string_is_canonical_scalar
       "52435875175126190479447740508185965837690552500527637822603658699938581184512");
  assert_bool "modulus not canonical"
    (not (F.decimal_string_is_canonical_scalar F.modulus));
  assert_bool "negative not canonical"
    (not (F.decimal_string_is_canonical_scalar "-1"));
  assert_bool "empty not canonical"
    (not (F.decimal_string_is_canonical_scalar ""));
  assert_bool "z 42 canonical"
    (F.is_canonical_scalar_z (Z.of_string "42"));
  assert_bool "z modulus rejected"
    (not (F.is_canonical_scalar_z (Z.of_string F.modulus)))

let test_v3_ir_types _ =
  let module M = Cabol_midnight.Midnight_ir in
  (* R1-C2: full upstream midnight-zkir 3.0.0/3.1.0 IrType vocabulary —
     all 15 constructors, single-sourced in Midnight_ir and consumed by
     Zkir_binary_emit. Tags: ZKIR 3.0 layout 0..12 (Bytes<32>=1, no
     payload), appended Bool=13, Byte=14, Bytes<n<>32>=15 + u32 width. *)
  assert_equal "Scalar<BLS12-381>" (M.zkir_v3_type_to_string M.V3Native);
  assert_equal "Bytes<32>" (M.zkir_v3_type_to_string (M.V3Bytes 32));
  assert_equal "Point<Jubjub>" (M.zkir_v3_type_to_string M.V3JubjubPoint);
  assert_equal "Scalar<Jubjub>" (M.zkir_v3_type_to_string M.V3JubjubScalar);
  assert_equal "Point<Secp256k1>"
    (M.zkir_v3_type_to_string M.V3Secp256k1Point);
  assert_equal "Base<Secp256k1>" (M.zkir_v3_type_to_string M.V3Secp256k1Base);
  assert_equal "Scalar<Secp256k1>"
    (M.zkir_v3_type_to_string M.V3Secp256k1Scalar);
  assert_equal "Point<Secp256r1>"
    (M.zkir_v3_type_to_string M.V3Secp256r1Point);
  assert_equal "Base<Secp256r1>" (M.zkir_v3_type_to_string M.V3Secp256r1Base);
  assert_equal "Scalar<Secp256r1>"
    (M.zkir_v3_type_to_string M.V3Secp256r1Scalar);
  assert_equal "Point<Curve25519>"
    (M.zkir_v3_type_to_string M.V3Curve25519Point);
  assert_equal "Base<Curve25519>"
    (M.zkir_v3_type_to_string M.V3Curve25519Base);
  assert_equal "Scalar<Curve25519>"
    (M.zkir_v3_type_to_string M.V3Curve25519Scalar);
  assert_equal "Bool" (M.zkir_v3_type_to_string M.V3Bool);
  assert_equal "Byte" (M.zkir_v3_type_to_string M.V3Byte);
  (* Discriminant bytes are the same table the binary serializer writes:
     one representative per tag 0..15 in declaration order (pinned
     byte-exactly against the binary envelope in the v3 binary tests).
     The tag-15 representative is Bytes<8>; every non-32 width takes
     tag 15 with its own u32 payload. *)
  List.iteri
    (fun expected (t, byte) ->
      assert_equal ~msg:"v3 discriminant declaration order" expected byte;
      assert_equal ~msg:"v3 wire byte round-trips through string"
        (Some byte)
        (M.zkir_v3_wire_byte_of_string (M.zkir_v3_type_to_string t)))
    M.zkir_v3_wire_discriminants;
  assert_equal ~msg:"Bool tag 13" (Some 13)
    (M.zkir_v3_wire_byte_of_string "Bool");
  assert_equal ~msg:"Byte tag 14" (Some 14)
    (M.zkir_v3_wire_byte_of_string "Byte");
  assert_equal ~msg:"Bytes<32> tag 1 (no payload)" (Some 1)
    (M.zkir_v3_wire_byte_of_string "Bytes<32>");
  assert_equal ~msg:"Bytes<8> tag 15 + width" (Some 15)
    (M.zkir_v3_wire_byte_of_string "Bytes<8>");
  assert_equal ~msg:"Bytes<64> tag 15 + width" (Some 15)
    (M.zkir_v3_wire_byte_of_string "Bytes<64>");
  assert_equal ~msg:"Secp256r1 tags 7-9" (Some 7)
    (M.zkir_v3_wire_byte_of_string "Point<Secp256r1>");
  assert_equal (Some 8) (M.zkir_v3_wire_byte_of_string "Base<Secp256r1>");
  assert_equal (Some 9) (M.zkir_v3_wire_byte_of_string "Scalar<Secp256r1>");
  assert_equal ~msg:"Curve25519 tags 10-12" (Some 10)
    (M.zkir_v3_wire_byte_of_string "Point<Curve25519>");
  assert_equal (Some 11) (M.zkir_v3_wire_byte_of_string "Base<Curve25519>");
  assert_equal (Some 12) (M.zkir_v3_wire_byte_of_string "Scalar<Curve25519>");
  assert_equal None (M.zkir_v3_wire_byte_of_string "Point<JubJub>");
  assert_equal None (M.zkir_v3_wire_byte_of_string "Bytes<0>");
  assert_equal (Some 8) (M.zkir_v3_bytes_width_of_string "Bytes<8>");
  assert_equal (Some 32) (M.zkir_v3_bytes_width_of_string "Bytes<32>");
  assert_equal None (M.zkir_v3_bytes_width_of_string "Bytes<0>");
  assert_equal None (M.zkir_v3_bytes_width_of_string "Bool");
  assert_equal 1 (M.zkir_v3_encoded_len M.V3Native);
  assert_equal 2 (M.zkir_v3_encoded_len (M.V3Bytes 32));
  assert_equal 1 (M.zkir_v3_encoded_len M.V3JubjubScalar);
  assert_equal 2 (M.zkir_v3_encoded_len M.V3JubjubPoint);
  (* Upstream encoded_len: Secp256k1/R1 point/base/scalar = 5/2/2
     (Weierstrass: x, y, is-identity), Curve25519 = 4/2/2 (Edwards
     (x, y) only), Bool/Byte = 1. *)
  assert_equal 2 (M.zkir_v3_encoded_len M.V3Secp256k1Base);
  assert_equal 5 (M.zkir_v3_encoded_len M.V3Secp256k1Point);
  assert_equal 2 (M.zkir_v3_encoded_len M.V3Secp256k1Scalar);
  assert_equal 5 (M.zkir_v3_encoded_len M.V3Secp256r1Point);
  assert_equal 2 (M.zkir_v3_encoded_len M.V3Secp256r1Base);
  assert_equal 2 (M.zkir_v3_encoded_len M.V3Secp256r1Scalar);
  assert_equal 4 (M.zkir_v3_encoded_len M.V3Curve25519Point);
  assert_equal 2 (M.zkir_v3_encoded_len M.V3Curve25519Base);
  assert_equal 2 (M.zkir_v3_encoded_len M.V3Curve25519Scalar);
  assert_equal 1 (M.zkir_v3_encoded_len M.V3Bool);
  assert_equal 1 (M.zkir_v3_encoded_len M.V3Byte);
  assert_equal 1 (M.zkir_v3_encoded_len (M.V3Bytes 8));
  assert_equal 3 (M.zkir_v3_encoded_len (M.V3Bytes 64));
  assert_equal (Some M.V3Native) (M.zkir_v3_type_of_compact_type "Field");
  (* CABOL lowering mapping (separate from the upstream vocabulary):
     a CABOL Boolean boundary lowers to the native scalar wire. The
     upstream Bool IrType itself exists and serializes (tag 13, see
     the binary envelope pin) — CABOL simply does not lower Boolean
     declarations to it. An authentic CABOL Boolean circuit rides
     Scalar<BLS12-381> below. *)
  assert_equal (Some M.V3Native) (M.zkir_v3_type_of_compact_type "Boolean");
  assert_equal (Some (M.V3Bytes 32)) (M.zkir_v3_type_of_compact_type "Bytes<32>");
  (* Any byte width is in the JSON candidate vocabulary and the
     binary vocabulary: Bytes<32> is tag 1 bare, every other width is
     tag 15 + u32 width (see zkir_v3_wire_byte_of_string). *)
  assert_equal (Some (M.V3Bytes 8)) (M.zkir_v3_type_of_compact_type "Bytes<8>");
  assert_equal (Some (M.V3Bytes 64)) (M.zkir_v3_type_of_compact_type "Bytes<64>");
  assert_equal None (M.zkir_v3_type_of_compact_type "Vector<Field>");
  assert_equal (`String "Bytes<32>") (M.zkir_v3_serde_json (M.V3Bytes 32));
  assert_equal (`String "Scalar<BLS12-381>")
    (M.zkir_v3_serde_json M.V3Native);
  (* ledger-v9 storage 3.0.0 MapKey shapes. *)
  let ok key =
    match M.validate_map_key_for_ledger_v9 key with
    | Ok () -> ()
    | Error detail -> assert_failure (key ^ ": " ^ detail)
  in
  let bad key =
    match M.validate_map_key_for_ledger_v9 key with
    | Ok () -> assert_failure (key ^ " must be rejected as a v9 map key")
    | Error _ -> ()
  in
  ok "Bytes<32>";
  ok "Uint<64>";
  ok "Field";
  ok "Boolean";
  bad "Vector<Field>";
  bad "Map<Bytes<32>, Field>";
  (* Authentic Boolean circuit: a CABOL PIC BOOLEAN working item
     lowers cleanly and its v3 wire type is the native scalar
     (Scalar<BLS12-381>), never the upstream Bool tag — the Bool
     vocabulary above serves authentic upstream Bool-typed circuits,
     while CABOL Boolean stays on the documented native-scalar
     lowering mapping. *)
  let boolean_source =
    {|IDENTIFICATION DIVISION.
CONTRACT-ID. BOOL-CIRCUIT.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 FLAG PIC BOOLEAN VALUE FALSE.
LINKAGE SECTION.
01 RUN-INPUTS.
   05 IN-FLAG PIC BOOLEAN.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING IN-FLAG.
    MOVE IN-FLAG TO FLAG.
    EXIT-CIRCUIT.

END CONTRACT BOOL-CIRCUIT.
|}
  in
  let ir =
    parse_source ~filename:"bool_circuit.cabol" boolean_source
    |> Cabol_midnight.Midnight_ir.lower_program
  in
  assert_equal ~msg:"CABOL Boolean circuit lowers without diagnostics" []
    (List.map
       (fun (d : Cabol_midnight.Midnight_ir.diagnostic) ->
         d.Cabol_midnight.Midnight_ir.code)
       ir.Cabol_midnight.Midnight_ir.diagnostics);
  let plan =
    Yojson.Safe.to_string
      (Cabol_midnight.Direct_zkir_emit.official_text_json ~ir_major:3 ir)
  in
  let contains_sub haystack needle =
    let lh = String.length haystack and ln = String.length needle in
    let rec go i =
      if i + ln > lh then false
      else if String.sub haystack i ln = needle then true
      else go (i + 1)
    in
    go 0
  in
  assert_bool "CABOL Boolean wire rides Scalar<BLS12-381>"
    (contains_sub plan "Scalar<BLS12-381>");
  assert_bool "CABOL Boolean lowering never emits upstream Bool v3type"
    (not (contains_sub plan {|"v3type": "Bool"|}))

let refusal_contract_source verb =
  Printf.sprintf
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. REFUSAL-PROBE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 COUNTER PIC 9 VALUE 0.
01 LIMIT-VALUE PIC 9 VALUE 3.

LEDGER-STORAGE SECTION.
01 PROBE-CELL.
   05 PROBE-FLAG PIC 9 VALUE 0.

PROCEDURE DIVISION.
ENTRY-POINT RUN.
    %s
    EXIT-CIRCUIT.

END CONTRACT REFUSAL-PROBE.
|}
    verb

let assert_refusal name verb code =
  let program = parse_source ~filename:"wp6_refusal.cabol" (refusal_contract_source verb) in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  let codes =
    List.map
      (fun (d : Cabol_midnight.Midnight_ir.diagnostic) -> d.Cabol_midnight.Midnight_ir.code)
      ir.Cabol_midnight.Midnight_ir.diagnostics
  in
  assert_bool
    (name ^ ": expected " ^ code ^ " in [" ^ String.concat ", " codes ^ "]")
    (List.mem code codes)

(* Upstream zkir-v3 instruction set (zkir-v3/src/ir.rs Instruction, serde
   snake_case with an "op" tag): immediates load via copy, impacts bind
   public inputs under a guard, and the terminator carries vals. There is
   no load_constant/load_imm on this line. *)
let v3_instruction_opcodes =
  [
    "copy"; "constrain_bits"; "constrain_eq"; "constrain_to_boolean";
    "cond_select"; "assert"; "test_eq"; "add"; "mul"; "neg"; "inv"; "not";
    "less_than"; "public_input"; "private_input"; "impact"; "transient_hash";
    "persistent_hash"; "keccak256"; "hash_to_curve"; "ec_mul";
    "ec_mul_generator"; "into_coordinates"; "from_coordinates";
    "div_mod_power_of_two"; "reconstitute_field"; "jubjub_scalar_from_native";
    "encode"; "into_bytes32"; "from_bytes32"; "bytes32_into_low_high";
    "bytes32_from_low_high"; "output";
  ]

(* Value-producing v3 ops name exactly one destination slot (transcript
   inputs witness one free value each). *)
let v3_single_output_opcodes =
  [
    "copy"; "cond_select"; "test_eq"; "not"; "add"; "mul"; "neg"; "inv";
    "less_than"; "transient_hash"; "hash_to_curve"; "ec_mul";
    "ec_mul_generator"; "reconstitute_field"; "jubjub_scalar_from_native";
    "into_bytes32"; "from_bytes32"; "bytes32_from_low_high";
    "from_coordinates"; "public_input"; "private_input";
  ]

(* Value-producing v3 ops naming two or more destination slots. *)
let v3_multi_output_opcodes =
  [
    "persistent_hash"; "keccak256"; "div_mod_power_of_two"; "encode";
    "into_coordinates"; "bytes32_into_low_high";
  ]

let is_hex_digit = function
  | '0' .. '9' | 'a' .. 'f' -> true
  | _ -> false

let is_canonical_v3_imm = function
  | `String s -> (
      let s =
        if String.length s > 0 && s.[0] = '-' then
          String.sub s 1 (String.length s - 1)
        else s
      in
      String.length s >= 3
      && String.sub s 0 2 = "0x"
      &&
      let hex = String.sub s 2 (String.length s - 2) in
      String.length hex > 0
      && String.length hex mod 2 = 0
      && String.for_all is_hex_digit hex)
  | _ -> false

let is_v3_var = function
  | `String s ->
      String.length s >= 3
      && String.sub s 0 2 = "%v"
      &&
      (try
         ignore (int_of_string (String.sub s 2 (String.length s - 2)));
         true
       with Failure _ -> false)
  | _ -> false

let ready_v3_candidate_row rows =
  match
    List.find_opt
      (fun row ->
        match json_field "officialIrSourceJsonCandidateReady" row with
        | `Bool ready -> ready
        | _ -> false)
      rows
  with
  | Some row -> row
  | None -> assert_failure "no ready v3 candidate circuit"

let circuits_of_text json =
  json |> json_field "circuits" |> json_list

let assert_invalid_arg ~msg f =
  match (try f (); None with Invalid_argument detail -> Some detail) with
  | Some _ -> ()
  | None -> assert_failure (msg ^ ": expected Invalid_argument")

let test_ir_major_env _ =
  let module E = Cabol_midnight.Direct_zkir_emit in
  let module O = Cabol_midnight.Official_external_contract in
  clear_version_env (fun () ->
      assert_equal ~msg:"default major" 2 (E.ir_major_version_from_env ()));
  with_env [ ("CABOL_MIDNIGHT_IR_MAJOR", "3") ] (fun () ->
      assert_equal ~msg:"ir_major=3" 3 (E.ir_major_version_from_env ()));
  with_env [ ("CABOL_MIDNIGHT_ZKIR_VERSION", "3.1.0") ] (fun () ->
      assert_equal ~msg:"zkir 3.1 selects 3" 3 (E.ir_major_version_from_env ()));
  (* The single authority fails closed on ZKIR/IR_MAJOR conflicts instead
     of silently letting one side win. *)
  with_env
    [
      ("CABOL_MIDNIGHT_IR_MAJOR", "3");
      ("CABOL_MIDNIGHT_ZKIR_VERSION", "2.1.0");
    ]
    (fun () ->
      assert_invalid_arg ~msg:"zkir 2.1 + major 3 fails closed" (fun () ->
          ignore (E.ir_major_version_from_env ())));
  with_env
    [
      ("CABOL_MIDNIGHT_IR_MAJOR", "3");
      ("CABOL_MIDNIGHT_ZKIR_VERSION", "3.0.0");
    ]
    (fun () ->
      assert_equal ~msg:"agreeing zkir 3.0 + major 3" 3
        (E.ir_major_version_from_env ()));
  with_env
    [
      ("CABOL_MIDNIGHT_IR_MAJOR", "3");
      ("CABOL_MIDNIGHT_LEDGER_VERSION", "8.0.3");
    ]
    (fun () ->
      assert_invalid_arg ~msg:"ledger 8.0.3 + major 3 fails closed"
        (fun () -> ignore (E.ir_major_version_from_env ())));
  with_env
    [
      ("CABOL_MIDNIGHT_ZKIR_VERSION", "2.1.0");
      ("CABOL_MIDNIGHT_LEDGER_VERSION", "9.1.0.1");
    ]
    (fun () ->
      assert_invalid_arg ~msg:"zkir 2.1 + ledger 9 cross-era fails closed"
        (fun () -> ignore (E.ir_major_version_from_env ())));
  with_env [ ("CABOL_MIDNIGHT_IR_MAJOR", "4") ] (fun () ->
      assert_invalid_arg ~msg:"ir_major=4 fails closed" (fun () ->
          ignore (E.ir_major_version_from_env ())));
  with_env [ ("CABOL_MIDNIGHT_ZKIR_VERSION", "9.9.9") ] (fun () ->
      assert_invalid_arg ~msg:"unknown zkir fails closed" (fun () ->
          ignore (E.ir_major_version_from_env ())));
  (* Normalization: short and long spellings resolve to one release. *)
  assert_equal "2.0.0" (O.canonical_zkir_version "2.0");
  assert_equal "2.1.0" (O.canonical_zkir_version "2.1");
  assert_equal "3.1.0" (O.canonical_zkir_version "3.1");
  assert_equal "3.0.0" (O.canonical_zkir_version "3.0.0");
  assert_equal "9.1.0.1" (O.canonical_ledger_version "9.1.0");
  assert_equal "9.1.0.1" (O.canonical_ledger_version "9.1.0.1");
  assert_equal "8.0.3" (O.canonical_ledger_version "8.0.3");
  assert_equal "2.1" (E.ir_source_version_string 2 1);
  assert_equal "3.0" (E.ir_source_version_string 3 0);
  assert_equal "3.1" (E.ir_source_version_string 3 1)

let test_v3_formatting _ =
  let module E = Cabol_midnight.Direct_zkir_emit in
  (* Indices below num_inputs name circuit inputs; temporaries count from
     the end of the input block. *)
  assert_equal "%in0" (E.v3_var ~num_inputs:3 0);
  assert_equal "%in2" (E.v3_var ~num_inputs:3 2);
  assert_equal "%v0" (E.v3_var ~num_inputs:3 3);
  assert_equal "%v12" (E.v3_var ~num_inputs:3 15);
  assert_equal "0x01" (E.v3_canonical_imm "01");
  assert_equal "0x01" (E.v3_canonical_imm "0100");
  assert_equal "0x00" (E.v3_canonical_imm "00");
  assert_equal "-0x01" (E.v3_canonical_imm "-01");
  assert_equal "0xab" (E.v3_canonical_imm "AB")

(* Every %-operand read by a v3 instruction, in textual order: upstream
   operand keys ("val" for copy/constrain, the value keys, guards) plus the
   elementwise "inputs" and output "vals" lists. Destination "output" /
   "outputs" names are definitions, not reads. *)
let v3_operands instructions =
  let refs = ref [] in
  let push = function
    | `String s when String.length s > 1 && s.[0] = '%' -> refs := s :: !refs
    | _ -> ()
  in
  List.iter
    (fun instruction ->
      let fields = json_assoc instruction in
      List.iter
        (fun key ->
          match List.assoc_opt key fields with
          | Some (`String _ as v) -> push v
          | Some (`List items) -> List.iter push items
          | _ -> ())
        [ "val"; "a"; "b"; "bit"; "cond"; "a_x"; "a_y"; "b_x"; "b_y"; "scalar";
          "divisor"; "modulus"; "guard"; "input"; "bytes"; "native"; "point";
          "inputs"; "vals" ])
    instructions;
  List.rev !refs

let is_v3_operand = function
  | `String s -> (
      let is_in =
        String.length s > 3
        && String.sub s 0 3 = "%in"
        &&
        (try
           ignore (int_of_string (String.sub s 3 (String.length s - 3)));
           true
         with Failure _ -> false)
      in
      is_in || is_v3_var (`String s))
  | _ -> false

let test_v3_envelope _ =
  let module E = Cabol_midnight.Direct_zkir_emit in
  let ir = lower_board () in
  let text3 = E.official_text_json ~ir_major:3 ir in
  let rows = circuits_of_text text3 in
  assert_bool "board has circuits" (rows <> []);
  let row = ready_v3_candidate_row rows in
  let candidate =
    match json_field "officialIrSourceJsonCandidate" row with
    | `Null -> assert_failure "ready v3 candidate must carry JSON"
    | json -> json
  in
  (match json_field "version" candidate with
  | `Assoc version ->
      assert_equal (`Int 3)
        (List.assoc "major" version)
        ~msg:"v3 major";
      let minor = List.assoc "minor" version in
      assert_equal ~msg:"v3 minor" (`Int 0) minor
  | _ -> assert_failure "v3 version envelope");
  assert_equal (`Bool true) (json_field "do_communications_commitment" candidate);
  (match List.assoc_opt "num_inputs" (json_assoc candidate) with
  | Some _ -> assert_failure "v3 must not carry positional num_inputs"
  | None -> ());
  (* Typed inputs: exactly {"name", "type"} per slot (upstream
     TypedIdentifier), named %inK. Decomposed multi-field wires surface as
     one native scalar per slot. *)
  let inputs = json_field "inputs" candidate |> json_list in
  assert_bool "v3 inputs nonempty" (inputs <> []);
  List.iteri
    (fun index input ->
      let fields = json_assoc input in
      let names = List.sort compare (List.map fst fields) in
      assert_equal ~msg:("v3 input keys: %in" ^ string_of_int index)
        [ "name"; "type" ] names;
      let name = json_field "name" input |> json_string in
      assert_equal (Printf.sprintf "%%in%d" index) name;
      let typ = json_field "type" input |> json_string in
      assert_bool ("v3 input type nonempty: " ^ name) (typ <> ""))
    inputs;
  (* The ABI-to-v3 wire framing survives in the candidate map sidecar. *)
  let map = json_field "officialIrSourceJsonCandidateMap" row in
  (match map with
  | `Null -> assert_failure "ready v3 candidate must carry a map"
  | json -> (
      match List.assoc_opt "inputWireTypes" (json_assoc json) with
      | Some (`List (_ :: _)) -> ()
      | _ -> assert_failure "v3 map carries nonempty inputWireTypes"));
  (* Outputs mirror the emitted output instructions exactly: the board
     entry points return nothing, so outputs is the empty list. *)
  let text2 = E.official_text_json ~ir_major:2 ir in
  let row2 = ready_v3_candidate_row (circuits_of_text text2) in
  let candidate2 =
    match json_field "officialIrSourceJsonCandidate" row2 with
    | `Null -> assert_failure "ready v2 candidate must carry JSON"
    | json -> json
  in
  let instructions2 = json_field "instructions" candidate2 |> json_list in
  let outputs2 =
    List.filter
      (fun i -> json_field "op" i |> json_string = "output")
      instructions2
  in
  let outputs = json_field "outputs" candidate |> json_list in
  assert_equal ~msg:"v3 outputs match emitted output instructions"
    (List.length outputs2) (List.length outputs);
  List.iter
    (fun output ->
      assert_bool "v3 output type nonempty" (json_string output <> ""))
    outputs;
  (* Instructions: upstream zkir-v3 schema. Supported opcodes, canonical
     immediates wherever an immediate operand appears, no raw numeric
     references in any operand position, and per-op field shapes:
     value producers name their destination slot(s), constrain/copy read
     "val" (never "var"), and impact carries only guard + inputs. *)
  let is_imm_operand = function
    | `String s ->
        (String.length s >= 2 && String.sub s 0 2 = "0x")
        || (String.length s >= 3 && String.sub s 0 3 = "-0x")
    | _ -> false
  in
  let rec check_canonical = function
    | `String _ as v ->
        if is_imm_operand v then
          assert_bool
            ("v3 immediate canonical hex: " ^ Yojson.Safe.to_string v)
            (is_canonical_v3_imm v)
    | `List items -> List.iter check_canonical items
    | _ -> ()
  in
  let instructions = json_field "instructions" candidate |> json_list in
  assert_bool "v3 instructions nonempty" (instructions <> []);
  List.iter
    (fun instruction ->
      let fields = json_assoc instruction in
      let op = json_field "op" instruction |> json_string in
      assert_bool
        ("v3 opcode supported: " ^ op)
        (List.mem op v3_instruction_opcodes);
      List.iter check_canonical (List.map snd fields);
      List.iter
        (fun key ->
          match List.assoc_opt key fields with
          | Some (`Int _) ->
              assert_failure ("v3 " ^ op ^ "." ^ key ^ " must be %-prefixed")
          | _ -> ())
        [ "val"; "a"; "b"; "bit"; "cond"; "guard" ];
      assert_bool
        ("v3 " ^ op ^ " never carries var")
        (List.assoc_opt "var" fields = None);
      assert_bool
        ("v3 " ^ op ^ " never carries load_imm/load_constant")
        (op <> "load_imm" && op <> "load_constant");
      if List.mem op v3_single_output_opcodes then (
        match List.assoc_opt "output" fields with
        | Some (`String _) -> ()
        | _ -> assert_failure ("v3 " ^ op ^ " names its output slot"));
      if List.mem op v3_multi_output_opcodes then (
        match List.assoc_opt "outputs" fields with
        | Some (`List (_ :: _)) -> ()
        | _ -> assert_failure ("v3 " ^ op ^ " names its output slots"));
      if op = "constrain_bits" || op = "constrain_to_boolean" || op = "copy"
      then (
        match List.assoc_opt "val" fields with
        | Some _ -> ()
        | None -> assert_failure ("v3 " ^ op ^ " reads val"));
      if op = "impact" then
        assert_equal ~msg:"v3 impact keys"
          [ "guard"; "inputs"; "op" ]
          (List.sort compare (List.map fst fields));
      if op = "output" then (
        match List.assoc_opt "vals" fields with
        | Some (`List [ _ ]) -> ()
        | _ -> assert_failure "v3 output carries a single val"))
    instructions;
  let ops =
    List.map
      (fun instruction -> json_field "op" instruction |> json_string)
      instructions
  in
  assert_bool "no declare_pub_input in v3" (not (List.mem "declare_pub_input" ops));
  assert_bool "no pi_skip in v3" (not (List.mem "pi_skip" ops));
  (* Fused impact appears exactly when the v2 path declares transcript inputs. *)
  let ops2 =
    List.map
      (fun instruction -> json_field "op" instruction |> json_string)
      instructions2
  in
  if List.mem "declare_pub_input" ops2 || List.mem "pi_skip" ops2 then
    assert_bool "v3 fuses impact" (List.mem "impact" ops)
  else assert_bool "v3 has no stray impact" (not (List.mem "impact" ops));
  let text3 =
    match json_field "officialIrSourceJsonCandidateText" row with
    | `String text -> text
    | _ -> assert_failure "ready v3 candidate must carry text"
  in
  if List.mem "impact" ops then
    assert_contains "v3 text fuses impact" "impact" text3
  else assert_not_contains "v3 text has no impact" "impact" text3

(* post_message lowers one Bytes<64> ABI argument into three native-scalar
   field slots (%in0..%in2, constrained via constrain_bits 16/248/248).
   Upstream TypedIdentifier is exactly {"name", "type"}, so the v3 envelope
   declares one native scalar per slot: three inputs, each
   {"name": "%inK", "type": "Scalar<BLS12-381>"} with no extra keys, and the
   summed encoded_len across inputs equals numInputs (3). The Bytes<64>
   framing (3 slots) is preserved in the candidate map's inputWireTypes. *)
let test_v3_post_message_inputs _ =
  let module E = Cabol_midnight.Direct_zkir_emit in
  let ir = lower_board () in
  let text3 = E.official_text_json ~ir_major:3 ir in
  let rows = circuits_of_text text3 in
  let row =
    match
      List.find_opt
        (fun row ->
          match json_field "compactName" row with
          | `String name -> name = "post_message"
          | _ -> false)
        rows
    with
    | Some row -> row
    | None -> assert_failure "board has a post_message circuit"
  in
  let candidate =
    match json_field "officialIrSourceJsonCandidate" row with
    | `Null -> assert_failure "post_message carries a v3 candidate"
    | json -> json
  in
  let inputs = json_field "inputs" candidate |> json_list in
  assert_equal ~msg:"post_message declares three input slots" 3
    (List.length inputs);
  List.iteri
    (fun index input ->
      let fields = json_assoc input in
      let names = List.sort compare (List.map fst fields) in
      assert_equal ~msg:"post_message input keys" [ "name"; "type" ] names;
      assert_equal
        (Printf.sprintf "%%in%d" index)
        (json_field "name" input |> json_string);
      assert_equal ~msg:"post_message slot is a native scalar"
        "Scalar<BLS12-381>"
        (json_field "type" input |> json_string))
    inputs;
  (* Every slot contributes exactly one encoded field: 3 slots, numInputs 3. *)
  let num_inputs = List.length inputs in
  assert_equal ~msg:"post_message slot count is numInputs" 3 num_inputs;
  assert_equal ~msg:"post_message returns nothing" []
    (json_field "outputs" candidate |> json_list);
  let map = json_field "officialIrSourceJsonCandidateMap" row in
  (match map with
  | `Null -> assert_failure "post_message carries a candidate map"
  | json -> (
      match List.assoc_opt "inputWireTypes" (json_assoc json) with
      | Some (`List [ `Assoc wire ]) -> (
          assert_equal (`String "Bytes<64>")
            (List.assoc "compactType" wire);
          assert_equal (`Int 3) (List.assoc "slots" wire))
      | _ -> assert_failure "post_message map pins one Bytes<64> input wire"))

(* §5.1: SSA well-formedness on a compiled CABOL contract under ir_major=3.
   Building the v3 text runs validate_v3_ssa_ir over the exact
   emission-time destination slots and fails closed on any violation, so a
   successful build already proves defined-before-use and
   single-assignment on real data. The structural checks below pin the
   observable naming contract: inputs as %inK, temporaries as %vJ within
   the allocated slot range, and %in0 genuinely referenced. *)
let test_v3_ssa_on_board _ =
  let module E = Cabol_midnight.Direct_zkir_emit in
  let ir = lower_board () in
  let text3 = E.official_text_json ~ir_major:3 ir in
  let row = ready_v3_candidate_row (circuits_of_text text3) in
  let candidate =
    match json_field "officialIrSourceJsonCandidate" row with
    | `Null -> assert_failure "ready v3 candidate must carry JSON"
    | json -> json
  in
  let inputs = json_field "inputs" candidate |> json_list in
  let num_inputs = List.length inputs in
  let map =
    match json_field "officialIrSourceJsonCandidateMap" row with
    | `Null -> assert_failure "ready v3 candidate must carry a map"
    | json -> json
  in
  let memory_slots = json_field "memorySlotCount" map |> json_int in
  assert_bool "slots cover inputs" (memory_slots >= num_inputs);
  let num_temps = memory_slots - num_inputs in
  let instructions = json_field "instructions" candidate |> json_list in
  let operands = v3_operands instructions in
  assert_bool "v3 has operands" (operands <> []);
  assert_bool "%in0 is referenced by instructions" (List.mem "%in0" operands);
  List.iter
    (fun name ->
      assert_bool ("v3 operand well-formed: " ^ name) (is_v3_operand (`String name));
      if String.length name > 3 && String.sub name 0 3 = "%in" then (
        let k =
          int_of_string (String.sub name 3 (String.length name - 3))
        in
        assert_bool ("input index in range: " ^ name) (k < num_inputs))
      else (
        let j =
          int_of_string (String.sub name 2 (String.length name - 2))
        in
        assert_bool ("temp index in allocated range: " ^ name) (j < num_temps)))
    operands

(* The validator is load-bearing, not vacuous: unbound operands, double
   definitions, dest/stream length mismatches, and JSON output/outputs
   fields disagreeing with the destination log all fail closed, while a
   well-formed stream passes. Vectors use the upstream schema (copy for
   immediates, output naming the destination slot). *)
let test_v3_ssa_validator_unit _ =
  let module E = Cabol_midnight.Direct_zkir_emit in
  let copy_imm_in0 =
    `Assoc
      [
        ("op", `String "copy");
        ("val", `String "0x01");
        ("output", `String "%v0");
      ]
  in
  let add_in1_v0_v1 =
    `Assoc
      [
        ("op", `String "add");
        ("a", `String "%in1");
        ("b", `String "%v0");
        ("output", `String "%v1");
      ]
  in
  (* Well-formed: %in0/%in1 bound by inputs, %v0/%v1 defined once in order,
     output fields matching the destination log. *)
  E.validate_v3_ssa_ir ~num_inputs:2 ~dests:[ [ 2 ]; [ 3 ] ]
    [ copy_imm_in0; add_in1_v0_v1 ];
  (* Unbound operand fails closed. *)
  (try
     E.validate_v3_ssa_ir ~num_inputs:2 ~dests:[ [ 2 ] ]
       [
         `Assoc
           [
             ("op", `String "add");
             ("a", `String "%in1");
             ("b", `String "%v9");
             ("output", `String "%v0");
           ];
       ];
     assert_failure "unbound operand must fail closed"
   with Invalid_argument _ -> ());
  (* Double definition fails closed. *)
  (try
     E.validate_v3_ssa_ir ~num_inputs:1 ~dests:[ [ 1 ]; [ 1 ] ]
       [ copy_imm_in0; copy_imm_in0 ];
     assert_failure "double definition must fail closed"
   with Invalid_argument _ -> ());
  (* Dest log / stream length mismatch fails closed. *)
  (try
     E.validate_v3_ssa_ir ~num_inputs:1 ~dests:[ [ 1 ] ]
       [ copy_imm_in0; copy_imm_in0 ];
     assert_failure "dest length mismatch must fail closed"
   with Invalid_argument _ -> ());
  (* A JSON output disagreeing with the destination log fails closed. *)
  (try
     E.validate_v3_ssa_ir ~num_inputs:2 ~dests:[ [ 2 ] ]
       [
         `Assoc
           [
             ("op", `String "add");
             ("a", `String "%in1");
             ("b", `String "%in0");
             ("output", `String "%v9");
           ];
       ];
     assert_failure "output/dest mismatch must fail closed"
   with Invalid_argument _ -> ());
  (* A JSON outputs list disagreeing with the destination log fails closed. *)
  (try
     E.validate_v3_ssa_ir ~num_inputs:2 ~dests:[ [ 2; 3 ] ]
       [
         `Assoc
           [
             ("op", `String "persistent_hash");
             ("inputs", `List [ `String "%in0" ]);
             ("outputs", `List [ `String "%v0" ]);
           ];
       ];
     assert_failure "outputs/dest mismatch must fail closed"
   with Invalid_argument _ -> ())

(* §5.2: in-place impact fusion (upstream Impact { guard, inputs }).
   A declare binds to its own skip: pending declares accumulate until the
   next skip assigns them a guard; a guard change closes the run and opens
   a new one; any other instruction flushes at its position. A declare
   after a skip never joins the previous guard's run. *)
let test_v3_fusion_unit _ =
  let module E = Cabol_midnight.Direct_zkir_emit in
  let declare name =
    `Assoc [ ("op", `String "declare_pub_input"); ("var", `String name) ]
  in
  let skip guard count =
    `Assoc
      [
        ("op", `String "pi_skip");
        ("guard", `String guard);
        ("count", `Int count);
      ]
  in
  let copy imm output =
    `Assoc
      [
        ("op", `String "copy");
        ("val", `String imm);
        ("output", `String output);
      ]
  in
  let assert_impact json ~guard ~inputs =
    match json with
    | `Assoc fields ->
        let names = List.sort compare (List.map fst fields) in
        assert_equal ~msg:"impact keys" [ "guard"; "inputs"; "op" ] names;
        assert_equal (`String "impact") (List.assoc "op" fields);
        assert_equal (`String guard) (List.assoc "guard" fields);
        assert_equal
          (`List (List.map (fun name -> `String name) inputs))
          (List.assoc "inputs" fields)
    | _ -> assert_failure "expected an impact instruction"
  in
  let fused =
    E.v3_fuse_impact
      [
        copy "0x01" "%v0";
        declare "%v1";
        skip "%v0" 1;
        declare "%v2";
        skip "%v0" 2;
        copy "0x02" "%v3";
        declare "%v4";
        skip "%v5" 1;
      ]
  in
  let ops =
    List.map (fun i -> json_field "op" i |> json_string) fused
  in
  assert_equal [ "copy"; "impact"; "copy"; "impact" ] ops;
  assert_impact (List.nth fused 1) ~guard:"%v0" ~inputs:[ "%v1"; "%v2" ];
  assert_impact (List.nth fused 3) ~guard:"%v5" ~inputs:[ "%v4" ];
  (* A guard change mid-run splits the impact in place. *)
  let split =
    E.v3_fuse_impact [ declare "%v1"; skip "%v0" 1; skip "%v5" 2 ]
  in
  assert_equal 2 (List.length split);
  assert_impact (List.nth split 0) ~guard:"%v0" ~inputs:[ "%v1" ];
  assert_impact (List.nth split 1) ~guard:"%v5" ~inputs:[];
  (* A declare after a skip binds to its own skip: different guards fuse
     to two separate impacts; one shared guard fuses to a single impact. *)
  let different_guards =
    E.v3_fuse_impact
      [ declare "%v1"; skip "%v0" 1; declare "%v2"; skip "%v5" 1 ]
  in
  assert_equal 2 (List.length different_guards);
  assert_impact (List.nth different_guards 0) ~guard:"%v0" ~inputs:[ "%v1" ];
  assert_impact (List.nth different_guards 1) ~guard:"%v5" ~inputs:[ "%v2" ];
  let same_guard =
    E.v3_fuse_impact
      [ declare "%v1"; skip "%v0" 1; declare "%v2"; skip "%v0" 1 ]
  in
  assert_equal 1 (List.length same_guard);
  assert_impact (List.nth same_guard 0) ~guard:"%v0"
    ~inputs:[ "%v1"; "%v2" ];
  (* Orphan declares (no skip) fuse under a constant-true guard. *)
  let orphaned = E.v3_fuse_impact [ declare "%v1"; copy "0x01" "%v0" ] in
  assert_equal 2 (List.length orphaned);
  assert_impact (List.nth orphaned 0) ~guard:"0x01" ~inputs:[ "%v1" ]

(* In-place fusion on the real contract: dropping annotations must not move
   any value instruction. The v3 non-impact opcode sequence equals the v2
   opcode sequence with declare_pub_input/pi_skip removed (copy maps back
   to load_imm), and one impact is emitted per v2 annotation run. *)
let test_v3_fusion_order_on_board _ =
  let module E = Cabol_midnight.Direct_zkir_emit in
  let ir = lower_board () in
  let text2 = E.official_text_json ~ir_major:2 ir in
  let row2 = ready_v3_candidate_row (circuits_of_text text2) in
  let candidate2 =
    match json_field "officialIrSourceJsonCandidate" row2 with
    | `Null -> assert_failure "ready v2 candidate must carry JSON"
    | json -> json
  in
  let text3 = E.official_text_json ~ir_major:3 ir in
  let row3 = ready_v3_candidate_row (circuits_of_text text3) in
  let candidate3 =
    match json_field "officialIrSourceJsonCandidate" row3 with
    | `Null -> assert_failure "ready v3 candidate must carry JSON"
    | json -> json
  in
  let norm2 = function "load_imm" -> "copy" | op -> op in
  let ops2 =
    List.filter_map
      (fun i ->
        let op = json_field "op" i |> json_string in
        if op = "declare_pub_input" || op = "pi_skip" then None
        else Some (norm2 op))
      (json_field "instructions" candidate2 |> json_list)
  in
  let runs2 =
    let runs = ref 0 and open_run = ref false in
    List.iter
      (fun i ->
        let op = json_field "op" i |> json_string in
        if op = "declare_pub_input" || op = "pi_skip" then (
          if not !open_run then (
            incr runs;
            open_run := true))
        else open_run := false)
      (json_field "instructions" candidate2 |> json_list);
    !runs
  in
  let ops3 =
    List.filter_map
      (fun i ->
        let op = json_field "op" i |> json_string in
        if op = "impact" then None else Some op)
      (json_field "instructions" candidate3 |> json_list)
  in
  let impacts3 =
    List.filter
      (fun i -> json_field "op" i |> json_string = "impact")
      (json_field "instructions" candidate3 |> json_list)
  in
  assert_equal ~msg:"fusion preserves value-instruction order" ops2 ops3;
  assert_equal ~msg:"one impact per v2 annotation run" runs2
    (List.length impacts3)

(* The single version authority resolves CLI/env/defaults with CLI winning
   over env and env over the deployed defaults; short and long spellings
   agree; every conflict and unknown version fails closed. *)
let test_unified_selection _ =
  let module O = Cabol_midnight.Official_external_contract in
  let ok ?zkir_version ?ledger_version ?ir_major () =
    match O.resolve_version_selection ?zkir_version ?ledger_version ?ir_major () with
    | Ok selection -> selection
    | Error detail -> assert_failure ("expected Ok: " ^ detail)
  in
  let err ?zkir_version ?ledger_version ?ir_major () =
    match O.resolve_version_selection ?zkir_version ?ledger_version ?ir_major () with
    | Ok _ -> assert_failure "expected Error"
    | Error _ -> ()
  in
  let defaults = ok () in
  assert_equal "2.1.0" defaults.O.sel_zkir_version;
  assert_equal "8.0.3" defaults.O.sel_ledger_version;
  assert_equal 2 defaults.O.sel_ir_major;
  let v3 = ok ~ir_major:3 () in
  assert_equal "3.0.0" v3.O.sel_zkir_version;
  assert_equal "9.1.0.1" v3.O.sel_ledger_version;
  assert_equal 3 v3.O.sel_ir_major;
  let short =
    ok ~zkir_version:"3.1" ~ledger_version:"9.1.0" ~ir_major:3 ()
  in
  assert_equal "3.1.0" short.O.sel_zkir_version;
  assert_equal "9.1.0.1" short.O.sel_ledger_version;
  assert_equal 3 short.O.sel_ir_major;
  let v2short = ok ~zkir_version:"2.1" ~ledger_version:"8.0.3" ~ir_major:2 () in
  assert_equal "2.1.0" v2short.O.sel_zkir_version;
  (* Conflicts and unknown versions fail closed. *)
  err ~zkir_version:"2.1.0" ~ir_major:3 ();
  err ~zkir_version:"3.0.0" ~ir_major:2 ();
  err ~zkir_version:"2.1.0" ~ledger_version:"9.1.0.1" ();
  err ~zkir_version:"3.1.0" ~ledger_version:"8.0.3" ();
  err ~ledger_version:"8.0.3" ~ir_major:3 ();
  err ~ledger_version:"9.1.0.1" ~ir_major:2 ();
  err ~zkir_version:"9.9.9" ();
  err ~ledger_version:"7.0.0" ();
  err ~ir_major:4 ();
  (* Version selection through the process environment fails closed too. *)
  clear_version_env (fun () ->
      let defaults =
        match O.version_selection_of_env () with
        | Ok selection -> selection
        | Error detail -> assert_failure ("expected Ok: " ^ detail)
      in
      assert_equal 2 defaults.O.sel_ir_major);
  with_env [ ("CABOL_MIDNIGHT_IR_MAJOR", "3") ] (fun () ->
      match O.version_selection_of_env () with
      | Ok selection -> assert_equal 3 selection.O.sel_ir_major
      | Error detail -> assert_failure ("expected Ok: " ^ detail))

let test_v3_transform_golden _ =
  let module E = Cabol_midnight.Direct_zkir_emit in
  let golden =
    Yojson.Safe.from_file
      (project_file "test/golden/midnight/zkir_v3/instructions.json")
  in
  let num_inputs = json_field "num_inputs" golden |> json_int in
  let dests =
    json_field "dests" golden |> json_list
    |> List.map (function
        | `List slots ->
            List.map
              (function `Int n -> n | _ -> assert_failure "dest slot int")
              slots
        | _ -> assert_failure "dests entries are lists")
  in
  let v2 = json_field "v2" golden |> json_list in
  let expected = json_field "v3" golden |> json_list in
  let actual = E.v3_instructions_of_v2 ~num_inputs ~dests v2 in
  assert_equal ~msg:"v3 instruction transform"
    ~printer:Yojson.Safe.to_string (`List expected)
    (`List actual)

let test_v3_schema_tags _ =
  let module E = Cabol_midnight.Direct_zkir_emit in
  let golden =
    Yojson.Safe.from_file
      (project_file "test/golden/midnight/zkir_v3/schema_tags.json")
  in
  let ir = lower_board () in
  let text3 = E.official_text_json ~ir_major:3 ir in
  let row = ready_v3_candidate_row (circuits_of_text text3) in
  let map =
    match json_field "officialIrSourceJsonCandidateMap" row with
    | `Null -> assert_failure "ready v3 candidate must carry a map"
    | json -> json
  in
  assert_equal (json_field "irSourceTag" golden) (json_field "irSourceTag" map);
  assert_equal
    (json_field "instructionTag" golden)
    (json_field "instructionTag" map);
  assert_equal (json_field "serdeFormat" golden) (json_field "serdeFormat" map);
  let version = json_field "irSourceVersion" map |> json_string in
  assert_bool "v3 version 3.0|3.1" (version = "3.0" || version = "3.1");
  assert_equal ("ir-source-v" ^ version) (json_field "irSourceVersionTag" map |> json_string);
  assert_equal (`String "raw P.inputs ++ encode(omega)")
    (json_field "communicationCommitment" map);
  assert_equal
    (`List [ `String "P.inputs"; `String "encode(omega)" ])
    (json_field "communicationCommitmentInputOrder" map);
  (* The v3 map carries the ledger-v9 era descriptor; the v2 map does not. *)
  (match List.assoc_opt "eraDescriptor" (json_assoc map) with
  | None -> assert_failure "v3 map carries the v9 era descriptor"
  | Some (`Assoc era) ->
      assert_equal (`String "3.0.0") (List.assoc "zkirCrateVersion" era)
  | Some _ -> assert_failure "eraDescriptor is an object")

let test_byte_identity _ =
  let module E = Cabol_midnight.Direct_zkir_emit in
  let ir = lower_board () in
  clear_version_env (fun () ->
      let default_text = E.official_text_json ir in
      let explicit_text = E.official_text_json ~ir_major:2 ir in
      assert_equal ~msg:"default env emits v2"
        ~printer:Yojson.Safe.to_string default_text explicit_text;
      let default_files = E.official_ir_source_candidate_files ir in
      let explicit_files = E.official_ir_source_candidate_files ~ir_major:2 ir in
      assert_equal ~msg:"candidate files byte-identical" default_files explicit_files;
      (* Absolute pin against the b5d0e01b71 baseline: the v2
         post_message candidate digest. Any drift in default v2
         emission changes this value. *)
      let post_message_digest =
        match
          List.find_opt
            (fun row ->
              match json_field "compactName" row with
              | `String name -> name = "post_message"
              | _ -> false)
            (circuits_of_text explicit_text)
        with
        | None -> assert_failure "board has a post_message circuit"
        | Some row -> (
            match json_field "officialIrSourceJsonCandidateDigest" row with
            | `String digest -> digest
            | _ -> assert_failure "post_message carries a v2 digest")
      in
      assert_equal ~printer:(fun s -> s)
        ~msg:"post_message v2 digest pins the b5d0e01b71 baseline"
        "19505e271e5d101ba32e7cac842e6efe" post_message_digest)

(* §5.5: the default v2 route keeps the historical node-2.0.0-alpha.1
   pre-release observation byte-identical: the legacy v2 record still
   observes zkir 2.2.0, never the 3.x line, and the v2 candidate map
   carries no v9 era descriptor. *)
let test_legacy_manifest_pins _ =
  let module E = Cabol_midnight.Direct_zkir_emit in
  let ir = lower_board () in
  clear_version_env (fun () ->
      let text =
        E.official_text_json ir |> Cabol_midnight.Midnight_ir.pp_json
      in
      assert_contains "legacy pre-release observes zkir 2.2.0"
        {|"zkirCrateVersion": "2.2.0"|} text;
      assert_not_contains "legacy record has no 3.0.0 zkirCrateVersion"
        {|"zkirCrateVersion": "3.0.0"|} text;
      assert_not_contains "legacy record has no 3.1.0 zkirCrateVersion"
        {|"zkirCrateVersion": "3.1.0"|} text;
      let rows = E.official_text_json ir |> circuits_of_text in
      List.iter
        (fun row ->
          let map = json_field "officialIrSourceJsonCandidateMap" row in
          (match map with
          | `Null -> ()
          | json -> (
              match List.assoc_opt "eraDescriptor" (json_assoc json) with
              | None -> ()
              | Some _ ->
                  assert_failure "v2 candidate map has no eraDescriptor")))
        rows)

(* §5.3: emitted candidate filenames follow the IR major: v2 candidates
   keep their historical names, v3 candidates are distinctly named. *)
let test_v3_filenames _ =
  let module E = Cabol_midnight.Direct_zkir_emit in
  let ir = lower_board () in
  clear_version_env (fun () ->
      let v2_files = E.official_ir_source_candidate_files ~ir_major:2 ir in
      assert_bool "v2 has candidates" (v2_files <> []);
      List.iter
        (fun (_, path, _) ->
          assert_bool ("v2 path: " ^ path)
            (let suffix = ".ir-source-v2.zkir" in
             let n = String.length path and m = String.length suffix in
             n >= m && String.sub path (n - m) m = suffix))
        v2_files;
      let v2_maps = E.official_ir_source_candidate_map_files ~ir_major:2 ir in
      List.iter
        (fun (_, path, _) ->
          assert_bool ("v2 map path: " ^ path)
            (let suffix = ".ir-source-v2.zkir.map.json" in
             let n = String.length path and m = String.length suffix in
             n >= m && String.sub path (n - m) m = suffix))
        v2_maps;
      let v3_files = E.official_ir_source_candidate_files ~ir_major:3 ir in
      assert_bool "v3 has candidates" (v3_files <> []);
      List.iter
        (fun (_, path, _) ->
          assert_bool ("v3 path: " ^ path)
            (let suffix = ".ir-source-v3.zkir" in
             let n = String.length path and m = String.length suffix in
             n >= m && String.sub path (n - m) m = suffix))
        v3_files;
      let v3_maps = E.official_ir_source_candidate_map_files ~ir_major:3 ir in
      List.iter
        (fun (_, path, _) ->
          assert_bool ("v3 map path: " ^ path)
            (let suffix = ".ir-source-v3.zkir.map.json" in
             let n = String.length path and m = String.length suffix in
             n >= m && String.sub path (n - m) m = suffix))
        v3_maps)

(* §5.3: the legacy --midnight-summary-json route fails closed on
   conflicting/cross-era CABOL_MIDNIGHT_* versions before writing any
   artifact, and names v3 candidates distinctly end to end. *)
let cabol_binary () =
  let bin = project_file "_build/default/src/cabol.exe" in
  if Sys.file_exists bin then bin
  else assert_failure "cabol binary missing: run dune build -j 1 @install first"

let read_all path =
  let channel = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr channel)
    (fun () -> really_input_string channel (in_channel_length channel))

let rec remove_dir_recursive path =
  if Sys.file_exists path then
    if Sys.is_directory path then (
      Array.iter
        (fun entry -> remove_dir_recursive (Filename.concat path entry))
        (Sys.readdir path);
      try Unix.rmdir path with Unix.Unix_error _ -> ())
    else try Sys.remove path with Sys_error _ -> ()

let with_output_dir prefix f =
  let dir =
    try Filename.temp_dir "caboltest" prefix
    with Sys_error _ ->
      Filename.temp_dir ~temp_dir:"/private/tmp" "caboltest" prefix
  in
  Fun.protect ~finally:(fun () -> remove_dir_recursive dir) (fun () -> f dir)

let run_legacy_summary ?(extra_args = []) contract_path output_dir =
  let bin = cabol_binary () in
  (* Capture files live inside the output dir (unlinked afterwards) so
     this helper needs no temp file of its own. *)
  let stdout_path = Filename.concat output_dir ".caboltest.stdout" in
  let stderr_path = Filename.concat output_dir ".caboltest.stderr" in
  let stdout_fd =
    Unix.openfile stdout_path [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_TRUNC ] 0o600
  in
  let stderr_fd =
    Unix.openfile stderr_path [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_TRUNC ] 0o600
  in
  let argv =
    Array.of_list
      ([ bin; "compile" ] @ extra_args
      @ [ "--midnight-summary-json"; contract_path; "-o"; output_dir ])
  in
  let pid = Unix.create_process bin argv Unix.stdin stdout_fd stderr_fd in
  Unix.close stdout_fd;
  Unix.close stderr_fd;
  let _, status = Unix.waitpid [] pid in
  let exit_code =
    match status with
    | Unix.WEXITED code -> code
    | Unix.WSIGNALED signal -> -1000 - signal
    | Unix.WSTOPPED signal -> -2000 - signal
  in
  let result = (exit_code, read_all stdout_path, read_all stderr_path) in
  (try Sys.remove stdout_path with Sys_error _ -> ());
  (try Sys.remove stderr_path with Sys_error _ -> ());
  result

let rec list_files_recursive dir =
  let entries = Sys.readdir dir in
  Array.fold_left
    (fun acc entry ->
      let path = Filename.concat dir entry in
      if Sys.is_directory path then acc @ list_files_recursive path
      else path :: acc)
    [] entries

let test_legacy_cli_fail_closed _ =
  let contract = project_file "examples/midnight/privacy_bulletin_board.cabol" in
  let module O = Cabol_midnight.Official_external_contract in
  (* In-process: the conflicting env combinations fail closed in the
     version authority itself (always runs, even without scratch dirs). *)
  with_env
    [
      ("CABOL_MIDNIGHT_IR_MAJOR", "3");
      ("CABOL_MIDNIGHT_LEDGER_VERSION", "8.0.3");
    ]
    (fun () ->
      match O.version_selection_of_env () with
      | Ok _ -> assert_failure "IR_MAJOR=3 with ledger 8.0.3 must conflict"
      | Error _ -> ());
  with_env
    [
      ("CABOL_MIDNIGHT_IR_MAJOR", "3");
      ("CABOL_MIDNIGHT_ZKIR_VERSION", "2.1.0");
    ]
    (fun () ->
      match O.version_selection_of_env () with
      | Ok _ -> assert_failure "IR_MAJOR=3 with zkir 2.1.0 must conflict"
      | Error _ -> ());
  (* IR_MAJOR=3 with a v8 ledger is a cross-era conflict: fail closed with
     the machine-token diagnostic and write no artifacts. *)
  with_env
    [
      ("CABOL_MIDNIGHT_IR_MAJOR", "3");
      ("CABOL_MIDNIGHT_LEDGER_VERSION", "8.0.3");
    ]
    (fun () ->
      with_output_dir "conflict" (fun output_dir ->
          let exit_code, _, stderr = run_legacy_summary contract output_dir in
          assert_bool "conflict exits nonzero" (exit_code <> 0);
          assert_contains "conflict diagnostic" "MIDNIGHT-VERSION-001" stderr;
          assert_equal ~msg:"conflict writes no artifacts" []
            (list_files_recursive output_dir)));
  (* ZKIR 2.1 with IR_MAJOR=3 conflicts the same way. *)
  with_env
    [
      ("CABOL_MIDNIGHT_IR_MAJOR", "3");
      ("CABOL_MIDNIGHT_ZKIR_VERSION", "2.1.0");
    ]
    (fun () ->
      with_output_dir "conflict" (fun output_dir ->
          let exit_code, _, stderr = run_legacy_summary contract output_dir in
          assert_bool "conflict exits nonzero" (exit_code <> 0);
          assert_contains "conflict diagnostic" "MIDNIGHT-VERSION-001" stderr;
          assert_equal ~msg:"conflict writes no artifacts" []
            (list_files_recursive output_dir)));
  (* IR_MAJOR=3 alone selects the v3 line end to end and names v3 files. *)
  with_env [ ("CABOL_MIDNIGHT_IR_MAJOR", "3") ] (fun () ->
      with_output_dir "v3" (fun output_dir ->
          let _, _, stderr = run_legacy_summary contract output_dir in
          assert_not_contains "no version diagnostic" "MIDNIGHT-VERSION-001"
            stderr;
          let text_dir =
            Filename.concat output_dir "direct-zkir/official-text"
          in
          assert_bool "official text written" (Sys.file_exists text_dir);
          let v3 =
            List.filter
              (fun path ->
                let suffix = ".ir-source-v3.zkir" in
                let n = String.length path and m = String.length suffix in
                n >= m && String.sub path (n - m) m = suffix)
              (list_files_recursive text_dir)
          in
          assert_bool "v3 candidate files written" (v3 <> [])))

(* CLI version flags reach the legacy route: --ir-major 3 and
   --zkir-version 3.0.0 (with env unset) emit *.ir-source-v3.zkir with
   version {major: 3, minor: 0}, while --ir-major 3 --zkir-version 2.1.0
   fails closed with MIDNIGHT-VERSION-001 and writes zero files. *)
let v3_candidate_version path =
  match Yojson.Safe.from_file path with
  | `Assoc fields -> (
      match List.assoc_opt "version" fields with
      | Some (`Assoc version) -> (
          match
            ( List.assoc_opt "major" version,
              List.assoc_opt "minor" version )
          with
          | Some (`Int major), Some (`Int minor) -> (major, minor)
          | _ -> assert_failure ("v3 candidate has a version: " ^ path))
      | _ -> assert_failure ("v3 candidate has a version: " ^ path))
  | _ -> assert_failure ("v3 candidate is an object: " ^ path)

let assert_v3_candidate_files output_dir =
  let text_dir = Filename.concat output_dir "direct-zkir/official-text" in
  assert_bool "official text written" (Sys.file_exists text_dir);
  let v3 =
    List.filter
      (fun path ->
        let suffix = ".ir-source-v3.zkir" in
        let n = String.length path and m = String.length suffix in
        n >= m && String.sub path (n - m) m = suffix)
      (list_files_recursive text_dir)
  in
  assert_bool "v3 candidate files written" (v3 <> []);
  List.iter
    (fun path ->
      assert_equal ~msg:("v3 candidate version: " ^ path) (3, 0)
        (v3_candidate_version path))
    v3

let test_legacy_cli_version_flags _ =
  let contract = project_file "examples/midnight/privacy_bulletin_board.cabol" in
  let module O = Cabol_midnight.Official_external_contract in
  (* In-process: a CLI --ir-major 3 merged over an env ledger 8.0.3
     conflicts in the version authority itself (always runs). *)
  with_env [ ("CABOL_MIDNIGHT_LEDGER_VERSION", "8.0.3") ] (fun () ->
      match O.version_selection_of_env ~ir_major:3 () with
      | Ok _ ->
          assert_failure "CLI --ir-major 3 over env ledger 8.0.3 must conflict"
      | Error _ -> ());
  (* --ir-major 3 with a clean environment selects the v3 line. *)
  clear_version_env (fun () ->
      with_output_dir "cliv3" (fun output_dir ->
          let _, _, stderr =
            run_legacy_summary ~extra_args:[ "--ir-major"; "3" ] contract
              output_dir
          in
          assert_not_contains "no version diagnostic" "MIDNIGHT-VERSION-001"
            stderr;
          assert_v3_candidate_files output_dir));
  (* --zkir-version 3.0.0 and 3.1.0 with a clean environment select v3 at minor 0. *)
  clear_version_env (fun () ->
      with_output_dir "cliv3" (fun output_dir ->
          let _, _, stderr =
            run_legacy_summary ~extra_args:[ "--zkir-version"; "3.0.0" ] contract
              output_dir
          in
          assert_not_contains "no version diagnostic" "MIDNIGHT-VERSION-001"
            stderr;
          assert_v3_candidate_files output_dir));
  clear_version_env (fun () ->
      with_output_dir "cliv3_310" (fun output_dir ->
          let _, _, stderr =
            run_legacy_summary ~extra_args:[ "--zkir-version"; "3.1.0" ] contract
              output_dir
          in
          assert_not_contains "no version diagnostic" "MIDNIGHT-VERSION-001"
            stderr;
          assert_v3_candidate_files output_dir));
  (* A cross-era CLI mix fails closed before writing anything. *)
  clear_version_env (fun () ->
      with_output_dir "cliv3conflict" (fun output_dir ->
          let exit_code, _, stderr =
            run_legacy_summary
              ~extra_args:[ "--ir-major"; "3"; "--zkir-version"; "2.1.0" ]
              contract output_dir
          in
          assert_bool "conflict exits nonzero" (exit_code <> 0);
          assert_contains "conflict diagnostic" "MIDNIGHT-VERSION-001" stderr;
          assert_equal ~msg:"conflict writes no artifacts" []
            (list_files_recursive output_dir)));
  (* A mixed CLI+env conflict fails closed: env ledger 8.0.3 is not
     dropped when --ir-major 3 arrives on the CLI. Exits 1 with
     [MIDNIGHT-VERSION-001] and writes zero files. *)
  with_env [ ("CABOL_MIDNIGHT_LEDGER_VERSION", "8.0.3") ] (fun () ->
      with_output_dir "cliv3envconflict" (fun output_dir ->
          let exit_code, _, stderr =
            run_legacy_summary ~extra_args:[ "--ir-major"; "3" ] contract
              output_dir
          in
          assert_equal ~msg:"mixed conflict exits 1" 1 exit_code;
          assert_contains "mixed conflict diagnostic" "MIDNIGHT-VERSION-001"
            stderr;
          assert_equal ~msg:"mixed conflict writes no artifacts" []
            (list_files_recursive output_dir)))

(* The midnight frontend forwards --zkir-version/--ledger-version/--ir-major
   into version validation (check) and the product toolchain (compile):
   conflicting or unsupported selections fail closed with exit code 4
   (MIDNIGHT-PRODUCT-ENVIRONMENT) before source admission on an existing
   contract file, valid selections reach check_source and succeed on check,
   and compile forwards the flags into Midnight_product_config.toolchain. *)
let valid_frontend_checked () =
  let module C = Cabol_midnight.Checked_input in
  let span =
    {
      C.filename = "callback.cabol";
      line_start = 1;
      col_start = 0;
      line_end = 1;
      col_end = 10;
    }
  in
  let id ordinal = { C.frontend = "test"; ordinal } in
  let ledger_id = id 0 and argument_id = id 1 in
  let contract =
    {
      C.frontend = "test";
      name = "BOOLEAN-TRANSITION";
      target = C.Midnight_zkir_v1;
      declarations =
        [
          {
            C.id = ledger_id;
            name = "CURRENT";
            value_type = C.Boolean;
            storage = C.Public_ledger;
            initial_value = Some false;
            span;
          };
          {
            C.id = argument_id;
            name = "PROPOSED";
            value_type = C.Boolean;
            storage = C.Public_argument;
            initial_value = None;
            span;
          };
        ];
      entries =
        [
          {
            C.id = id 2;
            name = "TRANSITION";
            arguments = [ argument_id ];
            effects =
              [
                C.Write_public
                  {
                    target = ledger_id;
                    value = C.Reference (argument_id, span);
                    span;
                  };
                C.Return_unit span;
              ];
            result_type = C.Unit;
            span;
          };
        ];
      span;
    }
  in
  match C.check contract with
  | Ok checked -> checked
  | Error _ ->
      assert_failure "test typed contract did not satisfy shared admission"

let test_frontend_cli_version_flags _ =
  let module F = Cabol_midnight_frontend.Frontend_cli in
  let module MC = Cabol_midnight_frontend.Midnight_product_cli in
  let contract =
    project_file "examples/midnight/privacy_bulletin_board.cabol"
  in
  assert_bool "real contract exists on disk" (Sys.file_exists contract);
  let ok_check called ~filename:_ ~source:_ =
    called := true;
    Ok (valid_frontend_checked ())
  in
  (* Flags are parsed into common. *)
  (match
     F.parse
       [
         "compile"; contract; "-o"; "bundle"; "--zkir-version"; "3.1.0";
         "--ledger-version"; "9.1.0.1"; "--ir-major"; "3";
       ]
   with
  | F.Parsed options ->
      let common = options.F.common in
      assert_equal (Some "3.1.0") common.MC.zkir_version;
      assert_equal (Some "9.1.0.1") common.MC.ledger_version;
      assert_equal (Some 3) common.MC.ir_major
  | F.Help _ -> assert_failure "version flags must parse"
  | F.Error error -> assert_failure ("version flags rejected: " ^ error.F.message));
  (* Conflicting CLI versions fail closed on check before source admission
     (exit code 4 = ENVIRONMENT; without version validation, reading the
     existing contract and calling ok_check would return exit code 0). *)
  clear_version_env (fun () ->
      let called = ref false in
      let status =
        F.run ~check_source:(ok_check called)
          [
            "check"; contract; "--zkir-version"; "2.1.0"; "--ir-major";
            "3"; "--json";
          ]
      in
      assert_equal ~msg:"conflict exits 4 (ENVIRONMENT)" 4 status;
      assert_bool "conflict precedes source admission" (not !called));
  (* Unsupported versions fail closed without reaching source admission. *)
  clear_version_env (fun () ->
      let called = ref false in
      let status =
        F.run ~check_source:(ok_check called)
          [ "check"; contract; "--zkir-version"; "9.9.9"; "--json" ]
      in
      assert_equal ~msg:"unsupported exits 4 (ENVIRONMENT)" 4 status;
      assert_bool "unsupported precedes source admission" (not !called));
  (* Mixed CLI+env conflicts fail closed on check. *)
  with_env [ ("CABOL_MIDNIGHT_LEDGER_VERSION", "8.0.3") ] (fun () ->
      let called = ref false in
      let status =
        F.run ~check_source:(ok_check called)
          [ "check"; contract; "--ir-major"; "3"; "--json" ]
      in
      assert_equal ~msg:"mixed conflict exits 4 (ENVIRONMENT)" 4 status;
      assert_bool "mixed conflict precedes source admission" (not !called));
  (* Compile conflicts fail closed before source admission or profile load. *)
  clear_version_env (fun () ->
      let called = ref false in
      let status =
        F.run ~check_source:(ok_check called)
          [
            "compile"; contract; "-o"; "bundle"; "--ledger-version";
            "8.0.3"; "--ir-major"; "3"; "--json";
          ]
      in
      assert_equal ~msg:"compile conflict exits 4 (ENVIRONMENT)" 4 status;
      assert_bool "compile conflict precedes source admission" (not !called));
  (* Valid selections reach source admission and succeed on check. *)
  clear_version_env (fun () ->
      let called = ref false in
      let status =
        F.run ~check_source:(ok_check called)
          [ "check"; contract; "--zkir-version"; "3.1.0"; "--json" ]
      in
      assert_equal ~msg:"valid selection succeeds on check" 0 status;
      assert_bool "valid selection admits the source" !called);
  (* A CLI flag repairs its own conflicting env counterpart on check. *)
  with_env
    [
      ("CABOL_MIDNIGHT_ZKIR_VERSION", "2.1.0");
      ("CABOL_MIDNIGHT_LEDGER_VERSION", "9.1.0.1");
    ]
    (fun () ->
      let called = ref false in
      let status =
        F.run ~check_source:(ok_check called)
          [ "check"; contract; "--zkir-version"; "3.1.0"; "--json" ]
      in
      assert_equal ~msg:"CLI repair over env conflict succeeds on check" 0 status;
      assert_bool "repaired selection admits the source" !called);
  (* In-process (zero temp files): options parsed from `compile` with
     --profile profile-v9-zkir-v3.json flow through Midnight_product_config.load
     and Midnight_product_config.toolchain: --zkir-version 2.1.0 is rejected
     against the v9 profile, while --zkir-version 3.1.0 repairs a conflicting
     CABOL_MIDNIGHT_ZKIR_VERSION=2.1.0 in the environment. *)
  let module MPC = Cabol_midnight_frontend.Midnight_product_config in
  let v9_profile_path =
    project_file "test/midnight_product/fixtures/profile-v9-zkir-v3.json"
  in
  let parse_compile_common args =
    match F.parse args with
    | F.Parsed options -> options.F.common
    | F.Help _ -> assert_failure "expected parsed compile options"
    | F.Error e -> assert_failure ("compile parse failed: " ^ e.F.message)
  in
  with_temp_tool (fun tool digest ->
      clear_version_env (fun () ->
          with_env
            [
              ("CABOL_MIDNIGHT_ZKIR", tool);
              ("CABOL_MIDNIGHT_ZKIR_SHA256", digest);
            ]
            (fun () ->
              let common_bad =
                parse_compile_common
                  [
                    "compile"; contract; "-o"; "bundle"; "--profile";
                    v9_profile_path; "--zkir-version"; "2.1.0";
                  ]
              in
              let selected =
                match MPC.load common_bad with
                | Ok s -> s
                | Error e ->
                    assert_failure
                      ("v9 profile load: "
                     ^ e.Cabol_midnight_frontend.Midnight_product_bridge.message)
              in
              (match
                 MPC.toolchain ?zkir_version:common_bad.MC.zkir_version
                   ?ledger_version:common_bad.MC.ledger_version
                   ?ir_major:common_bad.MC.ir_major selected
               with
              | Ok _ ->
                  assert_failure
                    "--zkir-version 2.1.0 against v9 profile must fail toolchain"
              | Error _ -> ())));
      clear_version_env (fun () ->
          with_env
            [
              ("CABOL_MIDNIGHT_ZKIR", tool);
              ("CABOL_MIDNIGHT_ZKIR_SHA256", digest);
              ("CABOL_MIDNIGHT_ZKIR_VERSION", "2.1.0");
              ("CABOL_MIDNIGHT_LEDGER_VERSION", "9.1.0.1");
            ]
            (fun () ->
              let common_repaired =
                parse_compile_common
                  [
                    "compile"; contract; "-o"; "bundle"; "--profile";
                    v9_profile_path; "--zkir-version"; "3.1.0";
                  ]
              in
              let selected =
                match MPC.load common_repaired with
                | Ok s -> s
                | Error e ->
                    assert_failure
                      ("v9 profile load: "
                     ^ e.Cabol_midnight_frontend.Midnight_product_bridge.message)
              in
              (match
                 MPC.toolchain ?zkir_version:common_repaired.MC.zkir_version
                   ?ledger_version:common_repaired.MC.ledger_version
                   ?ir_major:common_repaired.MC.ir_major selected
               with
              | Error e ->
                  assert_failure
                    ("CLI --zkir-version 3.1.0 must repair env conflict: "
                   ^ e.Cabol_midnight_frontend.Midnight_product_bridge.message)
              | Ok resolved ->
                  assert_equal ~msg:"repaired compile toolchain zkir" "3.1.0"
                    resolved.Cabol_midnight.Direct_toolchain.profile
                      .zkir_version))));
  (* Compile forwards --zkir-version/--ledger-version/--ir-major into
     Midnight_product_config.toolchain:
     1) A valid v3 CLI selection (--zkir-version 3.1.0) passes up-front
        validation and source admission (!called = true), then fails inside
        Midnight_product_config.toolchain against a v8 profile before
        Product_service.compile touches the output directory.
     2) A CLI --zkir-version 2.1.0 overriding CABOL_MIDNIGHT_ZKIR_VERSION=3.1.0
        in the environment satisfies Midnight_product_config.toolchain on the
        same v8 profile and reaches Product_service.compile (which creates the
        output parent and lockfile). *)
  with_temp_tool (fun tool digest ->
      with_output_dir "frontend_compile" (fun scratch_dir ->
          let v8_profile_path =
            Filename.concat scratch_dir "v8-profile.json"
          in
          let out = open_out_bin v8_profile_path in
          Fun.protect
            ~finally:(fun () -> close_out_noerr out)
            (fun () ->
              output_string out
                (Yojson.Safe.pretty_to_string (protocol_profile_json ()) ^ "\n"));
          let sub_mismatch = Filename.concat scratch_dir "sub_mismatch" in
          clear_version_env (fun () ->
              with_env
                [
                  ("CABOL_MIDNIGHT_ZKIR", tool);
                  ("CABOL_MIDNIGHT_ZKIR_SHA256", digest);
                ]
                (fun () ->
                  let called = ref false in
                  let status =
                    F.run ~check_source:(ok_check called)
                      [
                        "compile"; contract; "-o";
                        Filename.concat sub_mismatch "bundle";
                        "--profile"; v8_profile_path;
                        "--zkir-version"; "3.1.0"; "--json";
                      ]
                  in
                  assert_equal ~msg:"v3 flag against v8 profile exits 4" 4
                    status;
                  assert_bool "source was admitted before toolchain check"
                    !called;
                  assert_bool
                    "toolchain rejected v3 flag before Product_service.compile"
                    (not (Sys.file_exists sub_mismatch))));
          let sub_repaired = Filename.concat scratch_dir "sub_repaired" in
          clear_version_env (fun () ->
              with_env
                [
                  ("CABOL_MIDNIGHT_ZKIR", tool);
                  ("CABOL_MIDNIGHT_ZKIR_SHA256", digest);
                  ("CABOL_MIDNIGHT_ZKIR_VERSION", "3.1.0");
                ]
                (fun () ->
                  let called = ref false in
                  let _status =
                    F.run ~check_source:(ok_check called)
                      [
                        "compile"; contract; "-o";
                        Filename.concat sub_repaired "bundle";
                        "--profile"; v8_profile_path;
                        "--zkir-version"; "2.1.0"; "--json";
                      ]
                  in
                  assert_bool "source was admitted" !called;
                  assert_bool
                    "forwarded --zkir-version 2.1.0 overrode env 3.1.0 and reached Product_service.compile"
                    (Sys.file_exists
                       (Filename.concat sub_repaired ".bundle.cabol-lock"))))))

(* The ledger-v9 map-key gate rejects nested Vector/Map keys on the v3
   emission path while scalar/bytes keys pass silently. *)
let test_circuit wires =
  let module E = Cabol_midnight.Direct_zkir_emit in
  {
    E.source_name = None;
    compact_name = Some "gate";
    return_type = None;
    ready_for_raw_encoder = true;
    public_input_wire_ids = [];
    ledger_read_wire_ids = [];
    ledger_write_wire_ids = [];
    witness_callback_argument_wire_ids = [];
    witness_callback_return_wire_ids = [];
    witness_storage_wire_ids = [];
    return_wire_ids = [];
    wires;
    instructions = [];
    structural_blockers = [];
  }

let test_wire typ =
  let module E = Cabol_midnight.Direct_zkir_emit in
  {
    E.wire_id = "w";
    source_kind = E.Value;
    role = None;
    typ = Some typ;
    usage = None;
    value_name = None;
    source_name = None;
    occurs_count = None;
    vector_element_type = None;
    expression_id = None;
    constant_value = None;
  }

let test_v9_map_key_gate _ =
  let module E = Cabol_midnight.Direct_zkir_emit in
  assert_equal [] (E.v3_map_key_blockers (test_circuit []));
  assert_equal []
    (E.v3_map_key_blockers (test_circuit [ test_wire "Field" ]));
  assert_equal []
    (E.v3_map_key_blockers
       (test_circuit [ test_wire "Map<Bytes<32>, Field>" ]));
  let blocked typ =
    match E.v3_map_key_blockers (test_circuit [ test_wire typ ]) with
    | [ blocker ] ->
        assert_contains "nested key blocked"
          "official-irsource-v9-map-key-unsupported" blocker
    | blockers ->
        assert_failure
          ("expected one map-key blocker for " ^ typ ^ ", got "
         ^ string_of_int (List.length blockers))
  in
  blocked "Map<Vector<Field>, Field>";
  blocked "Map<Map<Field, Field>, Field>";
  (* A live map contract compiles on the v3 path with valid keys: the gate
     passes silently. *)
  let source =
    read_all (project_file "test/midnight_family/fixtures/map_transfer.cabol")
  in
  let program = parse_source ~filename:"map_transfer.cabol" source in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  let text3 = E.official_text_json ~ir_major:3 ir in
  List.iter
    (fun row ->
      let blockers =
        match json_field "officialIrSourceJsonCandidateBlockers" row with
        | `List items ->
            List.filter_map
              (function `String s -> Some s | _ -> None)
              items
        | _ -> assert_failure "blockers list"
      in
      assert_bool "no v9 map-key blocker on valid keys"
        (not
           (List.exists
              (fun blocker ->
                let prefix = "official-irsource-v9-map-key-unsupported" in
                let n = String.length blocker
                and m = String.length prefix in
                n >= m && String.sub blocker 0 m = prefix)
              blockers)))
    (circuits_of_text text3)

(* ------------------------------------------------------------------ *)
(* WP5: ledger-v9 transcript conformance                               *)
(* ------------------------------------------------------------------ *)

let test_noop_rejection _ =
  (* Wave 1B D5 (Owner 3A): real ledger-v9 accepts Noop 0 (n zeros);
     only negative counts are out of range. *)
  let module T = Cabol_midnight.Transcript_repr in
  T.check_noop_count 0;
  T.check_noop_count 1;
  T.check_noop_count 16;
  (match
    (try
       T.check_noop_count (-1);
       None
     with Invalid_argument detail -> Some detail)
   with
  | None -> assert_failure "noop -1 must be rejected"
  | Some _ -> ())

let test_canonical_field _ =
  let module T = Cabol_midnight.Transcript_repr in
  let modulus = Z.of_string Cabol_midnight.Field_policy.modulus in
  T.validate_canonical_field_z Z.zero;
  T.validate_canonical_field_z (Z.pred modulus);
  (match
    (try
       T.validate_canonical_field_z modulus;
       None
     with Invalid_argument _ -> Some ())
   with
  | None -> assert_failure "modulus field element must be rejected"
  | Some () -> ());
  (match
    (try
       T.validate_canonical_field_z (Z.of_int (-1));
       None
     with Invalid_argument _ -> Some ())
   with
  | None -> assert_failure "negative field element must be rejected"
  | Some () -> ());
  (* Path keys ride the same canonical rule. *)
  let open Cabol_midnight.Transcript_repr in
  validate_canonical_path_entry Stack;
  validate_canonical_path_entry
    (Value { leaves = [ [ 1 ] ]; atoms = [ Bytes 1 ] })

let test_public_inputs_backstop _ =
  let module T = Cabol_midnight.Transcript_repr in
  assert_equal 65536 T.max_call_public_inputs;
  let small = [ T.Dup 0; T.Size ] in
  let n = T.public_inputs_len small in
  assert_bool "small program under backstop" (n <= T.max_call_public_inputs);
  T.check_public_inputs_limit small;
  let huge = List.init (T.max_call_public_inputs + 1) (fun _ -> T.Size) in
  (match
    (try
       T.check_public_inputs_limit huge;
       None
     with Invalid_argument _ -> Some ())
   with
  | None -> assert_failure "TooManyPublicInputs must be rejected"
  | Some () -> ())

let test_array_type_bound _ =
  let module T = Cabol_midnight.Transcript_repr in
  T.check_array_type_length 0;
  T.check_array_type_length 16;
  (match
    (try
       T.check_array_type_length 17;
       None
     with Invalid_argument _ -> Some ())
   with
  | None -> assert_failure "array length 17 must be rejected"
  | Some () -> ())

let test_v9_transcript_tags _ =
  let module T = Cabol_midnight.Transcript_repr in
  let module O = Cabol_midnight.Official_external_contract in
  assert_equal O.v9_tags T.ledger_v9_tags;
  assert_equal O.v8_tags T.ledger_v8_tags;
  assert_equal "VersionedVerifierKey V4" T.versioned_verifier_key_v4;
  assert_equal "contract-deploy[v6]" T.contract_deploy_tag_v9;
  assert_equal "contract-state[v8]" T.contract_state_tag_v9;
  assert_equal "contract-operation[v6]" T.contract_operation_tag_v9;
  assert_equal "event[v14]" T.event_tag_v9;
  assert_equal "contract-deploy[v4]" T.contract_deploy_tag_v8

let test_value_only_commitment _ =
  let module T = Cabol_midnight.Transcript_repr in
  let value : T.aligned_value =
    { leaves = [ [ 1 ]; [ 2; 3 ] ]; atoms = [ Bytes 1; Bytes 2 ] }
  in
  let full = T.value_fields value in
  let value_only = T.value_only_fields value in
  assert_equal 5 (List.length full);
  assert_equal 2 (List.length value_only);
  assert_bool "value-only excludes count and width tags"
    (List.length value_only < List.length full)

let transcript_c1_c8 () =
  let module T = Cabol_midnight.Transcript_repr in
  let key bytes = { T.leaves = [ bytes ]; T.atoms = [ T.Bytes 32 ] } in
  let claimed = { T.leaves = [ [ 7 ] ]; T.atoms = [ T.Bytes 1 ] } in
  [
    ("c1-scalar-read", T.scalar_read_program ~cell:0 ~claimed);
    ("c2-scalar-read", T.scalar_read_program ~cell:3 ~claimed);
    ( "c3-map-read",
      T.map_read_program ~cell:1 ~key:(key [ 9; 8 ]) ~claimed );
    ( "c4-map-read-zero-key",
      T.map_read_program ~cell:1 ~key:(key []) ~claimed );
    ( "c5-map-insert",
      T.map_insert_program ~cell:2 ~key:(key [ 1 ]) ~value:claimed );
    ( "c6-member",
      T.member_program ~cell:0 ~key:(key [ 5 ]) ~claimed );
    ("c7-size-eq", [ T.Size; T.Eq ]);
    ( "c8-scalar-read-max-cell",
      T.scalar_read_program ~cell:255 ~claimed );
  ]

let test_valid_transcripts_v8_v9 _ =
  let module T = Cabol_midnight.Transcript_repr in
  List.iter
    (fun (name, ops) ->
      let encoded =
        try T.encode ops
        with Invalid_argument detail ->
          assert_failure (name ^ " must encode: " ^ detail)
      in
      assert_bool (name ^ " encodes nonempty") (encoded <> []);
      (* v9 rules accept every valid program: canonical fields and the
         public-input backstop hold on these vectors. *)
      (try
         List.iter T.validate_canonical_op ops;
         T.check_public_inputs_limit ops
       with Invalid_argument detail ->
         assert_failure (name ^ " must satisfy v9: " ^ detail)))
    (transcript_c1_c8 ())

(* §5.4: Transcript_repr.of_json rejects the v9 non-conformances at the
   boundary: {"noop": 0}, non-canonical field integers (>= modulus),
   arrays longer than 16, and programs over 65536 public inputs. *)
let test_transcript_v9_of_json _ =
  let module T = Cabol_midnight.Transcript_repr in
  let parse_v9 json =
    match T.of_json ~ledger_v9:true json with
    | Ok ops -> `Ok ops
    | Error detail -> `Error detail
  in
  (* {"noop": 0} is accepted in both modes (real ledger-v9: 0 zeros). *)
  let noop n = `List [ `Assoc [ ("noop", `Int n) ] ] in
  (match T.of_json (noop 0) with
  | Ok [ T.Noop 0 ] -> ()
  | _ -> assert_failure "noop 0 parses in default mode");
  (match parse_v9 (noop 0) with
  | `Ok [ T.Noop 0 ] -> ()
  | _ -> assert_failure "noop 0 accepted in v9 mode");
  (match T.of_json (noop (-1)) with
  | Error _ -> ()
  | Ok _ -> assert_failure "noop -1 parses");
  (* A positive count parses, and v9 accepts it. *)
  (match T.of_json (noop 5) with
  | Ok [ T.Noop 5 ] -> ()
  | _ -> assert_failure "noop 5 parses in default mode");
  (match parse_v9 (noop 5) with
  | `Ok [ T.Noop 5 ] -> ()
  | _ -> assert_failure "noop 5 accepted in v9 mode");
  (* Non-bytes noop payloads stay malformed. *)
  (match T.of_json (`List [ `Assoc [ ("noop", `String "x") ] ]) with
  | Ok _ -> assert_failure "non-int noop parses"
  | Error _ -> ());
  (* Wave 1B D4 (Owner 2A): a 32-byte 0xff leaf is a valid Bytes<32>
     byte string (<= 31-byte chunks are the field elements), so v9
     accepts it; a 33-byte leaf in a Bytes<32> atom does not fit and
     is rejected. *)
  let atom length =
    `Assoc
      [
        ("tag", `String "atom");
        ( "value",
          `Assoc [ ("tag", `String "bytes"); ("length", `Int length) ] );
      ]
  in
  let push leaves atoms =
    `List
      [
        `Assoc
          [
            ("push", `Assoc [ ("storage", `Bool false); ("value", `Assoc [ ("tag", `String "cell"); ("content", `Assoc [ ("value", `List leaves); ("alignment", `List atoms) ]) ]) ]);
          ]
      ]
  in
  let leaf bytes = `List (List.map (fun b -> `Int b) bytes) in
  let big_push =
    push [ leaf (List.init 32 (fun _ -> 255)) ] [ atom 32 ]
  in
  (match T.of_json big_push with
  | Ok _ -> ()
  | Error detail -> assert_failure ("default accepts raw magnitudes: " ^ detail));
  (match parse_v9 big_push with
  | `Ok _ -> ()
  | `Error detail -> assert_failure ("Bytes<32> 0xff passes v9: " ^ detail));
  let overwide_push = push [ leaf (List.init 33 (fun _ -> 255)) ] [ atom 32 ] in
  (match parse_v9 overwide_push with
  | `Ok _ -> assert_failure "33-byte leaf in Bytes<32> accepted in v9 mode"
  | `Error _ -> ());
  (* A canonical small leaf passes in both modes. *)
  let small_push = push [ leaf [ 7 ] ] [ atom 1 ] in
  (match T.of_json small_push with
  | Ok _ -> ()
  | Error detail -> assert_failure ("canonical parses by default: " ^ detail));
  (match parse_v9 small_push with
  | `Ok _ -> ()
  | `Error detail -> assert_failure ("canonical passes v9: " ^ detail));
  (* A value with more than 16 atoms exceeds the array bound in v9 only. *)
  let wide_push =
    push
      (List.init 17 (fun _ -> leaf [ 0 ]))
      (List.init 17 (fun _ -> atom 1))
  in
  (match T.of_json wide_push with
  | Ok _ -> ()
  | Error detail -> assert_failure ("wide parses by default: " ^ detail));
  (match parse_v9 wide_push with
  | `Ok _ -> assert_failure "wide value accepted in v9 mode"
  | `Error _ -> ());
  (* > 65536 public inputs are rejected in v9 only. *)
  let huge =
    `List (List.init (T.max_call_public_inputs + 1) (fun _ -> `String "size"))
  in
  (match T.of_json huge with
  | Ok _ -> ()
  | Error detail -> assert_failure ("huge parses by default: " ^ detail));
  (match parse_v9 huge with
  | `Ok _ -> assert_failure "huge program accepted in v9 mode"
  | `Error _ -> ())

(* The Backend replay parser enforces the same v9 bundle when ledger-v9
   is active: a non-canonical key parses by default but fails the v9
   parse, and a successfully parsed v9-offending program fails the
   per-row conformance check with its own failure code. *)
let test_backend_v9_replay _ =
  let module B = Cabol_midnight.Backend in
  let atom length =
    `Assoc
      [
        ("tag", `String "atom");
        ( "value",
          `Assoc [ ("tag", `String "bytes"); ("length", `Int length) ] );
      ]
  in
  let leaf bytes = `List (List.map (fun b -> `Int b) bytes) in
  let aligned leaves atoms =
    `Assoc [ ("value", `List leaves); ("alignment", `List atoms) ]
  in
  (* 32-byte magnitude in a Bytes<31> atom: the whole-magnitude field
     element is >= r, genuinely non-canonical (Wave 1B D4). *)
  let big_key = aligned [ leaf (List.init 32 (fun _ -> 255)) ] [ atom 31 ] in
  let stack_entry = `Assoc [ ("tag", `String "stack") ] in
  let value_entry v = `Assoc [ ("tag", `String "value"); ("value", v) ] in
  let program =
    `List
      [
        `Assoc [ ("dup", `Assoc [ ("n", `Int 0) ]) ];
        `Assoc
          [
            ( "idx",
              `Assoc
                [
                  ("cached", `Bool true);
                  ("pushPath", `Bool false);
                  ("path", `List [ stack_entry ]);
                ] );
          ];
        `Assoc
          [
            ( "idx",
              `Assoc
                [
                  ("cached", `Bool false);
                  ("pushPath", `Bool false);
                  ("path", `List [ value_entry big_key ]);
                ] );
          ];
        `Assoc
          [
            ( "popeq",
              `Assoc
                [
                  ("cached", `Bool false);
                  ( "result",
                    aligned [ leaf [ 7 ] ] [ atom 1 ] );
                ] );
          ];
      ]
  in
  let replay = `Assoc [ ("transcriptOps", `List [ program ]) ] in
  let fail name code = name ^ ":" ^ code in
  let has_code code failures =
    List.exists
      (fun failure ->
        let prefix = ":" ^ code in
        let n = String.length failure
        and m = String.length prefix in
        n >= m && String.sub failure (n - m) m = prefix)
      failures
  in
  (* Parse level: v9 rejects the non-canonical key as malformed. *)
  let parsed_v2, failures_v2 =
    B.replay_transcript_programs ~fail ~row_names:[ "m" ] replay
  in
  (match parsed_v2 with
  | Some [ Ok _ ] -> ()
  | _ -> assert_failure "non-canonical key parses by default");
  assert_equal [] failures_v2;
  let parsed_v9, failures_v9 =
    B.replay_transcript_programs ~ledger_v9:true ~fail ~row_names:[ "m" ] replay
  in
  (match parsed_v9 with
  | None -> ()
  | Some _ -> assert_failure "v9 parse must fail the program");
  assert_bool "v9 parse fails the row"
    (has_code "official-proof-runner-replay-transcript-ops-malformed"
       failures_v9);
  (* Row level: a parsed program that still encodes but violates the
     v9 array bound (17 atoms > 16) fails v9 conformance with its own
     code, while the default line reports no conformance failure.
     (Wave 1B D4: the overwide key above now fails encodability at parse
     level instead, so the row-level conformance seam uses the array
     bound, which encodability does not check.) *)
  let module T = Cabol_midnight.Transcript_repr in
  let ops =
    [
      T.Push
        {
          storage = false;
          value =
            {
              T.leaves = List.init 17 (fun _ -> [ 0 ]);
              atoms = List.init 17 (fun _ -> T.Bytes 1);
            };
        };
    ]
  in
  let fail_row name code = name ^ ":" ^ code in
  let _, failures_default =
    B.replay_transcript_program_failures ~fail:fail_row ~map_name:"m"
      (Ok ops) ~expected_cell:None ~expected_key:None ~expected_claimed:None
  in
  assert_bool "default reports no v9 conformance failure"
    (not
       (has_code
          "official-proof-runner-replay-transcript-ops-ledger-v9-conformance"
          failures_default));
  let _, failures_conformance =
    B.replay_transcript_program_failures ~ledger_v9:true ~fail:fail_row
      ~map_name:"m" (Ok ops) ~expected_cell:None ~expected_key:None
      ~expected_claimed:None
  in
  assert_bool "v9 conformance failure present"
    (has_code
       "official-proof-runner-replay-transcript-ops-ledger-v9-conformance"
       failures_conformance)

(* CABOL_MIDNIGHT_IR_MAJOR=3 against the v9 profile fixture (zkir 3.1.0)
   passes Direct_toolchain version matching end to end: no ZKIR version is
   synthesized, so the profile's own 3.1.0 pin applies and resolve succeeds
   once a tool binary is installed. *)
let test_toolchain_ir_major_v9_profile _ =
  let module T = Cabol_midnight.Direct_toolchain in
  let profile =
    match T.profile_of_json (v9_profile_json ()) with
    | Error e -> assert_failure ("v9 fixture must parse: " ^ e.T.detail)
    | Ok profile -> profile
  in
  with_env [ ("CABOL_MIDNIGHT_IR_MAJOR", "3") ] (fun () ->
      let environment =
        match T.environment_overrides () with
        | Error e ->
            assert_failure ("env overrides must parse: " ^ e.T.detail)
        | Ok environment -> environment
      in
      assert_equal ~msg:"IR_MAJOR=3 synthesizes no ZKIR pin" None
        environment.T.zkir_version;
      assert_equal ~msg:"IR_MAJOR=3 survives" (Some 3) environment.T.ir_major;
      (* With a tool installed, version matching succeeds on the v9 line. *)
      with_temp_tool (fun tool digest ->
          let installed = { T.zkir_path = tool; T.zkir_sha256 = digest } in
          (match T.resolve ~environment ~installed profile with
          | Error e ->
              assert_failure ("v9 resolve must succeed: " ^ e.T.code ^ ": " ^ e.T.detail)
          | Ok resolved ->
              assert_equal ~msg:"resolved v9 zkir" "3.1.0"
                resolved.T.profile.T.zkir_version;
              assert_equal ~msg:"resolved v9 ir_major" 3
                resolved.T.profile.T.ir_major));
      (* IR_MAJOR=2 contradicts the same v9 profile. *)
      with_env [ ("CABOL_MIDNIGHT_IR_MAJOR", "2") ] (fun () ->
          let environment =
            match T.environment_overrides () with
            | Error e ->
                assert_failure ("env overrides must parse: " ^ e.T.detail)
            | Ok environment -> environment
          in
          with_temp_tool (fun tool digest ->
              let installed = { T.zkir_path = tool; T.zkir_sha256 = digest } in
              (match T.resolve ~environment ~installed profile with
              | Ok _ -> assert_failure "IR_MAJOR=2 against a v9 profile must not resolve"
              | Error e ->
                  assert_equal ~msg:"error code" "profile-incompatible" e.T.code)));
      (* Without an installed tool the binary probe fails first. *)
      (match T.resolve ~environment profile with
      | Ok _ ->
          assert_failure "resolve without a tool binary must not succeed"
      | Error e ->
          assert_equal
            ~msg:"version matching passes; only the binary probe fails"
            "tool-pin-missing" e.T.code));
  (* Per-setting CLI precedence on the product path:
     1) CABOL_MIDNIGHT_ZKIR_VERSION=2.1.0 in env (with IR_MAJOR unset) does
        not infer environment.ir_major = Some 2, so CLI --zkir-version 3.1.0
        resolves cleanly against the v9 profile.
     2) A conflicting environment (ZKIR_VERSION=2.1.0 + LEDGER_VERSION=9.1.0.1)
        is repaired by CLI --zkir-version 3.1.0 in Midnight_product_config.toolchain,
        while the unrepaired conflict still fails closed. *)
  let module MPC = Cabol_midnight_frontend.Midnight_product_config in
  let v9_path =
    project_file "test/midnight_product/fixtures/profile-v9-zkir-v3.json"
  in
  let selected_v9 =
    {
      MPC.state_directory = "/private/tmp";
      profile_path = v9_path;
      profile_json = v9_profile_json ();
      tool_profile = profile;
    }
  in
  with_temp_tool (fun tool digest ->
      clear_version_env (fun () ->
          with_env
            [
              ("CABOL_MIDNIGHT_ZKIR", tool);
              ("CABOL_MIDNIGHT_ZKIR_SHA256", digest);
              ("CABOL_MIDNIGHT_ZKIR_VERSION", "2.1.0");
            ]
            (fun () ->
              let env_ov =
                match T.environment_overrides () with
                | Ok ov -> ov
                | Error e -> assert_failure ("env_overrides: " ^ e.T.detail)
              in
              assert_equal
                ~msg:"ZKIR_VERSION=2.1.0 does not synthesize ir_major"
                None env_ov.T.ir_major;
              (match MPC.toolchain ~zkir_version:"3.1.0" selected_v9 with
              | Error e ->
                  assert_failure
                    ("CLI --zkir-version 3.1.0 must override env 2.1.0: "
                   ^ e.Cabol_midnight_frontend.Midnight_product_bridge.message)
              | Ok resolved ->
                  assert_equal ~msg:"resolved v9 zkir after CLI override"
                    "3.1.0" resolved.T.profile.T.zkir_version;
                  assert_equal ~msg:"resolved v9 ir_major after CLI override"
                    3 resolved.T.profile.T.ir_major)));
      clear_version_env (fun () ->
          with_env
            [
              ("CABOL_MIDNIGHT_ZKIR", tool);
              ("CABOL_MIDNIGHT_ZKIR_SHA256", digest);
              ("CABOL_MIDNIGHT_ZKIR_VERSION", "2.1.0");
              ("CABOL_MIDNIGHT_LEDGER_VERSION", "9.1.0.1");
            ]
            (fun () ->
              (* Unrepaired env conflict fails closed in toolchain. *)
              (match MPC.toolchain selected_v9 with
              | Ok _ ->
                  assert_failure
                    "unrepaired env conflict must fail Midnight_product_config.toolchain"
              | Error _ -> ());
              (* CLI --zkir-version 3.1.0 repairs the conflicting ZKIR_VERSION=2.1.0. *)
              (match MPC.toolchain ~zkir_version:"3.1.0" selected_v9 with
              | Error e ->
                  assert_failure
                    ("CLI --zkir-version 3.1.0 must repair env conflict: "
                   ^ e.Cabol_midnight_frontend.Midnight_product_bridge.message)
              | Ok resolved ->
                  assert_equal ~msg:"repaired v9 zkir" "3.1.0"
                    resolved.T.profile.T.zkir_version))))

(* The production replay path threads ~ledger_v9 into
   replay_map_lookup_evidence_validation (backend.ml calls the official
   replay-input validator with ~ledger_v9): an overwide transcript key
   (32 bytes where the v9 field width admits at most 31, all 0xff) parses
   on the default v2/v8 line but is rejected in v9 mode, and the
   ledger-9.1.0.x era selection is what the compile route uses to arm it.
   This fixture tests overwide width, not non-canonical encoding: its
   bytes are minimal for their magnitude, so no whole-magnitude leaf
   check can distinguish it — only the width bound rejects it. (R3
   correction of the former note, which was inverted: there is no
   whole-magnitude comparison at ANY width now. For magnitudes of at
   most 31 bytes such a check would be mathematically dead anyway —
   every such magnitude is < 2^248 < r, so it could never fire — and
   for wider atoms the 32-byte magnitude is a byte string, not a
   scalar. The live gates are the per-chunk canonical check
   (each <=31-byte chunk < r) and this width bound.)
   The fixtures are read from disk with zero temp-file writes, so this
   exercises the formerly broken production call site even in a
   read-only sandbox. *)
let test_production_replay_ledger_v9 _ =
  let module B = Cabol_midnight.Backend in
  let module O = Cabol_midnight.Official_external_contract in
  let replay_path =
    project_file
      "test/midnight_product/fixtures/replay-v9-overwide-map-key.json"
  in
  let abi_path =
    project_file "test/midnight_product/fixtures/replay-v9-abi.json"
  in
  if not (Sys.file_exists replay_path) then
    assert_failure ("replay fixture missing: " ^ replay_path);
  if not (Sys.file_exists abi_path) then
    assert_failure ("abi fixture missing: " ^ abi_path);
  let abi = Yojson.Safe.from_file abi_path in
  let has_code code failures =
    List.exists
      (fun failure ->
        let needle = code ^ ":" in
        let n = String.length failure
        and m = String.length needle in
        n >= m && String.sub failure 0 m = needle)
      failures
  in
  let run ~ledger_v9 =
    B.official_replay_input_validation_json ~requested_official:true
      ~output_dir:(Filename.dirname replay_path)
      ~midnight_abi:abi ~proof_artifacts_file:abi_path ~ledger_v9
      ~replay_input_path:(Some replay_path) ()
  in
  let v9 = run ~ledger_v9:true in
  assert_equal ~msg:"v9 replay input is invalid" false
    v9.B.replay_input_valid;
  assert_bool "v9 rejects the overwide key on the production replay path"
    (has_code "official-proof-runner-replay-transcript-ops-malformed"
       v9.B.replay_input_failures);
  let v2 = run ~ledger_v9:false in
  assert_bool "default line keeps standing replay behavior"
    (not
       (has_code "official-proof-runner-replay-transcript-ops-malformed"
          v2.B.replay_input_failures));
  (* The compile route arms v9 mode exactly on the V3_ledger9 era. *)
  with_env [ ("CABOL_MIDNIGHT_LEDGER_VERSION", "9.1.0.1") ] (fun () ->
      match O.version_selection_of_env () with
      | Error detail -> assert_failure ("ledger 9 must select v3: " ^ detail)
      | Ok selection ->
          assert_equal ~msg:"ledger 9.1.0.1 selects IR major 3" 3
            selection.O.sel_ir_major)

let test_control_flow_refusals _ =
  (* Lane 44 r7 / Fable note #5: explicit non-goals, deterministically refused. *)
  assert_refusal "PERFORM TIMES" "PERFORM 3 TIMES\n        MOVE 1 TO COUNTER\n    END-PERFORM." "MIDNIGHT-PERFORM-011";
  assert_refusal "WITH TEST AFTER"
    "PERFORM WITH TEST AFTER UNTIL COUNTER IS GREATER THAN LIMIT-VALUE\n        ADD 1 TO COUNTER\n    END-PERFORM."
    "MIDNIGHT-PERFORM-012";
  assert_refusal "EXIT PERFORM CYCLE"
    "PERFORM VARYING COUNTER FROM 1 BY 1 UNTIL COUNTER IS GREATER THAN LIMIT-VALUE\n        EXIT PERFORM CYCLE\n    END-PERFORM."
    "MIDNIGHT-PERFORM-013"

(* ------------------------------------------------------------------ *)
(* WO3a: authentic v3 binary serializer + 3.x keygen lifecycle          *)
(* ------------------------------------------------------------------ *)

let hex_of_string s =
  let out = Buffer.create (String.length s * 2) in
  String.iter (fun c -> Printf.bprintf out "%02x" (Char.code c)) s;
  Buffer.contents out

let assert_v3_error ~msg ~code text =
  match Cabol_midnight.Zkir_binary_emit.serialize_json_text text with
  | Ok _ -> assert_failure (msg ^ ": expected Error " ^ code)
  | Error e ->
      assert_equal ~msg:(msg ^ " code") code
        e.Cabol_midnight.Zkir_binary_emit.code

let v3_envelope ~minor ~inputs ~outputs ~dcc ~instructions =
  Printf.sprintf
    {|{"version":{"major":3,"minor":%d},"inputs":[%s],"outputs":[%s],"do_communications_commitment":%s,"instructions":[%s]}|}
    minor inputs outputs
    (if dcc then "true" else "false")
    instructions

let v3_copy_output_source ~val_operand =
  v3_envelope ~minor:0
    ~inputs:{|{"name":"%in0","type":"Scalar<BLS12-381>"}|}
    ~outputs:{|"Scalar<BLS12-381>"|} ~dcc:true
    ~instructions:
      (Printf.sprintf
         {|{"op":"copy","val":"%s","output":"%%v0"},{"op":"output","vals":["%%v0"]}|}
         val_operand)

let test_v3_binary_authentic _ =
  let module Z = Cabol_midnight.Zkir_binary_emit in
  let unwrap = function
    | Ok bytes -> bytes
    | Error e -> assert_failure ("v3 serializes: " ^ e.Z.code ^ ":" ^ e.Z.detail)
  in
  (* Exact byte-by-byte structure: tag, version 0, one typed input, one
     output type, commitment flag, copy (6) + output (32) with %-operands. *)
  let minimal = v3_copy_output_source ~val_operand:"%in0" in
  let actual = unwrap (Z.serialize_json_text minimal) in
  let expected =
    "midnight:ir-source[v3-generic]:"
    ^ "\x00\x04\x10%in0\x00\x04\x00\x01\x08\x06\x00\x10%in0\x0c%v0\x20\x04\x00\x0c%v0"
  in
  assert_equal ~msg:"authentic v3 bytes"
    ~printer:hex_of_string expected actual;
  (* Immediate canonicalization: "0x0100" and "0x01" name the same field
     value, so both spellings serialize to identical bytes. *)
  let padded = unwrap (Z.serialize_json_text (v3_copy_output_source ~val_operand:"0x0100")) in
  let short = unwrap (Z.serialize_json_text (v3_copy_output_source ~val_operand:"0x01")) in
  assert_equal ~msg:"0x0100 canonicalizes to 0x01" ~printer:hex_of_string short padded;
  (* Valid negative immediates serialize to their exact canonical bytes:
     "-0x01" is the 32-byte LE encoding of (modulus - 1) and "-0x00" is
     zero. Both use the copy/val prefix shared by the minimal source. *)
  let neg_prefix =
    "midnight:ir-source[v3-generic]:"
    ^ "\x00\x04\x10%in0\x00\x04\x00\x01\x08\x06"
  in
  let neg_suffix = "\x0c%v0\x20\x04\x00\x0c%v0" in
  let neg_one = unwrap (Z.serialize_json_text (v3_copy_output_source ~val_operand:"-0x01")) in
  let neg_one_expected =
    neg_prefix ^ "\x01\x09\x01"
    ^ "0x00000000fffffffffe5bfeff02a4bd5305d8a10908d83933487d9d2953a7ed73"
    ^ neg_suffix
  in
  assert_equal ~msg:"-0x01 canonicalizes to modulus-1" ~printer:hex_of_string
    neg_one_expected neg_one;
  let neg_zero = unwrap (Z.serialize_json_text (v3_copy_output_source ~val_operand:"-0x00")) in
  let neg_zero_expected = neg_prefix ^ "\x01\x10" ^ "0x00" ^ neg_suffix in
  assert_equal ~msg:"-0x00 canonicalizes to 0x00" ~printer:hex_of_string
    neg_zero_expected neg_zero;
  (* Upstream accepts a bare "%" identifier: it is valid as a typed input
     name, an instruction output, and a variable operand alike. *)
  let pct_source =
    v3_envelope ~minor:0
      ~inputs:{|{"name":"%","type":"Scalar<BLS12-381>"}|}
      ~outputs:{|"Scalar<BLS12-381>"|} ~dcc:false
      ~instructions:{|{"op":"copy","val":"%","output":"%"}|}
  in
  let pct_actual = unwrap (Z.serialize_json_text pct_source) in
  let pct_expected =
    "midnight:ir-source[v3-generic]:"
    ^ "\x00\x04\x04%\x00\x04\x00\x00\x04\x06\x00\x04%\x04%"
  in
  assert_equal ~msg:"bare % identifier round-trips" ~printer:hex_of_string
    pct_expected pct_actual;
  (* 2-tuple outputs carry no length prefix: into_coordinates writes the
     point operand then the two identifiers back to back. *)
  let pair_source =
    v3_envelope ~minor:0
      ~inputs:{|{"name":"%in0","type":"Scalar<BLS12-381>"}|}
      ~outputs:"" ~dcc:false
      ~instructions:
        {|{"op":"into_coordinates","point":"%in0","outputs":["%v0","%v1"]}|}
  in
  let pair_actual = unwrap (Z.serialize_json_text pair_source) in
  let pair_expected =
    "midnight:ir-source[v3-generic]:"
    ^ "\x00\x04\x10%in0\x00\x00\x00\x04\x0b\x00\x10%in0\x0c%v0\x0c%v1"
  in
  assert_equal ~msg:"v3 pair has no length prefix" ~printer:hex_of_string
    pair_expected pair_actual;
  (* Default guard: public_input without a guard serializes with the
     Option None byte (discriminant 30, guard 0). *)
  let guard_source =
    v3_envelope ~minor:0 ~inputs:"" ~outputs:{|"Scalar<BLS12-381>"|}
      ~dcc:false
      ~instructions:
        {|{"op":"public_input","type":"Scalar<BLS12-381>","output":"%v0"}|}
  in
  let guard_actual = unwrap (Z.serialize_json_text guard_source) in
  let guard_expected =
    "midnight:ir-source[v3-generic]:" ^ "\x00\x00\x04\x00\x00\x04\x1e\x00\x00\x0c%v0"
  in
  assert_equal ~msg:"v3 default guard is None" ~printer:hex_of_string
    guard_expected guard_actual;
  (* All upstream IrType tags 0..15 in order (R1-C2): ZKIR 3.0 layout
     0..12, appended Bool=13, Byte=14, Bytes<8>=15 followed by its u32
     width payload (SCALE-compact 8 = 0x20). Output-count SCALE for 16
     is 16<<2 = 0x40. *)
  let types_source =
    v3_envelope ~minor:0 ~inputs:""
      ~outputs:
        {|"Scalar<BLS12-381>","Bytes<32>","Point<Jubjub>","Scalar<Jubjub>","Point<Secp256k1>","Base<Secp256k1>","Scalar<Secp256k1>","Point<Secp256r1>","Base<Secp256r1>","Scalar<Secp256r1>","Point<Curve25519>","Base<Curve25519>","Scalar<Curve25519>","Bool","Byte","Bytes<8>"|}
      ~dcc:false ~instructions:""
  in
  let types_actual = unwrap (Z.serialize_json_text types_source) in
  let types_expected =
    "midnight:ir-source[v3-generic]:"
    ^ "\x00\x00\x40\x00\x01\x02\x03\x04\x05\x06\x07\x08\x09\x0a\x0b\x0c\x0d\x0e\x0f\x20\x00\x00"
  in
  assert_equal ~msg:"v3 IrType discriminants 0..15" ~printer:hex_of_string
    types_expected types_actual;
  (* Bytes<64> alone: tag 15 + SCALE u32 width 64 (0x01 0x01). *)
  let bytes64_source =
    v3_envelope ~minor:0 ~inputs:"" ~outputs:{|"Bytes<64>"|}
      ~dcc:false ~instructions:""
  in
  let bytes64_actual = unwrap (Z.serialize_json_text bytes64_source) in
  let bytes64_expected =
    "midnight:ir-source[v3-generic]:"
    ^ "\x00\x00\x04\x0f\x01\x01\x00\x00"
  in
  assert_equal ~msg:"v3 Bytes<64> tag 15 + u32 width" ~printer:hex_of_string
    bytes64_expected bytes64_actual;
  (* Fail-closed rejections. *)
  assert_v3_error ~msg:"major 3 minor 1" ~code:"unhandled-version"
    (v3_envelope ~minor:1 ~inputs:"" ~outputs:"" ~dcc:false ~instructions:"");
  assert_v3_error ~msg:"non-% input name" ~code:"operand-invalid"
    (v3_envelope ~minor:0 ~inputs:{|{"name":"in0","type":"Scalar<BLS12-381>"}|}
       ~outputs:"" ~dcc:false ~instructions:"");
  (* Bool is a real upstream IrType (tag 13, pinned positive above);
     genuinely unknown spellings still fail closed. *)
  assert_v3_error ~msg:"unknown IrType" ~code:"unknown-ir-type"
    (v3_envelope ~minor:0 ~inputs:"" ~outputs:{|"Bool<32>"|} ~dcc:false
       ~instructions:"");
  assert_v3_error ~msg:"Bytes<0> IrType" ~code:"unknown-ir-type"
    (v3_envelope ~minor:0 ~inputs:"" ~outputs:{|"Bytes<0>"|} ~dcc:false
       ~instructions:"");
  assert_v3_error ~msg:"unknown op" ~code:"unknown-op"
    (v3_envelope ~minor:0 ~inputs:"" ~outputs:"" ~dcc:false
       ~instructions:{|{"op":"load_imm","imm":"0x01"}|});
  assert_v3_error ~msg:"bare operand" ~code:"operand-invalid"
    (v3_envelope ~minor:0 ~inputs:"" ~outputs:"" ~dcc:false
       ~instructions:{|{"op":"copy","val":"42","output":"%v0"}|});
  assert_v3_error ~msg:"short pair" ~code:"operand-invalid"
    (v3_envelope ~minor:0 ~inputs:"" ~outputs:"" ~dcc:false
       ~instructions:
         {|{"op":"into_coordinates","point":"%in0","outputs":["%v0"]}|});
  assert_v3_error ~msg:"empty hex" ~code:"imm-invalid"
    (v3_envelope ~minor:0 ~inputs:"" ~outputs:"" ~dcc:false
       ~instructions:{|{"op":"copy","val":"0x","output":"%v0"}|});
  (* A sign inside the hex payload is malformed: the sign belongs before
     the 0x prefix ("-0x01"), and "0x-01"/"0x-00" are rejected upstream. *)
  assert_v3_error ~msg:"0x-01 malformed" ~code:"imm-invalid"
    (v3_copy_output_source ~val_operand:"0x-01");
  assert_v3_error ~msg:"0x-00 malformed" ~code:"imm-invalid"
    (v3_copy_output_source ~val_operand:"0x-00");
  assert_v3_error ~msg:"odd hex" ~code:"imm-invalid"
    (v3_envelope ~minor:0 ~inputs:"" ~outputs:"" ~dcc:false
       ~instructions:{|{"op":"copy","val":"0x1","output":"%v0"}|});
  assert_v3_error ~msg:"out-of-range field" ~code:"imm-invalid"
    (v3_envelope ~minor:0 ~inputs:"" ~outputs:"" ~dcc:false
       ~instructions:
         (Printf.sprintf {|{"op":"copy","val":"0x%s","output":"%%v0"}|}
            (String.make 64 'f')))

let board_abi_text () =
  let path =
    project_file "test/midnight_product/lifecycle/fixtures/board.abi.json"
  in
  (match Yojson.Safe.from_file path with
  | `Assoc xs ->
      `Assoc
        (("backendMode", `String "direct-zkir")
        :: List.remove_assoc "backendMode" xs)
  | json -> json)
  |> Yojson.Safe.to_string

let board_exec_text () =
  read_all
    (project_file "test/midnight_product/lifecycle/fixtures/board.exec.json")

let v3_minimal_source_text () =
  v3_envelope ~minor:0 ~inputs:"" ~outputs:"" ~dcc:false
    ~instructions:{|{"op":"output","vals":[]}|}

let v3_board_sources () =
  [
    ("post_message", v3_minimal_source_text ());
    ("clear_message", v3_minimal_source_text ());
  ]

(* A 2.x tool pin fails closed on v3 bundles before any key generation.
   (zkir 2.2.0 is not an allowlisted version, so the era's 2.1.0 pin
   stands in as the 2.x representative.) *)
let test_v3_lifecycle_2x_fail_closed _ =
  let module T = Cabol_midnight.Direct_toolchain in
  let module L = Cabol_midnight.Direct_lifecycle in
  let v8 =
    match T.profile_of_json (protocol_profile_json ()) with
    | Ok profile -> profile
    | Error e -> assert_failure ("v8 parse: " ^ e.T.detail)
  in
  with_temp_tool (fun tool digest ->
      let installed = { T.zkir_path = tool; T.zkir_sha256 = digest } in
      let toolchain =
        match T.resolve ~installed v8 with
        | Ok resolved -> resolved
        | Error e -> assert_failure ("v8 resolve: " ^ e.T.detail)
      in
      assert_equal ~msg:"2.x pin" "2.1.0" toolchain.T.profile.T.zkir_version;
      with_output_dir "v3keygen2x" (fun dir ->
          match
            L.publish_prepared ~abi_text:(board_abi_text ())
              ~exec_ir_text:(board_exec_text ())
              ~ir_sources:(v3_board_sources ()) ~toolchain
              ~source_digest:(String.make 64 'a')
              ~output_dir:(Filename.concat dir "bundle") ()
          with
          | Ok _ -> assert_failure "2.x toolchain must not keygen a v3 bundle"
          | Error e -> assert_equal ~msg:"fail-closed code" "keygen-unavailable" e.L.code))

(* A 3.x tool binary proceeds through the normal per-circuit loop: the
   mock zkir verifies the input .bzkir starts with
   "midnight:ir-source[v3-generic]:\x00" and writes non-empty keys. *)
let board_cabol_ir () =
  let text =
    read_all (project_file "examples/midnight/privacy_bulletin_board.cabol")
  in
  let program = parse_source ~filename:"privacy_bulletin_board.cabol" text in
  let ir = Cabol_midnight.Midnight_ir.lower_program program in
  assert_equal ~msg:"board lowers without diagnostics" []
    ir.Cabol_midnight.Midnight_ir.diagnostics;
  ir

let test_v3_lifecycle_3x_keygen _ =
  let module T = Cabol_midnight.Direct_toolchain in
  let module L = Cabol_midnight.Direct_lifecycle in
  with_output_dir "v3keygen3x" (fun dir ->
      let mock = Filename.concat dir "mock-zkir" in
      let channel = open_out_bin mock in
      Fun.protect
        ~finally:(fun () -> close_out_noerr channel)
        (fun () ->
          output_string channel
            ("#!/bin/sh\n"
            ^ "if [ \"$1\" = \"--version\" ]; then printf 'midnight-zkir \
               3.1.0\\n'; exit 0; fi\n"
            ^ "if [ \"$1\" != \"compile\" ]; then exit 7; fi\n"
            ^ "prefix=$(head -c 31 \"$2\")\n"
            ^ "if [ \"$prefix\" != \"midnight:ir-source[v3-generic]:\" ]; \
               then exit 7; fi\n"
            ^ "b=$(od -An -tu1 -j31 -N1 \"$2\" | tr -d ' \\n')\n"
            ^ "if [ \"$b\" != \"0\" ]; then exit 7; fi\n"
            ^ "printf 'midnight:prover-key[v7](ir-source[v3-generic]):mock' > \"$3\"\n"
            ^ "printf 'midnight:verifier-key[v4]:mock' > \"$4\"\n"));
      Unix.chmod mock 0o700;
      let digest =
        match T.file_sha256 mock with
        | Ok digest -> digest
        | Error e -> assert_failure ("mock sha256: " ^ e.T.detail)
      in
      let assoc = function
        | `Assoc xs -> xs
        | _ -> assert_failure "expected JSON object"
      in
      (* The shipped v9 fixture is used directly: only the tool path and
         digest are populated. zkir.version 3.1.0, irMinor 0 and
         serializer.minor 0 come straight from the fixture, so this is
         the documented route with no minor rewrites. *)
      let base = assoc (v9_profile_json ()) in
      let zkir_obj = assoc (List.assoc "zkir" base) in
      let zkir' =
        `Assoc
          (("path", `String mock)
          :: ("sha256", `String digest)
          :: List.filter
               (fun (key, _) -> key <> "path" && key <> "sha256")
               zkir_obj)
      in
      let profile_json =
        `Assoc
          (("zkir", zkir')
          :: List.filter (fun (key, _) -> key <> "zkir") base)
      in
      let profile =
        match T.profile_of_json profile_json with
        | Ok profile -> profile
        | Error e -> assert_failure ("v9 profile: " ^ e.T.detail)
      in
      let toolchain =
        match T.resolve profile with
        | Ok resolved -> resolved
        | Error e ->
            assert_failure ("v9 resolve: " ^ e.T.code ^ ": " ^ e.T.detail)
      in
      assert_equal ~msg:"3.x pin" "3.1.0" toolchain.T.profile.T.zkir_version;
      assert_equal ~msg:"v3 major" 3 toolchain.T.profile.T.ir_major;
      assert_equal ~msg:"v3 minor" 0 toolchain.T.profile.T.ir_minor;
      let output_dir = Filename.concat dir "bundle" in
      (match
         L.publish_prepared ~abi_text:(board_abi_text ())
           ~exec_ir_text:(board_exec_text ()) ~ir_sources:(v3_board_sources ())
           ~toolchain
           ~source_digest:(Cabol_common.Sha256.hex_string "v3-keygen-test")
           ~output_dir ()
       with
      | Error e ->
          assert_failure ("3.x keygen must succeed: " ^ e.L.code ^ ": " ^ e.L.detail)
      | Ok result ->
          assert_bool "compile succeeded" result.L.compile_succeeded;
          assert_bool "artifacts ready" result.L.artifact_ready;
          assert_bool "deployment ready" result.L.deployment_ready;
          assert_equal ~msg:"two circuits x three assets" 6
            (List.length result.L.artifacts);
          List.iter
            (fun (artifact : L.artifact) ->
              assert_bool
                ("nonempty asset: " ^ artifact.L.path)
                (artifact.L.size > 0))
            result.L.artifacts);
      (* The emitted bundle carries authentic v3 binaries. *)
      let bzkir =
        read_all (Filename.concat output_dir "zkir/post_message.bzkir")
      in
      let tag = "midnight:ir-source[v3-generic]:" in
      assert_bool "v3 tag prefix"
        (String.length bzkir > String.length tag
        && String.sub bzkir 0 (String.length tag) = tag);
      assert_equal ~msg:"v3 version byte" '\x00' bzkir.[String.length tag];
      (* End to end on a real circuit: the emitter renders official
         candidates from lowered IR, the serializer writes authentic v3
         binaries from them, the mock 3.x tool compiles each one, and the
         package check validates the bundle. *)
      let compile_dir = Filename.concat dir "compile-bundle" in
      (match
         L.compile ~ir:(board_cabol_ir ()) ~abi_text:(board_abi_text ())
           ~toolchain
           ~source_digest:(Cabol_common.Sha256.hex_string "v3-compile-test")
           ~output_dir:compile_dir ()
       with
      | Error e ->
          assert_failure
            ("3.x compile must succeed: " ^ e.L.code ^ ": " ^ e.L.detail)
      | Ok result ->
          assert_bool "compile succeeded" result.L.compile_succeeded;
          assert_bool "artifacts ready" result.L.artifact_ready;
          assert_bool "deployment ready" result.L.deployment_ready;
          assert_bool "compile produced artifacts" (result.L.artifacts <> []);
          List.iter
            (fun (artifact : L.artifact) ->
              assert_bool
                ("nonempty compile asset: " ^ artifact.L.path)
                (artifact.L.size > 0))
            result.L.artifacts;
          List.iter
            (fun (artifact : L.artifact) ->
              if Filename.check_suffix artifact.L.path ".bzkir" then (
                let bytes =
                  read_all (Filename.concat compile_dir artifact.L.path)
                in
                assert_bool
                  ("v3 tag prefix: " ^ artifact.L.path)
                  (String.length bytes > String.length tag
                  && String.sub bytes 0 (String.length tag) = tag);
                assert_equal
                  ~msg:("v3 version byte: " ^ artifact.L.path)
                  '\x00' bytes.[String.length tag]))
            result.L.artifacts))

(* ------------------------------------------------------------------ *)
(* Wave 1B: conditional static-state leak, 63-bit fold wrap, ZKIR     *)
(* single-write VALUE staleness, Bytes<32> canonicalization, Noop.    *)
(* ------------------------------------------------------------------ *)

let wave1b_program stmts =
  Printf.sprintf
    {|IDENTIFICATION DIVISION.
CONTRACT-ID. WAVE1B-PROBE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 EX PIC 9(4) VALUE 7.
01 WHY PIC 9(4) VALUE 0.
01 VEE PIC 9(4) VALUE 5.

LINKAGE SECTION.
01 RUN-INPUTS.
   05 COND-FLAG PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING COND-FLAG.
    %s
    GOBACK RETURNING WHY.

END CONTRACT WAVE1B-PROBE.
|} stmts

let wave1b_contains haystack needle =
  try
    ignore (Str.search_forward (Str.regexp_string needle) haystack 0);
    true
  with Not_found -> false

let wave1b_ir stmts =
  let program =
    parse_source ~filename:"wave1b.cabol" (wave1b_program stmts)
  in
  Cabol_midnight.Midnight_ir.lower_program program

let wave1b_assign_source_compact ir target_compact =
  let module M = Cabol_midnight.Midnight_ir in
  let rec find_in stmts =
    match stmts with
    | [] -> None
    | M.Assign { target; source; _ } :: rest ->
        if String.equal target.compact target_compact then
          Some source.compact
        else find_in rest
    | M.If { then_body; else_body; _ } :: rest -> (
        match find_in then_body with
        | Some _ as hit -> hit
        | None -> (
            match find_in else_body with Some _ as hit -> hit | None -> find_in rest))
    | _ :: rest -> find_in rest
  in
  match ir.M.circuits with
  | circuit :: _ -> (
      match find_in circuit.M.body with
      | Some compact -> compact
      | None -> assert_failure ("no assign to " ^ target_compact))
  | [] -> assert_failure "no circuits"

let test_wave1b_conditional_static_leak _ =
  (* -: conditional MOVE must not fold into the post-IF COMPUTE. *)
  let ir =
    wave1b_ir
      {|    IF COND-FLAG = 1
        MOVE 99 TO EX
    END-IF
    COMPUTE WHY = EX + 1|}
  in
  let compact = wave1b_assign_source_compact ir "why" in
  assert_bool
    (Printf.sprintf "conditional MOVE 99 must not fold to 100 (got %s)" compact)
    (not (String.equal compact "100"));
  assert_bool ("post-IF COMPUTE must read ex at runtime (got " ^ compact ^ ")")
    (wave1b_contains compact "ex");
  (* +: straight-line MOVE still folds cleanly. *)
  let ir =
    wave1b_ir {|    MOVE 99 TO EX
    COMPUTE WHY = EX + 1|}
  in
  assert_equal ~msg:"straight-line MOVE folds" "100"
    (wave1b_assign_source_compact ir "why");
  (* reg: identical values in both branches may stay folded. *)
  let ir =
    wave1b_ir
      {|    IF COND-FLAG = 1
        MOVE 99 TO EX
    ELSE
        MOVE 99 TO EX
    END-IF
    COMPUTE WHY = EX + 1|}
  in
  assert_equal ~msg:"both branches agree: fold stays sound" "100"
    (wave1b_assign_source_compact ir "why");
  (* reg: THEN value must not leak into ELSE or past differing branches. *)
  let ir =
    wave1b_ir
      {|    IF COND-FLAG = 1
        MOVE 99 TO EX
    ELSE
        MOVE 5 TO EX
    END-IF
    COMPUTE WHY = EX + 1|}
  in
  let compact = wave1b_assign_source_compact ir "why" in
  assert_bool ("differing branches must not fold (got " ^ compact ^ ")")
    (not (String.equal compact "100") && not (String.equal compact "6"))

let test_wave1b_fold_overflow _ =
  (* +: in-range arithmetic still folds identically. *)
  let ir = wave1b_ir {|    MOVE 41 TO EX
    COMPUTE WHY = EX + 1|} in
  assert_equal ~msg:"in-range folds" "42"
    (wave1b_assign_source_compact ir "why");
  (* -: 2^62-1 + 1 must not wrap to a negative OCaml int. *)
  let ir =
    wave1b_ir {|    MOVE 4611686018427387903 TO EX
    COMPUTE WHY = EX + 1|}
  in
  let compact = wave1b_assign_source_compact ir "why" in
  assert_bool
    (Printf.sprintf "max_int+1 must not wrap (got %s)" compact)
    (not (String.equal compact (string_of_int (-4611686018427387904))));
  assert_bool ("overflow folds deferred to checked runtime op (got " ^ compact ^ ")")
    (wave1b_contains compact "ex"
    || wave1b_contains compact "4611686018427387903");
  (* reg: overflowing multiply must not fold to a wrapped negative. *)
  let ir =
    wave1b_ir {|    MOVE 3037000500 TO EX
    COMPUTE WHY = EX * EX|}
  in
  let compact = wave1b_assign_source_compact ir "why" in
  assert_bool
    (Printf.sprintf "overflow multiply must not wrap-fold (got %s)" compact)
    (wave1b_contains compact "*"
     || wave1b_contains compact "ex")

let test_wave1b_value_clause_staleness _ =
  let role_of ir compact =
    let plan =
      Yojson.Safe.from_string (Cabol_midnight.Direct_zkir_plan.render ir)
    in
    let circuits = json_list (json_field "circuits" plan) in
    let values =
      match circuits with
      | circuit :: _ -> json_list (json_field "values" circuit)
      | [] -> assert_failure "no plan circuits"
    in
    match
      List.find_opt
        (fun v -> String.equal (json_string (json_field "compactName" v)) compact)
        values
    with
    | Some v -> json_string (json_field "role" v)
    | None -> assert_failure ("no value row " ^ compact)
  in
  (* +: a never-written VALUE variable stays a constant. *)
  let ir =
    wave1b_ir {|    COMPUTE WHY = VEE + 1|}
  in
  assert_equal ~msg:"read-only VALUE stays constant" "constant" (role_of ir "vee");
  (* -: a VALUE variable written before read is working, not constant. *)
  let ir =
    wave1b_ir {|    MOVE 7 TO VEE
    COMPUTE WHY = VEE + 1|}
  in
  assert_equal ~msg:"written VALUE is working" "working" (role_of ir "vee");
  (* -: a conditionally written VALUE variable is working, not constant. *)
  let ir =
    wave1b_ir
      {|    IF COND-FLAG = 1
        MOVE 7 TO VEE
    END-IF
    COMPUTE WHY = VEE + 1|}
  in
  assert_equal ~msg:"conditionally written VALUE is working" "working"
    (role_of ir "vee")

let test_wave1b_bytes32_canonical _ =
  let module T = Cabol_midnight.Transcript_repr in
  let atom length =
    `Assoc
      [
        ("tag", `String "atom");
        ("value", `Assoc [ ("tag", `String "bytes"); ("length", `Int length) ]);
      ]
  in
  let leaf bytes = `List (List.map (fun b -> `Int b) bytes) in
  let push leaves atoms =
    `List
      [
        `Assoc
          [
            ( "push",
              `Assoc
                [
                  ("storage", `Bool false);
                  ( "value",
                    `Assoc
                      [
                        ("tag", `String "cell");
                        ( "content",
                          `Assoc
                            [
                              ("value", `List leaves);
                              ("alignment", `List atoms);
                            ] );
                      ] );
                ] );
          ];
      ]
  in
  (* +: 0xff..ff Bytes<32> (>= modulus as a whole) is a valid byte value:
     only its 1+31-byte chunks are field elements, and they are < r. *)
  let big_push = push [ leaf (List.init 32 (fun _ -> 255)) ] [ atom 32 ] in
  (match T.of_json ~ledger_v9:true big_push with
  | Ok _ -> ()
  | Error detail ->
      assert_failure ("Bytes<32> 0xff must pass v9: " ^ detail));
  (* +: a high-MSB hash-like Bytes<32> also passes. *)
  let hash_push =
    push
      [ leaf (List.init 32 (fun i -> if i = 31 then 0xff else i * 3 mod 256)) ]
      [ atom 32 ]
  in
  (match T.of_json ~ledger_v9:true hash_push with
  | Ok _ -> ()
  | Error detail -> assert_failure ("high-MSB Bytes<32> must pass v9: " ^ detail));
  (* -: a true field element >= r is still rejected. *)
  let modulus = Z.of_string Cabol_midnight.Field_policy.modulus in
  assert_invalid_arg ~msg:"field element == modulus rejected"
    (fun () -> T.validate_canonical_field_z modulus);
  (* -: a leaf that does not fit its atom width is still rejected. *)
  let overwide_push = push [ leaf (List.init 33 (fun _ -> 255)) ] [ atom 32 ] in
  (match T.of_json ~ledger_v9:true overwide_push with
  | Ok _ -> assert_failure "33-byte leaf in Bytes<32> must be rejected in v9"
  | Error _ -> ());
  (* reg: chunked encoding round-trips the 0xff Bytes<32> magnitude. *)
  let value : T.aligned_value =
    { leaves = [ List.init 32 (fun _ -> 255) ]; atoms = [ T.Bytes 32 ] }
  in
  let fields = T.value_fields value in
  assert_equal ~msg:"Bytes<32> chunks to two fields" 4 (List.length fields);
  List.iter T.validate_canonical_field_z fields

let test_wave1b_noop_encoding _ =
  let module T = Cabol_midnight.Transcript_repr in
  (* Real ledger-v9 (onchain-vm 4.0.1 ops.rs FieldRepr): Noop{n} is
     exactly n zero fields; n=0 encodes to nothing and is accepted. *)
  assert_equal ~msg:"noop 0 encodes empty" [] (T.encode [ T.Noop 0 ]);
  assert_equal ~msg:"noop 1" [ Z.zero ] (T.encode [ T.Noop 1 ]);
  assert_equal ~msg:"noop 3" [ Z.zero; Z.zero; Z.zero ] (T.encode [ T.Noop 3 ]);
  let big = T.encode [ T.Noop 257 ] in
  assert_equal ~msg:"noop 257 length" 257 (List.length big);
  assert_bool "noop 257 all zero" (List.for_all (Z.equal Z.zero) big);
  assert_equal ~msg:"public_inputs_len counts noop zeros" 5
    (T.public_inputs_len [ T.Noop 5 ]);
  T.check_noop_count 0;
  assert_invalid_arg ~msg:"negative noop rejected"
    (fun () -> T.check_noop_count (-1));
  assert_invalid_arg ~msg:"negative noop encode rejected"
    (fun () -> ignore (T.encode [ T.Noop (-2) ]));
  let noop_json n = `List [ `Assoc [ ("noop", `Int n) ] ] in
  (match T.of_json (noop_json 0) with
  | Ok [ T.Noop 0 ] -> ()
  | _ -> assert_failure "noop 0 parses by default");
  (match T.of_json ~ledger_v9:true (noop_json 0) with
  | Ok [ T.Noop 0 ] -> ()
  | _ -> assert_failure "noop 0 accepted in v9");
  (match T.of_json ~ledger_v9:true (noop_json (-1)) with
  | Error _ -> ()
  | Ok _ -> assert_failure "noop -1 rejected");
  (* R1-7 DoS gate: a 4e9 noop must fail cleanly (arithmetic length,
     no materialization), never OOM. *)
  assert_equal ~msg:"public_inputs_len is arithmetic for giant noop"
    4000000000 (T.public_inputs_len [ T.Noop 4000000000 ]);
  assert_invalid_arg ~msg:"giant noop encode refused"
    (fun () -> ignore (T.encode [ T.Noop 4000000000 ]));
  assert_invalid_arg ~msg:"giant noop v9 validation refused"
    (fun () -> T.validate_transcript_for_ledger_v9 [ T.Noop 4000000000 ]);
  (* R1-C1 exact trigger: repeated in-range noops bypassing the TOTAL
     backstop. Arithmetic length is 65537; direct encode must refuse
     before allocation, while a single max-size noop still encodes. *)
  assert_equal ~msg:"repeated noop arithmetic total" 65537
    (T.public_inputs_len [ T.Noop 65536; T.Noop 1 ]);
  assert_invalid_arg ~msg:"repeated noop total encode refused"
    (fun () -> ignore (T.encode [ T.Noop 65536; T.Noop 1 ]));
  assert_invalid_arg ~msg:"repeated noop total limit refused"
    (fun () -> T.check_public_inputs_limit [ T.Noop 65536; T.Noop 1 ]);
  assert_equal ~msg:"single max noop encodes" 65536
    (List.length (T.encode [ T.Noop 65536 ]));
  (* Default replay path (no ~ledger_v9): the backend replay seam must
     refuse the same program as not field-encodable (vocabulary
     mismatch) instead of materializing 65537 zeros and proceeding. *)
  let module B = Cabol_midnight.Backend in
  let fail_row name code = name ^ ":" ^ code in
  let _, default_failures =
    B.replay_transcript_program_failures ~fail:fail_row ~map_name:"m"
      (Ok [ T.Noop 65536; T.Noop 1 ])
      ~expected_cell:None ~expected_key:None ~expected_claimed:None
  in
  assert_bool "default replay refuses repeated-noop total before allocation"
    (List.exists
       (fun failure ->
         let suffix =
           "official-proof-runner-replay-transcript-ops-vocabulary-mismatch"
         in
         String.length failure >= String.length suffix
         && String.sub failure
              (String.length failure - String.length suffix)
              (String.length suffix)
            = suffix)
       default_failures);
  assert_invalid_arg ~msg:"noop above u32 refused"
    (fun () -> T.check_noop_count 4294967296)

(* R1-2/R1-3 (0.9.2 remediation): OCCURS join must not resurrect the
   declaration VALUE default, SEARCH must snapshot/merge like IF, and
   ADD/SUBTRACT must fold through fold_int_arithmetic (Z + range). *)
let r12_program stmts =
  Printf.sprintf
    {|IDENTIFICATION DIVISION.
CONTRACT-ID. R12-PROBE.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 EX PIC 9(4) VALUE 7.
01 WHY PIC 9(4) VALUE 0.
01 IDX PIC 9(4) VALUE 0.
01 TBL.
   05 NUMS PIC 9(4) OCCURS 3 TIMES VALUE 9.

LINKAGE SECTION.
01 RUN-INPUTS.
   05 COND-FLAG PIC 9.

PROCEDURE DIVISION.
ENTRY-POINT RUN USING COND-FLAG.
    %s
    GOBACK RETURNING WHY.

END CONTRACT R12-PROBE.
|} stmts

let r12_ir stmts =
  let program = parse_source ~filename:"r12.cabol" (r12_program stmts) in
  Cabol_midnight.Midnight_ir.lower_program program

let test_r12_occurs_join _ =
  (* MOVE inside IF must not resurrect declaration VALUE 9 post-IF. *)
  let ir =
    r12_ir
      {|    IF COND-FLAG = 1
        MOVE 1 TO NUMS(1)
    END-IF
    COMPUTE WHY = NUMS(1) + 0|}
  in
  let compact = wave1b_assign_source_compact ir "why" in
  assert_bool
    (Printf.sprintf "post-IF OCCURS read must not fold to declaration 9 \
       (got %s)" compact)
    (not (String.equal compact "9"));
  assert_bool ("post-IF OCCURS read stays runtime (got " ^ compact ^ ")")
    (wave1b_contains compact "nums");
  (* Straight-line MOVE still folds. *)
  let ir =
    r12_ir
      {|    MOVE 1 TO NUMS(1)
    COMPUTE WHY = NUMS(1) + 0|}
  in
  assert_equal ~msg:"straight-line OCCURS MOVE folds" "1"
    (wave1b_assign_source_compact ir "why")

let test_r12_search_arm _ =
  (* SEARCH arm MOVE must not leak a static constant past END-SEARCH. *)
  let ir =
    r12_ir
      {|    SEARCH NUMS VARYING IDX
        AT END
            MOVE 5 TO EX
        WHEN NUMS(IDX) = 6
            MOVE 99 TO EX
    END-SEARCH
    COMPUTE WHY = EX + 1|}
  in
  let compact = wave1b_assign_source_compact ir "why" in
  assert_bool
    (Printf.sprintf "SEARCH arm MOVE must not fold post-SEARCH (got %s)"
       compact)
    (not (String.equal compact "100") && not (String.equal compact "6"));
  assert_bool ("post-SEARCH read stays runtime (got " ^ compact ^ ")")
    (wave1b_contains compact "ex")

let test_r13_add_subtract_overflow _ =
  (* Exact reported trigger: ADD 1 TO a max_int VALUE folds through Z
     and defers to the checked runtime op instead of wrapping. *)
  let ir =
    wave1b_ir
      {|    MOVE 4611686018427387903 TO EX
    ADD 1 TO EX
    COMPUTE WHY = EX + 0|}
  in
  assert_equal ~msg:"ADD overflow lowers without diagnostics" []
    (List.map
       (fun (d : Cabol_midnight.Midnight_ir.diagnostic) ->
         d.Cabol_midnight.Midnight_ir.code)
       ir.Cabol_midnight.Midnight_ir.diagnostics);
  let compact = wave1b_assign_source_compact ir "why" in
  assert_bool
    (Printf.sprintf "ADD max_int+1 must not wrap (got %s)" compact)
    (not (String.equal compact (string_of_int (-4611686018427387904))));
  (* R1-C4 strengthening: the stale pre-ADD constant alone must NOT
     satisfy this pin — only a runtime read of [ex] fed by the ADD is
     deferred arithmetic. The plan render must show the runtime
     ADD expression itself. *)
  assert_bool ("ADD overflow defers to runtime (got " ^ compact ^ ")")
    (wave1b_contains compact "ex"
     && not (String.equal compact "4611686018427387903"));
  let plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_bool "ADD overflow plan emits runtime arithmetic"
    (wave1b_contains plan "(ex + 1)");
  (* SUBTRACT in-range negative result folds exactly like the COMPUTE
     equivalent (Z fold, no wrap): parity, not refusal. *)
  let ir =
    wave1b_ir
      {|    MOVE 0 TO EX
    SUBTRACT 1 FROM EX
    COMPUTE WHY = EX + 0|}
  in
  assert_equal ~msg:"SUBTRACT 0-1 parity with COMPUTE" "-1"
    (wave1b_assign_source_compact ir "why");
  (* In-range ADD still folds (parity with COMPUTE). *)
  let ir =
    wave1b_ir
      {|    MOVE 41 TO EX
    ADD 1 TO EX
    COMPUTE WHY = EX + 0|}
  in
  assert_equal ~msg:"in-range ADD folds" "42"
    (wave1b_assign_source_compact ir "why")

(* R1-C4 exact trigger: ADD 1 TO NUMS(1) with NUMS(1) = 2^62-1 must
   exit cleanly (no MIDNIGHT-ARRAY-001 hard reject), matching the
   scalar equivalent above, via checked runtime arithmetic. *)
let test_r13_occurs_overflow_deferred _ =
  let ir =
    r12_ir
      {|    MOVE 4611686018427387903 TO NUMS(1)
    ADD 1 TO NUMS(1)
    COMPUTE WHY = NUMS(1) + 0|}
  in
  assert_equal ~msg:"OCCURS ADD overflow lowers without diagnostics" []
    (List.map
       (fun (d : Cabol_midnight.Midnight_ir.diagnostic) ->
         d.Cabol_midnight.Midnight_ir.code)
       ir.Cabol_midnight.Midnight_ir.diagnostics);
  let compact = wave1b_assign_source_compact ir "why" in
  assert_bool
    (Printf.sprintf "OCCURS ADD max_int+1 must not wrap (got %s)" compact)
    (not (String.equal compact (string_of_int (-4611686018427387904))));
  assert_bool
    ("OCCURS ADD overflow must not fold to the stale pre-ADD constant (got "
     ^ compact ^ ")")
    (not (String.equal compact "4611686018427387903"));
  let plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_bool "OCCURS ADD overflow plan emits runtime arithmetic"
    (wave1b_contains plan "+ 1");
  assert_bool "OCCURS ADD overflow plan keeps the max_int operand"
    (wave1b_contains plan "4611686018427387903");
  (* SUBTRACT overflow (min_int - 1) defers the same way. *)
  let ir =
    r12_ir
      {|    MOVE -4611686018427387903 TO NUMS(1)
    SUBTRACT 2 FROM NUMS(1)
    COMPUTE WHY = NUMS(1) + 0|}
  in
  assert_equal ~msg:"OCCURS SUBTRACT overflow lowers without diagnostics" []
    (List.map
       (fun (d : Cabol_midnight.Midnight_ir.diagnostic) ->
         d.Cabol_midnight.Midnight_ir.code)
       ir.Cabol_midnight.Midnight_ir.diagnostics);
  let plan = Cabol_midnight.Direct_zkir_plan.render ir in
  assert_bool "OCCURS SUBTRACT overflow plan emits runtime arithmetic"
    (wave1b_contains plan "- 2")

let suite =
  "midnight-zkir-v3-ledger-v9"
  >::: [
        "supported-sets" >:: test_supported_sets;
        "eras" >:: test_eras;
        "era-compatibility" >:: test_era_compatibility;
        "era-tags" >:: test_era_tags;
        "reconciled-observation" >:: test_reconciled_observation;
        "v8-profile-defaults" >:: test_v8_profile_defaults;
        "v9-profile-fixture" >:: test_v9_profile_fixture;
        "package-era-coupling" >:: test_package_era_coupling;
        "pin-consistency" >:: test_pin_consistency;
        "resolve-gating" >:: test_resolve_gating;
        "product-cli-version-flags" >:: test_product_cli_version_flags;
        "field-framing" >:: test_field_framing;
        "v3-ir-types" >:: test_v3_ir_types;
        "control-flow-refusals" >:: test_control_flow_refusals;
        "ir-major-env" >:: test_ir_major_env;
        "unified-selection" >:: test_unified_selection;
        "v3-formatting" >:: test_v3_formatting;
        "v3-envelope" >:: test_v3_envelope;
        "v3-post-message-inputs" >:: test_v3_post_message_inputs;
        "v3-ssa-on-board" >:: test_v3_ssa_on_board;
        "v3-ssa-validator-unit" >:: test_v3_ssa_validator_unit;
        "v3-fusion-unit" >:: test_v3_fusion_unit;
        "v3-fusion-order-on-board" >:: test_v3_fusion_order_on_board;
        "v3-transform-golden" >:: test_v3_transform_golden;
        "v3-schema-tags" >:: test_v3_schema_tags;
        "byte-identity" >:: test_byte_identity;
        "legacy-manifest-pins" >:: test_legacy_manifest_pins;
        "v3-filenames" >:: test_v3_filenames;
        "legacy-cli-fail-closed" >:: test_legacy_cli_fail_closed;
        "legacy-cli-version-flags" >:: test_legacy_cli_version_flags;
        "frontend-cli-version-flags" >:: test_frontend_cli_version_flags;
        "toolchain-ir-major-v9-profile"
        >:: test_toolchain_ir_major_v9_profile;
        "production-replay-ledger-v9" >:: test_production_replay_ledger_v9;
        "v9-map-key-gate" >:: test_v9_map_key_gate;
        "noop-rejection" >:: test_noop_rejection;
        "canonical-field" >:: test_canonical_field;
        "public-inputs-backstop" >:: test_public_inputs_backstop;
        "array-type-bound" >:: test_array_type_bound;
        "transcript-v9-of-json" >:: test_transcript_v9_of_json;
        "backend-v9-replay" >:: test_backend_v9_replay;
        "v9-transcript-tags" >:: test_v9_transcript_tags;
        "value-only-commitment" >:: test_value_only_commitment;
        "valid-transcripts-v8-v9" >:: test_valid_transcripts_v8_v9;
        "v3-binary-authentic" >:: test_v3_binary_authentic;
        "v3-lifecycle-2x-fail-closed" >:: test_v3_lifecycle_2x_fail_closed;
        "v3-lifecycle-3x-keygen" >:: test_v3_lifecycle_3x_keygen;
        "wave1b-conditional-static-leak" >:: test_wave1b_conditional_static_leak;
        "wave1b-fold-overflow" >:: test_wave1b_fold_overflow;
        "wave1b-value-clause-staleness" >:: test_wave1b_value_clause_staleness;
        "wave1b-bytes32-canonical" >:: test_wave1b_bytes32_canonical;
        "wave1b-noop-encoding" >:: test_wave1b_noop_encoding;
        "r12-occurs-join" >:: test_r12_occurs_join;
        "r12-search-arm" >:: test_r12_search_arm;
        "r13-add-subtract-overflow" >:: test_r13_add_subtract_overflow;
        "r13-occurs-overflow-deferred" >:: test_r13_occurs_overflow_deferred;
      ]

let () = run_test_tt_main suite
