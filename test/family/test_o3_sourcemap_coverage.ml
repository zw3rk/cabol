(** O3 source-map coverage of the five locked FC01 fixtures (ruling 25).

    Each locked fixture compiles at the default (O3) through its real
    public CLI. Its emitted map must decode with the repository's own
    V3 decoder, name exactly the compiled fixture, and retain at least
    the pinned [names] count (measured at the O3 default; full maps
    need -O1). *)

open OUnit2

module Map = Cabol_backend.Source_map_v3

let project_root =
  let rec loop directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then directory
    else
      let parent = Filename.dirname directory in
      if parent = directory then failwith "could not find project root" else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

let read_file path =
  let channel = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr channel) (fun () ->
      really_input_string channel (in_channel_length channel))

let status_code = function
  | Unix.WEXITED code -> code
  | Unix.WSIGNALED signal -> 128 + signal
  | Unix.WSTOPPED signal -> 128 + signal

let run_cli exe args =
  let argv = Array.of_list (exe :: args) in
  let stdout_channel, stdin_channel, stderr_channel =
    Unix.open_process_args_full exe argv (Unix.environment ())
  in
  close_out stdin_channel;
  let buffer channel =
    let out = Buffer.create 1024 in
    (try while true do Buffer.add_channel out channel 4096 done with End_of_file -> ());
    Buffer.contents out
  in
  let stdout = buffer stdout_channel in
  let stderr = buffer stderr_channel in
  let status = status_code (Unix.close_process_full (stdout_channel, stdin_channel, stderr_channel)) in
  status, stdout, stderr

let test_fixture ~lang ~exe ~fixture ~map_args ~min_names _ =
  let exe = Filename.concat project_root exe in
  let fixture = Filename.concat project_root fixture in
  assert_bool ("missing CLI: " ^ exe) (Sys.file_exists exe);
  assert_bool ("missing fixture: " ^ fixture) (Sys.file_exists fixture);
  let uplc = Filename.temp_file ("o3-coverage-" ^ lang ^ "-") ".uplc" in
  let map_path = uplc ^ ".map" in
  Fun.protect
    ~finally:(fun () -> List.iter (fun p -> try Sys.remove p with _ -> ()) [ uplc; map_path ])
    (fun () ->
      let args = [ "compile"; fixture; "-o"; uplc ] @ map_args lang uplc map_path in
      let status, _, stderr = run_cli exe args in
      assert_equal ~printer:string_of_int ~msg:(lang ^ " compile exit: " ^ stderr) 0 status;
      assert_bool (lang ^ " wrote UPLC") (Sys.file_exists uplc);
      assert_bool (lang ^ " wrote map") (Sys.file_exists map_path);
      let uplc_text = read_file uplc in
      let map_text = read_file map_path in
      let decoded =
        match Map.validate_generated_text ~empty_policy:Map.Require_nonempty
                ~generated_text:uplc_text map_text with
        | Ok decoded -> decoded
        | Error error ->
            assert_failure (lang ^ " map is not valid V3: " ^ Map.error_to_string error)
      in
      let stats = decoded.Map.stats in
      let mappings = decoded.Map.named_mappings in
      assert_bool (lang ^ " map has named mappings") (mappings <> []);
      List.iter
        (fun (mapping : Map.named_mapping) ->
          assert_equal ~msg:(lang ^ " mapping source") ~printer:(fun s -> s)
            fixture mapping.Map.source)
        mappings;
      assert_bool
        (Printf.sprintf "%s O3 names %d below pinned %d" lang
           stats.Map.name_count min_names)
        (stats.Map.name_count >= min_names))

let source_map _ _ _ = [ "--source-map" ]

let karda_map _ _ map_path = [ "--map-output"; map_path ]

let suite =
  "o3-sourcemap-coverage" >::: [
    "cabol" >:: test_fixture ~lang:"cabol" ~exe:"_build/default/src/cabol.exe"
      ~fixture:"test/family/locked_fc01/family_vesting_claim.cabol"
      ~map_args:source_map ~min_names:120;
    "adabasic" >:: test_fixture ~lang:"adabasic"
      ~exe:"_build/default/src/adabasic/adabasic_main.exe"
      ~fixture:"test/family/locked_fc01/family_vesting_claim.abas"
      ~map_args:source_map ~min_names:108;
    "karda" >:: test_fixture ~lang:"karda"
      ~exe:"_build/default/src/karda/karda_main.exe"
      ~fixture:"test/family/locked_fc01/family_vesting_claim.karda"
      (* PV11 case+dropList, 2026-10-19: 104 -> 103; the rewritten
         programs no longer emit the shared f_ifThenElse prelude
         binding, so its one named map span is gone. Map still
         validates as V3 and names the fixture; verdicts unchanged
         per measure+guard equality. *)
      ~map_args:karda_map ~min_names:103;
    "pascard" >:: test_fixture ~lang:"pascard"
      ~exe:"_build/default/src/pascard/pascard_main.exe"
      ~fixture:"test/family/locked_fc01/family_vesting_claim.pascard"
      (* PV11 case+dropList, 2026-10-19: 108 -> 107, same removed
         prelude span as karda above. *)
      ~map_args:source_map ~min_names:107;
    "cardalog" >:: test_fixture ~lang:"cardalog"
      ~exe:"_build/default/src/cardalog/cardalog_main.exe"
      ~fixture:"test/family/locked_fc01/family_vesting_claim.clog"
      ~map_args:source_map ~min_names:119;
  ]

let () = run_test_tt_main suite
