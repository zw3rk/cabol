(* CardaLog source-map audit (lane 87, item 2).

   Every CardaLog route's .uplc.map must name only resolvable sources and
   every mapped original position must exist in the file it names (the
   Karda locked-route class: library/template coordinates attributed to
   the user's file). The line-surface always-accept leg additionally pins
   its construct line: the leg's site is the statement's own source line,
   so a file whose [always_accept.] sits below leading comments must not
   map its code at file top. *)

open OUnit2

module Surface = Cabol_cardalog.Surface
module Lower = Cabol_cardalog.Locked_lower
module Tooling = Cabol_cardalog.Cardalog_tooling
module FP = Cabol_cardalog.Family_ports
module Reader = Cabol_backend.Source_map_v3_reader

let root =
  match Sys.getenv_opt "CARDALOG_WORKSPACE_ROOT" with
  | Some root -> root
  | None -> Sys.getcwd ()

let read path = In_channel.with_open_text path In_channel.input_all

let source_lines content = String.split_on_char '\n' content

let check_artifact ~label ~source_name ~source_content ~uplc_text map_text =
  let decoded =
    match Reader.decode ~empty_policy:Reader.Require_nonempty map_text with
    | Error error ->
        assert_failure
          (label ^ ": map decode: "
          ^ Reader.error_to_string error)
    | Ok decoded -> decoded
  in
  (match
     Reader.validate_generated_text ~generated_text:uplc_text map_text
   with
  | Error error ->
      assert_failure
        (label ^ ": generated text: " ^ Reader.error_to_string error)
  | Ok _ -> ());
  let lines = Array.of_list (source_lines source_content) in
  List.iter
    (fun (m : Reader.named_mapping) ->
      assert_equal ~msg:(label ^ ": source") ~printer:(fun s -> s) source_name
        m.Reader.source;
      assert_bool
        (label
        ^ Printf.sprintf ": line %d not in %s (%d lines)" m.Reader.original_line
            source_name (Array.length lines))
        (0 <= m.Reader.original_line && m.Reader.original_line < Array.length lines);
      let len = String.length lines.(m.Reader.original_line) in
      assert_bool
        (label
        ^ Printf.sprintf ": col %d past end of %s line %d (len %d)"
            m.Reader.original_column source_name
            (m.Reader.original_line + 1)
            len)
        (0 <= m.Reader.original_column && m.Reader.original_column <= len))
    decoded.Reader.named_mappings

let backend_artifact ~label outcome =
  let open Cabol_backend in
  match outcome.Compile.artifacts with
  | None ->
      assert_failure
        (label ^ ": no artifacts: "
        ^ String.concat "\n"
            (List.map Diagnostic.to_string outcome.Compile.diagnostics))
  | Some arts -> (
      match arts.Backend_artifacts.source_map_v3 with
      | None -> assert_failure (label ^ ": no source map emitted")
      | Some map -> (arts.Backend_artifacts.uplc_text, map))

let audit_locked () =
  let rel = "test/family/locked_fc01/family_vesting_claim.clog" in
  let source = read (Filename.concat root rel) in
  let uplc_text, map_text =
    match Lower.compile_with ~filename:rel source with
    | Error error ->
        assert_failure ("locked: " ^ error.code ^ ": " ^ error.message)
    | Ok compiled -> backend_artifact ~label:"locked" compiled.Lower.outcome
  in
  check_artifact ~label:"locked" ~source_name:rel ~source_content:source
    ~uplc_text map_text

let audit_bounded () =
  let rel = "test/cardalog/fixtures/lc2_bounded_auth.clog" in
  let path = Filename.concat root rel in
  let source = read path in
  match
    Tooling.compile_bounded_auth_structured ~params_sidecar:None ~input_file:path
  with
  | Error failure ->
      assert_failure ("bounded: " ^ Tooling.format_compile_failure failure)
  | Ok artifact ->
      check_artifact ~label:"bounded" ~source_name:path ~source_content:source
        ~uplc_text:artifact.Tooling.uplc_text
        artifact.Tooling.source_map

let audit_typed ~label rel =
  let path = Filename.concat root rel in
  let source = read path in
  match FP.try_typed_residual_with ~filename:rel source with
  | None -> assert_failure (label ^ ": no route claimed " ^ rel)
  | Some outcome ->
      let uplc_text, map_text = backend_artifact ~label outcome in
      check_artifact ~label ~source_name:rel ~source_content:source ~uplc_text
        map_text

let test_typed_ports _ =
  audit_typed ~label:"fc05-claim"
    "examples/family/contracts/FC05-vault-claim-cancel/cardalog/claim.clog";
  audit_typed ~label:"fc05-dispatch"
    "examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog";
  audit_typed ~label:"fc06-dispatch"
    "examples/family/contracts/FC06-htlc-hashlock/cardalog/dispatch.clog";
  audit_typed ~label:"validity-only" "examples/cardalog/shared_valid_from.clog"

(* The line-surface always-accept leg's site is the statement's own source
   line. The construct sits on line 4 here, so every located segment must
   sit on line 4 (0-based 3): file top (line 1, the comments) would be the
   old hardcoded site. *)
let always_accept_source =
  "% audit probe: the construct sits below leading comments.\n\
   % second comment line.\n\
   % third comment line.\n\
   always_accept.\n"

let test_always_accept_construct_line _ =
  let name = "audit_always_accept.clog" in
  let outcome = Surface.compile_with ~name always_accept_source in
  let uplc_text, map_text = backend_artifact ~label:"always-accept" outcome in
  let decoded =
    match Reader.decode ~empty_policy:Reader.Require_nonempty map_text with
    | Error error ->
        assert_failure
          ("always-accept: map decode: " ^ Reader.error_to_string error)
    | Ok decoded -> decoded
  in
  assert_bool "always-accept: empty map" (decoded.Reader.named_mappings <> []);
  List.iter
    (fun (m : Reader.named_mapping) ->
      assert_equal ~msg:"always-accept: source" ~printer:(fun s -> s) name
        m.Reader.source;
      assert_equal ~msg:"always-accept: construct line" ~printer:string_of_int
        3 m.Reader.original_line)
    decoded.Reader.named_mappings;
  check_artifact ~label:"always-accept" ~source_name:name
    ~source_content:always_accept_source ~uplc_text map_text

let suite =
  "cardalog source map audit"
  >::: [
         "locked positions exist" >:: (fun _ -> audit_locked ());
         "bounded positions exist" >:: (fun _ -> audit_bounded ());
         "typed ports positions exist" >:: test_typed_ports;
         "always-accept maps its construct line"
         >:: test_always_accept_construct_line;
       ]

let () = run_test_tt_main suite
