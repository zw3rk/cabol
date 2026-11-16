(* Residual-closure 2026-10-05 stage R4 wave 1, lane A (R4P1A): the adabasic
   sanctioned PARAMETER section (ABA-35) on the SUB-PARAM-1 seam. Value-level
   tests through the real compiler — no structural smoke:

   - applied-instance semantics: the deployment sidecar's values are the
     instance's constants. One compiled instance (Owner=owner-k1,
     Floor=1000) accepts owner-k1 signing at validity lower 2000 and
     rejects an intruder; a second deployment (Owner=owner-k2, Floor=9000)
     REVERSES both verdicts at the same transaction — the sidecar value
     provably changes the verdict through the APPLIED artifact, and the
     hash changes with it (hash-after-apply).
   - determinism: same (source, sidecar) → byte-identical uplc_text, equal
     build fingerprint, equal params digest across runs.
   - the audit form: a declared-but-unvalued section compiles to the full
     curried form under the backend's BE-PARAM-AUDIT warning, is stamped
     Params_audit, and does NOT accept (never deployable, never a fake
     accept).
   - the SUB-PARAM-1 name/data laws surface as located BE-PARAM-* codes
     through the compile invocation: unknown / out-of-order / duplicate
     names (BE-PARAM-NAME, located in the sidecar), count mismatch
     (BE-PARAM-ARITY), non-Data hex (BE-PARAM-DATA), malformed JSON
     (BE-PARAM-SIDECAR), unreadable sidecar (ABAS-PARAM-SIDECAR-IO), a
     sidecar with nothing to bind (BE-PARAM-ARITY), and the backend
     binder-order law (BE-PARAM-BINDER) through the route.
   - spelling refusals: a reserved generated-name parameter (ABAS-E2307)
     and a parameter type outside the decode surface (ABAS-CTX-CORE,
     located at the PARAMETER line); the pre-lock prefix form and mid-body
     PARAMETER lines keep their parse refusals (QR-A pin); the factory
     routes keep binding from policy flags (unchanged compile; a sidecar
     there is ABAS-PARAM-SIDECAR-SCOPE). *)

open OUnit2

module Canonical = Cabol_adabasic.Adabasic_canonical_cli
module Syntax = Cabol_adabasic.Syntax
module Ctx_route = Cabol_adabasic.Basic_context_residual
module Diagnostic = Cabol_backend.Diagnostic
module Compile = Cabol_backend.Compile
module Artifacts = Cabol_backend.Backend_artifacts
module Config = Cabol_backend.Backend_config
module Eval = Cabol_backend.Eval_reference
module P = Cabol_common.Plutus_v3
module U = Cabol_uplc.Uplc_ast
module Sc = Cabol_kernel.Sc_fixture
module Data_cbor = Cabol_kernel.Plutus_data_cbor

(* ------------------------------------------------------------------ *)
(* The spelled validator: two parameters consumed by two REQUIRE legs.  *)

let source =
  "CONTRACT R4P1AParams\n\
   TARGET PlutusV3\n\
   TYPE VestingParam AS RECORD\n\
  \  Beneficiary AS PaymentKeyHash\n\
  \  Deadline AS PosixTime\n\
   END TYPE\n\
   VALIDATOR Claim\n\
  \  SPENDING CONTEXT Ctx\n\
  \  PARAMETER Owner AS PaymentKeyHash\n\
  \  PARAMETER Floor AS PosixTime\n\
  \  WITH DATUM AS VestingParam\n\
  \    REQUIRE TRANSACTION_SIGNED_BY(Owner)\n\
  \    REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(Floor)\n\
  \    ACCEPT\n\
  \  END WITH\n\
   END VALIDATOR\n\
   END CONTRACT\n"

(* The parameter-less source for the sidecar-with-nothing-to-bind refusal. *)
let source_no_params =
  "CONTRACT R4P1ANoParams\n\
   TARGET PlutusV3\n\
   VALIDATOR Claim\n\
  \  SPENDING CONTEXT Ctx\n\
  \  ACCEPT\n\
   END VALIDATOR\n\
   END CONTRACT\n"

(* The pre-existing factory shape (parameters, no CONTEXT line): its values
   come from the contract policy flags, not the sidecar — unchanged. *)
let source_factory =
  "CONTRACT R4P1AFactory\n\
   TARGET Cardano.PlutusV3\n\
   VALIDATOR Only SPENDING\n\
   PARAMETER TxValidityLower AS PosixTime\n\
   REQUIRE VALIDITY_STARTS_AT_OR_AFTER(TxValidityLower, 1000)\n\
   ACCEPT\n\
   END VALIDATOR\n\
   END CONTRACT\n"

(* ------------------------------------------------------------------ *)
(* Sidecar hex values, each self-checked against the real decoder.      *)

(* Owner keys are 28-byte PaymentKeyHash values (ruling of 2026-10-13:
   a PaymentKeyHash parameter takes exactly 28 bytes). *)
let key_k1 = "owner-k1" ^ String.make 20 '.'
let key_k2 = "owner-k2" ^ String.make 20 '.'

let hex_of_string str =
  String.concat ""
    (List.init (String.length str) (fun i ->
         Printf.sprintf "%02x" (Char.code str.[i])))

let cbor_bytes28 str = "581c" ^ hex_of_string str
let hex_owner_k1 = cbor_bytes28 key_k1 (* B 28 bytes *)
let hex_owner_k2 = cbor_bytes28 key_k2
let hex_floor_1000 = "1903e8" (* I 1000 *)
let hex_floor_9000 = "192328" (* I 9000 *)

let () =
  List.iter
    (fun (what, hex) ->
      match Data_cbor.decode_hex hex with
      | Ok _ -> ()
      | Error e ->
          failwith (Printf.sprintf "test sidecar hex %s is invalid: %s" what
                       (Data_cbor.error_to_string e)))
    [ ("owner-k1", hex_owner_k1); ("owner-k2", hex_owner_k2);
      ("floor-1000", hex_floor_1000); ("floor-9000", hex_floor_9000) ]

let sidecar_text entries =
  "{\n  \"params\": ["
  ^ String.concat
      ",\n    "
      (List.map
         (fun (name, hex) ->
           Printf.sprintf "{\n      \"name\": \"%s\",\n      \"data\": \"%s\"\n    }"
             name hex)
         entries)
  ^ "\n  ]\n}"

let temp_sidecar ?(name = "r4p1a-sidecar") entries =
  let path = Filename.temp_file name ".json" in
  let oc = open_out_bin path in
  output_string oc (sidecar_text entries);
  close_out oc;
  path

let artifacts_of outcome =
  match outcome.Compile.artifacts with
  | Some artifacts
    when not (Diagnostic.has_error outcome.Compile.diagnostics) ->
      artifacts
  | _ ->
      let rendered =
        String.concat "\n"
          (List.map Diagnostic.to_string outcome.Compile.diagnostics)
      in
      failwith ("sidecar compile did not produce an artifact:\n" ^ rendered)

(* Ruling 25: applied-instance shape pins the O1 lowering. *)
let compile_with script_params_path src =
  Canonical.compile_source_with
    ~requested_optimization:Cabol_common.Optimization_level.O1
    ?script_params_path ~filename:"r4p1a_params.abas" src

let deploy entries =
  artifacts_of
    (compile_with (Some (temp_sidecar entries)) source)

let has_code diagnostics code =
  List.exists (fun (d : Diagnostic.t) -> d.Diagnostic.code = code) diagnostics

let first_diagnostic diagnostics =
  match diagnostics with
  | d :: _ -> d
  | [] -> failwith "expected at least one diagnostic"

let contains ~needle text =
  let needle_length = String.length needle in
  let rec loop index =
    index + needle_length <= String.length text
    && (String.sub text index needle_length = needle || loop (index + 1))
  in
  loop 0

(* ------------------------------------------------------------------ *)
(* Concrete ScriptContext Data (the teaching spending fixture).         *)

let d_b s = U.B (Bytes.of_string s)
let d_i n = U.I (Z.of_int n)
let d_constr tag fields = U.Constr (Z.of_int tag, fields)

(* VestingParam = Constr 0 [beneficiary : bytes; deadline : int]. *)
let datum ~beneficiary ~deadline = d_constr 0 [ d_b beneficiary; d_i deadline ]

let spending_script_info d =
  d_constr P.ScriptInfo.spending_tag
    [ d_constr 0 [ d_b (String.make 32 't'); d_i 0 ]; d_constr 0 [ d ] ]

let base_context ~signatories ~validity_lower =
  Sc.to_script_context_data ~signatories ~validity_lower
    (Sc.Spending
       { tx_id = "r4p1a-tx-id";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 0;
         lovelace_have = 0;
         lovelace_need = 0;
         datum_beneficiary = "" })

let with_datum d ctx =
  match ctx with
  | U.Constr (tag, [ txinfo; redeemer; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; spending_script_info d ])
  | _ -> assert_failure "fixture context shape"

let eval_ctx ~signer ~validity_lower =
  with_datum (datum ~beneficiary:"datum-beneficiary" ~deadline:0)
    (base_context ~signatories:[ signer ] ~validity_lower)

let accepted artifacts ctx =
  Eval.is_unit_success (Eval.evaluate_validator_with_data artifacts ctx)

(* ------------------------------------------------------------------ *)
(* 1. Applied-instance semantics: the sidecar value changes the verdict. *)

let test_applied_instance_owner_sidecar_changes_the_verdict _ =
  let deployment_a = deploy [ ("Owner", hex_owner_k1); ("Floor", hex_floor_1000) ] in
  let deployment_b = deploy [ ("Owner", hex_owner_k2); ("Floor", hex_floor_9000) ] in
  (* Deployment A (Owner = owner-k1): the owner's signature accepts, an
     intruder's rejects — same artifact, only the transaction varies. *)
  assert_bool "A: owner-k1 signs at 2000 → accept"
    (accepted deployment_a (eval_ctx ~signer:key_k1 ~validity_lower:2000));
  assert_bool "A: intruder at 2000 → reject"
    (not (accepted deployment_a (eval_ctx ~signer:"intruder" ~validity_lower:2000)));
  (* Deployment B (Owner = owner-k2) REVERSES both verdicts at the SAME
     transactions: the sidecar value is the instance's constant. *)
  assert_bool "B: owner-k1 signs at 2000 → reject"
    (not (accepted deployment_b (eval_ctx ~signer:key_k1 ~validity_lower:2000)));
  assert_bool "B: owner-k2 signs at 9500 → accept"
    (accepted deployment_b (eval_ctx ~signer:key_k2 ~validity_lower:9500))

let test_applied_instance_floor_sidecar_changes_the_verdict _ =
  let deployment_early = deploy [ ("Owner", hex_owner_k1); ("Floor", hex_floor_1000) ] in
  let deployment_late = deploy [ ("Owner", hex_owner_k1); ("Floor", hex_floor_9000) ] in
  (* validity_start >= Floor (the leg's contract): the SAME transaction
     (lower 2000) clears Floor=1000 but not Floor=9000 — the deadline
     parameter rides the sidecar, not the source, not the transaction. *)
  assert_bool "Floor=1000, lower 2000 → accept"
    (accepted deployment_early (eval_ctx ~signer:key_k1 ~validity_lower:2000));
  assert_bool "Floor=9000, lower 2000 → reject"
    (not
       (accepted deployment_late (eval_ctx ~signer:key_k1 ~validity_lower:2000)));
  assert_bool "Floor=9000, lower 9500 → accept"
    (accepted deployment_late (eval_ctx ~signer:key_k1 ~validity_lower:9500))

(* 2. The applied instance is the deployable artifact. *)

let test_applied_instance_is_leading_ctx_only _ =
  let artifacts =
    deploy [ ("Owner", hex_owner_k1); ("Floor", hex_floor_1000) ]
  in
  (* One leading binder remains, it is the context. *)
  assert_bool "instance opens (program 1.1.0 (lam ctx"
    (contains ~needle:"(program 1.1.0 (lam ctx" artifacts.Artifacts.uplc_text);
  (match artifacts.Artifacts.script_params_info with
   | Some info ->
       assert_equal ~msg:"params mode" Artifacts.Params_applied info.Artifacts.params_mode;
       assert_equal ~msg:"params names" [ "Owner"; "Floor" ] info.Artifacts.params_names
   | None -> assert_failure "applied compile must stamp script_params_info")

let test_determinism_same_sidecar_byte_identical _ =
  let entries = [ ("Owner", hex_owner_k1); ("Floor", hex_floor_1000) ] in
  let first =
    artifacts_of
      (compile_with (Some (temp_sidecar ~name:"r4p1a-det1" entries)) source)
  in
  let second =
    artifacts_of
      (compile_with (Some (temp_sidecar ~name:"r4p1a-det2" entries)) source)
  in
  assert_equal ~msg:"same sidecar: byte-identical uplc_text" first.Artifacts.uplc_text
    second.Artifacts.uplc_text;
  assert_equal ~msg:"same sidecar: equal deployment hash"
    first.Artifacts.build_fingerprint second.Artifacts.build_fingerprint;
  (match (first.Artifacts.script_params_info, second.Artifacts.script_params_info) with
   | Some a, Some b ->
       assert_equal ~msg:"same sidecar: equal params digest" a.Artifacts.params_digest
         b.Artifacts.params_digest
   | _ -> assert_failure "both compiles must stamp params info")

let test_hash_after_apply_distinguishes_instances _ =
  let first =
    deploy [ ("Owner", hex_owner_k1); ("Floor", hex_floor_1000) ]
  in
  let second =
    deploy [ ("Owner", hex_owner_k2); ("Floor", hex_floor_9000) ]
  in
  assert_bool "different sidecars: different deployment hash"
    (first.Artifacts.build_fingerprint <> second.Artifacts.build_fingerprint);
  (match (first.Artifacts.script_params_info, second.Artifacts.script_params_info) with
   | Some a, Some b ->
       assert_bool "different sidecars: different params digest"
         (a.Artifacts.params_digest <> b.Artifacts.params_digest)
   | _ -> assert_failure "both compiles must stamp params info")

(* 3. The audit form: declared-unvalued keeps the curried form, warns, and
      is never an accept. *)

let test_audit_form_warns_and_stays_curried _ =
  let outcome = compile_with None source in
  assert_bool "audit compile produced an artifact"
    (outcome.Compile.artifacts <> None);
  assert_bool "BE-PARAM-AUDIT warning present"
    (has_code outcome.Compile.diagnostics "BE-PARAM-AUDIT");
  let artifacts = artifacts_of outcome in
  assert_bool "audit form keeps the declared binders leading"
    (contains ~needle:"(lam Owner" artifacts.Artifacts.uplc_text);
  (match artifacts.Artifacts.script_params_info with
   | Some info ->
       assert_equal ~msg:"params mode" Artifacts.Params_audit info.Artifacts.params_mode
   | None -> assert_failure "audit compile must stamp params info");
  (* The audit form is not deployable: under the reference evaluator it is
     never an accept (a bare applied context cannot satisfy a curried
     validator). *)
  assert_bool "audit form does not accept"
    (not
       (accepted artifacts
          (eval_ctx ~signer:key_k1 ~validity_lower:2000)))

(* 4. The sidecar laws surface as located BE-PARAM-* codes. *)

let assert_refusal ~code ?(needle = None) outcome =
  assert_bool (Printf.sprintf "%s refusal has no artifact" code)
    (outcome.Compile.artifacts = None);
  assert_bool
    (Printf.sprintf "%s refusal expected; got: %s" code
       (String.concat "; "
          (List.map Diagnostic.to_string outcome.Compile.diagnostics)))
    (has_code outcome.Compile.diagnostics code);
  match needle with
  | Some text ->
      assert_bool
        (Printf.sprintf "%s message must name %s" code text)
        (List.exists
           (fun (d : Diagnostic.t) -> contains ~needle:text d.Diagnostic.message)
           outcome.Compile.diagnostics)
  | None -> ()

let test_sidecar_unknown_name_located _ =
  let path = temp_sidecar [ ("Owne", hex_owner_k1); ("Floor", hex_floor_1000) ] in
  let outcome = compile_with (Some path) source in
  assert_refusal ~code:"BE-PARAM-NAME" ~needle:(Some "Owne") outcome;
  (* Located in the sidecar file. *)
  let d = first_diagnostic outcome.Compile.diagnostics in
  (match d.Diagnostic.primary with
   | Some loc -> assert_equal ~msg:"located in the sidecar file" path loc.Diagnostic.filename
   | None -> assert_failure "sidecar refusal must be located")

let test_sidecar_out_of_order_names_located _ =
  let path = temp_sidecar [ ("Floor", hex_floor_1000); ("Owner", hex_owner_k1) ] in
  assert_refusal ~code:"BE-PARAM-NAME" (compile_with (Some path) source)

let test_sidecar_duplicate_name_located _ =
  let path = temp_sidecar [ ("Owner", hex_owner_k1); ("Owner", hex_owner_k2) ] in
  assert_refusal ~code:"BE-PARAM-NAME" (compile_with (Some path) source)

let test_sidecar_missing_entry_count_mismatch _ =
  let path = temp_sidecar [ ("Owner", hex_owner_k1) ] in
  assert_refusal ~code:"BE-PARAM-ARITY" (compile_with (Some path) source)

let test_sidecar_non_data_hex_located _ =
  let path = temp_sidecar [ ("Owner", "zznot hex"); ("Floor", hex_floor_1000) ] in
  assert_refusal ~code:"BE-PARAM-DATA" (compile_with (Some path) source)

let test_sidecar_malformed_json_located _ =
  let path = Filename.temp_file "r4p1a-badjson" ".json" in
  let oc = open_out_bin path in
  output_string oc "{\"params\": [ {\"name\": ";
  close_out oc;
  assert_refusal ~code:"BE-PARAM-SIDECAR" (compile_with (Some path) source)

let test_sidecar_unreadable_file _ =
  let path = Filename.concat (Filename.get_temp_dir_name ()) "r4p1a-no-such-sidecar.json" in
  (try Sys.remove path with Sys_error _ -> ());
  assert_refusal ~code:"ABAS-PARAM-SIDECAR-IO" ~needle:(Some path)
    (compile_with (Some path) source)

let test_sidecar_with_nothing_to_bind_refuses _ =
  let path = temp_sidecar [ ("Owner", hex_owner_k1) ] in
  (* A source without a PARAMETER section must not silently ignore a
     deployment file: bind against the empty declaration is a count
     mismatch. *)
  assert_refusal ~code:"BE-PARAM-ARITY" (compile_with (Some path) source_no_params)

let test_backend_binder_law_refuses_wrong_name _ =
  (* A hand-declared list whose names disagree with the leading CPS binders
     is refused by the backend's binder-order law, surfaced through the FE
     route: the route returns the compile outcome, the outcome carries the
     located BE-PARAM-BINDER error and no artifact. *)
  let wrong =
    [ { Config.sp_name = "NotOwner"; sp_data = Some (d_i 1) };
      { Config.sp_name = "Floor"; sp_data = Some (d_i 1) } ]
  in
  let contract =
    match Canonical.check_source ~filename:"binder.abas" source with
    | Error error ->
        assert_failure
          (Printf.sprintf "expected the source to check: %s"
             error.Cabol_adabasic.Syntax.message)
    | Ok contract -> contract
  in
  match
    Ctx_route.compile_source ?script_params:(Some wrong) ~filename:"binder.abas"
      ~source contract
  with
  | Error error ->
      (* The route wraps a backend no-artifact outcome into its located
         ABAS-CTX-BACKEND error; the BE-PARAM-BINDER code rides the
         message. *)
      assert_equal ~msg:"route wraps the binder law" "ABAS-CTX-BACKEND"
        error.Syntax.code;
      assert_bool "message embeds BE-PARAM-BINDER"
        (contains ~needle:"BE-PARAM-BINDER" error.Syntax.message)
  | Ok outcome ->
      assert_failure
        (Printf.sprintf "route lowered the source instead (%d diagnostics)"
           (List.length outcome.Compile.diagnostics))

(* 4b. Ruling of 2026-10-13: a sidecar value that does not fit the
   declared PARAMETER type is BE-PARAM-TYPE, located in the sidecar, no
   artifact. Fit rules: PaymentKeyHash is a byte string of exactly 28
   bytes; TxId is a byte string of exactly 32 bytes; PosixTime, Lovelace and
   Integer are integers; ByteString is a byte string of any length.
   (The datum decode itself has no length check.) *)

(* Every supported PARAMETER type in one source; the extra parameters are
   declared and bound but unused by the legs. *)
let source_all_types =
  "CONTRACT R4P1ATypes\n\
   TARGET PlutusV3\n\
   TYPE VestingParam AS RECORD\n\
  \  Beneficiary AS PaymentKeyHash\n\
  \  Deadline AS PosixTime\n\
   END TYPE\n\
   VALIDATOR Claim\n\
  \  SPENDING CONTEXT Ctx\n\
  \  PARAMETER Owner AS PaymentKeyHash\n\
  \  PARAMETER Floor AS PosixTime\n\
  \  PARAMETER Cash AS Lovelace\n\
  \  PARAMETER Count AS Integer\n\
  \  PARAMETER Blob AS ByteString\n\
  \  PARAMETER Tx AS TxId\n\
  \  WITH DATUM AS VestingParam\n\
  \    REQUIRE TRANSACTION_SIGNED_BY(Owner)\n\
  \    REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(Floor)\n\
  \    ACCEPT\n\
  \  END WITH\n\
   END VALIDATOR\n\
   END CONTRACT\n"

let hex_bytes3 = "43010203" (* B, 3 bytes *)
let hex_bytes32 = "5820" ^ String.make 64 'a' (* B, 32 bytes *)
let hex_bytes31 = "581f" ^ String.make 62 'a' (* B, 31 bytes *)

let all_types_entries ?(owner = hex_owner_k1) ?(floor = hex_floor_1000)
    ?(cash = hex_floor_1000) ?(count = hex_floor_1000) ?(blob = hex_bytes3)
    ?(tx = hex_bytes32) () =
  [ ("Owner", owner); ("Floor", floor); ("Cash", cash); ("Count", count);
    ("Blob", blob); ("Tx", tx) ]

(* Exactly one BE-PARAM-TYPE error, no artifact, located in the sidecar,
   with this exact message. *)
let assert_type_refusal ~message entries =
  let path = temp_sidecar entries in
  let outcome = compile_with (Some path) source_all_types in
  assert_bool "no artifact" (outcome.Compile.artifacts = None);
  match outcome.Compile.diagnostics with
  | [ d ] ->
      assert_equal ~msg:"code" "BE-PARAM-TYPE" d.Diagnostic.code
        ~printer:(fun s -> s);
      assert_equal ~msg:"message" message d.Diagnostic.message
        ~printer:(fun s -> s);
      (match d.Diagnostic.primary with
       | Some loc ->
           assert_equal ~msg:"located in the sidecar file" path
             loc.Diagnostic.filename ~printer:(fun s -> s)
       | None -> assert_failure "BE-PARAM-TYPE must be located")
  | ds ->
      assert_failure
        (Printf.sprintf "expected one error, got %d: %s" (List.length ds)
           (String.concat "; " (List.map Diagnostic.to_string ds)))

let test_good_values_of_every_type_compile _ =
  ignore
    (artifacts_of
       (compile_with
          (Some (temp_sidecar (all_types_entries ())))
          source_all_types))

let test_param_type_pkh_wrong_length _ =
  assert_type_refusal
    ~message:
      "parameter 'Owner' is declared PaymentKeyHash (28 bytes), but the \
       sidecar value is a byte string of 3 bytes"
    (all_types_entries ~owner:hex_bytes3 ())

let test_param_type_pkh_not_bytes _ =
  assert_type_refusal
    ~message:
      "parameter 'Owner' is declared PaymentKeyHash (28 bytes), but the \
       sidecar value is an integer"
    (all_types_entries ~owner:hex_floor_1000 ())

let test_param_type_integer_like_given_bytes _ =
  assert_type_refusal
    ~message:
      "parameter 'Floor' is declared PosixTime, but the sidecar value is a \
       byte string"
    (all_types_entries ~floor:hex_bytes3 ());
  assert_type_refusal
    ~message:
      "parameter 'Cash' is declared Lovelace, but the sidecar value is a \
       byte string"
    (all_types_entries ~cash:hex_bytes3 ());
  assert_type_refusal
    ~message:
      "parameter 'Count' is declared Integer, but the sidecar value is a \
       byte string"
    (all_types_entries ~count:hex_bytes3 ())

let test_param_type_bytes_like_given_integer _ =
  assert_type_refusal
    ~message:
      "parameter 'Blob' is declared ByteString, but the sidecar value is \
       an integer"
    (all_types_entries ~blob:hex_floor_1000 ());
  assert_type_refusal
    ~message:
      "parameter 'Tx' is declared TxId (32 bytes), but the sidecar value is \
       an integer"
    (all_types_entries ~tx:hex_floor_1000 ());
  assert_type_refusal
    ~message:
      "parameter 'Tx' is declared TxId (32 bytes), but the sidecar value is \
       a byte string of 31 bytes"
    (all_types_entries ~tx:hex_bytes31 ())

let test_param_type_other_data_kinds_described _ =
  assert_type_refusal
    ~message:
      "parameter 'Floor' is declared PosixTime, but the sidecar value is a \
       list"
    (all_types_entries ~floor:"80" ());
  assert_type_refusal
    ~message:
      "parameter 'Floor' is declared PosixTime, but the sidecar value is a \
       map"
    (all_types_entries ~floor:"a0" ())

(* Name and arity errors come first: a misfit value never hides them. *)
let test_param_name_error_before_type _ =
  let path =
    temp_sidecar [ ("Owne", hex_bytes3); ("Floor", hex_floor_1000) ]
  in
  assert_refusal ~code:"BE-PARAM-NAME" (compile_with (Some path) source)

(* 5. Spelling refusals. *)

let test_reserved_parameter_name_refused _ =
  let bad =
    "CONTRACT T\nTARGET PlutusV3\nVALIDATOR V\n  SPENDING CONTEXT Ctx\n  PARAMETER a4g_x AS INT\n  ACCEPT\nEND VALIDATOR\nEND CONTRACT\n"
  in
  match Canonical.check_source ~filename:"reserved.abas" bad with
  | Error error ->
      assert_equal ~msg:"reserved parameter code" "ABAS-E2307" error.Syntax.code;
      assert_equal ~msg:"reserved parameter line" 5 error.Syntax.span.start.line
  | Ok _ -> assert_failure "reserved generated-name parameter accepted"

let test_unsupported_parameter_type_refused_located _ =
  (* A datum decode must be present so the refusal is the PARAMETER type,
     not the body-shape gate. *)
  let bad =
    "CONTRACT T\nTARGET PlutusV3\nTYPE FlagBox AS RECORD\n  Marker AS PaymentKeyHash\nEND TYPE\nVALIDATOR V\n  SPENDING CONTEXT Ctx\n  PARAMETER Flag AS BOOLEAN\n  WITH DATUM AS FlagBox\n    ACCEPT\n  END WITH\nEND VALIDATOR\nEND CONTRACT\n"
  in
  let outcome = compile_with None bad in
  assert_bool "unsupported parameter type has no artifact"
    (outcome.Compile.artifacts = None);
  (* Lane 99 item 4 (DEBT-DEFECTS-3): the route refusal renders as
     ABAS-LOWER with the bare message naming the unsupported PARAMETER
     type (no inner ABAS-CTX-CORE prefix). *)
  assert_bool "unsupported parameter type refusal"
    (has_code outcome.Compile.diagnostics "ABAS-LOWER"
     && List.exists
          (fun (d : Diagnostic.t) ->
            contains ~needle:"unsupported PARAMETER type" d.Diagnostic.message)
          outcome.Compile.diagnostics);
  let d = first_diagnostic outcome.Compile.diagnostics in
  (match d.Diagnostic.primary with
   | Some loc ->
       assert_equal ~msg:"located at the PARAMETER line" 8 loc.Diagnostic.line_start
   | None -> assert_failure "unsupported parameter refusal must be located")

(* 6. Additive-only witnesses: the factory routes are unchanged. *)

let test_factory_route_still_compiles_without_sidecar _ =
  let outcome = compile_with None source_factory in
  assert_bool "factory plan compiles (policy-flag values, unchanged)"
    (match outcome.Compile.artifacts with
     | Some _ -> not (Diagnostic.has_error outcome.Compile.diagnostics)
     | None -> false)

let test_factory_route_refuses_sidecar _ =
  let path = temp_sidecar [ ("TxValidityLower", hex_floor_1000) ] in
  assert_refusal ~code:"ABAS-PARAM-SIDECAR-SCOPE" (compile_with (Some path) source_factory)

let suite =
  "adabasic-r4p1a-params"
  >::: [
         "applied instance: owner sidecar changes the verdict"
         >:: test_applied_instance_owner_sidecar_changes_the_verdict;
         "applied instance: floor sidecar changes the verdict"
         >:: test_applied_instance_floor_sidecar_changes_the_verdict;
         "applied instance is the leading-ctx-only deployable artifact"
         >:: test_applied_instance_is_leading_ctx_only;
         "determinism: same sidecar compiles byte-identical"
         >:: test_determinism_same_sidecar_byte_identical;
         "hash-after-apply: different sidecars hash differently"
         >:: test_hash_after_apply_distinguishes_instances;
         "audit form: warns, stays curried, never accepts"
         >:: test_audit_form_warns_and_stays_curried;
         "sidecar unknown name is a located BE-PARAM-NAME"
         >:: test_sidecar_unknown_name_located;
         "sidecar out-of-order names are a BE-PARAM-NAME"
         >:: test_sidecar_out_of_order_names_located;
         "sidecar duplicate name is a BE-PARAM-NAME"
         >:: test_sidecar_duplicate_name_located;
         "sidecar missing entry is a BE-PARAM-ARITY"
         >:: test_sidecar_missing_entry_count_mismatch;
         "sidecar non-Data hex is a located BE-PARAM-DATA"
         >:: test_sidecar_non_data_hex_located;
         "sidecar malformed JSON is a located BE-PARAM-SIDECAR"
         >:: test_sidecar_malformed_json_located;
         "unreadable sidecar is ABAS-PARAM-SIDECAR-IO"
         >:: test_sidecar_unreadable_file;
         "sidecar with nothing to bind is a BE-PARAM-ARITY refusal"
         >:: test_sidecar_with_nothing_to_bind_refuses;
         "backend binder-order law surfaces through the route"
         >:: test_backend_binder_law_refuses_wrong_name;
         "reserved generated-name parameter is ABAS-E2307"
         >:: test_reserved_parameter_name_refused;
         "unsupported parameter type is a located ABAS-CTX-CORE refusal"
         >:: test_unsupported_parameter_type_refused_located;
         "factory route compiles without a sidecar (unchanged)"
         >:: test_factory_route_still_compiles_without_sidecar;
         "factory route refuses a sidecar (ABAS-PARAM-SIDECAR-SCOPE)"
         >:: test_factory_route_refuses_sidecar;
       "every supported PARAMETER type accepts a fitting value"
         >:: test_good_values_of_every_type_compile;
       "PaymentKeyHash: a value of the wrong length is BE-PARAM-TYPE"
         >:: test_param_type_pkh_wrong_length;
       "PaymentKeyHash: a non-bytes value is BE-PARAM-TYPE"
         >:: test_param_type_pkh_not_bytes;
       "PosixTime/Lovelace/Integer: a bytes value is BE-PARAM-TYPE"
         >:: test_param_type_integer_like_given_bytes;
       "ByteString/TxId: an integer value is BE-PARAM-TYPE"
         >:: test_param_type_bytes_like_given_integer;
       "list and map values are described in the message"
         >:: test_param_type_other_data_kinds_described;
       "a name error is reported before a type error"
         >:: test_param_name_error_before_type;
       ]

let () = run_test_tt_main suite