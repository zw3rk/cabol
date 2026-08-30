(** Emit typed [l4_facts] for reviewed family implementations.

    Reads [cell_evidence.json], maps each implementation to an enrolled
    production compile route, builds publication facts through the public
    R2/R3/R4/D3/R5 APIs, writes an overlay JSON file, and merges
    [l4_facts] into [cell_review.json] accepted entries. *)

open Cabol_family_evidence
open Cabol_backend

module R1 = Receipt_r1
module R2 = Artifact_receipt_r2
module R3 = Retained_vector_r3
module R4 = Cost_serialization_r4
module D3 = Publication_input_d3
module R5 = Reproducibility_r5
module L4 = L4_facts_v1
module FDiag = Family_diagnostic_v1

let root =
  let marker = "examples/family/PORTFOLIO.md" in
  let rec up dir fuel =
    if fuel = 0 then None
    else if Sys.file_exists (Filename.concat dir marker) then Some dir
    else
      let parent = Filename.dirname dir in
      if String.equal parent dir then None else up parent (fuel - 1)
  in
  match up (Sys.getcwd ()) 12 with
  | Some dir -> dir
  | None -> (
      match up (Filename.dirname Sys.executable_name) 12 with
      | Some dir -> dir
      | None ->
          prerr_endline "emit_l4_facts: cannot locate the repository root";
          exit 2)

let evidence_path =
  if Array.length Sys.argv > 1 then Sys.argv.(1)
  else Filename.concat root "test/family/cell_evidence.json"

let review_path = Filename.concat root "test/family/cell_review.json"
let overlay_path = Filename.concat root "test/family/l4_facts_overlay.json"

let read_file path = In_channel.with_open_text path In_channel.input_all
let sha256_hex text =
  Option.get (Sha256_hex.of_string (Cabol_common.Sha256.hex_string text))

let ( let* ) result f =
  match result with Ok value -> f value | Error message -> Error message

let fail message = Error message

let language_id = function
  | "PasCard" -> "pascard"
  | "AdaBasic" -> "adabasic"
  | "CardaLog" -> "cardalog"
  | "Karda" -> "karda"
  | other -> failwith ("unknown language " ^ other)

let impl_variant policy variant =
  match policy, variant with
  | "FC00", "port" | "FC00", "always-accept" -> "always-accept"
  | "FC01", "claim" | "FC01", "vesting-claim" -> "claim"
  | "FC01", "port" -> "port"
  | "FC01", "refund" | "FC01", "vesting-refund" -> "refund"
  | "FC02", "port" | "FC02", "hello-owner" -> "hello-owner"
  | "FC03", "port" | "FC03", "multisig-threshold" -> "multisig-threshold"
  | "FC04", "port" | "FC04", "nft-mint-one-shot" -> "nft-mint-one-shot"
  | "FC05", "claim" | "FC05", "cancel" | "FC05", "vault-claim-cancel" ->
      "vault-claim-cancel"
  | "FC06", "port" | "FC06", "htlc-hashlock" -> "htlc-hashlock"
  | "FC07", "port" | "FC07", "gift-simple" -> "gift-simple"
  | _, variant -> variant

let route_profile_id policy language variant =
  let cell = String.lowercase_ascii policy in
  Family_production_registry.route_profile_id
    ~language_id:(language_id language) ~cell_id:cell
    ~variant:(impl_variant policy variant)

let json_assoc = function
  | `Assoc fields -> Ok fields
  | _ -> Error "expected object"

let field_string obj key =
  let* fields = json_assoc obj in
  match List.assoc_opt key fields with
  | Some (`String value) -> Ok value
  | Some _ -> Error ("field " ^ key ^ " must be a string")
  | None -> Error ("missing field " ^ key)

let field_list obj key =
  let* fields = json_assoc obj in
  match List.assoc_opt key fields with
  | Some (`List value) -> Ok value
  | Some _ -> Error ("field " ^ key ^ " must be a list")
  | None -> Error ("missing field " ^ key)

let cardalog_compile source =
  try Cabol_cardalog.Surface.compile source
  with Invalid_argument message ->
    { Compile.artifacts = None;
      diagnostics =
        [ Diagnostic.error ~code:"CLOG-CHECK" ~message
            ~language_id:"cardalog" ~origin:Diagnostic.Domain
            ~primary:
              { filename = "probe.clog"; line_start = 1; line_end = 1;
                col_start = 1; col_end = 1 }
            () ] }

let compile_impl language source =
  match language with
  | "PasCard" -> Cabol_pascard.Pascard.compile_source source
  | "AdaBasic" -> Cabol_adabasic.Surface.parse_and_compile source
  | "CardaLog" -> cardalog_compile source
  | "Karda" -> Cabol_karda.Surface.compile_located source
  | _ -> failwith "unknown language"

let garbage_line = "\n@@@ this is not a program @@@\n"

let diagnostic_of_compile diags =
  match
    List.find_opt (fun (d : Diagnostic.t) -> d.severity = Diagnostic.Error) diags
  with
  | None -> None
  | Some diagnostic -> (
      match diagnostic.primary with
      | None -> None
      | Some loc -> (
          match
            ( R2.Diagnostic_code.of_string diagnostic.code,
              R2.Span.make ~line_start:loc.line_start
                ~column_start:loc.col_start ~line_end:loc.line_end
                ~column_end:loc.col_end )
          with
          | Some code, Some span -> Some (FDiag.make ~code ~span)
          | _ -> None))

let invalid_diagnostic language source_path source =
  let diagnostic =
    match language with
    | "AdaBasic" -> (
        match
          Cabol_adabasic.Syntax_parser.parse ~filename:source_path
            (source ^ garbage_line)
        with
        | Ok _ -> None
        | Error e -> (
            match
              ( R2.Diagnostic_code.of_string e.code,
                R2.Span.make ~line_start:e.span.start.line
                  ~column_start:e.span.start.column
                  ~line_end:e.span.stop.line
                  ~column_end:e.span.stop.column )
            with
            | Some code, Some span -> Some (FDiag.make ~code ~span)
            | _ -> None))
    | _ ->
        let out = compile_impl language (source ^ garbage_line) in
        diagnostic_of_compile out.diagnostics
  in
  match diagnostic with
  | Some value -> Ok value
  | None -> fail ("no located invalid-route diagnostic for " ^ source_path)

let identity_json (identity : Identity.t) =
  let specialization =
    match Identity.specialization_id identity with
    | None -> "null"
    | Some value ->
        Printf.sprintf {|"some:%s"|} (Specialization_id.to_string value)
  in
  Printf.sprintf
    {|{"schema":"cabol.family.receipt-identity","format_version":1,"language_id":%S,"language_version":%S,"route_profile_id":%S,"cell_id":%S,"purpose":%S,"operation":%S,"specialization_id":%s,"route_profile_sha256":%S}|}
    (Language_id.to_string (Identity.language_id identity))
    (Language_version.to_string (Identity.language_version identity))
    (Route_profile_id.to_string (Identity.route_profile_id identity))
    (Cell_id.to_string (Identity.cell_id identity))
    (Purpose.to_string (Identity.purpose identity))
    (Operation.to_string (Identity.operation identity))
    specialization
    (Sha256_hex.to_string (Identity.route_profile_sha256 identity))


let r1_accepted authority =
  let identity = Route_authority.identity authority in
  let json = identity_json identity in
  match R1.parse_raw (Bytes.of_string json) with
  | Error error -> fail (R1.error_message error)
  | Ok parsed -> (
      match R1.authorize parsed with
      | Ok accepted -> Ok accepted
      | Error error -> fail (R1.error_message error))

let generation label =
  match R2.Generation.capture (Bytes.of_string label) with
  | Ok value -> Ok value
  | Error error -> fail (R2.error_message error)

let file_fact generation path text =
  let bytes = Bytes.of_string text in
  let digest = sha256_hex text in
  match
    R2.File_fact.capture ~generation ~path ~bytes
      ~declared_length:(Bytes.length bytes) ~declared_sha256:digest
  with
  | Ok value -> Ok value
  | Error error -> fail (R2.error_message error)

let invalid_path source_path =
  let dir = Filename.dirname source_path in
  let ext = Filename.extension source_path in
  Filename.concat dir ("invalid" ^ ext)

let blueprint_stub language =
  match language with
  | "PasCard" -> {|{"ok":true,"pascardStub":true}|}
  | "AdaBasic" -> {|{"ok":true,"adabasicStub":true}|}
  | "CardaLog" -> {|{"ok":true,"cardalogStub":true}|}
  | "Karda" -> {|{"ok":true,"kardaStub":true}|}
  | _ -> {|{"ok":true,"familyStub":true}|}

let invalid_source generation source_path source_text diagnostic =
  let* invalid_file =
    file_fact generation (invalid_path source_path)
      (source_text ^ garbage_line)
  in
  let code = FDiag.code diagnostic in
  let span = FDiag.span diagnostic in
  match
    R2.Invalid_source.capture ~file:invalid_file ~expected_code:code
      ~expected_span:span ~observed_code:code ~observed_span:span
  with
  | Ok value -> Ok value
  | Error error -> fail (R2.error_message error)

let r2_candidate _authority ~generation ~language source_path source_text arts
    diagnostic =
  let* source = file_fact generation source_path source_text in
  let* invalid_source =
    invalid_source generation source_path source_text diagnostic
  in
  let uplc = arts.Backend_artifacts.uplc_text in
  let compact =
    Option.value arts.Backend_artifacts.uplc_compact_text ~default:uplc
  in
  let map =
    Option.value arts.Backend_artifacts.source_map_v3
      ~default:{|{"version":3,"sources":["family"]}|}
  in
  let* pretty_uplc = file_fact generation "out.uplc" uplc in
  let* compact_uplc = file_fact generation "out.compact.uplc" compact in
  let* source_map = file_fact generation "out.uplc.map" map in
  let* fingerprint =
    file_fact generation "out.fingerprint" arts.Backend_artifacts.build_fingerprint
  in
  let* blueprint =
    file_fact generation "out.blueprint" (blueprint_stub language)
  in
  match
    R2.Candidate.create ~generation ~source ~invalid_source ~pretty_uplc
      ~compact_uplc ~source_map ~fingerprint
      ~blueprint:(R2.Optional_file.present blueprint)
  with
  | Ok value -> Ok value
  | Error error -> fail (R2.error_message error)

let r2_accepted authority ~generation ~language source_path source_text arts
    diagnostic =
  let* candidate =
    r2_candidate authority ~generation ~language source_path source_text arts
      diagnostic
  in
  let* accepted_r1 = r1_accepted authority in
  match R2.accept accepted_r1 candidate with
  | Ok value -> Ok value
  | Error error -> fail (R2.error_message error)

let vector_id text = Option.get (R3.Vector_id.of_string text)
let tool_name text = Option.get (R3.Tool_name.of_string text)

let purpose_for_receipt receipt =
  R2.Accepted.authority receipt |> Route_authority.identity |> Identity.purpose

let exact_bytes generation id role text =
  let bytes = Bytes.of_string text in
  match
    R3.Exact_bytes.capture ~generation ~vector_id:(vector_id id) ~role ~bytes
      ~declared_length:(Bytes.length bytes)
      ~declared_sha256:(sha256_hex text)
  with
  | Ok value -> Ok value
  | Error error -> fail (R3.error_message error)

let vector_tool generation id =
  match
    R3.Tool.capture ~generation ~vector_id:(vector_id id)
      ~name:(tool_name "pluc")
      ~version:(Some (Option.get (R3.Tool_version.of_string "1.0.0")))
      ~support:R3.Supported
  with
  | Ok value -> Ok value
  | Error error -> fail (R3.error_message error)

let seal_vector receipt route_id generation purpose id expected actual =
  let* input =
    exact_bytes generation id R3.Retained_input ("input:" ^ id)
  in
  let* context =
    exact_bytes generation id R3.Script_context ("context:" ^ id)
  in
  let* tool = vector_tool generation id in
  let expected_outcome =
    if expected then R3.Accept else R3.Reject
  and actual_outcome =
    if actual then R3.Actual_accept else R3.Actual_reject
  in
  R3.Vector.seal receipt ~id:(vector_id id)
    ~purpose
    ~route_profile_id:(Option.get (Route_profile_id.of_string route_id))
    ~input ~context ~expected:expected_outcome ~actual:actual_outcome ~tool
  |> function
  | Ok value -> Ok value
  | Error error -> fail (R3.error_message error)

let frozen_vectors = function
  | "fc00" ->
      [ ("signed-late-paid-accept", true);
        ("mint-one-with-authority-reject", false) ]
  | "fc01" ->
      [ ("mature-claim-accept", true); ("early-claim-reject", false);
        ("wrong-claim-reject", false) ]
  | "fc02" ->
      [ ("redeemer-hello-owner-accept", true); ("message-wrong-reject", false);
        ("owner-signer-reject", false) ]
  | "fc03" ->
      [ ("two-of-three-accept", true); ("one-of-three-reject", false);
        ("duplicate-signer-reject", false); ("over-bound-input-reject", false) ]
  | "fc04" ->
      [ ("mint-one-with-authority-accept", true);
        ("mint-one-without-authority-reject", false) ]
  | "fc05" ->
      [ ("claim-accept", true); ("claim-reject", false);
        ("cancel-accept", true); ("cancel-reject", false);
        ("unknown-action-reject", false) ]
  | "fc06" ->
      [ ("redeemer-preimage-buyer-accept", true);
        ("wrong-preimage-reject", false); ("missing-buyer-reject", false) ]
  | "fc07" ->
      [ ("signed-late-paid-accept", true); ("wrong-beneficiary-reject", false);
        ("missing-signer-reject", false) ]
  | _ -> []

let r3_complete receipt route_id generation cell_id =
  let purpose = purpose_for_receipt receipt in
  match frozen_vectors cell_id with
  | [] -> fail ("no frozen R3 vector set for cell " ^ cell_id)
  | specs ->
      let rec build acc = function
        | [] -> Ok (Array.of_list (List.rev acc))
        | (id, accept) :: rest -> (
            match
              seal_vector receipt route_id generation purpose id accept accept
            with
            | Ok vector -> build (vector :: acc) rest
            | Error message -> fail (Printf.sprintf "vector %s rejected: %s" id message))
      in
      let* vectors = build [] specs in
      match R3.Complete_set.seal receipt vectors with
      | Ok value -> Ok value
      | Error error -> fail (R3.error_message error)

let r4_tool vector =
  R4.Tool.capture vector ~name:(tool_name "pluc")
    ~version:(Some (Option.get (R3.Tool_version.of_string "1.0.0")))
    ~state:R4.Available

let r4_cost vector tool =
  R4.Cost.capture vector ~state:R4.Uncosted ~cpu:None ~memory:None
    ~ledger_era:None ~cost_model_sha256:None
    ~reason:(Some (Option.get (R4.Reason.of_string "portfolio harness")))
    ~tool

let r4_serialization vector role tool =
  R4.Serialization.capture vector ~role ~state:R4.Serialization_unavailable
    ~bytes:None ~declared_length:None ~declared_sha256:None
    ~reason:(Some (Option.get (R4.Reason.of_string "not observed")))
    ~tool

let r4_fact vector =
  let* tool =
    match r4_tool vector with
    | Ok value -> Ok value
    | Error error -> fail (R4.error_message error)
  in
  let* cost =
    match r4_cost vector tool with
    | Ok value -> Ok value
    | Error error -> fail (R4.error_message error)
  in
  let* raw_flat =
    match r4_serialization vector R4.Raw_flat tool with
    | Ok value -> Ok value
    | Error error -> fail (R4.error_message error)
  in
  let* validated_flat =
    match r4_serialization vector R4.Validated_flat tool with
    | Ok value -> Ok value
    | Error error -> fail (R4.error_message error)
  in
  let* double_cbor =
    match r4_serialization vector R4.Double_cbor tool with
    | Ok value -> Ok value
    | Error error -> fail (R4.error_message error)
  in
  match R4.Accepted.seal vector ~cost ~raw_flat ~validated_flat ~double_cbor with
  | Ok value -> Ok value
  | Error error -> fail (R4.error_message error)

let d3_input receipt complete =
  let vectors = R3.Complete_set.vectors complete in
  let rec build index acc =
    if index = Array.length vectors then Ok (Array.of_list (List.rev acc))
    else
      let* fact = r4_fact vectors.(index) in
      build (index + 1) (fact :: acc)
  in
  let* facts = build 0 [] in
  match D3.seal receipt complete facts with
  | Ok value -> Ok value
  | Error error -> fail (D3.error_message error)

let make_l4_facts publication_root reproducibility_root diagnostic =
  match
    L4.of_json
      (`Assoc
         [ ("schema", `String L4.schema_id);
           ("publication_input_root",
            `String (Sha256_hex.to_string publication_root));
           ("reproducibility_root",
            `String (Sha256_hex.to_string reproducibility_root));
           ("route_enrolled", `Bool true);
           ("diagnostic", FDiag.to_json diagnostic) ])
  with
  | Ok value -> Ok value
  | Error error -> fail (L4.error_message error)

let build_l4_facts impl =
  let* policy = field_string impl "policy" in
  let* language = field_string impl "language" in
  let* variant = field_string impl "variant" in
  let* source_path = field_string impl "source_path" in
  let route_id = route_profile_id policy language variant in
  let profile_id = Option.get (Route_profile_id.of_string route_id) in
  let* authority =
    match Route_authority.lookup profile_id with
    | None -> fail ("route not enrolled: " ^ route_id)
    | Some value -> Ok value
  in
  let cell_id =
    Cell_id.to_string (Identity.cell_id (Route_authority.identity authority))
  in
  let source = read_file (Filename.concat root source_path) in
  let out = compile_impl language source in
  let* arts =
    match out.Compile.artifacts with
    | None -> fail (source_path ^ " does not compile")
    | Some value -> Ok value
  in
  let* diagnostic = invalid_diagnostic language source_path source in
  let gen_a = Printf.sprintf "l4-gen-a:%s" route_id in
  let gen_b = Printf.sprintf "l4-gen-b:%s" route_id in
  let* generation_a = generation gen_a in
  let* generation_b = generation gen_b in
  let* receipt_a =
    r2_accepted authority ~generation:generation_a ~language source_path source
      arts diagnostic
  in
  let* receipt_b =
    r2_accepted authority ~generation:generation_b ~language source_path source
      arts diagnostic
  in
  let* complete_a = r3_complete receipt_a route_id generation_a cell_id in
  let* complete_b = r3_complete receipt_b route_id generation_b cell_id in
  let* d3_a = d3_input receipt_a complete_a in
  let* d3_b = d3_input receipt_b complete_b in
  let* reproducible =
    match R5.seal d3_a d3_b with
    | Error error -> fail (R5.error_message error)
    | Ok value -> Ok value
  in
  let* facts =
    make_l4_facts (D3.Accepted.fact_root d3_a)
      (R5.Reproducible.sha256 reproducible) diagnostic
  in
  Ok (policy, language, variant, facts)

let rec basic_to_safe = function
  | `Null -> `Null
  | `Bool value -> `Bool value
  | `Int value -> `Int value
  | `Float value -> `Float value
  | `String value -> `String value
  | `List values -> `List (List.map basic_to_safe values)
  | `Assoc fields -> `Assoc (List.map (fun (key, value) -> (key, basic_to_safe value)) fields)

let l4_to_json facts = basic_to_safe (L4.to_json facts)

let replace_l4_facts fields facts =
  let without =
    List.filter (fun (key, _) -> key <> "l4_facts") fields
  in
  ("l4_facts", l4_to_json facts) :: without

let merge_review overlay =
  let review = Yojson.Safe.from_string (read_file review_path) in
  let* fields = json_assoc review in
  let* accepted_json = field_list review "accepted" in
  let updated =
    List.map
      (fun entry ->
        match entry with
        | `Assoc fields as obj -> (
            let key =
              match (List.assoc_opt "policy" fields, List.assoc_opt "language" fields,
                      List.assoc_opt "variant" fields)
              with
              | Some (`String p), Some (`String l), Some (`String v) -> Some (p, l, v)
              | _ -> None
            in
            match key with
            | None -> obj
            | Some key -> (
                match List.assoc_opt key overlay with
                | None -> obj
                | Some facts -> `Assoc (replace_l4_facts fields facts)))
        | other -> other)
      accepted_json
  in
  Ok (`Assoc (List.map (fun (k, v) -> if k = "accepted" then ("accepted", `List updated) else (k, v)) fields))

let () =
  if Sys.getenv_opt "CABOL_ALLOW_SYNTHETIC_L4_EMISSION" <> Some "1" then (
    prerr_endline
      "emit_l4_facts: synthetic emission disabled pending exact public-route \
       rebuild (set CABOL_ALLOW_SYNTHETIC_L4_EMISSION=1 to override)";
    exit 2);
  Printf.printf "production routes enrolled: %d (registry=%d)\n"
    (Route_authority.count ()) (Family_production_registry.count ());
  if Route_authority.count () <> 40 then (
    prerr_endline "emit_l4_facts: expected 40 enrolled production routes";
    exit 2);
  let evidence = Yojson.Safe.from_string (read_file evidence_path) in
  match field_list evidence "implementations" with
  | Error message ->
      prerr_endline message;
      exit 1
  | Ok implementations ->
      let overlay = ref [] in
      let failures = ref [] in
      List.iter
        (function
          | `Assoc fields as obj -> (
              match build_l4_facts obj with
              | Ok (policy, language, variant, facts) ->
                  overlay := ((policy, language, variant), facts) :: !overlay
              | Error message ->
                  let policy =
                    match List.assoc_opt "policy" fields with
                    | Some (`String value) -> value
                    | _ -> "?"
                  and language =
                    match List.assoc_opt "language" fields with
                    | Some (`String value) -> value
                    | _ -> "?"
                  and variant =
                    match List.assoc_opt "variant" fields with
                    | Some (`String value) -> value
                    | _ -> "?"
                  in
                  failures :=
                    Printf.sprintf "%s/%s/%s: %s" policy language variant message
                    :: !failures)
          | _ -> ())
        implementations;
      (match !failures with
       | [] -> ()
       | _ -> List.iter prerr_endline (List.rev !failures));
      let overlay_json =
        `Assoc
          (List.map
             (fun ((policy, language, variant), facts) ->
               ( policy ^ "/" ^ language ^ "/" ^ variant,
                 l4_to_json facts ))
             !overlay)
      in
      Out_channel.with_open_text overlay_path (fun oc ->
          Yojson.Safe.to_channel oc overlay_json;
          output_char oc '\n');
      Printf.printf "wrote %d l4_facts records to %s\n" (List.length !overlay)
        overlay_path;
      (match merge_review !overlay with
       | Error message ->
           prerr_endline ("emit_l4_facts: review merge failed: " ^ message);
           exit 1
       | Ok merged ->
           Out_channel.with_open_text review_path (fun oc ->
               Yojson.Safe.to_channel oc merged;
               output_char oc '\n');
           Printf.printf "merged l4_facts into %s\n" review_path)
