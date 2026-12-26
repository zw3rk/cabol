[@@@warning "-26-27-32-39"]
(* uplC++ CLI: freestanding C++17 -> uplcrane-v2 UPLC/Flat.
   [--cpp] delegates ONLY macro/header preprocessing to
   [clang++ -E -std=c++17 -D__UPLC_V2__ -D__UPLCXX__]; all parsing,
   resolution, monomorphization and lowering happen in OCaml. *)
module D = Cabol_backend.Diagnostic
module C = Cabol_common.Cli_common

exception Usage of string

let usage () =
  print_endline "Usage: uplcxx compile --target uplcrane-v2 [--cpp] [--flat] [-I DIR] [-D MACRO] [--export SYM] [-O0|-O1|-O2|-O3] FILE.cpp [...] -o OUT.flat\n\
    Also: uplcxx --version, uplcxx --help\n\
    --flat emits Flat; without it, .uplc text is emitted.\n\
    [--cpp] preprocesses with clang++ -E (freestanding headers shipped in src/uplc_cxx/include)."

let read_file path =
  try
    let ic = open_in_bin path in
    Fun.protect ~finally:(fun () -> close_in_noerr ic)
      (fun () -> really_input_string ic (in_channel_length ic))
  with Sys_error msg -> raise (Usage msg)

let value_options = [ "-I"; "-D"; "-o"; "--output"; "--target"; "--export" ]

let diagnostics_for (files : string list) (ds : D.t list) =
  let cache = Hashtbl.create 8 in
  let source_of filename =
    match Hashtbl.find_opt cache filename with
    | Some s -> s
    | None ->
        let s =
          if List.mem filename files then
            (try Some (read_file filename) with _ -> None)
          else None in
        Hashtbl.replace cache filename s;
        s in
  List.iter (fun (d : D.t) ->
    let source =
      match d.primary with
      | Some p -> source_of p.filename
      | None -> None in
    prerr_endline (D.render_with_source ?source d)) ds

let freestanding_dir_arg () =
  match Sys.getenv_opt "UPLCXX_INCLUDE" with
  | Some d -> [ "-I"; d ]
  | None ->
      (match Cabol_uplc_cxx.Uplc_cxx.freestanding_include_dir () with
       | Some d -> [ "-I"; d ]
       | None -> [])

let cpp_preprocess_file ~defines ~includes file =
  
  let clangxx =
    match Sys.getenv_opt "CLANGXX" with
    | Some p -> p
    | None ->
        (match Sys.getenv_opt "CLANG" with
         | Some p -> p
         | None -> "clang++") in
  let out_path = Filename.temp_file "uplcxx-cpp-" ".i" in
  let err_path = Filename.temp_file "uplcxx-cpp-" ".err" in
  let argv =
    Array.of_list
      ([ clangxx; "-E"; "-std=c++17"; "-D__UPLC_V2__"; "-D__UPLCXX__";
         "-fno-exceptions"; "-fno-rtti" ]
       @ freestanding_dir_arg ()
       @ List.concat_map (fun d -> [ "-D"; d ]) defines
       @ List.concat_map (fun d -> [ "-I"; d ]) includes
       @ [ file; "-o"; out_path ]) in
  let pid = Unix.fork () in
  if pid = 0 then begin
    Unix.putenv "NIX_HARDENING_ENABLE" "";
    let err_fd = Unix.openfile err_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600 in
    Unix.dup2 err_fd Unix.stderr;
    (try Unix.execvp clangxx argv with Unix.Unix_error _ -> ());
    exit 127
  end;
  let _, status = Unix.waitpid [] pid in
  let read_all p =
    try In_channel.with_open_bin p In_channel.input_all with Sys_error _ -> "" in
  let stderr_text = read_all err_path in
  let output = read_all out_path in
  (try Sys.remove out_path with Sys_error _ -> ());
  (try Sys.remove err_path with Sys_error _ -> ());
  match status with
  | Unix.WEXITED 0 -> output
  | Unix.WEXITED n ->
      raise (Usage (Printf.sprintf "clang++ -E exited %d: %s" n (String.trim stderr_text)))
  | _ -> raise (Usage ("clang++ -E terminated by signal: " ^ String.trim stderr_text))

let flat_bytes (arts : Cabol_backend.Backend_artifacts.t) : bytes =
  let p = arts.uplc_program in
  let tg = Cabol_backend.Backend_config.Uplcrane_v2 in
  let allow_ffi, allow_ext = Cabol_backend.Foreign_ffi.gate_for_target tg in
  let allow_v2 = Cabol_backend.Foreign_ffi.gate_for_target_v2 tg in
  match Cabol_uplc.Flat_encode.encode_program_gated
          ~allow_uplcrane_ffi:allow_ffi ~allow_uplcrane_ext:allow_ext
          ~allow_uplcrane_v2:allow_v2 p.version p.term with
  | Some b -> b
  | None -> raise (Usage "compiled program cannot be encoded as Flat")

let write_atomic path contents =
  let temp = Filename.temp_file ~temp_dir:(Filename.dirname path) ".uplcxx-" ".tmp" in
  Fun.protect
    ~finally:(fun () -> if Sys.file_exists temp then Sys.remove temp)
    (fun () ->
      Out_channel.with_open_bin temp (fun oc -> output_bytes oc contents);
      Sys.rename temp path)

type options = {
  files : string list;
  includes : string list;
  defines : string list;
  exports : string list;
  cpp : bool;
  flat : bool;
  stdout_out : bool;
  output : string option;
}

let parse_args (args : string list) : options =
  let files = ref [] in
  let includes = ref [] in
  let defines = ref [] in
  let exports = ref [] in
  let cpp = ref false in
  let flat = ref false in
  let stdout_out = ref false in
  let output = ref None in
  let target = ref None in
  let i = ref 0 in
  let arr = Array.of_list args in
  let need_value flag =
    incr i;
    if !i >= Array.length arr then raise (Usage (flag ^ " requires a value"));
    arr.(!i) in
  while !i < Array.length arr do
    let a = arr.(!i) in
    (match a with
     | "--cpp" -> cpp := true
     | "--flat" -> flat := true
     | "--stdout" -> stdout_out := true
     | "--target" -> target := Some (need_value a)
     | "--export" -> exports := need_value a :: !exports
     | "--output" -> output := Some (need_value a)
     | "-o" -> output := Some (need_value a)
     | "-I" -> includes := need_value a :: !includes
     | "-D" -> defines := need_value a :: !defines
     | _ when a = "-O0" || a = "-O1" || a = "-O2" || a = "-O3" || a = "-Os" -> ()
     | _ when String.length a > 2 && String.starts_with ~prefix:"-I" a ->
         includes := String.sub a 2 (String.length a - 2) :: !includes
     | _ when String.length a > 2 && String.starts_with ~prefix:"-D" a ->
         defines := String.sub a 2 (String.length a - 2) :: !defines
     | _ when String.length a > 2 && String.starts_with ~prefix:"-o" a ->
         output := Some (String.sub a 2 (String.length a - 2))
     | _ when String.starts_with ~prefix:"--export=" a ->
         exports := String.sub a 9 (String.length a - 9) :: !exports
     | _ when String.starts_with ~prefix:"--target=" a ->
         target := Some (String.sub a 9 (String.length a - 9))
     | _ when String.starts_with ~prefix:"-" a ->
         raise (Usage ("unknown option " ^ a))
     | _ -> files := a :: !files);
    incr i
  done;
  (match !target with
   | Some "uplcrane-v2" | None -> ()
   | Some t -> raise (Usage ("unsupported --target '" ^ t ^ "' (uplcxx supports uplcrane-v2)")));
  if !files = [] then raise (Usage "no input files");
  if !stdout_out && !output <> None then raise (Usage "--stdout and -o cannot be combined");
  { files = List.rev !files; includes = List.rev !includes;
    defines = List.rev !defines; exports = List.rev !exports;
    cpp = !cpp; flat = !flat; stdout_out = !stdout_out; output = !output }

let compile_command (o : options) : int =
  let inputs =
    List.map (fun f ->
      if o.cpp then (f, cpp_preprocess_file ~defines:o.defines ~includes:o.includes f, true)
      else (f, read_file f, false)) o.files in
  let outcome =
    Cabol_uplc_cxx.Uplc_cxx.compile_sources ~exports:o.exports ~include_dirs:o.includes
      ~defines:o.defines inputs in
  diagnostics_for o.files outcome.diagnostics;
  if D.has_error outcome.diagnostics then 1 else
  match outcome.artifacts with
  | None -> 1
  | Some arts ->
      let is_flat = o.flat in
      let bytes =
        if is_flat then flat_bytes arts
        else Bytes.of_string arts.uplc_text in
      if o.stdout_out then (output_bytes stdout bytes; flush stdout; 0)
      else begin
        let stem =
          try Filename.chop_extension (List.hd o.files) with Invalid_argument _ -> List.hd o.files in
        let path =
          match o.output with
          | Some p -> p
          | None -> stem ^ (if is_flat then ".flat" else ".uplc") in
        write_atomic path bytes;
        Printf.printf "wrote %s\n" path;
        0
      end

let run () =
  match Array.to_list Sys.argv with
  | [_] | [_; "help"] | [_; "--help"] | [_; "-h"] -> usage (); 0
  | [_; "version"] | [_; "--version"] ->
      print_endline (C.version_banner ~tool:"uplcxx" ~version:"0.9.3" ~language_id:"uplcxx"); 0
  | _ :: "compile" :: args ->
      if args = [ "--help" ] || args = [ "-h" ] then (usage (); 0)
      else compile_command (parse_args args)
  | _ :: ("--version" :: _) ->
      print_endline (C.version_banner ~tool:"uplcxx" ~version:"0.9.3" ~language_id:"uplcxx"); 0
  | _ :: ("--help" :: _) | _ :: ("-h" :: _) -> usage (); 0
  | _ :: cmd :: _ -> raise (Usage ("unknown command " ^ cmd))
  | [] -> 2

let () =
  let code =
    try run ()
    with
    | Usage message -> prerr_endline ("uplcxx: " ^ message); 2
    | Sys_error message | Failure message -> prerr_endline ("uplcxx: " ^ message); 1
    | Unix.Unix_error (e, op, arg) ->
        prerr_endline (Printf.sprintf "uplcxx: %s %s: %s" op arg (Unix.error_message e)); 1
    | Invalid_argument message ->
        prerr_endline (D.to_string
          (D.error ~code:"UPLCXX-EINTERNAL"
             ~message:("internal compiler error: " ^ message)
             ~help:"internal compiler error — please report" ()));
        1
    | Assert_failure _ ->
        prerr_endline (D.to_string
          (D.error ~code:"UPLCXX-EINTERNAL"
             ~message:"internal compiler error: assertion failure"
             ~help:"internal compiler error — please report" ()));
        1 in
  exit code
