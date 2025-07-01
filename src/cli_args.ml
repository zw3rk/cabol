(** Command-line argument parsing for CABOL compiler *)

type output_dest =
  | File of string
  | Stdout

type compile_options = {
  input_file : string;
  output : output_dest;
  source_map : bool;
  source_map_file : string option;
  optimization_level : Cabol_common.Optimization_level.t;
  compact : bool;
  copy_dirs : string list;
  validate : bool;
  verbose : bool;
}

type command =
  | Parse of string * string list  (* filename, copy_dirs *)
  | Ast of string * string list    (* filename, copy_dirs *)
  | Cps of string * string list    (* filename, copy_dirs *)
  | Compile of compile_options
  | Preprocess of string * string list  (* filename, copy_dirs *)

let parse_args () =
  let command = ref None in
  let input_file = ref "" in
  let output_file = ref None in
  let use_stdout = ref false in
  let source_map = ref false in
  let source_map_file = ref None in
  let optimization_level = ref None in
  let no_optimize = ref false in
  let compact = ref false in
  let copy_dirs = ref [] in
  let validate = ref false in
  let verbose = ref false in
  
  let set_command cmd =
    match !command with
    | None -> command := Some cmd
    | Some _ -> failwith "Multiple commands specified"
  in
  
  let specs = [
    ("-o", Arg.String (fun s -> output_file := Some s), 
     "FILE Output to FILE (use '-' for stdout)");
    ("--output", Arg.String (fun s -> output_file := Some s),
     "FILE Output to FILE (use '-' for stdout)");
    ("--stdout", Arg.Set use_stdout,
     " Output to stdout");
    ("--source-map", Arg.Set source_map,
     " Generate source map file");
    ("--source-map-file", Arg.String (fun s -> source_map_file := Some s),
     "FILE Write source map to FILE");
    ("-O", Arg.String (fun s -> optimization_level := Some (Cabol_common.Optimization_level.of_string s)),
     "LEVEL Set optimization level (0, 1, 2)");
    ("--no-optimize", Arg.Set no_optimize,
     " Disable optimizations (same as -O0)");
    ("--compact", Arg.Set compact,
     " Use compact output format (no indentation)");
    ("-I", Arg.String (fun s -> copy_dirs := s :: !copy_dirs),
     "DIR Add DIR to copybook search path");
    ("--copy-path", Arg.String (fun s -> copy_dirs := s :: !copy_dirs),
     "DIR Add DIR to copybook search path");
    ("--validate", Arg.Set validate,
     " Run validation checks on the contract");
    ("-v", Arg.Set verbose,
     " Enable verbose output");
    ("--verbose", Arg.Set verbose,
     " Enable verbose output");
  ] in
  
  let usage_msg = 
    "Usage: cabol <command> [options] <file>\n\
     Commands:\n\
     \ \ parse       Parse and validate a CABOL source file\n\
     \ \ ast         Parse and display the AST\n\
     \ \ cps         Transform to CPS and display\n\
     \ \ compile     Compile to UPLC\n\
     \ \ preprocess  Show preprocessed source (after COPY expansion)\n\
     \n\
     Options:"
  in
  
  let anon_fun arg =
    if !command = None then
      set_command arg
    else if !input_file = "" then
      input_file := arg
    else
      raise (Arg.Bad ("Unexpected argument: " ^ arg))
  in
  
  Arg.parse specs anon_fun usage_msg;
  
  (* Validate arguments *)
  let cmd = match !command with
    | None -> failwith "No command specified"
    | Some c -> c
  in
  
  if !input_file = "" then
    failwith "No input file specified";
  
  (* Determine output destination *)
  let output_dest = match !output_file, !use_stdout with
    | Some "-", _ | _, true -> Stdout
    | Some f, false -> File f
    | None, false ->
        (* Default output filename based on input *)
        match cmd with
        | "compile" ->
            let base = Filename.chop_extension !input_file in
            File (base ^ ".uplc")
        | _ -> Stdout
  in
  
  (* Build command *)
  match cmd with
  | "parse" -> Parse (!input_file, List.rev !copy_dirs)
  | "ast" -> Ast (!input_file, List.rev !copy_dirs)
  | "cps" -> Cps (!input_file, List.rev !copy_dirs)
  | "preprocess" -> Preprocess (!input_file, List.rev !copy_dirs)
  | "compile" ->
      let opts = {
        input_file = !input_file;
        output = output_dest;
        source_map = !source_map;
        source_map_file = !source_map_file;
        optimization_level = 
          (match !optimization_level, !no_optimize with
           | Some level, _ -> level
           | None, true -> Cabol_common.Optimization_level.O0
           | None, false -> Cabol_common.Optimization_level.default);
        compact = !compact || !source_map;  (* Compact is implied by source maps *)
        copy_dirs = List.rev !copy_dirs;  (* Reverse to maintain order *)
        validate = !validate;
        verbose = !verbose;
      } in
      Compile opts
  | _ -> failwith ("Unknown command: " ^ cmd)