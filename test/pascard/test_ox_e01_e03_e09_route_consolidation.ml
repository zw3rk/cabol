(* OX-E01 / OX-E03 / OX-E09 — v2-only public route consolidation.

   RED boundary (current tree must fail this suite):
   - legacy/v1 and Wirth syntax cannot reach a product artifact
   - malformed v2 cannot escape through residual, RD, or Menhir fallback
   - public compile_file / compile_source / CLI are one v2 owner
   - every retired installed symbol or flag is measured gone
   - enrolled-route purpose and wrong-purpose coverage is complete
   - failure publishes no UPLC / compact / map / fingerprint / blueprint

   Do not weaken these negatives to keep a fallback green. *)

open OUnit2

module P = Cabol_pascard.Pascard
module Diag = Cabol_backend.Diagnostic
module Compile = Cabol_backend.Compile
module Eval = Cabol_backend.Eval_reference
module Fx = Cabol_kernel.Sc_fixture
module Purpose = Cabol_kernel.Script_context

let project_root =
  let rec loop directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then directory
    else
      let parent = Filename.dirname directory in
      if parent = directory then failwith "could not find project root"
      else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

let ( // ) = Filename.concat

let cli_path () =
  match Sys.getenv_opt "PASCARD_INSTALLED_CLI" with
  | Some path -> path
  | None -> (
      match Sys.getenv_opt "PASCARD_PUBLIC_CLI" with
      | Some path -> path
      | None -> failwith "PASCARD_PUBLIC_CLI is not set")

let read_text path = In_channel.with_open_bin path In_channel.input_all

let write_text path text =
  Out_channel.with_open_bin path (fun channel -> output_string channel text)

let contains ~needle haystack =
  let needle_length = String.length needle in
  let rec loop offset =
    offset + needle_length <= String.length haystack
    && (String.sub haystack offset needle_length = needle || loop (offset + 1))
  in
  loop 0

let quote = Filename.quote

let remove_path path =
  if Sys.file_exists path then
    if Sys.is_directory path then Unix.rmdir path else Sys.remove path

let with_temp_dir label f =
  let path = Filename.temp_file ("pascard_ox_e03_" ^ label ^ "_") "" in
  Sys.remove path;
  Unix.mkdir path 0o700;
  Fun.protect
    ~finally:(fun () ->
      Array.iter
        (fun name -> remove_path (Filename.concat path name))
        (Sys.readdir path);
      Unix.rmdir path)
    (fun () -> f path)

let error_diagnostics outcome =
  List.filter
    (fun diagnostic -> diagnostic.Diag.severity = Diag.Error)
    outcome.Compile.diagnostics

let assert_one_located_owner ~label outcome =
  assert_equal ~msg:(label ^ ": artifacts=None") None outcome.Compile.artifacts;
  let errors = error_diagnostics outcome in
  assert_equal ~msg:(label ^ ": exactly one Error diagnostic")
    ~printer:string_of_int 1 (List.length errors);
  let diagnostic = List.hd errors in
  (match diagnostic.Diag.primary with
  | None -> assert_failure (label ^ ": missing primary span")
  | Some loc ->
      assert_bool (label ^ ": primary filename")
        (String.trim loc.Diag.filename <> "");
      assert_bool (label ^ ": primary line") (loc.Diag.line_start >= 1));
  assert_bool (label ^ ": residual scanner must not own the product error")
    (not (String.equal diagnostic.Diag.code "PC-RESIDUAL-SC"));
  assert_bool (label ^ ": RD/PC-PARSE fallback must not own the product error")
    (not (String.equal diagnostic.Diag.code "PC-PARSE"));
  diagnostic

let product_artifacts_from outcome =
  match outcome.Compile.artifacts with
  | None -> []
  | Some arts ->
      [ "pretty", arts.Cabol_backend.Backend_artifacts.uplc_text <> "";
        "fingerprint",
          arts.Cabol_backend.Backend_artifacts.build_fingerprint <> "" ]

let assert_no_product_bytes ~label outcome =
  List.iter
    (fun (name, nonempty) ->
      assert_bool (label ^ ": no " ^ name ^ " payload") (not nonempty))
    (product_artifacts_from outcome)

(* —— Enrolled capability ledger (OX-E01) —— *)

type enrolled = {
  id : string;
  rel : string;
  required : Purpose.purpose;
}

let enrolled_routes : enrolled list =
  [ { id = "FC00";
      rel = "examples/family/contracts/FC00-always-accept/pascard/port.pascard";
      required = Purpose.Spending };
    { id = "FC01-claim";
      rel = "examples/family/contracts/FC01-vesting/pascard/claim.pascard";
      required = Purpose.Spending };
    { id = "FC01-port";
      rel = "examples/family/contracts/FC01-vesting/pascard/port.pascard";
      required = Purpose.Spending };
    { id = "FC01-refund";
      rel = "examples/family/contracts/FC01-vesting/pascard/refund.pascard";
      required = Purpose.Spending };
    { id = "FC02";
      rel = "examples/family/contracts/FC02-hello-owner/pascard/port.pascard";
      required = Purpose.Spending };
    { id = "FC03";
      rel =
        "examples/family/contracts/FC03-multisig-threshold/pascard/port.pascard";
      required = Purpose.Spending };
    { id = "FC04";
      rel =
        "examples/family/contracts/FC04-nft-mint-one-shot/pascard/port.pascard";
      required = Purpose.Minting };
    { id = "FC05";
      rel =
        "examples/family/contracts/FC05-vault-claim-cancel/pascard/vault.pascard";
      required = Purpose.Spending };
    { id = "FC06";
      rel = "examples/family/contracts/FC06-htlc-hashlock/pascard/port.pascard";
      required = Purpose.Spending };
    { id = "FC07";
      rel = "examples/family/contracts/FC07-gift-simple/pascard/port.pascard";
      required = Purpose.Spending } ]

let product_examples =
  [ "canonical_claim_v2.pascard"; "canonical_threshold_v2.pascard";
    "canonical_recovery_vault.pascard"; "shared_signer.pascard";
    "shared_paid_to.pascard"; "shared_signer_count.pascard";
    "shared_valid_from.pascard" ]

let abs rel = project_root // rel

let known_purposes =
  [ Purpose.Spending; Purpose.Minting; Purpose.Rewarding; Purpose.Certifying;
    Purpose.Voting; Purpose.Proposing ]

let spending_data () =
  Fx.to_script_context_data ~signatories:[ "ben" ] ~validity_lower:0
    (Fx.Spending
       { tx_id = "ox-e01";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 0;
         lovelace_have = 0;
         lovelace_need = 0;
         datum_beneficiary = "" })

let minting_data () =
  Fx.to_script_context_data
    (Fx.Minting
       { currency_symbol = String.make 28 'p';
         redeemer_int = 0;
         lovelace_have = 0;
         lovelace_need = 0 })

let context_of_purpose = function
  | Purpose.Spending -> spending_data ()
  | Purpose.Minting -> minting_data ()
  | Purpose.Rewarding | Purpose.Certifying | Purpose.Voting | Purpose.Proposing
    ->
      minting_data ()

let compile_ok ~label path =
  let outcome = P.compile_file path in
  match outcome.Compile.artifacts with
  | Some artifacts -> artifacts
  | None ->
      assert_failure
        (label ^ " must compile through the public v2 owner; diagnostics="
        ^ String.concat "; "
            (List.map Diag.to_string outcome.Compile.diagnostics))

(* —— A. Legacy / Wirth / v1 cannot produce artifacts —— *)

let v1_line_accept =
  "program AlwaysAccept\nparams ctx\npurpose spending\naccept\n"

let v1_require_tx =
  "program LegacySigner\nrequire-tx-signed-by ben\naccept\n"

let v1_require_eq = "program LegacyEq\nparams ctx\nrequire-eq 1 1\naccept\n"

let wirth_begin_no_params = "program WirthBeginEnd;\nbegin\n  accept\nend.\n"

let wirth_line_comments =
  "program WirthAccept\nparams ctx\npurpose spending\naccept\n"

let malformed_v2_require_eq_escape =
  {|program EscapeResidual;
params Context
begin
  require-eq 1 1
  accept
end.
|}

let malformed_v2_trailing_junk =
  {|program CanonicalClaimV2;
params Context
begin
  require Context.Tx.SignedBy(ben);
  accept
end.
@@@ leftover
|}

let malformed_v2_scanner_shape =
  {|program ScannerOpinion;
params ctx
let x = 1
require-tx-signed-by ben
garble nonsense
accept
|}

let rewarding_source =
  {|program RewardRefuse;
params Context
purpose rewarding
begin
  accept
end.
|}

let minting_accept_source =
  {|program MintAccept;
params Context
purpose minting
begin
  accept
end.
|}

let spending_accept_source =
  {|program SpendAccept;
params Context
purpose spending
begin
  accept
end.
|}

let assert_public_routes_refuse ~label source =
  let from_source = P.compile_source source in
  ignore (assert_one_located_owner ~label:(label ^ " compile_source") from_source);
  assert_no_product_bytes ~label:(label ^ " compile_source") from_source;
  let check = P.check_source source in
  let check_errors =
    List.filter (fun diagnostic -> diagnostic.Diag.severity = Diag.Error) check
  in
  assert_equal ~msg:(label ^ " check_source: exactly one Error")
    ~printer:string_of_int 1 (List.length check_errors);
  with_temp_dir label (fun root ->
      let src_path = root // "input.pascard" in
      let pretty = root // "out.uplc" in
      let compact = root // "out.compact.uplc" in
      let map = root // "out.uplc.map" in
      let fingerprint = root // "out.fingerprint" in
      let blueprint = root // "out.blueprint" in
      let sentinel = "SENTINEL-UNCHANGED\n" in
      write_text src_path source;
      List.iter
        (fun path -> write_text path sentinel)
        [ pretty; compact; map; fingerprint; blueprint ];
      let from_file = P.compile_file ~output_file:pretty src_path in
      ignore
        (assert_one_located_owner ~label:(label ^ " compile_file") from_file);
      List.iter
        (fun path ->
          assert_equal ~msg:(label ^ " preserved " ^ path) sentinel
            (read_text path))
        [ pretty; compact; map; fingerprint; blueprint ])

let test_legacy_line_dsl_cannot_compile _ =
  List.iter
    (fun (label, source) -> assert_public_routes_refuse ~label source)
    [ "v1-accept", v1_line_accept; "v1-require-tx", v1_require_tx;
      "v1-require-eq", v1_require_eq; "wirth-begin", wirth_begin_no_params;
      "wirth-line", wirth_line_comments ]

let is_pascard name = Filename.check_suffix name ".pascard"

let rec pascard_files directory =
  let names =
    try Array.to_list (Sys.readdir directory) with Sys_error _ -> []
  in
  List.concat_map
    (fun name ->
      let path = directory // name in
      if Sys.is_directory path then pascard_files path
      else if is_pascard name then [ path ]
      else [])
    names

let test_legacy_archive_cannot_compile _ =
  let legacy_root = project_root // "examples" // "pascard" // "legacy" in
  let files = pascard_files legacy_root in
  assert_bool "legacy archive is populated" (files <> []);
  List.iter
    (fun path ->
      let outcome = P.compile_file path in
      let label = "legacy " ^ path in
      ignore (assert_one_located_owner ~label outcome);
      assert_bool (label ^ " has no sibling product uplc in-tree")
        (not (Sys.file_exists (Filename.remove_extension path ^ ".uplc"))))
    files

let test_malformed_v2_cannot_escape _ =
  List.iter
    (fun (label, source) -> assert_public_routes_refuse ~label source)
    [ "require-eq-inside-v2", malformed_v2_require_eq_escape;
      "trailing-junk", malformed_v2_trailing_junk;
      "scanner-shape", malformed_v2_scanner_shape ]

(* —— B. CLI is singular; retired flags stay dead —— *)

type cli_result = { status : int; stdout : string; stderr : string }

let run_cli args =
  let stdout_path = Filename.temp_file "ox_e09_out_" ".txt" in
  let stderr_path = Filename.temp_file "ox_e09_err_" ".txt" in
  Fun.protect
    ~finally:(fun () ->
      List.iter remove_path [ stdout_path; stderr_path ])
    (fun () ->
      let status =
        Sys.command
          (Printf.sprintf "%s %s >%s 2>%s" (quote (cli_path ())) args
             (quote stdout_path) (quote stderr_path))
      in
      { status; stdout = read_text stdout_path; stderr = read_text stderr_path })

let test_cli_rejects_retired_flags _ =
  let src = project_root // "examples" // "pascard" // "shared_signer.pascard" in
  List.iter
    (fun args ->
      let result = run_cli args in
      assert_bool
        (args ^ " must be a nonzero CLI refusal")
        (result.status <> 0);
      assert_bool (args ^ " mentions retirement or unknown flag")
        (contains ~needle:"retired" result.stderr
        || contains ~needle:"unknown" result.stderr
        || contains ~needle:"language-version" result.stderr))
    [ Printf.sprintf "compile --language-version 1 %s" (quote src);
      Printf.sprintf "compile --language-version 2 %s" (quote src);
      Printf.sprintf "compile --legacy %s" (quote src) ]

let test_cli_refuses_legacy_and_writes_nothing _ =
  with_temp_dir "cli_legacy" (fun root ->
      let src = root // "legacy.pascard" in
      let pretty = root // "out.uplc" in
      let compact = root // "out.compact.uplc" in
      let map = root // "out.uplc.map" in
      let fingerprint = root // "out.fingerprint" in
      let blueprint = root // "out.blueprint" in
      let stdout_path = root // "stdout" in
      let stderr_path = root // "stderr" in
      write_text src v1_require_tx;
      let status =
        Sys.command
          (Printf.sprintf
             "%s compile --family-diagnostic --source %s --out %s \
              --compact-out %s --map %s --fingerprint %s --blueprint %s >%s 2>%s"
             (quote (cli_path ())) (quote src) (quote pretty) (quote compact)
             (quote map) (quote fingerprint) (quote blueprint)
             (quote stdout_path) (quote stderr_path))
      in
      assert_equal ~printer:string_of_int ~msg:"legacy public profile exit" 2
        status;
      assert_equal ~msg:"legacy stdout empty" "" (read_text stdout_path);
      List.iter
        (fun path ->
          assert_bool ("no " ^ path) (not (Sys.file_exists path)))
        [ pretty; compact; map; fingerprint; blueprint ];
      let stderr = read_text stderr_path in
      assert_bool "one family diagnostic object"
        (contains ~needle:"cabol.family.diagnostic/v1" stderr);
      assert_bool "stderr is a single record line"
        (List.length
           (List.filter
              (fun line -> String.trim line <> "")
              (String.split_on_char '\n' stderr))
        = 1))

let test_cli_compiles_product_examples_without_version_flags _ =
  with_temp_dir "cli_examples" (fun root ->
      List.iter
        (fun name ->
          let path = project_root // "examples" // "pascard" // name in
          let out = root // (name ^ ".uplc") in
          let result =
            run_cli
              (Printf.sprintf "compile %s -o %s" (quote path) (quote out))
          in
          assert_equal ~printer:string_of_int ~msg:(name ^ " compile exit") 0
            result.status;
          assert_bool (name ^ " wrote UPLC") (Sys.file_exists out))
        product_examples)

(* —— C. Retired installed symbols —— *)

let install_pascard_lib =
  project_root // "_build" // "install" // "default" // "lib" // "cabol"
  // "pascard"

let install_root = project_root // "_build" // "install" // "default" // "lib"

let findlib_path () =
  let channel = Unix.open_process_in "ocamlfind printconf path" in
  let rec loop acc =
    match input_line channel with
    | line -> loop (line :: acc)
    | exception End_of_file -> List.rev acc
  in
  let lines = loop [] in
  ignore (Unix.close_process_in channel);
  String.concat ":" lines

let run_capture cmd =
  let stdout_path = Filename.temp_file "ox_e09_cap_out_" ".txt" in
  let stderr_path = Filename.temp_file "ox_e09_cap_err_" ".txt" in
  Fun.protect
    ~finally:(fun () ->
      List.iter remove_path [ stdout_path; stderr_path ])
    (fun () ->
      let status =
        Sys.command
          (Printf.sprintf "%s >%s 2>%s" cmd (quote stdout_path)
             (quote stderr_path))
      in
      (status, read_text stdout_path, read_text stderr_path))

let basename_ci name = String.lowercase_ascii name

let public_install_entries () =
  try Array.to_list (Sys.readdir install_pascard_lib) with _ -> []

let public_install_has needle =
  List.exists
    (fun name -> String.equal (basename_ci name) (basename_ci needle))
    (public_install_entries ())

let test_retired_units_not_installed _ =
  skip_if
    (not (Sys.file_exists (install_pascard_lib // "cabol_pascard.cmi")))
    "dune build @install has not produced lib/cabol/pascard";
  List.iter
    (fun unit_cmi ->
      assert_bool
        ("installed public dir must not contain " ^ unit_cmi)
        (not (public_install_has unit_cmi)))
    [ "cabol_pascard__Parse_rd.cmi"; "cabol_pascard__Residual_sc_surface.cmi";
      "cabol_pascard__Smoke.cmi" ]

let installed_facade_mli () =
  let candidates =
    [ install_pascard_lib // "pascard.mli";
      install_pascard_lib // "cabol_pascard.mli" ]
  in
  match List.find_opt Sys.file_exists candidates with
  | Some path -> path
  | None -> assert_failure "installed pascard.mli is missing"

let test_facade_cmi_has_no_surface_version _ =
  skip_if
    (not (Sys.file_exists (install_pascard_lib // "cabol_pascard.cmi")))
    "dune build @install has not produced lib/cabol/pascard";
  let text = read_text (installed_facade_mli ()) in
  assert_bool "installed facade must not declare surface_version"
    (not (contains ~needle:"surface_version" text));
  assert_bool "installed compile_source must not take surface_version"
    (not (contains ~needle:"?surface_version" text));
  assert_bool "installed compile_file must not take surface_version"
    (not
       (contains ~needle:"val compile_file" text
       && contains ~needle:"?surface_version:surface_version" text))

let test_retired_symbol_probe_fails_to_compile _ =
  skip_if
    (not (Sys.file_exists (install_pascard_lib // "cabol_pascard.cmi")))
    "dune build @install has not produced lib/cabol/pascard";
  let probe =
    project_root // "test" // "pascard" // "retired_installed_symbols_probe.ml"
  in
  assert_bool "probe source present" (Sys.file_exists probe);
  let out_cmo = Filename.temp_file "retired_probe_" ".cmo" in
  Fun.protect
    ~finally:(fun () -> remove_path out_cmo)
    (fun () ->
      let cmd =
        Printf.sprintf
          "OCAMLPATH=%s:%s ocamlfind ocamlc -package cabol.pascard -c -o %s %s"
          (quote install_root) (quote (findlib_path ())) (quote out_cmo)
          (quote probe)
      in
      let status, stdout, stderr = run_capture cmd in
      assert_bool
        ("retired probe must fail to compile\nstdout=" ^ stdout ^ "\nstderr="
       ^ stderr)
        (status <> 0);
      assert_bool "probe mentions a retired identifier"
        (contains ~needle:"surface_version" stderr
        || contains ~needle:"Parse_rd" stderr
        || contains ~needle:"V1" stderr
        || contains ~needle:"Unbound" stderr))

(* —— D. Purpose ledger —— *)

let test_v2_parses_spending_and_minting_only _ =
  let spending = P.compile_source spending_accept_source in
  assert_bool "spending accept compiles"
    (Option.is_some spending.Compile.artifacts);
  let minting = P.compile_source minting_accept_source in
  assert_bool "minting accept compiles"
    (Option.is_some minting.Compile.artifacts);
  let minting_arts =
    match minting.Compile.artifacts with
    | Some arts -> arts
    | None -> assert_failure "minting accept produced no artifacts"
  in
  assert_bool "minting accept rejects Spending context"
    (Eval.is_failure (Eval.evaluate_validator_with_data minting_arts (spending_data ())));
  assert_bool "minting accept accepts Minting context"
    (Eval.is_unit_success
       (Eval.evaluate_validator_with_data minting_arts (minting_data ())));
  let rewarding = P.compile_source rewarding_source in
  ignore
    (assert_one_located_owner ~label:"purpose rewarding" rewarding)

let test_enrolled_routes_exist _ =
  List.iter
    (fun route ->
      assert_bool (route.id ^ " source exists") (Sys.file_exists (abs route.rel)))
    enrolled_routes;
  assert_equal ~msg:"ten enrolled PasCard L4 routes" ~printer:string_of_int 10
    (List.length enrolled_routes)

let test_enrolled_wrong_purpose_is_complete _ =
  List.iter
    (fun route ->
      let artifacts = compile_ok ~label:route.id (abs route.rel) in
      List.iter
        (fun purpose ->
          if purpose = route.required then ()
          else
            let outcome =
              Eval.evaluate_validator_with_data artifacts
                (context_of_purpose purpose)
            in
            assert_bool
              (Printf.sprintf "%s must reject purpose %s (got %s)" route.id
                 (Purpose.purpose_to_string purpose)
                 (Eval.string_of_outcome outcome))
              (Eval.is_failure outcome))
        known_purposes)
    enrolled_routes

let test_capability_ledger_is_exported _ =
  (* GREEN must publish an internal tested ledger on the product package.
     The RED assertion is that the enrolled table is executable here and that
     the facade exposes a matching [Route_capability.enrolled] value. *)
  let (_ : enrolled list) = enrolled_routes in
  skip_if
    (not (Sys.file_exists (install_pascard_lib // "cabol_pascard.cmi")))
    "dune build @install has not produced lib/cabol/pascard";
  let text = read_text (installed_facade_mli ()) in
  List.iter
    (fun name ->
      assert_bool ("facade exports " ^ name) (contains ~needle:name text))
    [ "Route_capability"; "enrolled"; "required_purpose" ];
  assert_equal ~msg:"ledger covers ten enrolled routes" ~printer:string_of_int
    (List.length enrolled_routes)
    (List.length P.Route_capability.enrolled);
  List.iter2
    (fun expected actual ->
      assert_equal ~msg:(expected.id ^ " id") expected.id actual.P.Route_capability.id;
      assert_equal ~msg:(expected.id ^ " required") expected.required
        actual.P.Route_capability.required_purpose)
    enrolled_routes P.Route_capability.enrolled

(* —— E. Product examples still compile on the singular v2 route —— *)

let test_product_examples_compile_file _ =
  List.iter
    (fun name ->
      let path = project_root // "examples" // "pascard" // name in
      ignore (compile_ok ~label:name path))
    product_examples

let test_public_compile_source_and_file_agree_on_fc00 _ =
  let path = abs "examples/family/contracts/FC00-always-accept/pascard/port.pascard" in
  let source = read_text path in
  let from_source = P.compile_source source in
  let from_file = P.compile_file path in
  match (from_source.Compile.artifacts, from_file.Compile.artifacts) with
  | Some a, Some b ->
      assert_equal ~msg:"compile_source/file pretty UPLC identity"
        a.Cabol_backend.Backend_artifacts.uplc_text
        b.Cabol_backend.Backend_artifacts.uplc_text
  | _ ->
      assert_failure
        (String.concat "; "
           (List.map Diag.to_string
              (from_source.Compile.diagnostics @ from_file.Compile.diagnostics)))

let suite =
  "ox-e01-e03-e09-route-consolidation"
  >::: [ "legacy_line_dsl_cannot_compile" >:: test_legacy_line_dsl_cannot_compile;
         "legacy_archive_cannot_compile" >:: test_legacy_archive_cannot_compile;
         "malformed_v2_cannot_escape" >:: test_malformed_v2_cannot_escape;
         "cli_rejects_retired_flags" >:: test_cli_rejects_retired_flags;
         "cli_refuses_legacy_and_writes_nothing"
         >:: test_cli_refuses_legacy_and_writes_nothing;
         "cli_compiles_product_examples_without_version_flags"
         >:: test_cli_compiles_product_examples_without_version_flags;
         "retired_units_not_installed" >:: test_retired_units_not_installed;
         "facade_cmi_has_no_surface_version"
         >:: test_facade_cmi_has_no_surface_version;
         "retired_symbol_probe_fails_to_compile"
         >:: test_retired_symbol_probe_fails_to_compile;
         "v2_parses_spending_and_minting_only"
         >:: test_v2_parses_spending_and_minting_only;
         "enrolled_routes_exist" >:: test_enrolled_routes_exist;
         "enrolled_wrong_purpose_is_complete"
         >:: test_enrolled_wrong_purpose_is_complete;
         "capability_ledger_is_exported" >:: test_capability_ledger_is_exported;
         "product_examples_compile_file" >:: test_product_examples_compile_file;
         "public_compile_source_and_file_agree_on_fc00"
         >:: test_public_compile_source_and_file_agree_on_fc00 ]

let () = run_test_tt_main suite
