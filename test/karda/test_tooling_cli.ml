open OUnit2
open Cabol_karda

module Tooling = Karda_tooling

let karda_exe =
  let executable =
    if Filename.is_relative Sys.executable_name then
      Filename.concat (Sys.getcwd ()) Sys.executable_name
    else Sys.executable_name
  in
  let rec find directory =
    let candidate = Filename.concat directory "src/karda/karda_main.exe" in
    if Sys.file_exists candidate then candidate
    else
      let parent = Filename.dirname directory in
      if parent = directory then
        failwith
          (Printf.sprintf
             "karda tooling test: could not find current-context CLI src/karda/karda_main.exe while walking upward from %s"
             executable)
      else find parent
  in
  find (Filename.dirname executable)

let fc01_source =
  "credentials: credential' tx`outputs`address\n\
   matches: credentials = datum`beneficiary\n\
   selected: tx`outputs`value where matches\n\
   paid: +/ selected\n\
   paid_lovelace: lovelace' paid\n\
   paid_enough: paid_lovelace >= datum`amount\n\
   unlocked: tx`validity`from >= datum`deadline\n\
   claim_ok: paid_enough & unlocked\n\
   require[\"vesting claim failed\"] claim_ok"

let fc03_source =
  "authorized: [\"alice\"; \"bob\"; \"carol\"]\n\
   signed: authorized in tx`signatories\n\
   votes: int' signed\n\
   count: +/ votes\n\
   enough: count >= 2\n\
   require[\"at least two authorized signers\"] enough"

let fc05_source =
  "credentials: credential' tx`outputs`address\n\
matches: credentials = datum`beneficiary\n\
selected: tx`outputs`value where matches\n\
paid: +/ selected\n\
paid_lovelace: lovelace' paid\n\
beneficiary_signed: datum`beneficiary in tx`signatories\n\
custodian_signed: datum`custodian in tx`signatories\n\
paid_enough: paid_lovelace >= datum`amount\n\
unlocked: tx`validity`from >= datum`deadline\n\
claim_ok: beneficiary_signed & unlocked & paid_enough\n\
claim_action: redeemer`action = \"CLAIM\"\n\
cancel_action: redeemer`action = \"CANCEL\"\n\
claim_selected: claim_action & claim_ok\n\
cancel_selected: cancel_action & custodian_signed\n\
authorized: claim_selected | cancel_selected\n\
require[\"vault action unauthorized\"] authorized"

let write_source source suffix =
  let path = Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "karda-k5a-%d%s.karda" (Unix.getpid ()) suffix) in
  let channel = open_out_bin path in
  output_string channel source;
  close_out channel;
  path

let write_file path text =
  let channel = open_out_bin path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr channel)
    (fun () -> output_string channel text)


let read_file path =
  let channel = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr channel)
    (fun () ->
      let length = in_channel_length channel in
      let bytes = Bytes.create length in
      really_input channel bytes 0 length;
      Bytes.to_string bytes)

let quote = Filename.quote

let with_env name value f =
  let previous = Sys.getenv_opt name in
  Unix.putenv name value;
  Fun.protect
    ~finally:(fun () ->
      match previous with
      | Some value -> Unix.putenv name value
      | None -> Unix.putenv name "")
    f

let serializer_environment =
  [ "KARDA_TOOLING_SERIALIZER";
    "KARDA_TOOLING_SERIALIZER_TIMEOUT_MS";
    "KARDA_TOOLING_SERIALIZER_OUTPUT_LIMIT" ]

let () =
  (* [Unix] has no portable unset operation. Seed absent private test seams
     before OUnit snapshots the process environment, so each test restores the
     exact initial value and the default CLI still treats these as unset. *)
  List.iter
    (fun name -> if Sys.getenv_opt name = None then Unix.putenv name "")
    serializer_environment

let with_serializer ?(timeout_ms = "") ?(output_limit = "") body f =
  let path = Filename.temp_file "karda-tooling-serializer-" ".sh" in
  let channel = open_out_bin path in
  Fun.protect
    ~finally:(fun () ->
      close_out_noerr channel;
      try Sys.remove path with _ -> ())
    (fun () ->
      output_string channel "#!/bin/sh\n";
      output_string channel body;
      close_out channel;
      Unix.chmod path 0o700;
      with_env "KARDA_TOOLING_SERIALIZER" path (fun () ->
        with_env "KARDA_TOOLING_SERIALIZER_TIMEOUT_MS" timeout_ms (fun () ->
          with_env "KARDA_TOOLING_SERIALIZER_OUTPUT_LIMIT" output_limit f)))

let deterministic_serializer =
  "case \"$1\" in\n\
   --echo) printf '\\001\\002\\003\\004\\005'; \
           printf 'ignored diagnostic' >&2 ;;\n\
   --input-format) exit 0 ;;\n\
   *) exit 99 ;;\n\
   esac\n"

let invalid_serializer output =
  "case \"$1\" in\n\
   --echo) " ^ output ^ " ;;\n\
   --input-format) exit 7 ;;\n\
   *) exit 99 ;;\n\
   esac\n"

let run ?(source = "") command arguments =
  let source_path = write_source source "-input" in
  let stdout_path = source_path ^ ".stdout" in
  let stderr_path = source_path ^ ".stderr" in
  let arguments =
    match arguments with
    | _ :: rest -> source_path :: rest
    | [] -> []
  in
  let args = String.concat " " (List.map quote arguments) in
  let command_line =
    String.concat " " [ quote karda_exe; quote command; args;
                        ">"; quote stdout_path; "2>"; quote stderr_path ]
  in
  let status = Sys.command command_line in
  let stdout = read_file stdout_path in
  let stderr = read_file stderr_path in
  List.iter (fun path -> try Sys.remove path with _ -> ())
    [ source_path; stdout_path; stderr_path ];
  (status, stdout, stderr)

let assert_contains label needle text =
  assert_bool (label ^ " missing " ^ needle)
    (let n = String.length needle in
     let m = String.length text in
     let rec loop index =
       index + n <= m
       && (String.sub text index n = needle || loop (index + 1))
     in
     n = 0 || loop 0)


let source_loc ?(filename = "fixture.karda") ?(line_start = 1)
    ?(line_end = line_start) ?(col_start = 0) ?(col_end = col_start) () =
  { Cabol_common.Ast.filename; line_start; line_end; col_start; col_end }

let base64_digit value =
  if value < 26 then Char.chr (Char.code 'A' + value)
  else if value < 52 then Char.chr (Char.code 'a' + value - 26)
  else if value < 62 then Char.chr (Char.code '0' + value - 52)
  else if value = 62 then '+'
  else '/'

let encode_vlq value =
  let raw = if value < 0 then ((-value) lsl 1) lor 1 else value lsl 1 in
  let rec loop raw result =
    let payload = raw land 31 in
    let rest = raw lsr 5 in
    let digit = if rest <> 0 then payload lor 32 else payload in
    let result = String.make 1 (base64_digit digit) ^ result in
    if rest = 0 then result else loop rest result
  in
  loop raw ""

let source_map ?(source = "fixture.karda") ?(name = "site")
    ?(line = 0) ?(column = 0) ?(mappings = None) () =
  let mappings = match mappings with
    | Some value -> value
    | None -> String.concat "" (List.map encode_vlq [ 0; 0; line; column; 0 ])
  in
  Printf.sprintf
    {|{"version":3,"sources":[%S],"names":[%S],"mappings":%S}|}
    source name mappings

let source_map_with_names ?(source = "fixture.karda") names mappings =
  let names = Yojson.Safe.to_string (`List (List.map (fun name -> `String name) names)) in
  Printf.sprintf
    {|{"version":3,"sources":[%S],"names":%s,"mappings":%S}|}
    source names mappings

let joined_sites loc_map source_map =
  match Tooling.join_source_map_sites ~loc_map ~source_map:(Some source_map) with
  | Ok sites -> sites
  | Error error -> assert_failure ("unexpected source-map join error: " ^ error)

let assert_joined_names label expected sites =
  assert_equal ~msg:label ~printer:(fun names -> String.concat "," names) expected
    (List.map fst sites)

let assert_decoder_error label expected_prefix loc_map source_map =
  match Tooling.join_source_map_sites ~loc_map ~source_map with
  | Ok _ -> assert_failure (label ^ " unexpectedly decoded")
  | Error error ->
      assert_bool (label ^ " decoder evidence")
        (String.length error >= String.length expected_prefix
         && String.sub error 0 (String.length expected_prefix) = expected_prefix)

let test_exact_source_map_joins _ctx =
  let loc = source_loc ~line_start:2 ~col_start:7 ~col_end:11 () in
  let retained = [ "site", loc; "second", source_loc ~line_start:3 () ] in
  let exact = source_map ~line:1 ~column:7 () in
  assert_joined_names "exact mapping" [ "site" ]
    (joined_sites retained exact);
  assert_joined_names "name absent from segments" []
    (joined_sites [ "absent", loc ]
       (source_map ~name:"absent" ~mappings:(Some "AAAA") ()));
  assert_joined_names "wrong source" []
    (joined_sites [ "site", loc ] (source_map ~source:"other.karda" ~line:1 ~column:7 ()));
  assert_joined_names "wrong line" []
    (joined_sites [ "site", loc ] (source_map ~line:2 ~column:7 ()));
  assert_joined_names "wrong column" []
    (joined_sites [ "site", loc ] (source_map ~line:1 ~column:8 ()));
  assert_joined_names "retained order" [ "site"; "second" ]
    (joined_sites retained
       (source_map_with_names [ "site"; "second" ]
          (String.concat ","
             [ String.concat "" (List.map encode_vlq [ 0; 0; 1; 7; 0 ]);
               String.concat "" (List.map encode_vlq [ 0; 0; 1; -7; 1 ]) ])))

let test_source_map_fail_closed_and_normalization _ctx =
  let loc = source_loc ~line_start:2 ~col_start:7 () in
  let retained = [ "site", loc ] in
  assert_decoder_error "missing map" "source map was not emitted"
    retained None;
  assert_decoder_error "malformed map" "SMAP-E001:"
    retained (Some "{");
  assert_decoder_error "empty map" "SMAP-E018:"
    retained (Some (source_map ~mappings:(Some "") ()));
  assert_joined_names "blank retained source" []
    (joined_sites [ "site", source_loc ~filename:" \t" ~line_start:2 ~col_start:7 () ]
       (source_map ~line:1 ~column:7 ()));
  assert_joined_names "blank mapped source" []
    (joined_sites retained (source_map ~source:"  " ~line:1 ~column:7 ()));
  assert_joined_names "invalid retained line" []
    (joined_sites [ "site", source_loc ~line_start:0 ~col_start:7 () ]
       (source_map ~line:1 ~column:7 ()));
  assert_joined_names "invalid retained column" []
    (joined_sites [ "site", source_loc ~line_start:2 ~col_start:(-1) () ]
       (source_map ~line:1 ~column:0 ()));
  assert_joined_names "repeated dot-slash normalization" [ "site" ]
    (joined_sites retained
       (source_map ~source:"././fixture.karda" ~line:1 ~column:7 ()));
  assert_joined_names "path whitespace is significant" []
    (joined_sites retained
       (source_map ~source:"fixture.karda " ~line:1 ~column:7 ()))

let canonical_commands =
  [ ("fc01", fc01_source,
     [ "--flagship"; "fc01"; "--guard-id"; "cli-fc01-outputs";
       "--maximum"; "8"; "--beneficiary"; "cli-fc01-beneficiary";
       "--minimum"; "5"; "--deadline"; "10" ],
     [ "guard_id"; "maximum"; "beneficiary"; "minimum"; "deadline" ]);
    ("fc03", fc03_source,
     [ "--flagship"; "fc03"; "--guard-id"; "cli-fc03-signers";
       "--maximum"; "8" ], [ "guard_id"; "maximum"; "authorized"; "threshold" ]);
    ("fc05", fc05_source,
     [ "--flagship"; "fc05"; "--output-guard-id"; "cli-fc05-outputs";
       "--signer-guard-id"; "cli-fc05-signers"; "--output-maximum"; "8";
       "--signer-maximum"; "8"; "--beneficiary"; "cli-fc05-beneficiary";
       "--custodian"; "cli-fc05-custodian"; "--minimum"; "5"; "--deadline"; "10" ],
     [ "output_guard_id"; "signer_guard_id"; "output_maximum";
       "signer_maximum"; "beneficiary"; "custodian"; "minimum"; "deadline" ]) ]

(** Lane 90 r30 B3: plan|audit-normalize --flagship retire with the route.
    Every flagship invocation refuses with the located KARD-SURFACE-RETIRED
    diagnostic (exit 1) before any artifact, serializer, or inference runs. *)
let assert_flagship_retired ~label command name source arguments =
  let status, _stdout, stderr =
    run ~source command (("fixture-" ^ name) :: arguments)
  in
  assert_equal ~printer:string_of_int ~msg:(label ^ " exit") 1 status;
  assert_contains (label ^ " retired") "KARD-SURFACE-RETIRED" stderr

let assert_plan_refused label (status, _stdout, stderr) =
  assert_equal ~printer:string_of_int ~msg:(label ^ " exit") 1 status;
  assert_contains (label ^ " retired") "KARD-SURFACE-RETIRED" stderr

let test_parser_errors _ctx =
  (

    (* Pre-campaign drift reconciliation (GEN-9): `plan` without --flagship is
       a valid general plan, so the old "missing required option --flagship"
       case became the positive GEN-9 pin below. The remaining named refusals
       keep their original strength; the general (flagship-less) plan path
       diagnoses missing/multiple FILE exactly like the tooling runner. *)
    let cases =
      [ ([], "missing FILE");
        ([ "a.karda"; "b.karda" ], "multiple FILE");
        ([ "a.karda"; "--flagship"; "fc01"; "--flagship"; "fc01" ], "duplicate option --flagship");
        ([ "a.karda"; "--flagship"; "wat" ], "unknown flagship");
        ([ "a.karda"; "--flagship"; "fc01" ], "missing required option --guard-id");
        ([ "a.karda"; "--flagship"; "fc01"; "--guard-id"; "x"; "--guard-id"; "y" ], "duplicate option --guard-id");
        ([ "a.karda"; "--flagship"; "fc01"; "--guard-id"; "x"; "--maximum"; "nope" ], "requires a decimal integer");
        ([ "a.karda"; "--flagship"; "fc01"; "--guard-id" ], "requires a value");
        ([ "a.karda"; "--flagship"; "fc01"; "--guard-id"; "x"; "--bogus"; "y" ], "unknown option --bogus") ]
    in
    List.iter
      (fun (arguments, expected) ->
        let status, _stdout, stderr = run "plan" arguments in
        assert_equal ~printer:string_of_int ~msg:expected 1 status;
        assert_contains expected expected stderr)
      cases;
    (* GEN-9 retired (FAM-1): flagship-less plan over a retired canonical
       array source now refuses with KARD-SURFACE-RETIRED. *)
    let status, stdout, stderr = run ~source:fc03_source "plan" [ "gen9.karda" ] in
    assert_equal ~printer:string_of_int ~msg:"flagship-less retired plan exit" 1
      status;
    assert_equal ~msg:"retired plan: stdout stays pure" "" stdout;
    assert_contains "flagship-less retired plan" "KARD-SURFACE-RETIRED" stderr;
    assert_contains "flagship-less retired plan" "retired canonical array route"
      stderr
  )


let test_cross_flag_errors _ctx =
  let cases =
    [ (fc01_source, [ "cross.karda"; "--flagship"; "fc01"; "--output-guard-id"; "x" ], "--output-guard-id");
      (fc03_source, [ "cross.karda"; "--flagship"; "fc03"; "--beneficiary"; "x" ], "--beneficiary");
      (fc05_source, [ "cross.karda"; "--flagship"; "fc05"; "--guard-id"; "x" ], "--guard-id") ]
  in
  List.iter
    (fun (source, arguments, option) ->
      let status, _stdout, stderr = run ~source "plan" arguments in
      assert_equal 1 status;
      assert_contains "cross-flag option" option stderr;
      assert_contains "cross-flag flagship" "not valid for flagship" stderr)
    cases

let test_canonical_reports _ctx =
  with_serializer deterministic_serializer (fun () ->
    List.iter
      (fun (name, source, arguments, _keys) ->
        List.iter (fun command ->
          assert_flagship_retired ~label:"canonical reports" command name
            source arguments;
          match command with
          | "plan" ->
              (* Lane 90 r30 B3: the O1 report pin above retires with the
                 route — the flagship plan refuses before any report. *)
              ()
          | "audit-normalize" ->
              (* Lane 90 r30 B3: the O1 report pin above retires with the
                 route — the flagship audit refuses before any report. *)
              ()
              | _ -> assert_failure "unknown test command")
          [ "plan"; "audit-normalize" ])
      canonical_commands)

let test_determinism _ctx =
  with_serializer deterministic_serializer (fun () ->
    List.iter
      (fun (name, source, arguments, _keys) ->
        List.iter (fun command ->
          let arguments = "deterministic.karda" :: arguments in
          let first = run ~source command arguments in
          let second = run ~source command arguments in
          (* Lane 90 r30 B3: the refusal itself is deterministic. *)
          assert_plan_refused (command ^ " " ^ name ^ " deterministic first") first;
          assert_plan_refused (command ^ " " ^ name ^ " deterministic second") second;
          assert_equal (let _, _, stderr = first in stderr)
            (let _, _, stderr = second in stderr))
        [ "plan"; "audit-normalize" ])
      canonical_commands)

type parallel_worker = {
  pid : int;
  source_path : string;
  stdout_path : string;
  stderr_path : string;
}

let launch_parallel_plan source_path arguments =
  let stdout_path = Filename.temp_file "karda-tooling-parallel-stdout-" ".txt" in
  let stderr_path = Filename.temp_file "karda-tooling-parallel-stderr-" ".txt" in
  let stdout_fd = Unix.openfile stdout_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600 in
  let stderr_fd = Unix.openfile stderr_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600 in
  let argv = Array.of_list (karda_exe :: "plan" :: source_path :: arguments) in
  let pid = Unix.create_process karda_exe argv Unix.stdin stdout_fd stderr_fd in
  Unix.close stdout_fd;
  Unix.close stderr_fd;
  { pid; source_path; stdout_path; stderr_path }

let collect_parallel_worker worker =
  let _, status = Unix.waitpid [] worker.pid in
  let stdout = read_file worker.stdout_path in
  let stderr = read_file worker.stderr_path in
  List.iter (fun path -> try Sys.remove path with _ -> ())
    [ worker.stdout_path; worker.stderr_path ];
  status, stdout, stderr

let test_parallel_artifact_determinism _ctx =
  with_serializer deterministic_serializer (fun () ->
    let sources = List.map (fun (name, source, arguments, _keys) ->
      let source_path = Filename.temp_file ("karda-tooling-parallel-" ^ name ^ "-") ".karda" in
      write_file source_path source;
      name, source_path, arguments) canonical_commands in
    let workers =
      List.concat_map (fun (_name, source_path, arguments) ->
        [ launch_parallel_plan source_path arguments;
          launch_parallel_plan source_path arguments ]) sources
    in
    Fun.protect
      ~finally:(fun () ->
        List.iter (fun worker ->
          (try ignore (Unix.waitpid [] worker.pid) with Unix.Unix_error _ -> ());
          List.iter (fun path -> try Sys.remove path with _ -> ())
            [ worker.source_path; worker.stdout_path; worker.stderr_path ]) workers)
      (fun () ->
        let results = List.map collect_parallel_worker workers in
        (* Lane 90 r30 B3: every parallel flagship plan refuses alike. *)
        List.iter (fun (status, _stdout, stderr) ->
          assert_equal (Unix.WEXITED 1) status;
          assert_contains "parallel flagship retired" "KARD-SURFACE-RETIRED"
            stderr) results;
        let rec compare_pairs = function
          | first :: second :: rest ->
              assert_equal ~msg:"parallel plan stdout" (let _, value, _ = first in value)
                (let _, value, _ = second in value);
              assert_equal ~msg:"parallel plan stderr" (let _, _, value = first in value)
                (let _, _, value = second in value);
              compare_pairs rest
          | [] -> ()
          | _ -> assert_failure "parallel tooling worker count was not even"
        in
        compare_pairs results))

let tooling_fc01_arguments =
  [ "--flagship"; "fc01"; "--guard-id"; "cli-fc01-outputs";
    "--maximum"; "8"; "--beneficiary"; "cli-fc01-beneficiary";
    "--minimum"; "5"; "--deadline"; "10" ]

let assert_failure_report label _expected_reason result =
  (* Lane 90 r30 B3: the serializer never runs — the flagship plan refuses
     with KARD-SURFACE-RETIRED before any serializer is started. *)
  assert_plan_refused label result

let test_serialization_failures_are_bounded _ctx =
  let missing = Filename.temp_file "karda-missing-serializer-" ".sh" in
  (try Sys.remove missing with _ -> ());
  let source_args = "failure.karda" :: tooling_fc01_arguments in
  with_env "KARDA_TOOLING_SERIALIZER" missing (fun () ->
    assert_failure_report "missing serializer"
      "flat serializer executable was not found"
      (run ~source:fc01_source "plan" source_args));
  with_serializer "exit 7\n" (fun () ->
    assert_failure_report "nonzero serializer"
      "flat serializer exited with status 7"
      (run ~source:fc01_source "plan" source_args));
  with_serializer "exit 0\n" (fun () ->
    assert_failure_report "empty serializer output"
      "flat serializer emitted empty output"
      (run ~source:fc01_source "plan" source_args));
  with_serializer (invalid_serializer "printf 'not-flat'") (fun () ->
    assert_failure_report "malformed serializer output"
      "pluc --output-format flat bytes failed pluc --input-format flat \
       --parse-only validation"
      (run ~source:fc01_source "plan" source_args));
  with_serializer (invalid_serializer "printf '\\001\\377\\000'") (fun () ->
    assert_failure_report "binary-garbage serializer output"
      "pluc --output-format flat bytes failed pluc --input-format flat \
       --parse-only validation"
      (run ~source:fc01_source "plan" source_args));
  with_serializer
    (invalid_serializer "printf '\\001\\002diagnostic\\003'")
    (fun () ->
      assert_failure_report "mixed binary/diagnostic serializer output"
        "pluc --output-format flat bytes failed pluc --input-format flat \
         --parse-only validation"
      (run ~source:fc01_source "plan" source_args));
  with_serializer ~output_limit:"1024"
    "while :; do printf xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx; done\n"
    (fun () ->
      assert_failure_report "oversized serializer output"
        "flat serializer output exceeded 1024 bytes"
        (run ~source:fc01_source "plan" source_args));
  let started = Unix.gettimeofday () in
  with_serializer ~timeout_ms:"100" "while :; do :; done\n"
    (fun () ->
      assert_failure_report "hanging serializer"
        "flat serializer timed out after 0.1 seconds"
        (run ~source:fc01_source "plan" source_args));
  assert_bool "hanging serializer was stopped by wall timeout"
    (Unix.gettimeofday () -. started < 2.0);
  let closed_stdout_started = Unix.gettimeofday () in
  with_serializer ~timeout_ms:"100" "exec 1>&-\nwhile :; do :; done\n"
    (fun () ->
      assert_failure_report "closed-stdout hanging serializer"
        "flat serializer timed out after 0.1 seconds"
        (run ~source:fc01_source "plan" source_args));
  assert_bool "closed-stdout child was stopped by wall timeout"
    (Unix.gettimeofday () -. closed_stdout_started < 2.0)

let test_anti_inference_and_located_errors _ctx =
  (* Lane 90 r30 B3: every flagship plan refuses with KARD-SURFACE-RETIRED
     before any filename inference, config validation, parse, or shape
     check runs — the E2000/E2212/config-error pins below go with the route. *)
  assert_plan_refused "misleading fc03 name"
    (run ~source:fc01_source "plan"
       [ "misleading-fc03-name.karda"; "--flagship"; "fc01"; "--guard-id"; "x";
         "--maximum"; "8"; "--beneficiary"; "b"; "--minimum"; "5";
         "--deadline"; "10" ]);
  assert_plan_refused "wrong flagship module"
    (run ~source:fc01_source "plan"
       [ "looks-like-fc01.karda"; "--flagship"; "fc03"; "--guard-id"; "x";
         "--maximum"; "8" ]);
  assert_plan_refused "malformed source"
    (run ~source:{|credentials: credential' tx`outputs`address
require[|} "plan"
       [ "bad.karda"; "--flagship"; "fc01"; "--guard-id"; "x"; "--maximum"; "8";
         "--beneficiary"; "b"; "--minimum"; "5"; "--deadline"; "10" ]);
  assert_plan_refused "canonical shape"
    (run ~source:(String.concat "\n"
       [ "authorized: [\"alice\"; \"bob\"]";
         "signed: authorized in tx`signatories"; "votes: int' signed";
         "count: +/ votes"; "enough: count >= 3";
         "require[\"x\"] enough" ]) "plan"
       [ "shape.karda"; "--flagship"; "fc03"; "--guard-id"; "x";
         "--maximum"; "8" ])

(** R5 migration controls. Both inputs are the exact legacy TABLE program
    these tests used to compile and evaluate. With the tabular dialect retired
    there is no second route to be at parity with, so the required behavior is
    now identical rejection on every command. *)
let test_legacy_compile_parity _ctx =
  let source = "TABLE t\nROW alice 10\nROW bob 20\nTHRESHOLD 25\n" in
  let path = write_source source "-legacy" in
  let output = path ^ ".uplc" in
  Fun.protect
    ~finally:(fun () -> List.iter (fun file -> try Sys.remove file with _ -> ()) [ path; output ])
    (fun () ->
      let status, stdout, stderr = run ~source "compile" [ path; "-o"; output ] in
      assert_bool "retired compile: non-zero exit" (status <> 0);
      assert_contains "retired compile" "KARD-E1008" stderr;
      assert_equal ~msg:"retired compile: stdout stays pure" "" stdout;
      assert_bool "retired compile: no UPLC written"
        (not (Sys.file_exists output)))

let test_legacy_eval_and_cost_parity _ctx =
  (

    let source = "TABLE t\nROW alice 10\nROW bob 20\nTHRESHOLD 25\n" in
    List.iter
      (fun command ->
        let status, stdout, stderr = run ~source command [ "legacy.karda" ] in
        assert_bool (command ^ ": non-zero exit") (status <> 0);
        assert_contains (command ^ " retired") "KARD-E1008" stderr;
        assert_equal ~msg:(command ^ ": stdout stays pure") "" stdout)
      [ "eval"; "cost" ]
  )


(** FC00: the enrolled always-accept policy through the shipped CLI. The
    family port is a locked rewrite (item 4): its exact bytes compile
    green via `karda compile`. A stray statement beside a retired-shape
    source is refused with KARD-SURFACE-RETIRED on stderr. *)
let test_fc00_always_accept_cli _ctx =
  (

    (* The checked-in port, found by walking up from this executable the same
       way [karda_exe] is: the test binary runs from _build, so neither the cwd
       nor the binary's own directory names the source tree. *)
    let port_relative =
      List.fold_left Filename.concat "examples"
        [ "family"; "contracts"; "FC00-always-accept"; "karda"; "port.karda" ]
    in
    let executable =
      if Filename.is_relative Sys.executable_name then
        Filename.concat (Sys.getcwd ()) Sys.executable_name
      else Sys.executable_name
    in
    let path_has_substring path sub =
      let lp = String.length path and ls = String.length sub in
      let rec loop i =
        if i + ls > lp then false
        else if String.sub path i ls = sub then true
        else loop (i + 1)
      in
      ls = 0 || loop 0
    in
    let rec find_port directory =
      let candidate = Filename.concat directory port_relative in
      if Sys.file_exists candidate && not (path_has_substring candidate "_build")
      then Some candidate
      else
        let parent = Filename.dirname directory in
        if parent = directory then None else find_port parent
    in
    let port_path = find_port (Filename.dirname executable) in
    skip_if (port_path = None) "FC00 family port absent";
    (* FAM-1 item 5: the FC00 port is a locked rewrite (item 4), so the
       shipped CLI compiles it — exit 0, pure stdio, UPLC written. *)
    let source = read_file (Option.get port_path) in
    let path = write_source source "-fc00" in
    let output = path ^ ".uplc" in
    Fun.protect
      ~finally:(fun () -> List.iter (fun file -> try Sys.remove file with _ -> ()) [ path; output ])
      (fun () ->
        let status, stdout, _stderr = run ~source "compile" [ path; "-o"; output ] in
        assert_equal ~msg:"fc00 locked: zero exit" 0 status;
        (* The CLI success stamp on stdout; backend warnings on stderr are
           normal compiler output, not test signal. *)
        assert_equal ~msg:"fc00 locked: success stamp" "stamp=[RESIDUAL-SC] ok\n"
          stdout;
        assert_bool "fc00 locked: UPLC written"
          (Sys.file_exists output
           && (Unix.stat output).Unix.st_size > 0);
        (* FAM-1 rule 4 (lane 90 r20): the FC00 < 24,000-byte cap runs in
           the shipped (ON) state too, against the same locked port. *)
        assert_bool "fc00 artifact is the locked accept-all (< 24k)"
          (Sys.file_exists output
           && (let channel = open_in_bin output in
               Fun.protect
                 ~finally:(fun () -> close_in_noerr channel)
                 (fun () -> in_channel_length channel) < 24_000)));
    let stray = "authorized: [\"ben\"]\nrequire_always_accept[\"x\"]\n" in
    let stray_path = write_source stray "-fc00-stray" in
    let stray_output = stray_path ^ ".uplc" in
    Fun.protect
      ~finally:(fun () ->
        List.iter (fun file -> try Sys.remove file with _ -> ())
          [ stray_path; stray_output ])
      (fun () ->
        let status, stdout, stderr =
          run ~source:stray "compile" [ stray_path; "-o"; stray_output ]
        in
        (* FAM-1: the malformed retired-route stray retires before the old
           E2216 leg diagnostic runs. *)
        assert_bool "fc00 stray statement: non-zero exit" (status <> 0);
        assert_contains "fc00 stray statement" "KARD-SURFACE-RETIRED" stderr;
        assert_contains "fc00 stray statement" "retired canonical array route" stderr;
        assert_equal ~msg:"fc00 stray statement: stdout stays pure" "" stdout;
        assert_bool "fc00 stray statement: no UPLC written"
          (not (Sys.file_exists stray_output)))
  )


let suite =
  "tooling-cli" >::: [
    "exact Source Map joins" >:: test_exact_source_map_joins;
    "Source Map fail closed and normalization" >:: test_source_map_fail_closed_and_normalization;
    "parser errors" >:: test_parser_errors;
    "cross-flag errors" >:: test_cross_flag_errors;
    "canonical reports" >:: test_canonical_reports;
    "determinism" >:: test_determinism;
    "parallel artifact determinism" >:: test_parallel_artifact_determinism;
    "bounded serialization failures" >:: test_serialization_failures_are_bounded;
    "anti-inference and located errors" >:: test_anti_inference_and_located_errors;
    "legacy compile parity" >:: test_legacy_compile_parity;
    "legacy eval and cost parity" >:: test_legacy_eval_and_cost_parity;
    "FC00 always accept via shipped CLI" >:: test_fc00_always_accept_cli ]

let () = run_test_tt_main suite
