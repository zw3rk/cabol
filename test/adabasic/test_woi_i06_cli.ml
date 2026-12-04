(* WO-I DEF-I-06 — a failed compile with [--blueprint] printed the misleading
   stdout marker {"ok":false,...,"error":"no artifacts"}. The human
   diagnostics go to stderr, so a --blueprint consumer saw "no artifacts"
   with no reason. The marker now names the first Error diagnostic
   ("compile failed: …"), and only says "no artifacts" when there genuinely
   are no diagnostics to name. Drives the real adabasic_main.exe. *)

open OUnit2

(* The dune action sets ADABASIC_WOI_I06_CLI to the absolute dep path; the
   generated paths module carries the relative build-context spelling, so
   both go through the same trim + resolve as the sibling CLI tests. *)
let resolve_dependency path =
  let path = String.trim path in
  if Filename.is_relative path then
    Filename.concat (Filename.dirname Sys.executable_name) path
  else path

let cli =
  match Sys.getenv_opt "ADABASIC_WOI_I06_CLI" with
  | Some path -> resolve_dependency path
  | None -> resolve_dependency Woi_i06_cli_paths.cli

let read path = In_channel.with_open_bin path In_channel.input_all

let remove path = try Sys.remove path with Sys_error _ -> ()

let run_cli arguments =
  let out = Filename.temp_file "adabasic-i06-cli-" ".stdout" in
  let err = Filename.temp_file "adabasic-i06-cli-" ".stderr" in
  let command =
    String.concat " " (List.map Filename.quote (cli :: arguments))
    ^ " >" ^ Filename.quote out ^ " 2>" ^ Filename.quote err
  in
  let status = Sys.command command in
  let result = (status, read out, read err) in
  remove out;
  remove err;
  result

let contains haystack needle =
  let alen = String.length needle and hlen = String.length haystack in
  let rec loop index =
    if index + alen > hlen then false
    else if String.sub haystack index alen = needle then true
    else loop (index + 1)
  in
  alen = 0 || loop 0

(* A source the canonical parser refuses, so the compile fails with an
   Error diagnostic that carries a location. *)
let failing_source =
  "CONTRACT WOI06Broken\n\
   TARGET Cardano.PlutusV3\n\
   VALIDATOR V SPENDING\n\
   REQUIRE x >\n\
   ACCEPT\n\
   END VALIDATOR\n\
   END CONTRACT\n"

let test_failed_compile_blueprint_names_the_diagnostic _ =
  let source = Filename.temp_file "adabasic-i06-" ".abas" in
  let oc = open_out source in
  output_string oc failing_source;
  close_out oc;
  let status, stdout_s, _stderr_s = run_cli [ "compile"; source; "--blueprint" ] in
  remove source;
  assert_bool "the failing compile must exit non-zero" (status <> 0);
  assert_bool
    (Printf.sprintf
       "stdout must keep the failure marker; got [%s]" stdout_s)
    (contains stdout_s {|"ok":false|});
  assert_bool
    (Printf.sprintf
       "the marker must name the compile failure, not 'no artifacts'; got [%s]"
       stdout_s)
    (contains stdout_s "compile failed");
  assert_bool
    (Printf.sprintf
       "the marker must not say 'no artifacts' for a diagnostic failure; got [%s]"
       stdout_s)
    (not (contains stdout_s {|"error":"no artifacts"|}))

let suite =
  "woi_i06_cli"
  >::: [ "DEF-I-06: failed --blueprint compile names the diagnostic"
         >:: test_failed_compile_blueprint_names_the_diagnostic ]

let () = run_test_tt_main suite
