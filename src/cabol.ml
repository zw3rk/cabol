(** Main entry point for the CABOL compiler *)

open Cabol_parser
open Cli_args

let parse_command filename =
  match Parse.parse_and_validate_file filename with
  | Ok program ->
      Printf.printf "Successfully parsed: %s\n" filename;
      let meta = Parse.get_metadata program in
      Printf.printf "Contract: %s\n" meta.name;
      Option.iter (Printf.printf "Author: %s\n") meta.author;
      Option.iter (Printf.printf "Version: %s\n") meta.version;
      exit 0
  | Error err ->
      Parse.print_error err;
      exit 1

let ast_command filename =
  match Parse.parse_file filename with
  | Ok program ->
      print_string (Cabol_common.Ast_pp.show_contract program);
      print_newline ();
      exit 0
  | Error err ->
      Parse.print_error err;
      exit 1

let cps_command filename =
  match Parse.parse_file filename with
  | Ok program ->
      let cps_prog = Cabol_cps.Transform.transform_program program in
      let optimized_prog = Cabol_cps.Optimize.optimize_program cps_prog in
      Cabol_cps.Cps_pp.pp_program Format.std_formatter optimized_prog;
      Format.pp_print_newline Format.std_formatter ();
      exit 0
  | Error err ->
      Parse.print_error err;
      exit 1

let write_output output_dest content =
  match output_dest with
  | Stdout -> 
      print_string content
  | File filename ->
      (* Create parent directory if needed *)
      let dir = Filename.dirname filename in
      if not (Sys.file_exists dir) then
        Sys.mkdir dir 0o755;
      
      (* Write file *)
      let oc = open_out filename in
      output_string oc content;
      close_out oc;
      Printf.eprintf "Wrote %s\n" filename

let compile_command opts =
  match Parse.parse_file opts.input_file with
  | Ok program ->
      (* Generate UPLC using regular pipeline *)
      let cps_prog = Cabol_cps.Transform.transform_program program in
      
      (* Apply optimizations if enabled *)
      let final_prog = 
        if opts.optimize then
          Cabol_cps.Optimize.optimize_program cps_prog
        else
          cps_prog
      in
      
      (* Analyze field usage *)
      let field_info = 
        Cabol_cps.Field_analysis.analyze_program program final_prog 
      in
      
      (* Convert field info to codegen format *)
      let codegen_field_info = Cabol_uplc.Codegen_textual.FieldInfo.{
        datum_fields = field_info.datum_fields;
        redeemer_fields = field_info.redeemer_fields;
        context_fields = field_info.context_fields;
        datum_param_name = field_info.datum_param_name;
        redeemer_param_name = field_info.redeemer_param_name;
        context_param_name = field_info.context_param_name;
      } in
      
      (* Generate UPLC *)
      let uplc_prog = 
        Cabol_uplc.Codegen_textual.generate_validator_program_with_field_info 
          codegen_field_info final_prog.params final_prog.body 
      in
      
      (* Generate source map if requested *)
      if opts.source_map then begin
        (* Build location map from AST *)
        let loc_map = Cabol_cps.Add_locations.build_loc_map program in
        Printf.eprintf "Location map has %d entries\n" (List.length loc_map);
        List.iter (fun (name, loc) ->
          Printf.eprintf "  %s -> line %d-%d, col %d-%d\n" name 
            loc.Cabol_common.Ast.line_start loc.Cabol_common.Ast.line_end
            loc.Cabol_common.Ast.col_start loc.Cabol_common.Ast.col_end
        ) loc_map;
        
        (* Add locations to CPS program *)
        let cps_with_locs = Cabol_cps.Add_locations.add_locations loc_map final_prog in
        
        (* Generate UPLC with location tracking *)
        let uplc_with_locs = Cabol_uplc.Codegen_with_loc.generate cps_with_locs in
        
        (* Pretty print UPLC with location tracking *)
        let uplc_text, mappings = 
          Cabol_uplc.Uplc_pp_with_locs_v2.pp_uplc_with_locs uplc_with_locs
        in
        
        (* Write UPLC output *)
        write_output opts.output uplc_text;
        
        (* Generate and write source map *)
        let map_filename = match opts.source_map_file with
          | Some f -> f
          | None -> 
              match opts.output with
              | File f -> f ^ ".map"
              | Stdout -> 
                  let base = Filename.chop_extension opts.input_file in
                  base ^ ".uplc.map"
        in
        
        let output_file = match opts.output with
          | File f -> f
          | Stdout -> "stdout"
        in
        
        let source_map_content = 
          Cabol_uplc.Source_map_gen.generate 
            ~input_file:opts.input_file 
            ~output_file 
            ~mappings
        in
        
        write_output (File map_filename) source_map_content;
        Printf.eprintf "Wrote source map %s\n" map_filename
      end else begin
        (* Write normal output without source maps *)
        let uplc_content = Cabol_uplc.Uplc_pp.string_of_program uplc_prog in
        write_output opts.output uplc_content
      end;
      
      exit 0
  | Error err ->
      Parse.print_error err;
      exit 1

let main () =
  try
    match Cli_args.parse_args () with
    | Parse filename -> parse_command filename
    | Ast filename -> ast_command filename
    | Cps filename -> cps_command filename
    | Compile opts -> compile_command opts
  with
  | Failure msg ->
      Printf.eprintf "Error: %s\n" msg;
      exit 1
  | Arg.Bad msg ->
      Printf.eprintf "%s" msg;
      exit 1
  | Arg.Help msg ->
      Printf.printf "%s" msg;
      exit 0

let () = main ()