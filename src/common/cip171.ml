(** CIP-0171 source-verification manifest generator.

    CABOL emits the JSON manifest consumed by [uplx cip171 encode].
    The encoder turns this into Cardano auxiliary metadata under
    label 1984, chunking the serialized PlutusData as required by
    transaction metadata limits.

    CABOL is not in uplx's built-in compiler-name table, so the
    manifest always includes an explicit [constructorId]. *)

let default_constructor_id = 6
let default_compiler = "CABOL"
let default_compiler_version = "cabol-0.1.0"

let is_hex c =
  match c with
  | '0' .. '9' | 'a' .. 'f' | 'A' .. 'F' -> true
  | _ -> false

let strip_hex_prefix s =
  let len = String.length s in
  if len >= 2 && s.[0] = '0' && (s.[1] = 'x' || s.[1] = 'X') then
    String.sub s 2 (len - 2)
  else
    s

let normalize_commit_hash hash =
  let hash = String.trim hash |> strip_hex_prefix in
  let len = String.length hash in
  if len <> 40 && len <> 64 then
    failwith
      "CIP-0171 commit hash must be 20-byte SHA-1 or 32-byte SHA-256 hex";
  String.iter
    (fun c ->
      if not (is_hex c) then
        failwith "CIP-0171 commit hash contains a non-hex character")
    hash;
  String.lowercase_ascii hash

let require_non_empty field value =
  let value = String.trim value in
  if value = "" then
    failwith (Printf.sprintf "CIP-0171 %s must be non-empty" field);
  value

let build_manifest ~constructor_id ~source_url ~commit_hash ?source_path
    ~compiler_version () =
  if constructor_id < 0 then
    failwith "CIP-0171 constructorId must be non-negative";
  let source_url = require_non_empty "sourceUrl" source_url in
  let compiler_version =
    require_non_empty "compilerVersion" compiler_version
  in
  let commit_hash = normalize_commit_hash commit_hash in
  let fields = [
    "constructorId", Cip57.J_int constructor_id;
    "compiler", Cip57.J_str default_compiler;
    "sourceUrl", Cip57.J_str source_url;
    "commitHash", Cip57.J_str commit_hash;
  ] in
  let fields =
    match source_path with
    | Some path ->
        let path = String.trim path in
        if path = "" then
          fields
        else
          fields @ [ "sourcePath", Cip57.J_str path ]
    | None -> fields
  in
  Cip57.J_obj (fields @ [ "compilerVersion", Cip57.J_str compiler_version ])
