(* Approved post-L4 PasCard follow-up (FAM-1 forward surface):
   - shared_signer binds the exact PaymentKeyHash to the readable [ben] name
     through the locked FAM-2 typed constructor [PaymentKeyHash('hex')];
   - the public compile profile publishes five artifacts as one transaction. *)

open OUnit2

module Arts = Cabol_backend.Backend_artifacts
module Eval = Cabol_backend.Eval_reference
module Fx = Cabol_kernel.Sc_fixture
module Atomic = Pascard_cli_support.Cli_atomic_publish

let project_root =
  let rec loop directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then directory
    else
      let parent = Filename.dirname directory in
      if parent = directory then failwith "could not find project root"
      else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

let shared_signer_path =
  Filename.concat project_root "examples/pascard/shared_signer.pascard"

let fc00_path =
  Filename.concat project_root
    "examples/family/contracts/FC00-always-accept/pascard/port.pascard"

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
    &&
    (String.sub haystack offset needle_length = needle || loop (offset + 1))
  in
  loop 0

(* Lane 88 r28 N3: the public compile profile prints every warning on
   stderr on success (previously it dropped them, including PASC-W001).
   Success stderr is therefore warning-only lines; exit 0 and empty
   stdout are unchanged. *)
let assert_success_stderr_warnings_only context stderr_text =
  let lines =
    String.split_on_char '\n' stderr_text
    |> List.filter (fun line -> String.trim line <> "")
  in
  assert_bool (context ^ ": success stderr carries the N3 warnings")
    (lines <> []);
  List.iter
    (fun line ->
      assert_bool (context ^ ": stderr line is a warning: " ^ line)
        (contains ~needle:"warning:" line))
    lines

let replace_first ~needle ~replacement haystack =
  let needle_length = String.length needle in
  let rec loop offset =
    if offset + needle_length > String.length haystack then haystack
    else if String.sub haystack offset needle_length = needle then
      String.sub haystack 0 offset ^ replacement
      ^ String.sub haystack (offset + needle_length)
          (String.length haystack - offset - needle_length)
    else loop (offset + 1)
  in
  loop 0

let payment_key_hash =
  "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"

let decode_hex value =
  Bytes.init (String.length value / 2) (fun index ->
      Char.chr (int_of_string ("0x" ^ String.sub value (2 * index) 2)))
  |> Bytes.to_string

let spending signatories =
  Fx.to_script_context_data ~signatories ~validity_lower:0
    (Fx.Spending
       { tx_id = "shared-signer";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 0;
         lovelace_have = 0;
         lovelace_need = 0;
         datum_beneficiary = "" })

let test_shared_signer_exact_readable_binding _ =
  let source = read_text shared_signer_path in
  assert_bool "exact PaymentKeyHash is bound to ben"
    (contains ~needle:"ben: PaymentKeyHash =" source);
  assert_bool "key uses the locked typed constructor"
    (contains
       ~needle:(Printf.sprintf "PaymentKeyHash('%s')" payment_key_hash)
       source);
  assert_bool "require remains readable"
    (contains ~needle:"SignedBy(ctx.TxInfo, ben)" source);
  assert_bool "require does not inline the raw key"
    (not (contains ~needle:(Printf.sprintf "SignedBy('%s" payment_key_hash) source));
  let outcome = Cabol_pascard.Pascard.compile_source source in
  assert_bool "shared signer compiles without errors"
    (not
       (Cabol_backend.Diagnostic.has_error
          outcome.Cabol_backend.Compile.diagnostics));
  let artifacts =
    match outcome.Cabol_backend.Compile.artifacts with
    | Some artifacts -> artifacts
    | None -> assert_failure "shared signer compile produced no artifacts"
  in
  assert_equal ~msg:"shared signer is a residual contract"
    (Some Arts.Residual) artifacts.Arts.residual_mode;
  assert_bool "the bound key accepts"
    (Eval.is_unit_success
       (Eval.evaluate_validator_with_data artifacts
          (spending [ decode_hex payment_key_hash ])));
  assert_bool "a missing signer rejects"
    (Eval.is_failure
       (Eval.evaluate_validator_with_data artifacts (spending [])))

type paths = {
  pretty : string;
  compact : string;
  source_map : string;
  fingerprint : string;
  blueprint : string;
  stdout : string;
  stderr : string;
}

let paths root =
  { pretty = Filename.concat root "out.uplc";
    compact = Filename.concat root "out.compact.uplc";
    source_map = Filename.concat root "out.uplc.map";
    fingerprint = Filename.concat root "out.fingerprint";
    blueprint = Filename.concat root "out.blueprint";
    stdout = Filename.concat root "stdout";
    stderr = Filename.concat root "stderr" }

let artifact_paths paths =
  [ paths.pretty; paths.compact; paths.source_map; paths.fingerprint;
    paths.blueprint ]

let remove_path path =
  if Sys.file_exists path then
    if Sys.is_directory path then Unix.rmdir path else Sys.remove path

let with_temp_dir label f =
  let path = Filename.temp_file ("pascard_" ^ label ^ "_") "" in
  Sys.remove path;
  Unix.mkdir path 0o700;
  Fun.protect
    ~finally:(fun () ->
      Array.iter
        (fun name -> remove_path (Filename.concat path name))
        (Sys.readdir path);
      Unix.rmdir path)
    (fun () -> f path)

let quote = Filename.quote

let run_compile ~source paths =
  let command =
    Printf.sprintf
      "%s compile --family-diagnostic --source %s --out %s --compact-out %s \
       --map %s --fingerprint %s --blueprint %s >%s 2>%s"
      (quote (cli_path ())) (quote source) (quote paths.pretty)
      (quote paths.compact) (quote paths.source_map) (quote paths.fingerprint)
      (quote paths.blueprint) (quote paths.stdout) (quote paths.stderr)
  in
  Sys.command command

let assert_nonempty label path =
  assert_bool (label ^ " exists") (Sys.file_exists path);
  assert_bool (label ^ " is a regular file") (not (Sys.is_directory path));
  assert_bool (label ^ " is nonempty") ((Unix.stat path).Unix.st_size > 0)

let json_file path = Yojson.Safe.from_file path

let test_exact_public_compile_profile _ =
  with_temp_dir "public_positive" (fun root ->
      let output = paths root in
      let status = run_compile ~source:fc00_path output in
      assert_equal ~printer:string_of_int ~msg:(read_text output.stderr) 0 status;
      assert_equal ~msg:"positive stdout is empty" "" (read_text output.stdout);
      assert_success_stderr_warnings_only "positive" (read_text output.stderr);
      List.iter2 assert_nonempty
        [ "pretty"; "compact"; "map"; "fingerprint"; "blueprint" ]
        (artifact_paths output);
      assert_bool "pretty and compact have distinct renderings"
        (read_text output.pretty <> read_text output.compact);
      let fingerprint = String.trim (read_text output.fingerprint) in
      assert_bool "fingerprint is nonempty" (fingerprint <> "");
      match json_file output.blueprint with
      | `Assoc fields ->
          assert_equal ~msg:"blueprint fingerprint" (Some (`String fingerprint))
            (List.assoc_opt "buildFingerprint" fields);
          assert_equal ~msg:"blueprint is not a stub" (Some (`Bool false))
            (List.assoc_opt "pascardStub" fields);
          (match List.assoc_opt "validators" fields with
          | Some (`List [ `Assoc validator ]) -> (
              match List.assoc_opt "compiledCode" validator with
              | Some (`String compiled) ->
                  assert_bool "compiledCode is nonempty" (compiled <> "")
              | _ -> assert_failure "blueprint compiledCode is absent")
          | _ -> assert_failure "blueprint must contain one validator")
      | _ -> assert_failure "blueprint root must be an object")

let test_invalid_public_compile_is_closed_and_leaves_no_artifacts _ =
  with_temp_dir "public_invalid" (fun root ->
      let output = paths root in
      let invalid_source = Filename.concat root "invalid.pascard" in
      (* Locked-surface syntax error (unlexable garbage such as "@@@"
         never reaches the locked parser: the chooser retires it). *)
      write_text invalid_source
        (replace_first ~needle:"accept" ~replacement:"acceptt"
           (read_text fc00_path));
      let status = run_compile ~source:invalid_source output in
      assert_equal ~printer:string_of_int ~msg:"invalid exit" 2 status;
      assert_equal ~msg:"invalid stdout is empty" "" (read_text output.stdout);
      List.iter
        (fun path ->
          assert_bool ("invalid route did not publish " ^ path)
            (not (Sys.file_exists path)))
        (artifact_paths output);
      match Yojson.Safe.from_string (read_text output.stderr) with
      | `Assoc fields ->
          assert_equal ~msg:"closed diagnostic keys"
            [ "code"; "schema"; "span" ]
            (List.map fst fields |> List.sort String.compare);
          assert_equal (Some (`String "cabol.family.diagnostic/v1"))
            (List.assoc_opt "schema" fields);
          assert_equal (Some (`String "PASC-EP-E002"))
            (List.assoc_opt "code" fields)
      | _ -> assert_failure "family diagnostic root must be an object")

let test_public_compile_preflight_preserves_existing_artifacts _ =
  with_temp_dir "public_atomic" (fun root ->
      let output = paths root in
      let old = "old-artifact\n" in
      List.iter (fun path -> write_text path old) (artifact_paths output);
      Sys.remove output.blueprint;
      Unix.mkdir output.blueprint 0o700;
      let status = run_compile ~source:fc00_path output in
      assert_bool "directory destination refuses publication" (status <> 0);
      List.iter
        (fun path -> assert_equal ~msg:("preserved " ^ path) old (read_text path))
        [ output.pretty; output.compact; output.source_map; output.fingerprint ];
      assert_bool "refusing blueprint directory remains a directory"
        (Sys.is_directory output.blueprint);
      let residue =
        Sys.readdir root |> Array.to_list
        |> List.filter (fun name ->
               String.length name >= 14
               && String.sub name 0 14 = "pascard-stage")
      in
      assert_equal ~msg:"no transaction temp residue" [] residue)

let test_publication_rolls_back_mid_transaction_failure _ =
  with_temp_dir "public_rollback" (fun root ->
      let output = paths root in
      let destinations = artifact_paths output in
      let old = "old-artifact\n" in
      List.iter (fun path -> write_text path old) destinations;
      let rename_calls = ref 0 in
      let ops =
        { Atomic.default_ops with
          rename =
            (fun source destination ->
              incr rename_calls;
              (* Five old destinations are backed up first. The seventh
                 rename is the second staged artifact publication. *)
              if !rename_calls = 7 then
                raise (Sys_error "injected second-artifact publish failure")
              else Sys.rename source destination) }
      in
      let result =
        Atomic.publish_text_files_atomically ~ops
          (List.map (fun path -> path, "new-artifact\n") destinations)
      in
      (match result with
      | Error message ->
          assert_bool "injected failure is reported"
            (contains ~needle:"injected second-artifact" message)
      | Ok () -> assert_failure "injected publication failure returned Ok");
      List.iter
        (fun path -> assert_equal ~msg:("rolled back " ^ path) old (read_text path))
        destinations;
      let residue =
        Sys.readdir root |> Array.to_list
        |> List.filter (fun name ->
               contains ~needle:"pascard-stage-" name
               || contains ~needle:"pascard-backup-" name)
      in
      assert_equal ~msg:"rollback removes all transaction residue" [] residue)

let suite =
  "approved-pascard-public-routes"
  >::: [
         "shared signer exact readable binding"
         >:: test_shared_signer_exact_readable_binding;
         "exact public compile profile" >:: test_exact_public_compile_profile;
         "invalid profile is closed and artifact-free"
         >:: test_invalid_public_compile_is_closed_and_leaves_no_artifacts;
         "publication preflight preserves existing artifacts"
         >:: test_public_compile_preflight_preserves_existing_artifacts;
         "mid-publication failure rolls back every artifact"
         >:: test_publication_rolls_back_mid_transaction_failure;
       ]

let () = run_test_tt_main suite
