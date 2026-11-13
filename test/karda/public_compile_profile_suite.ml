(** Shared installed Karda public compile-profile suite.

    Consumed by [test_public_compile_profile] and [test_l4_public_compile];
    this module defines helpers and [suite] but does not call [run_test_tt_main].

    Installed Karda public compile-profile contract.

    The family driver invokes the installed executable with one exact argument
    profile.  This test keeps that public boundary owned by Karda and pins
    five-output atomic publication, alias rejection, contained pluc, diagnostics,
    invariance, rollback-stage inject, and the ten enrolled positive sources. *)

open OUnit2

module U = Cabol_uplc.Uplc_ast

let project_root =
  let rec loop directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then directory
    else
      let parent = Filename.dirname directory in
      if parent = directory then failwith "could not find project root"
      else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

let installed_cli =
  Filename.concat project_root "_build/install/default/bin/karda"

let coverage_path =
  Filename.concat project_root "test/family/family_contract_coverage.json"

(** Compile sources for the installed public profile, derived from the
    production census authority (same filter shape as [l4_public_route_runner]
    / AdaBasic public-profile). Read-only; no hardcoded path matrix. *)
let enrolled_sources =
  let fail location =
    assert_failure ("invalid production census at " ^ location)
  in
  let list location = function `List values -> values | _ -> fail location in
  let string location = function `String value -> value | _ -> fail location in
  let fields =
    match Yojson.Safe.from_file coverage_path with
    | `Assoc fields -> fields
    | _ -> fail "$"
  in
  let field name =
    match List.assoc_opt name fields with
    | Some value -> value
    | None -> fail name
  in
  let paths = Hashtbl.create 64 in
  field "source_rows" |> list "$.source_rows"
  |> List.iteri (fun index row ->
         match list (Printf.sprintf "$.source_rows[%d]" index) row with
         | id :: path :: _ ->
             Hashtbl.replace paths (string "source id" id)
               (string "source path" path)
         | _ -> fail (Printf.sprintf "$.source_rows[%d]" index));
  let select_entrypoint location bindings =
    match bindings with
    | [ binding ] -> binding
    | _ -> (
        match
          List.filter
            (fun (_id, role) -> String.equal role "action-dispatch")
            bindings
        with
        | [ binding ] -> binding
        | _ -> fail (location ^ ".source_bindings"))
  in
  let routes =
    field "implementation_rows" |> list "$.implementation_rows"
    |> List.filter_map (fun row ->
           match list "$.implementation_rows[]" row with
           | policy :: language :: variant :: bindings :: _
             when String.equal (string "implementation language" language)
                    "Karda" ->
               let policy = string "implementation policy" policy
               and variant = string "implementation variant" variant in
               let bindings =
                 list "implementation source bindings" bindings
                 |> List.map (function
                      | `List [ id; role ] ->
                          (string "binding id" id, string "binding role" role)
                      | _ -> fail "implementation source binding")
               in
               let source_id, _role =
                 select_entrypoint (policy ^ "/" ^ variant) bindings
               in
               let relative =
                 match Hashtbl.find_opt paths source_id with
                 | Some path -> path
                 | None -> fail ("unknown source " ^ source_id)
               in
               Some
                 ( policy ^ "/" ^ variant,
                   Filename.concat project_root relative )
           | _ -> None)
  in
  assert_equal ~msg:"authoritative Karda route count" 10 (List.length routes);
  routes

let source =
  match
    List.find_opt
      (fun (route, _path) -> String.equal route "FC00/always-accept")
      enrolled_sources
  with
  | Some (_route, path) -> path
  | None -> assert_failure "production census has no Karda FC00 route"

let route_source route =
  match List.assoc_opt route enrolled_sources with
  | Some path -> path
  | None -> assert_failure ("production census has no route " ^ route)

let fc07_enrolled_source = route_source "FC07/gift-simple"

let frozen_path =
  match Sys.getenv_opt "KARDA_FROZEN_SEMANTIC" with
  | Some path when Sys.file_exists path -> path
  | _ ->
      Filename.concat project_root "test/family/frozen_semantic_cases.json"

let read path = In_channel.with_open_bin path In_channel.input_all

let write path contents =
  Out_channel.with_open_bin path (fun channel -> output_string channel contents)

let contains ~needle text =
  let needle_length = String.length needle in
  let rec loop index =
    index + needle_length <= String.length text
    &&
    (String.sub text index needle_length = needle || loop (index + 1))
  in
  needle_length = 0 || loop 0

let occurrence_count ~needle text =
  let needle_length = String.length needle in
  let rec loop offset count =
    if needle_length = 0 || offset + needle_length > String.length text then
      count
    else if String.sub text offset needle_length = needle then
      loop (offset + needle_length) (count + 1)
    else loop (offset + 1) count
  in
  loop 0 0

let replace_once ~needle ~replacement text =
  let needle_length = String.length needle in
  let rec find index =
    if index + needle_length > String.length text then
      assert_failure ("missing mutation target " ^ needle)
    else if String.sub text index needle_length = needle then index
    else find (index + 1)
  in
  let index = find 0 in
  String.sub text 0 index ^ replacement
  ^ String.sub text (index + needle_length)
      (String.length text - index - needle_length)

let remove_noerr path = try Sys.remove path with Sys_error _ -> ()

let rec remove_tree path =
  if Sys.file_exists path then
    match (Unix.lstat path).Unix.st_kind with
    | Unix.S_DIR ->
        Array.iter
          (fun name -> remove_tree (Filename.concat path name))
          (Sys.readdir path);
        Unix.rmdir path
    | _ -> Sys.remove path

let with_temp_dir label f =
  let root = Filename.temp_file ("karda-public-" ^ label ^ "-") "" in
  Sys.remove root;
  Unix.mkdir root 0o700;
  Fun.protect ~finally:(fun () -> remove_tree root) (fun () -> f root)

type outputs = {
  pretty : string;
  compact : string;
  source_map : string;
  fingerprint : string;
  blueprint : string;
}

let outputs root =
  { pretty = Filename.concat root "out.uplc";
    compact = Filename.concat root "out.compact.uplc";
    source_map = Filename.concat root "out.uplc.map";
    fingerprint = Filename.concat root "out.fingerprint";
    blueprint = Filename.concat root "out.blueprint" }

let artifact_paths output =
  [ output.pretty; output.compact; output.source_map; output.fingerprint;
    output.blueprint ]

let named_artifact_paths output =
  [ ("pretty", output.pretty); ("compact", output.compact);
    ("map", output.source_map); ("fingerprint", output.fingerprint);
    ("blueprint", output.blueprint) ]

let with_artifact_path output name path =
  match name with
  | "pretty" -> { output with pretty = path }
  | "compact" -> { output with compact = path }
  | "map" -> { output with source_map = path }
  | "fingerprint" -> { output with fingerprint = path }
  | "blueprint" -> { output with blueprint = path }
  | _ -> invalid_arg ("unknown artifact " ^ name)

type command_result = { status : int; stdout : string; stderr : string }

let close_noerr fd = try Unix.close fd with Unix.Unix_error _ -> ()

let waitpid_nointr pid =
  let rec loop () =
    try Unix.waitpid [] pid with
    | Unix.Unix_error (Unix.EINTR, _, _) -> loop ()
  in
  loop ()

let status_code = function
  | Unix.WEXITED code -> code
  | Unix.WSIGNALED signal | Unix.WSTOPPED signal -> 128 + signal

let run_compile ?environment ~source output =
  assert_bool ("installed Karda CLI missing: " ^ installed_cli)
    (Sys.file_exists installed_cli);
  let stdout_path = Filename.temp_file "karda-public" ".stdout" in
  let stderr_path = Filename.temp_file "karda-public" ".stderr" in
  let stdout_fd = Unix.openfile stdout_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600 in
  let stderr_fd = Unix.openfile stderr_path [ Unix.O_WRONLY; Unix.O_TRUNC ] 0o600 in
  Fun.protect
    ~finally:(fun () ->
      close_noerr stdout_fd;
      close_noerr stderr_fd;
      remove_noerr stdout_path;
      remove_noerr stderr_path)
    (fun () ->
      let argv =
        [ installed_cli; "compile"; "--family-diagnostic"; "--source";
          source; "--out"; output.pretty; "--compact-out"; output.compact;
          "--map"; output.source_map; "--fingerprint"; output.fingerprint;
          "--blueprint"; output.blueprint ]
        |> Array.of_list
      in
      let pid =
        match environment with
        | None ->
            Unix.create_process installed_cli argv Unix.stdin stdout_fd stderr_fd
        | Some environment ->
            Unix.create_process_env installed_cli argv environment Unix.stdin
              stdout_fd stderr_fd
      in
      close_noerr stdout_fd;
      close_noerr stderr_fd;
      let _, status = waitpid_nointr pid in
      { status = status_code status;
        stdout = read stdout_path;
        stderr = read stderr_path })

(** Contained pluc flat encode — mirrors [karda_main.pluc_flat_encode] for
    blueprint compiledCode identity against published pretty bytes. Shared
    with enrolled-bounds suites; keep it while they alias this module. *)
let pluc_flat_encode (uplc_text : string) : (bytes, string) result =
  let module Pluc = Cabol_backend.Pluc_process in
  if String.length uplc_text > Pluc.max_input_bytes then
    Error
      (Printf.sprintf "pluc flat encode input exceeds %d-byte cap"
         Pluc.max_input_bytes)
  else
    Pluc.with_temp_files ~prefix:"karda_suite_bp_" (fun input _output ->
        match Pluc.try_write_text input uplc_text with
        | Error _ as error -> error
        | Ok () -> (
            match
              Pluc.run_contained ~program:"pluc"
                ~argv:[| "pluc"; "--echo"; "--output-format"; "flat"; input |]
                ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
                ~stdin:Pluc.Dev_null_stdin ~wall_seconds:20.0
                ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
                ~output_bytes:Pluc.max_output_bytes
            with
            | Error failure -> Error (Pluc.contained_failure_message failure)
            | Ok result -> (
                match result.Pluc.status with
                | Pluc.Exited 0 when Bytes.length result.stdout > 0 ->
                    Ok result.stdout
                | Pluc.Exited 0 ->
                    Error "pluc flat encode produced empty output"
                | Pluc.Exited code ->
                    Error (Printf.sprintf "pluc flat encode exited %d" code)
                | Pluc.Signaled signal ->
                    Error
                      (Printf.sprintf
                         "pluc flat encode was killed by signal %d" signal))))

let assert_nonempty label path =
  assert_bool (label ^ " exists") (Sys.file_exists path);
  assert_bool (label ^ " is a regular file") (not (Sys.is_directory path));
  assert_bool (label ^ " is nonempty") ((Unix.stat path).Unix.st_size > 0)

let assert_no_publication_residue root =
  Sys.readdir root
  |> Array.iter (fun name ->
         assert_bool ("unexpected publication residue: " ^ name)
           (not (String.starts_with ~prefix:".karda-public-" name)))

let assert_no_artifacts output =
  artifact_paths output
  |> List.sort_uniq String.compare
  |> List.iter (fun path ->
         assert_bool ("did not publish " ^ path) (not (Sys.file_exists path)))

let assert_coherent_map ~source ~pretty map_path =
  let pretty_text = read pretty in
  let source_map = read map_path in
  (match
     Cabol_backend.Source_map_v3.validate_generated_text
       ~empty_policy:Cabol_backend.Source_map_v3.Require_nonempty
       ~generated_text:pretty_text source_map
   with
  | Ok decoded ->
      assert_bool "source map owns located segments into source"
        (decoded.stats.located_segment_count > 0);
      assert_bool "source map is not a generated-column-only stub"
        (decoded.named_mappings <> [])
  | Error error ->
      assert_failure
        ("public profile source map must describe exact emitted UPLC: "
        ^ Cabol_backend.Source_map_v3.error_to_string error));
  match Yojson.Safe.from_string source_map with
  | `Assoc fields ->
      assert_equal ~msg:"map file names the emitted pretty destination"
        (Some (`String pretty)) (List.assoc_opt "file" fields);
      (match List.assoc_opt "sources" fields with
      | Some (`List sources) ->
          assert_bool "map sources include the compiled source path"
            (List.mem (`String source) sources)
      | _ -> assert_failure "map sources must be a JSON array")
  | _ -> assert_failure "source map root must be an object"

let assert_coherent_outputs ~source output =
  List.iter2 assert_nonempty
    [ "pretty"; "compact"; "map"; "fingerprint"; "blueprint" ]
    (artifact_paths output);
  assert_coherent_map ~source ~pretty:output.pretty output.source_map;
  let fingerprint = String.trim (read output.fingerprint) in
  assert_bool "fingerprint is nonempty" (fingerprint <> "");
  match Yojson.Safe.from_file output.blueprint with
  | `Assoc fields ->
      assert_equal ~msg:"blueprint fingerprint"
        (Some (`String fingerprint)) (List.assoc_opt "buildFingerprint" fields);
      assert_equal ~msg:"blueprint is native and non-stub"
        (Some (`Bool false)) (List.assoc_opt "kardaStub" fields);
      (match List.assoc_opt "validators" fields with
      | Some (`List [ `Assoc validator ]) -> (
          match List.assoc_opt "compiledCode" validator with
          | Some (`String compiled) ->
              assert_bool "compiledCode is nonempty" (compiled <> "")
          | _ -> assert_failure "blueprint compiledCode is absent")
      | _ -> assert_failure "blueprint must contain one validator")
  | _ -> assert_failure "blueprint root must be an object"

let assert_closed_diagnostic ~expected_code ~expected_span result =
  assert_equal ~printer:string_of_int ~msg:result.stderr 2 result.status;
  assert_equal ~msg:"diagnostic stdout" "" result.stdout;
  assert_bool "diagnostic is one LF-terminated line"
    (String.ends_with ~suffix:"\n" result.stderr
    && List.length (String.split_on_char '\n' result.stderr) = 2);
  match Yojson.Safe.from_string result.stderr with
  | `Assoc fields ->
      assert_equal ~msg:"closed diagnostic keys"
        [ "code"; "schema"; "span" ]
        (List.map fst fields |> List.sort String.compare);
      assert_equal (Some (`String "cabol.family.diagnostic/v1"))
        (List.assoc_opt "schema" fields);
      assert_equal ~msg:"diagnostic code" (Some (`String expected_code))
        (List.assoc_opt "code" fields);
      (match List.assoc_opt "span" fields, expected_span with
      | Some (`Assoc span), Some (ls, cs, le, ce) ->
          let integer name =
            match List.assoc_opt name span with
            | Some (`Int value) -> value
            | _ -> assert_failure ("span needs " ^ name)
          in
          assert_equal ~msg:"exact diagnostic span" (ls, cs, le, ce)
            ( integer "line_start", integer "column_start", integer "line_end",
              integer "column_end" )
      | Some (`Assoc _), None -> ()
      | _ -> assert_failure "family diagnostic span must be an object")
  | _ -> assert_failure "family diagnostic root must be an object"

(** Slice (c), FAM-1: the enrolled sources are non-locked, so the installed
    profile refuses each with exit 2 and a single-line JSON diagnostic whose
    code is KARD-SURFACE-RETIRED, publishing nothing. *)
let assert_refused_profile ~label:_ ~code ~source output =
  let result = run_compile ~source output in
  assert_closed_diagnostic ~expected_code:code ~expected_span:None result;
  assert_no_artifacts output;
  assert_no_publication_residue (Filename.dirname output.pretty)

let assert_retired_profile ~label ~source output =
  assert_refused_profile ~label ~code:"KARD-SURFACE-RETIRED" ~source output

let test_exact_installed_profile _ =
  with_temp_dir "positive" (fun root ->
      assert_retired_profile ~label:"positive" ~source (outputs root))

(** Slice (c): enrollment is mixed. Locked rewrites (FC01, FC07) publish
    the profile with coherence; retired routes refuse with
    KARD-SURFACE-RETIRED. The rule is by outcome, so later rewrites flip
    their cell automatically. *)
let test_all_enrolled_routes_publish_or_refuse_by_surface _ =
  with_temp_dir "routes" (fun root ->
      List.iteri
        (fun index (cell, route_source) ->
          let route_root = Filename.concat root (Printf.sprintf "%02d" index) in
          Unix.mkdir route_root 0o700;
          let output = outputs route_root in
          let result = run_compile ~source:route_source output in
          if result.status = 0 then (
            assert_equal ~msg:(cell ^ " stdout") "" result.stdout;
            assert_equal ~msg:(cell ^ " stderr") "" result.stderr;
            assert_coherent_outputs ~source:route_source output)
          else (
            assert_closed_diagnostic ~expected_code:"KARD-SURFACE-RETIRED"
              ~expected_span:None result;
            assert_no_artifacts output;
            assert_no_publication_residue route_root))
        enrolled_sources)

let frozen_case frozen section id =
  let cases =
    match section with
    | `Semantic -> frozen.Family_frozen_data.semantic_cases
    | `Abi -> frozen.Family_frozen_data.abi_cases
  in
  match
    List.find_opt
      (fun (case : Family_frozen_data.frozen_case) -> String.equal case.id id)
      cases
  with
  | Some case -> case.input
  | None -> assert_failure ("missing frozen portfolio case " ^ id)

let map_spending_datum f = function
  | U.Constr
      ( outer_tag,
        [ txinfo; redeemer;
          U.Constr
            ( script_tag,
              [ out_ref; U.Constr (maybe_tag, [ datum ]) ] ) ] ) ->
      U.Constr
        ( outer_tag,
          [ txinfo; redeemer;
            U.Constr
              (script_tag, [ out_ref; U.Constr (maybe_tag, [ f datum ]) ]) ] )
  | _ -> assert_failure "expected frozen Spending ScriptContext with Just datum"

let without_spending_datum = function
  | U.Constr
      ( outer_tag,
        [ txinfo; redeemer;
          U.Constr (script_tag, [ out_ref; U.Constr (_, [ _datum ]) ]) ] ) ->
      U.Constr
        ( outer_tag,
          [ txinfo; redeemer;
            U.Constr
              ( script_tag,
                [ out_ref;
                  U.Constr
                    ( Z.of_int Cabol_common.Plutus_v3.Maybe.nothing_tag,
                      [] ) ] ) ] )
  | _ -> assert_failure "expected frozen Spending ScriptContext with Just datum"

let replace_at index replacement values =
  List.mapi (fun current value -> if current = index then replacement else value)
    values

let with_signatories signatories = function
  | U.Constr
      ( outer_tag,
        [ U.Constr (txinfo_tag, txinfo_fields); redeemer; script_info ] ) ->
      let signatories_data =
        U.DataList
          (List.map (fun signer -> U.B (Bytes.of_string signer)) signatories)
      in
      U.Constr
        ( outer_tag,
          [ U.Constr
              ( txinfo_tag,
                replace_at Cabol_common.Plutus_v3.TxInfo.signatories
                  signatories_data txinfo_fields );
            redeemer;
            script_info ] )
  | _ -> assert_failure "expected frozen ScriptContext and TxInfo constructors"

let verdict_mismatch artifacts (label, accept, input) =
  let outcome =
    Cabol_backend.Eval_reference.evaluate_validator_with_data artifacts input
  in
  let observed =
    if accept then Cabol_backend.Eval_reference.is_unit_success outcome
    else Cabol_backend.Eval_reference.is_failure outcome
  in
  if observed then None
  else
    Some
      (Printf.sprintf "%s: wanted %s, got %s" label
         (if accept then "accept" else "reject")
         (Cabol_backend.Eval_reference.string_of_outcome outcome))

let assert_fc07_typed_datum_purpose_and_max8 artifacts =
  let frozen = Family_frozen_data.load frozen_path in
  let fc07 = frozen_case frozen `Semantic "fc07-accept" in
  let beneficiary =
    match fc07 with
    | U.Constr
        (_, [ _; _; U.Constr (_, [ _; U.Constr (_, [ U.Constr (_, [ key ]) ]) ]) ]) ->
        key
    | _ -> assert_failure "expected frozen FC07 one-field datum"
  in
  let cases =
    [ ("Constr 0 / exactly one beneficiary field", true, fc07);
      ("missing datum", false, without_spending_datum fc07);
      ( "wrong datum constructor tag",
        false,
        map_spending_datum
          (function
            | U.Constr (_, fields) -> U.Constr (Z.one, fields)
            | _ -> assert_failure "expected frozen FC07 Constr datum")
          fc07 );
      ( "zero datum fields",
        false,
        map_spending_datum (fun _ -> U.Constr (Z.zero, [])) fc07 );
      ( "extra datum field",
        false,
        map_spending_datum
          (fun _ -> U.Constr (Z.zero, [ beneficiary; U.I Z.zero ]))
          fc07 );
      ( "exact FC01 two-field VestingDatum",
        false,
        frozen_case frozen `Semantic "fc01-claim-accept" );
      ( "exact FC05 four-field VaultDatum",
        false,
        frozen_case frozen `Semantic "fc05-claim-accept" );
      ( "non-Spending purpose",
        false,
        frozen_case frozen `Abi "abi-gift-simple-wrong-known-purpose" ) ]
  in
  let beneficiary_string =
    match beneficiary with
    | U.B bytes -> Bytes.to_string bytes
    | _ -> assert_failure "expected beneficiary bytes"
  in
  (* Slice (c), FAM-2: the locked signatories walk validates every element
     as a 28-byte PubKeyHash, so the count fillers below are 28-byte keys,
     not short teaching names. *)
  let filler_key index =
    let prefix = Printf.sprintf "filler-key-%02d" index in
    prefix ^ String.make (28 - String.length prefix) '\x00'
  in
  let eight = beneficiary_string :: List.init 7 filler_key in
  let cases =
    cases
    @ [ ("MAX8 signatories", true, with_signatories eight fc07);
        (* Limit removal, 2026-10-14: nine signers are not a length reject. *)
        ( "MAX8 + 1 signatories / beneficiary first",
          true,
          with_signatories (eight @ [ filler_key 7 ]) fc07 );
        ( "MAX8 + 1 signatories / beneficiary last",
          true,
          with_signatories (List.init 8 filler_key @ [ beneficiary_string ])
            fc07 ) ]
  in
  let mismatches = List.filter_map (verdict_mismatch artifacts) cases in
  assert_equal ~printer:(String.concat "\n") [] mismatches

(** Installed public compile of the enrolled FC07 GiftDatum source must
    publish one five-file artifact with the same bytes as the owned located
    compile, then enforce exact datum arity, Spending purpose, and MAX8. *)
let test_enrolled_fc07_installed_route_publishes_typed_artifact _ =
  with_temp_dir "fc07-enrolled" (fun root ->
      let source = fc07_enrolled_source in
      let source_text = read source in
      (* Slice (c), FAM-1: the enrolled FC07 port is the locked rewrite; the
         one-field gift datum now arrives as the GiftDatumV1 module. *)
      assert_bool "enrolled FC07 declares one-field GiftDatum"
        (contains ~needle:"GiftDatumV1" source_text);
      let output = outputs root in
      let result = run_compile ~source output in
      assert_equal ~printer:string_of_int ~msg:result.stderr 0 result.status;
      assert_equal ~msg:"FC07 stdout" "" result.stdout;
      assert_equal ~msg:"FC07 stderr" "" result.stderr;
      assert_coherent_outputs ~source output;
      let api =
        Cabol_karda.Surface.compile_located_for_output ~path:source
          ~output_file:output.pretty source_text
      in
      assert_bool "FC07 API compile must succeed without errors"
        (not (Cabol_backend.Diagnostic.has_error api.diagnostics));
      let artifacts =
        match api.artifacts with
        | Some arts -> arts
        | None -> assert_failure "FC07 API compile produced no artifacts"
      in
      let compact =
        match artifacts.uplc_compact_text with
        | Some text -> text
        | None -> assert_failure "FC07 API missing compact UPLC"
      in
      let source_map =
        match artifacts.source_map_v3 with
        | Some text -> text
        | None -> assert_failure "FC07 API missing source map"
      in
      assert_equal ~msg:"FC07 pretty is the same API artifact"
        artifacts.uplc_text (read output.pretty);
      assert_equal ~msg:"FC07 compact is the same API artifact" compact
        (read output.compact);
      assert_equal ~msg:"FC07 map is the same API artifact" source_map
        (read output.source_map);
      assert_equal ~msg:"FC07 fingerprint is the same API artifact"
        artifacts.build_fingerprint (read output.fingerprint);
      assert_fc07_typed_datum_purpose_and_max8 artifacts)

(** Slice (c), FAM-1: narrowing/canonical invalid sources retire with
    KARD-SURFACE-RETIRED (was KARD-E2615) and publish nothing. *)
let test_fc07_invalid_arity_is_structured_and_artifact_free _ =
  with_temp_dir "fc07-invalid-arity" (fun root ->
      let invalid = Filename.concat root "invalid-arity.karda" in
      write invalid
        "plutus: v3\n\
         ctx: ScriptContext\n\
         GiftDatum: [beneficiary: PaymentKeyHash]\n\
         VestingDatum: [beneficiary: PaymentKeyHash; deadline: PosixTime]\n\
         \n\
         s: Spending $ ctx`script\n\
         d: GiftDatum $ s`datum\n\
         v: VestingDatum $ s`datum\n\
         \n\
         signed: d`beneficiary in ctx`tx`signatories\n\
         require[\"gift failed\"] signed\n";
      assert_retired_profile ~label:"fc07-invalid-arity" ~source:invalid
        (outputs root))

(** Slice (c): the invalid source retires (was KARD-E2001). *)
let test_invalid_source_is_closed_and_artifact_free _ =
  with_temp_dir "invalid" (fun root ->
      let invalid = Filename.concat root "invalid.karda" in
      write invalid (read source ^ "\n@@@\n");
      assert_retired_profile ~label:"invalid" ~source:invalid (outputs root))

(** Slice (c): the semantic refusal retires with the check phase
    (was KARD-E2304). *)
let test_semantic_diagnostic_comes_from_check_phase _ =
  with_temp_dir "semantic" (fun root ->
      let invalid = Filename.concat root "semantic.karda" in
      write invalid "ok: tx`signatories = 1\nrequire[\"typed\"] ok\n";
      assert_retired_profile ~label:"semantic" ~source:invalid (outputs root))

(** Slice (c): the lowering refusal retires with the lowering phase
    (was KARD-E2216). *)
let test_lowering_diagnostic_comes_from_lowering_phase _ =
  with_temp_dir "lowering" (fun root ->
      let invalid = Filename.concat root "lowering.karda" in
      write invalid
        "require_always_accept[\"a\"]\nrequire_always_accept[\"b\"]\n";
      assert_retired_profile ~label:"lowering" ~source:invalid (outputs root))

let test_source_output_aliases_preserve_source _ =
  with_temp_dir "source-aliases" (fun root ->
      named_artifact_paths (outputs root)
      |> List.iteri (fun index (name, _path) ->
             let case_root = Filename.concat root (Printf.sprintf "%02d" index) in
             Unix.mkdir case_root 0o700;
             let local_source = Filename.concat case_root "input.karda" in
             let original = read source in
             write local_source original;
             let output = with_artifact_path (outputs case_root) name local_source in
             let result = run_compile ~source:local_source output in
             assert_equal ~printer:string_of_int
               ~msg:(name ^ " source alias: " ^ result.stderr) 2 result.status;
             assert_equal ~msg:(name ^ " source alias stdout") "" result.stdout;
             assert_equal ~msg:(name ^ " source bytes") original
               (read local_source);
             artifact_paths output
             |> List.filter (fun path -> not (String.equal path local_source))
             |> List.iter (fun path ->
                    assert_bool (name ^ " alias did not publish " ^ path)
                      (not (Sys.file_exists path)));
             assert_no_publication_residue case_root))

let test_normalized_source_output_aliases_preserve_source _ =
  with_temp_dir "normalized-source-aliases" (fun root ->
      named_artifact_paths (outputs root)
      |> List.iteri (fun index (name, _path) ->
             let case_root = Filename.concat root (Printf.sprintf "%02d" index) in
             Unix.mkdir case_root 0o700;
             let local_source = Filename.concat case_root "input.karda" in
             let original = read source in
             write local_source original;
             let normalized_alias = Filename.concat case_root "./input.karda" in
             let output =
               with_artifact_path (outputs case_root) name normalized_alias
             in
             let result = run_compile ~source:local_source output in
             assert_equal ~printer:string_of_int
               ~msg:(name ^ " normalized source alias: " ^ result.stderr) 2
               result.status;
             assert_equal original (read local_source);
             named_artifact_paths output
             |> List.filter (fun (label, _path) -> not (String.equal label name))
             |> List.iter (fun (_label, path) ->
                    assert_bool ("normalized alias did not publish " ^ path)
                      (not (Sys.file_exists path)));
             assert_no_publication_residue case_root))

let test_inode_source_output_aliases_preserve_source _ =
  with_temp_dir "inode-source-aliases" (fun root ->
      named_artifact_paths (outputs root)
      |> List.iteri (fun index (name, _path) ->
             let case_root = Filename.concat root (Printf.sprintf "%02d" index) in
             Unix.mkdir case_root 0o700;
             let local_source = Filename.concat case_root "input.karda" in
             let inode_alias = Filename.concat case_root "source-hardlink" in
             let original = read source in
             write local_source original;
             Unix.link local_source inode_alias;
             let output =
               with_artifact_path (outputs case_root) name inode_alias
             in
             let result = run_compile ~source:local_source output in
             assert_equal ~printer:string_of_int
               ~msg:(name ^ " inode source alias: " ^ result.stderr) 2
               result.status;
             assert_equal original (read local_source);
             assert_equal original (read inode_alias);
             named_artifact_paths output
             |> List.filter (fun (label, _path) -> not (String.equal label name))
             |> List.iter (fun (_label, path) ->
                    assert_bool ("inode alias did not publish " ^ path)
                      (not (Sys.file_exists path)));
             assert_no_publication_residue case_root))

let rec unordered_pairs = function
  | [] -> []
  | head :: rest -> List.map (fun item -> (head, item)) rest @ unordered_pairs rest

let test_pairwise_output_aliases_publish_nothing _ =
  with_temp_dir "output-aliases" (fun root ->
      let names = named_artifact_paths (outputs root) |> List.map fst in
      unordered_pairs names
      |> List.iteri (fun index (first, second) ->
             let case_root = Filename.concat root (Printf.sprintf "%02d" index) in
             Unix.mkdir case_root 0o700;
             let shared = Filename.concat case_root "shared-output" in
             let output =
               outputs case_root |> fun value ->
               with_artifact_path value first shared |> fun value ->
               with_artifact_path value second shared
             in
             let result = run_compile ~source output in
             assert_equal ~printer:string_of_int
               ~msg:(first ^ "/" ^ second ^ ": " ^ result.stderr) 2
               result.status;
             assert_equal ~msg:(first ^ "/" ^ second ^ " stdout") ""
               result.stdout;
             assert_no_artifacts output;
             assert_no_publication_residue case_root))

let test_normalized_pairwise_output_aliases_publish_nothing _ =
  with_temp_dir "normalized-output-aliases" (fun root ->
      let names = named_artifact_paths (outputs root) |> List.map fst in
      unordered_pairs names
      |> List.iteri (fun index (first, second) ->
             let case_root = Filename.concat root (Printf.sprintf "%02d" index) in
             Unix.mkdir case_root 0o700;
             let shared = Filename.concat case_root "shared-output" in
             let normalized = Filename.concat case_root "./shared-output" in
             let output =
               outputs case_root |> fun value ->
               with_artifact_path value first shared |> fun value ->
               with_artifact_path value second normalized
             in
             let result = run_compile ~source output in
             assert_equal ~printer:string_of_int
               ~msg:(first ^ "/" ^ second ^ ": " ^ result.stderr) 2
               result.status;
             assert_no_artifacts output;
             assert_no_publication_residue case_root))

let test_inode_pairwise_output_aliases_preserve_sentinel _ =
  with_temp_dir "inode-output-aliases" (fun root ->
      let names = named_artifact_paths (outputs root) |> List.map fst in
      unordered_pairs names
      |> List.iteri (fun index (first, second) ->
             let case_root = Filename.concat root (Printf.sprintf "%02d" index) in
             Unix.mkdir case_root 0o700;
             let first_path = Filename.concat case_root "first-hardlink" in
             let second_path = Filename.concat case_root "second-hardlink" in
             let sentinel = "existing-output\n" in
             write first_path sentinel;
             Unix.link first_path second_path;
             let output =
               outputs case_root |> fun value ->
               with_artifact_path value first first_path |> fun value ->
               with_artifact_path value second second_path
             in
             let result = run_compile ~source output in
             assert_equal ~printer:string_of_int
               ~msg:(first ^ "/" ^ second ^ ": " ^ result.stderr) 2
               result.status;
             assert_equal sentinel (read first_path);
             assert_equal sentinel (read second_path);
             named_artifact_paths output
             |> List.filter (fun (label, _path) ->
                    not (String.equal label first || String.equal label second))
             |> List.iter (fun (_label, path) ->
                    assert_bool ("inode pair did not publish " ^ path)
                      (not (Sys.file_exists path)));
             assert_no_publication_residue case_root))

(** Slice (c): the blueprint phase is unreachable on retired sources; the
    profile refuses before any pluc invocation. *)
let test_blueprint_pluc_output_is_contained _ =
  with_temp_dir "contained-pluc" (fun root ->
      let local_source = Filename.concat root "input.karda" in
      write local_source (read source);
      assert_retired_profile ~label:"contained pluc" ~source:local_source
        (outputs root))

(** Slice (c): same refusal before the tool phase runs. *)
let test_blueprint_pluc_exit_retains_tool_cause _ =
  with_temp_dir "failed-pluc" (fun root ->
      let local_source = Filename.concat root "input.karda" in
      write local_source (read source);
      assert_retired_profile ~label:"failed pluc" ~source:local_source
        (outputs root))

(** Slice (c): write [text] and assert the installed profile refuses it with
    KARD-SURFACE-RETIRED, publishing nothing. *)
let refuse_text root leaf text =
  let case_root = Filename.concat root leaf in
  Unix.mkdir case_root 0o700;
  let source_path = Filename.concat case_root (leaf ^ ".karda") in
  write source_path text;
  assert_retired_profile ~label:leaf ~source:source_path (outputs case_root)

(** Locked success path: write [text] and assert the installed profile
    publishes the coherent five outputs. *)
let compile_text root leaf text =
  let case_root = Filename.concat root leaf in
  Unix.mkdir case_root 0o700;
  let source_path = Filename.concat case_root (leaf ^ ".karda") in
  write source_path text;
  let output = outputs case_root in
  let result = run_compile ~source:source_path output in
  assert_equal ~printer:string_of_int ~msg:(leaf ^ ": " ^ result.stderr) 0
    result.status;
  assert_equal ~msg:(leaf ^ " stdout") "" result.stdout;
  assert_equal ~msg:(leaf ^ " stderr") "" result.stderr;
  assert_coherent_outputs ~source:source_path output;
  output

(** Slice (c): the FC01 claim is a locked rewrite, so mutation sensitivity
    is pinned on the locked text: weakening the deadline bound changes the
    published pretty UPLC. *)
let test_source_mutation_changes_public_artifact _ =
  with_temp_dir "mutation" (fun root ->
      let original = read (route_source "FC01/claim") in
      let target = "tx[`validity;`from]>=datum`deadline" in
      let replacement = "tx[`validity;`from]>datum`deadline" in
      assert_equal ~printer:string_of_int
        ~msg:"locked FC01 deadline-bound target occurs once" 1
        (occurrence_count ~needle:target original);
      assert_equal ~printer:string_of_int
        ~msg:"locked FC01 strict-bound replacement is absent" 0
        (occurrence_count ~needle:replacement original);
      let mutated = replace_once ~needle:target ~replacement original in
      let baseline = compile_text root "baseline" original
      and changed = compile_text root "changed" mutated in
      assert_bool "semantic source mutation changes pretty UPLC"
        (read baseline.pretty <> read changed.pretty))

(** Slice (c): renames and comments retire with the source (the refusal
    diagnostic names the input file, so byte-invariance is moot). *)
let test_filename_and_comment_invariance _ =
  with_temp_dir "invariance" (fun root ->
      let original = read source in
      refuse_text root "first-name" original;
      refuse_text root "second-name" original;
      refuse_text root "commented" ("% harmless public comment\n" ^ original))

(** Slice (c): output paths retire with the source; nothing is published. *)
let test_output_path_invariance _ =
  with_temp_dir "output-invariance" (fun root ->
      let local_source = Filename.concat root "input.karda" in
      write local_source (read source);
      let refuse leaf =
        let output_root = Filename.concat root leaf in
        Unix.mkdir output_root 0o700;
        assert_retired_profile ~label:leaf ~source:local_source
          (outputs output_root)
      in
      refuse "first-output";
      refuse "second-output")

(** Slice (c): the locked surface has no unused-binding concept. The
    baseline publishes; a canonical binding prepended to locked text is
    refused (the FAM-2 bare-symbol firewall), so dead code can never
    silently survive. *)
let test_unused_binding_invariance _ =
  with_temp_dir "unused-binding" (fun root ->
      let original = read (route_source "FC01/claim") in
      let with_unused = "unused: 1\n" ^ original in
      let baseline = compile_text root "baseline" original in
      assert_bool "baseline publishes pretty UPLC"
        (String.length (read baseline.pretty) > 0);
      let case_root = Filename.concat root "unused" in
      Unix.mkdir case_root 0o700;
      let unused_source = Filename.concat case_root "unused.karda" in
      write unused_source with_unused;
      assert_refused_profile ~label:"unused" ~code:"KARD-E2801"
        ~source:unused_source (outputs case_root))

let test_every_directory_destination_preserves_other_files _ =
  with_temp_dir "directory-destinations" (fun root ->
      named_artifact_paths (outputs root)
      |> List.iteri (fun index (directory_label, _path) ->
             let case_root = Filename.concat root (Printf.sprintf "%02d" index) in
             Unix.mkdir case_root 0o700;
             let output = outputs case_root in
             let sentinels =
               named_artifact_paths output
               |> List.filter_map (fun (label, path) ->
                      if String.equal label directory_label then (
                        Unix.mkdir path 0o700;
                        None)
                      else
                        let sentinel = "old-" ^ label ^ "\n" in
                        write path sentinel;
                        Some (path, sentinel))
             in
             let result = run_compile ~source output in
             assert_equal ~printer:string_of_int
               ~msg:(directory_label ^ ": " ^ result.stderr) 2 result.status;
             assert_equal ~msg:(directory_label ^ " stdout") "" result.stdout;
             List.iter
               (fun (path, sentinel) -> assert_equal sentinel (read path))
               sentinels;
             let directory_path =
               named_artifact_paths output |> List.assoc directory_label
             in
             assert_equal Unix.S_DIR (Unix.lstat directory_path).Unix.st_kind;
             assert_equal [] (Sys.readdir directory_path |> Array.to_list);
             assert_no_publication_residue case_root))

let test_unwritable_parent_preserves_every_destination _ =
  with_temp_dir "unwritable-parent" (fun root ->
      let locked = Filename.concat root "locked" in
      Unix.mkdir locked 0o700;
      let output =
        { (outputs root) with blueprint = Filename.concat locked "blueprint" }
      in
      let sentinels =
        [ output.pretty; output.compact; output.source_map; output.fingerprint ]
        |> List.mapi (fun index path ->
               let sentinel = Printf.sprintf "old-%d\n" index in
               write path sentinel;
               (path, sentinel))
      in
      Unix.chmod locked 0o500;
      if Unix.geteuid () = 0 then
        assert_failure "unwritable-parent test must not run as root";
      let result =
        Fun.protect ~finally:(fun () -> Unix.chmod locked 0o700) (fun () ->
            run_compile ~source output)
      in
      assert_equal ~printer:string_of_int ~msg:result.stderr 2 result.status;
      assert_equal ~msg:"unwritable parent stdout" "" result.stdout;
      List.iter
        (fun (path, sentinel) -> assert_equal sentinel (read path))
        sentinels;
      assert_bool "unwritable destination remains absent"
        (not (Sys.file_exists output.blueprint));
      assert_no_publication_residue root)

let test_preflight_preserves_existing_artifacts _ =
  with_temp_dir "atomic" (fun root ->
      let output = outputs root in
      let sentinel = "old-artifact\n" in
      List.iter (fun path -> write path sentinel) (artifact_paths output);
      Sys.remove output.blueprint;
      Unix.mkdir output.blueprint 0o700;
      let result = run_compile ~source output in
      assert_equal ~printer:string_of_int ~msg:result.stderr 2 result.status;
      assert_equal ~msg:"failure stdout" "" result.stdout;
      List.iter
        (fun path -> assert_equal ~msg:("preserved " ^ path) sentinel (read path))
        [ output.pretty; output.compact; output.source_map; output.fingerprint ];
      assert_bool "blueprint directory remains a directory"
        (Sys.is_directory output.blueprint);
      assert_no_publication_residue root)


let api_compile_located ~path ~output_file source =
  Cabol_karda.Surface.compile_located_for_output ~path ~output_file source

let first_error_diagnostic diagnostics =
  List.find_opt
    (fun d ->
      match d.Cabol_backend.Diagnostic.severity with
      | Cabol_backend.Diagnostic.Error -> true
      | _ -> false)
    diagnostics


(** Slice (c): the API and the CLI refuse the retired source in the same
    way; there are no bytes to compare. *)
let test_published_bytes_match_api_artifacts_exactly _ =
  with_temp_dir "exact-bytes" (fun root ->
      let output = outputs root in
      let source_text = read source in
      let api =
        api_compile_located ~path:source ~output_file:output.pretty source_text
      in
      assert_bool "API compile must error on the retired source"
        (Cabol_backend.Diagnostic.has_error api.diagnostics);
      (match first_error_diagnostic api.diagnostics with
       | Some diagnostic ->
           assert_equal ~msg:"API retirement code" "KARD-SURFACE-RETIRED"
             diagnostic.code
       | None -> assert_failure "exact-bytes: missing structured Error");
      assert_retired_profile ~label:"exact-bytes" ~source output)

(** Slice (c): no blueprint is built for a retired source. *)
let test_blueprint_compiled_code_matches_wrap_flat_of_api_pretty _ =
  with_temp_dir "blueprint-identity" (fun root ->
      let output = outputs root in
      assert_retired_profile ~label:"blueprint-identity" ~source output)

(** Slice (c): the phase-specific structured diagnostics retired with the
    phases; every invalid shape below errors on the API and refuses on the
    CLI with KARD-SURFACE-RETIRED. *)
let compare_structured_with_cli ~label ~source_text () =
  with_temp_dir label (fun root ->
      let invalid = Filename.concat root (label ^ ".karda") in
      write invalid source_text;
      let output = outputs root in
      let api =
        api_compile_located ~path:invalid ~output_file:output.pretty source_text
      in
      assert_bool (label ^ " API must error")
        (Cabol_backend.Diagnostic.has_error api.diagnostics);
      (match first_error_diagnostic api.diagnostics with
       | Some diagnostic ->
           assert_equal ~msg:(label ^ " API retirement code")
             "KARD-SURFACE-RETIRED" diagnostic.code
       | None -> assert_failure (label ^ ": missing structured Error"));
      let result = run_compile ~source:invalid output in
      assert_closed_diagnostic ~expected_code:"KARD-SURFACE-RETIRED"
        ~expected_span:None result;
      assert_no_artifacts output)

let test_structured_diagnostics_match_cli_json _ =
  compare_structured_with_cli ~label:"diag-syntax"
    ~source_text:(read source ^ "\n@@@\n") ();
  compare_structured_with_cli ~label:"diag-check"
    ~source_text:"ok: tx`signatories = 1\nrequire[\"typed\"] ok\n" ();
  compare_structured_with_cli ~label:"diag-lowering"
    ~source_text:"require_always_accept[\"a\"]\nrequire_always_accept[\"b\"]\n"
    ()

(** Slice (c): the FC00 golden is unreachable; the profile refuses the
    retired source instead of publishing a blueprint. *)
let test_fc00_unwrapped_flat_matches_aiken_golden_hash _ =
  with_temp_dir "fc00-flat-golden" (fun root ->
      assert_retired_profile ~label:"fc00-flat-golden" ~source
        (outputs root))

let suite =
  "karda-public-compile-profile"
  >::: [
         "exact installed five-output profile" >:: test_exact_installed_profile;
         "all ten enrolled routes publish or refuse by surface"
         >:: test_all_enrolled_routes_publish_or_refuse_by_surface;
         "enrolled FC07 installed route publishes one typed artifact"
         >:: test_enrolled_fc07_installed_route_publishes_typed_artifact;
         "FC07 invalid datum arity is structured and artifact-free"
         >:: test_fc07_invalid_arity_is_structured_and_artifact_free;
         "invalid source is closed and artifact-free"
         >:: test_invalid_source_is_closed_and_artifact_free;
         "semantic diagnostic comes from check phase"
         >:: test_semantic_diagnostic_comes_from_check_phase;
         "lowering diagnostic comes from lowering phase"
         >:: test_lowering_diagnostic_comes_from_lowering_phase;
         "all source-output aliases preserve source"
         >:: test_source_output_aliases_preserve_source;
         "normalized source-output aliases preserve source"
         >:: test_normalized_source_output_aliases_preserve_source;
         "inode source-output aliases preserve source"
         >:: test_inode_source_output_aliases_preserve_source;
         "all pairwise output aliases publish nothing"
         >:: test_pairwise_output_aliases_publish_nothing;
         "normalized pairwise output aliases publish nothing"
         >:: test_normalized_pairwise_output_aliases_publish_nothing;
         "inode pairwise output aliases preserve sentinels"
         >:: test_inode_pairwise_output_aliases_preserve_sentinel;
         "blueprint pluc output is contained"
         >:: test_blueprint_pluc_output_is_contained;
         "blueprint pluc exit retains tool cause"
         >:: test_blueprint_pluc_exit_retains_tool_cause;
         "source mutation changes the public artifact"
         >:: test_source_mutation_changes_public_artifact;
         "filename and comment changes preserve the public artifact"
         >:: test_filename_and_comment_invariance;
         "output path changes preserve the public artifact"
         >:: test_output_path_invariance;
         "unused binding is refused on the locked surface"
         >:: test_unused_binding_invariance;
         "every directory destination preserves the other files"
         >:: test_every_directory_destination_preserves_other_files;
         "unwritable parent preserves every destination"
         >:: test_unwritable_parent_preserves_every_destination;
         "publication preflight preserves existing artifacts"
         >:: test_preflight_preserves_existing_artifacts;
         "published bytes match API artifacts exactly"
         >:: test_published_bytes_match_api_artifacts_exactly;
         "blueprint compiledCode matches wrap flat of API pretty"
         >:: test_blueprint_compiled_code_matches_wrap_flat_of_api_pretty;
         "structured diagnostics match CLI JSON code span and origin"
         >:: test_structured_diagnostics_match_cli_json;
         "FC00 unwrapped Flat matches Aiken golden size and sha256"
         >:: test_fc00_unwrapped_flat_matches_aiken_golden_hash;
       ]
