(** Uniform-CLI parity across all five language binaries ([cabol],
    [pascard], [adabasic], [cardalog], [karda]): [version]/[--version],
    [check], [compile] (with a source map), [run]/[eval], [cost],
    [test], [blaster], and [midnight] (direct, check, and compile
    forms, artifact formats, and stub-runner proving over a fake-ZKIR
    bundle) must accept their flags BOTH before and
    after the positional FILE, with identical exit codes and outcome
    text.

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
  midnight_source : string;
  blaster_source : string;
    (** Source carrying an authentic-lineage Blaster theorem for the
        [<lang> blaster [FLAGS] FILE -o OUT_DIR] tests. *)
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
      blaster_source =
        "       IDENTIFICATION DIVISION.\n\
         \       CONTRACT-ID. VESTING-ACCEPT.\n\
         \       SCRIPT-PURPOSE. SPENDING.\n\
         \       ENVIRONMENT DIVISION.\n\
         \       CONFIGURATION SECTION.\n\
         \       COMPILER-TARGET. CARDANO-UPLC-V3.\n\
         \       DATA DIVISION.\n\
         \       LINKAGE SECTION.\n\
         \       01 SCRIPT-CONTEXT.\n\
         \       05 VESTING-TRANSACTION.\n\
         \          10 FILLER PIC X(1).\n\
         \       05 VESTING-REDEEMER.\n\
         \          10 FILLER           PIC X(1).\n\
         \       05 SCRIPT-INFO.\n\
         \       10 VESTING-DATUM.\n\
         \          15 BENEFICIARY      PIC X(28).\n\
         \          15 DEADLINE         PIC S9(18) COMP-5.\n\
         \       VERIFICATION DIVISION.\n\
         \       BLASTER SECTION.\n\
         \       THEOREM VESTING-CLAIM-ACCEPTS.\n\
         \          FOR SPENDING.\n\
         \          ASSUME VALID LEDGER CONTEXT.\n\
         \          IF TRANSACTION SIGNED BY BENEFICIARY\n\
         \              AND VALIDITY-RANGE START IS AFTER DEADLINE\n\
         \             THEN SCRIPT ACCEPTS.\n\
         \       END-THEOREM.\n\
         \       PROCEDURE DIVISION.\n\
         \       MAIN.\n\
         \           VALIDATE SIGNATURE OF BENEFICIARY.\n\
         \           VALIDATE TIME-RANGE IS AFTER DEADLINE.\n\
         \           ACCEPT.\n\
         \       END CONTRACT VESTING-ACCEPT.\n";
            test_block =
        "       TEST DIVISION.\n\
        \       UNIT-TEST \"always accepts\".\n\
        \           EXPECT ACCEPT.\n\
        \       PROPERTY \"any redeemer accepts\" FORALL redeemer : int(0, 100).\n\
        \           EXPECT ACCEPT.\n\
        \       END TEST DIVISION.\n";
      midnight_source =
        "       IDENTIFICATION DIVISION.\n\
         \       CONTRACT-ID. BOOLEAN-LEDGER-TRANSITION.\n\
         \       ENVIRONMENT DIVISION.\n\
         \       CONFIGURATION SECTION.\n\
         \       COMPILER-TARGET. MIDNIGHT-ZKIR-V1.\n\
         \       DATA DIVISION.\n\
         \       LEDGER-STORAGE SECTION.\n\
         \       01  ACCEPTING PIC BOOLEAN VALUE FALSE.\n\
         \       LINKAGE SECTION.\n\
         \       01  RUN-INPUTS.\n\
         \           05 PROPOSED PIC BOOLEAN.\n\
         \       PROCEDURE DIVISION.\n\
         \       ENTRY-POINT TRANSITION USING PROPOSED.\n\
         \           IF ACCEPTING EQUAL PROPOSED\n\
         \               REJECT-TRANSACTION BECAUSE \"STATE IS UNCHANGED\"\n\
         \                   CODE \"BOOL-UNCHANGED\"\n\
         \           END-IF.\n\
         \           MOVE PROPOSED TO ACCEPTING WITH DISCLOSURE.\n\
         \           EXIT-CIRCUIT.\n\
         \       END CONTRACT BOOLEAN-LEDGER-TRANSITION.\n";
      accept_extra = [ "--unchecked"; "ledger-context" ];
    };
    {
      id = "pascard";
      exe = exe_of "UNIFORM_CLI_PASCARD" "../src/pascard/pascard_main.exe";
      file_name = "accept.pascard";
      source = "program AlwaysAccept; plutus v3; begin accept end.\n";
      blaster_source =
        "theorem VestingClaim for spending\n\
         \  assume valid context\n\
         \  when signed by beneficiary of datum\n\
         \   and validity start after deadline of datum\n\
         \  accepts;\n\
         program VestingAccept;\n\
         plutus v3;\n\
         type\n\
         \  TVestingDatum = record [constr 0]\n\
         \    Beneficiary : TPubKeyHash;\n\
         \    Deadline : TPosixTime;\n\
         \  end;\n\
         params Ctx: TScriptContext;\n\
         var\n\
         \  Spend : TSpendingScript;\n\
         \  Datum : TVestingDatum;\n\
         begin\n\
         \  Spend := Ctx.ScriptInfo as TSpendingScript;\n\
         \  Datum := Spend.Datum as TVestingDatum;\n\
         \  require(SignedBy(Ctx.TxInfo, Datum.Beneficiary));\n\
         \  require(StartsAfter(Ctx.TxInfo.Validity, Datum.Deadline));\n\
         \  accept;\n\
         end.\n";
            test_block =
        "test 'always accepts' begin expect accept; end;\n\
        property 'any redeemer accepts' (redeemer: int(0, 100)) begin expect accept; end;\n";
      midnight_source =
        "program BooleanLedgerTransition;\n\
         \  target MidnightZkirV1;\n\
         \  circuit transition;\n\
         \  ledger accepting: Boolean := False;\n\
         \  params proposed: Boolean;\n\
         \  begin\n\
         \  require(accepting <> proposed);\n\
         \  MidnightV1.write(accepting, proposed);\n\
         \  return unit\n\
         \  end.\n";
      accept_extra = [];
    };
    {
      id = "adabasic";
      exe = exe_of "UNIFORM_CLI_ADABASIC" "../src/adabasic/adabasic_main.exe";
      file_name = "accept.abas";
      source =
        "CONTRACT AlwaysAccept\nTARGET Cardano.PlutusV3\n\nVALIDATOR Main\n  \
         ACCEPT\nEND VALIDATOR\nEND CONTRACT\n";
      blaster_source =
        "THEOREM VestingClaim\n\
         FOR SPENDING\n\
         ASSUME VALID CONTEXT\n\
         WHEN SIGNED BY beneficiary OF datum\n\
          AND VALIDITY START AFTER deadline OF datum\n\
         ACCEPTS\n\
         END THEOREM\n\
         CONTRACT VestingAccept\n\
         TARGET Cardano.PlutusV3\n\
         TYPE VestingDatum CONSTR 0\n\
           Beneficiary AS PaymentKeyHash\n\
           Deadline AS PosixTime\n\
         END TYPE\n\
         VALIDATOR Main SPENDING CONTEXT Ctx\n\
           DIM Datum AS VestingDatum = Ctx.Datum\n\
           REQUIRE Datum.Beneficiary IN Ctx.Signers\n\
           REQUIRE VALIDITY_STARTS_AFTER(Ctx.Validity, Datum.Deadline)\n\
           ACCEPT\n\
         END VALIDATOR\n\
         END CONTRACT\n";
            test_block =
        "\nTEST \"always accepts\"\n\
        EXPECT ACCEPT\n\
        END TEST\n\
        PROPERTY \"any redeemer accepts\" FORALL redeemer : int(0, 100)\n\
        EXPECT ACCEPT\n\
        END PROPERTY\n";
      midnight_source =
        "CONTRACT BooleanLedgerTransition\n\
         TARGET MidnightZkirV1\n\
         LEDGER Accepting AS BOOLEAN INITIAL FALSE\n\
         VALIDATOR Transition\n\
         \    ARGUMENT Proposed AS BOOLEAN\n\
         \    IF Accepting = Proposed THEN\n\
         \        REJECT \"STATE IS UNCHANGED\"\n\
         \    ELSE\n\
         \        WRITE Accepting := Proposed\n\
         \        RETURN UNIT\n\
         \    END IF\n\
         END VALIDATOR\n\
         END CONTRACT\n";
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
      blaster_source =
        "theorem(VestingClaim, spending) :-\n\
        \    assume_valid_context,\n\
        \    signed_by(datum(beneficiary)),\n\
        \    validity_start_after(datum(deadline)),\n\
        \    accepts.\n\
        :- module(vesting_accept, [spend/1]).\n\
        :- use_module(cardano_plutus_v3).\n\
        :- data vesting/2 = [vesting(pkh, posix_time) -> constr(0)].\n\
        spend(script_context(Tx, _Redeemer, spending_script(_, just(RawDatum)))) :-\n\
        \    decode_data(RawDatum, vesting(Beneficiary, Deadline)),\n\
        \    tx_signed_by(Tx, Beneficiary),\n\
        \    validity_starts_after(Tx, Deadline).\n";
            test_block =
        "test(always_accepts) :- expect(accept).\n\
        property(any_redeemer, [redeemer:int(0, 100)]) :- expect(accept).\n";
      midnight_source =
        ":- module(boolean_ledger_transition, [transition/2]).\n\
         :- use_module(midnight_zkir_v1).\n\
         :- target(midnight_zkir_v1).\n\
         :- predicate(transition/2).\n\
         :- argument(transition/2, 1, boolean, in).\n\
         :- argument(transition/2, 2, boolean, in).\n\
         :- determinism(transition/2, semidet).\n\
         :- new_ledger(accepting, boolean, false).\n\
         :- ledger_argument(transition/2, 1, accepting).\n\
         :- public_input(transition/2, 2, proposed, boolean).\n\
         :- write_after_success(transition/2, accepting, argument(2), once).\n\
         :- entry(transition/2, unit).\n\
         transition(false, true).\n\
         transition(true, false).\n";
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
      blaster_source =
        "/theorem[VestingClaim; spending; assume_valid_context; signed_by datum.beneficiary; validity_start_after datum.deadline; implies_accepts]\n\
         imports:`PlutusV3;\n\
         Vesting: PlutusV3.constr[0; `beneficiary`deadline ! (`pkh;`int)];\n\
         hasSig: {[tx;who] (tx.sigs ? who) < #tx.sigs};\n\
         claim: {[tx;d;r;own] hasSig[tx;d.beneficiary] & tx.valid.from > d.deadline};\n\
         validator: PlutusV3.spending[Vesting; `data; claim];\n\
         PlutusV3.export[`validator; validator];\n";
            test_block =
        "/test[always_accepts;expect[accept]]\n\
        /prop[any_redeemer;redeemer:int(0,100);expect[accept]]\n";
      midnight_source =
        "imports:`MidnightV1;\n\
         transitionLogic:{[current;proposed]\n\
         \  require[\"STATE IS UNCHANGED\";current<>proposed];\n\
         \  MidnightV1.write[`accepting;proposed]\n\
         \ };\n\
         transition:MidnightV1.booleanTransition[\n\
         \  `accepting;0b;transitionLogic\n\
         \ ];\n\
         MidnightV1.export[`transition;transition];\n";
      accept_extra = [];
    };
  ]

(** Run [<exe> <argv>...] in [cwd] (default: inherited), returning the
    exit code plus merged stdout/stderr. *)
let run_cli ?env ?(cwd = Sys.getcwd ()) exe argv =
  let inner = Filename.quote_command exe argv in
  let cmd =
    if cwd = Sys.getcwd () then inner ^ " 2>&1"
    else
      Filename.quote_command "sh"
        [ "-c"; "cd " ^ Filename.quote cwd ^ " && " ^ inner ]
      ^ " 2>&1"
  in
  let env =
    match env with
    | None -> Unix.environment ()
    | Some pairs ->
        let overrides =
          List.map (fun (k, v) -> k ^ "=" ^ v) pairs
        in
        let kept =
          List.filter
            (fun entry ->
              let key =
                match String.index_opt entry '=' with
                | Some i -> String.sub entry 0 i
                | None -> entry
              in
              not (List.mem_assoc key pairs))
            (Array.to_list (Unix.environment ()))
        in
        Array.of_list (kept @ overrides)
  in
  let ic, oc, ec = Unix.open_process_full cmd env in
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
let with_fixture ?source (l : lang) (body : string -> string -> unit) =
  let source = Option.value source ~default:l.source in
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
      write_file file source;
      body root file)

let assert_run ?env l ~expected_code argv ~must_contain =
  let code, out = run_cli ?env l.exe argv in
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
            ~must_contain:[ l.id; "language_id=" ^ l.id; "0.9.1" ]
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

let blaster_project_files =
  [
    "lakefile.lean";
    "lean-toolchain";
    "CabolBlaster.lean";
    "manifest.json";
    "CabolBlaster/Theorems.lean";
  ]

let blaster_tests (l : lang) =
  let with_blaster_file body =
    with_fixture l (fun root file ->
        write_file file l.blaster_source;
        body root file)
  in
  let assert_project dir =
    List.iter
      (fun rel ->
        let path = Filename.concat dir rel in
        assert_bool
          (Printf.sprintf "%s blaster project missing %s" l.id rel)
          (Sys.file_exists path);
        assert_bool
          (Printf.sprintf "%s blaster project empty %s" l.id rel)
          ((Unix.stat path).Unix.st_size > 0))
      blaster_project_files
  in
  [
    ( "blaster flags before FILE",
      fun _ ->
        with_blaster_file (fun root file ->
            let dir = Filename.concat root "proj-before" in
            ignore
              (assert_run l ~expected_code:0
                 [
                   "blaster";
                   "-o";
                   dir;
                   "--blaster-solver-timeout";
                   "10";
                   file;
                 ]
                 ~must_contain:[ "Wrote Blaster project" ]);
            assert_project dir) );
    ( "blaster flags after FILE",
      fun _ ->
        with_blaster_file (fun root file ->
            let dir = Filename.concat root "proj-after" in
            ignore
              (assert_run l ~expected_code:0
                 [ "blaster"; file; "-o"; dir; "--blaster-prep-fuel"; "10000" ]
                 ~must_contain:[ "Wrote Blaster project" ]);
            assert_project dir) );
    ( "blaster without theorem fails",
      fun _ ->
        with_fixture l (fun root file ->
            let dir = Filename.concat root "proj-none" in
            let code, out =
              run_cli l.exe [ "blaster"; file; "-o"; dir ]
            in
            assert_bool (l.id ^ " blaster without theorem must fail")
              (code <> 0);
            assert_bool
              (Printf.sprintf "%s blaster must name the missing theorem, got:\n%s"
                 l.id out)
              (contains out "no theorem declared")) );
  ]

(* ---- Midnight uniform route (direct / check / compile, formats) ---- *)

let with_midnight_fixture l body =
  with_fixture ~source:l.midnight_source l body

let midnight_tests (l : lang) =
  [
    ( "direct --json before FILE",
      fun _ ->
        with_midnight_fixture l (fun _root file ->
            ignore
              (assert_run l ~expected_code:0
                 [ "midnight"; "--json"; file ]
                 ~must_contain:
                   [ "\"sourceChecked\":true";
                     "\"target\":\"MIDNIGHT-ZKIR-V1\"" ])) );
    ( "direct --json after FILE",
      fun _ ->
        with_midnight_fixture l (fun _root file ->
            ignore
              (assert_run l ~expected_code:0
                 [ "midnight"; file; "--json" ]
                 ~must_contain:[ "\"sourceChecked\":true" ])) );
    ( "midnight check FILE",
      fun _ ->
        with_midnight_fixture l (fun _root file ->
            ignore
              (assert_run l ~expected_code:0
                 [ "midnight"; "check"; file ]
                 ~must_contain:[ "Check passed (source)." ])) );
    ( "direct --format abi before FILE",
      fun _ ->
        with_midnight_fixture l (fun _root file ->
            ignore
              (assert_run l ~expected_code:0
                 [ "midnight"; "--format"; "abi"; file ]
                 ~must_contain:[ "\"frontendProvenance\"" ])) );
    ( "direct --format compact after FILE",
      fun _ ->
        with_midnight_fixture l (fun _root file ->
            ignore
              (assert_run l ~expected_code:0
                 [ "midnight"; file; "--format"; "compact" ]
                 ~must_contain:[ "pragma language_version" ])) );
    ( "direct --format zkir",
      fun _ ->
        with_midnight_fixture l (fun _root file ->
            ignore
              (assert_run l ~expected_code:0
                 [ "midnight"; "--format"; "zkir"; file ]
                 ~must_contain:[ "\"contract\"" ])) );
    ( "direct --abi --out DIR before FILE writes ABI",
      fun _ ->
        with_midnight_fixture l (fun root file ->
            let dir = Filename.concat root "abi-out" in
            ignore
              (assert_run l ~expected_code:0
                 [ "midnight"; "--abi"; "--out"; dir; file ]
                 ~must_contain:[]);
            let abi = Filename.concat dir "contract.midnight-abi.json" in
            assert_bool (l.id ^ " ABI artifact missing")
              (Sys.file_exists abi);
            assert_bool (l.id ^ " ABI artifact empty")
              ((Unix.stat abi).Unix.st_size > 0);
            assert_bool (l.id ^ " ABI artifact malformed")
              (contains (read_file abi) "frontendProvenance")) );
    ( "direct --format bogus fails",
      fun _ ->
        with_midnight_fixture l (fun _root file ->
            let code, out =
              run_cli l.exe [ "midnight"; "--format"; "bogus"; file ]
            in
            assert_bool (l.id ^ " bogus --format must fail") (code <> 0);
            assert_bool
              (Printf.sprintf "%s bogus --format must be named, got:\n%s"
                 l.id out)
              (contains out "--format")) );
    ( "direct missing FILE fails",
      fun _ ->
        with_midnight_fixture l (fun root _file ->
            let code, _out =
              run_cli l.exe
                [ "midnight"; Filename.concat root "missing.lang" ]
            in
            assert_bool (l.id ^ " missing FILE must fail") (code <> 0)) );
    ( "direct wrong --target fails",
      fun _ ->
        with_midnight_fixture l (fun _root file ->
            let code, out =
              run_cli l.exe
                [ "midnight"; "--target"; "CARDANO-UPLC-V3"; file ]
            in
            assert_bool (l.id ^ " wrong target must fail") (code <> 0);
            assert_bool
              (Printf.sprintf "%s wrong target must be named, got:\n%s"
                 l.id out)
              (contains out "Unsupported target")) );
    ( "direct bare --prove fails naming scenarios",
      fun _ ->
        with_midnight_fixture l (fun _root file ->
            let code, out = run_cli l.exe [ "midnight"; file; "--prove" ] in
            assert_bool (l.id ^ " bare --prove must fail") (code <> 0);
            assert_bool
              (Printf.sprintf "%s bare --prove must name scenarios, got:\n%s"
                 l.id out)
              (contains out "scenarios")) );
    ( "direct invalid source fails",
      fun _ ->
        with_midnight_fixture l (fun _root file ->
            write_file file "garbage not valid\n";
            let code, _out = run_cli l.exe [ "midnight"; file ] in
            assert_bool (l.id ^ " invalid source must fail") (code <> 0)) );
    ( "midnight compile without profile fails ENVIRONMENT",
      fun _ ->
        with_midnight_fixture l (fun root file ->
            let code, out =
              run_cli l.exe
                [
                  "midnight"; "compile"; file; "-o";
                  Filename.concat root "bundle";
                ]
            in
            assert_bool (l.id ^ " compile without profile must fail")
              (code <> 0);
            assert_bool
              (Printf.sprintf
                 "%s compile without profile must fail ENVIRONMENT, got:\n%s"
                 l.id out)
              (contains out "ENVIRONMENT")) );
  ]

(* ---- Midnight bundle + prove through a fake ZKIR tool and a stub
   runtime runner (same fake-tool pattern as the lifecycle tests; the
   real midnight-zkir/proof-adapter binaries are not in this env). ---- *)

let json_set key value = function
  | `Assoc rows -> `Assoc ((key, value) :: List.remove_assoc key rows)
  | _ -> assert false

let profile_fixture_path () =
  let candidates =
    [
      "../midnight_product/fixtures/protocol-v1.json";
      "test/midnight_product/fixtures/protocol-v1.json";
      "../../test/midnight_product/fixtures/protocol-v1.json";
    ]
  in
  match List.find_opt Sys.file_exists candidates with
  | Some path -> path
  | None ->
      assert_failure
        "protocol-v1.json fixture not found from uniform-cli cwd"

let fake_toolchain_profile root =
  let tool = Filename.concat root "fake-zkir" in
  let script =
    "#!/bin/sh\n\
     if [ \"$1\" = --version ]; then printf 'midnight-zkir 2.1.0\\n'; exit 0; fi\n\
     printf 'midnight:prover-key[v7](ir-source[v2]):fake-test-payload' > \"$3\"\n\
     printf 'midnight:verifier-key[v6]:fake-test-payload' > \"$4\"\n"
  in
  write_file tool script;
  Unix.chmod tool 0o700;
  let doc = Yojson.Safe.from_string (read_file (profile_fixture_path ())) in
  let profile =
    match doc with
    | `Assoc rows -> (
        match List.assoc_opt "profile" rows with
        | Some profile -> profile
        | None -> assert false)
    | _ -> assert false
  in
  let zkir =
    match profile with
    | `Assoc rows -> (
        match List.assoc_opt "zkir" rows with
        | Some zkir -> zkir
        | None -> assert false)
    | _ -> assert false
  in
  let sha = Digestif.SHA256.(to_hex (digest_string script)) in
  let zkir =
    json_set "path" (`String tool)
      (json_set "sha256" (`String sha) zkir)
  in
  let profile = json_set "zkir" zkir profile in
  let path = Filename.concat root "profile.json" in
  write_file path (Yojson.Safe.to_string profile);
  path

let stub_runner root =
  let path = Filename.concat root "stub-runner" in
  let script =
    "#!/usr/bin/env python3\n\
     import json,sys\n\
     req=json.load(sys.stdin)\n\
     assert req['operation']=='prove', req['operation']\n\
     print(json.dumps({'format':'cabol-midnight-product-result',\
     'version':1,'ok':True,'operation':'prove',\
     'result':{'proofVerified':'stub-verified'}}))\n"
  in
  write_file path script;
  Unix.chmod path 0o700;
  path

let midnight_bundle_tests (l : lang) =
  let compile_bundle root file profile =
    let bundle = Filename.concat root "bundle" in
    ignore
      (assert_run l ~expected_code:0
         [
           "midnight"; "compile"; "--profile"; profile; "-o"; bundle; file;
         ]
         ~must_contain:[ "Compiled bundle" ]);
    assert_bool (l.id ^ " bundle manifest missing")
      (Sys.file_exists (Filename.concat bundle "manifest.json"));
    bundle
  in
  [
    ( "compile with fake ZKIR tool, then bundle check and --abi",
      fun _ ->
        with_midnight_fixture l (fun root file ->
            let profile = fake_toolchain_profile root in
            let bundle = compile_bundle root file profile in
            ignore
              (assert_run l ~expected_code:0
                 [ "midnight"; bundle ]
                 ~must_contain:[ "Check passed (bundle)." ]);
            ignore
              (assert_run l ~expected_code:0
                 [ "midnight"; bundle; "--abi" ]
                 ~must_contain:[ "\"frontendProvenance\"" ])) );
    ( "--prove bundle through stub runner",
      fun _ ->
        with_midnight_fixture l (fun root file ->
            let profile = fake_toolchain_profile root in
            let bundle = compile_bundle root file profile in
            let runner = stub_runner root in
            let scenarios = Filename.concat root "scenarios.json" in
            write_file scenarios "{}";
            ignore
              (assert_run
                 ~env:[ ("CABOL_MIDNIGHT_RUNTIME_RUNNER", runner) ]
                 l ~expected_code:0
                 [
                   "midnight"; bundle; "--prove"; scenarios;
                   "--profile"; profile;
                 ]
                 ~must_contain:[ "stub-verified" ])) );
    ( "--prove source compiles then proves (stub runner)",
      fun _ ->
        with_midnight_fixture l (fun root file ->
            let profile = fake_toolchain_profile root in
            let runner = stub_runner root in
            let scenarios = Filename.concat root "scenarios.json" in
            write_file scenarios "{}";
            let bundle = Filename.concat root "bundle-src" in
            ignore
              (assert_run
                 ~env:[ ("CABOL_MIDNIGHT_RUNTIME_RUNNER", runner) ]
                 l ~expected_code:0
                 [
                   "midnight"; file; "--prove"; scenarios;
                   "--profile"; profile; "--out"; bundle;
                 ]
                 ~must_contain:[ "stub-verified" ]);
            assert_bool (l.id ^ " proved bundle manifest missing")
              (Sys.file_exists (Filename.concat bundle "manifest.json"))) );
    ( "--prove without runner fails ENVIRONMENT",
      fun _ ->
        with_midnight_fixture l (fun root file ->
            let profile = fake_toolchain_profile root in
            let bundle = compile_bundle root file profile in
            let scenarios = Filename.concat root "scenarios.json" in
            write_file scenarios "{}";
            (* Empty runner override: no runner leaks in from the
               outer environment, and the process env is untouched. *)
            let code, out =
              run_cli
                ~env:[ ("CABOL_MIDNIGHT_RUNTIME_RUNNER", "") ]
                l.exe
                [
                  "midnight"; bundle; "--prove"; scenarios;
                  "--profile"; profile;
                ]
            in
            assert_bool (l.id ^ " prove without runner must fail")
              (code <> 0);
            assert_bool
              (Printf.sprintf
                 "%s prove without runner must fail ENVIRONMENT, got:\n%s"
                 l.id out)
              (contains out "ENVIRONMENT")) );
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
        group "blaster" (blaster_tests l);
        group "midnight" (midnight_tests l);
        group "midnight-bundle" (midnight_bundle_tests l);
      ])
    langs

let () = run_test_tt_main ("uniform-cli" >::: tests)
