(** Run the full CABOL → UPLC pipeline against in-memory content
    and return the textual UPLC plus the source-map JSON.

    Used by the LSP's [cabol.compileToUplc] executeCommand handler
    (P2 in the LSP roadmap). Keeps the LSP-facing surface small —
    callers see a single function — and isolates the pipeline glue
    from the LSP request plumbing.

    NOT a perfect mirror of [Cabol.compile_command]: there's no
    optimization level option here (we always run O1 because the
    common LSP use case is "preview what the compiler would emit",
    not "produce the smallest possible binary"), and we don't
    re-run the full validator chain (the LSP already does that in
    [Diagnostics.analyze_document] on each change). *)

open Cabol_common

(** Result of a successful compile. [uplc] is textual UPLC ready to
    drop into a [.uplc] file; [sourcemap] is the JSON Source Map V3
    payload. *)
type ok = {
  uplc : string;
  sourcemap : string;
}

type midnight_ok = {
  backend_mode : string;
  backend_mode_policy : string;
  compact : string;
  midnight_ir : string;
  midnight_abi : string;
  proof_plan : string;
  direct_zkir_plan : string;
  direct_zkir_boundary : string;
  direct_zkir_draft : string;
  direct_zkir_wire_program : string;
  direct_zkir_encoder_input : string;
  direct_zkir_official_emitter : string;
  direct_zkir_official_emitter_map : string;
  direct_zkir_official_text : string;
  direct_zkir_raw_preview : string;
  direct_zkir_raw_preview_maps : (string * string) list;
  direct_zkir_raw_preview_programs : (string * string) list;
  direct_zkir_raw_encoder : string;
  direct_zkir_raw_encoder_programs : (string * string) list;
  direct_zkir_raw_text_candidate : string;
  direct_zkir_raw_text_candidate_files : (string * string) list;
  direct_zkir_raw_text_candidate_maps : (string * string) list;
  direct_zkir_raw_artifact : string;
  direct_zkir_raw_artifact_files : (string * string) list;
  direct_zkir_raw_artifact_maps : (string * string) list;
  direct_zkir_comparison : string;
  diagnostics : Cabol_midnight.Midnight_ir.diagnostic list;
  diagnostics_json : string;
}

type error =
  | Parse_error of Cabol_parser.Parse.parse_error
  | Target_error of string
  | Cps_error of string
  | Codegen_error of string

let cardano_required_error =
  "cabol.compileToUplc requires COMPILER-TARGET. CARDANO-UPLC-V3; use cabol.compileToMidnight for MIDNIGHT-ZKIR-V1 documents."

let midnight_required_error =
  "cabol.compileToMidnight requires COMPILER-TARGET. MIDNIGHT-ZKIR-V1; use cabol.compileToUplc for CARDANO-UPLC-V3 documents."

let midnight_preview_toolchain_manifest =
  `Assoc
    [
      ("status", `String "not-requested");
      ( "message",
        `String
          "Compact toolchain invocation is disabled for in-memory LSP Midnight preview." );
    ]

let midnight_preview_output_dir =
  Filename.concat (Filename.get_temp_dir_name ())
    "__cabol_lsp_midnight_preview_no_artifacts__"

let compile_to_uplc ~filename content : (ok, error) result =
  match Cabol_parser.Parse.parse_string ~filename content with
  | Error err -> Error (Parse_error err)
  | Ok program ->
    if program.environment.node.compiler_target <> Cabol_common.Ast.CardanoUplcV3
    then Error (Target_error cardano_required_error)
    else begin
      (* Reset global counters so two LSP requests in the same session
         produce identical names. Matches [Cabol.reset_all_counters]. *)
      Cabol_cps.Transform_utils.reset_var_counter ();
      Cabol_uplc.Uplc_ast.reset_names ();
      Cabol_uplc.Span_tree_enhanced.reset_span_counter ();
      (try
         let cps_prog = Cabol_cps.Transform.transform_program program in
         let optimized =
           Cabol_cps.Optimize.optimize_at_level
             Cabol_common.Optimization_level.O1 cps_prog
         in
         let field_info =
           Cabol_cps.Field_analysis.analyze_program program optimized
         in
         let uplc_prog =
           Cabol_uplc.Codegen_textual.generate_validator_program_with_field_info
             field_info optimized.params optimized.body
         in
         let optimized_term =
           Cabol_uplc.Optimize.optimize_at_level
             Cabol_common.Optimization_level.O1
             uplc_prog.Cabol_uplc.Uplc_ast.term
         in
         let uplc_prog =
           { uplc_prog with Cabol_uplc.Uplc_ast.term = optimized_term }
         in
         (* Build the same split decl/use loc map + synthetic names that
            the CLI compile uses for source-map precision (GAP-L10). *)
         let decl_locs, use_locs =
           Cabol_cps.Add_locations_enhanced.build_split_loc_map program
         in
         let synthetic_loc_map =
           Hashtbl.fold (fun k v acc -> (k, v) :: acc)
             Cabol_cps.Transform_utils.fresh_var_locs []
         in
         let loc_map = use_locs @ synthetic_loc_map @ decl_locs in
         let synthetic_names =
           let tbl = Hashtbl.create 256 in
           List.iter (fun (k, _) -> Hashtbl.replace tbl k ()) use_locs;
           Hashtbl.iter (fun k _ -> Hashtbl.replace tbl k ())
             Cabol_cps.Transform_utils.fresh_var_locs;
           tbl
         in
         (* Pretty-print enabled: the LSP shows this UPLC in a
            side-by-side editor, where readability beats wire-size.
            The source map updates positions automatically through
            [advance_position]. *)
         let uplc_text, enhanced_mappings =
           Cabol_uplc.Span_final_complete.generate_complete
             ~pretty:true ~use_locs ~loc_map ~synthetic_names
             uplc_prog.Cabol_uplc.Uplc_ast.term
         in
         let mappings =
           Cabol_uplc.Span_final_complete.enhanced_to_source_map
             enhanced_mappings
         in
         let sourcemap =
           Cabol_uplc.Source_map_v3.generate
             ~input_file:filename ~output_file:(filename ^ ".uplc")
             ~mappings
         in
         Ok { uplc = uplc_text; sourcemap }
       with
       | Cabol_cps.Transform_error.Error err ->
           Error (Cps_error (Cabol_cps.Transform_error.to_string err))
       | Failure msg -> Error (Codegen_error msg)
       | exn -> Error (Codegen_error (Printexc.to_string exn)))
    end

let compile_to_midnight ~filename content : (midnight_ok, error) result =
  match Cabol_parser.Parse.parse_string ~filename content with
  | Error err -> Error (Parse_error err)
  | Ok program ->
    if program.environment.node.compiler_target <> Cabol_common.Ast.MidnightZkirV1
    then Error (Target_error midnight_required_error)
    else
      try
        let backend_mode = Cabol_midnight.Backend.Experimental_direct_handoff in
        let backend_mode_policy =
          Cabol_midnight.Midnight_ir.pp_json
            (Cabol_midnight.Backend.backend_mode_policy_json backend_mode)
        in
        let frontend_diagnostics =
          Cabol_midnight.Backend.frontend_validation_diagnostics program
        in
        let lowered_ir = Cabol_midnight.Midnight_ir.lower_program program in
        let ir =
          { lowered_ir with
            diagnostics = frontend_diagnostics @ lowered_ir.diagnostics }
        in
        let compact = Cabol_midnight.Compact_gen.render ir in
        let midnight_ir =
          Cabol_midnight.Midnight_ir.pp_json
            (Cabol_midnight.Midnight_ir.to_yojson ir)
        in
        let proof_plan =
          Cabol_midnight.Midnight_ir.pp_json
            (Cabol_midnight.Backend.proof_plan_json ir)
        in
        let midnight_abi =
          Cabol_midnight.Backend.midnight_abi ~backend_mode ir
        in
        let direct_zkir_plan = Cabol_midnight.Direct_zkir_plan.render ir in
        let direct_zkir_boundary =
          Cabol_midnight.Direct_zkir_boundary.render ir
        in
        let direct_zkir_draft = Cabol_midnight.Direct_zkir_draft.render ir in
        let direct_zkir_wire_program =
          Cabol_midnight.Direct_zkir_wire_program.render ir
        in
        let direct_zkir_encoder_input =
          Cabol_midnight.Direct_zkir_encoder_input.render ir
        in
        let direct_zkir_official_emitter =
          Cabol_midnight.Direct_zkir_emit.render ir
        in
        let direct_zkir_official_emitter_map =
          Cabol_midnight.Direct_zkir_emit.render_map ir
        in
        let direct_zkir_official_text =
          Cabol_midnight.Direct_zkir_emit.render_official_text ir
        in
        let direct_zkir_raw_preview =
          Cabol_midnight.Direct_zkir_raw_preview.render ir
        in
        let direct_zkir_raw_preview_maps =
          Cabol_midnight.Direct_zkir_raw_preview.preview_map_files ir
          |> List.map (fun (_circuit, path, content) -> (path, content))
        in
        let direct_zkir_raw_preview_programs =
          Cabol_midnight.Direct_zkir_raw_preview.preview_program_files ir
          |> List.map (fun (_circuit, path, content) -> (path, content))
        in
        let direct_zkir_raw_encoder =
          Cabol_midnight.Direct_zkir_raw_encoder.render ir
        in
        let direct_zkir_raw_encoder_programs =
          Cabol_midnight.Direct_zkir_raw_encoder.encoder_files ir
          |> List.map (fun (_circuit, path, content) -> (path, content))
        in
        let direct_zkir_raw_text_candidate =
          Cabol_midnight.Direct_zkir_raw_text.render ir
        in
        let direct_zkir_raw_text_candidate_files =
          Cabol_midnight.Direct_zkir_raw_text.candidate_files ir
          |> List.map (fun (_circuit, path, content) -> (path, content))
        in
        let direct_zkir_raw_text_candidate_maps =
          Cabol_midnight.Direct_zkir_raw_text.candidate_map_files ir
          |> List.map (fun (_circuit, path, content) -> (path, content))
        in
        let direct_zkir_raw_artifact =
          Cabol_midnight.Direct_zkir_raw_artifact.render ir
        in
        let direct_zkir_raw_artifact_files =
          Cabol_midnight.Direct_zkir_raw_artifact.artifact_files ir
          |> List.map (fun (_circuit, path, content) -> (path, content))
        in
        let direct_zkir_raw_artifact_maps =
          Cabol_midnight.Direct_zkir_raw_artifact.artifact_map_files ir
          |> List.map (fun (_circuit, path, content) -> (path, content))
        in
        let direct_zkir_comparison =
          Cabol_midnight.Direct_zkir_comparison.render
            ~output_dir:midnight_preview_output_dir
            ~toolchain_manifest:midnight_preview_toolchain_manifest
            ~sidecar_status_mode:`In_memory
            ~proof_circuits:(Cabol_midnight.Backend.proof_circuits ir)
            ir
        in
        let diagnostics_json =
          Cabol_midnight.Backend.diagnostics_json
            ~contract_name:ir.Cabol_midnight.Midnight_ir.contract_name
            ~backend_mode ir.diagnostics
        in
        Ok
          {
            backend_mode = Cabol_midnight.Backend.backend_mode_name backend_mode;
            backend_mode_policy;
            compact;
            midnight_ir;
            midnight_abi;
            proof_plan;
            direct_zkir_plan;
            direct_zkir_boundary;
            direct_zkir_draft;
            direct_zkir_wire_program;
            direct_zkir_encoder_input;
            direct_zkir_official_emitter;
            direct_zkir_official_emitter_map;
            direct_zkir_official_text;
            direct_zkir_raw_preview;
            direct_zkir_raw_preview_maps;
            direct_zkir_raw_preview_programs;
            direct_zkir_raw_encoder;
            direct_zkir_raw_encoder_programs;
            direct_zkir_raw_text_candidate;
            direct_zkir_raw_text_candidate_files;
            direct_zkir_raw_text_candidate_maps;
            direct_zkir_raw_artifact;
            direct_zkir_raw_artifact_files;
            direct_zkir_raw_artifact_maps;
            direct_zkir_comparison;
            diagnostics = ir.diagnostics;
            diagnostics_json;
          }
      with
      | Failure msg -> Error (Codegen_error msg)
      | exn -> Error (Codegen_error (Printexc.to_string exn))

let _ = Ast.dummy_loc  (* keep Cabol_common open non-dead *)
