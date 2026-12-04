(** Non-installed validation boundary for the AdaBasic public profile. *)

module Artifacts = Cabol_backend.Backend_artifacts
module Source_map = Cabol_backend.Source_map_v3_reader

let map_names_exact_paths ~source ~pretty map =
  try
    match Yojson.Safe.from_string map with
    | `Assoc fields ->
        List.assoc_opt "file" fields = Some (`String pretty)
        && List.assoc_opt "sources" fields
           = Some (`List [ `String source ])
    | _ -> false
  with Yojson.Json_error _ -> false

let map_is_coherent ~source ~pretty uplc_text map =
  map_names_exact_paths ~source ~pretty map
  &&
  match
    Source_map.validate_generated_text
      ~empty_policy:Source_map.Require_nonempty ~generated_text:uplc_text map
  with
  | Ok _ -> true
  | Error _ -> false

let map_is_fabricated map =
  try
    match Yojson.Safe.from_string map with
    | `Assoc fields ->
        List.assoc_opt "names" fields
        = Some (`List [ `String "adabasic-public-entry" ])
    | _ -> false
  with Yojson.Json_error _ -> false

let validate_public_source_map ~source ~pretty artifacts =
  match artifacts.Artifacts.source_map_v3 with
  | None -> Error "adabasic: public compile produced no source map"
  | Some map when map_is_fabricated map ->
      Error "adabasic: public compile rejected a fabricated source map"
  | Some map
    when map_is_coherent ~source ~pretty artifacts.uplc_text map ->
      Ok map
  | Some _ ->
      Error "adabasic: public compile produced an incoherent source map"

let validate_public_blueprint ~expected_title ~expected_fingerprint
    ~expected_compiled_code ~expected_uplc_chars blueprint =
  try
    match Yojson.Safe.from_string blueprint with
    | `Assoc fields ->
        let validator =
          match List.assoc_opt "validators" fields with
          | Some (`List [ `Assoc validator ]) -> Some validator
          | _ -> None
        in
        (match List.assoc_opt "adabasicStub" fields, validator with
        | Some (`Bool false), Some validator ->
            let field name = List.assoc_opt name fields
            and validator_field name = List.assoc_opt name validator in
            if field "buildFingerprint" <> Some (`String expected_fingerprint)
            then Error "adabasic: public blueprint fingerprint mismatch"
            else if validator_field "title" <> Some (`String expected_title) then
              Error "adabasic: public blueprint title mismatch"
            else if validator_field "sourceMapPresent" <> Some (`Bool true) then
              Error "adabasic: public blueprint source-map marker mismatch"
            else if
              validator_field "uplcTextChars" <> Some (`Int expected_uplc_chars)
            then Error "adabasic: public blueprint UPLC length mismatch"
            else (
              match validator_field "compiledCode" with
              | Some (`String "") ->
                  Error "adabasic: public blueprint has no compiled code"
              | Some (`String compiled)
                when String.equal compiled expected_compiled_code ->
                  Ok ()
              | Some (`String _) ->
                  Error "adabasic: public blueprint compiled code mismatch"
              | _ -> Error "adabasic: public blueprint has no compiled code")
        | _, Some validator -> (
            match List.assoc_opt "compiledCodeNote" validator with
            | Some (`String cause) ->
                Error ("adabasic: blueprint tool phase: " ^ cause)
            | _ ->
                Error
                  "adabasic: public compile requires a non-stub CIP-57 blueprint")
        | _ -> Error "adabasic: public compile produced a malformed blueprint")
    | _ -> Error "adabasic: public compile produced a malformed blueprint"
  with Yojson.Json_error message ->
    Error
      ("adabasic: public compile produced a malformed blueprint: invalid JSON: "
      ^ message)

module For_test = struct
  let replace_json_field name value fields =
    (name, value) :: List.remove_assoc name fields

  let inject_map_fault fault artifacts =
    match fault, artifacts.Artifacts.source_map_v3 with
    | "missing-map", _ -> { artifacts with source_map_v3 = None }
    | "fabricated-map", Some map ->
        let fabricated =
          try
            match Yojson.Safe.from_string map with
            | `Assoc fields ->
                `Assoc
                  (replace_json_field "names"
                     (`List [ `String "adabasic-public-entry" ]) fields)
                |> Yojson.Safe.to_string
            | _ -> map
          with Yojson.Json_error _ -> map
        in
        { artifacts with source_map_v3 = Some fabricated }
    | _ -> invalid_arg ("unknown map fault " ^ fault)

  let inject_blueprint_fault fault blueprint =
    match fault with
    | "malformed-blueprint" -> "{"
    | "empty-compiled-code" | "mismatched-compiled-code" -> (
        try
          match Yojson.Safe.from_string blueprint with
          | `Assoc fields ->
              let replacement =
                if String.equal fault "empty-compiled-code" then "" else "00"
              in
              let validators =
                match List.assoc_opt "validators" fields with
                | Some (`List [ `Assoc validator ]) ->
                    `List
                      [ `Assoc
                          (replace_json_field "compiledCode"
                             (`String replacement) validator) ]
                | value -> Option.value value ~default:(`List [])
              in
              `Assoc (replace_json_field "validators" validators fields)
              |> Yojson.Safe.to_string
          | _ -> blueprint
        with Yojson.Json_error _ -> blueprint)
    | "mismatched-fingerprint" -> (
        try
          match Yojson.Safe.from_string blueprint with
          | `Assoc fields ->
              `Assoc
                (replace_json_field "buildFingerprint" (`String "mismatch")
                   fields)
              |> Yojson.Safe.to_string
          | _ -> blueprint
        with Yojson.Json_error _ -> blueprint)
    | _ -> invalid_arg ("unknown blueprint fault " ^ fault)
end
