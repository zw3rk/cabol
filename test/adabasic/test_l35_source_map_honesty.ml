(* L35 — contract CLI map honesty and dead crash arms.

   The source-named compile route installed an empty, lying [.map] when the
   artifact carried no source map ([None -> ""], publishing 0 bytes) and
   printed [map=0] in its summary; unreachable arms escaped as
   [invalid_arg] ("source-named validators are prepared separately",
   "format and explain use their dedicated routes"). The fix: a compile
   without a source map is a typed refusal (nothing written), the summary
   reports [map=unavailable], and the crash arms use the CLI's typed /
   controlled refusal channels. The deep arms stay unreachable by
   construction — compile-time [-o] enforcement (ABAS-CLI-CONTRACT-OUTPUT)
   keeps the output-path guard dead — so the trio pins the reachable
   honesty contract end to end.

   {ul
   {- {b +} the source-named compile publishes a REAL non-empty .map and its
      summary's map count matches the published bytes;}
   {- {b −} compiling without the mandatory [-o] refuses with
      [ABAS-CLI-CONTRACT-OUTPUT] — the enforcement that keeps the
      output-path invalid_arg arm unreachable;}
   {- {b R} [reg_L35_map_never_empty_never_fake] pins that the published
      .map is non-empty, byte-counted by the summary, and no summary ever
      claims [map=0] for a real compile.}) *)

open OUnit2

let cli =
  match Sys.getenv_opt "ADABASIC_L35_CLI" with
  | Some path -> path
  | None -> assert_failure "ADABASIC_L35_CLI not set by dune"

let vesting_source =
  match Sys.getenv_opt "ADABASIC_L35_SOURCE" with
  | Some path -> path
  | None -> assert_failure "ADABASIC_L35_SOURCE not set by dune"

let beneficiary_hex = "01010101010101010101010101010101010101010101010101010101"

let status_code = function Unix.WEXITED code -> code | _ -> 127

let run_cli args =
  assert_bool ("AdaBasic CLI missing at " ^ cli) (Sys.file_exists cli);
  let stdout_path = Filename.temp_file "adabasic-l35" ".stdout" in
  let stderr_path = Filename.temp_file "adabasic-l35" ".stderr" in
  let stdout_fd =
    Unix.openfile stdout_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600
  in
  let stderr_fd =
    Unix.openfile stderr_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600
  in
  Fun.protect
    ~finally:(fun () ->
      Unix.close stdout_fd;
      Unix.close stderr_fd;
      (try Sys.remove stdout_path with Sys_error _ -> ());
      (try Sys.remove stderr_path with Sys_error _ -> ()))
    (fun () ->
      let argv = Array.of_list (cli :: args) in
      let pid = Unix.create_process cli argv Unix.stdin stdout_fd stderr_fd in
      let _, status = Unix.waitpid [] pid in
      let read path = In_channel.with_open_text path In_channel.input_all in
      (status_code status, read stdout_path, read stderr_path))

let contains text needle =
  let n = String.length needle in
  let rec loop index = index + n <= String.length text && (String.sub text index n = needle || loop (index + 1)) in
  n = 0 || loop 0

let compile_args ~output =
  match output with
  | Some out ->
      [ "contract"; "compile"; vesting_source; "--validator"; "Vesting";
        "--beneficiary-hex"; beneficiary_hex; "--deadline"; "100"; "-o"; out ]
  | None ->
      [ "contract"; "compile"; vesting_source; "--validator"; "Vesting";
        "--beneficiary-hex"; beneficiary_hex; "--deadline"; "100" ]

let cleanup output =
  let stem = Filename.chop_suffix output ".uplc" in
  List.iter
    (fun file -> try Sys.remove file with Sys_error _ -> ())
    [ output; stem ^ ".compact.uplc"; output ^ ".map" ]

let summary_field name summary =
  let prefix = name ^ "=" in
  let fields = String.split_on_char ' ' (String.trim summary) in
  match List.find_opt (fun field -> String.length field >= String.length prefix && String.sub field 0 (String.length prefix) = prefix) fields with
  | Some field -> String.sub field (String.length prefix) (String.length field - String.length prefix)
  | None -> assert_failure ("summary missing " ^ name)

(** +: the source-named compile publishes a real, non-empty source map. *)
let test_source_compile_publishes_real_map _ =
  let output = Filename.chop_suffix (Filename.temp_file "adabasic-l35" ".uplc") ".uplc" ^ ".uplc" in
  Fun.protect
    ~finally:(fun () -> cleanup output)
    (fun () ->
      let code, stdout, stderr = run_cli (compile_args ~output:(Some output)) in
      assert_equal ~msg:"source compile exit" 0 code;
      assert_equal ~msg:"source compile stderr" "" stderr;
      let map_path = output ^ ".map" in
      assert_bool "uplc written" (Sys.file_exists output);
      assert_bool ".map written" (Sys.file_exists map_path);
      let map_bytes =
        (Unix.stat map_path).Unix.st_size
      in
      assert_bool
        (Printf.sprintf ".map is non-empty (%d bytes)" map_bytes)
        (map_bytes > 0);
      let summary = String.trim stdout in
      assert_equal ~msg:"summary map count matches published bytes"
        (string_of_int map_bytes) (summary_field "map" summary))

(** −: the mandatory [-o] refusal (ABAS-CLI-CONTRACT-OUTPUT) — the
    parse-time enforcement that keeps the compile path's output-path guard
    unreachable, so no crash arm can be reached without it. *)
let test_missing_output_refuses_with_diagnostic _ =
  let code, stdout, stderr = run_cli (compile_args ~output:None) in
  assert_equal ~msg:"missing -o exit" 1 code;
  assert_equal ~msg:"missing -o stdout" "" stdout;
  assert_bool
    ("missing -o: expected ABAS-CLI-CONTRACT-OUTPUT, got: " ^ stderr)
    (contains stderr "ABAS-CLI-CONTRACT-OUTPUT")

(** R: reg_L35_map_never_empty_never_fake — the original defect published a
    0-byte .map and printed map=0 when the artifact carried no source map.
    A real compile must publish a byte-counted map and never claim map=0. *)
let reg_L35_map_never_empty_never_fake _ =
  let output = Filename.chop_suffix (Filename.temp_file "adabasic-l35" ".uplc") ".uplc" ^ ".uplc" in
  Fun.protect
    ~finally:(fun () -> cleanup output)
    (fun () ->
      let code, stdout, _ = run_cli (compile_args ~output:(Some output)) in
      assert_equal ~msg:"reg L35: compile exit" 0 code;
      let summary = String.trim stdout in
      assert_bool "reg L35: no lying map=0 for a real compile"
        (not (contains summary "map=0 "));
      assert_bool "reg L35: no unavailable map for a real compile"
        (not (contains summary "map=unavailable"));
      let map_path = output ^ ".map" in
      assert_bool "reg L35: .map exists" (Sys.file_exists map_path);
      assert_equal ~msg:"reg L35: .map bytes equal summary count"
        (string_of_int (Unix.stat map_path).Unix.st_size)
        (summary_field "map" summary))

let suite =
  "adabasic-l35-source-map-honesty"
  >::: [
         "source compile publishes a real non-empty map"
         >:: test_source_compile_publishes_real_map;
         "missing -o refuses with ABAS-CLI-CONTRACT-OUTPUT"
         >:: test_missing_output_refuses_with_diagnostic;
         "reg_L35_map_never_empty_never_fake"
         >:: reg_L35_map_never_empty_never_fake;
       ]

let () = run_test_tt_main suite
