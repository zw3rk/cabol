(** Private owning Source Map stamp for Constr_dispatch. Not installed. *)

module F = Cabol_backend.Residual_sc_fragment

let outcome_of_fragment_error ~(site : Constr_dispatch.site) (error : F.error) :
    Cabol_backend.Compile.compile_outcome =
  let primary : Cabol_backend.Diagnostic.loc =
    { filename = site.loc.filename;
      line_start = site.loc.line_start;
      line_end = site.loc.line_end;
      col_start = site.loc.col_start;
      col_end = site.loc.col_end }
  in
  { Cabol_backend.Compile.artifacts = None;
    diagnostics =
      [ Cabol_backend.Diagnostic.error ~code:(F.error_code error)
          ~message:("karda constr-dispatch: " ^ F.error_message error)
          ~primary ~language_id:"karda"
          ~origin:Cabol_backend.Diagnostic.Lowering () ] }

let compile_plan_for_output_with ?requested_optimization ~path ~output_file ~name
    (plan : Constr_dispatch.plan) : Cabol_backend.Compile.compile_outcome =
  match Constr_dispatch.build_fragment plan with
  | Error error ->
      outcome_of_fragment_error ~site:plan.dispatch_site error
  | Ok fragment -> (
      match F.to_source_map_locs ~output_file fragment with
      | Error error ->
          outcome_of_fragment_error ~site:plan.dispatch_site error
      | Ok locs ->
          let program =
            Cabol_backend.Cps_builder.program ~name ~params:[ plan.context_var ]
              ~body:(F.term fragment) ()
          in
          let config =
            let c = Cabol_backend.Backend_config.default () in
            { c with
              language_id = "karda";
              language_version = "0.0.0";
              pretty = true;
              emit_source_map = true;
              residual_mode = Some Cabol_backend.Backend_artifacts.Residual }
          in
          let input : Cabol_backend.Backend_input.t =
            { program;
              source_files = [ { path; content = None } ];
              field_strategy = No_fields;
              language_id = "karda";
              language_version = "0.0.0";
              purpose = Some Cabol_kernel.Script_context.Spending;
              source_map_locs = Some { locs with use_locs = []; use_site_names = [] } }
          in
          Cabol_backend.Compile.compile_from_cps ?requested_optimization config input)
let compile_plan_for_output ~path ~output_file ~name __p1 =
  compile_plan_for_output_with ~path ~output_file ~name __p1

