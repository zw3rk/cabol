(* OX-B07/OX-F03 installed-package boundary.

   Compile clients against [_build/install/default] only. Bytecode and native
   clients prove that the supported facade links and runs. Each negative client
   must reach the OCaml compiler and fail for its exact retired/private module
   or unsupported label; a missing compiler or package is a test failure. *)

open OUnit2

let project_root =
  let rec loop directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then directory
    else
      let parent = Filename.dirname directory in
      if parent = directory then failwith "could not find project root"
      else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

let install_root = Filename.concat project_root "_build/install/default/lib"

let installed_facade =
  Filename.concat install_root "cabol/adabasic/cabol_adabasic.cmi"

let installed_api_dir = Filename.concat install_root "cabol/adabasic"

let read path = In_channel.with_open_bin path In_channel.input_all

type command_result = { status : int; stdout : string; stderr : string }

(* DEBT-ADABASIC-INSTALLED-API-COLOR (lane 50, A3; r2 R1): the OCaml
   compiler colourises diagnostics when it decides output is colourful, and
   the exact diagnostic pins below then fail on the embedded ANSI escapes.
   Colour carries no diagnostic content, so the capture normalises it away
   here — never in the compiler under test. Belt and braces: the colour
   mode is also forced off in each child command string (see
   [installed_command]); it is never set with [Unix.putenv], which would
   trip OUnit's environment-unchanged check on the test that sets it. *)
let strip_ansi text =
  let length = String.length text in
  let buffer = Buffer.create length in
  let rec loop index =
    if index >= length then Buffer.contents buffer
    else if
      text.[index] = '\027' && index + 1 < length && text.[index + 1] = '['
    then
      let finish = ref (index + 2) in
      while
        !finish < length
        && not
             (let c = text.[!finish] in
              c >= '@' && c <= '~')
      do
        incr finish
      done;
      loop (if !finish < length then !finish + 1 else !finish)
    else (
      Buffer.add_char buffer text.[index];
      loop (index + 1))
  in
  loop 0

let run_capture command =
  let stdout_path = Filename.temp_file "adabasic_installed_api" ".stdout" in
  let stderr_path = Filename.temp_file "adabasic_installed_api" ".stderr" in
  Fun.protect
    ~finally:(fun () ->
      List.iter
        (fun path -> try Sys.remove path with Sys_error _ -> ())
        [ stdout_path; stderr_path ])
    (fun () ->
      let status =
        Sys.command
          (Printf.sprintf "%s >%s 2>%s" command
             (Filename.quote stdout_path) (Filename.quote stderr_path))
      in
      { status;
        stdout = strip_ansi (read stdout_path);
        stderr = strip_ansi (read stderr_path) })

let findlib_path () =
  let result = run_capture "ocamlfind printconf path" in
  assert_equal ~msg:("ocamlfind is required: " ^ result.stderr) 0 result.status;
  String.split_on_char '\n' result.stdout
  |> List.filter (fun path -> String.trim path <> "")
  |> String.concat ":"

let assert_tool name =
  let result = run_capture ("command -v " ^ Filename.quote name) in
  assert_equal ~msg:(name ^ " is required: " ^ result.stderr) 0 result.status;
  assert_bool (name ^ " path is empty") (String.trim result.stdout <> "")

let with_source prefix contents f =
  let source = Filename.temp_file prefix ".ml" in
  Out_channel.with_open_bin source (fun channel -> output_string channel contents);
  Fun.protect
    ~finally:(fun () ->
      List.iter
        (fun path -> try Sys.remove path with Sys_error _ -> ())
        (source :: List.map (fun suffix -> Filename.chop_extension source ^ suffix)
                     [ ".cmi"; ".cmo"; ".cmx"; ".o" ]))
    (fun () -> f source)

let installed_command compiler arguments =
  (* Test-environment half of the COLOR fix: never let children colourise.
     [strip_ansi] above is the backstop; this keeps the raw bytes clean.
     The mode rides in the child command string only — never [Unix.putenv],
     which mutates the test process environment and trips OUnit's
     environment-unchanged check (r2 R1: adabasic-installed-api:0). *)
  assert_tool "ocamlfind";
  assert_tool compiler;
  assert_bool
    ("dune build @install must produce " ^ installed_facade)
    (Sys.file_exists installed_facade);
  let path = findlib_path () in
  let prefix =
    Printf.sprintf "OCAML_COLOR=never OCAMLPATH=%s ocamlfind"
      (Filename.quote (install_root ^ ":" ^ path))
  in
  let query = run_capture (prefix ^ " query cabol.adabasic") in
  assert_equal ~msg:("installed package is required: " ^ query.stderr) 0
    query.status;
  assert_equal ~msg:"findlib must resolve the candidate installed package"
    (Unix.realpath installed_api_dir)
    (Unix.realpath (String.trim query.stdout));
  run_capture
    (Printf.sprintf "%s %s -package cabol.adabasic %s" prefix
       (Filename.quote compiler) arguments)

let compile ?(compiler = "ocamlopt") source output =
  installed_command compiler
    (Printf.sprintf "-linkpkg -o %s %s"
       (Filename.quote output) (Filename.quote source))

(* Optimization-request round (cost auto-research, 2026-10-14): the CLI level
   reaches the compile routes through additive [NAME_with] values with an
   explicit [?requested_optimization] argument; every earlier value keeps its
   exact type. Digests re-pinned for the changed interfaces: adabasic_canonical_cli.mli, basic_context_residual.mli, residual.mli. *)
let baseline_interfaces =
  [ ("adabasic.mli", "33f5c1f6a6442b39db7a0118dddd7dac");
    (* Residual-closure 2026-10-05 stage R4 wave 1 lane A (ABA-35): the
       compile/eval entries gain the optional deployment-sidecar path
       (?script_params_path — the PARAMETER section's SUB-PARAM-1 values).
       Additive only; digest re-pinned.
       Guard-flags 2026-10-13 lane: compile_source_with and
       compile_source_for_output_with gain the optional check-policy
       argument (?check_policy). Additive only; digest re-pinned.
       FAM-1 2026-11-13 lane l89: narrowing retirement diagnostics
       ([narrowing_retire_message], [narrowing_retire_outcome]) join the
       interface. Additive only; digest re-pinned. *)
    (* Lane l96 (item 2 flip + item 3 option (a)): [check_source] gains the
       enrolled-route [?skip_single_validator_rule] gate. Additive only;
       digest re-pinned. *)
    (* Lane 99 r2 item 3: [check_subcommand_outcome] joins the interface
       (shared check/compile check-echo home). Additive only; digest
       re-pinned. *)
    (* Lane 99 r10 (review r9 N1): [canonical_parse_error_outcome] joins
       the interface (shared check/compile parse-error home). Additive
       only; digest re-pinned. *)
    (* Lane 99 r32 B2 (r31 C2 contract route): [compile_contract_parameterized]
       joins the interface (factory parameter application entry). Additive
       only — no existing entry changed; digest re-pinned. *)
    ("adabasic_canonical_cli.mli", "f7cbca49cab4f534373babf9fb124868");
    ("adabasic_contract_install.mli", "c517148d2dc08b5e48393971a05a6212");
    (* EP-ADABASIC M3: check_with_filename joins the interface
       (USES sibling lookup needs the importing file). Additive only;
       digest re-pinned on purpose. *)
    (* Lane l96 (item 3 option (a)): [check]/[check_with_filename]/
       [check_program]/[check_source] gain the enrolled-route
       [?skip_single_validator_rule] gate, plus [detailed_error] and
       [check_with_filename_detailed] for the multi-hint echo channel.
       Additive only; digest re-pinned. *)
    (* Lane 99 r8 (class (iii)): [check_with_filename_detailed] gains
       the optional [?skip_route_admission] gate (default false), plus
       the evaluation-semantics entries [typecheck_for_eval] and
       [check_source_for_eval] (same checks, no route admission; never
       used by `adabasic check` or `compile`). Call-site compatible —
       every existing caller still links unchanged — but not
       type-identical (an optional argument was inserted, so the value's
       type changed); digest re-pinned. *)
    ("basic_check.mli", "b5a422712db6391088993b723a5c8732");
    ("basic_check_reduction.mli", "244e33b2443f82c58d3dd0ac80c51300");
    (* Residual-closure 2026-10-05 stage R4 wave 1 lane A (ABA-35): the
       sanctioned PARAMETER section — compile_source/compile_source_for_
       output gain the optional deployment-sidecar path and
       Basic_context_residual threads the bound Backend_config.script_params
       (SUB-PARAM-1). Additive only; digest re-pinned.
       Lane 96 r4 item 1 (690dd004a): ledger-context opt-out —
       compile_source/compile_source_with/compile_source_for_output/
       compile_source_for_output_with gain the optional [?check_policy]
       argument. Additive only; digest re-pinned.
       Lane 99 item 3 (LD-A2 check==compile): the check post-pass shares
       the route's own admission — [malformed_core],
       [purpose_gate_message], [nest], [parse_nest], [flat_legs_body]
       join the interface. Additive only; digest re-pinned. *)
    (* Lane 99 r2 item 3 (q2 d1): [nest_paid_legs_admitted] joins the
       interface (shared nest paid-leg admission). Additive only; digest
       re-pinned. *)
    (* Lane 99 r32 B2 (r31 C2 contract route): [parameter_decode] and
       [parameter_decode_plan] join the interface (per-parameter decode
       plan shared with the factory routes). Additive only — no existing
       entry changed; digest re-pinned. *)
    ("basic_context_residual.mli", "4d103e06a13655682a61a4f328834e1d");
    (* Gap-closure 2026-10-03 lanes V-A + R-A merged: V-A's four value-predicate
       constructors and R-A's match_arm positional binds both extend
       Basic_core.expr; digest re-pinned for the merged interface.
       Gap-closure 2026-10-03 lane X-R: the four rewarding-boundary
       constructors (Reward_credential_eq, Reward_pays_to_key,
       Reward_withdrawn_present, Reward_withdrawn_at_least) extend
       Basic_core.expr; digest re-pinned. Additive only.
       Residual-closure 2026-10-05 stage R3 lane MA: the three
       minting-boundary constructors (Mints_own_asset_at_least,
       Mints_own_asset_present, Mints_own_assets_exactly) extend
       Basic_core.expr; digest re-pinned. Additive only.
       Residual-closure 2026-10-05 stage R3 wave 2 lane XA: the eight
       governance-boundary constructors (Cert_at_index, Cert_credential_is,
       Voter_is_committee, Voter_is_drep, Voter_is_stake_pool,
       Voter_credential_is, Proposal_deposit_at_least, Proposal_action_is)
       plus the governance_action_kind type extend Basic_core.expr; digest
       re-pinned. Additive only.
       Residual-closure 2026-10-05 stage R4 lane R4MV: the
       Mints_asset_exactly constructor (the spending-side exact-quantity
       mint read) extends Basic_core.expr; digest re-pinned. Additive
       only. *)
    (* EP-ADABASIC M1: the purpose is optional (R1) and ANY (R2) joins
       the purpose type; validator.purpose is a purpose option.
       Digest re-pinned on purpose. *)
    (* EP-ADABASIC M2: Context_signers and Context_validity_start join
       expr_node (the general lowering decodes both). Additive only;
       digest re-pinned on purpose. *)
    (* EP-ADABASIC M3: Redeemer_constr_tag joins expr_node (bindless
       SELECT CASE dispatch over the synthesized tag). Additive only;
       digest re-pinned on purpose. *)
    (* Lane 89 r2 (FAM-1 parity): the redeemer value views
       (Redeemer_int/Redeemer_time/Redeemer_key) and the script field
       views (Script_ref/Script_ref_id/Script_policy) join expr_node
       (the forward CONTRACT reads of the older routes' bare redeemer,
       REF.ID, and POLICY). Additive only; digest re-pinned on
       purpose. *)
    (* Ruling 23, 2026-10-14: Transaction_outputs.max_outputs is a
       Z.t option. Omitted UP TO is None. Digest re-pinned. *)
    (* Lane 99 r18 (ADDENDUM 12(8)): binding gains the txid-slot origin
       and function_signature the return origin (lowering ignores both).
       Additive only; digest re-pinned on purpose. *)
    ("basic_core.mli", "fd653a7951f410903df7bdff0c699699");
    ("basic_core_explain.mli", "fabe6b615c889a8bbd254f214ef32e48");
    (* Lane 50 round 2 (R2): the FC01 vesting envelope predicate
       exact_envelope joins the interface for the plain-compile
       contract-route hint gate. Additive only; digest re-pinned. *)
    ("basic_fc01_residual.mli", "e12b040f032322d1875f319d1eae494f");
    (* DEF-I-04 regression: configured_parameters and the policy type are
       now exported so the previously-raising empty-parameter arm can be
       called directly. Additive only; digest updated 2026-09-28. *)
    (* Lane 50 round 2 (R2): the FC03 validator-envelope predicate
       exact_validator joins the interface for the plain-compile
       contract-route hint gate. Additive only; digest re-pinned. *)
    ("basic_fc03_residual.mli", "074f4d14ef68dd8ddf4313714e64599e");
    (* Lane 50 round 2 (R2): the FC05 factory envelope predicate
       check_canonical_envelope joins the interface for the
       plain-compile contract-route hint gate. Additive only; digest
       re-pinned. *)
    ("basic_fc05_residual.mli", "4abdfcf09847c2cf41fa79f8a70eaa93");
    ("basic_fc06_residual.mli", "2c280f8b2cf775ada0ab1de4ffac8755");
    ("basic_function_graph.mli", "72198c7b6105c6c0899d4ec35cdc6339");
    ("basic_pluc_measurement.mli", "adf9c553565b928f0b9b39a0954a0b91");
    ("basic_source_map_evidence.mli", "3149e76976b8227576b9cd18807896da");
    ("basic_type_check.mli", "c5e833edc577678d880a586d8c62ec77");
    ("residual.mli", "683afe4e23ed13a1b1d3a1021c8df22f");
    (* EP-ADABASIC M5: logical_line gains the comment field (comment
       attachment for format). Additive only; digest re-pinned on
       purpose. *)
    (* EP-ADABASIC fix-up B-2: syntax.mli gains source_comments; syntax_ast.mli
       gains the trivia record and program.trivia. Additive only; digests
       re-pinned on purpose. *)
    ("syntax.mli", "a4f0253be7ac9f63ddc75d69d4959100");
    (* R-A redeemer payload binds: case_arm gains the 'binds' list plus the
       case_bind record. Additive only; digest updated 2026-10-03. *)
    (* EP-ADABASIC M1: AST purpose gains Any; validator.purpose is a
       purpose option (R1). Digest re-pinned on purpose. *)
    (* EP-ADABASIC M5: declaration and statement gain leading/trailing
       comments; validator gains locked_header (format keeps comments
       and the locked spelling). Additive only; digest re-pinned on
       purpose. *)
    (* Guard-flags 2026-10-13 lane: program gains the checks field
       (PRAGMA SUPPRESS source_directive list). Ruling 23, 2026-10-14:
       Transaction_outputs carries Z.t option. Additive only; digest
       re-pinned for the merged interface. *)
    ("syntax_ast.mli", "0fe6b0139e43a83c69f9a0e09103b39a");
    ("syntax_expression_parser.mli", "c1df50df46e9eb0b918a2f54574b410c");
    ("syntax_for_parser.mli", "2c76211e36db133b8f8542ee59b80005");
    ("syntax_format.mli", "2682e047bb37e9451cc5a82578837027");
    ("syntax_function_parser.mli", "968a5a38c6712e9180d1da8e823d9e7f");
    ("syntax_nongoal.mli", "18761198c0d2fedaa15effbf84aa0a3b");
    ("syntax_parser.mli", "c87bcc28ef095f1c5fff7ba02134aeda");
    ("syntax_type_parser.mli", "f5a8f7d988cb5ba63af6f88e9bd1e2c2");
    (* Approved Midnight Boolean parser/checker additions. These remain
       separate installed interfaces and are exported by the Cabol_adabasic
       wrapper; the historical interface digests above stay unchanged. *)
    ("midnight_check.mli", "1988a2ad8200f85cf1d79c3ad4788e6e");
    ("midnight_syntax.mli", "150398235578b6ab165a5f7a1b22518f");
    (* Rebased Midnight family frontends: the map routes (5064c16e5a) and the
       privacy routes (e5bf098da9) join the installed interfaces. Additive
       only; digests pinned on purpose. *)
    ("midnight_map_check.mli", "238c65fc38e47e984cf517b06d271b0e");
    ("midnight_map_syntax.mli", "ada8d7c6e2cfcb74338332c9ce111715");
    ("midnight_privacy_check.mli", "97f5d9fa0d3dc6adcb03d81d2db77318");
    ("midnight_privacy_syntax.mli", "2195313f7b1b772ebe803959bba47625") ]

let assert_exact_installed_interfaces () =
  let installed =
    Sys.readdir installed_api_dir |> Array.to_list
    |> List.filter (fun filename -> Filename.check_suffix filename ".mli")
    |> List.sort String.compare
  and expected =
    List.map fst baseline_interfaces |> List.sort String.compare
  in
  assert_equal ~msg:"complete installed AdaBasic interface inventory" expected
    installed;
  List.iter
    (fun (filename, expected_digest) ->
      let actual = read (Filename.concat installed_api_dir filename) in
      assert_equal ~msg:(filename ^ " exact baseline digest") expected_digest
        (Digest.to_hex (Digest.string actual)))
    baseline_interfaces

let test_supported_facade_compiles_and_runs compiler _ =
  assert_exact_installed_interfaces ();
  let client =
    {|
module A = Cabol_adabasic.Adabasic
module Check = A.Basic_check
module Core = A.Basic_core
module Fc01 = A.Basic_fc01_residual
module Fc03 = A.Basic_fc03_residual
module Fc05 = A.Basic_fc05_residual
module Context = A.Basic_context_residual
module Parser = A.Syntax_parser
module Formatter = A.Syntax_format
module Canonical_cli = A.Adabasic_canonical_cli
module Contract_install = A.Adabasic_contract_install
module Ir = A.Basic_ir
module Surface = A.Surface
module Midnight_syntax = Cabol_adabasic.Midnight_syntax
module Midnight_check = Cabol_adabasic.Midnight_check

let () =
  ignore Check.error_to_string;
  ignore Core.purpose_name;
  ignore Fc01.parameter_error;
  ignore Fc03.parameter_error;
  ignore Fc05.parameter_error;
  ignore Context.error_to_string;
  ignore Parser.parse;
  ignore Formatter.format;
  ignore Canonical_cli.route_source;
  ignore Contract_install.install;
  ignore Midnight_syntax.parse;
  ignore Midnight_check.check_source;
  ignore (Ir.require_positive ~name:"installed-api" ~x:1);
  (* Lane 99 r22 (B1, ruling option (a)): Basic_ir.compile_program is deleted
     with the retired route. The supported facade still compiles the forward
     CONTRACT surface through Surface.parse_and_compile. *)
  (match
     (Surface.parse_and_compile
        "CONTRACT InstalledApi\nTARGET Cardano.PlutusV3\nVALIDATOR Only \
         SPENDING\nACCEPT\nEND VALIDATOR\nEND CONTRACT\n")
       .Cabol_backend.Compile.artifacts
   with
  | Some _ -> ()
  | None ->
      print_endline "installed-api: forward CONTRACT produced no artifact";
      exit 1);
  print_endline A.language_id
|}
  in
  let executable = Filename.temp_file "adabasic_supported_facade" ".exe" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove executable with Sys_error _ -> ())
    (fun () ->
      with_source "adabasic_supported_facade" client (fun source ->
        let compiled = compile ~compiler source executable in
        assert_equal
          ~msg:
            (Printf.sprintf "supported facade compile exit\nstdout=%s\nstderr=%s"
               compiled.stdout compiled.stderr)
          0 compiled.status;
        let ran = run_capture (Filename.quote executable) in
        assert_equal
          ~msg:
            (Printf.sprintf "supported facade run exit\nstdout=%s\nstderr=%s"
               ran.stdout ran.stderr)
          0 ran.status;
        assert_equal "adabasic\n" ran.stdout))

let contains text needle =
  let n = String.length needle in
  let rec loop index =
    index + n <= String.length text
    && (String.sub text index n = needle || loop (index + 1))
  in
  n = 0 || loop 0

let test_retired_module_is_not_importable module_name _ =
  (* A bare module alias does not load its target CMI. [include] forces the
     compiler to resolve it, so Dune-private aliases cannot pass vacuously. *)
  let source_text =
    Printf.sprintf "module Retired = struct include Cabol_adabasic.%s end\n" module_name
  in
  let executable = Filename.temp_file "adabasic_retired_module" ".exe" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove executable with Sys_error _ -> ())
    (fun () ->
      with_source "adabasic_retired_module" source_text (fun source ->
        let result = compile source executable in
        assert_bool
          (Printf.sprintf
             "%s unexpectedly compiled\nstdout=%s\nstderr=%s"
             module_name result.stdout result.stderr)
          (result.status <> 0);
        assert_bool
          (Printf.sprintf
             "%s did not reach the expected compiler diagnostic\nstdout=%s\nstderr=%s"
             module_name result.stdout result.stderr)
          (contains result.stderr
             (Printf.sprintf "Error: Unbound module %S"
                ("Cabol_adabasic." ^ module_name))
           || contains result.stderr
                (Printf.sprintf "Error: Internal path %S is dangling."
                   ("Cabol_adabasic__" ^ module_name)))))

let test_cps_spans_is_not_on_public_basic_ir path _ =
  let source_text = Printf.sprintf "module Spans = %s\n" path in
  let executable = Filename.temp_file "adabasic_cps_spans_leak" ".exe" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove executable with Sys_error _ -> ())
    (fun () ->
      with_source "adabasic_cps_spans_leak" source_text (fun source ->
        let result = compile source executable in
        assert_bool
          (Printf.sprintf
             "%s unexpectedly compiled\nstdout=%s\nstderr=%s"
             path result.stdout result.stderr)
          (result.status <> 0);
        assert_bool
          (Printf.sprintf
             "%s did not stay unbound\nstdout=%s\nstderr=%s"
             path result.stdout result.stderr)
          (contains result.stderr (Printf.sprintf "Error: Unbound module %S" path))))

(* AB-07, approved 2026-09-02: a one-time rebuild boundary for precompiled
   OCaml clients. Raw CMI bytes include compiler UIDs; the source contract is
   the complete public inventory and interfaces below, not binary identity.

   These fixtures are unmodified OCaml 5.3.0 output from exact historical
   commit 504370356ec33af49b12fdfc7c3de79270f61538. Extraction used
   [ocamlfind ocamlc -short-paths -package cabol.adabasic
    -I <installed package>/.private -open Cabol_adabasic -i <installed unit>.ml].
   The old non-exhaustive CPS walker required warn-error=-A for that historical
   build only. Candidate builds and inference use the normal strict shell.
   Basic_ir is 5,829 bytes, SHA-256
   cf8c180c59072675ccf9459392513b2472f909e2fe1409404378fab0e0523210.
   Every inference assertion compares the full text, without normalization. *)
let baseline_dir =
  Filename.concat project_root "test/adabasic/installed_api_baseline"

let inferred_units =
  (* M33: basic_eval_validation moved to the test-support library; its
     installed-unit inference pin is gone with it. *)
  [ "basic_ir"; "basic_types"; "residual_sc"; "residual_sc_surface"; "smoke";
    "surface" ]

let test_public_inventory_matches_exact_base _ =
  assert_exact_installed_interfaces ();
  let installed =
    Sys.readdir installed_api_dir |> Array.to_list
    |> List.filter (fun filename ->
           Filename.check_suffix filename ".cmi"
           && (Unix.stat (Filename.concat installed_api_dir filename)).Unix.st_kind
              = Unix.S_REG)
    |> List.sort String.compare
  in
  let historical_expected =
    read (Filename.concat baseline_dir "public-cmi-inventory.txt")
    |> String.split_on_char '\n'
    |> List.filter (fun name -> name <> "")
    |> List.sort String.compare
  in
  assert_equal ~msg:"historical public CMI count at exact base 504370356" 27
    (List.length historical_expected);
  (* Rebased Midnight stack: the family map frontends (5064c16e5a) and the
     privacy routes (e5bf098da9) add five installed units; Midnight_bounded_vector
     ships its inferred interface (no .mli). *)
  let approved_midnight_additions =
    [ "cabol_adabasic__Midnight_bounded_vector.cmi";
      "cabol_adabasic__Midnight_check.cmi";
      "cabol_adabasic__Midnight_map_check.cmi";
      "cabol_adabasic__Midnight_map_syntax.cmi";
      "cabol_adabasic__Midnight_privacy_check.cmi";
      "cabol_adabasic__Midnight_privacy_syntax.cmi";
      "cabol_adabasic__Midnight_syntax.cmi" ]
  in
  let expected =
    List.sort String.compare (historical_expected @ approved_midnight_additions)
  in
  assert_equal ~msg:"public CMI count after the approved Midnight additions" 34
    (List.length expected);
  assert_equal
    ~msg:
      "complete public CMI inventory equals exact base 504370356 plus the seven approved Midnight interfaces"
    ~printer:(String.concat "\n") expected installed;
  assert_bool "installed basic_cps_spans.ml must not exist"
    (not (Sys.file_exists (Filename.concat installed_api_dir "basic_cps_spans.ml")));
  assert_bool "installed Basic_cps_spans.cmi must not exist"
    (not
       (Sys.file_exists
          (Filename.concat installed_api_dir "cabol_adabasic__Basic_cps_spans.cmi")))

let test_inferred_interface_matches_exact_base unit_name _ =
  assert_tool "ocamlc";
  let version = run_capture "ocamlc -version" in
  assert_equal ~msg:version.stderr 0 version.status;
  assert_equal ~msg:"canonical interface compiler version" "5.3.0"
    (String.trim version.stdout);
  (* Private CMIs are needed to infer installed implementation sources only.
     Supported and negative clients never receive this search path. *)
  let result =
    installed_command "ocamlc"
      (Printf.sprintf "-short-paths -I %s -open Cabol_adabasic -i %s"
         (Filename.quote (Filename.concat installed_api_dir ".private"))
         (Filename.quote
            (Filename.concat installed_api_dir (unit_name ^ ".ml"))))
  in
  assert_equal ~msg:(unit_name ^ " full interface inference: " ^ result.stderr)
    0 result.status;
  let expected =
    read (Filename.concat baseline_dir (unit_name ^ ".ocamlc-i.txt"))
  in
  assert_equal ~msg:(unit_name ^ " complete inferred interface vs 504370356")
    ~printer:Fun.id expected result.stdout

(* M33: Basic_eval / Basic_eval_validation were test-only and no longer ship
   in cabol.adabasic. They moved to the workspace-private test-support
   library (adabasic_test_support), so tests keep using them under the same
   module names while the installed package stops advertising them. *)
let test_support_still_serves_tests _ =
  (* Compile-time evidence that the moved evaluator is reachable from tests
     under its old name (+ side of the M33 trio). *)
  ignore Basic_eval.divide_by_zero;
  ignore Basic_eval.error_to_string;
  ignore Basic_eval_validation.typ_equal;
  ()

let test_only_units = [ "Basic_eval"; "Basic_eval_validation" ]

let reg_M33_surface_census _ =
  let installed =
    Sys.readdir installed_api_dir |> Array.to_list
    |> List.filter (fun filename -> Filename.check_suffix filename ".cmi")
  in
  assert_equal
    ~msg:"reg M33 plus approved Midnight modules: public CMI count"
    34 (List.length installed);
  List.iter
    (fun unit ->
      assert_bool
        (Printf.sprintf "reg M33: %s.cmi must not be installed" unit)
        (not
           (List.exists
              (fun filename ->
                String.equal filename
                  (Printf.sprintf "cabol_adabasic__%s.cmi" unit))
              installed));
      assert_bool
        (Printf.sprintf "reg M33: %s.ml must not be installed" unit)
        (not
           (Sys.file_exists
              (Filename.concat installed_api_dir
                 (Printf.sprintf "%s.ml" (String.uncapitalize_ascii unit))))))
    test_only_units

let private_units =
  [ "Basic_check_intrinsic"; "Basic_function_graph"; "Basic_check_function";
    "Basic_check_reduction"; "Basic_check_type"; "Basic_signer_runtime";
    "Basic_pluc_measurement"; "Basic_core_residual";
    "Syntax_expression_parser"; "Syntax_for_parser"; "Syntax_nongoal";
    "Syntax_validation" ]

(* Lane 99 r22 (B1, ruling option (a)): Basic_ir.compile_program is deleted
   with the retired route — a client naming it (with any label) fails at the
   OCaml compiler with "Unbound value", so the old unknown-label pins go
   with the route. *)
let test_compile_program_is_gone _ =
  let source_text =
    {|
module Ir = Cabol_adabasic.Adabasic.Basic_ir
let program = Ir.require_positive ~name:"installed-api" ~x:1
let _ = Ir.compile_program program
|}
  in
  let executable = Filename.temp_file "adabasic_compile_program_gone" ".exe" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove executable with Sys_error _ -> ())
    (fun () ->
      with_source "adabasic_compile_program_gone" source_text (fun source ->
        let result = compile source executable in
        assert_bool
          (Printf.sprintf
             "deleted compile_program unexpectedly compiled\nstdout=%s\nstderr=%s"
             result.stdout result.stderr)
          (result.status <> 0);
        assert_bool
          (Printf.sprintf
             "deleted compile_program was not reported as unbound\nstdout=%s\nstderr=%s"
             result.stdout result.stderr)
          (contains result.stderr "Unbound value"
           && contains result.stderr "compile_program")))

let suite =
  "adabasic-installed-api"
  >::: [
         "supported bytecode facade compiles and runs"
         >:: test_supported_facade_compiles_and_runs "ocamlc";
         "supported native facade compiles and runs"
         >:: test_supported_facade_compiles_and_runs "ocamlopt";
         "Basic_signer_residual is not importable"
         >:: test_retired_module_is_not_importable "Basic_signer_residual";
         "Basic_signer_envelope is not importable"
         >:: test_retired_module_is_not_importable "Basic_signer_envelope";
         "Basic_vesting_residual is not importable"
         >:: test_retired_module_is_not_importable "Basic_vesting_residual";
         "Basic_ir.Cps_spans is not importable"
         >:: test_cps_spans_is_not_on_public_basic_ir
               "Cabol_adabasic.Basic_ir.Cps_spans";
         "Adabasic.Basic_ir.Cps_spans is not importable"
         >:: test_cps_spans_is_not_on_public_basic_ir
               "Cabol_adabasic.Adabasic.Basic_ir.Cps_spans";
         "Cabol_adabasic.Basic_cps_spans is not importable"
         >:: test_cps_spans_is_not_on_public_basic_ir
               "Cabol_adabasic.Basic_cps_spans";
         "installed public inventory matches exact base"
         >:: test_public_inventory_matches_exact_base;
         "test-support library still serves Basic_eval to tests"
         >:: test_support_still_serves_tests;
         "Basic_eval is not importable (M33)"
         >:: test_retired_module_is_not_importable "Basic_eval";
         "Basic_eval_validation is not importable (M33)"
         >:: test_retired_module_is_not_importable "Basic_eval_validation";
         "reg_M33_surface_census" >:: reg_M33_surface_census;
         "Basic_ir.compile_program is gone (B1)"
         >:: test_compile_program_is_gone;
       ]
       @ List.map
           (fun unit_name ->
             (unit_name ^ " complete inferred interface")
             >:: test_inferred_interface_matches_exact_base unit_name)
           inferred_units
       @ List.map
           (fun unit_name ->
             (unit_name ^ " private module is not importable")
             >:: test_retired_module_is_not_importable unit_name)
           private_units

let () = run_test_tt_main suite
