open OUnit2

module Profiles = Test_profiles
module D1 = Profiles.Driver
module D2 = Driver_d2_core_testable.Make (Profiles.D1)

let sha text = Cabol_common.Sha256.hex_string text
let bytes text = Bytes.of_string text

module Synthetic_evidence = struct
  type t = Driver_d3_core_testable.evidence_model
  let model value = value
end

module Synthetic_driver = struct
  type run = D2.Run.t
  type error = D2.error
  type snapshot = D2.Snapshot.t
  type observation = D2.Snapshot.Observation.t
  type output = D2.Snapshot.Output.t
  type entry = Profiles.D1.Entry.t

  let consume = D2.Run.consume
  let error_code = D2.error_code
  let error_message = D2.error_message
  let observations = D2.Snapshot.observations
  let entry = D2.Snapshot.Observation.entry
  let status value = match D2.Snapshot.Observation.status value with
    | D2.Exited code -> `Exited code
    | D2.Signaled signal -> `Signaled signal
  let disposition value = match D2.Snapshot.Observation.disposition value with
    | D2.Success -> "success"
    | D2.Controlled_reject -> "controlled-reject"
    | D2.Evidence_error -> "evidence-error"
  let stdout = D2.Snapshot.Observation.stdout
  let stderr = D2.Snapshot.Observation.stderr
  let outputs = D2.Snapshot.Observation.outputs
  let output_kind value = match D2.Snapshot.Output.kind value with
    | Driver_d1_core_testable.Uplc -> "uplc"
    | Driver_d1_core_testable.Compact_uplc -> "compact-uplc"
    | Driver_d1_core_testable.Source_map -> "source-map"
    | Driver_d1_core_testable.Fingerprint -> "fingerprint"
    | Driver_d1_core_testable.Blueprint -> "blueprint"
    | Driver_d1_core_testable.Flat -> "flat"
    | Driver_d1_core_testable.Double_cbor -> "double-cbor"
  let output_path = D2.Snapshot.Output.path
  let output_presence value = match D2.Snapshot.Output.presence value with
    | D2.Snapshot.Missing -> `Missing
    | D2.Snapshot.Present -> `Present
  let output_bytes = D2.Snapshot.Output.bytes
  let output_length = D2.Snapshot.Output.length
  let output_sha256 value =
    Option.map Cabol_family_evidence.Sha256_hex.to_string
      (D2.Snapshot.Output.sha256 value)
  let route_id = Profiles.D1.Entry.route_id
  let case_id = D1.entry_case_id
  let case_class = D1.entry_case_class
  let route_profile_id value =
    let Profiles.Profile_id value = D1.entry_profile_id value in value
  let route_profile_sha256 = Profiles.D1.Entry.route_profile_sha256
  let logical_source = Profiles.D1.Entry.logical_source
  let source_path = D1.entry_source_path
end

module D3 = Driver_d3_core_testable.Make (Synthetic_evidence) (Synthetic_driver)

let counter = ref 0

let fresh_temp () =
  incr counter;
  let marker = Filename.temp_file (Printf.sprintf "cabol-d3-%d-" !counter) ".tmp" in
  Sys.remove marker;
  Unix.mkdir marker 0o700;
  Unix.realpath marker

let rec remove_tree path =
  try
    match (Unix.lstat path).Unix.st_kind with
    | Unix.S_DIR ->
        let directory = Unix.opendir path in
        let names =
          Fun.protect ~finally:(fun () -> Unix.closedir directory) (fun () ->
              let rec loop values =
                try
                  let value = Unix.readdir directory in
                  if value = "." || value = ".." then loop values
                  else loop (value :: values)
                with End_of_file -> values
              in
              loop [])
        in
        List.iter (fun name -> remove_tree (Filename.concat path name)) names;
        Unix.rmdir path
    | _ -> Unix.unlink path
  with Unix.Unix_error (Unix.ENOENT, _, _) -> ()

let with_temp action =
  let root = fresh_temp () in
  Fun.protect ~finally:(fun () -> remove_tree root) (fun () -> action root)

let read path =
  let channel = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr channel) (fun () ->
      really_input_string channel (in_channel_length channel))

let tree_snapshot root =
  let rec walk relative =
    let path = if relative = "" then root else Filename.concat root relative in
    let stats = Unix.lstat path in
    match stats.Unix.st_kind with
    | Unix.S_DIR ->
        let here = (relative, "directory", stats.Unix.st_perm land 0o777, "") in
        let children = Sys.readdir path |> Array.to_list |> List.sort String.compare in
        here :: List.concat_map
          (fun name -> walk (if relative = "" then name else relative ^ "/" ^ name))
          children
    | Unix.S_REG ->
        [relative, "file", stats.Unix.st_perm land 0o777, read path]
    | _ -> [relative, "unsafe", stats.Unix.st_perm land 0o777, ""]
  in
  walk ""

let mkdir path = Unix.mkdir path 0o700

let write path value =
  let channel = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out channel)
    (fun () -> output_string channel value);
  Unix.chmod path 0o600

let copy_executable source destination =
  let input_channel = open_in_bin source in
  let output_channel = open_out_bin destination in
  Fun.protect
    ~finally:(fun () -> close_in_noerr input_channel; close_out_noerr output_channel)
    (fun () ->
      let buffer = Bytes.create 65536 in
      let rec loop () =
        match input input_channel buffer 0 (Bytes.length buffer) with
        | 0 -> ()
        | count -> output output_channel buffer 0 count; loop ()
      in
      loop ());
  Unix.chmod destination 0o700

let manifest records =
  let tokens = "cabol.family.driver-manifest" :: "1"
               :: string_of_int (List.length records) :: List.concat records in
  String.concat "\000" tokens ^ "\000"

let discover id basis path suffix = ["discover-root"; id; basis; path; suffix]
let case id class_name root path = ["case"; id; class_name; root; path]
let route id case_id profile = ["route"; id; case_id; profile]

type fixture = {
  root : string;
  artifact_parent : string;
  destination_parent : string;
  manifest_path : string;
}

let helper_path () =
  Filename.concat (Filename.dirname Sys.executable_name) "d2_helper.exe"
  |> Unix.realpath

let fixture root ?(positive = "publish") ?(invalid = "family-diag") () =
  let make leaf = let path = Filename.concat root leaf in mkdir path; path in
  let discover_root = make "discover"
  and artifact_parent = make "artifacts"
  and destination_parent = make "published"
  and bin = make "bin" in
  copy_executable (helper_path ()) (Filename.concat bin "tool");
  write (Filename.concat discover_root "valid.pascard") positive;
  write (Filename.concat discover_root "invalid.pascard") invalid;
  let manifest_path = Filename.concat root "manifest.bin" in
  write manifest_path
    (manifest
       [ discover "sources" "cwd-relative" "discover" ".pascard";
         case "invalid" "invalid" "sources" "invalid.pascard";
         case "positive" "positive" "sources" "valid.pascard";
         route "invalid-route" "invalid" "test.publish";
         route "positive-route" "positive" "test.publish" ]);
  { root; artifact_parent; destination_parent; manifest_path }

let prepare fixture =
  match
    D1.prepare_internal ~cwd:fixture.root ~path_value:"bin"
      ~manifest_path:"manifest.bin" ~artifact_parent:"artifacts" ()
  with
  | Ok value -> value
  | Error value ->
      assert_failure (D1.error_code value ^ ": " ^ D1.error_message value)

(* No D3 case tests the route timeout (test_driver_d2 does); the wall limit
   only has to exceed a fixture route's run time. It was 2 s, and under a
   loaded batch gate the positive route of "precommit faults clean staging"
   exceeded it (route-timeout), so the limit is 30 s. *)
let policy =
  Driver_d2_core_testable.
    { wall_seconds=30.0; output_bytes=4096; term_grace_seconds=0.05;
      group_settle_seconds=0.5; descendant_settle_seconds=0.03 }

let execute ?(jobs=1) fixture =
  match D2.execute_with ~jobs ~policy (prepare fixture) with
  | Ok value -> value
  | Error value ->
      assert_failure (D2.error_code value ^ ": " ^ D2.error_message value)

let exact path text =
  Driver_d3_core_testable.
    { evidence_path=path; evidence_bytes=bytes text;
      evidence_length=String.length text; evidence_sha256=sha text }

let payload text =
  Driver_d3_core_testable.
    { payload_bytes=bytes text; payload_length=String.length text;
      payload_sha256=sha text }

let tool state =
  Driver_d3_core_testable.
    { tool_name="pluc"; tool_version=Some "1.2.3"; tool_state=state }

let serialization role =
  if role = "validated-flat" then
    Driver_d3_core_testable.
      { serialization_role=role; serialization_state="unavailable";
        serialization_bytes=None; serialization_length=None;
        serialization_sha256=None;
        serialization_reason=Some "validator unavailable";
        serialization_tool=tool "unsupported" }
  else
    let value = role ^ "-bytes" in
    Driver_d3_core_testable.
      { serialization_role=role; serialization_state="observed";
        serialization_bytes=Some (bytes value);
        serialization_length=Some (String.length value);
        serialization_sha256=Some (sha value);
        serialization_reason=None; serialization_tool=tool "available" }

let evidence () =
  let artifacts =
    [ "uplc", "artifacts/out.uplc", "(program 1.1.0 (con unit ()))";
      "compact-uplc", "artifacts/out.compact.uplc",
        "(program 1.1.0(con unit()))";
      "source-map", "artifacts/out.uplc.map",
        {|{"version":3,"sources":["valid.pascard"]}|};
      "fingerprint", "artifacts/out.fingerprint", "fingerprint-v1";
      "blueprint", "artifacts/out.blueprint", "blueprint-v1" ]
    |> List.map (fun (artifact_kind, path, text) ->
        Driver_d3_core_testable.
          { artifact_kind; artifact_file=exact path text })
    |> Array.of_list
  in
  let vector =
    Driver_d3_core_testable.
      { vector_id="accept-one"; vector_purpose="spending";
        vector_route_profile_id="test.publish";
        vector_input=payload "input-one"; vector_context=payload "context-one";
        vector_expected="accept"; vector_actual="accept";
        vector_tool=tool "supported"; vector_sha256=sha "vector-one";
        r4_sha256=sha "r4-one";
        vector_cost=
          { cost_state="uncosted"; cpu=None; memory=None; ledger_era=None;
            cost_model_sha256=None; cost_reason=Some "fixture is synthetic";
            cost_tool=tool "available" };
        vector_serializations=
          [|serialization "raw-flat"; serialization "validated-flat";
            serialization "double-cbor"|] }
  in
  Driver_d3_core_testable.
    { language_id="pascard"; language_version="test";
      route_profile_id="test.publish"; cell_id="fc01"; purpose="spending";
      operation="compile"; specialization_id=None;
      route_profile_sha256=String.make 64 'e';
      generation_sha256=sha "generation";
      artifact_group_sha256=sha "artifact-group";
      source=exact "sources/valid.pascard" "publish";
      invalid_source=
        { invalid_file=exact "sources/invalid.pascard" "family-diag";
          diagnostic_code="PASC-E1001"; diagnostic_span=(1, 1, 1, 7) };
      artifacts; retained_set_sha256=sha "retained-set";
      fact_root=sha "fact-root"; vectors=[|vector|] }

let get_ok = function
  | Ok value -> value
  | Error value ->
      assert_failure (D3.error_code value ^ ": " ^ D3.error_message value)

let assert_error_at code location = function
  | Ok _ -> assert_failure ("expected " ^ code)
  | Error value ->
      assert_equal ~msg:(D3.error_message value) ~printer:Fun.id
        code (D3.error_code value);
      assert_equal ~msg:(D3.error_message value) ~printer:Fun.id
        location (D3.error_location value)

let test_public_surface_exists _ =
  ignore Cabol_family_driver.Driver_d3.publish;
  ignore Cabol_family_driver.Driver_d3.validate_against;
  assert_bool "D3 facade is linked" true

let publish fixture ?(jobs=1) ?hooks evidence =
  let run = execute ~jobs fixture in
  match hooks with
  | None ->
      D3.publish ~destination_parent:fixture.destination_parent
        ~destination_leaf:"bundle" ~evidence ~run
  | Some hooks ->
      D3.publish_with ~hooks ~destination_parent:fixture.destination_parent
        ~destination_leaf:"bundle" ~evidence ~run ()

let evidence_with_invalid text =
  let value = evidence () in
  Driver_d3_core_testable.
    { value with
      invalid_source=
        { value.invalid_source with
          invalid_file=exact "sources/invalid.pascard" text } }

(** Direct red/green coverage for validate_family_invalid_diagnostic's bytes
    path: empty stdout as bytes, stderr decoded to string, LF-terminated
    diagnostic JSON accepted, and non-empty stdout / malformed JSON rejected. *)
let test_family_diagnostic_valid_newline_terminated_json _ =
  with_temp @@ fun root ->
  let fixture = fixture root ~invalid:"family-diag" () in
  let publication =
    publish fixture (evidence_with_invalid "family-diag") |> get_ok
  in
  let directory = D3.Publication.directory publication in
  let stdout = read (Filename.concat directory "commands/invalid.stdout") in
  let stderr = read (Filename.concat directory "commands/invalid.stderr") in
  assert_equal ~printer:Fun.id "" stdout;
  assert_bool "invalid stderr must end with LF"
    (String.length stderr > 0 && stderr.[String.length stderr - 1] = '\n');
  let body = String.sub stderr 0 (String.length stderr - 1) in
  let json = Yojson.Basic.from_string body in
  assert_equal ~printer:Fun.id "cabol.family.diagnostic/v1"
    Yojson.Basic.Util.(json |> member "schema" |> to_string);
  assert_equal ~printer:Fun.id "PASC-E1001"
    Yojson.Basic.Util.(json |> member "code" |> to_string);
  assert_equal D3.Durable (D3.Publication.durability publication)

let test_family_diagnostic_rejects_nonempty_stdout_bytes _ =
  with_temp @@ fun root ->
  let fixture = fixture root ~invalid:"family-diag-stdout" () in
  assert_error_at "invalid-route-stdout-not-empty" "invalid-route"
    (publish fixture (evidence_with_invalid "family-diag-stdout"))

let test_family_diagnostic_rejects_malformed_json _ =
  with_temp @@ fun root ->
  let fixture = fixture root ~invalid:"family-diag-bad-json" () in
  assert_error_at "invalid-route-diagnostic-json" "invalid-route"
    (publish fixture (evidence_with_invalid "family-diag-bad-json"))

let test_exact_receipt_last_publication _ = with_temp @@ fun root ->
  let fixture = fixture root () in
  let events = ref [] in
  let hooks =
    { Driver_d3_core_testable.no_hooks with
      event=(fun event -> events := event :: !events) }
  in
  let publication = publish fixture ~hooks (evidence ()) |> get_ok in
  assert_equal D3.Durable (D3.Publication.durability publication);
  assert_equal ~printer:Fun.id
    "b3d8f0ec344a8c295376b5cf2b251196d45c7965d0cc3ad0b7106154671877bf"
    (D3.Publication.content_sha256 publication
     |> Cabol_family_evidence.Sha256_hex.to_string);
  let directory = D3.Publication.directory publication in
  assert_bool "final destination is visible" (Sys.file_exists directory);
  assert_bool "D2 artifact root was consumed"
    (Array.length (Sys.readdir fixture.artifact_parent) = 0);
  let file_events =
    List.rev !events
    |> List.filter (fun event -> String.starts_with ~prefix:"create-file:" event)
  in
  assert_equal "create-file:receipt.json" (List.hd (List.rev file_events));
  [ "sources/valid"; "sources/invalid"; "artifacts/out.uplc";
    "artifacts/out.compact.uplc"; "artifacts/out.uplc.map";
    "artifacts/out.fingerprint"; "artifacts/out.blueprint";
    "commands/positive.stdout"; "commands/positive.stderr";
    "commands/invalid.stdout"; "commands/invalid.stderr";
    "vectors/accept-one/input"; "vectors/accept-one/context";
    "vectors/accept-one/raw-flat"; "vectors/accept-one/double-cbor";
    "receipt.json" ]
  |> List.iter (fun relative ->
         assert_bool relative (Sys.file_exists (Filename.concat directory relative)));
  let receipt = D3.Publication.receipt_bytes publication in
  let json = Yojson.Safe.from_string (Bytes.to_string receipt) in
  assert_equal "cabol.family.publication-d3/v1"
    Yojson.Safe.Util.(json |> member "schema" |> to_string);
  assert_equal "sources:valid.pascard"
    Yojson.Safe.Util.(json |> member "source_logical_path" |> to_string);
  assert_equal "sources:invalid.pascard"
    Yojson.Safe.Util.(json |> member "invalid_source_logical_path" |> to_string);
  assert_equal "PASC-E1001"
    Yojson.Safe.Util.(json |> member "invalid_diagnostic" |> member "code"
                      |> to_string);
  assert_equal 7
    Yojson.Safe.Util.(json |> member "invalid_diagnostic" |> member "column_end"
                      |> to_int);
  assert_equal "uncosted"
    Yojson.Safe.Util.(json |> member "vectors" |> index 0 |> member "cost"
                      |> member "state" |> to_string);
  assert_equal "unavailable"
    Yojson.Safe.Util.(json |> member "vectors" |> index 0
                      |> member "serializations" |> index 2
                      |> member "state" |> to_string);
  let copied = D3.Publication.receipt_bytes publication in
  Bytes.set copied 0 'X';
  assert_equal '{' (Bytes.get (D3.Publication.receipt_bytes publication) 0);
  tree_snapshot directory |> List.iter (fun (relative, kind, mode, _) ->
      let expected = if kind = "directory" then 0o700 else 0o600 in
      assert_equal ~msg:relative ~printer:string_of_int expected mode)

let test_public_snapshot_then_same_run_publishes _ = with_temp @@ fun root ->
  let fixture = fixture root () in
  let run = execute fixture in
  let snapshot =
    match D2.Run.snapshot run with
    | Ok value -> value
    | Error error ->
        assert_failure (D2.error_code error ^ ": " ^ D2.error_message error)
  in
  assert_equal 2 (List.length (D2.Snapshot.observations snapshot));
  assert_bool "public snapshot keeps D2 artifacts live"
    (Array.length (Sys.readdir fixture.artifact_parent) = 1);
  let publication =
    D3.publish ~destination_parent:fixture.destination_parent
      ~destination_leaf:"bundle" ~evidence:(evidence ()) ~run
    |> get_ok
  in
  assert_equal D3.Durable (D3.Publication.durability publication);
  assert_bool "D3 consumed the same snapshotted run"
    (Array.length (Sys.readdir fixture.artifact_parent) = 0);
  ignore
    (D3.validate_against ~evidence:(evidence ())
       ~directory:(D3.Publication.directory publication)
     |> get_ok)

let test_serial_and_parallel_content_identity _ =
  let content jobs = with_temp @@ fun root ->
    let fixture = fixture root () in
    let publication = publish fixture ~jobs (evidence ()) |> get_ok in
    (D3.Publication.receipt_bytes publication |> Bytes.to_string,
     tree_snapshot (D3.Publication.directory publication))
  in
  assert_equal (content 1) (content 8)

let test_validate_exact_publication _ = with_temp @@ fun root ->
  let fixture = fixture root () in
  let evidence = evidence () in
  let published = publish fixture evidence |> get_ok in
  let validated =
    D3.validate_against ~evidence ~directory:(D3.Publication.directory published)
    |> get_ok
  in
  assert_equal D3.Parent_sync_uncertain (D3.Publication.durability validated);
  assert_equal
    (Cabol_family_evidence.Sha256_hex.to_string
       (D3.Publication.content_sha256 published))
    (Cabol_family_evidence.Sha256_hex.to_string
       (D3.Publication.content_sha256 validated));
  assert_equal
    (Cabol_family_evidence.Sha256_hex.to_string
       (D3.Publication.receipt_sha256 published))
    (Cabol_family_evidence.Sha256_hex.to_string
       (D3.Publication.receipt_sha256 validated))

let validate_mutation mutate expected_code expected_location _ = with_temp @@ fun root ->
  let fixture = fixture root () in
  let evidence = evidence () in
  let published = publish fixture evidence |> get_ok in
  let directory = D3.Publication.directory published in
  mutate directory;
  assert_error_at expected_code (expected_location directory)
    (D3.validate_against ~evidence ~directory)

let test_validator_rejects_changed_and_unsafe_files _ =
  validate_mutation
    (fun directory -> write (Filename.concat directory "artifacts/out.uplc")
        "(program 1.1.0 (con unit (x)))")
    "publication-file-digest"
    (fun _ -> "artifacts/out.uplc") ();
  validate_mutation
    (fun directory ->
      let path = Filename.concat directory "artifacts/out.uplc" in
      Unix.unlink path;
      Unix.symlink "/dev/null" path)
    "publication-entry-unsafe"
    (fun _ -> "artifacts/out.uplc") ();
  validate_mutation
    (fun directory ->
      let path = Filename.concat directory "artifacts/out.uplc" in
      let outside = Filename.concat (Filename.dirname directory) "hardlink-source" in
      write outside "(program 1.1.0 (con unit ()))";
      Unix.unlink path;
      Unix.link outside path)
    "publication-file-identity"
    (fun directory -> Filename.concat directory "artifacts/out.uplc") ();
  validate_mutation
    (fun directory -> write (Filename.concat directory "unexpected") "residue")
    "publication-file-set"
    Fun.id ();
  validate_mutation
    (fun directory -> Unix.chmod (Filename.concat directory "vectors") 0o755)
    "publication-directory-mode"
    (fun _ -> "vectors") ()

let test_validator_rejects_receipt_and_evidence_substitution _ =
  validate_mutation
    (fun directory -> write (Filename.concat directory "receipt.json") "{}")
    "receipt-schema"
    (fun _ -> "receipt.schema") ();
  with_temp (fun root ->
      let fixture = fixture root () in
      let evidence = evidence () in
      let published = publish fixture evidence |> get_ok in
      let substituted = { evidence with fact_root=sha "other-fact-root" } in
      assert_error_at "receipt-content-mismatch" "receipt.json"
        (D3.validate_against ~evidence:substituted
           ~directory:(D3.Publication.directory published)))

let test_validator_rejects_malformed_exit_status _ = with_temp @@ fun root ->
  let fixture = fixture root () in
  let evidence = evidence () in
  let published = publish fixture evidence |> get_ok in
  let receipt = D3.Publication.receipt_path published in
  let json = Yojson.Safe.from_file receipt in
  let json = match json with
    | `Assoc fields ->
        `Assoc (List.map (fun (name, value) ->
            if name <> "routes" then name, value
            else name,
              (match value with
               | `List routes ->
                   `List (List.map (function
                       | `Assoc route when List.assoc_opt "case_class" route
                                            = Some (`String "invalid") ->
                           `Assoc (("status", `String "exited:not-a-number")
                                   :: List.remove_assoc "status" route)
                       | route -> route) routes)
               | value -> value)) fields)
    | value -> value
  in
  write receipt (Yojson.Safe.to_string json);
  assert_error_at "receipt-route-outcome" "invalid"
    (D3.validate_against ~evidence ~directory:(D3.Publication.directory published))

let test_validator_detects_directory_replacement _ =
  with_temp (fun root ->
      let fixture = fixture root () in
      let evidence = evidence () in
      let published = publish fixture evidence |> get_ok in
      let directory = D3.Publication.directory published in
      let moved = directory ^ ".moved" in
      let hooks =
        { Driver_d3_core_testable.no_hooks with
          event=(fun label ->
              if label = "validation-after-root-open" then begin
                Unix.rename directory moved;
                mkdir directory
              end) }
      in
      assert_error_at "publication-directory-changed" directory
        (D3.validate_with ~hooks ~evidence ~directory ());
      assert_bool "validator deleted moved publication"
        (Sys.file_exists (Filename.concat moved "receipt.json")));
  with_temp (fun root ->
      let fixture = fixture root () in
      let evidence = evidence () in
      let published = publish fixture evidence |> get_ok in
      let directory = D3.Publication.directory published in
      let vectors = Filename.concat directory "vectors" in
      let moved = vectors ^ ".moved" in
      let hooks =
        { Driver_d3_core_testable.no_hooks with
          event=(fun label ->
              if label = "validation-after-directory-open:vectors" then begin
                Unix.rename vectors moved;
                mkdir vectors
              end) }
      in
      assert_error_at "publication-directory-changed" "vectors"
        (D3.validate_with ~hooks ~evidence ~directory ());
      assert_bool "validator deleted moved nested directory"
        (Sys.file_exists (Filename.concat moved "accept-one/input")))

let test_observer_sees_absent_or_complete _ = with_temp @@ fun root ->
  let fixture = fixture root () in
  let run = execute fixture in
  let reached = Atomic.make false and release = Atomic.make false in
  let hooks =
    { Driver_d3_core_testable.no_hooks with
      event=(fun label ->
          if label = "before-rename" then begin
            Atomic.set reached true;
            while not (Atomic.get release) do
              ignore (Unix.select [] [] [] 0.001)
            done
          end) }
  in
  let task = Domain.spawn (fun () ->
      D3.publish_with ~hooks ~destination_parent:fixture.destination_parent
        ~destination_leaf:"bundle" ~evidence:(evidence ()) ~run ()) in
  while not (Atomic.get reached) do ignore (Unix.select [] [] [] 0.001) done;
  let destination = Filename.concat fixture.destination_parent "bundle" in
  assert_bool "destination became visible before atomic rename"
    (not (Sys.file_exists destination));
  Atomic.set release true;
  let publication = Domain.join task |> get_ok in
  assert_bool "receipt is absent after visible commit"
    (Sys.file_exists (D3.Publication.receipt_path publication));
  ignore
    (D3.validate_against ~evidence:(evidence ()) ~directory:destination |> get_ok)

let test_destination_race_never_overwrites _ = with_temp @@ fun root ->
  let fixture = fixture root () in
  let destination = Filename.concat fixture.destination_parent "bundle" in
  let hooks =
    { Driver_d3_core_testable.no_hooks with
      event=(fun label -> if label = "before-rename" then mkdir destination) }
  in
  assert_error_at "publication-commit-failed" "bundle"
    (publish fixture ~hooks (evidence ()));
  assert_bool "racing destination was overwritten"
    (Sys.is_directory destination);
  assert_bool "racing destination received a receipt"
    (not (Sys.file_exists (Filename.concat destination "receipt.json")));
  assert_equal ["bundle"]
    (Sys.readdir fixture.destination_parent |> Array.to_list)

let test_parent_replacement_stops_commit _ = with_temp @@ fun root ->
  let fixture = fixture root () in
  let moved = fixture.destination_parent ^ ".moved" in
  let hooks =
    { Driver_d3_core_testable.no_hooks with
      event=(fun label ->
          if label = "before-rename" then begin
            Unix.rename fixture.destination_parent moved;
            mkdir fixture.destination_parent
          end) }
  in
  assert_error_at "destination-parent-changed" fixture.destination_parent
    (publish fixture ~hooks (evidence ()));
  assert_equal [] (Sys.readdir fixture.destination_parent |> Array.to_list);
  assert_equal [] (Sys.readdir moved |> Array.to_list)

let test_staging_replacement_stops_commit _ = with_temp @@ fun root ->
  let fixture = fixture root () in
  let stage = ".fixed-stage" in
  let moved = Filename.concat fixture.destination_parent ".moved-stage" in
  let stage_path = Filename.concat fixture.destination_parent stage in
  let hooks =
    { Driver_d3_core_testable.no_hooks with
      staging_leaf=(fun _ -> Some stage);
      event=(fun label ->
          if label = "before-rename" then begin
            Unix.rename stage_path moved;
            mkdir stage_path
          end) }
  in
  assert_error_at "publication-cleanup-residue" "staging"
    (publish fixture ~hooks (evidence ()));
  assert_bool "staging race created a final destination"
    (not (Sys.file_exists (Filename.concat fixture.destination_parent "bundle")));
  assert_equal [] (Sys.readdir moved |> Array.to_list);
  assert_bool "replacement stage was deleted"
    (Sys.is_directory stage_path);
  assert_equal [".fixed-stage"; ".moved-stage"]
    (Sys.readdir fixture.destination_parent |> Array.to_list
     |> List.sort String.compare)

let test_post_rename_events_never_rollback_commit _ =
  with_temp (fun root ->
      let fixture = fixture root () in
      let committed = Filename.concat fixture.destination_parent "committed" in
      let destination = Filename.concat fixture.destination_parent "bundle" in
      let hooks =
        { Driver_d3_core_testable.no_hooks with
          event=(fun label ->
              if label = "after-rename" then begin
                Unix.rename destination committed;
                mkdir destination
              end);
          fault=(fun label -> String.equal label "after-rename") }
      in
      ignore (publish fixture ~hooks (evidence ()) |> get_ok);
      assert_bool "post-commit destination replacement was deleted"
        (Sys.is_directory destination);
      assert_bool "committed receipt was rolled back"
        (Sys.file_exists (Filename.concat committed "receipt.json")));
  with_temp (fun root ->
      let fixture = fixture root () in
      let moved_parent = fixture.destination_parent ^ ".after-commit" in
      let hooks =
        { Driver_d3_core_testable.no_hooks with
          event=(fun label ->
              if label = "after-rename" then begin
                Unix.rename fixture.destination_parent moved_parent;
                mkdir fixture.destination_parent;
                raise (Failure "post-commit hook")
              end) }
      in
      ignore (publish fixture ~hooks (evidence ()) |> get_ok);
      assert_bool "committed publication disappeared with its moved parent"
        (Sys.file_exists (Filename.concat moved_parent "bundle/receipt.json"));
      assert_equal [] (Sys.readdir fixture.destination_parent |> Array.to_list))

let test_initial_parent_replacement_is_detected _ = with_temp @@ fun root ->
  let fixture = fixture root () in
  let moved = fixture.destination_parent ^ ".before-open" in
  let run = execute fixture in
  let hooks =
    { Driver_d3_core_testable.no_hooks with
      event=(fun label ->
          if label = "before-parent-open" then begin
            Unix.rename fixture.destination_parent moved;
            mkdir fixture.destination_parent
          end) }
  in
  assert_error_at "destination-parent-changed" fixture.destination_parent
    (D3.publish_with ~hooks ~destination_parent:fixture.destination_parent
       ~destination_leaf:"bundle" ~evidence:(evidence ()) ~run ());
  ignore (D2.Run.release run);
  assert_equal [] (Sys.readdir moved |> Array.to_list);
  assert_equal [] (Sys.readdir fixture.destination_parent |> Array.to_list)

let test_final_stage_verification_rejects_mutations _ =
  let run_case code location mutate = with_temp @@ fun root ->
    let fixture = fixture root () in
    let stage = ".verified-stage" in
    let stage_path = Filename.concat fixture.destination_parent stage in
    let hooks =
      { Driver_d3_core_testable.no_hooks with
        staging_leaf=(fun _ -> Some stage);
        event=(fun label -> if label = "before-rename" then mutate stage_path) }
    in
    assert_error_at code location (publish fixture ~hooks (evidence ()));
    assert_bool "mutated staging tree created a final destination"
      (not (Sys.file_exists (Filename.concat fixture.destination_parent "bundle")))
  in
  run_case "publication-cleanup-directory-failed" "staging"
    (fun stage -> write (Filename.concat stage "extra") "foreign");
  run_case "staging-directory-changed" "vectors"
    (fun stage -> Unix.chmod (Filename.concat stage "vectors") 0o755);
  run_case "publication-cleanup-directory-failed" "artifacts" (fun stage ->
      Unix.link (Filename.concat stage "artifacts/out.uplc")
        (Filename.concat stage "artifacts/borrowed"));
  run_case "publication-cleanup-directory-failed" "staging"
    (fun stage -> Unix.symlink "/dev/null" (Filename.concat stage "unsafe"));
  run_case "staging-file-changed" "artifacts/out.uplc" (fun stage ->
      let path = Filename.concat stage "artifacts/out.uplc" in
      let original = read path in
      write path (String.make (String.length original) 'X'))

let test_unsafe_destinations_fail_before_consuming _ =
  with_temp (fun root ->
      let fixture = fixture root () in
      let run = execute fixture in
      assert_error_at "destination-invalid" "destination"
        (D3.publish ~destination_parent:fixture.destination_parent
           ~destination_leaf:"../escape" ~evidence:(evidence ()) ~run);
      ignore (D2.Run.release run));
  with_temp (fun root ->
      let fixture = fixture root () in
      Unix.chmod fixture.destination_parent 0o755;
      let run = execute fixture in
      assert_error_at "destination-parent-invalid" fixture.destination_parent
        (D3.publish ~destination_parent:fixture.destination_parent
           ~destination_leaf:"bundle" ~evidence:(evidence ()) ~run);
      ignore (D2.Run.release run))

let test_preexisting_destination_does_not_consume_run _ = with_temp @@ fun root ->
  let fixture = fixture root () in
  mkdir (Filename.concat fixture.destination_parent "bundle");
  let run = execute fixture in
  assert_error_at "destination-exists" "bundle"
    (D3.publish ~destination_parent:fixture.destination_parent
       ~destination_leaf:"bundle" ~evidence:(evidence ()) ~run);
  match D2.Run.release run with
  | Ok () -> ()
  | Error value -> assert_failure (D2.error_message value)

let test_source_and_artifact_mismatch_fail_before_publication _ =
  with_temp (fun root ->
      let fixture = fixture root () in
      let value = evidence () in
      let changed = bytes "changed" in
      let source =
        { value.source with evidence_bytes=changed;
          evidence_length=Bytes.length changed; evidence_sha256=sha "changed" }
      in
      assert_error_at "source-evidence-mismatch"
        (Filename.concat fixture.root "discover/valid.pascard")
        (publish fixture { value with source }));
  with_temp (fun root ->
      let fixture = fixture root () in
      let value = evidence () in
      let source = { value.source with evidence_path="other/valid.pascard" } in
      assert_error_at "logical-source-mismatch" "positive-route"
        (publish fixture { value with source }));
  with_temp (fun root ->
      let fixture = fixture root ~positive:"one-output" () in
      let value = evidence () in
      let source = exact "sources/valid.pascard" "one-output" in
      let plan = prepare fixture in
      let positive =
        D1.entries plan
        |> List.find (fun entry -> D1.entry_case_class entry = `Positive)
      in
      let expected_path = D1.entry_outputs positive |> fun outputs -> snd outputs.(0) in
      let run = match D2.execute_with ~policy plan with
        | Ok value -> value
        | Error value -> assert_failure (D2.error_message value)
      in
      assert_error_at "artifact-missing" expected_path
        (D3.publish ~destination_parent:fixture.destination_parent
           ~destination_leaf:"bundle" ~evidence:{ value with source } ~run))

let test_precommit_faults_leave_no_destination_or_stage _ =
  let labels = with_temp @@ fun root ->
    let fixture = fixture root () in
    let events = ref [] in
    let hooks =
      { Driver_d3_core_testable.no_hooks with
        event=(fun event -> events := event :: !events) }
    in
    ignore (publish fixture ~hooks (evidence ()) |> get_ok);
    List.rev !events |> List.filter (fun label -> label <> "after-rename")
  in
  labels |> List.iter (fun label ->
      with_temp @@ fun root ->
      let fixture = fixture root () in
      let hooks =
        { Driver_d3_core_testable.no_hooks with
          fault=(fun candidate -> String.equal candidate label) }
      in
      assert_error_at "publication-fault" label
        (publish fixture ~hooks (evidence ()));
      assert_bool "fault left a final destination"
        (not (Sys.file_exists (Filename.concat fixture.destination_parent "bundle")));
      assert_equal [] (Array.to_list (Sys.readdir fixture.destination_parent)))

let test_publication_size_boundaries _ =
  let limit = D3.publication_total_size_limit
  and file_limit = D3.publication_file_size_limit in
  assert_bool "exact receipt file limit was rejected"
    (D3.publication_file_size_accepts file_limit);
  assert_bool "oversize receipt was accepted"
    (not (D3.publication_file_size_accepts (file_limit + 1)));
  assert_bool "exact combined publication limit was rejected"
    (D3.publication_size_accepts ~used:(limit - 7) ~next:7);
  assert_bool "receipt byte beyond combined limit was accepted"
    (not (D3.publication_size_accepts ~used:(limit - 7) ~next:8));
  assert_bool "negative size was accepted"
    (not (D3.publication_size_accepts ~used:0 ~next:(-1)))

let test_oversize_output_never_publishes _ = with_temp @@ fun root ->
  let fixture = fixture root () in
  let value = evidence () in
  let oversized = Bytes.make (D3.publication_file_size_limit + 1) 'X' in
  let vector = value.vectors.(0) in
  let vector_input =
    { Driver_d3_core_testable.payload_bytes=oversized;
      payload_length=Bytes.length oversized;
      payload_sha256=Cabol_common.Sha256.hex_bytes oversized }
  in
  let value = { value with vectors=[|{ vector with vector_input }|] } in
  assert_error_at "publication-size-limit" "publication"
    (publish fixture value);
  assert_equal [] (Sys.readdir fixture.destination_parent |> Array.to_list)

let test_leaf_only_logical_paths_fail_typed_and_nonconsuming _ =
  let run_case change = with_temp @@ fun root ->
    let fixture = fixture root () in
    let run = execute fixture in
    assert_error_at "invalid-evidence-path" "evidence.source"
      (D3.publish ~destination_parent:fixture.destination_parent
         ~destination_leaf:"bundle" ~evidence:(change (evidence ())) ~run);
    (match D2.Run.release run with
     | Ok () -> ()
     | Error value -> assert_failure (D2.error_message value));
    assert_equal [] (Sys.readdir fixture.destination_parent |> Array.to_list)
  in
  run_case (fun value ->
      { value with source={ value.source with evidence_path="valid.pascard" } });
  run_case (fun value ->
      let invalid_file =
        { value.invalid_source.invalid_file with evidence_path="invalid.pascard" }
      in
      { value with
        invalid_source={ value.invalid_source with invalid_file } })

let test_parent_fsync_failure_is_committed_uncertain _ = with_temp @@ fun root ->
  let fixture = fixture root () in
  let hooks =
    { Driver_d3_core_testable.no_hooks with
      fault=(fun label -> String.equal label "fsync-parent") }
  in
  let publication = publish fixture ~hooks (evidence ()) |> get_ok in
  assert_equal D3.Parent_sync_uncertain (D3.Publication.durability publication);
  assert_bool "committed destination vanished after parent fsync fault"
    (Sys.file_exists (D3.Publication.receipt_path publication))

let suite =
  "driver-d3" >::: [
    "public surface exists" >:: test_public_surface_exists;
    "family diagnostic valid newline-terminated json"
    >:: test_family_diagnostic_valid_newline_terminated_json;
    "family diagnostic rejects nonempty stdout bytes"
    >:: test_family_diagnostic_rejects_nonempty_stdout_bytes;
    "family diagnostic rejects malformed json"
    >:: test_family_diagnostic_rejects_malformed_json;
    "exact receipt-last publication" >:: test_exact_receipt_last_publication;
    "public snapshot then same-run publication"
    >:: test_public_snapshot_then_same_run_publishes;
    "serial parallel identity" >:: test_serial_and_parallel_content_identity;
    "validate exact publication" >:: test_validate_exact_publication;
    "validator rejects changed and unsafe files"
    >:: test_validator_rejects_changed_and_unsafe_files;
    "validator rejects receipt and evidence substitution"
    >:: test_validator_rejects_receipt_and_evidence_substitution;
    "validator rejects malformed exit status"
    >:: test_validator_rejects_malformed_exit_status;
    "validator detects directory replacement"
    >:: test_validator_detects_directory_replacement;
    "observer sees absent or complete" >:: test_observer_sees_absent_or_complete;
    "destination race never overwrites" >:: test_destination_race_never_overwrites;
    "parent replacement stops commit" >:: test_parent_replacement_stops_commit;
    "staging replacement stops commit" >:: test_staging_replacement_stops_commit;
    "post-rename events never roll back commit"
    >:: test_post_rename_events_never_rollback_commit;
    "initial parent replacement is detected"
    >:: test_initial_parent_replacement_is_detected;
    "final stage verification rejects mutations"
    >:: test_final_stage_verification_rejects_mutations;
    "unsafe destinations are non-consuming"
    >:: test_unsafe_destinations_fail_before_consuming;
    "preexisting destination is non-consuming"
    >:: test_preexisting_destination_does_not_consume_run;
    "source and artifact mismatch"
    >:: test_source_and_artifact_mismatch_fail_before_publication;
    "precommit faults clean staging"
    >:: test_precommit_faults_leave_no_destination_or_stage;
    "publication size boundaries" >:: test_publication_size_boundaries;
    "oversize output never publishes" >:: test_oversize_output_never_publishes;
    "leaf-only logical paths fail typed and nonconsuming"
    >:: test_leaf_only_logical_paths_fail_typed_and_nonconsuming;
    "parent fsync committed uncertain"
    >:: test_parent_fsync_failure_is_committed_uncertain;
  ]

let () = run_test_tt_main suite
