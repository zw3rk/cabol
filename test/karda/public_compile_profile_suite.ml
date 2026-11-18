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

let test_exact_installed_profile _ =
  with_temp_dir "positive" (fun root ->
      let output = outputs root in
      let result = run_compile ~source output in
      assert_equal ~printer:string_of_int ~msg:result.stderr 0 result.status;
      assert_equal ~msg:"positive stdout" "" result.stdout;
      assert_equal ~msg:"positive stderr" "" result.stderr;
      assert_coherent_outputs ~source output)

let test_all_enrolled_routes_are_silent_successes _ =
  with_temp_dir "routes" (fun root ->
      List.iteri
        (fun index (cell, route_source) ->
          let route_root = Filename.concat root (Printf.sprintf "%02d" index) in
          Unix.mkdir route_root 0o700;
          let output = outputs route_root in
          let result = run_compile ~source:route_source output in
          let message = cell ^ ": " ^ result.stderr in
          assert_equal ~printer:string_of_int ~msg:message 0 result.status;
          assert_equal ~msg:(cell ^ " stdout") "" result.stdout;
          assert_equal ~msg:(cell ^ " stderr") "" result.stderr;
          assert_coherent_outputs ~source:route_source output)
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
  (* KRD-10: the installed route (ledger-context on) enforces
     exactly-28-byte signatories — short decoys error the walk instead
     of comparing false. Use 28-byte decoys here; the in-process
     datum-arity twin keeps its short strings (lenient policy). *)
  let other28 index = String.make 26 'c' ^ Printf.sprintf "%02x" index in
  let eight = beneficiary_string :: List.init 7 other28 in
  let cases =
    cases
    @ [ ("MAX8 signatories", true, with_signatories eight fc07);
        (* Limit removal, 2026-10-14: nine signers are not a length reject. *)
        ( "MAX8 + 1 signatories / beneficiary first",
          true,
          with_signatories (eight @ [ other28 7 ]) fc07 );
        ( "MAX8 + 1 signatories / beneficiary last",
          true,
          with_signatories (List.init 8 other28 @ [ beneficiary_string ])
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
      (* The enrolled gift is the locked module rewrite: the datum is the
         GiftDatumV1 module type applied by the spending validator. *)
      assert_bool "enrolled FC07 declares the GiftDatumV1 datum"
        (contains ~needle:"GiftDatumV1.GiftDatum" source_text);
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

(** Declared datum arities that cannot hold of one runtime value stay on the
    owned lowering diagnostic and publish nothing. *)
let test_fc07_invalid_arity_is_structured_and_artifact_free _ =
  if !Cabol_karda.Surface.retirement_enabled then (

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
        let output = outputs root in
        let result = run_compile ~source:invalid output in
        assert_no_artifacts output;
        assert_no_publication_residue root;
        (* FAM-1 item 5: the narrowing shape is retired — the arity
           mismatch below never reaches the old E2615 check; the retired
           narrowing-surface refusal names first_line (1,1,1,1). *)
        assert_closed_diagnostic ~expected_code:"KARD-SURFACE-RETIRED"
          ~expected_span:(Some (1, 1, 1, 1)) result)
  ) else (

    (* Retirement OFF: the older FC07 arity check reports KARD-E2615 as
       on main. *)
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
        let output = outputs root in
        let result = run_compile ~source:invalid output in
        assert_no_artifacts output;
        assert_no_publication_residue root;
        assert_closed_diagnostic ~expected_code:"KARD-E2615"
          ~expected_span:(Some (8, 1, 8, 1)) result)
  )

let test_invalid_source_is_closed_and_artifact_free _ =
  with_temp_dir "invalid" (fun root ->
      let output = outputs root in
      let invalid = Filename.concat root "invalid.karda" in
      write invalid (read source ^ "\n@@@\n");
      let result = run_compile ~source:invalid output in
      assert_no_artifacts output;
      assert_no_publication_residue root;
      (* The enrolled FC00 is the locked rewrite: the stray '@' is a
         locked-lexer error at the appended line. *)
      assert_closed_diagnostic ~expected_code:"KARD-E2800"
        ~expected_span:(Some (15, 1, 15, 1)) result)

let test_semantic_diagnostic_comes_from_check_phase _ =
  if !Cabol_karda.Surface.retirement_enabled then (

    with_temp_dir "semantic" (fun root ->
        let invalid = Filename.concat root "semantic.karda" in
        write invalid "ok: tx`signatories = 1\nrequire[\"typed\"] ok\n";
        let output = outputs root in
        let result = run_compile ~source:invalid output in
        assert_no_artifacts output;
        assert_no_publication_residue root;
        (* FAM-1 item 5: the canonical array shape is retired — the old
           E2304 check never runs; the refusal names the first
           declaration span (1,1,1,23). *)
        assert_closed_diagnostic ~expected_code:"KARD-SURFACE-RETIRED"
          ~expected_span:(Some (1, 1, 1, 23)) result)
  ) else (

    (* Retirement OFF: the older check phase reports KARD-E2304 as on
       main. *)
    with_temp_dir "semantic" (fun root ->
        let invalid = Filename.concat root "semantic.karda" in
        write invalid "ok: tx`signatories = 1\nrequire[\"typed\"] ok\n";
        let output = outputs root in
        let result = run_compile ~source:invalid output in
        assert_no_artifacts output;
        assert_no_publication_residue root;
        assert_closed_diagnostic ~expected_code:"KARD-E2304"
          ~expected_span:(Some (1, 5, 1, 23)) result)
  )

let test_lowering_diagnostic_comes_from_lowering_phase _ =
  if !Cabol_karda.Surface.retirement_enabled then (

    with_temp_dir "lowering" (fun root ->
        let invalid = Filename.concat root "lowering.karda" in
        write invalid
          "require_always_accept[\"a\"]\nrequire_always_accept[\"b\"]\n";
        let output = outputs root in
        let result = run_compile ~source:invalid output in
        assert_no_artifacts output;
        assert_no_publication_residue root;
        (* FAM-1 item 5: retired like the check-phase shape above; the
           refusal names the first declaration span (1,1,1,25). *)
        assert_closed_diagnostic ~expected_code:"KARD-SURFACE-RETIRED"
          ~expected_span:(Some (1, 1, 1, 25)) result)
  ) else (

    (* Retirement OFF: the older lowering phase reports KARD-E2216 as on
       main. *)
    with_temp_dir "lowering" (fun root ->
        let invalid = Filename.concat root "lowering.karda" in
        write invalid
          "require_always_accept[\"a\"]\nrequire_always_accept[\"b\"]\n";
        let output = outputs root in
        let result = run_compile ~source:invalid output in
        assert_no_artifacts output;
        assert_no_publication_residue root;
        assert_closed_diagnostic ~expected_code:"KARD-E2216"
          ~expected_span:(Some (1, 1, 1, 25)) result)
  )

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

let environment_with_entries entries =
  let keys =
    List.map
      (fun entry ->
        match String.index_opt entry '=' with
        | Some index -> String.sub entry 0 index
        | None -> entry)
      entries
  in
  Unix.environment () |> Array.to_list
  |> List.filter (fun entry ->
         not
           (List.exists
              (fun key -> String.starts_with ~prefix:(key ^ "=") entry)
              keys))
  |> List.rev_append entries |> Array.of_list

let environment_with_path path =
  environment_with_entries [ "PATH=" ^ path ]

let test_blueprint_pluc_output_is_contained _ =
  with_temp_dir "contained-pluc" (fun root ->
      let bin = Filename.concat root "bin" in
      Unix.mkdir bin 0o700;
      let fake_pluc = Filename.concat bin "pluc" in
      write fake_pluc
        "#!/bin/sh\nexec /bin/dd if=/dev/zero bs=1048576 count=5 2>/dev/null\n";
      Unix.chmod fake_pluc 0o700;
      let local_source = Filename.concat root "input.karda" in
      let original = read source in
      write local_source original;
      let output = outputs root in
      let result =
        run_compile ~environment:(environment_with_path bin)
          ~source:local_source output
      in
      assert_equal ~printer:string_of_int ~msg:result.stderr 2 result.status;
      assert_equal ~msg:"contained pluc stdout" "" result.stdout;
      assert_bool "contained pluc diagnostic stays bounded"
        (String.length result.stderr < 4096);
      assert_bool "contained pluc failure names the tool phase"
        (contains ~needle:"blueprint tool phase" result.stderr);
      assert_bool "contained pluc failure retains the output-limit cause"
        (contains ~needle:"output limit" result.stderr);
      assert_equal ~msg:"contained pluc preserves source" original
        (read local_source);
      assert_no_artifacts output;
      assert_no_publication_residue root)

let test_blueprint_pluc_exit_retains_tool_cause _ =
  with_temp_dir "failed-pluc" (fun root ->
      let bin = Filename.concat root "bin" in
      Unix.mkdir bin 0o700;
      let fake_pluc = Filename.concat bin "pluc" in
      write fake_pluc "#!/bin/sh\nexit 7\n";
      Unix.chmod fake_pluc 0o700;
      let local_source = Filename.concat root "input.karda" in
      write local_source (read source);
      let output = outputs root in
      let result =
        run_compile ~environment:(environment_with_path bin)
          ~source:local_source output
      in
      assert_equal ~printer:string_of_int ~msg:result.stderr 2 result.status;
      assert_equal ~msg:"failed pluc stdout" "" result.stdout;
      assert_bool "failed pluc names the tool phase"
        (contains ~needle:"blueprint tool phase" result.stderr);
      assert_bool "failed pluc retains its exit status"
        (contains ~needle:"exited 7" result.stderr);
      assert_no_artifacts output;
      assert_no_publication_residue root)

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

let test_source_mutation_changes_public_artifact _ =
  with_temp_dir "mutation" (fun root ->
      let original = read (route_source "FC01/claim") in
      (* The enrolled claim is the locked subset rewrite: the deadline leg
         reads the validity lower bound against the datum's second field. *)
      let target = "unlocked: ctx`tx[`validity;`from] >= deadline" in
      let replacement = "unlocked: ctx`tx[`validity;`from] >= 0" in
      assert_equal ~printer:string_of_int
        ~msg:"canonical FC01 validity-from target occurs once" 1
        (occurrence_count ~needle:target original);
      assert_equal ~printer:string_of_int
        ~msg:"canonical FC01 validity-from replacement is absent" 0
        (occurrence_count ~needle:replacement original);
      let mutated = replace_once ~needle:target ~replacement original in
      assert_equal ~printer:string_of_int
        ~msg:"mutant removes the datum deadline comparison" 0
        (occurrence_count ~needle:target mutated);
      assert_equal ~printer:string_of_int
        ~msg:"mutant inserts the constant-zero comparison once" 1
        (occurrence_count ~needle:replacement mutated);
      let baseline = compile_text root "baseline" original
      and changed = compile_text root "changed" mutated in
      assert_bool "semantic source mutation changes pretty UPLC"
        (read baseline.pretty <> read changed.pretty);
      (* Strict Bool closure on the shared lower walk moved both artifacts.
         Baseline 48667f98b8a2a78e84df8a587b3fa228 ->
         e2241b335902d7b91d7570996646ca8c. Mutant
         92e728fbc258bd70c37f2f9e4d0126d6 ->
         06ca45892ec2d17f111111b52d43f7ba.
         Limit removal, 2026-10-14: the paid walk has no output cap.
         Baseline e2241b335902d7b91d7570996646ca8c ->
         cbeb170d74077c1af9da14da877cd2d0. Mutant
         06ca45892ec2d17f111111b52d43f7ba ->
         279b99595824fcad9b5f5d029086a83e.
         Default O3, 2026-10-15: baseline cbeb170d74077c1af9da14da877cd2d0 ->
         eddc7d3f7fbeb1794d06dec2c6a70ab7. Mutant
         279b99595824fcad9b5f5d029086a83e ->
         58faeda1d5b82d62f0406fc7c32304ed.
         karda-fc01-context-once-no-new-check, 2026-10-19: the shared
         decode/context-once walk moved the FC01 artifacts by design.
         Baseline eddc7d3f7fbeb1794d06dec2c6a70ab7 ->
         a13c23c920e74f97350cac3c2803916a. Mutant
         58faeda1d5b82d62f0406fc7c32304ed ->
         18c6e02279727d4a3a7b55f7dcccd17c.
         PV11 case+dropList, 2026-10-19: baseline a13c23c920e74f97350cac3c2803916a ->
         760d8ed919ad17c25f8489876437bacf (O3 ifThenElse->case plus
         tailList-chain->dropList; verdict unchanged per measure+guard
         equality).
         PV11b pair-case, 2026-10-19: baseline 760d8ed919ad17c25f8489876437bacf ->
         3939bd704ad33fc2960fe31edd53eb7a.
         PV11b-r2 destructuring, 2026-10-20: baseline
         3939bd704ad33fc2960fe31edd53eb7a ->
         558760441457cdd6144b8bdffc686440.
         O3 code factoring R4 (typical-transaction policy, 2026-10-24):
         baseline 558760441457cdd6144b8bdffc686440 ->
         41b9b7d399f778de58d629be1b9d07ba (shared walk factored at
         N = 32; fee drops; verdicts unchanged per R4 vs baseline-r6
         equality).
         O3 bool-case delay elision, 2026-10-25: baseline
         41b9b7d399f778de58d629be1b9d07ba ->
         f99c2c114e2d10c100445c8c7e142cb5 (force over Bool case with
         all-delay branches elided; fee drops; verdicts unchanged per
         measure+guard equality).
         Cost-exp run 4 (one-compare), 2026-10-25: baseline
         f99c2c114e2d10c100445c8c7e142cb5 ->
         1de9c900e68ee6e2bc699510f776a7eb (validity range emits one
         deadline compare whose bound the closure flag chooses; verdicts
         unchanged per guard and independent review).
         O3 choosedata kind-test, 2026-10-25: baseline
         f99c2c114e2d10c100445c8c7e142cb5 ->
         e57a807736ffd71fdff32bc4c361f919 (kind tests become real
         6-argument chooseData; fee drops; verdicts unchanged per
         measure+guard equality).
         Merge, 2026-10-25: baseline f99c2c114e2d10c100445c8c7e142cb5 ->
         e77fdd1b7e562f83ffe9821306cc068d (one-compare + choosedata
         combined).
         O3 beta2 single-shot cleanup, 2026-10-26: baseline
         e77fdd1b7e562f83ffe9821306cc068d ->
         dec442b056a52689676b02e4a8b1564a (beta2 inlines post-pv11
         redexes; fee drops; CABOL_DEBUG_UPLC_DISABLE=beta2
         reproduces the old fingerprint).
         Lane 48r2 S5 (2026-11-03): baseline
         dec442b056a52689676b02e4a8b1564a ->
         d0837cd7680e3d99f94729f0ddc20734 (adapter index
         Data -> Integer grows the elaborated cast prelude;
         verdicts unchanged per the route suites).
         Lane 48r3 B2/B3 (2026-11-03): baseline
         d0837cd7680e3d99f94729f0ddc20734 ->
         3b4d9466987d25097bf316b947de366e (shared TxInfo envelope
         and payload law on the Karda array route; verdicts unchanged
         per the route suites and the family matrix).
         Lane 61 (2026-11-09): baseline
         3b4d9466987d25097bf316b947de366e ->
         55576de6f48796a960dca8d8da5947f9 (checked datum walk plus
         payload gate on the datum-vesting route: the spent TxOutRef,
         Maybe and datum record boundary are proven before the legs;
         valid vesting claims still accept and every mutated payload
         row rejects per the ledgershape survey and the
         test_ledgershape_payload suite).
         Lane 61r2 B1 (2026-11-10): baseline
         55576de6f48796a960dca8d8da5947f9 ->
         80b6f099a57542eef4147d8c643e10eb (the array route restores the
         baseline unchecked datum walk -- no pinned tag/width, datum
         contents stay user data; the spent-TxOutRef/Maybe payload gate
         is unchanged; verdicts per the ledgershape survey and the
         test_ledgershape_payload suite).
         Lane 63 (2026-11-10): baseline
         80b6f099a57542eef4147d8c643e10eb ->
         6b04d0520813c756fd4669118c77acb9 (the lane-61 gates move into
         the array route's own decode -- no separate pre-walk, so the
         duplicate context/ScriptInfo unwraps are gone and the program
         shrinks; verdicts unchanged per the ledgershape survey, 212
         records 0 diffs vs MAIN, and the cost-matrix guard compare, no
         flips at --profile d2).
         Lane 90 r2 item 4 (2026-11-14): baseline
         6b04d0520813c756fd4669118c77acb9 ->
         6626e716c36e61ea76923a85e0051de1 (the enrolled FC01/claim
         source is the locked subset rewrite: Maybe unwrap plus
         positional field reads instead of the array residual; verdicts
         per the route suites and the family matrix).
         Strict/vector split, 2026-11-14 (same session): baseline
         6626e716c36e61ea76923a85e0051de1 ->
         9824c5ad3c29a5d20aa02d8d486a5f96 (scalar signatories walks
         restore the KRD-10 length-28 enforcement, so the public
         artifact carries the length checks; verdicts unchanged per
         the accept/reject cells in this suite).
         Lane 90 r4 narrowing, 2026-11-15: baseline
         9824c5ad3c29a5d20aa02d8d486a5f96 ->
         eeef51bfbddea268f771d8e48ef64636 (the Spending narrow
         validates the retired subject shapes as ruling-18 requires;
         verdicts unchanged per the pairs, the survey and the route
         suites).
         Lane 90 r7 sharing, 2026-11-16: baseline
         eeef51bfbddea268f771d8e48ef64636 ->
         18d7ddb18381f31d39f72a9a0ea63fca (locked walker skeletons
         shared as topological fragments -- rev/inputs/mint/eq/ne/
         and/masked/len/reduce/sig/vec/paid/nil; value-varying leaves
         ride as lambda args so verdicts and fault order are
         unchanged per the 49-row survey at 0 diffs and the 84-row
         pairs at 0 flips).
         Lane 90 r7 term joins, 2026-11-17: baseline
         18d7ddb18381f31d39f72a9a0ea63fca ->
         d51dec3aa32680d57ba68c053bab9026 (term-level dispatch/LAnd
         thunks over the shared fragments; CLI==API byte-identical
         per the rebuilt-tree profile run; verdicts per the survey
         and the pairs).
         Lane 90 r7 txfield floats, 2026-11-17: baseline
         d51dec3aa32680d57ba68c053bab9026 ->
         8f77654cb80ce9af2caaff367fb18eca (program-scope TxInfo
         field floats; CLI==API byte-identical per the rebuilt-tree
         profile run; verdicts per the survey and the pairs).
         Lane 90 r12b (2026-11-18): baseline
         8f77654cb80ce9af2caaff367fb18eca ->
         fa85b7423ca7f3c06f75fdbd6663994a (dead-binder rework:
         reuse openings, share fused walks, drop dead narrow
         casts/aliases, no probe swaps; the FC01/claim pretty
         artifact shrinks 25776 -> 24631 bytes vs 035a330a0;
         mutant assertions in this same test still hold and every
         non-pin route-suite assertion holds). *)
      assert_equal ~msg:"canonical FC01 public fingerprint"
        ~printer:(fun s -> s) "fa85b7423ca7f3c06f75fdbd6663994a"
        (read baseline.fingerprint);
      (* PV11 case+dropList, 2026-10-19: mutant
         18c6e02279727d4a3a7b55f7dcccd17c ->
         28fb1d7b9e29ec202792f375a97f23f6.
         PV11b pair-case, 2026-10-19: mutant
         28fb1d7b9e29ec202792f375a97f23f6 ->
         f0b78371e0454541f1ed1883faaf3678.
         PV11b-r2 destructuring, 2026-10-20: mutant
         f0b78371e0454541f1ed1883faaf3678 ->
         68b32d77a59a38f2eea0976ba83064b9.
         O3 code factoring R4 (typical-transaction policy, 2026-10-24):
         mutant 68b32d77a59a38f2eea0976ba83064b9 ->
         56e6490a8cfe4dcf9ef6afb1a7764d2d.
         O3 bool-case delay elision, 2026-10-25: mutant
         56e6490a8cfe4dcf9ef6afb1a7764d2d ->
         de7dc3cdbe2d34d3e911f701fe461fb8 (same rewrite on the
         mutated source).
         O3 choosedata kind-test, 2026-10-25: mutant
         de7dc3cdbe2d34d3e911f701fe461fb8 ->
         3e91bbf2761ec5445155c714605e6530 (same rewrite on the
         mutated source). *)
      (* Cost-exp run 4 (one-compare), 2026-10-25: mutant
         de7dc3cdbe2d34d3e911f701fe461fb8 ->
         d43657ff961497006418c3f0dfbb5790 (same single-compare rewrite;
         the mutant keeps the validity range check).
         Merge, 2026-10-25: mutant de7dc3cdbe2d34d3e911f701fe461fb8 ->
         36f2d019cdebaa6ce5c793f231ca74b9 (one-compare + choosedata
         combined; the mutant keeps the validity range check).
         O3 beta2 single-shot cleanup, 2026-10-26: mutant
         36f2d019cdebaa6ce5c793f231ca74b9 ->
         219b7ec9e0362b0e4553909884b6c50e (same beta2 cause). *)
      (* Lane 48r2 S5 (2026-11-03): mutant
         219b7ec9e0362b0e4553909884b6c50e -> b056b0f443f80f9d8bed4296ec473656
         (same adapter cause as the baseline above).
         Lane 48r3 B2/B3 (2026-11-03): mutant
         b056b0f443f80f9d8bed4296ec473656 ->
         dc57180229a2e1e9ed5085a754bc7900 (same gate cause as the
         baseline above).
         Lane 61 (2026-11-09): mutant
         dc57180229a2e1e9ed5085a754bc7900 ->
         d28fbaade927b9e154489dfee96c452f (the mutant reads only the
         beneficiary, so the S1 subset-read fix moves its datum walk
         from width 1 to the pinned VestingDatumV1 width 2; verdicts
         per the route suites).
         Lane 61r2 B1 (2026-11-10): mutant
         d28fbaade927b9e154489dfee96c452f ->
         b1d813c6709aa40aa35dd152966012df (same unchecked-walk
         restoration as the baseline above; verdicts per the route
         suites).
         Lane 63 (2026-11-10): mutant
         b1d813c6709aa40aa35dd152966012df ->
         ab7e4d1f263701928448f16095327c43 (same fused-guard cause as
         the baseline above: the lane-61 gates move into the array
         route's own decode; verdicts per the route suites).
         Lane 90 r2 item 4 (2026-11-14): mutant
         ab7e4d1f263701928448f16095327c43 ->
         f58afb1a72af9b3fbe3ed6738c92afe9 (the mutant zeroes the same
         deadline leg on the locked subset rewrite; verdicts per the
         route suites).
         Strict/vector split, 2026-11-14 (same session): mutant
         f58afb1a72af9b3fbe3ed6738c92afe9 ->
         3225aa91f4205e2b30023f02a9417b94 (same KRD-10 length-check
         cause as the baseline above; verdicts per the route suites).
         Lane 90 r4 narrowing, 2026-11-15: mutant
         3225aa91f4205e2b30023f02a9417b94 ->
         4b0437dabcb49e3ee0619a966c5e1e94 (same narrow-require cause
         as the baseline above; verdicts per the route suites).
         Lane 90 r7 sharing, 2026-11-16: mutant
         4b0437dabcb49e3ee0619a966c5e1e94 ->
         3db836c769d492c87cedb140e8816ac8 (same sharing cause as the
         baseline above; verdicts per the route suites).
         Lane 90 r7 term joins, 2026-11-17: mutant
         3db836c769d492c87cedb140e8816ac8 ->
         bbde2aecf9c5758a4d7f98f9c6f8ac4f (same term-join cause as
         the baseline above; verdicts per the route suites).
         Lane 90 r7 txfield floats, 2026-11-17: mutant
         bbde2aecf9c5758a4d7f98f9c6f8ac4f ->
         9855968dba84af82b458d1e9626c3f34 (same float cause as the
         baseline above; verdicts per the route suites).
         Lane 90 r12b (2026-11-18): mutant
         9855968dba84af82b458d1e9626c3f34 ->
         6fd473319e9e3e2123bd1c183934bc8b (same dead-binder rework
         cause as the baseline above; the mutant still flips the
         verdict as asserted below). *)
      assert_equal ~msg:"mutant FC01 public fingerprint"
        ~printer:(fun s -> s) "6fd473319e9e3e2123bd1c183934bc8b"
        (read changed.fingerprint);
      let artifacts label text =
        let outcome =
          Cabol_karda.Surface.compile_located ~path:(label ^ ".karda") text
        in
        match outcome.artifacts with
        | Some arts -> arts
        | None ->
            assert_failure
              (label ^ " produced no executable artifact: "
              ^ String.concat "; "
                  (List.map Cabol_backend.Diagnostic.to_string
                     outcome.diagnostics))
      in
      let baseline_artifact = artifacts "baseline" original
      and changed_artifact = artifacts "changed" mutated in
      (* KRD-10: the signatories walk enforces exactly-28-byte
         elements, so the teaching "ben" label would error the walk
         before the deadline leg decides. Use a 28-byte beneficiary
         that rides in the signatories; the deadline mutant still flips
         the verdict (baseline rejects too-early, mutant accepts). *)
      let ben28 = String.make 28 'd' in
      let context =
        Cabol_kernel.Sc_fixture.to_script_context_data
          ~signatories:[ ben28 ] ~validity_lower:1000
          (Cabol_kernel.Sc_fixture.Spending
             { tx_id = "tx";
               out_index = 0;
               redeemer_int = 0;
               deadline_posix_ms = 5000;
               lovelace_have = 0;
               lovelace_need = 0;
               datum_beneficiary = ben28 })
      in
      assert_bool "original validity-from rejects before the datum deadline"
        (Cabol_backend.Eval_reference.evaluate_validator_with_data
           baseline_artifact context
        |> Cabol_backend.Eval_reference.is_failure);
      assert_bool "constant-zero mutant accepts the same early context"
        (Cabol_backend.Eval_reference.evaluate_validator_with_data
           changed_artifact context
        |> Cabol_backend.Eval_reference.is_unit_success))

let test_filename_and_comment_invariance _ =
  with_temp_dir "invariance" (fun root ->
      let original = read source in
      let first = compile_text root "first-name" original
      and second = compile_text root "second-name" original
      and commented =
        (* The enrolled FC00 is the locked rewrite: '/' comments. *)
        compile_text root "commented" ("/ harmless public comment\n" ^ original)
      in
      List.iter
        (fun candidate ->
          assert_equal ~msg:"invariant pretty UPLC" (read first.pretty)
            (read candidate.pretty);
          assert_equal ~msg:"invariant compact UPLC" (read first.compact)
            (read candidate.compact);
          assert_equal ~msg:"invariant fingerprint" (read first.fingerprint)
            (read candidate.fingerprint))
        [ second; commented ])

let test_output_path_invariance _ =
  with_temp_dir "output-invariance" (fun root ->
      let local_source = Filename.concat root "input.karda" in
      write local_source (read source);
      let compile leaf =
        let output_root = Filename.concat root leaf in
        Unix.mkdir output_root 0o700;
        let output = outputs output_root in
        let result = run_compile ~source:local_source output in
        assert_equal ~printer:string_of_int ~msg:result.stderr 0 result.status;
        assert_equal "" result.stdout;
        assert_equal "" result.stderr;
        assert_coherent_outputs ~source:local_source output;
        output
      in
      let first = compile "first-output" and second = compile "second-output" in
      assert_equal ~msg:"output path preserves pretty UPLC" (read first.pretty)
        (read second.pretty);
      assert_equal ~msg:"output path preserves compact UPLC" (read first.compact)
        (read second.compact);
      assert_equal ~msg:"output path preserves fingerprint"
        (read first.fingerprint) (read second.fingerprint))

(* The locked surface has no top-level value bindings ('unused: 1' at
   top level is refused E2801) and retains dead block bindings (no
   dead-code elimination): adding 'unused: 1;' inside the logic block
   compiles but changes the artifact. The public-artifact contract is
   therefore stated as retention, not invariance: dead code is visible
   in the bytes, so authors must remove it. *)
let test_dead_binding_is_retained_in_public_artifact _ =
  with_temp_dir "dead-binding" (fun root ->
      let original = read (route_source "FC01/claim") in
      let needle = "  s: Spending $ ctx`scriptInfo;" in
      assert_equal ~msg:"dead-binding anchor occurs once" 1
        (occurrence_count ~needle original);
      let with_dead =
        replace_once ~needle
          ~replacement:(needle ^ "\n  unused: 1;")
          original
      in
      let baseline = compile_text root "baseline" original
      and retained = compile_text root "retained" with_dead in
      assert_bool "dead binding changes pretty UPLC"
        (read baseline.pretty <> read retained.pretty);
      assert_bool "dead binding changes compact UPLC"
        (read baseline.compact <> read retained.compact);
      assert_bool "dead binding changes fingerprint"
        (read baseline.fingerprint <> read retained.fingerprint))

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


(** Contained pluc flat encode — mirrors [karda_main.pluc_flat_encode] for
    blueprint compiledCode identity against published pretty bytes. *)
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

let api_compile_located ~path ~output_file source =
  Cabol_karda.Surface.compile_located_for_output ~path ~output_file source

let first_error_diagnostic diagnostics =
  List.find_opt
    (fun d ->
      match d.Cabol_backend.Diagnostic.severity with
      | Cabol_backend.Diagnostic.Error -> true
      | _ -> false)
    diagnostics

let span_tuple_of_loc (loc : Cabol_backend.Diagnostic.loc) =
  ( loc.line_start,
    loc.col_start,
    loc.line_end,
    loc.col_end )

let span_tuple_of_cli_json fields =
  match List.assoc_opt "span" fields with
  | Some (`Assoc span) ->
      let integer name =
        match List.assoc_opt name span with
        | Some (`Int value) -> value
        | _ -> assert_failure ("CLI span needs " ^ name)
      in
      ( integer "line_start",
        integer "column_start",
        integer "line_end",
        integer "column_end" )
  | _ -> assert_failure "CLI diagnostic span must be an object"

let string_of_origin = function
  | Cabol_backend.Diagnostic.Parser -> "Parser"
  | Cabol_backend.Diagnostic.Resolver -> "Resolver"
  | Cabol_backend.Diagnostic.Typing -> "Typing"
  | Cabol_backend.Diagnostic.Domain -> "Domain"
  | Cabol_backend.Diagnostic.Lowering -> "Lowering"
  | Cabol_backend.Diagnostic.Backend -> "Backend"
  | Cabol_backend.Diagnostic.Artifact -> "Artifact"

(** Inverse of {!Cabol_common.Cip57.double_cbor_wrap_hex}: peel two major-type-2
    bytestring headers and return the inner Flat payload. *)
let hex_digit c =
  match c with
  | '0' .. '9' -> Char.code c - Char.code '0'
  | 'a' .. 'f' -> 10 + Char.code c - Char.code 'a'
  | 'A' .. 'F' -> 10 + Char.code c - Char.code 'A'
  | _ -> assert_failure (Printf.sprintf "invalid hex digit %C" c)

let hex_to_bytes hex =
  let length = String.length hex in
  assert_bool "compiledCode hex length is even" (length mod 2 = 0);
  let bytes = Bytes.create (length / 2) in
  for index = 0 to (length / 2) - 1 do
    let hi = hex_digit hex.[index * 2] in
    let lo = hex_digit hex.[(index * 2) + 1] in
    Bytes.set bytes index (Char.chr ((hi lsl 4) lor lo))
  done;
  bytes

let read_cbor_bytestring bytes offset =
  let length = Bytes.length bytes in
  assert_bool "CBOR bytes remain" (offset < length);
  let header = Char.code (Bytes.get bytes offset) in
  let major = header lsr 5 in
  assert_equal ~msg:"CBOR major type is bytestring" ~printer:string_of_int 2
    major;
  let additional = header land 0x1f in
  let payload_offset, payload_length =
    if additional < 24 then (offset + 1, additional)
    else if additional = 24 then (
      assert_bool "CBOR 1-byte length remains" (offset + 2 <= length);
      (offset + 2, Char.code (Bytes.get bytes (offset + 1))))
    else if additional = 25 then (
      assert_bool "CBOR 2-byte length remains" (offset + 3 <= length);
      let hi = Char.code (Bytes.get bytes (offset + 1)) in
      let lo = Char.code (Bytes.get bytes (offset + 2)) in
      (offset + 3, (hi lsl 8) lor lo))
    else if additional = 26 then (
      assert_bool "CBOR 4-byte length remains" (offset + 5 <= length);
      let b0 = Char.code (Bytes.get bytes (offset + 1)) in
      let b1 = Char.code (Bytes.get bytes (offset + 2)) in
      let b2 = Char.code (Bytes.get bytes (offset + 3)) in
      let b3 = Char.code (Bytes.get bytes (offset + 4)) in
      ( offset + 5,
        (b0 lsl 24) lor (b1 lsl 16) lor (b2 lsl 8) lor b3 ))
    else assert_failure "unsupported CBOR bytestring length form"
  in
  assert_bool "CBOR payload fits"
    (payload_offset + payload_length <= length);
  ( Bytes.sub bytes payload_offset payload_length,
    payload_offset + payload_length )

let unwrap_double_cbor_compiled_code hex =
  let outer = hex_to_bytes hex in
  let inner, after_outer = read_cbor_bytestring outer 0 in
  assert_equal ~msg:"outer CBOR consumes all compiledCode bytes"
    ~printer:string_of_int (Bytes.length outer) after_outer;
  let flat, after_inner = read_cbor_bytestring inner 0 in
  assert_equal ~msg:"inner CBOR consumes all wrapped Flat bytes"
    ~printer:string_of_int (Bytes.length inner) after_inner;
  flat

(** FC00 Flat identity. DEF-B-02 remediation note (2026-09-27): the
    original 162-byte / 8571ffec… reference recorded the residual-mode
    (forced-O3) compile whose shrinking pass DELETED may-fail preamble
    destructuring. The O3 shrink gate fix keeps that code, so the Flat
    identity grew to 192 bytes. The new values are compiler-produced
    (pluc encoder round-trip asserted below); re-establishing an
    independent Aiken encode of the corrected program is a follow-up.
    PV11 case+dropList, 2026-10-19: the identity shrank to 165 bytes
    (O3 ifThenElse->case plus tailList-chain->dropList; verdict
    unchanged per measure+guard equality).
    PV11b pair-case, 2026-10-19: the identity grew to 167 bytes (O3
    fstPair/sndPair on known pairs become one-branch cases; verdict
    unchanged per campaign equality).
    PV11b-r2 destructuring, 2026-10-20: the identity shrank to 157
    bytes (binder cases replace whole call sites; verdict unchanged
    per campaign equality).
    O3 bool-case delay elision, 2026-10-25: the identity shrank to
    148 bytes (force over Bool case with all-delay branches elided;
    verdict unchanged per campaign equality).
    O3 beta2 single-shot cleanup, 2026-10-26: the identity shrank
    to 138 bytes (post-pv11 redexes inlined; verdict unchanged).
    Lane 48r2 S5 (2026-11-03): the identity grew to 146 bytes
    (adapter index Data -> Integer; verdict unchanged per the
    route suites and the family matrix).
    Lane 48r3 B3 (2026-11-03): the Karda public array route now
    proves the shared TxInfo envelope and payload law, so the
    always-accept identity grows to 524 bytes (verdict unchanged
    per the route suites and the family matrix: own-ok accepts,
    malformed rejects).
    Lane 63 (2026-11-10): the lane-61 gates move into the route's
    own decode (no separate pre-walk), so the always-accept identity
    shrinks to 468 bytes (verdict unchanged per the ledgershape
    survey and the family matrix: own-ok accepts, malformed
    rejects).
    Lane 90 r2 item 4 (2026-11-14): the enrolled FC00 source is the
    locked rewrite (Spending narrow + require 1b), so the always-accept
    identity shrinks to 221 bytes (verdict unchanged per the family
    matrix: own-ok accepts, wrong-purpose and malformed reject).
    Lane 90 r4 narrowing (2026-11-15): the Spending narrow validates
    the retired subject shapes (outref kind/arity/index, Maybe
    kind/tag/arity, script arity 2) as ruling-18 requires, so the
    always-accept identity grows to 1076 bytes and leaves the Aiken
    221-byte bytes behind by design (verdicts agree with the retired
    residual on the full ledgershape mutant space at default and -O1,
    kinds agree at -O1 and everywhere but the 12 D2 envelope-kind
    rows at default).
    Lane 90 r7 sharing (2026-11-16): the shared walker fragments
    shrink the always-accept identity to 959 bytes (verdict unchanged
    per the route suites and the family matrix: own-ok accepts,
    malformed rejects).
    Lane 90 r7 term joins (2026-11-17): the term-level dispatch/LAnd
    thunks (TLet+TApp over shared fragments, not TLetCont) shrink
    the always-accept identity to 696 bytes (CLI==API byte-identical
    per the rebuilt-tree profile run; verdict unchanged per the
    49-row survey at 0 diffs and the 84-row pairs at 0 flips).
    Lane 90 r7 txfield floats (2026-11-17): program-scope TxInfo
    field floats shrink the identity to 460 bytes (pluc-flat ==
    blueprint-unwrap verified; verdicts per the survey at 0 diffs
    and the pairs at 0 flips).
    Lane 90 r12b (2026-11-18): the dead-binder rework (reuse openings,
    share fused walks, drop dead narrow casts/aliases, no probe swaps)
    shrinks the identity to 456 bytes (pluc-flat == blueprint-unwrap
    verified below; every non-pin assertion in the route suites holds:
    validity, guard/boundary fault classes, locked-route verdicts). *)
let fc00_aiken_flat_byte_length = 456

let fc00_aiken_flat_sha256 =
  "31800fe5b3326f6ed6c43b05bbcf2f6856ddad9e4bd8420edf5c741b5bb57374"

(** R3 HIGH2: published five-file bytes must equal API artifacts exactly
    (no LF normalize). Blueprint is CLI-built; pretty must still match API. *)
let test_published_bytes_match_api_artifacts_exactly _ =
  with_temp_dir "exact-bytes" (fun root ->
      let output = outputs root in
      let source_text = read source in
      let api =
        api_compile_located ~path:source ~output_file:output.pretty source_text
      in
      assert_bool "API compile must succeed without errors"
        (not (Cabol_backend.Diagnostic.has_error api.diagnostics));
      let artifacts =
        match api.artifacts with
        | Some arts -> arts
        | None -> assert_failure "API compile produced no artifacts"
      in
      let compact =
        match artifacts.uplc_compact_text with
        | Some text -> text
        | None -> assert_failure "API missing compact UPLC"
      in
      let source_map =
        match artifacts.source_map_v3 with
        | Some text -> text
        | None -> assert_failure "API missing source map"
      in
      let result = run_compile ~source output in
      assert_equal ~printer:string_of_int ~msg:result.stderr 0 result.status;
      let cli_pretty = read output.pretty in
      assert_equal ~msg:"published pretty equals API uplc_text"
        artifacts.uplc_text cli_pretty;
      assert_equal ~msg:"published compact equals API compact"
        compact (read output.compact);
      assert_equal ~msg:"published map equals API source_map_v3"
        source_map (read output.source_map);
      assert_equal ~msg:"published fingerprint equals API build_fingerprint"
        artifacts.build_fingerprint (read output.fingerprint))

(** R3 MEDIUM: blueprint compiledCode == wrap(flat(published_pretty)) and
    published_pretty == API uplc_text (Ada re-encode identity pattern). *)
let test_blueprint_compiled_code_matches_wrap_flat_of_api_pretty _ =
  with_temp_dir "blueprint-identity" (fun root ->
      let output = outputs root in
      let source_text = read source in
      let api =
        api_compile_located ~path:source ~output_file:output.pretty source_text
      in
      assert_bool "API compile must succeed"
        (not (Cabol_backend.Diagnostic.has_error api.diagnostics));
      let artifacts =
        match api.artifacts with
        | Some arts -> arts
        | None -> assert_failure "API compile produced no artifacts"
      in
      let result = run_compile ~source output in
      assert_equal ~printer:string_of_int ~msg:result.stderr 0 result.status;
      let published_pretty = read output.pretty in
      assert_equal ~msg:"published_pretty == API uplc_text"
        artifacts.uplc_text published_pretty;
      let compiled =
        match Yojson.Safe.from_file output.blueprint with
        | `Assoc fields -> (
            match List.assoc_opt "validators" fields with
            | Some (`List [ `Assoc validator ]) -> (
                match List.assoc_opt "compiledCode" validator with
                | Some (`String hex) -> hex
                | _ -> assert_failure "blueprint compiledCode absent")
            | _ -> assert_failure "blueprint validators shape")
        | _ -> assert_failure "blueprint root"
      in
      match pluc_flat_encode published_pretty with
      | Error cause -> assert_failure ("pluc flat of published pretty: " ^ cause)
      | Ok flat ->
          let expected =
            Cabol_common.Cip57.double_cbor_wrap_hex flat
          in
          assert_equal ~msg:"compiledCode == wrap(flat(published_pretty))"
            expected compiled)

let compare_structured_with_cli ~label ~source_text ~expected_code
    ~expected_span ~expected_origin () =
  with_temp_dir label (fun root ->
      let invalid = Filename.concat root (label ^ ".karda") in
      write invalid source_text;
      let output = outputs root in
      let api =
        api_compile_located ~path:invalid ~output_file:output.pretty source_text
      in
      assert_bool (label ^ " API must error")
        (Cabol_backend.Diagnostic.has_error api.diagnostics);
      let diagnostic =
        match first_error_diagnostic api.diagnostics with
        | Some d -> d
        | None -> assert_failure (label ^ ": missing structured Error")
      in
      assert_equal ~msg:(label ^ " structured code") expected_code
        diagnostic.code;
      assert_equal ~msg:(label ^ " structured origin")
        ~printer:string_of_origin expected_origin diagnostic.origin;
      let structured_span =
        match diagnostic.primary with
        | Some loc -> span_tuple_of_loc loc
        | None -> assert_failure (label ^ ": structured diagnostic missing span")
      in
      assert_equal ~msg:(label ^ " structured span") expected_span
        structured_span;
      let result = run_compile ~source:invalid output in
      assert_closed_diagnostic ~expected_code ~expected_span:(Some expected_span)
        result;
      match Yojson.Safe.from_string result.stderr with
      | `Assoc fields ->
          assert_equal ~msg:(label ^ " CLI code") (Some (`String expected_code))
            (List.assoc_opt "code" fields);
          assert_equal ~msg:(label ^ " CLI span vs structured") structured_span
            (span_tuple_of_cli_json fields)
      | _ -> assert_failure (label ^ ": CLI diagnostic not JSON object"))

(** R4: structured origins + CLI code/span for syntax/check/lowering. *)
let test_structured_diagnostics_match_cli_json _ =
  if !Cabol_karda.Surface.retirement_enabled then (

    compare_structured_with_cli ~label:"diag-syntax"
      ~source_text:(read source ^ "\n@@@\n") ~expected_code:"KARD-E2800"
      ~expected_span:(15, 1, 15, 1)
      ~expected_origin:Cabol_backend.Diagnostic.Parser ();
    (* FAM-1 item 5: both retired shapes refuse from the API and the
       CLI with KARD-SURFACE-RETIRED at Parser origin (raise_typed); the
       spans are the retired-shape spans, identical on both sides. *)
    compare_structured_with_cli ~label:"diag-check"
      ~source_text:"ok: tx`signatories = 1\nrequire[\"typed\"] ok\n"
      ~expected_code:"KARD-SURFACE-RETIRED" ~expected_span:(1, 1, 1, 23)
      ~expected_origin:Cabol_backend.Diagnostic.Parser ();
    compare_structured_with_cli ~label:"diag-lowering"
      ~source_text:
        "require_always_accept[\"a\"]\nrequire_always_accept[\"b\"]\n"
      ~expected_code:"KARD-SURFACE-RETIRED" ~expected_span:(1, 1, 1, 25)
      ~expected_origin:Cabol_backend.Diagnostic.Parser ()
  ) else (

    (* Retirement OFF: API and CLI agree on the older diagnostics. The
       lane's locked lexer reports the stray '@' as KARD-E2800 (measured
       on the lane's FC00 port: line 15), not main's KARD-E2001. *)
    compare_structured_with_cli ~label:"diag-syntax"
      ~source_text:(read source ^ "\n@@@\n") ~expected_code:"KARD-E2800"
      ~expected_span:(15, 1, 15, 1)
      ~expected_origin:Cabol_backend.Diagnostic.Parser ();
    compare_structured_with_cli ~label:"diag-check"
      ~source_text:"ok: tx`signatories = 1\nrequire[\"typed\"] ok\n"
      ~expected_code:"KARD-E2304" ~expected_span:(1, 5, 1, 23)
      ~expected_origin:Cabol_backend.Diagnostic.Typing ();
    compare_structured_with_cli ~label:"diag-lowering"
      ~source_text:
        "require_always_accept[\"a\"]\nrequire_always_accept[\"b\"]\n"
      ~expected_code:"KARD-E2216" ~expected_span:(1, 1, 1, 25)
      ~expected_origin:Cabol_backend.Diagnostic.Lowering ()
  )

(** R4 HIGH: unwrap FC00 compiledCode Flat and pin Aiken-independent golden
    size/sha256 (pluc encoder bytes preserved; no pluc parse-only oracle). *)
let test_fc00_unwrapped_flat_matches_aiken_golden_hash _ =
  with_temp_dir "fc00-flat-golden" (fun root ->
      let output = outputs root in
      let result = run_compile ~source output in
      assert_equal ~printer:string_of_int ~msg:result.stderr 0 result.status;
      let compiled =
        match Yojson.Safe.from_file output.blueprint with
        | `Assoc fields -> (
            match List.assoc_opt "validators" fields with
            | Some (`List [ `Assoc validator ]) -> (
                match List.assoc_opt "compiledCode" validator with
                | Some (`String hex) -> hex
                | _ -> assert_failure "blueprint compiledCode absent")
            | _ -> assert_failure "blueprint validators shape")
        | _ -> assert_failure "blueprint root"
      in
      let flat = unwrap_double_cbor_compiled_code compiled in
      assert_equal ~msg:"FC00 unwrapped Flat byte length"
        ~printer:string_of_int fc00_aiken_flat_byte_length (Bytes.length flat);
      assert_equal ~msg:"FC00 unwrapped Flat sha256 (Aiken 1.1.21 / pluc)"
        ~printer:(fun s -> s) fc00_aiken_flat_sha256
        (Cabol_common.Sha256.hex_bytes flat);
      match pluc_flat_encode (read output.pretty) with
      | Error cause -> assert_failure ("pluc flat of published pretty: " ^ cause)
      | Ok pluc_flat ->
          assert_equal ~msg:"unwrapped compiledCode Flat == pluc encoder Flat"
            ~printer:(fun b -> Cabol_common.Sha256.hex_bytes b)
            pluc_flat flat)

let suite =
  "karda-public-compile-profile"
  >::: [
         "exact installed five-output profile" >:: test_exact_installed_profile;
         "all ten enrolled routes are silent successes"
         >:: test_all_enrolled_routes_are_silent_successes;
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
         "dead binding is retained in the public artifact"
         >:: test_dead_binding_is_retained_in_public_artifact;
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
