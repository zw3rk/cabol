(** Uniform-CLI parity across all five language binaries ([cabol],
    [pascard], [adabasic], [cardalog], [karda]): [version]/[--version],
    [check], [compile] (with a source map), [run]/[eval], and [cost]
    must accept their flags BOTH before and after the positional FILE,
    with identical exit codes and outcome text.

    CLI-level test: drives the real executables. Paths arrive via
    [UNIFORM_CLI_<LANG>] environment variables set by the dune stanza
    (with a build-layout fallback for ad-hoc runs), so the test never
    guesses where binaries were installed. Fixture trees are created
    under the test's working directory, never TMPDIR. *)

open OUnit2

let exe_of env fallback_rel =
  let path =
    match Sys.getenv_opt env with
    | Some p -> p
    | None ->
        Filename.concat (Filename.dirname Sys.executable_name) fallback_rel
  in
  if Filename.is_relative path then Filename.concat (Sys.getcwd ()) path
  else path

let datum_hex = "d87980" (* Plutus Data: Constr 0 [] *)
let redeemer_hex = "00" (* Plutus Data: I 0 *)
let bad_context_hex = "00" (* I 0 where a ScriptContext Constr is required *)

type lang = {
  id : string;
  exe : string;
  file_name : string;
  source : string;
  test_block : string;
    (** Inline unit/property tests appended to [source] for the
        [<lang> test FILE] subcommand tests. *)
  accept_extra : string list;
      (* Extra flags the accepting [run] needs: CABOL's checked
         ledger-context guards reject the synthetic fixture context,
         so its accepting case disables that one class. *)
}

let cabol_source =
  "       IDENTIFICATION DIVISION.\n\
  \       CONTRACT-ID. UNIFORM-CLI-ACCEPT.\n\
  \       SCRIPT-PURPOSE. SPENDING.\n\
  \       ENVIRONMENT DIVISION.\n\
  \       CONFIGURATION SECTION.\n\
  \       COMPILER-TARGET. CARDANO-UPLC-V3.\n\
  \       DATA DIVISION.\n\
  \       LINKAGE SECTION.\n\
  \       01 SCRIPT-CONTEXT.\n\
  \       05 SPEND-TRANSACTION.\n\
  \          10 FILLER          PIC X(1).\n\
  \       05 SPEND-REDEEMER.\n\
  \          10 FILLER          PIC X(1).\n\
  \       05 SCRIPT-INFO.\n\
  \       10 SPEND-DATUM.\n\
  \          15 FILLER          PIC X(1).\n\
  \       PROCEDURE DIVISION.\n\
  \       ALWAYS-ACCEPT.\n\
  \           ACCEPT.\n\
  \       END CONTRACT UNIFORM-CLI-ACCEPT.\n"

let langs =
  [
    {
      id = "cabol";
      exe = exe_of "UNIFORM_CLI_CABOL" "../src/cabol.exe";
      file_name = "accept.cabol";
      source = cabol_source;
            test_block =
        "       TEST DIVISION.\n\
        \       UNIT-TEST \"always accepts\".\n\
        \           EXPECT ACCEPT.\n\
        \       PROPERTY \"any redeemer accepts\" FORALL redeemer : int(0, 100).\n\
        \           EXPECT ACCEPT.\n\
        \       END TEST DIVISION.\n";
      accept_extra = [ "--unchecked"; "ledger-context" ];
    };
    {
      id = "pascard";
      exe = exe_of "UNIFORM_CLI_PASCARD" "../src/pascard/pascard_main.exe";
      file_name = "accept.pascard";
      source = "program AlwaysAccept; plutus v3; begin accept end.\n";
            test_block =
        "test 'always accepts' begin expect accept; end;\n\
        property 'any redeemer accepts' (redeemer: int(0, 100)) begin expect accept; end;\n";
      accept_extra = [];
    };
    {
      id = "adabasic";
      exe = exe_of "UNIFORM_CLI_ADABASIC" "../src/adabasic/adabasic_main.exe";
      file_name = "accept.abas";
      source =
        "CONTRACT AlwaysAccept\nTARGET Cardano.PlutusV3\n\nVALIDATOR Main\n  \
         ACCEPT\nEND VALIDATOR\nEND CONTRACT\n";
            test_block =
        "\nTEST \"always accepts\"\n\
        EXPECT ACCEPT\n\
        END TEST\n\
        PROPERTY \"any redeemer accepts\" FORALL redeemer : int(0, 100)\n\
        EXPECT ACCEPT\n\
        END PROPERTY\n";
      accept_extra = [];
    };
    {
      id = "cardalog";
      exe = exe_of "UNIFORM_CLI_CARDALOG" "../src/cardalog/cardalog_main.exe";
      file_name = "accept.clog";
      source =
        ":- module(uniform_cli_accept, [spend/1]).\n\
        \ :- use_module(cardano_plutus_v3).\n\
         spend(script_context(Tx, _, spending_script(_, _))) :- true.\n";
            test_block =
        "test(always_accepts) :- expect(accept).\n\
        property(any_redeemer, [redeemer:int(0, 100)]) :- expect(accept).\n";
      accept_extra = [];
    };
    {
      id = "karda";
      exe = exe_of "UNIFORM_CLI_KARDA" "../src/karda/karda_main.exe";
      file_name = "accept.karda";
      source =
        "imports:`PlutusV3;\naccept: {[tx] 1b};\n\
         validator: PlutusV3.validator[accept];\n\
         PlutusV3.export[`validator; validator];\n";
            test_block =
        "/test[always_accepts;expect[accept]]\n\
        /prop[any_redeemer;redeemer:int(0,100);expect[accept]]\n";
      accept_extra = [];
    };
  ]

(** Run [<exe> <argv>...] in [cwd] (default: inherited), returning the
    exit code plus merged stdout/stderr. *)
let run_cli ?(cwd = Sys.getcwd ()) exe argv =
  let inner = Filename.quote_command exe argv in
  let cmd =
    if cwd = Sys.getcwd () then inner ^ " 2>&1"
    else
      Filename.quote_command "sh"
        [ "-c"; "cd " ^ Filename.quote cwd ^ " && " ^ inner ]
      ^ " 2>&1"
  in
  let ic, oc, ec = Unix.open_process_full cmd (Unix.environment ()) in
  let out = Buffer.create 256 in
  (try
     while true do
       Buffer.add_string out (input_line ic);
       Buffer.add_char out '\n'
     done
   with End_of_file -> ());
  let status = Unix.close_process_full (ic, oc, ec) in
  let code = match status with Unix.WEXITED c -> c | _ -> 256 in
  (code, Buffer.contents out)

let contains haystack needle =
  match String.index_opt haystack needle.[0] with
  | None -> false
  | Some _ -> (
      try
        ignore (Str.search_forward (Str.regexp_string needle) haystack 0);
        true
      with Not_found -> false)

let write_file path contents =
  let oc = open_out path in
  output_string oc contents;
  close_out oc

let read_file path =
  let ic = open_in_bin path in
  let s = really_input_string ic (in_channel_length ic) in
  close_in ic;
  s

let fixture_counter = ref 0

(** Run [body dir file] with a fresh fixture tree holding only the
    language's accepting source as [file]; the tree is removed after.
    Each tree is unique so parallel OUnit runners cannot race on it. *)
let with_fixture (l : lang) (body : string -> string -> unit) =
  incr fixture_counter;
  let root =
    Filename.concat (Sys.getcwd ())
      (Printf.sprintf "uniform-cli-test-%s-%d-%d.d" l.id (Unix.getpid ())
         !fixture_counter)
  in
  let rec remove_tree path =
    (try
       Array.iter
         (fun e ->
           let p = Filename.concat path e in
           match
             (try Some (Unix.lstat p) with
             | Unix.Unix_error _ | Sys_error _ -> None)
           with
           | Some { Unix.st_kind = Unix.S_DIR; _ } -> remove_tree p
           | Some _ -> (try Sys.remove p with Sys_error _ -> ())
           | None -> ())
         (Sys.readdir path)
     with Sys_error _ -> ());
    try Unix.rmdir path with Unix.Unix_error _ -> ()
  in
  Fun.protect ~finally:(fun () -> remove_tree root) (fun () ->
      if Sys.file_exists root then remove_tree root;
      Unix.mkdir root 0o755;
      let file = Filename.concat root l.file_name in
      write_file file l.source;
      body root file)

let assert_run l ~expected_code argv ~must_contain =
  let code, out = run_cli l.exe argv in
  assert_equal ~msg:(Printf.sprintf "%s %s" l.id (String.concat " " argv))
    ~printer:string_of_int expected_code code;
  List.iter
    (fun needle ->
      assert_bool
        (Printf.sprintf "%s output must contain %S, got:\n%s" l.id needle out)
        (contains out needle))
    must_contain;
  out

let version_tests (l : lang) =
  [
    ( "version subcommand",
      fun _ ->
        let out =
          assert_run l ~expected_code:0 [ "version" ]
            ~must_contain:[ l.id; "language_id=" ^ l.id ]
        in
        let code, out_flag = run_cli l.exe [ "--version" ] in
        assert_equal ~msg:(l.id ^ " --version exit") 0 code;
        assert_equal
          ~msg:(l.id ^ " version and --version banners agree")
          (String.trim out) (String.trim out_flag) );
  ]

let check_tests (l : lang) =
  [
    ( "check valid, --unchecked before FILE",
      fun _ ->
        with_fixture l (fun _root file ->
            ignore
              (assert_run l ~expected_code:0
                 [ "check"; "--unchecked"; "ledger-context"; file ]
                 ~must_contain:[])) );
    ( "check valid, --unchecked after FILE",
      fun _ ->
        with_fixture l (fun _root file ->
            ignore
              (assert_run l ~expected_code:0
                 [ "check"; file; "--unchecked"; "ledger-context" ]
                 ~must_contain:[])) );
    ( "check writes no artifact",
      fun _ ->
        with_fixture l (fun root _file ->
            let code, _out = run_cli ~cwd:root l.exe [ "check"; l.file_name ] in
            assert_equal ~msg:(l.id ^ " check exit") 0 code;
            assert_equal
              ~msg:(l.id ^ " check left files behind")
              [| l.file_name |] (Sys.readdir root)) );
    ( "check invalid source is located and fails",
      fun _ ->
        with_fixture l (fun root _file ->
            let bad = Filename.concat root "bad.txt" in
            write_file bad "garbage not valid\n";
            let code, out = run_cli l.exe [ "check"; bad ] in
            assert_bool (l.id ^ " check invalid must exit non-zero") (code <> 0);
            assert_bool
              (Printf.sprintf "%s diagnostic must be located, got:\n%s" l.id out)
              (contains out "bad.txt:1:")) );
  ]

let compile_tests (l : lang) =
  let assert_outputs out_path =
    assert_bool (l.id ^ " .uplc missing") (Sys.file_exists out_path);
    assert_bool (l.id ^ " .uplc empty") (String.length (read_file out_path) > 0);
    let map_path = out_path ^ ".map" in
    assert_bool (l.id ^ " .uplc.map missing") (Sys.file_exists map_path);
    let map = read_file map_path in
    assert_bool (l.id ^ " .uplc.map not a v3 source map")
      (contains map "\"version\": 3" && contains map "\"sources\"")
  in
  [
    ( "compile flags before FILE",
      fun _ ->
        with_fixture l (fun root file ->
            let out_path = Filename.concat root "out.uplc" in
            ignore
              (assert_run l ~expected_code:0
                 [
                   "compile"; "-O3"; "--unchecked"; "ledger-context";
                   "--source-map"; "-o"; out_path; file;
                 ]
                 ~must_contain:[]);
            assert_outputs out_path) );
    ( "compile flags after FILE",
      fun _ ->
        with_fixture l (fun root file ->
            let out_path = Filename.concat root "out.uplc" in
            ignore
              (assert_run l ~expected_code:0
                 [
                   "compile"; file; "-O3"; "--unchecked"; "ledger-context";
                   "-o"; out_path; "--source-map";
                 ]
                 ~must_contain:[]);
            assert_outputs out_path) );
  ]

let run_tests (l : lang) =
  let accept_before =
    [ "run"; "-O3" ] @ l.accept_extra
    @ [ "--datum"; datum_hex; "--redeemer"; redeemer_hex ]
  in
  let accept_after_tail =
    l.accept_extra @ [ "--datum"; datum_hex; "--redeemer"; redeemer_hex ]
  in
  [
    ( "run accepting, flags before FILE",
      fun _ ->
        with_fixture l (fun _root file ->
            ignore
              (assert_run l ~expected_code:0 (accept_before @ [ file ])
                 ~must_contain:[ "Success" ])) );
    ( "run accepting, flags after FILE",
      fun _ ->
        with_fixture l (fun _root file ->
            ignore
              (assert_run l ~expected_code:0
                 ([ "run"; file ] @ accept_after_tail)
                 ~must_contain:[ "Success" ])) );
    ( "eval alias accepting, flags before FILE",
      fun _ ->
        with_fixture l (fun _root file ->
            let argv =
              [ "eval"; "-O3" ] @ l.accept_extra
              @ [ "--datum"; datum_hex; "--redeemer"; redeemer_hex; file ]
            in
            ignore
              (assert_run l ~expected_code:0 argv ~must_contain:[ "Success" ])) );
    ( "eval alias accepting, flags after FILE",
      fun _ ->
        with_fixture l (fun _root file ->
            ignore
              (assert_run l ~expected_code:0
                 ([ "eval"; file ] @ accept_after_tail)
                 ~must_contain:[ "Success" ])) );
    ( "run rejecting input, flags before FILE",
      fun _ ->
        with_fixture l (fun _root file ->
            let code, out =
              run_cli l.exe [ "run"; "--context"; bad_context_hex; file ]
            in
            assert_bool (l.id ^ " rejecting run must exit non-zero") (code <> 0);
            assert_bool
              (Printf.sprintf "%s rejecting run must report Failure, got:\n%s"
                 l.id out)
              (contains out "Failure")) );
    ( "eval rejecting input, flags after FILE",
      fun _ ->
        with_fixture l (fun _root file ->
            let code, out =
              run_cli l.exe [ "eval"; file; "--context"; bad_context_hex ]
            in
            assert_bool (l.id ^ " rejecting eval must exit non-zero") (code <> 0);
            assert_bool
              (Printf.sprintf "%s rejecting eval must report Failure, got:\n%s"
                 l.id out)
              (contains out "Failure")) );
  ]

let cost_line_needles = [ "flat_bytes="; "ast_size="; "cpu="; "mem=" ]

let cost_tests (l : lang) =
  [
    ( "cost flags before FILE",
      fun _ ->
        with_fixture l (fun _root file ->
            ignore
              (assert_run l ~expected_code:0
                 [ "cost"; "-O3"; "--datum"; datum_hex; file ]
                 ~must_contain:cost_line_needles)) );
    ( "cost flags after FILE",
      fun _ ->
        with_fixture l (fun _root file ->
            ignore
              (assert_run l ~expected_code:0
                 [ "cost"; file; "-O3"; "--datum"; datum_hex ]
                 ~must_contain:cost_line_needles)) );
  ]

let test_tests (l : lang) =
  let with_tests_file body =
    with_fixture l (fun root file ->
        let plain_out = Filename.concat root "plain.uplc" in
        ignore
          (assert_run l ~expected_code:0
             [ "compile"; "-O3"; "-o"; plain_out; file ] ~must_contain:[]);
        write_file file (l.source ^ l.test_block);
        body root file plain_out)
  in
  [
    ( "test flags before FILE",
      fun _ ->
        with_tests_file (fun _root file _ ->
            ignore
              (assert_run l ~expected_code:0
                 [ "test"; "--cases"; "10"; "--seed"; "7"; file ]
                 ~must_contain:[ "ok - always"; "PASS" ])) );
    ( "test flags after FILE",
      fun _ ->
        with_tests_file (fun _root file _ ->
            ignore
              (assert_run l ~expected_code:0
                 [ "test"; file; "--cases"; "10"; "--seed"; "7" ]
                 ~must_contain:[ "ok - always"; "PASS" ])) );
    ( "compile byte-identical with inline tests",
      fun _ ->
        with_tests_file (fun root file plain_out ->
            let test_out = Filename.concat root "withtests.uplc" in
            ignore
              (assert_run l ~expected_code:0
                 [ "compile"; "-O3"; "-o"; test_out; file ] ~must_contain:[]);
            assert_equal ~msg:(l.id ^ " compile output differs with tests")
              (read_file plain_out) (read_file test_out)) );
  ]

let tests =
  List.concat_map
    (fun l ->
      let group name ts =
        (name ^ " [" ^ l.id ^ "]") >:::
        List.map (fun (n, f) -> n >:: f) ts
      in
      [
        group "version" (version_tests l);
        group "check" (check_tests l);
        group "compile" (compile_tests l);
        group "run/eval" (run_tests l);
        group "cost" (cost_tests l);
        group "test" (test_tests l);
      ])
    langs

let () = run_test_tt_main ("uniform-cli" >::: tests)
