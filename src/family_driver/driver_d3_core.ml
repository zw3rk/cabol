type evidence_file = {
  evidence_path : string;
  evidence_bytes : bytes;
  evidence_length : int;
  evidence_sha256 : string;
}

type invalid_source = {
  invalid_file : evidence_file;
  diagnostic_code : string;
  diagnostic_span : int * int * int * int;
}

type artifact = {
  artifact_kind : string;
  artifact_file : evidence_file;
}

type exact_payload = {
  payload_bytes : bytes;
  payload_length : int;
  payload_sha256 : string;
}

type tool_fact = {
  tool_name : string;
  tool_version : string option;
  tool_state : string;
}

type serialization_fact = {
  serialization_role : string;
  serialization_state : string;
  serialization_bytes : bytes option;
  serialization_length : int option;
  serialization_sha256 : string option;
  serialization_reason : string option;
  serialization_tool : tool_fact;
}

type cost_fact = {
  cost_state : string;
  cpu : string option;
  memory : string option;
  ledger_era : string option;
  cost_model_sha256 : string option;
  cost_reason : string option;
  cost_tool : tool_fact;
}

type vector_fact = {
  vector_id : string;
  vector_purpose : string;
  vector_route_profile_id : string;
  vector_input : exact_payload;
  vector_context : exact_payload;
  vector_expected : string;
  vector_actual : string;
  vector_tool : tool_fact;
  vector_sha256 : string;
  r4_sha256 : string;
  vector_cost : cost_fact;
  vector_serializations : serialization_fact array;
}

type evidence_model = {
  language_id : string;
  language_version : string;
  route_profile_id : string;
  cell_id : string;
  purpose : string;
  operation : string;
  specialization_id : string option;
  route_profile_sha256 : string;
  generation_sha256 : string;
  artifact_group_sha256 : string;
  source : evidence_file;
  invalid_source : invalid_source;
  artifacts : artifact array;
  retained_set_sha256 : string;
  fact_root : string;
  vectors : vector_fact array;
}

module type EVIDENCE = sig
  type t
  val model : t -> evidence_model
end

module type DRIVER = sig
  type run
  type error
  type snapshot
  type observation
  type output
  type entry

  val consume : run -> (snapshot, error) result
  val error_code : error -> string
  val error_message : error -> string
  val observations : snapshot -> observation list
  val entry : observation -> entry
  val status : observation -> [ `Exited of int | `Signaled of int ]
  val disposition : observation -> string
  val stdout : observation -> bytes
  val stderr : observation -> bytes
  val outputs : observation -> output array
  val output_kind : output -> string
  val output_path : output -> string
  val output_presence : output -> [ `Missing | `Present ]
  val output_bytes : output -> bytes option
  val output_length : output -> int option
  val output_sha256 : output -> string option
  val route_id : entry -> string
  val case_id : entry -> string
  val case_class : entry -> [ `Positive | `Negative | `Invalid ]
  val route_profile_id : entry -> string
  val route_profile_sha256 : entry -> string
  val logical_source : entry -> string
  val source_path : entry -> string
end

type durability = Durable | Parent_sync_uncertain

type error = {
  code : string;
  location : string;
  detail : string;
}

type publication = {
  directory : string;
  receipt_path : string;
  receipt_bytes : bytes;
  receipt_sha256 : Cabol_family_evidence.Sha256_hex.t;
  content_sha256 : Cabol_family_evidence.Sha256_hex.t;
  durability : durability;
}

type hooks = {
  fault : string -> bool;
  event : string -> unit;
  staging_leaf : int -> string option;
}

let no_hooks = {
  fault=(fun _ -> false);
  event=(fun _ -> ());
  staging_leaf=(fun _ -> None);
}

let make_error code location detail = Error { code; location; detail }

let open_directory_nofollow path =
  Cabol_common.Secure_os.(or_raise (open_directory_nofollow path))

let open_regular_at_nofollow directory leaf =
  Cabol_common.Secure_os.(or_raise (open_regular_at_nofollow directory leaf))

let mkdirat_private directory leaf =
  Cabol_common.Secure_os.(or_raise (mkdirat directory leaf 0o700))

let open_directory_at_nofollow directory leaf =
  Cabol_common.Secure_os.(or_raise (open_directory_at_nofollow directory leaf))

let open_exclusive_regular_at directory leaf =
  Cabol_common.Secure_os.(or_raise
      (open_exclusive_regular_at directory leaf 0o600))

let entry_exists_at directory leaf =
  Cabol_common.Secure_os.(or_raise (entry_exists_at directory leaf))

let entry_kind_at directory leaf =
  match Cabol_common.Secure_os.(or_raise (entry_info_at directory leaf)).kind with
  | Cabol_common.Secure_os.Regular -> 0
  | Cabol_common.Secure_os.Directory -> 1
  | Cabol_common.Secure_os.Other -> 2

let list_directory directory =
  Cabol_common.Secure_os.(or_raise (list_directory directory))

let entry_matches_descriptor parent leaf descriptor =
  Cabol_common.Secure_os.(or_raise
      (entry_matches_descriptor parent leaf descriptor))

let unlinkat directory leaf directory_flag =
  Cabol_common.Secure_os.(or_raise
      (unlinkat directory leaf ~directory:directory_flag))

let renameat_noreplace directory source destination =
  Cabol_common.Secure_os.(or_raise
      (rename_noreplace_at directory source directory destination))

module Make (Evidence : EVIDENCE) (Driver : DRIVER) = struct
  type nonrec durability = durability = Durable | Parent_sync_uncertain
  type nonrec error = error
  type nonrec publication = publication

  let error_code value = value.code
  let error_location value = value.location
  let error_message value =
    if String.equal value.location "" then value.detail
    else value.location ^ ": " ^ value.detail

  module Publication = struct
    type t = publication
    let directory value = value.directory
    let receipt_path value = value.receipt_path
    let receipt_bytes value = Bytes.copy value.receipt_bytes
    let receipt_sha256 value = value.receipt_sha256
    let content_sha256 value = value.content_sha256
    let durability value = value.durability
  end

  let ( let* ) value next =
    match value with Ok value -> next value | Error _ as failure -> failure

  let protect code location action =
    try Ok (action ()) with
    | Unix.Unix_error (kind, call, path) ->
        make_error code location
          (Printf.sprintf "%s(%s): %s" call path (Unix.error_message kind))
    | Sys_error message -> make_error code location message
    | exn -> make_error code location (Printexc.to_string exn)

  let close_noerr descriptor =
    try Unix.close descriptor with Unix.Unix_error _ -> ()

  let sha256 bytes =
    Cabol_common.Sha256.hex_bytes bytes

  (* M22: structurally-guaranteed values raise a typed internal error with
     context instead of [assert false]/[Option.get]. *)
  exception Driver_internal_error of string

  let nominal_sha256 bytes =
    match Cabol_family_evidence.Sha256_hex.of_string (sha256 bytes) with
    | Some hex -> hex
    | None ->
        raise (Driver_internal_error "nominal_sha256 produced a non-hex digest")

  let safe_leaf value =
    let length = String.length value in
    length > 0 && length <= 128 && not (String.contains value '\000')
    && not (String.contains value '/')
    && not (String.equal value ".") && not (String.equal value "..")

  let safe_relative_path value =
    Filename.is_relative value && not (String.contains value '\000')
    && value <> "" && value <> "."
    && String.split_on_char '/' value
       |> List.for_all (fun part -> safe_leaf part)

  let valid_sha value =
    String.length value = 64
    && String.for_all (function '0' .. '9' | 'a' .. 'f' -> true | _ -> false) value

  let publication_file_size_limit = 16 * 1024 * 1024
  let publication_total_size_limit = 64 * 1024 * 1024

  let publication_file_size_accepts size =
    size >= 0 && size <= publication_file_size_limit

  let publication_size_accepts ~used ~next =
    used >= 0 && next >= 0
    && used <= publication_total_size_limit
    && next <= publication_total_size_limit - used

  let validate_exact_file label file =
    if not (safe_relative_path file.evidence_path) then
      make_error "invalid-evidence-path" label file.evidence_path
    else if file.evidence_length <> Bytes.length file.evidence_bytes then
      make_error "evidence-length-mismatch" label file.evidence_path
    else if not (valid_sha file.evidence_sha256)
            || sha256 file.evidence_bytes <> file.evidence_sha256 then
      make_error "evidence-digest-mismatch" label file.evidence_path
    else Ok ()

  let logical_evidence_path_option file =
    match String.split_on_char '/' file.evidence_path with
    | root :: relative when root <> "" && relative <> [] ->
        Some (root ^ ":" ^ String.concat "/" relative)
    | _ -> None

  let validate_payload label payload =
    if payload.payload_length <> Bytes.length payload.payload_bytes then
      make_error "evidence-length-mismatch" label "retained payload"
    else if not (valid_sha payload.payload_sha256)
            || sha256 payload.payload_bytes <> payload.payload_sha256 then
      make_error "evidence-digest-mismatch" label "retained payload"
    else Ok ()

  let validate_model model =
    let roots =
      [ model.route_profile_sha256; model.generation_sha256;
        model.artifact_group_sha256; model.retained_set_sha256;
        model.fact_root ]
    in
    if not (List.for_all valid_sha roots) then
      make_error "invalid-evidence-digest" "evidence" "non-canonical SHA-256"
    else
      let* () = validate_exact_file "source" model.source in
      let* () = validate_exact_file "invalid-source" model.invalid_source.invalid_file in
      let* () =
        if logical_evidence_path_option model.source = None
           || logical_evidence_path_option model.invalid_source.invalid_file = None then
          make_error "invalid-evidence-path" "evidence.source"
            "source evidence paths must include a root ID and relative path"
        else Ok ()
      in
      let expected_kinds = ["uplc"; "compact-uplc"; "source-map"; "fingerprint"] in
      let kinds =
        Array.to_list model.artifacts |> List.map (fun value -> value.artifact_kind)
      in
      let sorted = List.sort_uniq String.compare kinds in
      let* () =
        if List.length sorted <> List.length kinds then
          make_error "duplicate-artifact-kind" "evidence.artifacts"
            "artifact kinds must be unique"
        else if not (List.for_all (fun kind -> List.mem kind kinds) expected_kinds)
             || List.exists
                  (fun kind -> not (List.mem kind ("blueprint" :: expected_kinds)))
                  kinds then
          make_error "artifact-kind-mismatch" "evidence.artifacts"
            "required artifact kinds are incomplete or unexpected"
        else Ok ()
      in
      let artifact_leaves = Hashtbl.create (Array.length model.artifacts) in
      let rec artifacts index =
        if index = Array.length model.artifacts then Ok ()
        else
          let artifact = model.artifacts.(index) in
          let* () = validate_exact_file artifact.artifact_kind artifact.artifact_file in
          let leaf = Filename.basename artifact.artifact_file.evidence_path in
          if Hashtbl.mem artifact_leaves leaf then
            make_error "duplicate-artifact-leaf" "evidence.artifacts" leaf
          else begin
            Hashtbl.add artifact_leaves leaf ();
            artifacts (index + 1)
          end
      in
      let* () = artifacts 0 in
      let ids = Hashtbl.create (Array.length model.vectors) in
      let rec vectors index =
        if index = Array.length model.vectors then Ok ()
        else
          let vector = model.vectors.(index) in
          if not (safe_leaf vector.vector_id) then
            make_error "invalid-vector-id" "evidence.vectors" vector.vector_id
          else if Hashtbl.mem ids vector.vector_id then
            make_error "duplicate-vector-id" "evidence.vectors" vector.vector_id
          else if not (valid_sha vector.vector_sha256)
                  || not (valid_sha vector.r4_sha256) then
            make_error "invalid-evidence-digest" vector.vector_id
              "invalid vector or R4 digest"
          else begin
            Hashtbl.add ids vector.vector_id ();
            let* () = validate_payload (vector.vector_id ^ ".input") vector.vector_input in
            let* () = validate_payload (vector.vector_id ^ ".context") vector.vector_context in
            let rec serializations item =
              if item = Array.length vector.vector_serializations then Ok ()
              else
                let value = vector.vector_serializations.(item) in
                let* () =
                  match value.serialization_state, value.serialization_bytes,
                        value.serialization_length, value.serialization_sha256,
                        value.serialization_reason with
                  | "observed", Some bytes, Some length, Some digest, None
                    when length = Bytes.length bytes && valid_sha digest
                         && sha256 bytes = digest -> Ok ()
                  | "unavailable", None, None, None, Some reason when reason <> "" -> Ok ()
                  | _ ->
                      make_error "serialization-fact-mismatch" vector.vector_id
                        value.serialization_role
                in
                serializations (item + 1)
            in
            let* () = serializations 0 in
            vectors (index + 1)
          end
      in
      vectors 0

  type file_record = {
    relative_path : string;
    role : string;
    bytes : bytes;
    length : int;
    sha256 : string;
  }

  type route_record = {
    route_case : string;
    route_id : string;
    case_id : string;
    profile_id : string;
    profile_sha256 : string;
    source_sha256 : string;
    status : string;
    disposition : string;
    stdout_path : string;
    stdout_sha256 : string;
    stderr_path : string;
    stderr_sha256 : string;
  }

  let file_record relative_path role bytes =
    { relative_path; role; bytes=Bytes.copy bytes; length=Bytes.length bytes;
      sha256=sha256 bytes }

  let json_option value = match value with None -> `Null | Some value -> `String value

  let tool_json tool =
    `Assoc ["name", `String tool.tool_name;
            "version", json_option tool.tool_version;
            "state", `String tool.tool_state]

  let serialization_json value =
    `Assoc ["role", `String value.serialization_role;
            "state", `String value.serialization_state;
            "length", (match value.serialization_length with None -> `Null | Some n -> `Int n);
            "sha256", json_option value.serialization_sha256;
            "reason", json_option value.serialization_reason;
            "tool", tool_json value.serialization_tool]

  let vector_json value =
    let cost = value.vector_cost in
    `Assoc
      [ "id", `String value.vector_id;
        "purpose", `String value.vector_purpose;
        "route_profile_id", `String value.vector_route_profile_id;
        "input_sha256", `String value.vector_input.payload_sha256;
        "context_sha256", `String value.vector_context.payload_sha256;
        "expected", `String value.vector_expected;
        "actual", `String value.vector_actual;
        "tool", tool_json value.vector_tool;
        "vector_sha256", `String value.vector_sha256;
        "r4_sha256", `String value.r4_sha256;
        "cost",
          `Assoc ["state", `String cost.cost_state;
                  "cpu", json_option cost.cpu;
                  "memory", json_option cost.memory;
                  "ledger_era", json_option cost.ledger_era;
                  "cost_model_sha256", json_option cost.cost_model_sha256;
                  "reason", json_option cost.cost_reason;
                  "tool", tool_json cost.cost_tool];
        "serializations",
          `List
            (Array.to_list value.vector_serializations
             |> List.sort (fun left right ->
                    String.compare left.serialization_role right.serialization_role)
             |> List.map serialization_json) ]

  let route_json value =
    `Assoc
      [ "case_class", `String value.route_case;
        "route_id", `String value.route_id;
        "case_id", `String value.case_id;
        "route_profile_id", `String value.profile_id;
        "route_profile_sha256", `String value.profile_sha256;
        "source_sha256", `String value.source_sha256;
        "status", `String value.status;
        "disposition", `String value.disposition;
        "stdout_path", `String value.stdout_path;
        "stdout_sha256", `String value.stdout_sha256;
        "stderr_path", `String value.stderr_path;
        "stderr_sha256", `String value.stderr_sha256 ]

  let file_json value =
    `Assoc ["path", `String value.relative_path;
            "role", `String value.role;
            "length", `Int value.length;
            "sha256", `String value.sha256]

  let identity_json model =
    `Assoc
      [ "language_id", `String model.language_id;
        "language_version", `String model.language_version;
        "route_profile_id", `String model.route_profile_id;
        "cell_id", `String model.cell_id;
        "purpose", `String model.purpose;
        "operation", `String model.operation;
        "specialization_id", json_option model.specialization_id;
        "route_profile_sha256", `String model.route_profile_sha256 ]

  let invalid_diagnostic_json invalid =
    let a, b, c, d = invalid.diagnostic_span in
    `Assoc ["code", `String invalid.diagnostic_code;
            "line_start", `Int a; "column_start", `Int b;
            "line_end", `Int c; "column_end", `Int d]

  let logical_evidence_path file =
    match logical_evidence_path_option file with
    | Some path -> path
    | None ->
        raise (Driver_internal_error "no logical evidence path for file")

  let metadata_json model routes files =
    let routes = List.sort (fun left right -> String.compare left.route_case right.route_case) routes
    and files = List.sort (fun left right -> String.compare left.relative_path right.relative_path) files
    and vectors = Array.to_list model.vectors
      |> List.sort (fun left right -> String.compare left.vector_id right.vector_id) in
    `Assoc
      [ "schema", `String "cabol.family.publication-d3/v1";
        "identity", identity_json model;
        "generation_sha256", `String model.generation_sha256;
        "artifact_group_sha256", `String model.artifact_group_sha256;
        "retained_set_sha256", `String model.retained_set_sha256;
        "fact_root", `String model.fact_root;
        "source_logical_path", `String (logical_evidence_path model.source);
        "invalid_source_logical_path",
          `String (logical_evidence_path model.invalid_source.invalid_file);
        "invalid_diagnostic", invalid_diagnostic_json model.invalid_source;
        "routes", `List (List.map route_json routes);
        "vectors", `List (List.map vector_json vectors);
        "files", `List (List.map file_json files) ]

  let receipt_json metadata content_sha256 =
    match metadata with
    | `Assoc fields -> `Assoc (fields @ ["content_sha256", `String content_sha256])
    | other ->
        raise (Driver_internal_error
                (Printf.sprintf "receipt metadata is not a JSON object: %s"
                   (Yojson.Safe.to_string other)))

  type source_identity = {
    dev : int;
    ino : int;
    uid : int;
    kind : Unix.file_kind;
    perm : int;
    nlink : int;
    size : int;
    mtime : float;
    ctime : float;
  }

  let source_identity stats =
    { dev=stats.Unix.st_dev; ino=stats.Unix.st_ino; uid=stats.Unix.st_uid;
      kind=stats.Unix.st_kind; perm=stats.Unix.st_perm land 0o777;
      nlink=stats.Unix.st_nlink;
      size=stats.Unix.st_size; mtime=stats.Unix.st_mtime;
      ctime=stats.Unix.st_ctime }

  let same_source_identity left right =
    left.dev = right.dev && left.ino = right.ino && left.uid = right.uid
    && left.kind = right.kind && left.perm = right.perm
    && left.nlink = right.nlink
    && left.size = right.size && left.mtime = right.mtime
    && left.ctime = right.ctime

  let read_source expected path =
    if Filename.is_relative path || String.contains path '\000' then
      make_error "source-path-invalid" path "source path is not absolute"
    else if Filename.basename path <> Filename.basename expected.evidence_path then
      make_error "source-path-mismatch" path expected.evidence_path
    else
      let* before = protect "source-stat-failed" path (fun () ->
          Unix.lstat path |> source_identity) in
      if before.kind <> Unix.S_REG || before.uid <> Unix.geteuid ()
         || before.nlink <> 1 then
        make_error "source-identity-mismatch" path
          "source is not an owner-held single-link regular file"
      else if not (publication_file_size_accepts before.size) then
        make_error "source-size-limit" path "source exceeds 16 MiB"
      else
        let parent = Filename.dirname path and leaf = Filename.basename path in
        let* parent_fd = protect "source-parent-open-failed" path (fun () ->
            open_directory_nofollow parent) in
        let result =
          let* descriptor = protect "source-open-failed" path (fun () ->
              open_regular_at_nofollow parent_fd leaf) in
          let body =
            let* opened = protect "source-stat-failed" path (fun () ->
                Unix.fstat descriptor |> source_identity) in
            if not (same_source_identity before opened) then
              make_error "source-identity-mismatch" path
                "opened source identity changed"
            else
              let bytes = Bytes.create opened.size in
              let rec fill offset =
                if offset = Bytes.length bytes then Ok ()
                else
                  let* count = protect "source-read-failed" path (fun () ->
                      Unix.read descriptor bytes offset (Bytes.length bytes - offset)) in
                  if count = 0 then
                    make_error "source-changed-during-read" path "early EOF"
                  else fill (offset + count)
              in
              let* () = fill 0 in
              let probe = Bytes.create 1 in
              let* extra = protect "source-read-failed" path (fun () ->
                  Unix.read descriptor probe 0 1) in
              let* after = protect "source-stat-failed" path (fun () ->
                  Unix.fstat descriptor |> source_identity) in
              let* matches = protect "source-identity-mismatch" path (fun () ->
                  entry_matches_descriptor parent_fd leaf descriptor) in
              if extra <> 0 || not (same_source_identity opened after) || not matches then
                make_error "source-changed-during-read" path
                  "source identity changed while captured"
              else Ok bytes
          in
          let close_result = protect "source-close-failed" path (fun () ->
              Unix.close descriptor) in
          match body, close_result with
          | _, (Error _ as failure) -> failure
          | result, Ok () -> result
        in
        close_noerr parent_fd;
        let* bytes = result in
        if Bytes.length bytes <> expected.evidence_length
           || sha256 bytes <> expected.evidence_sha256
           || not (Bytes.equal bytes expected.evidence_bytes) then
          make_error "source-evidence-mismatch" path expected.evidence_path
        else Ok ()

  let snapshot_output_record artifact output =
    let path = Driver.output_path output in
    if Driver.output_kind output <> artifact.artifact_kind then
      make_error "artifact-kind-mismatch" path artifact.artifact_kind
    else if Filename.basename path
            <> Filename.basename artifact.artifact_file.evidence_path then
      make_error "artifact-leaf-mismatch" path artifact.artifact_file.evidence_path
    else
      match Driver.output_presence output, Driver.output_bytes output,
            Driver.output_length output, Driver.output_sha256 output with
      | `Present, Some bytes, Some length, Some digest
        when length = artifact.artifact_file.evidence_length
             && digest = artifact.artifact_file.evidence_sha256
             && Bytes.equal bytes artifact.artifact_file.evidence_bytes ->
          Ok (file_record ("artifacts/" ^ Filename.basename path)
                ("artifact:" ^ artifact.artifact_kind) bytes)
      | `Missing, _, _, _ ->
          make_error "artifact-missing" path artifact.artifact_kind
      | _ -> make_error "artifact-evidence-mismatch" path artifact.artifact_kind

  let route_status observation =
    match Driver.status observation with
    | `Exited code -> "exited:" ^ string_of_int code
    | `Signaled signal -> "signaled:" ^ string_of_int signal

  let validate_family_invalid_diagnostic observation invalid =
    let route_id = Driver.route_id (Driver.entry observation) in
    if not (Bytes.equal (Driver.stdout observation) Bytes.empty) then
      make_error "invalid-route-stdout-not-empty" route_id
        "invalid route stdout must be empty in family diagnostic mode"
    else
      let stderr = Bytes.to_string (Driver.stderr observation) in
      let body, terminated =
        if String.length stderr > 0 && stderr.[String.length stderr - 1] = '\n' then
          (String.sub stderr 0 (String.length stderr - 1), true)
        else (stderr, false)
      in
      if not terminated then
        make_error "invalid-route-diagnostic-termination" route_id
          "invalid route stderr must end with LF"
      else if body = "" then
        make_error "invalid-route-diagnostic-missing" route_id
          "invalid route stderr is empty"
      else if String.contains body '\n' then
        make_error "invalid-route-diagnostic-multiline" route_id
          "invalid route stderr must contain exactly one JSON line"
      else
        try
          match
            Cabol_family_evidence.Family_diagnostic_v1.of_json
              (Yojson.Basic.from_string body)
          with
          | Error _ ->
              make_error "invalid-route-diagnostic-schema" route_id
                "invalid route stderr is not cabol.family.diagnostic/v1"
          | Ok observed ->
              let expected_code = invalid.diagnostic_code in
              let observed_code =
                Cabol_family_evidence.Artifact_receipt_r2.Diagnostic_code.to_string
                  (Cabol_family_evidence.Family_diagnostic_v1.code observed)
              in
              if expected_code <> observed_code then
                make_error "invalid-route-diagnostic-code-mismatch" route_id
                  expected_code
              else
                let span =
                  Cabol_family_evidence.Family_diagnostic_v1.span observed
                in
                let line_start, column_start, line_end, column_end =
                  invalid.diagnostic_span
                in
                if
                  Cabol_family_evidence.Artifact_receipt_r2.Span.line_start span
                  <> line_start
                  || Cabol_family_evidence.Artifact_receipt_r2.Span.column_start
                       span <> column_start
                  || Cabol_family_evidence.Artifact_receipt_r2.Span.line_end span
                       <> line_end
                  || Cabol_family_evidence.Artifact_receipt_r2.Span.column_end
                       span <> column_end
                then
                  make_error "invalid-route-diagnostic-span-mismatch" route_id
                    "invalid route diagnostic span does not match sealed R2"
                else Ok ()
        with Yojson.Json_error _ ->
          make_error "invalid-route-diagnostic-json" route_id
            "invalid route stderr is not valid JSON"

  let validate_snapshot model snapshot =
    let observations = Driver.observations snapshot in
    let positive = ref None and invalid = ref None in
    let rec classify = function
      | [] -> Ok ()
      | observation :: rest ->
          let entry = Driver.entry observation in
          let target = match Driver.case_class entry with
            | `Positive -> positive
            | `Invalid -> invalid
            | `Negative -> ref (Some observation)
          in
          if Driver.case_class entry = `Negative then
            make_error "unexpected-route-class" (Driver.route_id entry) "negative"
          else if !target <> None then
            make_error "duplicate-route-class" (Driver.route_id entry)
              "one positive and one invalid route are required"
          else begin target := Some observation; classify rest end
    in
    let* () = classify observations in
    let* positive = match !positive with Some value -> Ok value | None ->
      make_error "missing-positive-route" "run" "positive route is absent" in
    let* invalid = match !invalid with Some value -> Ok value | None ->
      make_error "missing-invalid-route" "run" "invalid route is absent" in
    if List.length observations <> 2 then
      make_error "route-count-mismatch" "run" "exactly two routes are required"
    else
      let validate_common case_name expected_source observation =
        let entry = Driver.entry observation in
        if Driver.route_profile_id entry <> model.route_profile_id
           || Driver.route_profile_sha256 entry <> model.route_profile_sha256 then
          make_error "route-profile-mismatch" (Driver.route_id entry)
            model.route_profile_id
        else if Driver.logical_source entry <> logical_evidence_path expected_source then
          make_error "logical-source-mismatch" (Driver.route_id entry)
            (logical_evidence_path expected_source)
        else
          let* () = read_source expected_source (Driver.source_path entry) in
          let stdout = Driver.stdout observation and stderr = Driver.stderr observation in
          let stdout_path = "commands/" ^ case_name ^ ".stdout"
          and stderr_path = "commands/" ^ case_name ^ ".stderr" in
          let stdout_file = file_record stdout_path ("command:" ^ case_name ^ ":stdout") stdout
          and stderr_file = file_record stderr_path ("command:" ^ case_name ^ ":stderr") stderr in
          let record =
            { route_case=case_name; route_id=Driver.route_id entry;
              case_id=Driver.case_id entry; profile_id=Driver.route_profile_id entry;
              profile_sha256=Driver.route_profile_sha256 entry;
              source_sha256=expected_source.evidence_sha256;
              status=route_status observation;
              disposition=Driver.disposition observation;
              stdout_path; stdout_sha256=stdout_file.sha256;
              stderr_path; stderr_sha256=stderr_file.sha256 }
          in
          Ok (record, [stdout_file; stderr_file])
      in
      let* positive_route, positive_commands =
        validate_common "positive" model.source positive in
      let* invalid_route, invalid_commands =
        validate_common "invalid" model.invalid_source.invalid_file invalid in
      if Driver.status positive <> `Exited 0
         || Driver.disposition positive <> "success" then
        make_error "positive-route-outcome" positive_route.route_id
          positive_route.status
      else
        (match Driver.status invalid with
         | `Exited code when code <> 0
              && Driver.disposition invalid = "evidence-error" ->
             let invalid_outputs = Driver.outputs invalid in
             if Array.exists
                  (fun output -> Driver.output_presence output <> `Missing)
                  invalid_outputs then
               make_error "invalid-route-produced-artifact" invalid_route.route_id
                 "invalid route must not publish artifacts"
             else
               let* () =
                 validate_family_invalid_diagnostic invalid
                   model.invalid_source
               in
               let outputs = Driver.outputs positive in
               if Array.length outputs <> Array.length model.artifacts then
                 make_error "artifact-count-mismatch" positive_route.route_id
                   "positive output count differs from R2"
               else
                 let by_kind = Hashtbl.create (Array.length outputs) in
                 let duplicate = ref None in
                 Array.iter (fun output ->
                     let kind = Driver.output_kind output in
                     if Hashtbl.mem by_kind kind then duplicate := Some kind
                     else Hashtbl.add by_kind kind output) outputs;
                 (match !duplicate with
                  | Some kind ->
                      make_error "duplicate-output-kind" positive_route.route_id kind
                  | None ->
                      let records = Array.make (Array.length model.artifacts) None in
                      let rec artifacts index =
                        if index = Array.length model.artifacts then Ok ()
                        else
                          let artifact = model.artifacts.(index) in
                          match Hashtbl.find_opt by_kind artifact.artifact_kind with
                          | None ->
                              make_error "artifact-missing" positive_route.route_id
                                artifact.artifact_kind
                          | Some output ->
                              let* record = snapshot_output_record artifact output in
                              records.(index) <- Some record;
                              artifacts (index + 1)
                      in
                      let* () = artifacts 0 in
                      Ok
                        ([positive_route; invalid_route],
                         positive_commands @ invalid_commands
                         @ (Array.to_list records |> List.map Option.get)))
         | _ ->
             make_error "invalid-route-outcome" invalid_route.route_id
               invalid_route.status)

  let evidence_files model =
    let base =
      [ file_record "sources/valid" "source:valid" model.source.evidence_bytes;
        file_record "sources/invalid" "source:invalid"
          model.invalid_source.invalid_file.evidence_bytes ]
    in
    Array.fold_left (fun files vector ->
        let prefix = "vectors/" ^ vector.vector_id ^ "/" in
        let files =
          file_record (prefix ^ "input") ("vector:" ^ vector.vector_id ^ ":input")
            vector.vector_input.payload_bytes
          :: file_record (prefix ^ "context")
               ("vector:" ^ vector.vector_id ^ ":context")
               vector.vector_context.payload_bytes
          :: files
        in
        Array.fold_left (fun files serialization ->
            match serialization.serialization_bytes with
            | None -> files
            | Some bytes ->
                file_record (prefix ^ serialization.serialization_role)
                  ("vector:" ^ vector.vector_id ^ ":" ^ serialization.serialization_role)
                  bytes :: files)
          files vector.vector_serializations)
      base model.vectors

  let step hooks label =
    let* () = protect "publication-hook-failed" label (fun () -> hooks.event label) in
    let* fault = protect "publication-hook-failed" label (fun () -> hooks.fault label) in
    if fault then make_error "publication-fault" label "injected D3 fault"
    else Ok ()

  let write_all descriptor bytes =
    let rec loop offset =
      if offset = Bytes.length bytes then ()
      else
        let count = Unix.write descriptor bytes offset (Bytes.length bytes - offset) in
        if count = 0 then raise (Sys_error "zero-length publication write")
        else loop (offset + count)
    in
    loop 0

  type parent_handle = {
    parent_fd : Unix.file_descr;
    grandparent_fd : Unix.file_descr;
    parent_path : string;
    parent_leaf : string;
  }

  type created_directory = {
    directory_parent : Unix.file_descr;
    directory_leaf : string;
    directory_location : string;
    mutable directory_descriptor : Unix.file_descr option;
  }

  type created_file = {
    file_parent : Unix.file_descr;
    file_leaf : string;
    file_location : string;
    file_descriptor : Unix.file_descr;
    file_record : file_record;
  }

  let publish_files hooks parent destination_leaf model routes files =
    let parent_fd = parent.parent_fd and parent_path = parent.parent_path in
    let opened = ref [] and created_files = ref [] and created_dirs = ref [] in
    let committed = ref false in
    let close_all () = List.iter close_noerr !opened in
    let cleanup () =
      let failure = ref None in
      let remember = function
        | Ok () -> ()
        | Error value when !failure = None -> failure := Some value
        | Error _ -> ()
      in
      List.iter (fun created ->
          let result =
            let* matches =
              protect "publication-cleanup-file-failed" created.file_location
                (fun () ->
                  entry_matches_descriptor created.file_parent created.file_leaf
                    created.file_descriptor)
            in
            if not matches then
              make_error "publication-cleanup-residue" created.file_location
                "created file name no longer has the created identity"
            else
              protect "publication-cleanup-file-failed" created.file_location
                (fun () -> unlinkat created.file_parent created.file_leaf false)
          in
          remember result) !created_files;
      List.iter (fun created ->
          let result = match created.directory_descriptor with
            | None ->
                make_error "publication-cleanup-residue"
                  created.directory_location
                  "created directory identity was not captured"
            | Some descriptor ->
                let* matches =
                  protect "publication-cleanup-directory-failed"
                    created.directory_location
                    (fun () ->
                      entry_matches_descriptor created.directory_parent
                        created.directory_leaf descriptor)
                in
                if not matches then
                  make_error "publication-cleanup-residue"
                    created.directory_location
                    "created directory name no longer has the created identity"
                else
                  protect "publication-cleanup-directory-failed"
                    created.directory_location
                    (fun () ->
                      unlinkat created.directory_parent created.directory_leaf true)
          in
          remember result) !created_dirs;
      close_all ();
      match !failure with None -> Ok () | Some value -> Error value
    in
    let reserve_stage () =
      let rec loop attempt =
        if attempt = 128 then
          make_error "staging-collision" destination_leaf
            "could not reserve a private staging directory"
        else
          let leaf = match hooks.staging_leaf attempt with
            | Some value -> value
            | None ->
                Printf.sprintf ".cabol-d3-stage-%d-%d-%d"
                  (Unix.getpid ()) (Oo.id (object end)) attempt
          in
          try mkdirat_private parent_fd leaf; Ok leaf with
          | Unix.Unix_error (Unix.EEXIST, _, _) -> loop (attempt + 1)
          | exn -> protect "staging-create-failed" leaf (fun () -> raise exn)
      in
      loop 0
    in
    let result = try
      let* stage_leaf = reserve_stage () in
      let stage_created =
        { directory_parent=parent_fd; directory_leaf=stage_leaf;
          directory_location="staging"; directory_descriptor=None }
      in
      created_dirs := stage_created :: !created_dirs;
      let* stage_fd = protect "staging-open-failed" stage_leaf (fun () ->
          open_directory_at_nofollow parent_fd stage_leaf) in
      stage_created.directory_descriptor <- Some stage_fd;
      opened := stage_fd :: !opened;
      let* () = step hooks "create-directory:staging" in
      let directories = Hashtbl.create 16 in
      Hashtbl.add directories "" stage_fd;
      let create_directory parent_relative leaf relative =
        let parent = Hashtbl.find directories parent_relative in
        let* () = protect "directory-create-failed" relative (fun () ->
            mkdirat_private parent leaf) in
        let created =
          { directory_parent=parent; directory_leaf=leaf;
            directory_location=relative; directory_descriptor=None }
        in
        created_dirs := created :: !created_dirs;
        let* descriptor = protect "directory-open-failed" relative (fun () ->
            open_directory_at_nofollow parent leaf) in
        created.directory_descriptor <- Some descriptor;
        opened := descriptor :: !opened;
        Hashtbl.add directories relative descriptor;
        step hooks ("create-directory:" ^ relative)
      in
      let* () = create_directory "" "sources" "sources" in
      let* () = create_directory "" "artifacts" "artifacts" in
      let* () = create_directory "" "commands" "commands" in
      let* () = create_directory "" "vectors" "vectors" in
      let sorted_vectors = Array.to_list model.vectors
        |> List.sort (fun left right -> String.compare left.vector_id right.vector_id) in
      let rec create_vector_directories = function
        | [] -> Ok ()
        | vector :: rest ->
            let relative = "vectors/" ^ vector.vector_id in
            let* () = create_directory "vectors" vector.vector_id relative in
            create_vector_directories rest
      in
      let* () = create_vector_directories sorted_vectors in
      let write_file record =
        let parent_relative = Filename.dirname record.relative_path in
        let parent_relative = if parent_relative = "." then "" else parent_relative in
        let leaf = Filename.basename record.relative_path in
        let parent = Hashtbl.find directories parent_relative in
        let* descriptor = protect "file-create-failed" record.relative_path (fun () ->
            open_exclusive_regular_at parent leaf) in
        opened := descriptor :: !opened;
        created_files :=
          { file_parent=parent; file_leaf=leaf;
            file_location=record.relative_path; file_descriptor=descriptor;
            file_record=record } :: !created_files;
        let body =
          let* () = step hooks ("create-file:" ^ record.relative_path) in
          let* () = protect "file-write-failed" record.relative_path (fun () ->
              write_all descriptor record.bytes) in
          let* () = step hooks ("write-file:" ^ record.relative_path) in
          let* () = protect "file-fsync-failed" record.relative_path (fun () ->
              Unix.fsync descriptor) in
          step hooks ("fsync-file:" ^ record.relative_path)
        in
        body
      in
      let verify_stage () =
        let expected_children = Hashtbl.create (Hashtbl.length directories) in
        Hashtbl.iter
          (fun _ descriptor -> Hashtbl.replace expected_children descriptor [])
          directories;
        let add_child parent leaf =
          match Hashtbl.find_opt expected_children parent with
          | None -> ()
          | Some names -> Hashtbl.replace expected_children parent (leaf :: names)
        in
        List.iter
          (fun created -> add_child created.directory_parent created.directory_leaf)
          !created_dirs;
        List.iter
          (fun created -> add_child created.file_parent created.file_leaf)
          !created_files;
        let verify_directory created =
          match created.directory_descriptor with
          | None ->
              make_error "staging-directory-changed" created.directory_location
                "created directory identity was not captured"
          | Some descriptor ->
              let* stats = protect "staging-directory-stat-failed"
                  created.directory_location (fun () -> Unix.fstat descriptor) in
              if stats.Unix.st_kind <> Unix.S_DIR
                 || stats.Unix.st_uid <> Unix.geteuid ()
                 || stats.Unix.st_perm land 0o777 <> 0o700 then
                make_error "staging-directory-changed"
                  created.directory_location
                  "staging directory is not owner-held 0700"
              else
                let* matches = protect "staging-directory-changed"
                    created.directory_location (fun () ->
                      entry_matches_descriptor created.directory_parent
                        created.directory_leaf descriptor) in
                if matches then Ok ()
                else
                  make_error "staging-directory-changed"
                    created.directory_location "directory identity changed"
        in
        let verify_file created =
          let descriptor = created.file_descriptor
          and expected = created.file_record in
          let* before = protect "staging-file-stat-failed" created.file_location
              (fun () -> Unix.fstat descriptor |> source_identity) in
          if before.kind <> Unix.S_REG || before.uid <> Unix.geteuid ()
             || before.perm <> 0o600 || before.nlink <> 1
             || before.size <> expected.length then
            make_error "staging-file-changed" created.file_location
              "staging file identity, mode, link count, or size changed"
          else
            let* () = protect "staging-file-read-failed" created.file_location
                (fun () -> ignore (Unix.lseek descriptor 0 Unix.SEEK_SET)) in
            let bytes = Bytes.create before.size in
            let rec fill offset =
              if offset = Bytes.length bytes then Ok ()
              else
                let* count = protect "staging-file-read-failed"
                    created.file_location (fun () ->
                      Unix.read descriptor bytes offset (Bytes.length bytes - offset)) in
                if count = 0 then
                  make_error "staging-file-changed" created.file_location "early EOF"
                else fill (offset + count)
            in
            let* () = fill 0 in
            let probe = Bytes.create 1 in
            let* extra = protect "staging-file-read-failed" created.file_location
                (fun () -> Unix.read descriptor probe 0 1) in
            let* after = protect "staging-file-stat-failed" created.file_location
                (fun () -> Unix.fstat descriptor |> source_identity) in
            let* matches = protect "staging-file-changed" created.file_location
                (fun () -> entry_matches_descriptor created.file_parent
                    created.file_leaf descriptor) in
            if extra <> 0 || not matches
               || not (same_source_identity before after)
               || not (Bytes.equal bytes expected.bytes)
               || sha256 bytes <> expected.sha256 then
              make_error "staging-file-changed" created.file_location
                "staging file content or identity changed"
            else Ok ()
        in
        let rec verify_directories = function
          | [] -> Ok ()
          | created :: rest ->
              let* () = verify_directory created in
              verify_directories rest
        in
        let rec verify_files = function
          | [] -> Ok ()
          | created :: rest ->
              let* () = verify_file created in
              verify_files rest
        in
        let* () = verify_directories !created_dirs in
        let* () = verify_files !created_files in
        let inventory_failure = ref None in
        Hashtbl.iter (fun relative descriptor ->
            if !inventory_failure = None then
              let location = if relative = "" then "staging" else relative in
              match protect "staging-directory-read-failed" location (fun () ->
                  list_directory descriptor |> Array.to_list
                  |> List.sort String.compare) with
              | Error value -> inventory_failure := Some value
              | Ok actual ->
                  let expected = Hashtbl.find expected_children descriptor
                    |> List.sort String.compare in
                  if actual <> expected then
                    inventory_failure :=
                      Some { code="staging-inventory-changed"; location;
                             detail="directory entries differ from publication" })
          directories;
        match !inventory_failure with None -> Ok () | Some value -> Error value
      in
      let sorted_files = List.sort (fun left right ->
          String.compare left.relative_path right.relative_path) files in
      let rec write_files = function
        | [] -> Ok ()
        | file :: rest -> let* () = write_file file in write_files rest
      in
      let* () = write_files sorted_files in
      let metadata = metadata_json model routes sorted_files in
      let metadata_bytes = Bytes.of_string (Yojson.Safe.to_string metadata) in
      let content_sha256 = sha256 (Bytes.cat (Bytes.of_string "cabol.family.publication-content-d3/v1\000") metadata_bytes) in
      let receipt_bytes =
        receipt_json metadata content_sha256 |> Yojson.Safe.to_string |> Bytes.of_string
      in
      let published_bytes =
        List.fold_left (fun total file -> total + file.length) 0 sorted_files
      in
      let* () =
        if not (publication_file_size_accepts (Bytes.length receipt_bytes))
           || not (publication_size_accepts ~used:published_bytes
                     ~next:(Bytes.length receipt_bytes)) then
          make_error "publication-size-limit" "receipt.json"
            "receipt exceeds the 64 MiB combined publication limit"
        else Ok ()
      in
      let receipt = file_record "receipt.json" "receipt" receipt_bytes in
      let* () = write_file receipt in
      let directories_to_sync =
        sorted_vectors |> List.map (fun vector -> "vectors/" ^ vector.vector_id)
        |> fun values -> values @ ["sources"; "artifacts"; "commands"; "vectors"; ""]
      in
      let rec sync_directories = function
        | [] -> Ok ()
        | relative :: rest ->
            let descriptor = Hashtbl.find directories relative in
            let label = if relative = "" then "staging" else relative in
            let* () = protect "directory-fsync-failed" label (fun () ->
                Unix.fsync descriptor) in
            let* () = step hooks ("fsync-directory:" ^ label) in
            sync_directories rest
      in
      let* () = sync_directories directories_to_sync in
      let* () = step hooks "before-rename" in
      let* () = verify_stage () in
      let* parent_matches = protect "destination-parent-changed"
          parent_path (fun () ->
            entry_matches_descriptor parent.grandparent_fd parent.parent_leaf
              parent_fd) in
      if not parent_matches then
        make_error "destination-parent-changed" parent_path
          "grandparent no longer names the verified publication parent"
      else
        let* () = protect "publication-commit-failed" destination_leaf (fun () ->
            renameat_noreplace parent_fd stage_leaf destination_leaf) in
        committed := true;
        (try hooks.event "after-rename" with _ -> ());
        (try ignore (hooks.fault "after-rename") with _ -> ());
        let parent_sync =
          match
            protect "publication-hook-failed" "fsync-parent" (fun () ->
                hooks.fault "fsync-parent")
          with
          | Error _ | Ok true -> false
          | Ok false ->
              (match protect "parent-fsync-failed" parent_path (fun () ->
                   Unix.fsync parent_fd) with
               | Ok () -> true
               | Error _ -> false)
        in
        let durability = if parent_sync then Durable else Parent_sync_uncertain in
        close_all ();
        Ok
          { directory=Filename.concat parent_path destination_leaf;
            receipt_path=Filename.concat (Filename.concat parent_path destination_leaf)
                "receipt.json";
            receipt_bytes=Bytes.copy receipt_bytes;
            receipt_sha256=nominal_sha256 receipt_bytes;
            content_sha256=Option.get
              (Cabol_family_evidence.Sha256_hex.of_string content_sha256);
            durability }
    with exn ->
      make_error "publisher-failed" destination_leaf (Printexc.to_string exn)
    in
    if !committed then result
    else
      match result, cleanup () with
      | _, (Error _ as cleanup_failure) -> cleanup_failure
      | result, Ok () -> result

  let open_parent hooks destination_parent destination_leaf =
    if Filename.is_relative destination_parent
       || String.contains destination_parent '\000'
       || not (safe_leaf destination_leaf) then
      make_error "destination-invalid" "destination" "path is not canonical"
    else
      let* canonical = protect "destination-parent-invalid" destination_parent (fun () ->
          Unix.realpath destination_parent) in
      if canonical <> destination_parent then
        make_error "destination-parent-invalid" destination_parent
          "parent must be its canonical absolute path"
      else
        let* stats = protect "destination-parent-invalid" destination_parent (fun () ->
            Unix.lstat destination_parent) in
        if stats.Unix.st_kind <> Unix.S_DIR || stats.Unix.st_uid <> Unix.geteuid ()
           || stats.Unix.st_perm land 0o777 <> 0o700 then
          make_error "destination-parent-invalid" destination_parent
            "parent must be an owner-held 0700 directory"
        else
          let initial_identity = source_identity stats in
          let parent_leaf = Filename.basename destination_parent
          and grandparent_path = Filename.dirname destination_parent in
          if not (safe_leaf parent_leaf) then
            make_error "destination-parent-invalid" destination_parent
              "publication parent cannot be the filesystem root"
          else
          let* grandparent_fd =
            protect "destination-grandparent-open-failed" destination_parent
              (fun () -> open_directory_nofollow grandparent_path)
          in
          let* () = match step hooks "before-parent-open" with
            | Ok () -> Ok ()
            | Error _ as failure -> close_noerr grandparent_fd; failure
          in
          let* parent_fd =
            match
              protect "destination-parent-open-failed" destination_parent
                (fun () -> open_directory_nofollow destination_parent)
            with
            | Ok value -> Ok value
            | Error _ as failure -> close_noerr grandparent_fd; failure
          in
          let result =
            let* opened_identity =
              protect "destination-parent-changed" destination_parent
                (fun () -> Unix.fstat parent_fd |> source_identity) in
            let* matches = protect "destination-parent-changed" destination_parent
                (fun () ->
                  entry_matches_descriptor grandparent_fd parent_leaf parent_fd) in
            let* () =
              if matches && same_source_identity initial_identity opened_identity then Ok ()
              else make_error "destination-parent-changed" destination_parent
                  "grandparent does not name the opened publication parent"
            in
            let* exists = protect "destination-check-failed" destination_leaf (fun () ->
                entry_exists_at parent_fd destination_leaf) in
            if exists then
              make_error "destination-exists" destination_leaf
                "publication never overwrites a destination"
            else Ok { parent_fd; grandparent_fd; parent_path=destination_parent;
                      parent_leaf }
          in
          (match result with
           | Error _ -> close_noerr parent_fd; close_noerr grandparent_fd
           | Ok _ -> ());
          result

  let publish_with ?(hooks=no_hooks) ~destination_parent ~destination_leaf
      ~evidence ~run () =
    let model = Evidence.model evidence in
    let* () = validate_model model in
    let* parent = open_parent hooks destination_parent destination_leaf in
    let consumed = Driver.consume run in
    let result =
      match consumed with
      | Error failure ->
          make_error "d2-consume-failed" "run"
            (Driver.error_code failure ^ ": " ^ Driver.error_message failure)
      | Ok snapshot ->
          let* routes, snapshot_files = validate_snapshot model snapshot in
          let files = evidence_files model @ snapshot_files in
          let paths = Hashtbl.create (List.length files) in
          let duplicate = ref None in
          List.iter (fun file ->
              if not (safe_relative_path file.relative_path)
                 || Hashtbl.mem paths file.relative_path then
                duplicate := Some file.relative_path
              else Hashtbl.add paths file.relative_path ()) files;
          (match !duplicate with
           | Some path -> make_error "duplicate-publication-path" path "publication"
           | None ->
               let total =
                 List.fold_left
                   (fun value file ->
                     if not (publication_file_size_accepts file.length)
                        || not (publication_size_accepts
                                  ~used:value ~next:file.length)
                     then -1
                     else value + file.length)
                   0 files
               in
               if total < 0 then
                 make_error "publication-size-limit" "publication"
                   "publication exceeds the 64 MiB combined limit"
               else
                 publish_files hooks parent destination_leaf model routes files)
    in
    close_noerr parent.parent_fd;
    close_noerr parent.grandparent_fd;
    result

  let publish ~destination_parent ~destination_leaf ~evidence ~run =
    publish_with ~destination_parent ~destination_leaf ~evidence ~run ()

  type scanned_directory = {
    scanned_relative : string;
    scanned_parent : Unix.file_descr;
    scanned_leaf : string;
    scanned_descriptor : Unix.file_descr;
    scanned_names : string list;
  }

  type scanned_file = {
    scanned_file_relative : string;
    scanned_file_parent : Unix.file_descr;
    scanned_file_leaf : string;
    mutable scanned_file_descriptor : Unix.file_descr option;
    mutable scanned_file_identity : source_identity option;
  }

  let scan_tree_at hooks ~root_parent ~root_leaf ~root_descriptor ~opened =
    let directories = ref [] and files = ref [] in
    let rec walk relative parent leaf descriptor =
      let location = if relative = "" then "publication" else relative in
      let* stats = protect "publication-tree-stat-failed" location (fun () ->
          Unix.fstat descriptor) in
      if stats.Unix.st_kind <> Unix.S_DIR || stats.Unix.st_uid <> Unix.geteuid ()
         || stats.Unix.st_perm land 0o777 <> 0o700 then
        make_error "publication-directory-mode" location
          "published directory is not owner-held 0700"
      else
        let* matches = protect "publication-directory-changed" location (fun () ->
            entry_matches_descriptor parent leaf descriptor) in
        if not matches then
          make_error "publication-directory-changed" location
            "directory name does not have the opened identity"
        else
          let* () = step hooks ("validation-scan-directory:" ^ location) in
          let* names = protect "publication-directory-read-failed" location (fun () ->
              list_directory descriptor |> Array.to_list |> List.sort String.compare) in
          let record =
            { scanned_relative=relative; scanned_parent=parent; scanned_leaf=leaf;
              scanned_descriptor=descriptor; scanned_names=names }
          in
          directories := record :: !directories;
          let rec children = function
            | [] -> Ok ()
            | name :: rest ->
                if not (safe_leaf name) then
                  make_error "publication-entry-invalid" relative name
                else
                  let child = if relative = "" then name else relative ^ "/" ^ name in
                  let* kind = protect "publication-entry-stat-failed" child (fun () ->
                      entry_kind_at descriptor name) in
                  let* () = match kind with
                    | 0 ->
                        files :=
                          { scanned_file_relative=child;
                            scanned_file_parent=descriptor; scanned_file_leaf=name;
                            scanned_file_descriptor=None;
                            scanned_file_identity=None } :: !files;
                        Ok ()
                    | 1 ->
                        let* () = step hooks ("validation-before-directory:" ^ child) in
                        let* child_descriptor =
                          protect "publication-directory-open-failed" child (fun () ->
                            open_directory_at_nofollow descriptor name) in
                        opened := child_descriptor :: !opened;
                        let* () =
                          step hooks ("validation-after-directory-open:" ^ child) in
                        walk child descriptor name child_descriptor
                    | _ ->
                        make_error "publication-entry-unsafe" child
                          "symlinks and special files are forbidden"
                  in
                  children rest
          in
          children names
    in
    let* () = walk "" root_parent root_leaf root_descriptor in
    Ok (List.rev !directories, List.rev !files)

  let read_scanned_file hooks ~root ~total ~opened file =
    let relative = file.scanned_file_relative in
    let path = Filename.concat root relative in
    let* () = step hooks ("validation-before-file:" ^ relative) in
    let* descriptor = protect "publication-file-open-failed" path (fun () ->
        open_regular_at_nofollow file.scanned_file_parent file.scanned_file_leaf) in
    opened := descriptor :: !opened;
    file.scanned_file_descriptor <- Some descriptor;
    let* opened = protect "publication-file-stat-failed" path (fun () ->
        Unix.fstat descriptor |> source_identity) in
    file.scanned_file_identity <- Some opened;
    if opened.kind <> Unix.S_REG || opened.uid <> Unix.geteuid ()
       || opened.nlink <> 1 then
      make_error "publication-file-identity" path
        "expected an owner-held single-link regular file"
    else if opened.perm <> 0o600 then
      make_error "publication-file-mode" path "published file mode is not 0600"
    else if not (publication_file_size_accepts opened.size)
            || not (publication_size_accepts ~used:!total ~next:opened.size) then
      make_error "publication-size-limit" path "published bytes exceed fixed limits"
    else
      let* () = step hooks ("validation-after-file-open:" ^ relative) in
      let bytes = Bytes.create opened.size in
      let rec fill offset =
        if offset = Bytes.length bytes then Ok ()
        else
          let* count = protect "publication-file-read-failed" path (fun () ->
              Unix.read descriptor bytes offset (Bytes.length bytes - offset)) in
          if count = 0 then make_error "publication-file-changed" path "early EOF"
          else fill (offset + count)
      in
      let* () = fill 0 in
      let probe = Bytes.create 1 in
      let* extra = protect "publication-file-read-failed" path (fun () ->
          Unix.read descriptor probe 0 1) in
      let* after = protect "publication-file-stat-failed" path (fun () ->
          Unix.fstat descriptor |> source_identity) in
      let* matches = protect "publication-file-changed" path (fun () ->
          entry_matches_descriptor file.scanned_file_parent file.scanned_file_leaf
            descriptor) in
      if extra <> 0 || not (same_source_identity opened after) || not matches then
        make_error "publication-file-changed" path "file changed during validation"
      else begin
        total := !total + Bytes.length bytes;
        Ok bytes
      end

  let verify_scanned_tree directories files =
    let rec verify_directories = function
      | [] -> Ok ()
      | directory :: rest ->
          let location = if directory.scanned_relative = "" then "publication"
            else directory.scanned_relative in
          let* stats = protect "publication-tree-stat-failed" location (fun () ->
              Unix.fstat directory.scanned_descriptor) in
          let* matches = protect "publication-directory-changed" location (fun () ->
              entry_matches_descriptor directory.scanned_parent directory.scanned_leaf
                directory.scanned_descriptor) in
          let* names = protect "publication-directory-read-failed" location (fun () ->
              list_directory directory.scanned_descriptor |> Array.to_list
              |> List.sort String.compare) in
          if stats.Unix.st_kind <> Unix.S_DIR || stats.Unix.st_uid <> Unix.geteuid ()
             || stats.Unix.st_perm land 0o777 <> 0o700 then
            make_error "publication-directory-mode" location
              "published directory is not owner-held 0700"
          else if not matches || names <> directory.scanned_names then
            make_error "publication-directory-changed" location
              "directory identity or entries changed during validation"
          else verify_directories rest
    in
    let rec verify_files = function
      | [] -> Ok ()
      | file :: rest ->
          (match file.scanned_file_descriptor, file.scanned_file_identity with
           | Some descriptor, Some before ->
               let path = file.scanned_file_relative in
               let* after = protect "publication-file-stat-failed" path (fun () ->
                   Unix.fstat descriptor |> source_identity) in
               let* matches = protect "publication-file-changed" path (fun () ->
                   entry_matches_descriptor file.scanned_file_parent
                     file.scanned_file_leaf descriptor) in
               if not matches || not (same_source_identity before after) then
                 make_error "publication-file-changed" path
                   "file identity changed during validation"
               else verify_files rest
           | _ ->
               make_error "publication-file-unread" file.scanned_file_relative
                 "tree file was not captured")
    in
    let* () = verify_directories directories in
    verify_files files

  let assoc_member name = function
    | `Assoc fields -> List.assoc_opt name fields
    | _ -> None

  let json_string_at name json =
    match assoc_member name json with
    | Some (`String value) -> Ok value
    | _ -> make_error "receipt-schema" ("receipt." ^ name) "expected string"

  let parse_route json =
    let* route_case = json_string_at "case_class" json in
    let* route_id = json_string_at "route_id" json in
    let* case_id = json_string_at "case_id" json in
    let* profile_id = json_string_at "route_profile_id" json in
    let* profile_sha256 = json_string_at "route_profile_sha256" json in
    let* source_sha256 = json_string_at "source_sha256" json in
    let* status = json_string_at "status" json in
    let* disposition = json_string_at "disposition" json in
    let* stdout_path = json_string_at "stdout_path" json in
    let* stdout_sha256 = json_string_at "stdout_sha256" json in
    let* stderr_path = json_string_at "stderr_path" json in
    let* stderr_sha256 = json_string_at "stderr_sha256" json in
    Ok { route_case; route_id; case_id; profile_id; profile_sha256;
         source_sha256; status; disposition; stdout_path; stdout_sha256;
         stderr_path; stderr_sha256 }

  let parse_routes model json =
    let* values = match assoc_member "routes" json with
      | Some (`List values) -> Ok values
      | _ -> make_error "receipt-schema" "receipt.routes" "expected array" in
    let rec loop accumulated = function
      | [] -> Ok (List.rev accumulated)
      | value :: rest -> let* route = parse_route value in loop (route :: accumulated) rest
    in
    let* routes = loop [] values in
    let canonical_exit_status value =
      if not (String.starts_with ~prefix:"exited:" value) then None
      else
        let digits = String.sub value 7 (String.length value - 7) in
          (match int_of_string_opt digits with
           | Some code when code >= 0 && code <= 255
                            && string_of_int code = digits -> Some code
           | _ -> None)
    in
    let validate route =
      let expected_source = match route.route_case with
        | "positive" -> Some model.source.evidence_sha256
        | "invalid" -> Some model.invalid_source.invalid_file.evidence_sha256
        | _ -> None
      in
      if not (safe_leaf route.route_id) || not (safe_leaf route.case_id) then
        make_error "receipt-route-invalid" route.route_case "invalid route or case ID"
      else if route.profile_id <> model.route_profile_id
              || route.profile_sha256 <> model.route_profile_sha256
              || expected_source <> Some route.source_sha256 then
        make_error "receipt-route-mismatch" route.route_case "route identity mismatch"
      else if route.stdout_path <> "commands/" ^ route.route_case ^ ".stdout"
              || route.stderr_path <> "commands/" ^ route.route_case ^ ".stderr"
              || not (valid_sha route.stdout_sha256)
              || not (valid_sha route.stderr_sha256) then
        make_error "receipt-route-mismatch" route.route_case "command fact mismatch"
      else if route.route_case = "positive"
              && (route.status <> "exited:0" || route.disposition <> "success") then
        make_error "receipt-route-outcome" route.route_case route.status
      else if route.route_case = "invalid"
              && (match canonical_exit_status route.status with
                  | Some code when code <> 0
                                   && route.disposition = "evidence-error" -> false
                  | _ -> true) then
        make_error "receipt-route-outcome" route.route_case route.status
      else Ok ()
    in
    let rec validate_all = function
      | [] -> Ok ()
      | route :: rest -> let* () = validate route in validate_all rest
    in
    let* () = validate_all routes in
    let classes = List.map (fun route -> route.route_case) routes |> List.sort String.compare in
    if classes <> ["invalid"; "positive"] then
      make_error "receipt-route-count" "receipt.routes"
        "exactly one positive and one invalid route are required"
    else Ok routes

  let expected_publication_paths model =
    let values = Hashtbl.create 32 in
    let add path role = Hashtbl.add values path role in
    add "sources/valid" "source:valid";
    add "sources/invalid" "source:invalid";
    Array.iter (fun artifact ->
        let leaf = Filename.basename artifact.artifact_file.evidence_path in
        add ("artifacts/" ^ leaf) ("artifact:" ^ artifact.artifact_kind))
      model.artifacts;
    ["positive"; "invalid"] |> List.iter (fun case_name ->
        add ("commands/" ^ case_name ^ ".stdout")
          ("command:" ^ case_name ^ ":stdout");
        add ("commands/" ^ case_name ^ ".stderr")
          ("command:" ^ case_name ^ ":stderr"));
    Array.iter (fun vector ->
        let prefix = "vectors/" ^ vector.vector_id ^ "/" in
        add (prefix ^ "input") ("vector:" ^ vector.vector_id ^ ":input");
        add (prefix ^ "context") ("vector:" ^ vector.vector_id ^ ":context");
        Array.iter (fun serialization ->
            match serialization.serialization_bytes with
            | None -> ()
            | Some _ ->
                add (prefix ^ serialization.serialization_role)
                  ("vector:" ^ vector.vector_id ^ ":" ^ serialization.serialization_role))
          vector.vector_serializations)
      model.vectors;
    values

  let parse_file_roles model json =
    let expected = expected_publication_paths model in
    let* values = match assoc_member "files" json with
      | Some (`List values) -> Ok values
      | _ -> make_error "receipt-schema" "receipt.files" "expected array" in
    let roles = Hashtbl.create (List.length values) in
    let rec loop = function
      | [] -> Ok ()
      | value :: rest ->
          let* path = json_string_at "path" value in
          let* role = json_string_at "role" value in
          let* digest = json_string_at "sha256" value in
          let* length = match assoc_member "length" value with
            | Some (`Int value) when value >= 0 -> Ok value
            | _ -> make_error "receipt-schema" path "invalid file length" in
          if not (safe_relative_path path) || Hashtbl.mem roles path then
            make_error "receipt-file-path" path "duplicate or unsafe path"
          else if Hashtbl.find_opt expected path <> Some role || not (valid_sha digest) then
            make_error "receipt-file-role" path role
          else begin
            Hashtbl.add roles path (role, length, digest);
            loop rest
          end
    in
    let* () = loop values in
    if Hashtbl.length roles <> Hashtbl.length expected
       || Hashtbl.to_seq_keys expected
          |> Seq.exists (fun path -> not (Hashtbl.mem roles path)) then
      make_error "receipt-file-count" "receipt.files" "file set is incomplete"
    else Ok roles

  let validate_with ?(hooks=no_hooks) ~evidence ~directory () =
    let model = Evidence.model evidence in
    let* () = validate_model model in
    if Filename.is_relative directory || String.contains directory '\000' then
      make_error "publication-directory-invalid" directory "path is not absolute"
    else
      let* canonical = protect "publication-directory-invalid" directory (fun () ->
          Unix.realpath directory) in
      if canonical <> directory then
        make_error "publication-directory-invalid" directory
          "path is not canonical"
      else
        let* initial_root = protect "publication-directory-invalid" directory
            (fun () -> Unix.lstat directory |> source_identity) in
        let root_leaf = Filename.basename directory
        and parent_path = Filename.dirname directory in
        if not (safe_leaf root_leaf) then
          make_error "publication-directory-invalid" directory
            "publication cannot be the filesystem root"
        else
          let* parent_fd = protect "publication-parent-open-failed" directory (fun () ->
              open_directory_nofollow parent_path) in
          let opened = ref [parent_fd] in
          let result = try
            let* () = step hooks "validation-before-root-open" in
            let* root_fd = protect "publication-directory-open-failed" directory
                (fun () -> open_directory_at_nofollow parent_fd root_leaf) in
            opened := root_fd :: !opened;
            let* () = step hooks "validation-after-root-open" in
            let* opened_root = protect "publication-directory-changed" directory
                (fun () -> Unix.fstat root_fd |> source_identity) in
            let* () =
              if same_source_identity initial_root opened_root then Ok ()
              else make_error "publication-directory-changed" directory
                  "opened publication identity changed"
            in
            let* directories, scanned_files =
              scan_tree_at hooks ~root_parent:parent_fd ~root_leaf
                ~root_descriptor:root_fd ~opened
            in
            let directory_paths =
              directories |> List.filter_map (fun value ->
                  if value.scanned_relative = "" then None
                  else Some value.scanned_relative) |> List.sort String.compare
            and paths =
              scanned_files |> List.map (fun value -> value.scanned_file_relative)
              |> List.sort String.compare
            in
            let expected_directories =
              ["artifacts"; "commands"; "sources"; "vectors"]
              @ (Array.to_list model.vectors
                 |> List.map (fun vector -> "vectors/" ^ vector.vector_id))
              |> List.sort String.compare
            in
            if directory_paths <> expected_directories then
              make_error "publication-directory-set" directory
                "directory set differs from the sealed evidence"
            else
              let by_path = Hashtbl.create (List.length scanned_files) in
              List.iter (fun file ->
                  Hashtbl.add by_path file.scanned_file_relative file) scanned_files;
              let* receipt_file = match Hashtbl.find_opt by_path "receipt.json" with
                | Some value -> Ok value
                | None -> make_error "receipt-missing" directory
                    "receipt.json is absent" in
              let total = ref 0 in
              let* receipt_bytes =
                read_scanned_file hooks ~root:directory ~total ~opened receipt_file in
              let* json = protect "receipt-json" "receipt.json" (fun () ->
                  Yojson.Safe.from_string (Bytes.to_string receipt_bytes)) in
              let* schema = json_string_at "schema" json in
              if schema <> "cabol.family.publication-d3/v1" then
                make_error "receipt-schema" "receipt.schema" schema
              else
                let* routes = parse_routes model json in
                let* roles = parse_file_roles model json in
                let expected_paths =
                  Hashtbl.to_seq_keys roles |> List.of_seq |> List.sort String.compare
                in
                if paths <> List.sort String.compare ("receipt.json" :: expected_paths) then
                  make_error "publication-file-set" directory
                    "filesystem files differ from receipt"
                else
                  let rec read_files accumulated = function
                    | [] -> Ok (List.rev accumulated)
                    | relative :: rest ->
                        let scanned = Hashtbl.find by_path relative in
                        let* bytes =
                          read_scanned_file hooks ~root:directory ~total ~opened scanned in
                        let role, declared_length, declared_sha =
                          Hashtbl.find roles relative in
                        if Bytes.length bytes <> declared_length
                           || sha256 bytes <> declared_sha then
                          make_error "publication-file-digest" relative
                            "file bytes differ from receipt"
                        else
                          read_files
                            ({ relative_path=relative; role; bytes;
                               length=Bytes.length bytes; sha256=sha256 bytes }
                             :: accumulated)
                            rest
                  in
                  let* files = read_files [] expected_paths in
                  let* () = step hooks "validation-before-final-check" in
                  let* () = verify_scanned_tree directories scanned_files in
                  let metadata = metadata_json model routes files in
                  let metadata_bytes = Bytes.of_string (Yojson.Safe.to_string metadata) in
                  let content_sha256 = sha256
                      (Bytes.cat
                         (Bytes.of_string
                            "cabol.family.publication-content-d3/v1\000")
                         metadata_bytes) in
                  let expected_receipt =
                    receipt_json metadata content_sha256 |> Yojson.Safe.to_string
                    |> Bytes.of_string
                  in
                  if not (Bytes.equal receipt_bytes expected_receipt) then
                    make_error "receipt-content-mismatch" "receipt.json"
                      "receipt is not the canonical sealed publication"
                  else
                    Ok
                      { directory;
                        receipt_path=Filename.concat directory "receipt.json";
                        receipt_bytes=Bytes.copy receipt_bytes;
                        receipt_sha256=nominal_sha256 receipt_bytes;
                        content_sha256=Option.get
                          (Cabol_family_evidence.Sha256_hex.of_string content_sha256);
                        durability=Parent_sync_uncertain }
          with exn ->
            make_error "validator-failed" directory (Printexc.to_string exn)
          in
          List.iter close_noerr !opened;
          result

  let validate_against ~evidence ~directory =
    validate_with ~evidence ~directory ()
end
