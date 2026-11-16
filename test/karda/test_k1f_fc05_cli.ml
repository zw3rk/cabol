open OUnit2
open Cabol_karda
open Cabol_backend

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
             "K1F CLI test: could not find src/karda/karda_main.exe from %s"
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

let beneficiary = Cabol_kernel.Types.Pub_key_hash.of_string "k1f-beneficiary"
let custodian = Cabol_kernel.Types.Pub_key_hash.of_string "k1f-custodian"

let fc01_args =
  [ "--beneficiary"; "k1f-beneficiary"; "--minimum"; "5"; "--deadline"; "10" ]

let fc05_args =
  [ "--flagship"; "fc05"; "--beneficiary"; "k1f-beneficiary";
    "--custodian"; "k1f-custodian"; "--minimum"; "5"; "--deadline"; "10" ]

let fc01_specialization =
  { Fc01_live.beneficiary = beneficiary; minimum = Z.of_int 5; deadline = Z.of_int 10 }

let fc05_specialization =
  { Fc05_live.beneficiary = beneficiary; custodian;
    minimum = Z.of_int 5; deadline = Z.of_int 10 }

let parallel_public_path = "test/karda/k1f-parallel-public-surface.karda"

let write_file path text =
  let oc = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out_noerr oc)
    (fun () -> output_string oc text)

let read_file path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () ->
      let length = in_channel_length ic in
      let value = Bytes.create length in
      really_input ic value 0 length;
      Bytes.to_string value)

let remove path = try Sys.remove path with _ -> ()
let quote = Filename.quote

type cli_result = {
  status : int;
  stdout : string;
  stderr : string;
  artifact : string option;
}

type private_cli_paths = {
  directory : string;
  source_path : string;
  uplc_path : string;
  map_path : string;
  stdout_path : string;
  stderr_path : string;
}

let with_private_map_cli ?(prefix = "karda-k1f-map") ?(prepare = fun _ -> ())
    ?command_args ~source ~args f =
  let marker_path = Filename.temp_file prefix ".dir" in
  let directory = marker_path ^ ".private" in
  (try Unix.mkdir directory 0o700 with exn -> remove marker_path; raise exn);
  let paths =
    { directory;
      source_path = Filename.concat directory "source.karda";
      uplc_path = Filename.concat directory "artifact.uplc";
      map_path = Filename.concat directory "artifact.map.json";
      stdout_path = Filename.concat directory "stdout";
      stderr_path = Filename.concat directory "stderr" }
  in
  Fun.protect
    ~finally:(fun () ->
      List.iter remove
        [ paths.source_path; paths.uplc_path; paths.map_path;
          paths.stdout_path; paths.stderr_path ];
      (try Unix.rmdir directory with _ -> ());
      remove marker_path)
    (fun () ->
      write_file paths.source_path source;
      prepare paths;
      let command_args =
        (match command_args with
         | Some build -> build paths
         | None ->
             [ "compile"; paths.source_path; "-o"; paths.uplc_path;
               "--map-output"; paths.map_path ])
        @ args
      in
      let command =
        String.concat " "
          ([ quote karda_exe ] @ List.map quote command_args
           @ [ ">"; quote paths.stdout_path; "2>"; quote paths.stderr_path ])
      in
      let status = Sys.command command in
      let result =
        { status;
          stdout = read_file paths.stdout_path;
          stderr = read_file paths.stderr_path;
          artifact =
            if Sys.file_exists paths.uplc_path then Some (read_file paths.uplc_path)
            else None }
      in
      f paths result)

let with_cli ?(prefix = "karda-k1f") ~source ~args ~output f =
  let source_path = Filename.temp_file prefix ".karda" in
  let stdout_path = source_path ^ ".stdout" in
  let stderr_path = source_path ^ ".stderr" in
  let output_path = source_path ^ ".uplc" in
  write_file source_path source;
  let command_args =
    [ "compile"; source_path ]
    @ (if output then [ "-o"; output_path ] else []) @ args
  in
  let command =
    String.concat " "
      ([ quote karda_exe ] @ List.map quote command_args
       @ [ ">"; quote stdout_path; "2>"; quote stderr_path ])
  in
  let status = Sys.command command in
  let result =
    { status;
      stdout = read_file stdout_path;
      stderr = read_file stderr_path;
      artifact = if Sys.file_exists output_path then Some (read_file output_path) else None }
  in
  Fun.protect
    ~finally:(fun () ->
      List.iter remove [ source_path; stdout_path; stderr_path; output_path ])
    (fun () -> f source_path result)

let with_legacy_token_cli ~source f =
  if !Surface.retirement_enabled then (

    let marker_path = Filename.temp_file "karda-k1f-legacy-tokens" ".dir" in
    let directory = marker_path ^ ".private" in
    (try Unix.mkdir directory 0o700 with exn -> remove marker_path; raise exn);
    let source_path = Filename.concat directory "source.karda" in
    (* DEF-J-04 (breaking change, user-approved 2026-09-30): the legacy [-o]
       no longer swallows a flag-looking token, so the output path here is a
       plain filename; the new [-o --x] refusal is pinned in
       [test_legacy_token_compatibility]. *)
    let output_path = Filename.concat directory "x.uplc" in
    let stdout_path = Filename.concat directory "stdout" in
    let stderr_path = Filename.concat directory "stderr" in
    Fun.protect
      ~finally:(fun () ->
        List.iter remove [ source_path; stdout_path; stderr_path; output_path ];
        (try Unix.rmdir directory with _ -> ());
        remove marker_path)
      (fun () ->
        write_file source_path source;
        let args =
          [ "compile"; source_path; "-o"; "x.uplc"; "--beneficiary"; "-x";
            "--minimum"; "5"; "--deadline"; "10" ]
        in
        let command =
          String.concat " "
            ([ "cd"; quote directory; "&&"; quote karda_exe ]
             @ List.map quote args
             @ [ ">"; quote stdout_path; "2>"; quote stderr_path ])
        in
        let status = Sys.command command in
        let result =
          { status;
            stdout = read_file stdout_path;
            stderr = read_file stderr_path;
            artifact =
              if Sys.file_exists output_path then Some (read_file output_path)
              else None }
        in
        f source_path result)
  ) else (

    let marker_path = Filename.temp_file "karda-k1f-legacy-tokens" ".dir" in
    let directory = marker_path ^ ".private" in
    (try Unix.mkdir directory 0o700 with exn -> remove marker_path; raise exn);
    let source_path = Filename.concat directory "source.karda" in
    (* DEF-J-04 (breaking change, user-approved 2026-09-30): the legacy [-o]
       no longer swallows a flag-looking token, so the output path here is a
       plain filename; the new [-o --x] refusal is pinned in
       [test_legacy_token_compatibility]. *)
    let output_path = Filename.concat directory "x.uplc" in
    let stdout_path = Filename.concat directory "stdout" in
    let stderr_path = Filename.concat directory "stderr" in
    Fun.protect
      ~finally:(fun () ->
        List.iter remove [ source_path; stdout_path; stderr_path; output_path ];
        (try Unix.rmdir directory with _ -> ());
        remove marker_path)
      (fun () ->
        write_file source_path source;
        let args =
          [ "compile"; source_path; "-o"; "x.uplc"; "--beneficiary"; "-x";
            "--minimum"; "5"; "--deadline"; "10" ]
        in
        let command =
          String.concat " "
            ([ "cd"; quote directory; "&&"; quote karda_exe ]
             @ List.map quote args
             @ [ ">"; quote stdout_path; "2>"; quote stderr_path ])
        in
        let status = Sys.command command in
        let result =
          { status;
            stdout = read_file stdout_path;
            stderr = read_file stderr_path;
            artifact =
              if Sys.file_exists output_path then Some (read_file output_path)
              else None }
        in
        f source_path result)
  )


let with_legacy_flagship_output_cli ~source f =
  let marker_path = Filename.temp_file "karda-k1f-flagship-output" ".dir" in
  let directory = marker_path ^ ".private" in
  (try Unix.mkdir directory 0o700 with exn -> remove marker_path; raise exn);
  let source_path = Filename.concat directory "fc03_source.karda" in
  (* DEF-J-04 (breaking change, user-approved 2026-09-30): [-o --flagship]
     used to pin a dash-named output file; the legacy [-o] now refuses
     flag-looking values, so the pin uses a plain filename. *)
  let output_path = Filename.concat directory "flagship.uplc" in
  let stdout_path = Filename.concat directory "stdout" in
  let stderr_path = Filename.concat directory "stderr" in
  Fun.protect
    ~finally:(fun () ->
      List.iter remove [ source_path; output_path; stdout_path; stderr_path ];
      (try Unix.rmdir directory with _ -> ());
      remove marker_path)
    (fun () ->
      write_file source_path source;
      let args = [ "compile"; "fc03_source.karda"; "-o"; "flagship.uplc" ] in
      let command =
        String.concat " "
          ([ "cd"; quote directory; "&&"; quote karda_exe ]
           @ List.map quote args
           @ [ ">"; quote stdout_path; "2>"; quote stderr_path ])
      in
      let status = Sys.command command in
      let result =
        { status;
          stdout = read_file stdout_path;
          stderr = read_file stderr_path;
          artifact =
            if Sys.file_exists output_path then Some (read_file output_path)
            else None }
      in
      f source_path result)

let contains_sub ~sub text =
  if !Surface.retirement_enabled then (

    let n = String.length sub in
    let m = String.length text in
    let rec loop index =
      index + n <= m
      && (String.sub text index n = sub || loop (index + 1))
    in
    n = 0 || loop 0
  ) else (

    let n = String.length sub in
    let m = String.length text in
    let rec loop index =
      index + n <= m
      && (String.sub text index n = sub || loop (index + 1))
    in
    n = 0 || loop 0

  (* [expected] is either "" (stderr must be exactly empty) or a newline-joined
     list of substrings that must all appear. The live FC01/FC05 routes now
     emit no KARD-W baking warning (datum-bound residual); ruling 25 (C16)
     silenced the CPS note too, so successful compiles assert "". *)
  )


(** FAM-1: every non-locked Karda route is retired. A retired source must not
    compile: the direct seam either raises [Invalid_argument] or returns an
    artifact-less outcome whose diagnostics carry the KARD-SURFACE-RETIRED
    refusal naming the retired shape. *)
let assert_direct_retired ~shape ~label compile =
  if !Surface.retirement_enabled then (

    let path = label ^ ".karda" in
    let check text =
      assert_bool (label ^ ": expected KARD-SURFACE-RETIRED, got: " ^ text)
        (contains_sub ~sub:"KARD-SURFACE-RETIRED" text);
      assert_bool
        (label ^ ": retirement names the retired shape (" ^ shape ^ "): " ^ text)
        (contains_sub ~sub:shape text)
    in
    match
      (try Ok (compile ~path) with Invalid_argument message -> Error message)
    with
    | Ok (outcome : Compile.compile_outcome) -> (
        match outcome.Compile.artifacts with
        | Some _ -> assert_failure (label ^ ": retired route must not compile")
        | None ->
            check
              (String.concat "; "
                 (List.map Diagnostic.to_string outcome.Compile.diagnostics)))
    | Error message -> check message
  ) else (

    (* Retirement OFF: the older route runs as on main — it never reports
       KARD-SURFACE-RETIRED, whether it compiles or refuses. *)
    let path = label ^ ".karda" in
    let check text =
      assert_bool
        (label ^ ": older route must not retire with retirement OFF, got: "
       ^ text)
        (not (contains_sub ~sub:"KARD-SURFACE-RETIRED" text))
    in
    match
      (try Ok (compile ~path) with Invalid_argument message -> Error message)
    with
    | Ok (outcome : Compile.compile_outcome) ->
        check
          (String.concat "; "
             (List.map Diagnostic.to_string outcome.Compile.diagnostics))
    | Error message -> check message
  )

(** FAM-1: the CLI refuses a retired source with a non-zero exit, empty
    stdout, KARD-SURFACE-RETIRED plus the shape phrase on stderr, and no
    artifact. *)
let assert_cli_retired ~shape ~label result =
  if !Surface.retirement_enabled then (

    assert_bool (label ^ ": retired compile must fail") (result.status <> 0);
    assert_equal ~msg:(label ^ ": retired compile stdout") "" result.stdout;
    assert_bool
      (label ^ ": stderr reports KARD-SURFACE-RETIRED, got: " ^ result.stderr)
      (contains_sub ~sub:"KARD-SURFACE-RETIRED" result.stderr);
    assert_bool
      (label ^ ": stderr names the retired shape (" ^ shape ^ "), got: "
     ^ result.stderr)
      (contains_sub ~sub:shape result.stderr);
    assert_bool (label ^ ": retired compile writes no artifact")
      (result.artifact = None)
  ) else (

    (* Retirement OFF: the older CLI route runs as on main — it never
       reports KARD-SURFACE-RETIRED on stderr. *)
    assert_bool
      (label ^ ": older CLI route must not retire with retirement OFF, got: "
     ^ result.stderr)
      (not (contains_sub ~sub:"KARD-SURFACE-RETIRED" result.stderr))
  )

let with_terminal_newline text =
  if String.length text > 0 && text.[String.length text - 1] = '\n' then text
  else text ^ "\n"

let assert_artifact label expected result =
  match result.artifact with
  | None -> assert_failure (label ^ ": CLI emitted no artifact")
  | Some actual ->
      let expected =
        if String.length expected > 0 && expected.[String.length expected - 1] = '\n'
        then expected else expected ^ "\n"
      in
      assert_equal ~msg:(label ^ ": output bytes") expected actual

let artifact_of_outcome label (outcome : Compile.compile_outcome) =
  match outcome.artifacts with
  | Some artifact -> artifact
  | None ->
      assert_failure
        (label ^ ": no artifact: "
         ^ String.concat "; " (List.map Diagnostic.to_string outcome.diagnostics))

let stderr_matches ~(expected : string) (actual : string) =
  if expected = "" then actual = ""
  else
    List.for_all
      (fun needle -> needle <> "" && contains_sub ~sub:needle actual)
      (String.split_on_char '\n' expected)

let test_compatibility_controls _ctx =
  if !Surface.retirement_enabled then (

    (* FAM-1: the FC01/FC03 public sources are retired on both CLI modes; the
       CLI refuses them with KARD-SURFACE-RETIRED and writes nothing, and the
       direct seam refuses the same sources the same way. *)
    let cases =
      [ ("canonical FC03 artifact", fc03_source, [], true,
         (fun ~path -> Surface.compile_auto ~path fc03_source));
        ("configured FC01", fc01_source, fc01_args, true,
         (fun ~path -> Surface.compile_auto ~path ~fc01_specialization fc01_source));
        ("canonical FC03 stdout", fc03_source, [], false,
         (fun ~path -> Surface.compile_auto ~path fc03_source));
        ("configured FC01 stdout", fc01_source, fc01_args, false,
         (fun ~path -> Surface.compile_auto ~path ~fc01_specialization fc01_source)) ]
    in
    List.iter
      (fun (label, source, args, output, direct) ->
        with_cli ~source ~args ~output (fun _path result ->
          assert_cli_retired ~shape:"retired canonical array route" ~label result;
          assert_direct_retired ~shape:"retired canonical array route"
            ~label:(label ^ " direct") direct))
      cases
  ) else (

    let cases =
      [ ("canonical FC03 artifact", fc03_source, [], true, "stamp=[RESIDUAL-SC] ok\n", "", None);
        ("configured FC01", fc01_source, fc01_args,
         true, "stamp=[RESIDUAL-SC] ok\n",
         "",
         Some fc01_specialization);
        ("canonical FC03 stdout", fc03_source, [], false, "stamp=[RESIDUAL-SC] ok\n", "", None);
        ("configured FC01 stdout", fc01_source, fc01_args,
         false, "stamp=[RESIDUAL-SC] ok\n",
         "",
         Some fc01_specialization) ]
    in
    List.iter
      (fun (label, source, args, output, expected_stamp, expected_stderr, specialization) ->
        with_cli ~source ~args ~output (fun path result ->
          assert_equal ~msg:(label ^ ": exit") 0 result.status;
          let expected_uplc =
            if output then
              (artifact_of_outcome (label ^ " direct")
                 (match specialization with
                  | None -> Surface.compile_auto ~path source
                  | Some specialization ->
                      Surface.compile_auto ~path
                        ~fc01_specialization:specialization source)).uplc_text
            else
              let value = ref None in
              with_cli ~source ~args ~output:true (fun _path artifact_result ->
                assert_equal ~msg:(label ^ ": artifact-mode exit") 0 artifact_result.status;
                assert_equal ~msg:(label ^ ": artifact-mode stdout") expected_stamp
                  artifact_result.stdout;
                assert_bool (label ^ ": artifact-mode stderr")
                  (stderr_matches ~expected:expected_stderr artifact_result.stderr);
                value := artifact_result.artifact);
              match !value with
              | Some artifact -> artifact
              | None -> assert_failure (label ^ ": artifact-mode emitted no artifact")
          in
          let expected_stdout =
            if output then expected_stamp
            else with_terminal_newline expected_uplc ^ expected_stamp
          in
          assert_equal ~printer:(fun value -> Printf.sprintf "%S" value)
            ~msg:(label ^ ": stdout") expected_stdout result.stdout;
          assert_bool (label ^ ": stderr")
            (stderr_matches ~expected:expected_stderr result.stderr);
          if output then assert_artifact label expected_uplc result
          else assert_bool (label ^ ": no output artifact") (result.artifact = None);
          ))
      cases
  )


let test_legacy_token_compatibility _ctx =
  if !Surface.retirement_enabled then (

    (* FAM-1: the FC01 public source is retired; the legacy-token CLI refuses
       it with KARD-SURFACE-RETIRED and writes nothing. The DEF-J-04 [-o]
       flag handling below is untouched and still pins the refusal rows. *)
    with_legacy_token_cli ~source:fc01_source (fun _path result ->
      assert_cli_retired ~shape:"retired canonical array route"
        ~label:"legacy token FC01" result;
      (* DEF-J-04 (breaking change, user-approved 2026-09-30): the legacy [-o]
         refuses a flag-looking value instead of writing the artifact to a
         file named after the flag — another flag may now follow [-o]'s slot. *)
      with_cli ~source:fc01_source ~args:[ "-o"; "--x" ] ~output:false
        (fun _path rejected ->
          assert_equal ~msg:"legacy -o --x rejection exit" 1 rejected.status;
          assert_equal ~msg:"legacy -o --x rejection stdout" "" rejected.stdout;
          assert_equal ~msg:"legacy -o --x rejection stderr"
            "karda compile: -o requires an argument\n" rejected.stderr;
          assert_bool "legacy -o --x rejection emits no artifact"
            (rejected.artifact = None)))
  ) else (

    with_legacy_token_cli ~source:fc01_source (fun path result ->
      assert_equal 0 result.status;
      assert_equal "stamp=[RESIDUAL-SC] ok\n" result.stdout;
      assert_bool "legacy token stderr is silent"
        (stderr_matches
           ~expected:""
           result.stderr);
      let specialization =
        { Fc01_live.beneficiary =
            Cabol_kernel.Types.Pub_key_hash.of_string "-x";
          minimum = Z.of_int 5; deadline = Z.of_int 10 }
      in
      let direct =
        artifact_of_outcome "legacy token direct"
          (Surface.compile_auto ~path ~fc01_specialization:specialization fc01_source)
      in
      assert_artifact "legacy -o x.uplc / --beneficiary -x" direct.uplc_text result;
      (* DEF-J-04 (breaking change, user-approved 2026-09-30): the legacy [-o]
         refuses a flag-looking value instead of writing the artifact to a
         file named after the flag — another flag may now follow [-o]'s slot. *)
      with_cli ~source:fc01_source ~args:[ "-o"; "--x" ] ~output:false
        (fun _path rejected ->
          assert_equal ~msg:"legacy -o --x rejection exit" 1 rejected.status;
          assert_equal ~msg:"legacy -o --x rejection stdout" "" rejected.stdout;
          assert_equal ~msg:"legacy -o --x rejection stderr"
            "karda compile: -o requires an argument\n" rejected.stderr;
          assert_bool "legacy -o --x rejection emits no artifact"
            (rejected.artifact = None)))
  )


let test_fc03_flagship_output_compatibility _ctx =
  if !Surface.retirement_enabled then (

    (* FAM-1: the FC03 public source is retired; the flagship-output CLI
       refuses it with KARD-SURFACE-RETIRED and writes nothing. *)
    with_legacy_flagship_output_cli ~source:fc03_source (fun _path result ->
      assert_cli_retired ~shape:"retired canonical array route"
        ~label:"FC03 flagship output" result)
  ) else (

    with_legacy_flagship_output_cli ~source:fc03_source (fun path result ->
      assert_equal ~msg:"FC03 -o flagship.uplc exit" 0 result.status;
      assert_equal ~msg:"FC03 -o flagship.uplc stdout" "stamp=[RESIDUAL-SC] ok\n"
        result.stdout;
      assert_equal ~msg:"FC03 -o flagship.uplc stderr" "" result.stderr;
      let direct =
        artifact_of_outcome "FC03 direct public artifact"
          (Surface.compile_auto ~path fc03_source)
      in
      assert_artifact "FC03 -o flagship.uplc artifact" direct.uplc_text result)
  )


let test_flagship_in_legacy_value_positions _ctx =
  let cases =
    [ ([ "--beneficiary"; "--flagship" ],
       "karda compile: --beneficiary requires an argument");
      ([ "--minimum"; "--flagship" ],
       "karda compile: --minimum requires an argument");
      ([ "--deadline"; "--flagship" ],
       "karda compile: --deadline requires an argument") ]
  in
  List.iter
    (fun (args, expected) ->
      with_cli ~source:"" ~args ~output:false (fun _path result ->
        assert_equal ~msg:(expected ^ " exit") 1 result.status;
        assert_equal ~msg:(expected ^ " stdout") "" result.stdout;
        assert_equal ~msg:(expected ^ " stderr") (expected ^ "\n") result.stderr;
        assert_bool (expected ^ " no artifact") (result.artifact = None)))
    cases

let test_map_output_canonical_byte_identity _ctx =
  if !Surface.retirement_enabled then (

    (* FAM-1: the FC01/FC03/FC05 public sources are retired; both the
       --map-output CLI and the direct seam refuse them with
       KARD-SURFACE-RETIRED, so no UPLC or source map is written. *)
    let cases =
      [ ("FC01", fc01_source, fc01_args,
         (fun ~path -> Surface.compile_auto ~path ~fc01_specialization fc01_source));
        ("FC03", fc03_source, [],
         (fun ~path -> Surface.compile_auto ~path fc03_source));
        ("FC05", fc05_source, fc05_args,
         (fun ~path -> Surface.compile_auto ~path ~fc05_specialization fc05_source)) ]
    in
    List.iter
      (fun (label, source, args, direct_of_path) ->
        with_private_map_cli ~source ~args (fun _paths result ->
          assert_cli_retired ~shape:"retired canonical array route" ~label result;
          assert_direct_retired ~shape:"retired canonical array route"
            ~label:(label ^ " direct") direct_of_path))
      cases
  ) else (

    let cases =
      [ ("FC01", fc01_source, fc01_args,
         (fun path ->
           Surface.compile_auto ~path ~fc01_specialization fc01_source));
        ("FC03", fc03_source, [],
         (fun path -> Surface.compile_auto ~path fc03_source));
        ("FC05", fc05_source, fc05_args,
         (fun path ->
           Surface.compile_auto ~path
             ~fc05_specialization:
               { Fc05_live.beneficiary = beneficiary; custodian;
                 minimum = Z.of_int 5; deadline = Z.of_int 10 }
             fc05_source)) ]
    in
    List.iter
      (fun (label, source, args, direct_of_path) ->
        with_private_map_cli ~source ~args (fun paths result ->
          assert_equal ~msg:(label ^ " map exit") 0 result.status;
          let direct = artifact_of_outcome (label ^ " direct")
              (direct_of_path paths.source_path)
          in
          assert_equal ~msg:(label ^ " UPLC CLI/direct bytes")
            (with_terminal_newline direct.uplc_text)
            (read_file paths.uplc_path);
          match direct.source_map_v3 with
          | None -> assert_failure (label ^ ": direct artifact has no source map")
          | Some expected_map ->
              assert_equal ~msg:(label ^ " map CLI/direct bytes") expected_map
                (read_file paths.map_path);
              (match
                 Source_map_v3.decode ~empty_policy:Source_map_v3.Require_nonempty
                   expected_map
               with
               | Error error ->
                   assert_failure
                     (label ^ " actual-filename map decode failed: " ^
                      Source_map_v3.error_to_string error)
               | Ok decoded ->
                   assert_bool (label ^ " map retained named locations")
                     (decoded.named_mappings <> []);
                   List.iter
                     (fun mapping ->
                       assert_equal
                         ~msg:(label ^ " exact actual-filename map provenance")
                         paths.source_path mapping.Source_map_v3.source)
                     decoded.named_mappings)))
      cases
  )


type parallel_flagship = {
  parallel_label : string;
  parallel_source : string;
  parallel_path : string;
  parallel_compile : path:string -> string -> Compile.compile_outcome;
}

type parallel_worker_result =
  (Backend_artifacts.t, exn) result

type parallel_worker_handle =
  { worker_label : string;
    worker_number : int;
    worker_domain : parallel_worker_result Domain.t option;
    worker_spawn_error : exn option }

let parallel_flagships =
  [ { parallel_label = "FC01";
      parallel_source = fc01_source;
      parallel_path = parallel_public_path;
      parallel_compile =
        (fun ~path source ->
          Surface.compile_auto ~path ~fc01_specialization source) };
    { parallel_label = "FC03";
      parallel_source = fc03_source;
      parallel_path = parallel_public_path;
      parallel_compile =
        (fun ~path source -> Surface.compile_auto ~path source) };
    { parallel_label = "FC05";
      parallel_source = fc05_source;
      parallel_path = parallel_public_path;
      parallel_compile =
        (fun ~path source ->
          Surface.compile_auto ~path ~fc05_specialization source) } ]

let parallel_worker_artifact flagship =
  (* FAM-1: a retired source either raises [Invalid_argument] or returns an
     artifact-less outcome; both surface as [Error] carrying the refusal. *)
  try
    match
      flagship.parallel_compile ~path:flagship.parallel_path
        flagship.parallel_source
    with
    | (outcome : Compile.compile_outcome) -> (
        match outcome.Compile.artifacts with
        | Some artifact -> Ok artifact
        | None ->
            Error
              (Invalid_argument
                 (String.concat "; "
                    (List.map Diagnostic.to_string
                       outcome.Compile.diagnostics))))
  with exn -> Error exn

let parallel_join handle =
  match handle.worker_domain, handle.worker_spawn_error with
  | Some domain, _ -> (try Domain.join domain with exn -> Error exn)
  | None, Some exn -> Error exn
  | None, None ->
      Error (Failure "parallel worker has neither a domain nor a spawn error")

let parallel_artifact flagship =
  artifact_of_outcome
    (flagship.parallel_label ^ " parallel baseline")
    (flagship.parallel_compile ~path:flagship.parallel_path
       flagship.parallel_source)

let parallel_worker_artifact_base flagship =
  try
    Ok
      (artifact_of_outcome
         (flagship.parallel_label ^ " parallel worker")
         (flagship.parallel_compile ~path:flagship.parallel_path
            flagship.parallel_source))
  with exn -> Error exn

let parallel_source_map label worker (artifact : Backend_artifacts.t) =
  let where = Printf.sprintf "%s worker-%d source_map_v3" label worker in
  match artifact.Backend_artifacts.source_map_v3 with
  | None -> assert_failure (where ^ ": missing")
  | Some source_map ->
      (match
         Source_map_v3.decode ~empty_policy:Source_map_v3.Require_nonempty
           source_map
       with
       | Ok decoded -> decoded
       | Error error ->
           assert_failure
             (where ^ ": decode failed: " ^ Source_map_v3.error_to_string error))

let assert_parallel_artifact label worker
    (baseline : Backend_artifacts.t) (baseline_map : Source_map_v3.decoded)
    (actual : Backend_artifacts.t) =
  let field name = Printf.sprintf "%s worker-%d %s" label worker name in
  assert_equal ~msg:(field "uplc_program") baseline.uplc_program
    actual.uplc_program;
  assert_equal ~msg:(field "uplc_text") baseline.uplc_text actual.uplc_text;
  assert_equal ~msg:(field "uplc_compact_text") baseline.uplc_compact_text
    actual.uplc_compact_text;
  assert_equal ~msg:(field "source_map_v3 bytes") baseline.source_map_v3
    actual.source_map_v3;
  assert_equal ~msg:(field "structural_report.pre_opt_ok")
    baseline.structural_report.pre_opt_ok actual.structural_report.pre_opt_ok;
  assert_equal ~msg:(field "structural_report.post_opt_ok")
    baseline.structural_report.post_opt_ok
    actual.structural_report.post_opt_ok;
  assert_equal ~msg:(field "structural_report.messages")
    baseline.structural_report.messages actual.structural_report.messages;
  assert_equal ~msg:(field "build_fingerprint") baseline.build_fingerprint
    actual.build_fingerprint;
  assert_equal ~msg:(field "residual_mode") baseline.residual_mode
    actual.residual_mode;
  let actual_map = parallel_source_map label worker actual in
  assert_equal ~msg:(field "source_map_v3 decoded stats") baseline_map.stats
    actual_map.stats;
  assert_equal ~msg:(field "source_map_v3 decoded named_mappings (locations)")
    baseline_map.named_mappings actual_map.named_mappings;
  assert_equal ~msg:(field "source_map_v3 decoded mapped_names")
    baseline_map.mapped_names actual_map.mapped_names

let test_parallel_surface_compile_auto_determinism _ctx =
  if !Surface.retirement_enabled then (

    (* FAM-1: the FC01/FC03/FC05 public sources are retired. Parallel
       compile_auto deterministically raises the same KARD-SURFACE-RETIRED
       refusal on every worker instead of producing artifacts. *)
    let check flagship =
      let spawn worker_number =
        try
          { worker_label = flagship.parallel_label;
            worker_number;
            worker_domain =
              Some (Domain.spawn (fun () -> parallel_worker_artifact flagship));
            worker_spawn_error = None }
        with exn ->
          { worker_label = flagship.parallel_label;
            worker_number;
            worker_domain = None;
            worker_spawn_error = Some exn }
      in
      (* All 8 spawn attempts finish before the first join, so the 8 domains
         run concurrently before any is joined. *)
      let workers = List.init 8 (fun index -> spawn (index + 1)) in
      List.iter
        (fun handle ->
          match parallel_join handle with
          | Ok _ ->
              assert_failure
                (Printf.sprintf "%s worker-%d: retired route must not compile"
                   handle.worker_label handle.worker_number)
          | Error (Invalid_argument message) ->
              assert_bool
                (Printf.sprintf
                   "%s worker-%d: expected KARD-SURFACE-RETIRED, got: %s"
                   handle.worker_label handle.worker_number message)
                (contains_sub ~sub:"KARD-SURFACE-RETIRED" message);
              assert_bool
                (Printf.sprintf
                   "%s worker-%d: retirement names the canonical array route, \
                    got: %s"
                   handle.worker_label handle.worker_number message)
                (contains_sub ~sub:"retired canonical array route" message)
          | Error exn ->
              assert_failure
                (Printf.sprintf "%s worker-%d: wrong exception: %s"
                   handle.worker_label handle.worker_number
                   (Printexc.to_string exn)))
        workers
    in
    List.iter check parallel_flagships
  ) else (

    let baselines =
      List.map
        (fun flagship ->
          let artifact = parallel_artifact flagship in
          let map = parallel_source_map flagship.parallel_label 0 artifact in
          assert_bool
            (flagship.parallel_label ^ " baseline decoded named locations")
            (map.named_mappings <> []);
          (flagship, artifact, map))
        parallel_flagships
    in
    let rec spawn_flagship flagship worker_number remaining =
      if worker_number > 8 then remaining
      else
        let handle =
          try
            { worker_label = flagship.parallel_label;
              worker_number;
              worker_domain =
                Some (Domain.spawn (fun () -> parallel_worker_artifact_base flagship));
              worker_spawn_error = None }
          with exn ->
            { worker_label = flagship.parallel_label;
              worker_number;
              worker_domain = None;
              worker_spawn_error = Some exn }
        in
        spawn_flagship flagship (worker_number + 1) (handle :: remaining)
    in
    let rec spawn_all = function
      | [] -> []
      | flagship :: rest ->
          spawn_flagship flagship 1 [] @ spawn_all rest
    in
    (* All 24 spawn attempts finish before the first join. On the success path,
       all 24 domains therefore run concurrently before any is joined. *)
    let workers = spawn_all parallel_flagships in
    let joined = List.map (fun handle -> (handle, parallel_join handle)) workers in
    List.iter
      (fun (handle, result) ->
        match result with
        | Error exn ->
            assert_failure
              (Printf.sprintf "%s worker-%d compile/join raised: %s"
                 handle.worker_label handle.worker_number (Printexc.to_string exn))
        | Ok actual ->
            let _, baseline, baseline_map =
              List.find
                (fun (flagship, _, _) ->
                  String.equal flagship.parallel_label handle.worker_label)
                baselines
            in
            assert_parallel_artifact handle.worker_label handle.worker_number
              baseline baseline_map actual)
      joined
  )


let test_map_output_parser_diagnostics _ctx =
  let cases =
    [ ([ "--map-output" ],
       "karda compile: --map-output requires an argument");
      ([ "--map-output"; "--flagship" ],
       "karda compile: --map-output requires an argument");
      ([ "--map-output"; "-x" ],
       "karda compile: --map-output requires an argument");
      ([ "--map-output"; "map-a"; "--map-output"; "map-b" ],
       "karda compile: duplicate --map-output");
      ([ "--map-output"; "map-a" ],
       "karda compile: --map-output requires -o") ]
  in
  List.iter
    (fun (args, expected) ->
      with_cli ~source:"" ~args ~output:false (fun _path result ->
        assert_equal ~msg:(expected ^ " exit") 1 result.status;
        assert_equal ~msg:(expected ^ " stdout") "" result.stdout;
        assert_equal ~msg:(expected ^ " stderr") (expected ^ "\n") result.stderr;
        assert_bool (expected ^ " no artifact") (result.artifact = None)))
    cases

let test_map_output_no_source_map_preserves_sentinels _ctx =
  if !Surface.retirement_enabled then (

    (* FAM-1: the ASSERT residual-vector source is retired before the
       no-source-map diagnostic runs. The refusal still preserves the
       pre-existing sentinel files. *)
    let uplc_sentinel = "existing-uplc-sentinel\n" in
    let map_sentinel = "existing-map-sentinel\n" in
    with_private_map_cli
      ~source:"ASSERT \"owner\" IN SIGNERS\n"
      ~prepare:(fun paths ->
        write_file paths.uplc_path uplc_sentinel;
        write_file paths.map_path map_sentinel)
      ~args:[] (fun paths result ->
        assert_bool "retired ASSERT compile must fail" (result.status <> 0);
        assert_equal ~msg:"retired ASSERT stdout" "" result.stdout;
        assert_bool
          ("retired ASSERT stderr reports KARD-SURFACE-RETIRED, got: "
         ^ result.stderr)
          (contains_sub ~sub:"KARD-SURFACE-RETIRED" result.stderr);
        assert_bool
          ("retired ASSERT stderr names the residual-vector route, got: "
         ^ result.stderr)
          (contains_sub ~sub:"retired residual-vector route" result.stderr);
        assert_equal ~msg:"UPLC sentinel preserved" uplc_sentinel
          (read_file paths.uplc_path);
        assert_equal ~msg:"map sentinel preserved" map_sentinel
          (read_file paths.map_path))
  ) else (

    let uplc_sentinel = "existing-uplc-sentinel\n" in
    let map_sentinel = "existing-map-sentinel\n" in
    with_private_map_cli
      ~source:"ASSERT \"owner\" IN SIGNERS\n"
      ~prepare:(fun paths ->
        write_file paths.uplc_path uplc_sentinel;
        write_file paths.map_path map_sentinel)
      ~args:[] (fun paths result ->
        assert_equal ~msg:"no-source-map exit" 1 result.status;
        assert_equal ~msg:"no-source-map stdout" "" result.stdout;
        assert_equal ~msg:"no-source-map stderr"
          "karda compile: --map-output requested but artifact has no source map\n"
          result.stderr;
        assert_equal ~msg:"UPLC sentinel preserved" uplc_sentinel
          (read_file paths.uplc_path);
        assert_equal ~msg:"map sentinel preserved" map_sentinel
          (read_file paths.map_path))
  )


let test_map_output_aliases_preserve_sentinels _ctx =
  let uplc_sentinel = "existing-uplc-sentinel\n" in
  let map_sentinel = "existing-map-sentinel\n" in
  let through_dot paths basename =
    Filename.concat (Filename.concat paths.directory ".") basename
  in
  let cases =
    [ ("same output",
       (fun paths ->
         [ "compile"; paths.source_path; "-o"; paths.uplc_path;
           "--map-output"; through_dot paths "artifact.uplc" ]),
       "karda compile: -o and --map-output must name different files");
      ("UPLC aliases source",
       (fun paths ->
         [ "compile"; paths.source_path; "-o";
           through_dot paths "source.karda";
           "--map-output"; paths.map_path ]),
       "karda compile: -o must not alias FILE");
      ("map aliases source",
       (fun paths ->
         [ "compile"; paths.source_path; "-o"; paths.uplc_path;
           "--map-output"; through_dot paths "source.karda" ]),
       "karda compile: --map-output must not alias FILE") ]
  in
  List.iter
    (fun (label, command_args, expected) ->
      with_private_map_cli ~prefix:("karda-k1f-alias-" ^ label)
        ~source:fc03_source ~args:[] ~command_args
        ~prepare:(fun paths ->
          write_file paths.uplc_path uplc_sentinel;
          write_file paths.map_path map_sentinel)
        (fun paths result ->
          assert_equal ~msg:(label ^ " exit") 1 result.status;
          assert_equal ~msg:(label ^ " stdout") "" result.stdout;
          assert_equal ~msg:(label ^ " stderr") (expected ^ "\n") result.stderr;
          assert_equal ~msg:(label ^ " source preserved") fc03_source
            (read_file paths.source_path);
          assert_equal ~msg:(label ^ " UPLC sentinel preserved") uplc_sentinel
            (read_file paths.uplc_path);
          assert_equal ~msg:(label ^ " map sentinel preserved") map_sentinel
            (read_file paths.map_path)))
    cases

let test_map_output_help _ctx =
  if !Surface.retirement_enabled then (

    with_private_map_cli ~source:"" ~args:[]
      ~command_args:(fun _paths -> [ "help" ]) (fun _paths result ->
        assert_equal ~msg:"map help exit" 0 result.status;
        assert_equal ~msg:"map help stdout" "" result.stdout;
        assert_bool "help documents map output"
          (contains_sub ~sub:"[--map-output FILE]" result.stderr);
        assert_bool "help documents -o requirement"
          (contains_sub ~sub:"--map-output requires -o" result.stderr))
  ) else (

    with_private_map_cli ~source:"" ~args:[]
      ~command_args:(fun _paths -> [ "help" ]) (fun _paths result ->
        assert_equal ~msg:"map help exit" 0 result.status;
        assert_equal ~msg:"map help stdout" "" result.stdout;
        assert_bool "help documents map output"
          (contains_sub ~sub:"[--map-output FILE]" result.stderr);
        assert_bool "help documents -o requirement"
          (contains_sub ~sub:"--map-output requires -o" result.stderr))
  )


module U = Cabol_uplc.Uplc_ast

let data_i value = U.I (Z.of_int value)

let data_b value = U.B (Bytes.of_string value)

let data_list values = U.DataList values

let teaching_output hash amount =
  Cabol_kernel.Sc_fixture.data_teaching_txout
    ~address:(Cabol_kernel.Types.Pub_key_hash.to_string hash) ~lovelace:amount ()

(* The teaching datum the live residual reads: [Constr 0 [B beneficiary; B
   custodian; I amount; I deadline]] with the specialization's values. Since
   the 2026-08-21 fix the residual reads the deadline from the datum, so
   every evaluation context carries one. *)

let vesting_datum () =
  U.Constr
    (Z.zero,
     [ data_b (Cabol_kernel.Types.Pub_key_hash.to_string beneficiary);
       data_b (Cabol_kernel.Types.Pub_key_hash.to_string custodian);
       data_i 5; data_i 10 ])

let teaching_context ~action_tag ~outputs ~signers ~validity_from =
  let empty = data_list [] in
  let valid =
    Cabol_kernel.Sc_fixture.data_teaching_valid_range ~lower:validity_from ()
  in
  let txinfo =
    U.Constr
      (Z.zero,
       [ empty; empty; data_list outputs; empty; empty; empty; empty; valid;
         data_list signers; empty; empty; empty; empty; empty; empty; empty ])
  in
  let script_info =
    (* Spending with a Just datum. *)
    U.Constr
      (Z.one,
       [ U.Constr (Z.zero, [ U.B (Bytes.of_string "s02-fixture"); U.I Z.zero ]);
         U.Constr (Z.zero, [ vesting_datum () ]) ])
  in
  U.Constr (Z.zero, [ txinfo; action_tag; script_info ])

let claim_context ?(outputs = [ teaching_output beneficiary 5 ])
    ?(signers = [ data_b (Cabol_kernel.Types.Pub_key_hash.to_string beneficiary) ])
    ?(validity_from = 10) ?(action_tag = data_i 1) () =
  teaching_context ~action_tag ~outputs ~signers ~validity_from

let cancel_context ?(signers = [ data_b (Cabol_kernel.Types.Pub_key_hash.to_string custodian) ])
    ?(action_tag = data_i 2) () =
  teaching_context ~action_tag ~outputs:[] ~signers ~validity_from:0

let test_fc05_cli_positive_and_live_matrix _ctx =
  if !Surface.retirement_enabled then (

    (* FAM-1: the FC05 public source is retired; the CLI refuses it with
       KARD-SURFACE-RETIRED and there is no artifact to evaluate. *)
    with_cli ~source:fc05_source ~args:fc05_args ~output:true (fun _path result ->
      assert_cli_retired ~shape:"retired canonical array route"
        ~label:"FC05 positive" result;
      assert_direct_retired ~shape:"retired canonical array route"
        ~label:"FC05 positive direct"
        (fun ~path -> Surface.compile_auto ~path ~fc05_specialization fc05_source))
  ) else (

    with_cli ~source:fc05_source ~args:fc05_args ~output:true (fun path result ->
      assert_equal 0 result.status;
      assert_equal "stamp=[RESIDUAL-SC] ok\n" result.stdout;
      assert_bool "FC05 CLI stderr is silent"
        (stderr_matches
           ~expected:""
           result.stderr);
      let direct = artifact_of_outcome "FC05 direct public artifact"
          (Surface.compile_auto ~path
             ~fc05_specialization:
               { Fc05_live.beneficiary = beneficiary; custodian;
                 minimum = Z.of_int 5; deadline = Z.of_int 10 }
             fc05_source)
      in
      assert_artifact "FC05 CLI/direct" direct.uplc_text result;
      let stranger = Cabol_kernel.Types.Pub_key_hash.of_string "k1f-stranger" in
      let cases =
        [ ("Claim accept", true, claim_context ());
          ("Claim early reject", false, claim_context ~validity_from:9 ());
          ("Claim wrong signer reject", false,
           claim_context ~signers:[ data_b (Cabol_kernel.Types.Pub_key_hash.to_string stranger) ] ());
          ("Claim underpay reject", false, claim_context ~outputs:[ teaching_output beneficiary 4 ] ());
          ("Cancel custodian accept", true, cancel_context ());
          ("Cancel wrong signer reject", false,
           cancel_context ~signers:[ data_b (Cabol_kernel.Types.Pub_key_hash.to_string stranger) ] ());
          ("Unknown action reject", false, claim_context ~action_tag:(data_i 99) ()) ]
      in
      List.iter
        (fun (label, expected, context) ->
          let outcome = Eval_reference.evaluate_validator_with_data direct context in
          assert_equal ~msg:label expected (Eval_reference.is_unit_success outcome))
        cases;
      let stranger_bytes =
        Cabol_uplc.Uplc_pp.hex_of_bytes
          (Bytes.of_string (Cabol_kernel.Types.Pub_key_hash.to_string stranger))
      in
      assert_bool "FC05 runtime-only stranger absent"
        (not (contains_sub ~sub:stranger_bytes direct.uplc_text)))
  )


let test_compile_option_diagnostics _ctx =
  let cases =
    [ ([ "--flagship" ], "karda compile: --flagship requires an argument");
      ([ "--flagship"; "fc01" ],
       "karda compile: --flagship fc01 is not accepted; omit --flagship for the compatible FC01 form");
      ([ "--flagship"; "wat" ],
       "karda compile: unknown flagship \"wat\" (expected fc05)");
      ([ "--flagship"; "fc05"; "--flagship"; "fc05" ],
       "karda compile: duplicate --flagship");
      ([ "--flagship"; "fc05"; "--beneficiary"; "b"; "--minimum"; "1"; "--deadline"; "2" ],
       "karda compile: --flagship fc05 requires --beneficiary, --custodian, --minimum, and --deadline");
      ([ "--custodian"; "c" ],
       "karda compile: unknown flag \"--custodian\"");
      ([ "--flagship"; "fc05"; "--custodian"; "c"; "--custodian"; "d" ],
       "karda compile: duplicate --custodian");
      ([ "--flagship"; "fc05"; "--beneficiary"; "b"; "--custodian"; "c";
         "--minimum"; "1"; "--deadline"; "2"; "--unknown" ],
       "karda compile: unknown flag \"--unknown\"");
      ([ "--beneficiary"; "b"; "--beneficiary"; "c"; "--minimum"; "1"; "--deadline"; "2" ],
       "karda compile: duplicate --beneficiary");
      ([ "--beneficiary"; "b"; "--minimum"; "1"; "--minimum"; "2"; "--deadline"; "2" ],
       "karda compile: duplicate --minimum");
      ([ "--beneficiary"; "b"; "--minimum"; "1"; "--deadline"; "2"; "--deadline"; "3" ],
       "karda compile: duplicate --deadline");
      ([ "--beneficiary"; "b"; "--minimum"; "1" ],
       "karda compile: --beneficiary, --minimum, and --deadline must be supplied together");
      ([ "--beneficiary"; "--minimum" ],
       "karda compile: --beneficiary requires an argument");
      ([ "--custodian"; "--minimum" ],
       "karda compile: unknown flag \"--custodian\"");
      ([ "--minimum"; "--deadline" ],
       "karda compile: --minimum requires an argument");
      ([ "--deadline"; "--beneficiary" ],
       "karda compile: --deadline requires an argument");
      ([ "--minimum"; "nope" ],
       "karda compile: --minimum expects an integer, got \"nope\"");
      ([ "--deadline"; "nope" ],
       "karda compile: --deadline expects an integer, got \"nope\"");
      ([ "--beneficiary"; ""; "--minimum"; "1"; "--deadline"; "2" ],
       "karda compile: --beneficiary requires a nonempty PKH");
      ([ "--flagship"; "fc05"; "--beneficiary"; "b"; "--custodian"; "";
         "--minimum"; "1"; "--deadline"; "2" ],
       "karda compile: --custodian requires a nonempty PKH");
      ([ "--bogus" ], "karda compile: unknown flag \"--bogus\"");
      ([ "another.karda" ], "karda compile: unexpected extra argument") ]
  in
  List.iter
    (fun (args, expected) ->
      with_cli ~source:"" ~args ~output:false (fun _path result ->
        assert_equal ~msg:expected 1 result.status;
        assert_equal ~msg:(expected ^ " stdout") "" result.stdout;
        assert_equal ~msg:(expected ^ " stderr") (expected ^ "\n") result.stderr;
        assert_bool (expected ^ " no artifact") (result.artifact = None)))
    cases

let assert_fail_closed label result =
  assert_equal ~msg:(label ^ " exit") 1 result.status;
  assert_equal ~msg:(label ^ " stdout") "" result.stdout;
  assert_bool (label ^ " located KARD diagnostic")
    (String.length result.stderr > 0
     && contains_sub ~sub:"KARD-E" result.stderr
     && String.length result.stderr >= 5
     && contains_sub ~sub:"line " result.stderr);
  assert_bool (label ^ " no artifact") (result.artifact = None)

let test_fc05_structural_dispatch_negatives _ctx =
  if !Surface.retirement_enabled then (

    (* FAM-1: the FC01/FC03 public sources and the misleading note are all
       retired; every case refuses with KARD-SURFACE-RETIRED, including the
       FC03 case that used to compile under the FC05 factory overlay. *)
    List.iter
      (fun (label, source, prefix) ->
        with_cli ~prefix ~source ~args:fc05_args ~output:true
          (fun _path result ->
            assert_cli_retired ~shape:"retired canonical array route" ~label
              result))
      [ ("FC05 on FC01", fc01_source, "karda-k1f-fc01");
        ("FC05 on ordinary misleading source",
         "note: \"CLAIM CANCEL\"\n", "misleading-fc05-CLAIM-CANCEL");
        ("FC05 on FC03", fc03_source, "karda-k1f-fc03") ]
  ) else (

    (* GEN-8: --flagship is not a second lowerer. Sources compile_auto can
       compile (FC03) keep that residual even with the FC05 factory overlay.
       Catalog FC01 still needs its own specialization, and a non-program
       note is still fail-closed. *)
    List.iter
      (fun (label, source, prefix) ->
        with_cli ~prefix ~source ~args:fc05_args ~output:true
          (fun _path result -> assert_fail_closed label result))
      [ ("FC05 on FC01", fc01_source, "karda-k1f-fc01");
        ("FC05 on ordinary misleading source",
         "note: \"CLAIM CANCEL\"\n", "misleading-fc05-CLAIM-CANCEL") ];
    with_cli ~prefix:"karda-k1f-fc03" ~source:fc03_source ~args:fc05_args
      ~output:true (fun path result ->
        assert_equal ~msg:"FC05 on FC03 exit" 0 result.status;
        let direct =
          artifact_of_outcome "FC03 direct public artifact"
            (Surface.compile_auto ~path fc03_source)
        in
        assert_artifact "FC05 overlay on FC03 uses compile_auto" direct.uplc_text
          result)
  )


let test_fc05_semantic_integer_diagnostic _ctx =
  if !Surface.retirement_enabled then (

    (* FAM-1: the FC05 public source is retired before the minimum range
       check runs. *)
    let args =
      [ "--flagship"; "fc05"; "--beneficiary"; "k1f-beneficiary";
        "--custodian"; "k1f-custodian"; "--minimum"; "-1"; "--deadline"; "10" ]
    in
    with_cli ~source:fc05_source ~args ~output:true (fun _path result ->
      assert_cli_retired ~shape:"retired canonical array route"
        ~label:"FC05 negative minimum" result)
  ) else (

    let args =
      [ "--flagship"; "fc05"; "--beneficiary"; "k1f-beneficiary";
        "--custodian"; "k1f-custodian"; "--minimum"; "-1"; "--deadline"; "10" ]
    in
    with_cli ~source:fc05_source ~args ~output:true (fun _path result ->
      assert_fail_closed "FC05 negative minimum" result;
      assert_bool "FC05 negative minimum uses live range diagnostic"
        (contains_sub ~sub:"KARD-E2452" result.stderr))
  )


let suite =
  "k1f-fc05-cli" >::: [
    "compatibility controls" >:: test_compatibility_controls;
    "legacy token compatibility" >:: test_legacy_token_compatibility;
    "FC03 flagship output compatibility" >:: test_fc03_flagship_output_compatibility;
    "flagship in legacy value positions" >:: test_flagship_in_legacy_value_positions;
    "map-output canonical byte identity" >:: test_map_output_canonical_byte_identity;
    "parallel Surface.compile_auto determinism"
      >:: test_parallel_surface_compile_auto_determinism;
    "map-output parser diagnostics" >:: test_map_output_parser_diagnostics;
    "map-output no-source-map sentinels" >:: test_map_output_no_source_map_preserves_sentinels;
    "map-output alias sentinels" >:: test_map_output_aliases_preserve_sentinels;
    "map-output help" >:: test_map_output_help;
    "FC05 positive and live matrix" >:: test_fc05_cli_positive_and_live_matrix;
    "compile option diagnostics" >:: test_compile_option_diagnostics;
    "FC05 structural dispatch negatives" >:: test_fc05_structural_dispatch_negatives;
    "FC05 semantic integer diagnostic" >:: test_fc05_semantic_integer_diagnostic ]

let () = run_test_tt_main suite
