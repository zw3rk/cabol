(* OX-E01 / OX-E03 / OX-E09 — v2-only public route consolidation.

   Lane 88 r22: every non-locked surface — the Menhir script-record,
   canonical v2, and nongoal routes — fails at the product route with
   located 1:1 [PASC-SURFACE-RETIRED] naming the locked form, and
   produces no artifact.
   Canonical/menhir accept sources (six purposes, payload-gate shapes, the
   recovery-vault adapter shape) retire instead of compiling; purpose and
   payload-gate evaluation now lives on the locked route (the enrolled
   locked fixtures keep their accept/reject coverage below).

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
module U = Cabol_uplc.Uplc_ast
module Pv3 = Cabol_common.Plutus_v3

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
  parsed_purposes : Purpose.purpose list;
  claim : P.Route_capability.purpose_claim;
}

let parsed_v2_purposes =
  [ Purpose.Spending; Purpose.Minting; Purpose.Rewarding; Purpose.Certifying;
    Purpose.Voting; Purpose.Proposing ]

let spending_enforced id rel : enrolled =
  { id;
    rel;
    required = Purpose.Spending;
    parsed_purposes = parsed_v2_purposes;
    claim = P.Route_capability.Enforced Purpose.Spending }

let minting_enforced id rel : enrolled =
  { id;
    rel;
    required = Purpose.Minting;
    parsed_purposes = parsed_v2_purposes;
    claim = P.Route_capability.Enforced Purpose.Minting }

let enrolled_routes : enrolled list =
  [ spending_enforced "FC00"
      "examples/family/contracts/FC00-always-accept/pascard/port.pascard";
    spending_enforced "FC01-claim"
      "examples/family/contracts/FC01-vesting/pascard/claim.pascard";
    spending_enforced "FC01-port"
      "examples/family/contracts/FC01-vesting/pascard/port.pascard";
    spending_enforced "FC01-refund"
      "examples/family/contracts/FC01-vesting/pascard/refund.pascard";
    spending_enforced "FC02"
      "examples/family/contracts/FC02-hello-owner/pascard/port.pascard";
    spending_enforced "FC03"
      "examples/family/contracts/FC03-multisig-threshold/pascard/port.pascard";
    minting_enforced "FC04"
      "examples/family/contracts/FC04-nft-mint-one-shot/pascard/port.pascard";
    spending_enforced "FC05"
      "examples/family/contracts/FC05-vault-claim-cancel/pascard/vault.pascard";
    spending_enforced "FC06"
      "examples/family/contracts/FC06-htlc-hashlock/pascard/port.pascard";
    spending_enforced "FC07"
      "examples/family/contracts/FC07-gift-simple/pascard/port.pascard" ]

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

let script_info_shape = function
  | Purpose.Spending -> (Pv3.ScriptInfo.spending_tag, 2)
  | Purpose.Minting -> (Pv3.ScriptInfo.minting_tag, 1)
  | Purpose.Rewarding -> (Pv3.ScriptInfo.rewarding_tag, 1)
  | Purpose.Certifying -> (Pv3.ScriptInfo.certifying_tag, 2)
  | Purpose.Voting -> (Pv3.ScriptInfo.voting_tag, 1)
  | Purpose.Proposing -> (Pv3.ScriptInfo.proposing_tag, 2)

let pubkey_credential pkh =
  U.Constr (Z.zero, [ U.B (Bytes.of_string pkh) ])

let dummy_tx_cert = U.Constr (Z.zero, [ pubkey_credential "cert-cred" ])

let dummy_voter = U.Constr (Z.zero, [ pubkey_credential "voter-pkh" ])

(* Conway ProposalProcedure is (deposit, return address, governance
   action): the 3-field shape the canonical payload gate enforces (lane
   48r2 S3), as in the CardaLog fixtures. *)
let dummy_proposal_procedure =
  U.Constr
    (Z.zero,
      [ U.I Z.zero;
        pubkey_credential "proposal-cred";
        U.Constr (Z.of_int 6, []) ])

let script_info_of_purpose purpose =
  let tag, _arity = script_info_shape purpose in
  match purpose with
  | Purpose.Spending -> (
      match spending_data () with
      | U.Constr (_, [ _; _; ((U.Constr _) as script_info) ]) -> script_info
      | _ -> assert_failure "spending fixture is not a ScriptContext Constr")
  | Purpose.Minting ->
      U.Constr
        ( Z.of_int tag,
          [ U.B (Bytes.of_string (String.make 28 'p')) ] )
  | Purpose.Rewarding ->
      U.Constr (Z.of_int tag, [ pubkey_credential "reward-cred" ])
  | Purpose.Certifying ->
      U.Constr (Z.of_int tag, [ U.I Z.zero; dummy_tx_cert ])
  | Purpose.Voting -> U.Constr (Z.of_int tag, [ dummy_voter ])
  | Purpose.Proposing ->
      U.Constr (Z.of_int tag, [ U.I Z.zero; dummy_proposal_procedure ])

let with_script_info script_info =
  match spending_data () with
  | U.Constr (tag, [ txinfo; redeemer; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | _ -> assert_failure "spending fixture is not a ScriptContext Constr"

let assert_exact_script_info_shape ~label purpose data =
  let expected_tag, expected_arity = script_info_shape purpose in
  match data with
  | U.Constr (_, [ _; _; U.Constr (tag, fields) ]) ->
      assert_equal
        ~msg:(label ^ ": ScriptInfo constructor tag")
        ~printer:string_of_int expected_tag (Z.to_int tag);
      assert_equal
        ~msg:(label ^ ": ScriptInfo constructor arity")
        ~printer:string_of_int expected_arity (List.length fields)
  | _ ->
      assert_failure
        (label ^ ": expected ScriptContext Constr [txinfo; redeemer; ScriptInfo]")

let context_of_purpose purpose =
  let data =
    match purpose with
    | Purpose.Spending -> spending_data ()
    | Purpose.Minting -> minting_data ()
    | Purpose.Rewarding | Purpose.Certifying | Purpose.Voting
    | Purpose.Proposing ->
        with_script_info (script_info_of_purpose purpose)
  in
  assert_exact_script_info_shape
    ~label:("context " ^ Purpose.purpose_to_string purpose)
    purpose data;
  data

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
  {|program AnyReward;
params Context
purpose rewarding
begin
  accept
end.
|}

let certifying_accept_source =
  {|program AnyCert;
params Context
purpose certifying
begin
  accept
end.
|}

let voting_accept_source =
  {|program AnyVote;
params Context
purpose voting
begin
  accept
end.
|}

let proposing_accept_source =
  {|program AnyPropose;
params Context
purpose proposing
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

let test_no_public_helper_compiles_legacy _ =
  (* v1 compile and Parse are uninstalled. Remaining public source helpers
     must still refuse legacy input. *)
  List.iter
    (fun (label, source) -> assert_public_routes_refuse ~label source)
    [ "helper-v1-accept", v1_line_accept;
      "helper-v1-require-tx", v1_require_tx;
      "helper-v1-require-eq", v1_require_eq ]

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

let rec collect_install_tree_paths path =
  (* Lane 88 r26: lstat so a dangling install symlink (stale
     [_build/install] tree) is censused instead of raising ENOENT; a
     stale tree still fails the stem assertions below — the gate builds
     [@install] before [@runtest]. *)
  let paths = ref [ path ] in
  (match
     (try Some (Unix.lstat path) with Unix.Unix_error _ -> None)
   with
  | Some { st_kind = S_DIR; _ } -> (
      match (try Some (Sys.readdir path) with Sys_error _ -> None) with
      | None -> ()
      | Some names ->
          Array.iter
            (fun name ->
              if name <> "." && name <> ".." then
                paths :=
                  collect_install_tree_paths (path // name) @ !paths)
            names)
  | _ -> ());
  !paths

let artifact_stem path =
  let name = basename_ci (Filename.basename path) in
  match String.index_opt name '.' with
  | None -> name
  | Some index -> String.sub name 0 index

let retired_install_stems =
  [ "parse"; "smoke"; "parse_rd"; "parse_rd_core"; "parse_rd_diag";
    "residual_sc_surface"; "vesting_portfolio";
    "canonical_v2"; "recovery_vault"; "surface_bridge"; "surface_resolve";
    "v2_teaching";
    "cabol_pascard__parse"; "cabol_pascard__smoke";
    "cabol_pascard__parse_rd"; "cabol_pascard__parse_rd_core";
    "cabol_pascard__parse_rd_diag";
    "cabol_pascard__residual_sc_surface";
    "cabol_pascard__vesting_portfolio";
    "cabol_pascard__canonical_v2"; "cabol_pascard__recovery_vault";
    "cabol_pascard__surface_bridge"; "cabol_pascard__surface_resolve";
    "cabol_pascard__v2_teaching" ]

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
      "cabol_pascard__Smoke.cmi"; "cabol_pascard__Parse.cmi"; "parse.cmi";
      "cabol_pascard__Parser.cmi"; "cabol_pascard__Lexer.cmi";
      "cabol_pascard__Vesting_portfolio.cmi";
      "cabol_pascard__Canonical_v2.cmi";
      "cabol_pascard__Recovery_vault.cmi";
      "cabol_pascard__Surface_bridge.cmi";
      "cabol_pascard__Surface_resolve.cmi";
      "cabol_pascard__V2_teaching.cmi" ];
  let recursive_hits =
    collect_install_tree_paths install_pascard_lib
    |> List.filter (fun path -> List.mem (artifact_stem path) retired_install_stems)
    |> List.sort String.compare
  in
  assert_equal
    ~msg:
      (Printf.sprintf
         "installed tree, including .private, must contain no retired FC05/v1 parser/compiler artifacts; hits=%s"
         (String.concat "; " recursive_hits))
    [] recursive_hits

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
       && contains ~needle:"?surface_version:surface_version" text));
  assert_bool "installed facade must not export compile_source_v1"
    (not (contains ~needle:"compile_source_v1" text));
  assert_bool "installed facade must not export compile_file_v1"
    (not (contains ~needle:"compile_file_v1" text));
  assert_bool "installed facade must not export compile_surface_claim_when"
    (not (contains ~needle:"compile_surface_claim_when" text));
  assert_bool "installed facade must not export eval_surface_claim_when"
    (not (contains ~needle:"eval_surface_claim_when" text));
  assert_bool "installed facade must not export module Parse"
    (not (contains ~needle:"module Parse" text));
  (* Lane 88 r22: the older-route modules are gone from the install tree. *)
  List.iter
    (fun unit ->
      assert_bool
        ("installed public dir must not contain " ^ unit)
        (not (public_install_has unit)))
    [ "cabol_pascard__Canonical_v2.cmi"; "cabol_pascard__Recovery_vault.cmi";
      "cabol_pascard__Surface_bridge.cmi";
      "cabol_pascard__Surface_resolve.cmi"; "cabol_pascard__V2_teaching.cmi" ];
  assert_bool "installed surface_bridge.mli absent"
    (not (Sys.file_exists (install_pascard_lib // "surface_bridge.mli")));
  assert_bool "installed facade must not export module Canonical_v2"
    (not (contains ~needle:"module Canonical_v2" text))

let assert_installed_probe_fails ~label ~compiler ~needles probe =
  let ext = if String.equal compiler "ocamlopt" then ".cmx" else ".cmo" in
  let out = Filename.temp_file ("retired_probe_" ^ label ^ "_") ext in
  let obj = Filename.remove_extension out ^ ".o" in
  let cmi = Filename.remove_extension out ^ ".cmi" in
  Fun.protect
    ~finally:(fun () -> List.iter remove_path [ out; obj; cmi ])
    (fun () ->
      let cmd =
        Printf.sprintf
          "OCAMLPATH=%s:%s ocamlfind %s -package cabol.pascard -c -o %s %s"
          (quote install_root) (quote (findlib_path ())) compiler (quote out)
          (quote probe)
      in
      let status, stdout, stderr = run_capture cmd in
      assert_bool
        (Printf.sprintf
           "%s %s probe must fail to compile\nstdout=%s\nstderr=%s" compiler
           label stdout stderr)
        (status <> 0);
      assert_bool
        (Printf.sprintf "%s %s probe names a retired identifier" compiler label)
        (List.exists (fun needle -> contains ~needle stderr) needles))

let private_client_failure ~label ~compiler ~needles probe =
  let mode = if String.equal compiler "ocamlopt" then "native" else "byte" in
  with_temp_dir ("private_" ^ label ^ "_" ^ mode) (fun temp_dir ->
      let staged_source = temp_dir // "client.ml" in
      let executable = temp_dir // ("client." ^ mode) in
      write_text staged_source (read_text probe);
      let cmd =
        Printf.sprintf
          "cd %s && OCAMLPATH=%s:%s ocamlfind %s -package cabol.pascard -I %s -linkpkg -o %s %s"
          (quote temp_dir) (quote install_root) (quote (findlib_path ()))
          compiler (quote (install_pascard_lib // ".private"))
          (quote executable) (quote staged_source)
      in
      let status, stdout, stderr = run_capture cmd in
      if status = 0 then
        Some
          (Printf.sprintf
             "%s %s unexpectedly compiled and linked with explicit .private -I\ncommand=%s\nstdout=%s\nstderr=%s"
             compiler label cmd stdout stderr)
      else if List.exists (fun needle -> contains ~needle stderr) needles then
        None
      else
        Some
          (Printf.sprintf
             "%s %s failed for the wrong reason; expected a retired unit/value in stderr\ncommand=%s\nstdout=%s\nstderr=%s"
             compiler label cmd stdout stderr))

let test_retired_symbol_probe_fails_to_compile _ =
  skip_if
    (not (Sys.file_exists (install_pascard_lib // "cabol_pascard.cmi")))
    "dune build @install has not produced lib/cabol/pascard";
  let surface_probe =
    project_root // "test" // "pascard" // "retired_installed_symbols_probe.ml"
  in
  let v1_parse_probe =
    project_root // "test" // "pascard"
    // "retired_v1_parse_installed_probe.ml"
  in
  let public_legacy_probe =
    project_root // "test" // "pascard"
    // "retired_public_legacy_cmi_probe.ml"
  in
  let parse_fc05_probe =
    project_root // "test" // "pascard"
    // "retired_parse_fc05_recovery_probe.ml"
  in
  let ast_equality_probe =
    project_root // "test" // "pascard"
    // "retired_pascard_ast_type_equality_probe.ml"
  in
  let host_ir_probe =
    project_root // "test" // "pascard"
    // "retired_host_ir_compile_probe.ml"
  in
  assert_bool "surface probe source present" (Sys.file_exists surface_probe);
  assert_bool "v1/Parse probe source present" (Sys.file_exists v1_parse_probe);
  assert_bool "public legacy CMI probe source present"
    (Sys.file_exists public_legacy_probe);
  assert_bool "parse_fc05_recovery probe source present"
    (Sys.file_exists parse_fc05_probe);
  assert_bool "Pascard.Ast type-equality probe source present"
    (Sys.file_exists ast_equality_probe);
  assert_bool "host-IR compile probe source present"
    (Sys.file_exists host_ir_probe);
  let surface_needles =
    [ "surface_version"; "Parse_rd"; "V1"; "Unbound" ]
  in
  let v1_parse_needles =
    [ "compile_source_v1"; "compile_file_v1"; "Parse"; "Unbound";
      "compile_surface_claim_when"; "eval_surface_claim_when" ]
  in
  let public_legacy_needles =
    [ "of_string"; "Vesting_portfolio"; "Parser"; "Lexer"; "Unbound";
      "compile_source_v1"; "Parse" ]
  in
  (* Lane 88 r22 DO(2): the Surface_bridge unit is gone, so the
     parse_fc05_recovery probe fails with "Unbound module
     Cabol_pascard.Surface_bridge" (was "Unbound value ...parse_fc05_recovery"). *)
  let parse_fc05_needles = [ "Surface_bridge"; "Unbound module" ] in
  let ast_equality_needles =
    [ "Pascard.Ast"; "Cabol_pascard.Ast"; "This expression has type" ]
  in
  (* Lane 88 r26: the retired host-IR entries (Ast/Lower/Pretty/
     Script_record/Datum_bound and compile_program entries) must not link. *)
  let host_ir_needles =
    [ "Pascard.Ast"; "compile_program"; "Lower"; "Script_record";
      "Datum_bound"; "Pretty"; "Unbound" ]
  in
  List.iter
    (fun compiler ->
      assert_installed_probe_fails ~label:"surface" ~compiler
        ~needles:surface_needles surface_probe;
      assert_installed_probe_fails ~label:"v1_parse" ~compiler
        ~needles:v1_parse_needles v1_parse_probe;
      assert_installed_probe_fails ~label:"public_legacy" ~compiler
        ~needles:public_legacy_needles public_legacy_probe;
      assert_installed_probe_fails ~label:"parse_fc05_recovery" ~compiler
        ~needles:parse_fc05_needles parse_fc05_probe;
      assert_installed_probe_fails ~label:"pascard_ast_type_equality" ~compiler
        ~needles:ast_equality_needles ast_equality_probe;
      assert_installed_probe_fails ~label:"host_ir_compile" ~compiler
        ~needles:host_ir_needles host_ir_probe)
    [ "ocamlc"; "ocamlopt" ]

let test_private_retired_clients_cannot_compile_or_link _ =
  skip_if
    (not (Sys.file_exists (install_pascard_lib // "cabol_pascard.cmi")))
    "dune build @install has not produced lib/cabol/pascard";
  let probes =
    [ ("parse_fc05", "retired_private_parse_fc05_client.ml",
       [ "Cabol_pascard__Parse"; "parse_fc05_recovery"; "Unbound" ]);
      ("smoke_v1", "retired_private_smoke_v1_client.ml",
       [ "Cabol_pascard__Smoke"; "compile_source_v1"; "Unbound" ]);
      ("parse_rd", "retired_private_parse_rd_client.ml",
       [ "Cabol_pascard__Parse_rd"; "Unbound" ]);
      ("parse_rd_diag", "retired_private_parse_rd_diag_client.ml",
       [ "Cabol_pascard__Parse_rd_diag"; "Unbound" ]);
      (* Lane 88 r26: the Menhir chain and the retired host-IR entries
         left the installed library (public and .private). *)
      ("menhir", "retired_private_menhir_probe.ml",
       [ "Cabol_pascard__Parse_checked"; "Cabol_pascard__Lexer"; "Unbound" ]);
      ("product_compile", "retired_private_product_compile_probe.ml",
       [ "compile_program_with_source_located"; "compile_program";
         "Unbound" ]) ]
  in
  let failures =
    List.concat_map
      (fun compiler ->
        List.filter_map
          (fun (label, basename, needles) ->
            let probe = project_root // "test" // "pascard" // basename in
            if not (Sys.file_exists probe) then
              Some (label ^ " private probe source is missing: " ^ probe)
            else private_client_failure ~label ~compiler ~needles probe)
          probes)
      [ "ocamlc"; "ocamlopt" ]
  in
  assert_equal
    ~msg:
      ("all bytecode/native private clients must fail to compile or link:\n"
      ^ String.concat "\n---\n" failures)
    [] failures

(* —— D. Purpose ledger —— *)

(** Lane 88 r22: an older-route accept source retires at the product
    route — no artifact, exactly the single located retirement
    diagnostic. *)
let assert_product_retires ~label source =
  let outcome = P.compile_source source in
  assert_equal ~msg:(label ^ ": no artifacts") None
    outcome.Compile.artifacts;
  let errors =
    List.filter
      (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
      outcome.Compile.diagnostics
  in
  assert_equal ~msg:(label ^ ": exactly one Error") ~printer:string_of_int 1
    (List.length errors);
  assert_equal ~msg:(label ^ ": the retirement diagnostic")
    ~printer:(fun s -> s) "PASC-SURFACE-RETIRED"
    (List.hd errors).Diag.code

let test_enrolled_routes_exist _ =
  List.iter
    (fun route ->
      assert_bool (route.id ^ " source exists") (Sys.file_exists (abs route.rel)))
    enrolled_routes;
  assert_equal ~msg:"ten enrolled PasCard L4 routes" ~printer:string_of_int 10
    (List.length enrolled_routes)

let test_six_purpose_scriptinfo_accepts_selected_and_rejects_others _ =
  (* Lane 88 r22: the six canonical purpose shapes retire at the
     product route. The purpose matrix now lives on the locked route
     (see the enrolled-purpose test below). *)
  List.iter
    (fun (label, source) ->
      assert_product_retires ~label source)
    [ "spending-accept", spending_accept_source;
      "minting-accept", minting_accept_source;
      "rewarding-accept", rewarding_source;
      "certifying-accept", certifying_accept_source;
      "voting-accept", voting_accept_source;
      "proposing-accept", proposing_accept_source ]

(* Lane 88 r22 DO(2): the canonical/menhir payload-gate accept shapes
   asserted retirement through the deleted Canonical_v2/Menhir route
   legs; those legs went with the older-route cluster. Retirement of
   the v1 line DSL and the canonical v2 shape stays pinned by
   [test_public_route_retires_legacy_and_canonical_v2] below, and
   purpose-gated evaluation lives on the locked route. *)

let test_enrolled_purpose_accepts_selected_and_rejects_others _ =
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

(* FAM-2 (user decision 2026-11-03): the fixed signer is a declared const
   spelling the family frozen ben key. *)
let fc01_canonical_v2 =
  {|program CanonicalClaimV2;
params Context
const ben: PaymentKeyHash = "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b";
begin
  require Context.Tx.SignedBy(ben);
  accept
end.
|}

let test_public_route_retires_legacy_and_canonical_v2 _ =
  (* Lane 88 r22 pass-2: the internal Canonical_v2 legs went with the
     retired route. Both the v1 line DSL and the canonical v2 shape
     retire at the product route (the v1 line shape is also pinned by
     test_legacy_line_dsl_cannot_compile above). Lane 88 r22 DO(2):
     the Recovery_vault refusal leg went with the deleted product vault
     module; the v1 refusal above pins the same verdict. *)
  assert_product_retires ~label:"v1 line DSL retires" v1_require_tx;
  assert_product_retires ~label:"canonical v2 retires" fc01_canonical_v2

(* Lane 88 r22 DO(2): the Recovery_vault adapter tests went with the
   deleted product vault module. The adapter shape retires at the
   product route (pinned by
   [test_public_route_retires_legacy_and_canonical_v2]); the sealed
   FC05 recovery behavior stays covered by the legacy-regression vault
   path, not the product API. *)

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
  let purpose_list_printer purposes =
    String.concat "," (List.map Purpose.purpose_to_string purposes)
  in
  let claim_printer = function
    | P.Route_capability.Enforced purpose ->
        "Enforced " ^ Purpose.purpose_to_string purpose
  in
  List.iter2
    (fun expected actual ->
      assert_equal ~msg:(expected.id ^ " id") expected.id
        actual.P.Route_capability.id;
      assert_equal ~msg:(expected.id ^ " rel_source") expected.rel
        actual.P.Route_capability.rel_source;
      assert_equal ~msg:(expected.id ^ " required_purpose") expected.required
        actual.P.Route_capability.required_purpose;
      assert_equal ~msg:(expected.id ^ " parsed_purposes")
        ~printer:purpose_list_printer expected.parsed_purposes
        actual.P.Route_capability.parsed_purposes;
      assert_equal ~msg:(expected.id ^ " claim") ~printer:claim_printer
        expected.claim actual.P.Route_capability.claim)
    enrolled_routes P.Route_capability.enrolled

(* —— E. Product examples still compile on the singular v2 route —— *)

(* Lane 88 r22 DO(2): the DEF-H-09 hex-pkh vault specialization test
   went with the deleted product Recovery_vault module. *)

let test_product_examples_compile_file _ =
  List.iter
    (fun name ->
      let path = project_root // "examples" // "pascard" // name in
      ignore (compile_ok ~label:name path))
    product_examples

(* Public installed compilation units after the approved route-consolidation
   removals relative to 62e52606b: Parse, Lexer, Parser, and Vesting_portfolio
   CMIs are gone. No Surface_bridge_impl and no new public parse API.
   Lane 88 r22 DO(2): the older-route cluster (Canonical_v2,
   Recovery_vault, Surface_bridge, Surface_resolve, V2_teaching) is
   deleted, so the re-approved base drops those five CMIs; the sealed
   FC05 recovery vocabulary lives on only in the test-only
   legacy-regression library, which is not installed.
   Lane 88 r26 DO(1): the retired host-IR surface left the installed
   library (Menhir chain, Ast/Lower, Pretty, host eval/codec, Bound_coll,
   Assign, Script_record, Datum_bound, Family_fc_residual), so the
   re-approved base drops those ten CMIs as well; the retired units live
   on only in the test-only pascard_legacy_regression library.
   The two additive Midnight parser and checker CMIs are an approved
   public source API, not a Cardano parse route.
   Phase 4 prep: the merged 5-frontend Map/privacy parity work installs
   five more public Midnight CMIs (bounded-vector, map syntax/checker,
   privacy syntax/checker; src/pascard/dune modules stanza, merged via
   5b8425916 from fc199f2b3/896b5e728). They are recorded here exactly;
   the inventory assertion stays an exact equality. *)
let approved_public_cmi_basenames =
  [
    "cabol_pascard.cmi";
    "cabol_pascard__flagship_envelope.cmi";
    "cabol_pascard__midnight_bounded_vector.cmi";
    "cabol_pascard__midnight_check.cmi";
    "cabol_pascard__midnight_map_check.cmi";
    "cabol_pascard__midnight_map_syntax.cmi";
    "cabol_pascard__midnight_privacy_check.cmi";
    "cabol_pascard__midnight_privacy_syntax.cmi";
    "cabol_pascard__midnight_syntax.cmi";
    "cabol_pascard__pascard.cmi";
    "cabol_pascard__pascore.cmi";
    "cabol_pascard__residual_sc.cmi";
    "cabol_pascard__surface_ast.cmi";
  ]

let test_installed_cmi_inventory_against_approved_base _ =
  skip_if
    (not (Sys.file_exists (install_pascard_lib // "cabol_pascard.cmi")))
    "dune build @install has not produced lib/cabol/pascard";
  let installed =
    public_install_entries ()
    |> List.filter (fun name -> Filename.check_suffix (basename_ci name) ".cmi")
    |> List.map basename_ci
    |> List.sort String.compare
  in
  let approved = List.sort String.compare approved_public_cmi_basenames in
  assert_equal
    ~msg:
      (Printf.sprintf
         "installed CMI inventory must match 62e52606b minus approved removals\n\
          installed=%s\n\
          approved=%s"
         (String.concat "," installed) (String.concat "," approved))
    approved installed;
  let facade = read_text (installed_facade_mli ()) in
  (* Lane 88 r26: the Ast signature left the installed facade with the
     retired host-IR surface (test-only library now, not installed). *)
  assert_bool "facade drops the copied Ast signature"
    (not (contains ~needle:"module Ast : sig" facade));
  assert_bool "facade must not use module Ast = Ast"
    (not (contains ~needle:"module Ast = Ast" facade));
  (* Lane 88 r22 DO(2): the older-route bridge unit is gone from the
     install tree; the sealed FC05 vocabulary lives only in the
     non-installed legacy-regression library. *)
  assert_bool "installed surface_bridge.mli absent"
    (not (Sys.file_exists (install_pascard_lib // "surface_bridge.mli")));
  assert_bool "installed surface_resolve.mli absent"
    (not (Sys.file_exists (install_pascard_lib // "surface_resolve.mli")));
  assert_bool "installed canonical_v2.mli absent"
    (not (Sys.file_exists (install_pascard_lib // "canonical_v2.mli")));
  assert_bool "installed recovery_vault.mli absent"
    (not (Sys.file_exists (install_pascard_lib // "recovery_vault.mli")));
  assert_bool "installed v2_teaching.mli absent"
    (not (Sys.file_exists (install_pascard_lib // "v2_teaching.mli")));
  List.iter
    (fun name ->
      assert_bool ("installed Midnight interface is present: " ^ name)
        (Sys.file_exists (install_pascard_lib // name)))
    [ "midnight_syntax.mli"; "midnight_check.mli" ]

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
         "no_public_helper_compiles_legacy"
         >:: test_no_public_helper_compiles_legacy;
         "legacy_archive_cannot_compile" >:: test_legacy_archive_cannot_compile;
         "malformed_v2_cannot_escape" >:: test_malformed_v2_cannot_escape;
         "cli_rejects_retired_flags" >:: test_cli_rejects_retired_flags;
         "cli_refuses_legacy_and_writes_nothing"
         >:: test_cli_refuses_legacy_and_writes_nothing;
         "cli_compiles_product_examples_without_version_flags"
         >:: test_cli_compiles_product_examples_without_version_flags;
         "retired_units_not_installed" >:: test_retired_units_not_installed;
         "installed_cmi_inventory_against_approved_base"
         >:: test_installed_cmi_inventory_against_approved_base;
         "facade_cmi_has_no_surface_version"
         >:: test_facade_cmi_has_no_surface_version;
         "retired_symbol_probe_fails_to_compile"
         >:: test_retired_symbol_probe_fails_to_compile;
         "private_retired_clients_cannot_compile_or_link"
         >:: test_private_retired_clients_cannot_compile_or_link;
         "enrolled_routes_exist" >:: test_enrolled_routes_exist;
         "six_purpose_scriptinfo_accepts_selected_and_rejects_others"
         >:: test_six_purpose_scriptinfo_accepts_selected_and_rejects_others;
         "enrolled_purpose_accepts_selected_and_rejects_others"
         >:: test_enrolled_purpose_accepts_selected_and_rejects_others;
         "public_route_retires_legacy_and_canonical_v2"
         >:: test_public_route_retires_legacy_and_canonical_v2;
         "capability_ledger_is_exported" >:: test_capability_ledger_is_exported;
         "product_examples_compile_file" >:: test_product_examples_compile_file;
         "public_compile_source_and_file_agree_on_fc00"
         >:: test_public_compile_source_and_file_agree_on_fc00 ]

let () = run_test_tt_main suite
