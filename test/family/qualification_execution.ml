(** Private process provenance, checked against the already accepted pair. *)
module E = Cabol_family_evidence
module R2 = E.Artifact_receipt_r2
module R3 = E.Retained_vector_r3
module Input = E.Publication_input_d3
module R5 = E.Reproducibility_r5
module D1 = Cabol_family_driver.Driver_d1
module D2 = Cabol_family_driver.Driver_d2
module D3 = Cabol_family_driver.Driver_d3
module Core = Qualification_candidate_core
module Seam = Live_d123_composition_seam
module Runner = L4_public_route_runner

exception Rejected of string
let require condition reason = if not condition then raise (Rejected reason)
let sha bytes = Cabol_common.Sha256.hex_bytes bytes
let str value = `String value
let read path =
  let info = Unix.lstat path in
  require (info.Unix.st_kind = Unix.S_REG && info.st_nlink = 1 &&
           info.st_uid = Unix.geteuid () && info.st_size <= 16 * 1024 * 1024)
    ("invalid retained regular file: " ^ path);
  In_channel.with_open_bin path In_channel.input_all |> Bytes.of_string

(* Freeze raw process evidence while the live generation is still owned.  R3
   roots bind outcomes, not stdout/stderr; later export must not silently accept
   a changed stream merely because it has the same semantic outcome. *)
type retained = { directory : string; captured : (string * bytes) list }
let freeze directory =
  Seam.qualification_measure "freeze-retained" @@ fun () ->
  try
    let count = ref 0 and size = ref 0 in
    let rec walk relative depth =
      require (depth <= 2) "retained directory nesting";
      let path = if relative = "" then directory else Filename.concat directory relative in
      let info = Unix.lstat path in
      require (info.st_uid = Unix.geteuid ()) "retained evidence owner";
      match info.st_kind with
      | Unix.S_DIR ->
          Sys.readdir path |> Array.to_list |> List.sort compare
          |> List.concat_map (fun leaf ->
              let next = if relative = "" then leaf else Filename.concat relative leaf in
              walk next (depth + 1))
      | Unix.S_REG ->
          incr count;
          require (!count <= 1024) "retained file count limit";
          let bytes = read path in
          size := !size + Bytes.length bytes;
          require (!size <= 128 * 1024 * 1024) "retained byte limit";
          [relative, bytes]
      | _ -> raise (Rejected "retained evidence contains a nonregular entry")
    in
    let captured = walk "" 0 in
    require (captured <> []) "empty retained evidence";
    Ok {directory; captured}
  with
  | Rejected reason | Sys_error reason -> Error reason
  | Unix.Unix_error (error, operation, path) ->
      Error (operation ^ ": " ^ path ^ ": " ^ Unix.error_message error)

let validate_retained retained =
  Seam.qualification_measure "validate-retained" @@ fun () ->
  match freeze retained.directory with
  | Error reason -> raise (Rejected reason)
  | Ok current -> require (current.captured = retained.captured)
      "retained process evidence changed after live capture"

let read_retained retained relative =
  match List.assoc_opt relative retained.captured with
  | None -> raise (Rejected ("missing live retained file: " ^ relative))
  | Some bytes -> Bytes.copy bytes

(* Created only by the live publication owner, while the accepted member and
   its actual execution are held together. Pair capture cannot relabel fields. *)
type generation = {
  member : Input.Accepted.t;
  publication : D3.Publication.t;
  snapshot : D2.Snapshot.t;
  retained : retained;
  compiler_path : string;
  compiler_before : string;
  jobs : int;
  invocation_directories : string list;
}
let generation_directory generation = generation.retained.directory
let seal_generation ~member ~publication ~snapshot ~directory ~compiler_path
    ~compiler_before ~jobs =
  try
    require (jobs >= 1 && jobs <= 8) "invalid live job count";
    require (String.length compiler_before = 64) "missing live compiler hash";
    (match D3.validate_against ~evidence:member ~directory:(D3.Publication.directory publication) with
     | Ok _ -> () | Error _ -> raise (Rejected "live publication/member mismatch"));
    let retained = match freeze directory with
      | Ok value -> value | Error reason -> raise (Rejected reason) in
    let invocation_directories = D2.Snapshot.observations snapshot |> List.map (fun observation ->
        D2.Snapshot.Observation.entry observation |> D1.Entry.artifact_directory) in
    require (List.length invocation_directories = 2 &&
             List.length (List.sort_uniq compare invocation_directories) = 2)
      "invalid live compiler invocation set";
    Ok {member; publication; snapshot; retained; compiler_path; compiler_before;
        jobs; invocation_directories}
  with Rejected reason -> Error reason

type t = { json : Yojson.Safe.t; files : (string * bytes) list }
let json t = t.json
let files t = List.map (fun (name, bytes) -> name, Bytes.copy bytes) t.files

let capture ~route ~reproducible ~generation_a ~generation_b
    ~publication_a ~publication_b ~compiler_sha256 =
  try
    let binds input publication generation =
      require (Input.Accepted.fact_root input = Input.Accepted.fact_root generation.member &&
               R2.Accepted.generation (Input.Accepted.artifact_receipt input) =
               R2.Accepted.generation (Input.Accepted.artifact_receipt generation.member))
        "live execution belongs to another accepted generation";
      require (D3.Publication.directory publication = D3.Publication.directory generation.publication &&
               D3.Publication.receipt_sha256 publication = D3.Publication.receipt_sha256 generation.publication)
        "live execution belongs to another publication invocation"
    in
    binds (R5.Reproducible.first reproducible) publication_a generation_a;
    binds (R5.Reproducible.second reproducible) publication_b generation_b;
    require (generation_a.retained.directory <> generation_b.retained.directory &&
             D3.Publication.directory publication_a <> D3.Publication.directory publication_b &&
             not (List.exists (fun path -> List.mem path generation_b.invocation_directories)
                    generation_a.invocation_directories)) "A/B execution identities must be distinct";
    let prefix = String.concat "-" [Runner.Route.policy route;
        Runner.Route.language route; Runner.Route.variant route] in
    let payloads = ref [] in
    let retain label role bytes =
      let name = prefix ^ "-" ^ label ^ "-process-" ^ role in
      require (Filename.basename name = name) "invalid process payload name";
      require (not (List.mem_assoc name !payloads)) "duplicate process payload";
      payloads := (name, Bytes.copy bytes) :: !payloads;
      Core.file_descriptor name bytes
    in
    let generation label input live =
      let snapshot = live.snapshot and retained = live.retained
      and compiler_before = live.compiler_before and compiler_path = live.compiler_path
      and jobs = live.jobs in
      validate_retained retained;
      let directory = retained.directory in
      require (compiler_before = compiler_sha256 &&
               Seam.executable_sha256 compiler_path = Some compiler_sha256)
        "compiler binary changed or differs from installed closure";
      let receipt = Input.Accepted.artifact_receipt input in
      let pretty = R2.Accepted.pretty_uplc receipt |> R2.File_fact.bytes in
      let invalid = R2.Accepted.invalid_source receipt in
      let diagnostic = E.Family_diagnostic_v1.make
          ~code:(R2.Invalid_source.diagnostic_code invalid)
          ~span:(R2.Invalid_source.diagnostic_span invalid)
        |> E.Family_diagnostic_v1.encode_stderr |> Bytes.of_string in
      let observations = D2.Snapshot.observations snapshot in
      require (List.length observations = 2) "compiler observation set";
      let classes = List.map (fun observation -> D2.Snapshot.Observation.entry observation
          |> D1.Entry.case_class) observations |> List.sort compare in
      require (classes = List.sort compare [`Positive; `Invalid]) "compiler case classes";
      let compiler_rows = List.map (fun observation ->
          let entry = D2.Snapshot.Observation.entry observation in
          let argv = D1.Entry.argv entry in
          require (Array.length argv > 0 && Unix.realpath argv.(0) = Unix.realpath compiler_path)
            "compiler argv executable mismatch";
          require (E.Route_profile_id.to_string (D1.Entry.route_profile_id entry) =
                   Runner.Route.route_profile_id route) "compiler observation route mismatch";
          let name, source, expected_status = match D1.Entry.case_class entry with
            | `Positive -> "positive", R2.Accepted.source receipt, D2.Exited 0
            | `Invalid -> "invalid", R2.Invalid_source.file invalid, D2.Exited 2
            | `Negative -> raise (Rejected "unexpected compiler case") in
          require (D2.Snapshot.Observation.status observation = expected_status) "compiler terminal status";
          require (Seam.logical_to_r2_path (D1.Entry.logical_source entry) = Some (R2.File_fact.path source))
            "compiler source path mismatch";
          if name = "invalid" then (
            require (Bytes.length (D2.Snapshot.Observation.stdout observation) = 0) "invalid stdout";
            require (Bytes.equal (D2.Snapshot.Observation.stderr observation) diagnostic) "invalid diagnostic bytes");
          let outputs = D2.Snapshot.Observation.outputs observation |> Array.to_list |> List.map (fun output ->
              let bytes = D2.Snapshot.Output.bytes output in
              let expected = match D2.Snapshot.Output.kind output with
                | D1.Uplc -> Some (R2.Accepted.pretty_uplc receipt |> R2.File_fact.bytes)
                | D1.Compact_uplc -> Some (R2.Accepted.compact_uplc receipt |> R2.File_fact.bytes)
                | D1.Source_map -> Some (R2.Accepted.source_map receipt |> R2.File_fact.bytes)
                | D1.Fingerprint -> Some (R2.Accepted.fingerprint receipt |> R2.File_fact.bytes)
                | D1.Blueprint -> R2.Accepted.blueprint receipt |> R2.Optional_file.file
                    |> Option.map R2.File_fact.bytes
                | _ -> raise (Rejected "unexpected compiler artifact kind") in
              require (bytes = if name = "positive" then expected else None) "compiler artifact drift";
              `Assoc ["path", str (D2.Snapshot.Output.path output);
                      "sha256", (match bytes with None -> `Null | Some bytes -> str (sha bytes))]) in
          `Assoc ["case", str name; "argv", `List (Array.to_list argv |> List.map str);
                  "cwd", str (D1.Entry.cwd entry); "source_path", str (D1.Entry.source_path entry);
                  "status", str (if name = "positive" then "exit:0" else "exit:2");
                  "stdout", retain label (name ^ "-stdout") (D2.Snapshot.Observation.stdout observation);
                  "stderr", retain label (name ^ "-stderr") (D2.Snapshot.Observation.stderr observation);
                  "outputs", `List outputs]) observations in
      let vectors = Input.Accepted.retained_vectors input |> R3.Complete_set.vectors
        |> Array.to_list |> List.sort (fun a b -> compare
            (R3.Vector.id a |> R3.Vector_id.to_string) (R3.Vector.id b |> R3.Vector_id.to_string)) in
      let vector_rows = List.map (fun vector ->
          let id = R3.Vector.id vector |> R3.Vector_id.to_string in
          let base = Filename.concat directory id in
          let info = Unix.lstat base in
          require (info.st_kind = Unix.S_DIR && info.st_uid = Unix.geteuid ()) "retained vector directory";
          require (Array.to_list (Sys.readdir base) |> List.sort compare =
                   ["input.uplc"; "observation.json"; "stderr"; "stdout"]) "retained vector file set";
          let observed_input = read_retained retained (Filename.concat id "input.uplc") in
          require (Bytes.equal observed_input pretty) "retained vector artifact mismatch";
          let raw = read_retained retained (Filename.concat id "observation.json") in
          Family_strict_json.check_no_duplicate_keys (Bytes.to_string raw);
          let json = Yojson.Safe.from_string (Bytes.to_string raw) in
          let fields = Yojson.Safe.Util.to_assoc json in
          require (List.map fst fields |> List.sort compare = List.sort compare
              ["cwd"; "argv"; "status"; "message"; "wall_seconds"; "retained_input";
               "program_sha256_before"; "program_sha256_after"]) "retained process schema";
          let field key = List.assoc key fields in
          let argv = field "argv" |> Yojson.Safe.Util.to_list |> List.map Yojson.Safe.Util.to_string in
          let program = match argv with
            | [program; "--timeout"; "15"; "--arg"; context; _input_path] ->
                require (Bytes.equal (Bytes.of_string context)
                           (R3.Vector.context vector |> R3.Exact_bytes.bytes)) "retained context mismatch";
                program
            | _ -> raise (Rejected "retained evaluator argv") in
          require (field "retained_input" = str "input.uplc" && field "message" = `Null &&
                   field "wall_seconds" = `Int 20) "retained invocation metadata";
          let before = field "program_sha256_before" |> Yojson.Safe.Util.to_string in
          require (String.length before = 64 && field "program_sha256_after" = str before &&
                   Seam.executable_sha256 program = Some before) "retained evaluator binary mismatch";
          require (R3.Vector.tool vector |> R3.Tool.name |> R3.Tool_name.to_string = "pluc")
            "retained evaluator tool mismatch";
          let stdout = read_retained retained (Filename.concat id "stdout") and stderr = read_retained retained (Filename.concat id "stderr") in
          let status = field "status" |> Yojson.Safe.Util.to_string in
          let exit_code = match String.split_on_char ':' status with
            | ["exit"; code] -> int_of_string code
            | _ -> raise (Rejected "nonterminal retained evaluator status") in
          let actual_accept = exit_code = 0 && Seam.contains_unit stdout in
          require ((match R3.Vector.actual vector with
                    | R3.Actual_accept -> actual_accept
                    | R3.Actual_reject -> not actual_accept
                    | _ -> false)) "retained actual outcome mismatch";
          `Assoc ["id", str id; "input_sha256", str (sha observed_input);
                  "observation", retain label (id ^ "-observation.json") raw;
                  "stdout", retain label (id ^ "-stdout") stdout;
                  "stderr", retain label (id ^ "-stderr") stderr]) vectors in
      `Assoc ["label", str label; "jobs", `Int jobs;
              "generation", str (Input.Accepted.artifact_receipt input |> R2.Accepted.generation
                  |> R2.Generation.exact_bytes |> Bytes.to_string);
              "retained_directory", str directory;
              "publication_directory", str (D3.Publication.directory live.publication);
              "invocation_directories", `List (List.map str live.invocation_directories);
              "compiler_path", str compiler_path; "compiler_sha256_before", str compiler_before;
              "compiler_sha256_after", str compiler_sha256;
              "compiler_observations", `List compiler_rows; "vector_observations", `List vector_rows]
    in
    let a = generation "A" (R5.Reproducible.first reproducible) generation_a in
    let b = generation "B" (R5.Reproducible.second reproducible) generation_b in
    Ok {json = `Assoc ["route_profile_id", str (Runner.Route.route_profile_id route);
                       "publication_input_root", str (R5.Reproducible.first reproducible
                         |> Input.Accepted.fact_root |> E.Sha256_hex.to_string);
                       "reproducibility_root", str (R5.Reproducible.sha256 reproducible
                         |> E.Sha256_hex.to_string);
                       "A", a; "B", b]; files = List.rev !payloads}
  with
  | Rejected reason -> Error reason
  | Sys_error reason -> Error reason
  | Unix.Unix_error (error, operation, path) -> Error (operation ^ ": " ^ path ^ ": " ^ Unix.error_message error)
  | Yojson.Json_error reason -> Error reason
  | Yojson.Safe.Util.Type_error (reason, _) -> Error reason
  | Family_strict_json.Duplicate_key key -> Error ("duplicate retained JSON key: " ^ key)
  | Failure reason -> Error reason
