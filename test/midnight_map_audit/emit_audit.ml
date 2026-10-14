open Cabol_common.Ast

let source_default = "test/golden/midnight/map_read_js/map_read_js.cabol"
let output_default = "build/midnight-map-audit"
let usage = "emit_audit.exe [--source CABOL] [--out NEW-DIRECTORY]"
let fail message = prerr_endline ("map audit: " ^ message); exit 2
let read_file path =
  let channel = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr channel) (fun () ->
    really_input_string channel (in_channel_length channel))
let sha256 text = Cabol_common.Sha256.hex_string text
let write_file path bytes =
  let channel = open_out_bin path in
  Fun.protect ~finally:(fun () -> close_out_noerr channel) (fun () ->
    output_string channel bytes; flush channel; Unix.fsync (Unix.descr_of_out_channel channel))
let json_text value = Yojson.Safe.pretty_to_string value ^ "\n"
let assoc = function `Assoc fields -> fields | _ -> fail "internal JSON shape mismatch"
let string_field key json = match List.assoc_opt key (assoc json) with
  | Some (`String value) -> value | _ -> fail ("missing JSON string field " ^ key)
let is_directory path = try (Unix.lstat path).Unix.st_kind = Unix.S_DIR with _ -> false
let source_error (error : Cabol_parser.Parse.parse_error) =
  fail (Printf.sprintf "%s:%d:%d: %s: %s" error.filename error.line error.column
    (Option.value error.diagnostic_code ~default:"parse-error") error.message)
let located_error (loc : loc) code message =
  fail (Printf.sprintf "%s:%d:%d: %s: %s" loc.filename loc.line_start
    loc.col_start code message)

let parse_args () =
  let source = ref source_default and output = ref output_default in
  let rec loop = function
    | [] -> !source, !output
    | "--source" :: value :: rest -> source := value; loop rest
    | "--out" :: value :: rest -> output := value; loop rest
    | ["--help"] -> print_endline usage; exit 0
    | flag :: _ -> fail ("usage: " ^ usage ^ " (unexpected " ^ flag ^ ")")
  in
  loop (List.tl (Array.to_list Sys.argv))

let parse_and_check ~filename source =
  let program = match Cabol_parser.Parse.parse_string ~filename source with
    | Cabol_parser.Parse.Error error -> source_error error
    | Cabol_parser.Parse.Ok program ->
        (match Cabol_parser.Parse.validate_program program with
         | Cabol_parser.Parse.Ok program -> program
         | Cabol_parser.Parse.Error error -> source_error error)
  in
  (match program.environment.node.compiler_target with
   | MidnightZkirV1 -> ()
   | CardanoUplcV3 -> located_error program.environment.loc "wrong-target"
       "map audit requires COMPILER-TARGET MIDNIGHT-ZKIR-V1");
  (match Cabol_validation.Validator.validate_program program with
   | Cabol_validation.Validator.Valid -> ()
   | Cabol_validation.Validator.Invalid errors ->
       (match List.find_opt (fun (error : Cabol_validation.Validator.validation_error) ->
          error.severity = Cabol_validation.Validator.Error) errors with
        | Some error -> located_error error.location error.code error.message
        | None -> fail "source validation failed"));
  match Cabol_validation.Type_checker.check_program program with
  | [] -> program
  | (warning : Cabol_validation.Type_checker.warning) :: _ ->
      located_error warning.w_loc warning.w_code warning.w_message

let lower_and_render program =
  let ir : Cabol_midnight.Midnight_ir.t = Cabol_midnight.Midnight_ir.lower_program program in
  (match List.find_opt (fun (diag : Cabol_midnight.Midnight_ir.diagnostic) ->
      diag.severity = Cabol_midnight.Midnight_ir.Error) ir.diagnostics with
   | Some diag -> located_error diag.loc diag.code diag.message
   | None -> ());
  let abi_text = Cabol_midnight.Backend.product_abi ir in
  let exec_text = Cabol_midnight.Exec_ir_emit.render ir in
  let abi = Yojson.Safe.from_string abi_text and exec = Yojson.Safe.from_string exec_text in
  let circuits = match Cabol_midnight.Direct_executor_template.validate_map_audit ~abi ~exec with
    | Ok circuits -> circuits
    | Error error -> fail ("map structural audit rejected lowered output: " ^ error.detail)
  in
  let provable = List.filter (fun (c : Cabol_midnight.Direct_executor_template.circuit) ->
    c.classification = "provable") circuits in
  if provable = [] then fail "map audit produced no provable circuits";
  let candidates = Cabol_midnight.Direct_zkir_emit.official_ir_source_candidate_files ~ir_minor:0 ir in
  let candidate_names = List.map (fun (name, _, _) -> name) candidates in
  List.iter (fun (c : Cabol_midnight.Direct_executor_template.circuit) ->
    if not (List.mem c.compact_name candidate_names) then
      fail ("provable circuit has no Ready official IR source candidate: " ^ c.compact_name)) provable;
  let serialized = List.map (fun (name, candidate_path, json) ->
    let binary = match Cabol_midnight.Zkir_binary_emit.serialize_json_text json with
      | Ok bytes -> bytes
      | Error error -> fail (name ^ ": native ZKIR serialization failed: " ^ error.detail)
    in
    name, candidate_path, json, binary) candidates in
  let contract_name = ir.contract_name in
  let js = Cabol_midnight.Direct_executor_template.render ~contract_name ~exec_ir_text:exec_text ~circuits in
  ir, abi_text, exec_text, js, circuits, serialized

let artifact path content = `Assoc [
  "path", `String path; "bytes", `Int (String.length content); "sha256", `String (sha256 content)]

let emit ~source_path ~out source_bytes
    ((ir, abi, exec, js, circuits, serialized) :
      Cabol_midnight.Midnight_ir.t * string * string * string *
      Cabol_midnight.Direct_executor_template.circuit list *
      (string * string * string * string) list) =
  let parent = Filename.dirname out in
  if not (is_directory parent) then fail ("output parent must be an existing real directory: " ^ parent);
  if (try ignore (Unix.lstat out); true with Unix.Unix_error (Unix.ENOENT, _, _) -> false) then
    fail ("refusing existing output path: " ^ out);
  Unix.mkdir out 0o755;
  let mkdir path = Unix.mkdir (Filename.concat out path) 0o755 in
  mkdir "contract"; mkdir "zkir";
  let files = ref [] in
  let add path bytes =
    let full = Filename.concat out path in
    write_file full bytes;
    files := artifact path bytes :: !files
  in
  add "contract.midnight-abi.json" abi;
  add "contract.midnight-exec.json" exec;
  add "contract/index.js" js;
  List.iter (fun (name, official_path, json, binary) ->
    if name = "" || not (String.for_all (function 'a'..'z' | 'A'..'Z' | '0'..'9' | '_' -> true | _ -> false) name) then
      fail ("unsafe generated circuit name: " ^ name);
    let base = "zkir/" ^ name in
    add (base ^ ".zkir.json") json;
    add (base ^ ".bzkir") binary;
    ignore official_path) serialized;
  let circuit_json = `List (List.map Cabol_midnight.Direct_executor_template.circuit_json circuits) in
  let candidate_json = `List (List.map (fun (name, official_path, json, binary) ->
    `Assoc [
      "compactName", `String name;
      "ready", `Bool true;
      "officialIrSourceCandidatePath", `String official_path;
      "candidateJsonPath", `String ("zkir/" ^ name ^ ".zkir.json");
      "candidateJsonSha256", `String (sha256 json);
      "serializedBinaryPath", `String ("zkir/" ^ name ^ ".bzkir");
      "serializedBinarySha256", `String (sha256 binary);
    ]) serialized) in
  let manifest = `Assoc [
    "format", `String "cabol-midnight-map-audit";
    "version", `Int 1;
    "target", `String "MIDNIGHT-ZKIR-V1";
    "productAdmission", `Bool false;
    "proofVerified", `String "not-requested";
    "officialArtifactsValidated", `Bool false;
    "source", `Assoc ["path", `String source_path;
      "bytes", `Int (String.length source_bytes); "sha256", `String (sha256 source_bytes)];
    "contract", `String ir.contract_name;
    "circuits", circuit_json;
    "nativeCandidates", candidate_json;
    "artifacts", `List (List.rev !files)] in
  let manifest_text = json_text manifest in
  write_file (Filename.concat out "audit-manifest.json") manifest_text;
  Printf.printf "map audit emitted: %s\nsource sha256: %s\nABI sha256: %s\nexec sha256: %s\nexecutor sha256: %s\n"
    out (sha256 source_bytes) (sha256 abi) (sha256 exec) (sha256 js)

let () =
  try
    let source_path, out = parse_args () in
    let source_bytes = read_file source_path in
    let program = parse_and_check ~filename:source_path source_bytes in
    let rendered = lower_and_render program in
    emit ~source_path ~out source_bytes rendered
  with
  | Sys_error message -> fail message
  | Unix.Unix_error (error, operation, path) ->
      fail (Printf.sprintf "%s %s: %s" operation path (Unix.error_message error))
  | Yojson.Json_error message -> fail ("generated JSON is invalid: " ^ message)
  | Invalid_argument message | Failure message -> fail message
