(** Main entry point for the CABOL compiler *)

open Cabol_parser

let usage = "Usage: cabol <command> [options] <file>\n\
Commands:\n\
  parse    Parse and validate a CABOL source file\n\
  ast      Parse and display the AST\n\
  cps      Transform to CPS and display\n\
  compile  Compile to UPLC\n"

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

let compile_command filename =
  match Parse.parse_file filename with
  | Ok program ->
      let cps_prog = Cabol_cps.Transform.transform_program program in
      let optimized_prog = Cabol_cps.Optimize.optimize_program cps_prog in
      
      (* Analyze field usage and collect field information *)
      let field_info = Cabol_cps.Field_analysis.analyze_program program optimized_prog in
      
      (* Check if the body uses field access *)
      let rec uses_field_access = function
        | Cabol_cps.Cps_ast.TSelect _ -> true
        | Cabol_cps.Cps_ast.TLet (_, _, body) -> uses_field_access body
        | Cabol_cps.Cps_ast.TIf (_, t, e) -> uses_field_access t || uses_field_access e
        | Cabol_cps.Cps_ast.TCase (_, cases, def) ->
            List.exists (fun (_, t) -> uses_field_access t) cases ||
            (match def with None -> false | Some t -> uses_field_access t)
        | _ -> false
      in
      (* Only strip bindings if no field access is used *)
      let body = 
        if uses_field_access optimized_prog.body then
          (* Keep the bindings, but we need to handle them properly in codegen *)
          optimized_prog.body
        else
          (* Strip the initial datum/redeemer/context bindings *)
          let rec strip_initial_bindings = function
            | Cabol_cps.Cps_ast.TLet ("datum", Cabol_cps.Cps_ast.TPrimApp (Cabol_cps.Cps_ast.PGetDatum, [], _), rest) ->
                strip_initial_bindings rest
            | Cabol_cps.Cps_ast.TLet ("redeemer", Cabol_cps.Cps_ast.TPrimApp (Cabol_cps.Cps_ast.PGetRedeemer, [], _), rest) ->
                strip_initial_bindings rest
            | Cabol_cps.Cps_ast.TLet ("scriptContext", Cabol_cps.Cps_ast.TPrimApp (Cabol_cps.Cps_ast.PGetScriptContext, [], _), rest) ->
                strip_initial_bindings rest
            | term -> term
          in
          strip_initial_bindings optimized_prog.body
      in
      
      (* Convert field info to the format expected by codegen *)
      let codegen_field_info = Cabol_uplc.Codegen_textual.FieldInfo.{
        datum_fields = field_info.datum_fields;
        redeemer_fields = field_info.redeemer_fields;
        context_fields = field_info.context_fields;
      } in
      
      (* Use the CPS program's parameters to generate the validator with field info *)
      let uplc_prog = 
        Cabol_uplc.Codegen_textual.generate_validator_program_with_field_info 
          codegen_field_info optimized_prog.params body 
      in
      print_string (Cabol_uplc.Uplc_pp.string_of_program uplc_prog);
      exit 0
  | Error err ->
      Parse.print_error err;
      exit 1

let main () =
  if Array.length Sys.argv < 3 then begin
    Printf.printf "%s" usage;
    exit 1
  end;
  
  let command = Sys.argv.(1) in
  let filename = Sys.argv.(Array.length Sys.argv - 1) in
  
  match command with
  | "parse" -> parse_command filename
  | "ast" -> ast_command filename
  | "cps" -> cps_command filename
  | "compile" -> compile_command filename
  | _ ->
      Printf.eprintf "Unknown command: %s\n%s" command usage;
      exit 1

let () = main ()