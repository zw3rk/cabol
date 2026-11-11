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
    [ "2.0"; "2.1"; "2.1.0"; "3.0"; "3.0.0"; "3.1"; "3.1.0" ];
  List.iter
    (fun v ->
      assert_bool ("ledger supported: " ^ v) (O.is_supported_ledger_version v))
    [ "8.0.3"; "8.1.0"; "8.1.2"; "8.1.3"; "9.1.0"; "9.1.0.0"; "9.1.0.1" ];
  assert_bool "stale 2.2.0 is not a supported zkir"
    (not (O.is_supported_zkir_version "2.2.0"));
  assert_bool "9.9.9 is not a supported ledger"
    (not (O.is_supported_ledger_version "9.9.9"));
  assert_equal [ "2.0"; "2.1"; "2.1.0"; "3.0"; "3.0.0"; "3.1"; "3.1.0" ]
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
  zkir (Some O.V2_ledger8) [ "2.0"; "2.1"; "2.1.0" ];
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
      assert_equal ~msg:"v9 ir_major" 3 profile.T.ir_major;
      assert_equal ~msg:"v9 ir_minor" 1 profile.T.ir_minor;
      assert_equal ~msg:"v9 zkir" "3.1.0" profile.T.zkir_version;
      assert_equal ~msg:"v9 ledger" "9.1.0.1" profile.T.ledger_version;
      assert_equal ~msg:"v9 runtime" "9.0.0" profile.T.runtime.T.proof_server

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

let with_temp_tool f =
  let dir = Filename.get_temp_dir_name () in
  let path =
    Filename.concat dir
      (Printf.sprintf "wp6_zkir_%d_%d" (Unix.getpid ()) (Random.bits ()))
  in
  let oc = open_out_bin path in
  output_string oc "#!/bin/sh\nprintf 'midnight-zkir 2.1.0\\n'\n";
  close_out oc;
  Unix.chmod path 0o700;
  Fun.protect
    ~finally:(fun () -> (try Sys.remove path with Sys_error _ -> ()))
    (fun () ->
      match Cabol_midnight.Direct_toolchain.file_sha256 path with
      | Error e -> assert_failure ("sha256: " ^ e.Cabol_midnight.Direct_toolchain.detail)
      | Ok digest -> f path digest)

let resolve_with ~cli profile =
  let module T = Cabol_midnight.Direct_toolchain in
  with_temp_tool (fun tool digest ->
      let installed = { T.zkir_path = tool; T.zkir_sha256 = digest } in
      T.resolve ~cli ~installed profile)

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
  assert_equal "Scalar<BLS12-381>" (M.zkir_v3_type_to_string M.V3Native);
  assert_equal "Bool" (M.zkir_v3_type_to_string M.V3Bool);
  assert_equal "Byte" (M.zkir_v3_type_to_string M.V3Byte);
  assert_equal "Bytes<32>" (M.zkir_v3_type_to_string (M.V3Bytes 32));
  assert_equal "Point<JubJub>" (M.zkir_v3_type_to_string M.V3JubjubPoint);
  assert_equal "Scalar<K256>" (M.zkir_v3_type_to_string M.V3K256Scalar);
  assert_equal "Base<R1>" (M.zkir_v3_type_to_string M.V3R1Base);
  assert_equal "Point<Curve25519>"
    (M.zkir_v3_type_to_string M.V3Curve25519Point);
  assert_equal 1 (M.zkir_v3_encoded_len M.V3Native);
  assert_equal 1 (M.zkir_v3_encoded_len M.V3Bool);
  assert_equal 1 (M.zkir_v3_encoded_len M.V3Byte);
  assert_equal 2 (M.zkir_v3_encoded_len (M.V3Bytes 32));
  assert_equal 1 (M.zkir_v3_encoded_len (M.V3Bytes 8));
  assert_equal 2 (M.zkir_v3_encoded_len (M.V3Bytes 62));
  assert_equal 1 (M.zkir_v3_encoded_len M.V3JubjubScalar);
  assert_equal 2 (M.zkir_v3_encoded_len M.V3JubjubPoint);
  assert_equal 4 (M.zkir_v3_encoded_len M.V3K256Base);
  assert_equal 5 (M.zkir_v3_encoded_len M.V3Curve25519Point);
  assert_equal (Some M.V3Native) (M.zkir_v3_type_of_compact_type "Field");
  assert_equal (Some M.V3Bool) (M.zkir_v3_type_of_compact_type "Boolean");
  assert_equal (Some (M.V3Bytes 32)) (M.zkir_v3_type_of_compact_type "Bytes<32>");
  assert_equal None (M.zkir_v3_type_of_compact_type "Vector<Field>");
  assert_equal (`String "Bytes<32>")
    (M.zkir_v3_serde_json (M.V3Bytes 32));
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
  bad "Map<Bytes<32>, Field>"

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

let v3_instruction_opcodes =
  [
    "add"; "mul"; "neg"; "inv"; "not"; "test_eq"; "less_than"; "cond_select";
    "copy"; "assert"; "constrain_eq"; "constrain_to_boolean"; "constrain_bits";
    "div_mod_power_of_two"; "reconstitute_field"; "encode"; "transient_hash";
    "persistent_hash"; "keccak256"; "sha512"; "and"; "or"; "xor"; "slice";
    "nth"; "concat"; "reverse"; "load_constant"; "to_bytes"; "from_bytes";
    "public_input"; "private_input"; "impact"; "output";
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

let test_ir_major_env _ =
  let module E = Cabol_midnight.Direct_zkir_emit in
  clear_version_env (fun () ->
      assert_equal ~msg:"default major" 2 (E.ir_major_version_from_env ()));
  with_env [ ("CABOL_MIDNIGHT_IR_MAJOR", "3") ] (fun () ->
      assert_equal ~msg:"ir_major=3" 3 (E.ir_major_version_from_env ()));
  with_env [ ("CABOL_MIDNIGHT_ZKIR_VERSION", "3.1.0") ] (fun () ->
      assert_equal ~msg:"zkir 3.1 selects 3" 3 (E.ir_major_version_from_env ()));
  with_env
    [
      ("CABOL_MIDNIGHT_IR_MAJOR", "3");
      ("CABOL_MIDNIGHT_ZKIR_VERSION", "2.1.0");
    ]
    (fun () ->
      assert_equal ~msg:"zkir version wins" 2 (E.ir_major_version_from_env ()));
  with_env [ ("CABOL_MIDNIGHT_IR_MAJOR", "4") ] (fun () ->
      assert_raises ~msg:"ir_major=4 fails closed" (Invalid_argument "Unsupported CABOL_MIDNIGHT_IR_MAJOR (want 2 or 3)")
        (fun () -> ignore (E.ir_major_version_from_env ())));
  with_env [ ("CABOL_MIDNIGHT_ZKIR_VERSION", "9.9.9") ] (fun () ->
      assert_raises ~msg:"unknown zkir fails closed"
        (Invalid_argument "Unsupported CABOL_MIDNIGHT_ZKIR_VERSION")
        (fun () -> ignore (E.ir_major_version_from_env ())));
  assert_equal "2.1" (E.ir_source_version_string 2 1);
  assert_equal "3.0" (E.ir_source_version_string 3 0);
  assert_equal "3.1" (E.ir_source_version_string 3 1)

let test_v3_formatting _ =
  let module E = Cabol_midnight.Direct_zkir_emit in
  assert_equal "%v0" (E.v3_ssa 0);
  assert_equal "%v12" (E.v3_ssa 12);
  assert_equal "0x01" (E.v3_canonical_imm "01");
  assert_equal "0x01" (E.v3_canonical_imm "0100");
  assert_equal "0x00" (E.v3_canonical_imm "00");
  assert_equal "-0x01" (E.v3_canonical_imm "-01");
  assert_equal "0xab" (E.v3_canonical_imm "AB")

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
      assert_bool "v3 minor 0|1" (minor = `Int 0 || minor = `Int 1)
  | _ -> assert_failure "v3 version envelope");
  assert_equal (`Bool true) (json_field "do_communications_commitment" candidate);
  (match List.assoc_opt "num_inputs" (json_assoc candidate) with
  | Some _ -> assert_failure "v3 must not carry positional num_inputs"
  | None -> ());
  let inputs = json_field "inputs" candidate |> json_list in
  assert_bool "v3 inputs nonempty" (inputs <> []);
  List.iteri
    (fun index input ->
      let name = json_field "name" input |> json_string in
      assert_equal (Printf.sprintf "%%in%d" index) name;
      assert_equal "Scalar<BLS12-381>" (json_field "type" input |> json_string))
    inputs;
  let outputs = json_field "outputs" candidate |> json_list in
  assert_bool "v3 outputs nonempty" (outputs <> []);
  let instructions = json_field "instructions" candidate |> json_list in
  assert_bool "v3 instructions nonempty" (instructions <> []);
  List.iter
    (fun instruction ->
      let op = json_field "op" instruction |> json_string in
      assert_bool
        ("v3 opcode supported: " ^ op)
        (List.mem op v3_instruction_opcodes);
      (match List.assoc_opt "imm" (json_assoc instruction) with
      | Some imm -> assert_bool "v3 imm canonical hex" (is_canonical_v3_imm imm)
      | None -> ());
      List.iter
        (fun key ->
          match List.assoc_opt key (json_assoc instruction) with
          | Some (`Int _) ->
              assert_failure ("v3 " ^ op ^ "." ^ key ^ " must be %-prefixed")
          | _ -> ())
        [ "var"; "a"; "b"; "bit"; "cond"; "guard" ])
    instructions;
  let ops =
    List.map
      (fun instruction -> json_field "op" instruction |> json_string)
      instructions
  in
  assert_bool "no declare_pub_input in v3" (not (List.mem "declare_pub_input" ops));
  assert_bool "no pi_skip in v3" (not (List.mem "pi_skip" ops));
  (* Fused impact appears exactly when the v2 path declares transcript inputs. *)
  let text2 = E.official_text_json ~ir_major:2 ir in
  let row2 = ready_v3_candidate_row (circuits_of_text text2) in
  let candidate2 =
    match json_field "officialIrSourceJsonCandidate" row2 with
    | `Null -> assert_failure "ready v2 candidate must carry JSON"
    | json -> json
  in
  let ops2 =
    List.map
      (fun instruction -> json_field "op" instruction |> json_string)
      (json_field "instructions" candidate2 |> json_list)
  in
  if List.mem "declare_pub_input" ops2 || List.mem "pi_skip" ops2 then
    assert_bool "v3 fuses impact" (List.mem "impact" ops)
  else assert_bool "v3 has no stray impact" (not (List.mem "impact" ops));
  (* Multi-value output matches the circuit signature. *)
  let outputs2 =
    List.filter (fun i -> json_field "op" i |> json_string = "output")
      (json_field "instructions" candidate2 |> json_list)
  in
  let outputs3 =
    List.filter (fun i -> json_field "op" i |> json_string = "output") instructions
  in
  assert_equal (List.length outputs2) (List.length outputs3);
  assert_equal (List.length instructions)
    (json_int (`Int (List.length instructions)));
  let text3 =
    match json_field "officialIrSourceJsonCandidateText" row with
    | `String text -> text
    | _ -> assert_failure "ready v3 candidate must carry text"
  in
  if List.mem "impact" ops then
    assert_contains "v3 text fuses impact" "impact" text3
  else assert_not_contains "v3 text has no impact" "impact" text3;
  List.iter
    (fun instruction ->
      match List.assoc_opt "vals" (json_assoc instruction) with
      | Some (`List vals) ->
          assert_bool "output vals nonempty" (vals <> []);
          List.iter
            (fun v -> assert_bool "output val is SSA" (is_v3_var v))
            vals
      | _ -> assert_failure "v3 output carries vals")
    outputs3

let test_v3_transform_golden _ =
  let module E = Cabol_midnight.Direct_zkir_emit in
  let golden =
    Yojson.Safe.from_file
      (project_file "test/golden/midnight/zkir_v3/instructions.json")
  in
  let v2 = json_field "v2" golden |> json_list in
  let expected = json_field "v3" golden |> json_list in
  let actual = E.v3_instructions_of_v2 v2 in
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
    (json_field "communicationCommitmentInputOrder" map)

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
      assert_equal ~msg:"candidate files byte-identical" default_files explicit_files)

(* ------------------------------------------------------------------ *)
(* WP5: ledger-v9 transcript conformance                               *)
(* ------------------------------------------------------------------ *)

let test_noop_rejection _ =
  let module T = Cabol_midnight.Transcript_repr in
  (match
    (try
       T.check_noop_count 0;
       None
     with Invalid_argument detail -> Some detail)
   with
  | None -> assert_failure "noop 0 must be rejected as non-normalized"
  | Some _ -> ());
  T.check_noop_count 1;
  T.check_noop_count 16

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

let test_control_flow_refusals _ =
  (* Lane 44 r7 / Fable note #5: explicit non-goals, deterministically refused. *)
  assert_refusal "PERFORM TIMES" "PERFORM 3 TIMES\n        MOVE 1 TO COUNTER\n    END-PERFORM." "MIDNIGHT-PERFORM-011";
  assert_refusal "WITH TEST AFTER"
    "PERFORM WITH TEST AFTER UNTIL COUNTER IS GREATER THAN LIMIT-VALUE\n        ADD 1 TO COUNTER\n    END-PERFORM."
    "MIDNIGHT-PERFORM-012";
  assert_refusal "EXIT PERFORM CYCLE"
    "PERFORM VARYING COUNTER FROM 1 BY 1 UNTIL COUNTER IS GREATER THAN LIMIT-VALUE\n        EXIT PERFORM CYCLE\n    END-PERFORM."
    "MIDNIGHT-PERFORM-013"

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
        "pin-consistency" >:: test_pin_consistency;
        "resolve-gating" >:: test_resolve_gating;
        "product-cli-version-flags" >:: test_product_cli_version_flags;
        "field-framing" >:: test_field_framing;
        "v3-ir-types" >:: test_v3_ir_types;
        "control-flow-refusals" >:: test_control_flow_refusals;
        "ir-major-env" >:: test_ir_major_env;
        "v3-formatting" >:: test_v3_formatting;
        "v3-envelope" >:: test_v3_envelope;
        "v3-transform-golden" >:: test_v3_transform_golden;
        "v3-schema-tags" >:: test_v3_schema_tags;
        "byte-identity" >:: test_byte_identity;
        "noop-rejection" >:: test_noop_rejection;
        "canonical-field" >:: test_canonical_field;
        "public-inputs-backstop" >:: test_public_inputs_backstop;
        "array-type-bound" >:: test_array_type_bound;
        "v9-transcript-tags" >:: test_v9_transcript_tags;
        "value-only-commitment" >:: test_value_only_commitment;
        "valid-transcripts-v8-v9" >:: test_valid_transcripts_v8_v9;
      ]

let () = run_test_tt_main suite
