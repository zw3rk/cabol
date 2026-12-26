(* Uniform uplC CLI. Parsing, lowering and evaluation are shared public seams. *)
open Cabol_uplc_c
open Cabol_backend
module C = Cabol_common.Cli_common
module P = Cabol_common.Check_policy
module T = Cabol_testing.Test_spec
module R = Cabol_testing.Test_runner
module B = Cabol_blaster.Blaster_family

exception Usage of string
let usage () =
  print_endline "Usage: uplcc COMMAND [FLAGS] FILE.upc [FLAGS]\n\
    Commands: compile, check, run (eval), cost, test, blaster, version\n\
    Common: -I DIR, --target TARGET, -O0..-O3, --unchecked[=CLASS,...], --checked[=all]\n\
    compile: -o FILE, --stdout, --flat (always emits FILE.uplc.map beside text output)\n\
    compile/check (uplcrane-v2 only): --cpp (clang -E -std=gnu11 -D__UPLC_V2__ -target wasm32; linemarkers preserved), -D NAME[=VAL], --mem-size BYTES|Nk|Nm\n\
    run/cost: --context DATA|@FILE, --datum DATA|@FILE, --redeemer DATA|@FILE, --pluc\n\
    test: --cases N, --seed N, --max-shrinks N, --pluc\n\
    blaster: -o DIR, --blaster-prep-fuel N, --blaster-solver-timeout N"

(* Wave P0: diagnostics render with source excerpts when the
   primary file can be read; otherwise the plain header. *)
let diag_source_cache : (string, string option) Hashtbl.t =
  Hashtbl.create 4

let diag_source_of_file filename =
  match Hashtbl.find_opt diag_source_cache filename with
  | Some s -> s
  | None ->
      let s =
        try
          let ic = open_in_bin filename in
          Fun.protect
            ~finally:(fun () -> close_in_noerr ic)
            (fun () ->
              Some (really_input_string ic (in_channel_length ic)))
        with _ -> None
      in
      Hashtbl.replace diag_source_cache filename s;
      s

let diagnostics ?source ds =
  List.iter
    (fun d ->
      let source =
        match source with
        | Some _ -> source
        | None -> (
            match (d : Diagnostic.t).primary with
            | Some p -> diag_source_of_file p.Diagnostic.filename
            | None -> None)
      in
      prerr_endline (Diagnostic.render_with_source ?source d))
    ds
let value_options = ["-I";"-D";"-O";"-o";"--output";"--target";"--context";"--datum";
    "--redeemer";"--cases";"--seed";"--max-shrinks";"--blaster-prep-fuel";
    "--blaster-solver-timeout";"--mem-size"]

let parse_mem_size text =
  let t = String.trim text in
  let lower = String.lowercase_ascii t in
  let ends suf s =
    let ls = String.length suf and lt = String.length s in
    lt >= ls && String.sub s (lt - ls) ls = suf
  in
  let num, mult =
    if ends "mib" lower then (String.sub t 0 (String.length t - 3), 1024 * 1024)
    else if ends "kib" lower then (String.sub t 0 (String.length t - 3), 1024)
    else if ends "m" lower then (String.sub t 0 (String.length t - 1), 1024 * 1024)
    else if ends "k" lower then (String.sub t 0 (String.length t - 1), 1024)
    else if ends "b" lower then (String.sub t 0 (String.length t - 1), 1)
    else (t, 1)
  in
  match int_of_string_opt (String.trim num) with
  | Some n when n > 0 -> n * mult
  | _ -> raise (Usage ("--mem-size requires <bytes|Nk|Nm>, got: " ^ text))
let get = function Ok x -> x | Error msg -> raise (Usage msg)

type options = {
  file : string; files : string list; flags : C.partition; includes : string list;
  level : Cabol_common.Optimization_level.t option;
  target : Backend_config.target option; flat : bool; checks : P.t option;
  cpp : bool; defines : string list;
  mem_size : int option;
}

(* uplC offers the conventional bare switches in addition to family class
   lists. Consume value-taking options intact so their values are never flags. *)
let normalize_checks args =
  let all = String.concat "," (List.map P.name P.all) in
  let rec loop = function
    | [] -> []
    | "--" :: rest -> "--" :: rest
    | name :: value :: rest when List.mem name value_options -> name :: value :: loop rest
    | "--unchecked=all" :: rest -> ("--unchecked=" ^ all) :: loop rest
    | ("--unchecked" | "--checked" as flag) :: rest ->
        let default = if flag = "--unchecked" then all else "all" in
        let valid text = text = "all" || match P.add_unchecked P.empty_cli text with Ok _ -> true | Error _ -> false in
        (match rest with
         | value :: tail when valid value ->
             let value = if value = "all" then default else value in
             (flag ^ "=" ^ value) :: loop tail
         | _ -> (flag ^ "=" ^ default) :: loop rest)
    | x :: rest -> x :: loop rest in
  loop args

let parse command args =
  let check_cli, args = match P.extract ~value_options (normalize_checks args) with
    | Ok x -> x | Error (_,msg) -> raise (Usage msg) in
  let extracted_target, extracted_flat, args =
    match Backend_config.extract_target_flags ~value_options args with
    | Ok (target, flat, rest) -> (target, flat, rest)
    | Error (_,msg) -> raise (Usage msg) in
  if extracted_flat && command <> "compile" then
    raise (Usage "--flat is only valid for the compile command");
  let flags = get (C.partition ~value_options args) in
  let common = ["-I";"-O";"--no-optimize";"--target"] in
  let accepted = common @ (match command with
    | "compile" -> ["-o";"--output";"--stdout";"--flat";"--source-map";"--cpp";"-D";"--mem-size"]
    | "check" -> ["--cpp";"-D";"--mem-size"]
    | "run" | "eval" | "cost" -> ["--context";"--datum";"--redeemer";"--pluc"]
    | "test" -> ["--cases";"--seed";"--max-shrinks";"--pluc"]
    | "blaster" -> ["-o";"--output";"--blaster-prep-fuel";"--blaster-solver-timeout"]
    | _ -> raise (Usage ("unknown command " ^ command))) in
  List.iter (fun (name,value) ->
    if not (List.mem name accepted) then raise (Usage ("unknown option " ^ name));
    if not (List.mem name value_options) && value <> None then
      raise (Usage (name ^ " does not take a value"))) flags.options;
  let flags = { flags with positionals = flags.positionals @ flags.trailing; trailing = [] } in
  let files =
    match flags.positionals with
    | [] -> raise (Usage "missing FILE")
    | fs -> fs
  in
  let file = List.hd files in
  (* Multi-TU input is an uplcrane-v2 compile/check surface: several
     .c files merge into one program (see compile_multi below). *)
  if List.length files > 1
     && not ((command = "compile" || command = "check")
             && extracted_target = Some Backend_config.Uplcrane_v2)
  then raise (Usage "more than one input file");
  let checks = if P.cli_requested check_cli then Some (P.merge ~cli:check_cli ~source:[]) else None in
  Option.iter P.report checks;
  let cpp = C.opt_present "--cpp" flags in
  (match cpp, extracted_target with
   | true, Some Backend_config.Uplcrane_v2 -> ()
   | true, _ -> raise (Usage "--cpp requires --target uplcrane-v2")
   | false, _ -> ());
  { file; files; flags; includes = C.opt_values "-I" flags;
    level = get (C.level_of_options flags.options);
    target = extracted_target; flat = extracted_flat; checks;
    cpp; defines = C.opt_values "-D" flags;
    mem_size = Option.map parse_mem_size (C.last_opt "--mem-size" flags) }

let source_file file = match Uplc_c.read_file file with
  | Ok source -> source
  | Error d -> diagnostics [d]; raise (Usage "cannot read input")

let source o = source_file o.file

(* [--cpp] bridge (uplcrane-v2 only): run [clang -E] for the wasm32 guest
   target and feed the preprocessed text to the v2 parser. Forwarded
   [-I]/[-D] flags reach clang; [$CLANG] overrides the binary. *)
let cpp_preprocess_file o file =
  let clang = Option.value (Sys.getenv_opt "CLANG") ~default:"clang" in
  let out_path = Filename.temp_file "uplcc-cpp-" ".i" in
  let err_path = Filename.temp_file "uplcc-cpp-" ".err" in
  let argv =
    Array.of_list
      ([ clang; "-E"; "-std=gnu11"; "-D__UPLC_V2__"; "-target"; "wasm32";
         "-fno-builtin" ]
       @ List.concat_map (fun d -> [ "-D"; d ]) o.defines
       @ List.concat_map (fun d -> [ "-I"; d ]) o.includes
       @ [ file; "-o"; out_path ])
  in
  let pid = Unix.fork () in
  if pid = 0 then begin
    (* The nix cc-wrapper injects hardening flags (e.g.
       [-fzero-call-used-regs]) that clang rejects for the wasm32
       target; clearing the hardening list makes preprocessing work
       both inside and outside the nix dev shell. *)
    Unix.putenv "NIX_HARDENING_ENABLE" "";
    let err_fd = Unix.openfile err_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600 in
    Unix.dup2 err_fd Unix.stderr;
    (try Unix.execvp clang argv with Unix.Unix_error _ -> ());
    exit 127
  end;
  let cleanup () =
    (try Sys.remove out_path with Sys_error _ -> ());
    (try Sys.remove err_path with Sys_error _ -> ())
  in
  let _, status = Unix.waitpid [] pid in
  let read_all p =
    try In_channel.with_open_bin p In_channel.input_all with Sys_error _ -> ""
  in
  let stderr_text = read_all err_path in
  let result =
    match status with
    | Unix.WEXITED 0 -> Ok (read_all out_path)
    | Unix.WEXITED n ->
        Error (Printf.sprintf "clang -E exited %d: %s" n (String.trim stderr_text))
    | _ -> Error ("clang -E terminated by signal: " ^ String.trim stderr_text)
  in
  cleanup ();
  match result with
  | Ok text -> text
  | Error msg -> raise (Usage msg)

let cpp_preprocess o = cpp_preprocess_file o o.file

let effective_source o =
  let text = source o in
  if o.cpp then cpp_preprocess o else text

let target_string o = Option.map Backend_config.string_of_target o.target

let config_of o =
  (* G4: [--mem-size] reaches the uplcrane-v2 backend through the
     same env channel as [UPLCC_V2_TABLE_ARITY]; the backend puts
     the shadow stack top at the top of that linear memory. *)
  (match o.mem_size with
   | Some n -> Unix.putenv "UPLCC_V2_MEM_SIZE" (string_of_int n)
   | None -> ());
  let cfg_target = Option.value o.target ~default:Backend_config.Cardano_uplc_v3 in
  let config =
    { (Uplc_c.default_config ()) with Backend_config.target = cfg_target }
  in
  if Backend_config.is_uplcrane_target cfg_target then
    { config with Backend_config.entry_mode = Backend_config.Main_zero }
  else config

let compile o source =
  let config = config_of o in
  let out = Uplc_c.compile_source_with ~config ~filename:o.file ~include_dirs:o.includes
      ?target:(target_string o) ?requested_optimization:o.level ?cabol_checks:o.checks source in
  diagnostics out.diagnostics;
  if Diagnostic.has_error out.diagnostics then None else out.artifacts

(* ---- multi-TU (uplcrane-v2 compile/check only) ---- *)

let load_tu_program o idx file =
  let text =
    if o.cpp then cpp_preprocess_file o file else source_file file
  in
  match
    Cabol_uplc_c.Uplc_c_v2_backend.parse_source ~filename:file
      ~include_dirs:o.includes
      ~tu_prefix:(Printf.sprintf "__tu%d_" idx) text
  with
  | Error d -> diagnostics [ d ]; raise (Usage "cannot parse input")
  | Ok prog -> prog

let merge_programs (progs : Uplc_c_v2_ast.program list) :
    Uplc_c_v2_ast.program =
  let merged_globals : (string, Uplc_c_v2_ast.global_def) Hashtbl.t = Hashtbl.create 32 in
  let initialized : (string, unit) Hashtbl.t = Hashtbl.create 32 in
  List.iter
    (fun (prog : Uplc_c_v2_ast.program) ->
      List.iter
        (function
          | Uplc_c_v2_ast.GlobalDecl g when not g.gextern ->
              (match Hashtbl.find_opt merged_globals g.gname with
               | None ->
                   Hashtbl.replace merged_globals g.gname g;
                   (match g.ginit with
                    | Some _ -> Hashtbl.replace initialized g.gname ()
                    | None -> ())
               | Some prev ->
                   (match prev.ginit, g.ginit with
                    | None, Some _ ->
                        Hashtbl.replace merged_globals g.gname g;
                        Hashtbl.replace initialized g.gname ()
                    | Some _, Some _ ->
                        raise
                          (Usage
                             ("multiple definition of global " ^ g.gname))
                    | _ -> ()))
          | _ -> ())
        prog.declarations)
    progs;
  let emitted : (string, unit) Hashtbl.t = Hashtbl.create 32 in
  let declarations =
    List.concat_map
      (fun (prog : Uplc_c_v2_ast.program) ->
        List.filter_map
          (function
            | Uplc_c_v2_ast.GlobalDecl g when g.gextern -> None
            | Uplc_c_v2_ast.GlobalDecl g ->
                if Hashtbl.mem emitted g.gname then None
                else begin
                  Hashtbl.replace emitted g.gname ();
                  Some (Uplc_c_v2_ast.GlobalDecl (Hashtbl.find merged_globals g.gname))
                end
            | d -> Some d)
          prog.declarations)
      progs
  in
  { declarations;
    structs = List.concat_map (fun (p : Uplc_c_v2_ast.program) -> p.structs) progs;
    enums = List.concat_map (fun (p : Uplc_c_v2_ast.program) -> p.enums) progs;
    pack_pragmas = List.concat_map (fun (p : Uplc_c_v2_ast.program) -> p.pack_pragmas) progs;
    target =
      (match progs with
       | first :: _ -> first.target
       | [] -> "") }

let compile_multi_outcome o =
  let progs = List.mapi (load_tu_program o) o.files in
  let prog = merge_programs progs in
  let out =
    Cabol_uplc_c.Uplc_c_v2_backend.compile_program ~config:(config_of o) prog
  in
  diagnostics out.diagnostics;
  if Diagnostic.has_error out.diagnostics then None else out.artifacts

let check_multi o =
  match compile_multi_outcome o with Some _ -> 0 | None -> 1

let parsed o source =
  match Uplc_c.parse_source ~filename:o.file ~include_dirs:o.includes source with
  | Error d -> Error d
  | Ok ast -> Ok (match o.target with None -> ast
    | Some tg -> { ast with Uplc_c_ast.target = Backend_config.string_of_target tg })

let write_atomic path contents =
  let temp = Filename.temp_file ~temp_dir:(Filename.dirname path) ".uplcc-" ".tmp" in
  Fun.protect ~finally:(fun () -> if Sys.file_exists temp then Sys.remove temp) (fun () ->
    Out_channel.with_open_bin temp (fun oc -> output_string oc contents);
    Sys.rename temp path)

let flat o (arts : Backend_artifacts.t) =
  let p = arts.uplc_program in
  let uplcrane_target = Option.bind o.target (fun tg ->
    if Backend_config.is_uplcrane_target tg then Some tg else None) in
  let has_ffi = Foreign_ffi.target_rejection Backend_config.Cardano_uplc_v3 p.term <> None in
  let encoded =
    match uplcrane_target with
    | Some tg ->
        let allow_ffi, allow_ext = Foreign_ffi.gate_for_target tg in
        let allow_v2 = Foreign_ffi.gate_for_target_v2 tg in
        Cabol_uplc.Flat_encode.encode_program_gated
          ~allow_uplcrane_ffi:allow_ffi ~allow_uplcrane_ext:allow_ext ~allow_uplcrane_v2:allow_v2 p.version p.term
    | None when has_ffi ->
        (* In-source #pragma target uplcrane without --target: the ext
           gate is a superset, and flat tags are identical. The v2 gate
           follows the term itself so in-source uplcrane-v2 programs
           (direct backend) encode without --target. *)
        Cabol_uplc.Flat_encode.encode_program_gated
          ~allow_uplcrane_ffi:true ~allow_uplcrane_ext:true
          ~allow_uplcrane_v2:(Cabol_uplc.Uplc_ast.term_contains_uplcrane_v2 p.term)
          p.version p.term
    | None -> Cabol_uplc.Flat_encode.encode_program p.version p.term
  in
  match encoded with
  | Some bytes -> bytes
  | None -> raise (Usage "compiled program cannot be encoded as Flat")

let output_path o = match C.last_opt "-o" o.flags, C.last_opt "--output" o.flags with
  | Some a, Some b when a <> b -> raise (Usage "conflicting output paths")
  | Some p, _ | _, Some p -> Some p
  | _ -> None

let emit_artifacts o arts =
  let stdout_output = C.opt_present "--stdout" o.flags in
  let output = output_path o in
  let is_flat = o.flat in
      let text = if is_flat then Bytes.to_string (flat o arts) else arts.uplc_text in
      if stdout_output then (output_string stdout text; flush stdout)
      else (
        let stem = try Filename.chop_extension o.file with Invalid_argument _ -> o.file in
        let path = Option.value output ~default:(stem ^ if is_flat then ".flat" else ".uplc") in
        let uplcrane = match o.target with
          | Some tg -> Backend_config.is_uplcrane_target tg
          | None -> Foreign_ffi.target_rejection Backend_config.Cardano_uplc_v3 arts.uplc_program.term <> None in
        (match arts.source_map_v3 with
         | Some map ->
             write_atomic (path ^ ".map") map;
             write_atomic path text;
             Printf.printf "wrote %s and %s.map\n" path path
         | None when uplcrane ->
             write_atomic path text;
             Printf.printf "wrote %s\n" path
         | None -> raise (Usage "backend did not produce the required source map")));
      0

let compile_command o source =
  let stdout_output = C.opt_present "--stdout" o.flags in
  let output = output_path o in
  if stdout_output && output <> None then raise (Usage "--stdout and -o cannot be combined");
  match compile o source with
  | None -> 1
  | Some arts -> emit_artifacts o arts

let compile_multi_command o =
  let stdout_output = C.opt_present "--stdout" o.flags in
  let output = output_path o in
  if stdout_output && output <> None then raise (Usage "--stdout and -o cannot be combined");
  match compile_multi_outcome o with
  | None -> 1
  | Some arts -> emit_artifacts o arts

let inputs o =
  let parse name = match C.last_opt name o.flags with
    | None -> None
    | Some text -> Some (get (Cli_eval.parse_data text)) in
  { Cli_eval.datum = parse "--datum"; redeemer = parse "--redeemer"; context = parse "--context" }

let evaluate command o source =
  let input = inputs o in
  match compile o source with
  | None -> 1
  | Some arts ->
      if C.opt_present "--pluc" o.flags || command = "cost" then
        (match Cli_eval.pluc_evaluate arts input with
         | Error msg ->
             if command = "cost" then List.iter print_endline (Cli_eval.cost_lines arts);
             prerr_endline msg; 1
         | Ok result ->
             if command = "cost" then (
               let costs = Pluc_process.cost_line_of_output
                   (Bytes.to_string result.stdout ^ Bytes.to_string result.stderr) in
               let cpu_mem = Option.map (fun (c : Pluc_process.cost) -> c.cpu,c.mem) costs in
               List.iter print_endline (Cli_eval.cost_lines ?cpu_mem arts))
             else (output_bytes stdout result.stdout; output_bytes stderr result.stderr);
             match result.status with Pluc_process.Exited 0 -> 0 | _ -> 1)
      else
        let result = Cli_eval.evaluate arts input in
        List.iter print_endline (Cli_eval.run_outcome_lines command result);
        if Eval_reference.is_unit_success result then 0
        else if Eval_reference.is_unsupported result then 3 else 1

let nonnegative o name default = match C.last_opt name o.flags with
  | None -> default
  | Some s -> match int_of_string_opt s with
      | Some n when n >= 0 -> n
      | _ -> raise (Usage (name ^ " requires a nonnegative integer"))

let tests o source =
  match compile o source with
  | None -> 1
  | Some arts ->
      match parsed o source with
      | Error d -> diagnostics [d]; 1
      | Ok ast ->
          match Uplc_c_pragmas.tests ast with
          | Error d -> diagnostics [d]; 2
          | Ok spec ->
              if not (T.has_tests spec) then raise (Usage "no #pragma test declarations");
              let seed = match C.last_opt "--seed" o.flags with
                | None -> 42L
                | Some s -> match Int64.of_string_opt s with
                    | Some n -> n | None -> raise (Usage "--seed requires a signed 64-bit integer") in
              let config : R.config = {
                cases = nonnegative o "--cases" 100; seed;
                max_shrinks = nonnegative o "--max-shrinks" 500;
                pluc = C.opt_present "--pluc" o.flags } in
              let result = R.run T.Uplc_c arts spec config in
              List.iter print_endline (R.summary_lines T.Uplc_c config result);
              if result.cases_failed = 0 then 0 else 1

let blaster o source =
  let output_dir = match output_path o with
    | Some p -> p | None -> raise (Usage "blaster requires -o DIR") in
  match parsed o source with
  | Error d -> diagnostics [d]; 1
  | Ok ast ->
      (* Compile first: native targets and ill-typed source must never emit proof artifacts. *)
      match compile o source with
      | None -> 1
      | Some arts ->
          match Uplc_c_pragmas.blaster ast with
          | Error d -> diagnostics [d]; 1
          | Ok (purpose, records, theorems) ->
              let prep_fuel = nonnegative o "--blaster-prep-fuel" 200000 in
              let solver_timeout = nonnegative o "--blaster-solver-timeout" 30000 in
              if prep_fuel = 0 || solver_timeout = 0 then
                raise (Usage "Blaster fuel and timeout must be positive");
              B.emit_project ~language:B.Uplc_c
                ~contract_id:(B.contract_id_of_filename o.file) ~purpose ~records
                ~constants:[] ~occurs:[] ~theorems ~uplc_text:arts.uplc_text
                ~flat_bytes:(flat o arts) ~prep_fuel ~solver_timeout ~output_dir ();
              Printf.printf "wrote Blaster project %s (proofs have not been run)\n" output_dir;
              0

let run_midnight_frontend args =
  Cabol_midnight_frontend.Frontend_cli.run
    ~bounded_source:
      { Cabol_midnight_frontend.Frontend_cli.claims_source =
           (fun ~filename ~source ->
             Cabol_uplc_c_midnight.Midnight_bounded_vector.claims_source ~filename ~source);
         check_source =
           (fun ~filename ~source ->
             Cabol_uplc_c_midnight.Midnight_bounded_vector.check_source ~filename ~source) }
    ~map_source:
      { Cabol_midnight_frontend.Frontend_cli.claims_source =
           (fun ~filename ~source ->
             Cabol_uplc_c_midnight.Midnight_map_check.claims_source ~filename ~source);
         check_source =
           (fun ~filename ~source ->
             Cabol_uplc_c_midnight.Midnight_map_check.check_source ~filename ~source) }
    ~privacy_source:
      { Cabol_midnight_frontend.Frontend_cli.claims_source =
           (fun ~filename ~source ->
             Cabol_uplc_c_midnight.Midnight_privacy_check.claims_source ~filename ~source);
         check_source =
           (fun ~filename ~source ->
             Cabol_uplc_c_midnight.Midnight_privacy_check.check_source ~filename ~source) }
    ~check_source:(fun ~filename ~source ->
      Cabol_uplc_c_midnight.Midnight_check.check_source ~filename ~source) args

let midnight_selected args =
  Cabol_midnight_frontend.Frontend_cli.selected
    ~claims_source:(fun ~filename ~source ->
      Cabol_uplc_c_midnight.Midnight_syntax.claims_source ~filename ~source
      || Cabol_uplc_c_midnight.Midnight_bounded_vector.claims_source ~filename ~source
      || Cabol_uplc_c_midnight.Midnight_map_check.claims_source ~filename ~source
      || Cabol_uplc_c_midnight.Midnight_privacy_check.claims_source ~filename ~source) args

let run () =
  match Array.to_list Sys.argv with
  | [_] | [_; "help"] | [_; "--help"] | [_; "-h"] -> usage (); 0
  | [_; "version"] | [_; "--version"] ->
      print_endline (C.version_banner ~tool:"uplcc" ~version:"0.9.3"
        ~language_id:Uplc_c.language_id); 0
  | _ :: ("midnight" :: _ as margs) -> run_midnight_frontend margs
  | _ :: command :: args ->
      if command = "midnight" then run_midnight_frontend (command :: args)
      else if midnight_selected (command :: args) then
        run_midnight_frontend (command :: args)
      else if args = ["--help"] || args = ["-h"] then (usage (); 0) else
      let o = parse command args in
      if List.length o.files > 1 then
        (match command with
         | "compile" -> compile_multi_command o
         | "check" -> check_multi o
         | _ -> raise (Usage "more than one input file"))
      else
      let text = effective_source o in
      (match command with
       | "compile" -> compile_command o text
       | "check" ->
           let ds = Uplc_c.check_source ~filename:o.file ~include_dirs:o.includes ?target:(target_string o) text in
           diagnostics ds; if Diagnostic.has_error ds then 1 else 0
       | "run" | "eval" | "cost" -> evaluate command o text
       | "test" -> tests o text
       | "blaster" -> blaster o text
       | _ -> raise (Usage ("unknown command " ^ command)))
  | [] -> 2

let () =
  let code = try run () with
    | Usage message -> prerr_endline ("uplcc: " ^ message); 2
    | Sys_error message | Failure message -> prerr_endline ("uplcc: " ^ message); 1
    | Unix.Unix_error (e, op, arg) ->
        prerr_endline (Printf.sprintf "uplcc: %s %s: %s" op arg (Unix.error_message e)); 1
    | Invalid_argument message ->
        prerr_endline (Cabol_backend.Diagnostic.to_string
          (Cabol_backend.Diagnostic.error ~code:"BE-INTERNAL"
             ~message:("internal compiler error: " ^ message)
             ~help:"internal compiler error — please report" ()));
        1
    | Assert_failure _ ->
        prerr_endline (Cabol_backend.Diagnostic.to_string
          (Cabol_backend.Diagnostic.error ~code:"BE-INTERNAL"
             ~message:"internal compiler error: assertion failure"
             ~help:"internal compiler error — please report" ()));
        1 in
  exit code
