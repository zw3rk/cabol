[@@@warning "-26-27-32"]
(* uplC++ public API: C++17 sources -> Uplc_c_v2_ast.program -> UPLC. *)
open Cabol_backend

let language_id = "uplcxx"
let language_version = "0.9.2"

let freestanding_include_dir () =
  let exe_dir = Filename.dirname Sys.executable_name in
  let cwd = Sys.getcwd () in
  let candidates =
    [ exe_dir ^ "/include";
      exe_dir ^ "/../include";
      exe_dir ^ "/../../../src/uplc_cxx/include";
      exe_dir ^ "/../../../../src/uplc_cxx/include";
      cwd ^ "/src/uplc_cxx/include";
      cwd ^ "/../src/uplc_cxx/include" ] in
  let exists p =
    try Sys.file_exists (p ^ "/uplcxx_rt.hpp") with _ -> false in
  List.find_opt exists candidates

let lower_sources_to_c ?(exports = []) ?(include_dirs = []) ?(defines = []) inputs =
  let include_dirs =
    match freestanding_include_dir () with
    | Some d when not (List.mem d include_dirs) -> include_dirs @ [ d ]
    | _ -> include_dirs in
  let rec parse_all tu acc = function
    | [] -> Ok (List.rev acc)
    | (filename, source, preprocessed) :: rest ->
        (match Uplc_cxx_parse.parse ~tu ~filename ~include_dirs ~cpp:preprocessed ~defines source with
         | Ok prog ->
             (match prog.Uplc_cxx_ast.tus with
              | [ t ] -> parse_all (tu + 1) (t :: acc) rest
              | _ -> parse_all (tu + 1) acc rest)
         | Error d -> Error d) in
  let timing = Sys.getenv_opt "UPLCXX_TIMING" <> None in
  let log msg = if timing then Printf.eprintf "[uplcxx-timing] %s\n%!" msg in
  match parse_all 0 [] inputs with
  | Error d -> Error d
  | Ok tus ->
      log (Printf.sprintf "parsed %d TU(s)" (List.length tus));
      let r = Uplc_cxx_lower.lower_program_to_c { Uplc_cxx_ast.tus } exports in
      (match r with Ok s -> log (Printf.sprintf "lowered: %d bytes of C" (String.length s)) | Error _ -> ());
      r

let compile_sources ?exports ?include_dirs ?defines inputs =
  match lower_sources_to_c ?exports ?include_dirs ?defines inputs with
  | Error d ->
      { Compile.artifacts = None; diagnostics = [ d ] }
  | Ok c_text ->
      (match Sys.getenv_opt "UPLCXX_DUMP_C" with
       | Some path ->
           (try Out_channel.with_open_text path (fun oc -> output_string oc c_text) with _ -> ())
       | None -> ());
      (match Cabol_uplc_c.Uplc_c_v2_backend.parse_source ~filename:"<uplcxx-generated>" c_text with
       | Error d ->
           { Compile.artifacts = None; diagnostics = [ d ] }
       | Ok prog ->
           Cabol_uplc_c.Uplc_c_v2_backend.compile_program prog)
