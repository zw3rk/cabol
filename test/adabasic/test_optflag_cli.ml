(* -O LEVEL / --no-optimize on `adabasic compile` (cost auto-research, step 2).
   The option reaches the locked FC01 route through the shared backend, so
   the emitted UPLC changes with the level. Without the option nothing
   changes: the default output is pinned by comparing with an explicit
   `-O 3` (the default level), not by a digest literal. Statuses and
   messages follow CABOL: status 1 for an invalid level, 2 for a missing
   one, on the legacy and the public (five-output) compile. The options are
   recognised only at flag positions: a file or an output named `-O` or
   `--no-optimize` keeps its old meaning. *)

open OUnit2

let required env =
  match Sys.getenv_opt env with
  | Some path -> path
  | None -> assert_failure (env ^ " is not set")

(* Absolute, because some cases change the working directory. *)
let absolute path =
  if Filename.is_relative path then Filename.concat (Sys.getcwd ()) path
  else path

let cli = absolute (required "ADABASIC_OPTFLAG_CLI")
let source = absolute (required "ADABASIC_OPTFLAG_SRC")
let public_source = absolute (required "ADABASIC_OPTFLAG_PUBLIC_SRC")

(* Whether `-o -O` / `-o --no-optimize` name an output file (the grammar
   accepts any token as the -o value) or are refused as before. *)
let flag_like_output_accepted = true

let status_code = function
  | Unix.WEXITED code -> code
  | Unix.WSIGNALED signal | Unix.WSTOPPED signal -> 128 + signal

let read_all channel =
  let buffer = Buffer.create 1024 in
  (try
     while true do
       Buffer.add_channel buffer channel 4096
     done
   with End_of_file -> ());
  Buffer.contents buffer

let run_cli args =
  let argv = Array.of_list (cli :: args) in
  let out_c, in_c, err_c =
    Unix.open_process_args_full cli argv (Unix.environment ())
  in
  close_out in_c;
  let stdout = read_all out_c in
  let stderr = read_all err_c in
  let status = status_code (Unix.close_process_full (out_c, in_c, err_c)) in
  (status, stdout, stderr)

let contains haystack needle =
  let n = String.length needle in
  let rec loop i =
    i + n <= String.length haystack
    && (String.sub haystack i n = needle || loop (i + 1))
  in
  n = 0 || loop 0

let read path = In_channel.with_open_bin path In_channel.input_all
let write path text = Out_channel.with_open_bin path (fun c -> output_string c text)

(* A fresh scratch directory, removed with its files afterwards. *)
let with_dir f =
  let dir = Filename.temp_dir "adabasic-optflag-" "" in
  let cwd = Sys.getcwd () in
  Fun.protect
    ~finally:(fun () ->
      Sys.chdir cwd;
      Array.iter
        (fun name -> try Sys.remove (Filename.concat dir name) with Sys_error _ -> ())
        (try Sys.readdir dir with Sys_error _ -> [||]);
      try Sys.rmdir dir with Sys_error _ -> ())
    (fun () -> f dir)

(* Compile the locked fixture with [extra] flags; return the UPLC bytes. *)
let compile extra =
  with_dir (fun dir ->
      let out = Filename.concat dir "out.uplc" in
      let status, _stdout, stderr =
        run_cli ([ "compile"; source; "-o"; out ] @ extra)
      in
      let text =
        if status = 0 then Some (read out) else None
      in
      (status, text, stderr))

let ok extra =
  match compile extra with
  | 0, Some text, _ -> text
  | status, _, stderr ->
      assert_failure
        (Printf.sprintf "adabasic compile %s: exit %d: %s"
           (String.concat " " extra) status stderr)

(* The five-output public profile; [src] is the --source value, [dir] the
   working directory (the outputs land in it). *)
let public ?(src = public_source) dir extra =
  let p name = Filename.concat dir name in
  run_cli
    ([ "compile"; "--family-diagnostic"; "--source"; src; "--out"; p "p.uplc";
       "--compact-out"; p "p.compact"; "--map"; p "p.map"; "--fingerprint";
       p "p.fp"; "--blueprint"; p "p.bp" ]
     @ extra)

let test_default_unchanged _ =
  let plain = ok [] in
  assert_bool "non-empty" (String.length plain > 0);
  assert_equal ~msg:"no option = -O 3 (the default level)" plain (ok [ "-O"; "3" ])

let test_levels_change_output _ =
  let o0 = ok [ "-O"; "0" ] and o3 = ok [ "-O"; "3" ] in
  assert_bool "-O 0 and -O 3 differ" (o0 <> o3);
  assert_bool "-O 3 is shorter than -O 0" (String.length o3 < String.length o0)

let test_no_optimize_is_o0 _ =
  assert_equal ~msg:"--no-optimize = -O 0" (ok [ "-O"; "0" ])
    (ok [ "--no-optimize" ]);
  assert_equal ~msg:"-O wins over --no-optimize" (ok [ "-O"; "3" ])
    (ok [ "--no-optimize"; "-O"; "3" ])

(* F3: CABOL's statuses and message bodies, legacy and public. *)
let test_invalid_and_missing_level _ =
  let status, text, stderr = compile [ "-O"; "9" ] in
  assert_equal ~msg:"invalid level: status 1" ~printer:string_of_int 1 status;
  assert_equal ~msg:"no output" None text;
  assert_bool ("CABOL wording in: " ^ stderr)
    (contains stderr "Invalid optimization level: 9 (valid: 0-3)");
  let status, text, stderr = compile [ "-O" ] in
  assert_equal ~msg:"missing level: status 2" ~printer:string_of_int 2 status;
  assert_equal ~msg:"no output" None text;
  assert_bool ("needs an argument: " ^ stderr)
    (contains stderr "option '-O' needs an argument");
  with_dir (fun dir ->
      let status, _, stderr = public dir [ "-O"; "xyz" ] in
      assert_equal ~msg:"public invalid level: status 1" ~printer:string_of_int
        1 status;
      assert_bool ("public wording in: " ^ stderr)
        (contains stderr "Invalid optimization level: xyz (valid: 0-3)");
      let status, _, stderr = public dir [ "-O" ] in
      assert_equal ~msg:"public missing level: status 2"
        ~printer:string_of_int 2 status;
      assert_bool ("public needs an argument: " ^ stderr)
        (contains stderr "option '-O' needs an argument");
      assert_bool "no public output on refusal"
        (not (Sys.file_exists (Filename.concat dir "p.uplc"))))

(* The public profile honours the level too. *)
let test_public_level _ =
  with_dir (fun dir ->
      let status, _, stderr = public dir [ "-O"; "0" ] in
      assert_equal ~msg:("public -O 0: " ^ stderr) ~printer:string_of_int 0 status;
      let o0 = read (Filename.concat dir "p.uplc") in
      let status, _, _ = public dir [ "-O"; "3" ] in
      assert_equal ~printer:string_of_int 0 status;
      let o3 = read (Filename.concat dir "p.uplc") in
      assert_bool "public -O 0 and -O 3 differ" (o0 <> o3))

(* F2: the options are recognised at flag positions only. *)
let test_file_named_like_option _ =
  with_dir (fun dir ->
      let expected =
        let status, _, stderr = public dir [] in
        assert_equal ~msg:("plain public compile: " ^ stderr)
          ~printer:string_of_int 0 status;
        read (Filename.concat dir "p.uplc")
      in
      List.iter
        (fun name ->
          write (Filename.concat dir name) (read public_source);
          Sys.chdir dir;
          let status, _, stderr = public ~src:name dir [] in
          assert_equal
            ~msg:(Printf.sprintf "--source %s (status; stderr=%s)" name stderr)
            ~printer:string_of_int 0 status;
          assert_equal ~msg:("--source " ^ name ^ " compiles the file")
            expected (read (Filename.concat dir "p.uplc")))
        [ "-O"; "--no-optimize" ])

let test_option_like_output_name _ =
  let plain = ok [] in
  List.iter
    (fun name ->
      with_dir (fun dir ->
          Sys.chdir dir;
          let status, _, stderr = run_cli [ "compile"; source; "-o"; name ] in
          if flag_like_output_accepted then (
            assert_equal ~msg:("-o " ^ name ^ ": " ^ stderr)
              ~printer:string_of_int 0 status;
            assert_equal ~msg:("-o " ^ name ^ " names the output file")
              plain (read (Filename.concat dir name)))
          else (
            assert_equal ~msg:("-o " ^ name ^ " refused as before")
              ~printer:string_of_int 1 status;
            assert_bool ("-o requires an argument: " ^ stderr)
              (contains stderr "-o requires an argument");
            assert_bool "no file written"
              (not (Sys.file_exists (Filename.concat dir name))))))
    [ "-O"; "--no-optimize" ]

let test_flag_positions _ =
  let o3 = ok [ "-O"; "3" ] in
  with_dir (fun dir ->
      let out = Filename.concat dir "out.uplc" in
      let run args =
        let status, _, stderr = run_cli ("compile" :: args) in
        assert_equal ~msg:(String.concat " " args ^ ": " ^ stderr)
          ~printer:string_of_int 0 status;
        read out
      in
      assert_equal ~msg:"-O before the source" o3
        (run [ "-O"; "3"; source; "-o"; out ]);
      assert_equal ~msg:"-O between source and -o" o3
        (run [ source; "-O"; "3"; "-o"; out ]);
      assert_equal ~msg:"-O after the output" o3
        (run [ source; "-o"; out; "-O"; "3" ]))

(* F4: every compile entry point retires a narrowing source with the
   located ABAS-SURFACE-RETIRED diagnostic (FAM-1, lane 96). Level
   behaviour on the forward surface is pinned by the CONTRACT cells. *)
let narrowing_source_text =
  "PLUTUS V3\n\
   TYPE VestingDatum beneficiary AS KEYHASH, deadline AS TIME\n\
   CONTEXT CTX AS SCRIPTCONTEXT\n\
   WITH CTX.SCRIPT AS SPENDING\n\
  \  WITH DATUM AS VestingDatum\n\
  \    REQUIRE beneficiary IN CTX.TX.SIGNATORIES\n\
  \    REQUIRE CTX.TX.VALIDITY.FROM >= deadline\n\
  \    ACCEPT\n\
  \  END WITH\n\
   END WITH\n"

let test_narrowing_entry_points _ =
  with_dir (fun dir ->
      let src = Filename.concat dir "narrowing.abas" in
      write src narrowing_source_text;
      let out = Filename.concat dir "n.uplc" in
      let entries =
        [ ("compile", fun lvl -> [ "compile"; src; "-o"; out ] @ lvl);
          ("compile --source-map",
           fun lvl -> [ "compile"; src; "-o"; out; "--source-map" ] @ lvl);
          ("program compile", fun lvl -> [ "program"; "compile"; src; "-o"; out ] @ lvl);
          ("public --source",
           fun lvl ->
             [ "compile"; "--family-diagnostic"; "--source"; src; "--out"; out;
               "--compact-out"; Filename.concat dir "n.c"; "--map";
               Filename.concat dir "n.m"; "--fingerprint";
               Filename.concat dir "n.f"; "--blueprint";
               Filename.concat dir "n.b" ]
             @ lvl) ]
      in
      List.iter
        (fun (label, args) ->
          let run lvl =
            let status, _, stderr = run_cli (args lvl) in
            if String.equal label "public --source" then
              (* Lane 96: the family-diagnostic route reports the retirement
                 as a structured JSON diagnostic and exits 2: same code,
                 same located span, different envelope. *)
              let () =
                assert_equal
                  ~msg:(label ^ " " ^ String.concat " " lvl ^ ": " ^ stderr)
                  ~printer:string_of_int 2 status
              in
              let () =
                assert_bool
                  (label ^ ": ABAS-SURFACE-RETIRED JSON: " ^ stderr)
                  (contains stderr "\"code\":\"ABAS-SURFACE-RETIRED\"")
              in
              assert_bool (label ^ ": located at 1:1: " ^ stderr)
                (contains stderr "\"line_start\":1")
            else
              let () =
                assert_equal
                  ~msg:(label ^ " " ^ String.concat " " lvl ^ ": " ^ stderr)
                  ~printer:string_of_int 1 status
              in
              let () =
                assert_bool (label ^ ": ABAS-SURFACE-RETIRED: " ^ stderr)
                  (contains stderr "ABAS-SURFACE-RETIRED")
              in
              assert_bool (label ^ ": located at 1:1: " ^ stderr)
                (contains stderr ":1:1")
          in
          List.iter
            (fun lvl -> run lvl)
            [ []; [ "-O"; "0" ]; [ "-O"; "1" ]; [ "-O"; "2" ]; [ "-O"; "3" ];
              [ "--no-optimize" ] ])
        entries)

let () =
  run_test_tt_main
    ("adabasic optflag cli"
     >::: [ "default unchanged" >:: test_default_unchanged;
            "levels change output" >:: test_levels_change_output;
            "--no-optimize is -O 0" >:: test_no_optimize_is_o0;
            "invalid and missing level (statuses)"
            >:: test_invalid_and_missing_level;
            "public profile honours the level" >:: test_public_level;
            "file named like an option" >:: test_file_named_like_option;
            "output named like an option" >:: test_option_like_output_name;
            "flag positions" >:: test_flag_positions;
            "narrowing entry points" >:: test_narrowing_entry_points ])
