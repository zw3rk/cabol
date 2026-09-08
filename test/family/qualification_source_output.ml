(** No review verdict or acceptance fields are produced here. *)
module Artifact = Cabol_backend.Backend_artifacts
module Eval = Cabol_backend.Eval_reference
module U = Cabol_uplc.Uplc_ast
let fail reason = invalid_arg ("qualification source output: " ^ reason)
let require condition reason = if not condition then fail reason
let sha = Cabol_common.Sha256.hex_string
let read path = In_channel.with_open_bin path In_channel.input_all
let encode value = Yojson.Safe.to_string value ^ "\n"
let str value = `String value
let descriptor name bytes = `Assoc ["path", str name; "bytes", `Int (String.length bytes); "sha256", str (sha bytes)]
let json path =
  let bytes = read path in
  Family_strict_json.check_no_duplicate_keys bytes;
  Yojson.Safe.from_string bytes

let policy_bytes ~repo_root ~preview ~relative =
  match preview with
  | None -> read (Filename.concat repo_root relative)
  | Some directory ->
      let envelope = json (Filename.concat directory "UNACCEPTED.json") in
      let open Yojson.Safe.Util in
      require (List.sort compare (List.map fst (to_assoc envelope)) =
               ["files"; "observations_sha256"; "proposed_rows"; "r3_sha256"; "schema"; "status"])
        "unknown or missing policy preview fields";
      require (member "r3_sha256" envelope = str (sha (read
          (Filename.concat repo_root "src/family_evidence/cabol_family_evidence.ml"))))
        "policy preview R3 source drift";
      require (member "schema" envelope = str "cabol.family.unaccepted-document-preview/1" &&
               member "status" envelope = str "UNACCEPTED") "policy snapshot is not an unaccepted preview";
      let listed = member "files" envelope |> to_list |> List.filter (fun row -> member "path" row = str relative) in
      require (List.length listed = 1) "policy snapshot entry missing or duplicated";
      let bytes = read (Filename.concat directory relative) in
      let fields = List.hd listed |> to_assoc in
      require (List.sort compare (List.map fst fields) = ["bytes"; "path"; "sha256"] &&
               List.assoc "path" fields = str relative &&
               List.assoc "bytes" fields = `Int (String.length bytes) &&
               List.assoc "sha256" fields = str (sha bytes)) "policy snapshot bytes changed";
      bytes

type t = { directory : string; program_path : string; program_sha256 : string; mutable files : string list;
           mutable sources : (string * Yojson.Safe.t * Yojson.Safe.t list ref) list;
           policy_preview : (string * string) option; mutable closed : bool }
let write t name bytes =
  require (not t.closed && Filename.basename name = name && name <> "" &&
           not (List.mem name t.files)) "invalid or repeated sidecar filename";
  let channel = open_out_gen [Open_wronly; Open_creat; Open_excl; Open_binary] 0o600
      (Filename.concat t.directory name) in
  t.files <- name :: t.files;
  Fun.protect ~finally:(fun () -> close_out_noerr channel)
    (fun () -> output_string channel bytes; flush channel; Unix.fsync (Unix.descr_of_out_channel channel));
  descriptor name bytes

let start ~repo_root ~destination ~policy_preview =
  let policy_preview = Option.map (fun directory ->
      require (not (Filename.is_relative directory) && Unix.realpath directory = directory)
        "canonical policy preview directory required";
      directory, sha (read (Filename.concat directory "UNACCEPTED.json"))) policy_preview in
  let parent = Filename.dirname destination in
  require (not (Filename.is_relative destination) && parent = Unix.realpath parent)
    "canonical absolute temporary destination required";
  let inside root path = path = root || String.starts_with ~prefix:(root ^ "/") path in
  require (List.exists (fun root -> inside (Unix.realpath root) parent)
             [Filename.get_temp_dir_name (); "/tmp"] &&
           not (inside (Unix.realpath repo_root) destination)) "destination must be outside checkout under temporary storage";
  let rec ancestors directory =
    require (not (List.exists (fun marker -> Sys.file_exists (Filename.concat directory marker))
                    [".git"; "dune-project"; "receipt.json"])) "checkout/publication destination";
    let previous = Filename.dirname directory in
    if previous <> directory then ancestors previous in
  ancestors parent;
  Unix.mkdir destination 0o700;
  {directory = destination; program_path = Sys.executable_name;
   program_sha256 = sha (read Sys.executable_name); files = []; sources = []; policy_preview; closed = false}

let rec data_json = function
  | U.B bytes -> `List [str "b"; str (Bytes.to_seq bytes |> List.of_seq
      |> List.map (fun byte -> Printf.sprintf "%02x" (Char.code byte)) |> String.concat "")]
  | U.I integer -> `List [str "i"; `Intlit (Z.to_string integer)]
  | U.Constr (tag, fields) -> `List [str "c"; `Intlit (Z.to_string tag); `List (List.map data_json fields)]
  | U.DataList values -> `List [str "l"; `List (List.map data_json values)]
  | U.Map pairs -> `List [str "m"; `List (List.map (fun (a,b) -> `List [data_json a; data_json b]) pairs)]

let record t ~source_path ~language ~policy ~source ~policy_bytes artifacts =
  require (not (List.exists (fun (path,_,_) -> path = source_path) t.sources)) "duplicate source";
  let prefix = policy ^ "-" ^ language ^ "-" ^ Filename.remove_extension (Filename.basename source_path) in
  let pretty = write t (prefix ^ ".uplc") artifacts.Artifact.uplc_text in
  let source_file = write t (prefix ^ ".source") source in
  let policy_file = write t (prefix ^ ".SPEC.md") policy_bytes in
  let rec parameters count = function U.Lambda (_, body) -> parameters (count + 1) body | _ -> count in
  let observations = ref [] in
  let row = `Assoc ["source_path", str source_path; "language", str language; "policy", str policy;
      "source", source_file; "policy_bytes", policy_file; "pretty_uplc", pretty;
      "outer_lambdas", `Int (parameters 0 artifacts.uplc_program.term);
      "effective_optimization", str (Cabol_common.Optimization_level.to_string artifacts.effective_optimization);
      "residual_mode", (match artifacts.residual_mode with None -> `Null
        | Some mode -> str (Artifact.string_of_residual_mode mode))] in
  t.sources <- (source_path, row, observations) :: t.sources;
  fun group id input outcome ->
    let outcome_kind = match outcome with
      | Eval.Success (Eval.VConst U.Unit) -> "success-unit"
      | Eval.Success (Eval.VClosure _) -> "success-closure"
      | Eval.Success _ -> "success-other"
      | Eval.Failure _ -> "failure"
      | Eval.Unsupported _ -> "unsupported" in
    let key = group ^ "/" ^ id in
    require (not (List.exists (fun row -> Yojson.Safe.Util.member "key" row = str key) !observations))
      "duplicate reference observation";
    observations := `Assoc ["key", str key; "input", data_json input;
        "application", str "one Data argument via Eval_reference.evaluate_validator_with_data";
        "outcome_kind", str outcome_kind; "outcome", str (Eval.string_of_outcome outcome)] :: !observations

let abort t =
  if not t.closed then (
    List.iter (fun name -> Sys.remove (Filename.concat t.directory name)) t.files;
    Unix.rmdir t.directory;
    t.closed <- true)

let verify_inputs t =
  require (sha (read t.program_path) = t.program_sha256) "producer executable changed";
  Option.iter (fun (directory, digest) ->
      require (sha (read (Filename.concat directory "UNACCEPTED.json")) = digest)
        "frozen policy preview manifest changed") t.policy_preview

let validate_generic ~vectors ~observations =
  let table = List.map (fun (id, input) -> "generic/" ^ id, data_json input) vectors in
  require (List.length table = 12 && List.length (List.sort_uniq compare (List.map fst table)) = 12)
    "exact twelve distinct generic vectors required";
  let rows = List.filter_map (fun row ->
      let open Yojson.Safe.Util in
      let key = member "key" row |> to_string in
      if String.starts_with ~prefix:"generic/" key then Some (key, member "input" row) else None) observations in
  (* Parse through the same JSON representation: data_json uses Intlit for
     arbitrary-precision Data integers; readers may decode small ones as Int. *)
  let canonical value = Yojson.Safe.to_string value in
  let normalize rows = List.map (fun (key, input) -> key, canonical input) rows |> List.sort compare in
  require (normalize rows = normalize table) "generic reference input differs from actual emitter vectors"

module For_test = struct
  let validate_generic = validate_generic
end

let finish t ~vectors ~evidence =
  require (not t.closed && List.length t.sources = 53) "exact fifty-three sources required";
  verify_inputs t;
  List.iter (fun (_, _, observations) -> validate_generic ~vectors ~observations:!observations) t.sources;
  let vector_ids = Yojson.Safe.Util.member "vector_ids" (Yojson.Safe.from_string evidence) in
  require (vector_ids = `List (List.map (fun (id, _) -> str id) vectors)) "machine/generic vector inventory mismatch";
  let evidence_file = write t "cell_evidence.json" evidence in
  let sources = List.sort (fun (a,_,_) (b,_,_) -> compare a b) t.sources |> List.map (fun (_,row,observations) ->
      `Assoc ["compile", row; "reference_observations", `List (List.rev !observations)]) in
  ignore (write t "UNACCEPTED.json" (encode (`Assoc [
      "schema", str "cabol.family.source-observations/1"; "status", str "UNACCEPTED";
      "producer", `Assoc ["path", str t.program_path; "sha256_before", str t.program_sha256;
          "sha256_after", str t.program_sha256];
      "policy_preview", (match t.policy_preview with None -> `Null
        | Some (directory, digest) -> `Assoc ["directory", str directory; "manifest_sha256", str digest]);
      "generic_vectors", `List (List.map (fun (id, input) ->
          `Assoc ["id", str id; "input", data_json input]) vectors);
      "evidence", evidence_file; "sources", `List sources])));
  t.closed <- true
