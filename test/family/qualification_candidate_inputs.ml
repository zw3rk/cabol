(** These are measurements and byte bindings, never review or acceptance facts. *)
module Core = Qualification_candidate_core
module Os = Cabol_common.Secure_os
open Yojson.Safe.Util
let fail reason = invalid_arg ("qualification inputs: " ^ reason)
let require value reason = if not value then fail reason
let str value = `String value
let sha = Cabol_common.Sha256.hex_bytes
let get = function Ok value -> value | Error error -> fail (Os.error_message error)
let exact keys json =
  require (List.sort compare (List.map fst (to_assoc json)) = List.sort compare keys)
    "unknown, missing or duplicate fields"
let parse bytes =
  let bytes = Bytes.to_string bytes in
  Family_strict_json.check_no_duplicate_keys bytes;
  let json = Yojson.Safe.from_string bytes in
  let rec finite = function
    | `Float value -> require (Float.is_finite value) "nonfinite JSON"
    | `List values -> List.iter finite values
    | `Assoc fields -> List.iter (fun (_, value) -> finite value) fields
    | `Tuple _ | `Variant _ -> fail "nonstandard JSON"
    | _ -> () in
  finite json; json
let canonical_directory path =
  require (not (Filename.is_relative path) && Unix.realpath path = path)
    "canonical absolute directory required";
  path
let pieces path =
  require (Filename.is_relative path) "relative input path required";
  let parts = String.split_on_char '/' path in
  require (List.for_all (fun p -> p <> "" && p <> "." && p <> ".." &&
      not (String.contains p '\000')) parts) "invalid input path";
  parts
let read directory relative =
  let rec walk fd = function
    | [] -> fail "empty input path"
    | [name] ->
        let file = get (Os.open_regular_at_nofollow fd name) in
        let info = get (Os.descriptor_info file) in
        if info.uid <> Unix.geteuid () || info.nlink <> 1 then (
          ignore (Os.close file); fail "input ownership or hard link");
        let channel = Unix.in_channel_of_descr file in
        Fun.protect ~finally:(fun () -> close_in_noerr channel) (fun () ->
            let length = in_channel_length channel in
            require (length <= 16 * 1024 * 1024) "input exceeds byte limit";
            really_input_string channel length |> Bytes.of_string)
    | name :: rest ->
        let child = get (Os.open_directory_at_nofollow fd name) in
        Fun.protect ~finally:(fun () -> ignore (Os.close child)) (fun () -> walk child rest) in
  let fd = get (Os.open_directory_nofollow directory) in
  Fun.protect ~finally:(fun () -> ignore (Os.close fd)) (fun () -> walk fd (pieces relative))
let binary path = In_channel.with_open_bin path In_channel.input_all |> Bytes.of_string |> sha
let descriptor directory json =
  exact ["path"; "bytes"; "sha256"] json;
  let path = member "path" json |> to_string in
  let bytes = read directory path in
  require (member "bytes" json = `Int (Bytes.length bytes) && member "sha256" json = str (sha bytes))
    "input descriptor differs from actual bytes";
  path, bytes

type t = { inputs : Yojson.Safe.t; producer : Yojson.Safe.t;
           files : (string * bytes) list; reads : (string * string * bytes) list;
           binaries : (string * string) list; sources : Yojson.Safe.t list;
           source_files : (string * bytes) list }
let json t = t.inputs
let provenance t = t.producer
let payloads t = List.map (fun (name, bytes) -> name, Bytes.copy bytes) t.files
let verify t =
  List.iter (fun (directory, path, bytes) ->
      require (Bytes.equal bytes (read directory path)) ("input changed: " ^ path)) t.reads;
  List.iter (fun (path, digest) -> require (binary path = digest) "producer/compiler executable changed") t.binaries

let capture ~repo_root ~closure_root ~commit ~tree ~executables
    ~source_directory ~preview_directory ~frozen_directory =
  let source_directory = canonical_directory source_directory
  and preview_directory = canonical_directory preview_directory
  and frozen_directory = canonical_directory frozen_directory
  and closure_root = canonical_directory closure_root in
  let files = ref [] and reads = ref [] in
  let copy directory relative name =
    let bytes = read directory relative in
    require (not (List.mem_assoc name !files)) "duplicate copied input name";
    files := (name, bytes) :: !files;
    reads := (directory, relative, Bytes.copy bytes) :: !reads;
    Core.file_descriptor name bytes, bytes in
  let manifest directory name =
    let desc, bytes = copy directory "UNACCEPTED.json" name in
    desc, parse bytes, bytes in
  let census, _ = copy repo_root "test/family/family_contract_coverage.json" "input-census.json"
  and frozen_cases, _ = copy repo_root "test/family/frozen_semantic_cases.json" "input-frozen-cases.json" in
  let source_manifest, source, _ = manifest source_directory "input-source-observations.json"
  and preview_manifest, preview, _ = manifest preview_directory "input-document-preview.json"
  and frozen_manifest, frozen, frozen_bytes = manifest frozen_directory "input-frozen-document-preview.json" in
  exact ["schema"; "status"; "producer"; "policy_preview"; "generic_vectors"; "evidence"; "sources"] source;
  require (member "schema" source = str "cabol.family.source-observations/1" &&
           member "status" source = str "UNACCEPTED") "source sidecar schema/status";
  let policy_preview = member "policy_preview" source in
  exact ["directory"; "manifest_sha256"] policy_preview;
  require (member "directory" policy_preview = str frozen_directory &&
           member "manifest_sha256" policy_preview = str (sha frozen_bytes)) "source policy preview binding";
  let emitter = Filename.concat closure_root "_build/default/test/family/emit_cell_evidence.exe" in
  let emitter_sha = binary emitter in
  let source_producer = member "producer" source in
  exact ["path"; "sha256_before"; "sha256_after"] source_producer;
  require (member "path" source_producer = str emitter &&
           member "sha256_before" source_producer = str emitter_sha &&
           member "sha256_after" source_producer = str emitter_sha) "source emitter is not the actual archive compiler";
  List.iter (fun value ->
      exact ["schema"; "status"; "files"; "r3_sha256"; "observations_sha256"; "proposed_rows"] value;
      require (member "schema" value = str "cabol.family.unaccepted-document-preview/1" &&
               member "status" value = str "UNACCEPTED") "preview schema/status") [preview; frozen];
  List.iter (fun key -> require (member key preview = member key frozen)
      ("frozen and bound preview differ: " ^ key)) ["schema"; "status"; "files"; "r3_sha256"; "proposed_rows"];
  let sources = member "sources" source |> to_list in
  require (List.length sources = 53) "source sidecar must contain fifty-three sources";
  let source_descriptors = member "evidence" source :: List.concat_map (fun row ->
      exact ["compile"; "reference_observations"] row;
      let compile = member "compile" row in
      List.map (fun field -> member field compile) ["source"; "policy_bytes"; "pretty_uplc"]) sources in
  let source_files = List.map (descriptor source_directory) source_descriptors |> List.sort compare in
  let source_names = List.map fst source_files in
  require (List.length source_names = 160 &&
           List.length (List.sort_uniq compare source_names) = 160 &&
           List.for_all (fun path -> List.length (pieces path) = 1) source_names)
    "sidecar payload inventory";
  require (List.sort compare (Array.to_list (Sys.readdir source_directory)) =
           List.sort compare ("UNACCEPTED.json" :: source_names)) "unlisted sidecar files";
  let source_payloads = List.map (fun (path, bytes) ->
      let payload, copied = copy source_directory path ("source-" ^ path) in
      require (Bytes.equal bytes copied) "sidecar payload changed while copying";
      `Assoc ["path", str path; "payload", payload]) source_files in
  let previews = member "files" preview |> to_list |> List.map (descriptor preview_directory) |> List.sort compare in
  require (List.length previews = 22 && List.length (List.sort_uniq compare (List.map fst previews)) = 22)
    "twenty-two unique preview documents required";
  let preview_payloads = List.mapi (fun index (path, bytes) ->
      require (Bytes.equal bytes (read frozen_directory path)) "frozen document bytes differ";
      reads := (frozen_directory, path, Bytes.copy bytes) :: !reads;
      let payload, copied = copy preview_directory path (Printf.sprintf "preview-%03d" index) in
      require (Bytes.equal bytes copied) "preview payload changed while copying";
      `Assoc ["path", str path; "payload", payload]) previews in
  let executables = List.sort compare executables in
  require (List.map fst executables = ["adabasic"; "cardalog"; "karda"; "pascard"])
    "four compiler inventory";
  let executable_rows = List.map (fun (name, digest) ->
      let path = Filename.concat closure_root ("_build/install/default/bin/" ^ name) in
      require (binary path = digest) "archive compiler hash mismatch";
      path, digest, `Assoc ["name", str name; "path", str path; "sha256", str digest]) executables in
  let exporter = Unix.realpath Sys.executable_name in
  let exporter_sha = binary exporter in
  let t = {
    inputs = `Assoc ["schema", str "cabol.family.qualification-inputs/1";
        "compiler_source", `Assoc ["commit", str commit; "tree", str tree];
        "census", census; "frozen_cases", frozen_cases;
        "source_observations", `Assoc ["manifest", source_manifest; "payloads", `List source_payloads];
        "document_preview", `Assoc ["frozen_manifest", frozen_manifest;
            "manifest", preview_manifest; "payloads", `List preview_payloads]];
    producer = `Assoc ["schema", str "cabol.family.qualification-producer/1";
        "exporter", `Assoc ["path", str exporter; "sha256", str exporter_sha];
        "compiler_closure", `Assoc ["directory", str closure_root; "commit", str commit;
            "tree", str tree; "executables", `List (List.map (fun (_,_,row) -> row) executable_rows)];
        "source_observations_directory", str source_directory;
        "document_preview_directory", str preview_directory;
        "frozen_document_preview_directory", str frozen_directory];
    files = List.sort compare !files; reads = !reads; sources; source_files;
    binaries = (exporter, exporter_sha) :: (emitter, emitter_sha) ::
      List.map (fun (path, digest, _) -> path, digest) executable_rows } in
  verify t; t

let check_same_compile ~sources ~payloads ~source_path ~source ~pretty =
  let matches = List.filter (fun row ->
      member "source_path" (member "compile" row) = str source_path) sources in
  require (List.length matches = 1) "candidate source absent or duplicated in same-compile sidecar";
  let compile = member "compile" (List.hd matches) in
  let side_bytes field = member field compile |> member "path" |> to_string
      |> fun path -> List.assoc path payloads in
  require (Bytes.equal (side_bytes "source") source) "selected source bytes differ";
  require (Bytes.equal (side_bytes "pretty_uplc") pretty)
    "same-compile sidecar UPLC differs from accepted generation"

let bind_candidate t candidate =
  let row = Core.row candidate in
  let source_path = member "source" row |> member "path" |> to_string in
  let payloads = Core.payloads candidate in
  let generation_bytes generation field =
    member field generation |> member "payload" |> member "file" |> to_string
    |> fun path -> List.assoc path payloads in
  member "generations" row |> to_list |> List.iter (fun generation ->
      check_same_compile ~sources:t.sources ~payloads:t.source_files ~source_path
        ~source:(generation_bytes generation "source") ~pretty:(generation_bytes generation "pretty"))

module For_test = struct
  let parse = parse
  let descriptor = descriptor
  let check_same_compile = check_same_compile
end
