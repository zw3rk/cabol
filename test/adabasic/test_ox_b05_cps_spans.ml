(* OX-B05: AdaBasic located-CPS source spans.

   RED review-boundary: same-name repeated occurrences consume spans in
   source/occurrence order; derived tables fill only missing names and only
   for an exact nonempty input path; explicit tables win per name; O0–O3
   mappings are nonempty and exactly ordered; UPLC stays byte-identical;
   output provenance is exact; and the public route inventory classifies
   smoke, hand residual, raw Basic_ir, residual_sc_surface, FC01 vesting,
   FC03, FC05, canonical signer, and signer runtime as real, unlocated, or
   disabled.

   Sidecar unit tests extract a generated test-private copy of the nested
   helper implementation. No [basic_cps_spans] compilation unit is installed,
   and [Cabol_adabasic.Basic_cps_spans] does not exist. Observable tests use
   the public compile routes. *)

open OUnit2

module A = Cabol_adabasic.Adabasic
module Ir = A.Basic_ir
module Spans = Adabasic_cps_spans_test_private.Cps_spans
module Check = A.Basic_check
module Core = A.Basic_core
module Syntax = A.Syntax
module Fc01 = A.Basic_fc01_residual
module Fc03 = A.Basic_fc03_residual
module Fc05 = A.Basic_fc05_residual
module Canonical = A.Adabasic_canonical_cli
module Residual = A.Residual
module RSS = Cabol_adabasic.Residual_sc_surface
module Cps = Cabol_cps.Cps_ast
module Input = Cabol_backend.Backend_input
module Config = Cabol_backend.Backend_config
module Compile = Cabol_backend.Compile
module Diagnostic = Cabol_backend.Diagnostic
module Arts = Cabol_backend.Backend_artifacts
module Source_map = Cabol_backend.Source_map_v3
module Opt = Cabol_common.Optimization_level

let ben_hex = "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b"

let filename = "repeat-use.abas"

let source =
  String.concat "\n"
    [ "CONTRACT RepeatUse";
      "TARGET Cardano.PlutusV3";
      "VALIDATOR Main SPENDING";
      "CONST Ben AS PaymentKeyHash = PaymentKeyHash(\"" ^ ben_hex ^ "\")";
      "REQUIRE TRANSACTION_SIGNED_BY(Ben)";
      "ACCEPT";
      "END VALIDATOR";
      "END CONTRACT";
      "" ]

let loc_tuple (loc : Cabol_common.Ast.loc) =
  (loc.filename, loc.line_start, loc.col_start, loc.line_end, loc.col_end)

let source_files =
  [ { Input.path = filename; content = Some source } ]

let artifacts_exn outcome =
  match outcome.Compile.artifacts with
  | Some artifacts -> artifacts
  | None ->
      assert_failure
        (String.concat "; "
           (List.map Diagnostic.to_string outcome.diagnostics))

let compile_cps ~level ~emit_source_map ~source_files ~locs program =
  let config =
    {
      (Config.default ()) with
      optimization = level;
      pretty = true;
      emit_source_map;
      language_id = "adabasic";
      language_version = "ox-b05";
      compiler_version = "ox-b05";
      deterministic_seed = "ox-b05-cps-spans";
    }
  in
  let input : Input.t =
    {
      program;
      source_files;
      field_strategy = Input.No_fields;
      language_id = "adabasic";
      language_version = "ox-b05";
      purpose = Some Cabol_kernel.Script_context.Spending;
      source_map_locs = locs;
    }
  in
  Compile.compile_from_cps config input |> artifacts_exn

let json_file_field map =
  let key = "\"file\": \"" in
  match String.index_opt map '"' with
  | None -> assert_failure "source map is not JSON"
  | Some _ ->
      let rec find from =
        if from + String.length key > String.length map then
          assert_failure "source map has no file field"
        else if String.sub map from (String.length key) = key then
          let start = from + String.length key in
          let rec stop i =
            if i >= String.length map then assert_failure "unterminated file field"
            else if map.[i] = '"' then String.sub map start (i - start)
            else stop (i + 1)
          in
          stop start
        else find (from + 1)
      in
      find 0

let checked_contract () =
  match Check.check_source ~filename source with
  | Ok contract -> contract
  | Error error -> assert_failure (Check.error_to_string error)

let const_and_require_spans () =
  let contract = checked_contract () in
  match contract.validators with
  | [ validator ] -> (
      match validator.body with
      | { Core.node = Core.Bind _; span = const_span; _ }
        :: { Core.node = Core.Require _; span = require_span; _ }
        :: { Core.node = Core.Accept; span = accept_span; _ }
        :: _ ->
          (const_span, require_span, accept_span, validator.span)
      | _ -> assert_failure "checked Core lost CONST/REQUIRE/ACCEPT spans")
  | _ -> assert_failure "expected one validator"

let repeated_use_program const_span require_span =
  let bind_loc = Spans.loc_of_span const_span in
  let use_loc = Spans.loc_of_span require_span in
  let body =
    Cps.TIf
      ( Cps.TVar "x",
        Cps.THalt (Cps.TValue Cps.VUnit),
        Cps.THalt (Cps.TValue Cps.VUnit) )
  in
  (* The parameter declaration precedes its body use. CPS stores the parameter
     outside [body], so attachment must consume the declaration before it
     locates the first body occurrence. *)
  let program =
    {
      Cps.name = "RepeatUse";
      params = [ "x" ];
      body;
      var_encodings = [];
    }
  in
  let explicit =
    {
      Input.loc_map = [ ("x", bind_loc) ];
      use_locs = [ ("x", use_loc) ];
      use_site_names = [ "x" ];
      output_file = filename ^ ".uplc";
    }
  in
  (bind_loc, use_loc, program, explicit)

let decode_map map =
  match Source_map.decode ~empty_policy:Source_map.Require_nonempty map with
  | Ok decoded -> decoded
  | Error error -> assert_failure (Source_map.error_to_string error)

let mappings_for name decoded =
  List.filter
    (fun (mapping : Source_map.named_mapping) -> String.equal mapping.name name)
    decoded.Source_map.named_mappings

let test_raw_basic_ir_stays_unlocated _ =
  let program = Ir.require_positive ~name:"RawIr" ~x:1 in
  match Ir.to_cps program with
  | Error message -> assert_failure message
  | Ok cps ->
      assert_equal None (Cps.nearest_loc cps.body);
      assert_bool "raw Basic_ir CPS must stay unlocated"
        (not (Spans.is_located cps.body))

let test_located_halt_walker_composes _ =
  let loc =
    Spans.loc_of_span
      {
        Syntax.start = { filename; line = 5; column = 0 };
        stop = { filename; line = 5; column = 7 };
      }
  in
  let replacement = Cps.TError "continued" in
  let located_halt =
    Cps.located loc (Cps.THalt (Cps.TValue Cps.VUnit))
  in
  match Ir.replace_success_halt replacement located_halt with
  | Cps.TLocated (actual_loc, actual_term) ->
      assert_equal ~msg:"continuation replacement must preserve the exact location"
        (loc_tuple loc) (loc_tuple actual_loc);
      assert_equal ~msg:"the walker must replace the halt inside TLocated"
        replacement actual_term
  | _ ->
      assert_failure
        "continuation replacement must preserve the TLocated wrapper"

let test_same_name_consumes_occurrence_order _ =
  let const_span, require_span, _, _ = const_and_require_spans () in
  let bind_loc = Spans.loc_of_span const_span in
  let use_loc = Spans.loc_of_span require_span in
  assert_bool "CONST and REQUIRE spans must differ"
    (loc_tuple bind_loc <> loc_tuple use_loc);
  let body =
    Cps.TIf
      ( Cps.TVar "x",
        Cps.THalt (Cps.TVar "x"),
        Cps.THalt (Cps.TValue Cps.VUnit) )
  in
  let located =
    Spans.locate_term [ ("x", bind_loc); ("x", use_loc) ] body
  in
  match located with
  | Cps.TIf
      ( Cps.TLocated (first, Cps.TVar "x"),
        Cps.THalt (Cps.TLocated (second, Cps.TVar "x")),
        Cps.THalt (Cps.TValue Cps.VUnit) ) ->
      assert_equal ~msg:"first x occurrence is the CONST span"
        (loc_tuple bind_loc) (loc_tuple first);
      assert_equal ~msg:"second x occurrence is the REQUIRE span"
        (loc_tuple use_loc) (loc_tuple second)
  | _ ->
      assert_failure
        "locate_term must wrap the same name in source/occurrence order"

let test_attach_wraps_syntax_and_core_spans _ =
  let const_span, require_span, _accept, validator_span =
    const_and_require_spans ()
  in
  assert_equal filename const_span.Syntax.start.filename;
  assert_equal filename require_span.Syntax.start.filename;
  let _bind_loc, _use_loc, program, explicit =
    repeated_use_program const_span require_span
  in
  let located, locs =
    Spans.attach
      ~program_loc:(Spans.loc_of_span validator_span)
      ~explicit ~source_files program
  in
  assert_bool "attached CPS must be located" (Spans.is_located located.body);
  (match Cps.nearest_loc located.body with
   | Some loc ->
       assert_equal
         (loc_tuple (Spans.loc_of_span validator_span))
         (loc_tuple loc)
   | None -> assert_failure "attached program lost its Syntax/Core span");
  let derived = Spans.derive located.body in
  assert_bool "derived loc_map or use_locs must mention x"
    (List.mem_assoc "x" derived.loc_map || List.mem_assoc "x" derived.use_locs);
  let xs =
    List.filter_map
      (fun (name, loc) -> if String.equal name "x" then Some loc else None)
      (derived.loc_map @ derived.use_locs)
  in
  assert_bool "derived tables keep both same-name occurrences" (xs <> []);
  assert_equal (filename ^ ".uplc") locs.Input.output_file

let test_explicit_wins_derived_fills_and_qualifies _ =
  let const_span, require_span, _, _ = const_and_require_spans () in
  let bind_loc = Spans.loc_of_span const_span in
  let use_loc = Spans.loc_of_span require_span in
  let extra_name = "derived_only" in
  let extra_loc =
    { use_loc with Cabol_common.Ast.line_start = 6; line_end = 6; col_end = 8 }
  in
  let synthetic_loc = { extra_loc with filename = "adabasic:fixture" } in
  let other_path_loc = { extra_loc with filename = "other.abas" } in
  let explicit =
    {
      Input.loc_map = [ ("x", bind_loc) ];
      use_locs = [ ("x", bind_loc); ("x", use_loc) ];
      use_site_names = [ "x" ];
      output_file = filename ^ ".uplc";
    }
  in
  let derived =
    {
      Spans.loc_map =
        [ ("x", extra_loc); (extra_name, extra_loc);
          ("synth", synthetic_loc); ("other", other_path_loc) ];
      use_locs =
        [ ("x", extra_loc); (extra_name, extra_loc);
          ("synth", synthetic_loc); ("other", other_path_loc) ];
    }
  in
  let merged = Spans.merge ~explicit ~derived ~source_files in
  assert_equal (filename ^ ".uplc") merged.output_file;
  assert_equal (loc_tuple bind_loc) (loc_tuple (List.assoc "x" merged.loc_map));
  assert_equal
    [ loc_tuple bind_loc; loc_tuple use_loc ]
    (List.map loc_tuple
       (List.filter_map
          (fun (name, loc) -> if String.equal name "x" then Some loc else None)
          merged.use_locs));
  assert_equal (loc_tuple extra_loc) (loc_tuple (List.assoc extra_name merged.loc_map));
  assert_bool "synthetic derived filename must not qualify"
    (not (List.mem_assoc "synth" merged.loc_map));
  assert_bool "non-matching path must not qualify"
    (not (List.mem_assoc "other" merged.loc_map));
  assert_bool "empty input path does not qualify"
    (not
       (Spans.qualifies extra_loc
          [ { Input.path = ""; content = Some source } ]));
  assert_bool "exact nonempty path qualifies"
    (Spans.qualifies extra_loc source_files)

let test_repeated_use_order_and_uplc_identity_at_all_levels _ =
  let const_span, require_span, _, validator_span = const_and_require_spans () in
  let bind_loc, use_loc, raw_program, explicit =
    repeated_use_program const_span require_span
  in
  let located_program, locs =
    Spans.attach ~program_loc:(Spans.loc_of_span validator_span) ~explicit
      ~source_files raw_program
  in
  let raw_program =
    { raw_program with body = Cps.strip_locations located_program.body }
  in
  let bind_line = bind_loc.line_start - 1 in
  let use_line = use_loc.line_start - 1 in
  List.iter
    (fun level ->
      let label = Opt.to_string level in
      let raw =
        compile_cps ~level ~emit_source_map:true ~source_files
          ~locs:(Some locs) raw_program
      in
      let located =
        compile_cps ~level ~emit_source_map:true ~source_files
          ~locs:(Some locs) located_program
      in
      assert_equal ~msg:(label ^ " pretty UPLC") ~printer:Fun.id raw.uplc_text
        located.uplc_text;
      assert_equal ~msg:(label ^ " compact UPLC") raw.uplc_compact_text
        located.uplc_compact_text;
      let map =
        match located.source_map_v3 with
        | Some map -> map
        | None -> assert_failure (label ^ " expected a source map")
      in
      assert_equal ~msg:(label ^ " output file") (filename ^ ".uplc")
        (json_file_field map);
      let decoded = decode_map map in
      let xs = mappings_for "x" decoded in
      let lines =
        List.map
          (fun (mapping : Source_map.named_mapping) -> mapping.original_line)
          xs
      in
      assert_bool (label ^ " repeated-use mappings are nonempty") (lines <> []);
      List.iter
        (fun (mapping : Source_map.named_mapping) ->
          assert_equal ~msg:(label ^ " source path") filename mapping.source)
        xs;
      assert_equal ~msg:(label ^ " exact ordered x mappings")
        ~printer:(fun lines ->
          "[" ^ String.concat "; " (List.map string_of_int lines) ^ "]")
        [ bind_line; use_line ] lines)
    [ Opt.O0; O1; O2; O3 ]

let test_disabled_routes_stay_none _ =
  let smoke = A.compile_smoke () in
  (match smoke.artifacts with
   | Some artifacts -> assert_equal None artifacts.Arts.source_map_v3
   | None -> assert_failure "smoke compile failed");
  (match Residual.make ~name:"hand-residual" [ 1; 2 ] with
   | Error message -> assert_failure message
   | Ok residual ->
       let outcome = Residual.compile_outcome ~threshold:1 residual in
       match outcome.artifacts with
       | Some artifacts -> assert_equal None artifacts.Arts.source_map_v3
       | None -> assert_failure "hand residual compile failed");
  let host = Ir.require_positive ~name:"disabled-fold" ~x:1 in
  let outcome =
    Ir.compile_program
      ~config:
        {
          (Config.default ()) with
          language_id = "adabasic";
          emit_source_map = false;
        }
      host
  in
  match outcome.artifacts with
  | Some artifacts -> assert_equal None artifacts.Arts.source_map_v3
  | None -> assert_failure "map-disabled Basic_ir compile failed"

let test_unlocated_raw_ir_keeps_empty_skeleton _ =
  let outcome = Ir.compile_program (Ir.require_positive ~name:"skel" ~x:1) in
  match (artifacts_exn outcome).source_map_v3 with
  | None -> assert_failure "unlocated Basic_ir still requests a map skeleton"
  | Some map ->
      (match
         Source_map.decode ~empty_policy:Source_map.Allow_empty map
       with
       | Error error -> assert_failure (Source_map.error_to_string error)
       | Ok decoded ->
           assert_equal [] decoded.named_mappings)

let test_fc01_signer_vesting_maps_keep_core_spans _ =
  let vesting =
    String.concat "\n"
      [ "CONTRACT Fc01Vesting";
        "TARGET Cardano.PlutusV3";
        "TYPE Signers AS LIST OF PaymentKeyHash MAX 8";
        "VALIDATOR Claim SPENDING";
        "PARAMETER TxSigners AS Signers";
        "PARAMETER Beneficiary AS PaymentKeyHash";
        "PARAMETER TxValidityLower AS PosixTime";
        "PARAMETER Deadline AS PosixTime";
        "REQUIRE SIGNER_PRESENT(TxSigners, Beneficiary)";
        "REQUIRE VALIDITY_STARTS_AT_OR_AFTER(TxValidityLower, Deadline)";
        "ACCEPT";
        "END VALIDATOR";
        "END CONTRACT";
        "" ]
  in
  let beneficiary =
    Bytes.init 28 (fun i ->
        Char.chr (int_of_string ("0x" ^ String.sub ben_hex (2 * i) 2)))
  in
  match
    Fc01.compile_source ~filename:"vesting_fc01.abas" ~source:vesting
      ~beneficiary ~deadline:(Z.of_int 100)
  with
  | Error error -> assert_failure (Fc01.error_to_string error)
  | Ok compiled ->
      let evidence = Fc01.artifact_evidence compiled in
      assert_equal "vesting_fc01.abas" evidence.source_filename;
      (match evidence.source_map with
       | None -> assert_failure "FC01 vesting map is missing"
       | Some map ->
           let decoded = decode_map map in
           assert_bool "FC01 map has named mappings" (decoded.named_mappings <> []);
           List.iter
             (fun (mapping : Source_map.named_mapping) ->
               assert_equal "vesting_fc01.abas" mapping.source)
             decoded.named_mappings);
      assert_bool "FC01 generated locations are nonempty"
        (evidence.generated_locations <> []);
      List.iter
        (fun (site : Fc01.site) ->
          assert_equal "vesting_fc01.abas" site.span.start.filename)
        evidence.generated_locations

let real_map name map =
  match map with
  | None -> assert_failure (name ^ " published no source map")
  | Some text ->
      let decoded = decode_map text in
      assert_bool (name ^ " named mappings are nonempty")
        (decoded.named_mappings <> []);
      decoded

let test_route_inventory _ =
  (* Public AdaBasic compile routes classified for OX-B05.
       real      — parsed Syntax/Core source, located CPS, published map
       unlocated — public raw Basic_ir / host-fold skeleton, no sidecar
       disabled  — smoke, hand residual, fixture residual_sc, map-off configs *)
  (* FAM-1 (lane 96): a retired route returns Some outcome with no
     artifacts and the located ABAS-SURFACE-RETIRED diagnostic. *)
  let classify_retired name source =
    match RSS.try_compile source with
    | None -> assert_failure (name ^ " retired route returned None")
    | Some outcome -> (
        assert_bool
          (name ^ " retired route produced artifacts")
          (outcome.Cabol_backend.Compile.artifacts = None);
        match outcome.Cabol_backend.Compile.diagnostics with
        | { Cabol_backend.Diagnostic.code; primary = Some loc; _ } :: _ ->
            assert_equal ~printer:(fun c -> c) "ABAS-SURFACE-RETIRED" code;
            assert_equal ~msg:"retirement is located at the head"
              ~printer:string_of_int 1
              loc.Cabol_backend.Diagnostic.line_start
        | _ -> assert_failure (name ^ " retirement carried no diagnostic"))
  in
  let classify name expected compile =
    match compile () with
    | None -> assert_failure (name ^ " produced no artifacts")
    | Some artifacts -> (
        match expected, artifacts.Arts.source_map_v3 with
        | `Disabled, None -> ()
        | `Disabled, Some _ -> assert_failure (name ^ " unexpectedly published a map")
        | `Real, map -> ignore (real_map name map)
        | `Unlocated, None -> assert_failure (name ^ " lost its empty map skeleton")
        | `Unlocated, Some map ->
            match Source_map.decode ~empty_policy:Source_map.Allow_empty map with
            | Error error -> assert_failure (Source_map.error_to_string error)
            | Ok decoded ->
                assert_equal ~msg:(name ^ " must remain unlocated") []
                  decoded.named_mappings)
  in
  classify "smoke" `Disabled (fun () -> (A.compile_smoke ()).artifacts);
  classify "hand-residual" `Disabled (fun () ->
      match Residual.make ~name:"inv" [ 3 ] with
      | Error message -> assert_failure message
      | Ok residual ->
          (Residual.compile_outcome ~threshold:1 residual).artifacts);
  classify "raw-basic-ir-unlocated-skeleton" `Unlocated (fun () ->
      (Ir.compile_program
         (Ir.purpose_accept ~name:"inv"
            ~purpose:Cabol_kernel.Script_context.Spending))
        .artifacts);
  (* FAM-1 (lane 96): the flip is armed — the legs fixture retires with
     the located ABAS-SURFACE-RETIRED diagnostic (the FAM-2 bare-label
     key discipline is subsumed by the retirement). *)
  classify_retired "residual_sc_surface-fixture"
    (Printf.sprintf "REQUIRE HAS_SIGNER %s\nACCEPT\n"
       (String.init 56 (fun i -> if i mod 2 = 0 then 'a' else 'b')));
  let narrowing =
    String.concat "\n"
      [ "PLUTUS V3";
        "TYPE VestingDatum beneficiary AS KEYHASH, deadline AS TIME";
        "CONTEXT CTX AS SCRIPTCONTEXT";
        "WITH CTX.SCRIPT AS SPENDING";
        " WITH DATUM AS VestingDatum";
        "   REQUIRE beneficiary IN CTX.TX.SIGNATORIES";
        "   REQUIRE CTX.TX.VALIDITY.FROM >= deadline";
        "   ACCEPT";
        " END WITH";
        "END WITH";
        "" ]
  in
  (* FAM-1 (lane 96): the flip is armed — the narrowing source retires
     with the located ABAS-SURFACE-RETIRED diagnostic naming the forward
     model; there is no artifact and no source map. *)
  classify_retired "residual_sc_surface-narrowing" narrowing;
  let fc03_source =
    String.concat "\n"
      [ "CONTRACT MultisigThreshold";
        "TARGET Cardano.PlutusV3";
        "VALIDATOR Authorize SPENDING";
        "PARAMETER SignerA AS PaymentKeyHash";
        "PARAMETER SignerB AS PaymentKeyHash";
        "PARAMETER SignerC AS PaymentKeyHash";
        "REQUIRE (TRANSACTION_SIGNED_BY(SignerA) AND TRANSACTION_SIGNED_BY(SignerB)) OR (TRANSACTION_SIGNED_BY(SignerA) AND TRANSACTION_SIGNED_BY(SignerC)) OR (TRANSACTION_SIGNED_BY(SignerB) AND TRANSACTION_SIGNED_BY(SignerC))";
        "ACCEPT";
        "END VALIDATOR";
        "END CONTRACT";
        "" ]
  in
  (match
     Fc03.compile_source ~filename:"multisig_fc03.abas" ~source:fc03_source
       ~signer_a:(Bytes.of_string "A") ~signer_b:(Bytes.of_string "B")
       ~signer_c:(Bytes.of_string "C")
   with
   | Error error -> assert_failure (Fc03.error_to_string error)
   | Ok compiled ->
       let evidence = Fc03.artifact_evidence compiled in
       ignore (real_map "fc03" evidence.source_map);
       classify "fc03" `Real (fun () ->
           (Fc03.compile_outcome compiled).artifacts);
       assert_bool "signer-runtime-backed FC03 locations are nonempty"
         (evidence.generated_locations <> []);
       List.iter
         (fun (site : Fc03.site) ->
           assert_equal "multisig_fc03.abas" site.span.start.filename)
         evidence.generated_locations);
  let fc05_source =
    String.concat "\n"
      [ "CONTRACT RecoveryVault";
        "TARGET Cardano.PlutusV3";
        "VALIDATOR Claim SPENDING";
        "PARAMETER Beneficiary AS PaymentKeyHash";
        "PARAMETER Deadline AS PosixTime";
        "PARAMETER MinimumPaid AS Lovelace";
        "DIM Paid AS Lovelace";
        "FOR EACH Output IN TRANSACTION OUTPUTS UP TO 8";
        "  IF OUTPUT_PAID_TO(Output, Beneficiary) THEN";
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
        "VALIDATOR Cancel SPENDING";
        "PARAMETER Custodian AS PaymentKeyHash";
        "REQUIRE TRANSACTION_SIGNED_BY(Custodian)";
        "ACCEPT";
        "END VALIDATOR";
        "END CONTRACT";
        "" ]
  in
  let beneficiary =
    Bytes.init 28 (fun i ->
        Char.chr (int_of_string ("0x" ^ String.sub ben_hex (2 * i) 2)))
  in
  (match
     Fc05.compile_claim_source ~filename:"recovery_vault_fc05.abas"
       ~source:fc05_source ~beneficiary ~deadline:(Z.of_int 100)
       ~minimum:(Z.of_int 1)
   with
   | Error error -> assert_failure (Fc05.error_to_string error)
   | Ok compiled ->
       let evidence = Fc05.artifact_evidence compiled in
       ignore (real_map "fc05" evidence.source_map);
       classify "fc05" `Real (fun () ->
           (Fc05.compile_outcome compiled).artifacts));
  classify "canonical-signer" `Real (fun () ->
      (Canonical.compile_source ~filename source).artifacts);
  classify "vesting-canonical" `Real (fun () ->
      let vesting =
        String.concat "\n"
          [ "CONTRACT Fc01Vesting";
            "TARGET Cardano.PlutusV3";
            "TYPE Signers AS LIST OF PaymentKeyHash MAX 8";
            "VALIDATOR Claim SPENDING";
            "PARAMETER TxSigners AS Signers";
            "PARAMETER Beneficiary AS PaymentKeyHash";
            "PARAMETER TxValidityLower AS PosixTime";
            "PARAMETER Deadline AS PosixTime";
            "REQUIRE SIGNER_PRESENT(TxSigners, Beneficiary)";
            "REQUIRE VALIDITY_STARTS_AT_OR_AFTER(TxValidityLower, Deadline)";
            "ACCEPT";
            "END VALIDATOR";
            "END CONTRACT";
            "" ]
      in
      match
        Fc01.compile_source ~filename:"vesting_fc01.abas" ~source:vesting
          ~beneficiary ~deadline:(Z.of_int 100)
      with
      | Error error -> assert_failure (Fc01.error_to_string error)
      | Ok compiled -> (Fc01.compile_outcome compiled).artifacts)
  (* Signer runtime is the private name/location helper used by FC01/FC03.
     The FC03 generated_locations assertion above is its inventory: those
     spans are converted with [Basic_signer_runtime.backend_loc] and then
     published on the FC03 map route, not as a separate public compile. *)

let suite =
  "ox-b05-cps-spans"
  >::: [ "raw Basic_ir stays unlocated" >:: test_raw_basic_ir_stays_unlocated;
         "TLocated success-halt walker composes" >:: test_located_halt_walker_composes;
         "same-name occurrences consume spans in order"
         >:: test_same_name_consumes_occurrence_order;
         "attach wraps Syntax_ast and Basic_core spans"
         >:: test_attach_wraps_syntax_and_core_spans;
         "explicit wins, derived fills, path qualifies"
         >:: test_explicit_wins_derived_fills_and_qualifies;
         "O0/O1/O2/O3 repeated-use order and UPLC identity"
         >:: test_repeated_use_order_and_uplc_identity_at_all_levels;
         "disabled routes emit None" >:: test_disabled_routes_stay_none;
         "unlocated raw IR keeps empty skeleton"
         >:: test_unlocated_raw_ir_keeps_empty_skeleton;
         "FC01 signer/vesting maps keep Core spans"
         >:: test_fc01_signer_vesting_maps_keep_core_spans;
         "public route inventory" >:: test_route_inventory ]

let () = run_test_tt_main suite
