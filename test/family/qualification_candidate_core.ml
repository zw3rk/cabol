(** Private export of actual accepted compiler facts. No acceptance ledger,
    compiler execution, evaluator execution, or public API is added here. *)
module E = Cabol_family_evidence
module R2 = E.Artifact_receipt_r2
module R3 = E.Retained_vector_r3
module R4 = E.Cost_serialization_r4
module Input = E.Publication_input_d3
module R5 = E.Reproducibility_r5
module D3 = Cabol_family_driver.Driver_d3
module Runner = L4_public_route_runner

exception Rejected of string

let require condition reason = if not condition then raise (Rejected reason)
let str x = `String x
let sha x = str (E.Sha256_hex.to_string x)
let option f = function None -> `Null | Some value -> f value

let rec canonical = function
  | `Assoc fields ->
      let fields = List.sort (fun (a, _) (b, _) -> String.compare a b) fields in
      let rec unique = function
        | (a, _) :: ((b, _) :: _ as rest) ->
            require (a <> b) ("duplicate JSON key: " ^ a); unique rest
        | _ -> ()
      in
      unique fields;
      `Assoc (List.map (fun (key, value) -> key, canonical value) fields)
  | `List values -> `List (List.map canonical values)
  | (`Null | `Bool _ | `Int _ | `String _) as value -> value
  | _ -> raise (Rejected "noncanonical JSON value")

let encode json = Yojson.Safe.to_string (canonical json) ^ "\n"

type t = {
  row : Yojson.Safe.t;
  provenance : Yojson.Safe.t;
  payloads : (string * bytes) list;
}

let row value = value.row
let provenance value = value.provenance
let payloads value = List.map (fun (name, bytes) -> name, Bytes.copy bytes) value.payloads

let file_descriptor name bytes =
  `Assoc ["file", str name; "bytes", `Int (Bytes.length bytes);
          "sha256", str (Cabol_common.Sha256.hex_bytes bytes)]

let tool tool =
  `Assoc ["name", str (R4.Tool.name tool |> R3.Tool_name.to_string);
          "version", option (fun x -> str (R3.Tool_version.to_string x)) (R4.Tool.version tool);
          "state", str (match R4.Tool.state tool with
            | R4.Available -> "available" | R4.Unsupported -> "unsupported"
            | R4.Tool_unavailable -> "unavailable")]

let capture ~census ~route ~reproducible ~publication_a ~publication_b =
  try
    require (List.exists (( = ) route) (Runner.routes census))
      "route/source metadata differs from validated census";
    let first = R5.Reproducible.first reproducible
    and second = R5.Reproducible.second reproducible in
    let profile = Runner.Route.route_profile_id route in
    let profile_id = match E.Route_profile_id.of_string profile with
      | Some value -> value | None -> raise (Rejected "invalid route profile") in
    let registry = match E.Route_authority.lookup profile_id with
      | Some value -> value | None -> raise (Rejected "route not enrolled") in
    let identity = E.Route_authority.identity registry in
    let expected_profile = E.Family_production_registry.route_profile_id
        ~language_id:(Runner.Route.language_id route)
        ~cell_id:(String.lowercase_ascii (Runner.Route.policy route))
        ~variant:(Runner.Route.variant route) in
    require (profile = expected_profile) "manifest route/profile mismatch";
    require (E.Operation.to_string (E.Identity.operation identity) = "compile")
      "route is not a compile operation";
    let source = Runner.Route.compile_source route in
    let source_bytes = Runner.Source.bytes source in
    require (Cabol_common.Sha256.hex_bytes source_bytes = Runner.Source.sha256 source)
      "manifest source hash mismatch";
    let prefix = String.concat "-" [Runner.Route.policy route;
        Runner.Route.language route; Runner.Route.variant route] in
    let files = ref [] in
    let add name bytes =
      let name = prefix ^ "-" ^ name in
      require (Filename.basename name = name && name <> "." && name <> "..")
        "invalid retained payload name";
      require (not (List.mem_assoc name !files)) "duplicate retained payload";
      files := (name, Bytes.copy bytes) :: !files;
      file_descriptor name bytes
    in
    let publication input publication =
      match D3.validate_against ~evidence:input
          ~directory:(D3.Publication.directory publication) with
      | Error error -> raise (Rejected ("publication validation: " ^ D3.error_code error))
      | Ok validated ->
          require (Bytes.equal (D3.Publication.receipt_bytes validated)
                     (D3.Publication.receipt_bytes publication))
            "publication handle/receipt mismatch";
          `Assoc ["directory", str (D3.Publication.directory publication);
                  "receipt_sha256", sha (D3.Publication.receipt_sha256 validated);
                  "content_sha256", sha (D3.Publication.content_sha256 validated);
                  "validation", str "validated-against-pair-member";
                  "durability", str (match D3.Publication.durability publication with
                    | D3.Durable -> "durable"
                    | D3.Parent_sync_uncertain -> "parent-sync-uncertain")]
    in
    let generation label input publication_handle =
      let receipt = Input.Accepted.artifact_receipt input in
      require (E.Identity.equal identity
                 (R2.Accepted.authority receipt |> E.Route_authority.identity))
        "accepted receipt/route identity mismatch";
      require (Bytes.equal source_bytes (R2.Accepted.source receipt |> R2.File_fact.bytes))
        "accepted source/manifest bytes mismatch";
      let publication_provenance = publication input publication_handle in
      let file role fact =
        `Assoc ["logical_path", str (R2.File_fact.path fact);
                "payload", add (label ^ "-" ^ role) (R2.File_fact.bytes fact)]
      in
      let serialization vector_id role value =
        `Assoc ["state", str (match R4.Serialization.state value with
                  | R4.Observed -> "observed"
                  | R4.Serialization_unavailable -> "unavailable");
                "bytes", option (fun bytes ->
                    add (label ^ "-" ^ vector_id ^ "-" ^ role) bytes)
                    (R4.Serialization.bytes value);
                "length", option (fun n -> `Int n) (R4.Serialization.length value);
                "sha256", option sha (R4.Serialization.sha256 value);
                "reason", option (fun x -> str (R4.Reason.to_string x)) (R4.Serialization.reason value);
                "tool", tool (R4.Serialization.tool value)]
      in
      let vector fact =
        let value = R4.Accepted.vector fact in
        let id = R3.Vector.id value |> R3.Vector_id.to_string in
        let cost = R4.Accepted.cost fact in
        let actual = match R3.Vector.actual value with
          | R3.Actual_accept -> true | R3.Actual_reject -> false
          | _ -> raise (Rejected "nonterminal retained outcome") in
        `Assoc ["id", str id; "actual", `Bool actual;
                "expected", str (match R3.Vector.expected value with
                  | R3.Accept -> "accept" | R3.Reject -> "reject");
                "input", add (label ^ "-" ^ id ^ "-input.json")
                    (R3.Vector.input value |> R3.Exact_bytes.bytes);
                "context", add (label ^ "-" ^ id ^ "-context")
                    (R3.Vector.context value |> R3.Exact_bytes.bytes);
                "vector_sha256", sha (R3.Vector.sha256 value);
                "tool", `Assoc ["name", str (R3.Vector.tool value |> R3.Tool.name |> R3.Tool_name.to_string);
                    "version", option (fun x -> str (R3.Tool_version.to_string x))
                        (R3.Vector.tool value |> R3.Tool.version)];
                "r4_sha256", sha (R4.Accepted.sha256 fact);
                "cost", `Assoc [
                    "state", str (match R4.Cost.state cost with
                      | R4.Measured -> "measured" | R4.Uncosted -> "uncosted"
                      | R4.Cost_unavailable -> "unavailable");
                    "cpu", option (fun x -> str (R4.Natural.to_string x)) (R4.Cost.cpu cost);
                    "memory", option (fun x -> str (R4.Natural.to_string x)) (R4.Cost.memory cost);
                    "ledger_era", option (fun x -> str (R4.Ledger_era.to_string x)) (R4.Cost.ledger_era cost);
                    "cost_model_sha256", option sha (R4.Cost.cost_model_sha256 cost);
                    "reason", option (fun x -> str (R4.Reason.to_string x)) (R4.Cost.reason cost);
                    "tool", tool (R4.Cost.tool cost)];
                "raw_flat", serialization id "raw-flat" (R4.Accepted.raw_flat fact);
                "validated_flat", serialization id "validated-flat" (R4.Accepted.validated_flat fact);
                "double_cbor", serialization id "double-cbor" (R4.Accepted.double_cbor fact)]
      in
      let facts = Input.Accepted.r4_facts input |> Array.to_list
        |> List.sort (fun a b -> String.compare
            (R4.Accepted.vector a |> R3.Vector.id |> R3.Vector_id.to_string)
            (R4.Accepted.vector b |> R3.Vector.id |> R3.Vector_id.to_string)) in
      let invalid = R2.Accepted.invalid_source receipt in
      let diagnostic = E.Family_diagnostic_v1.make
          ~code:(R2.Invalid_source.diagnostic_code invalid)
          ~span:(R2.Invalid_source.diagnostic_span invalid)
        |> E.Family_diagnostic_v1.to_json |> Yojson.Basic.to_string
        |> Yojson.Safe.from_string in
      (`Assoc ["label", str label;
               "generation_sha256", sha (R2.Accepted.generation receipt |> R2.Generation.sha256);
               "artifact_group_sha256", sha (R2.Accepted.group_sha256 receipt);
               "publication_input_root", sha (Input.Accepted.fact_root input);
               "source", file "source" (R2.Accepted.source receipt);
               "invalid_source", file "invalid-source" (R2.Invalid_source.file invalid);
               "diagnostic", diagnostic;
               "pretty", file "pretty.uplc" (R2.Accepted.pretty_uplc receipt);
               "compact", file "compact.uplc" (R2.Accepted.compact_uplc receipt);
               "map", file "uplc.map" (R2.Accepted.source_map receipt);
               "fingerprint", file "fingerprint" (R2.Accepted.fingerprint receipt);
               "blueprint", option (file "blueprint.json")
                   (R2.Accepted.blueprint receipt |> R2.Optional_file.file);
               "publication_receipt", add (label ^ "-publication-receipt.json")
                   (D3.Publication.receipt_bytes publication_handle);
               "retained_vectors", `List (List.map vector facts)],
       publication_provenance, diagnostic)
    in
    let a, provenance_a, diagnostic = generation "A" first publication_a
    and b, provenance_b, _ = generation "B" second publication_b in
    let core_json = `Assoc ["schema", str E.L4_facts_v1.schema_id;
        "publication_input_root", sha (Input.Accepted.fact_root first);
        "reproducibility_root", sha (R5.Reproducible.sha256 reproducible);
        "diagnostic", diagnostic; "route_enrolled", `Bool true] in
    let core = match core_json |> Yojson.Safe.to_string |> Yojson.Basic.from_string
        |> E.L4_facts_v1.of_json with
      | Ok value -> value | Error _ -> raise (Rejected "public L4 core schema") in
    require (E.L4_facts_v1.accepts_publication core first reproducible)
      "public L4 core root binding";
    let binding source = `Assoc ["id", str (Runner.Source.id source);
        "path", str (Runner.Source.path source); "role", str (Runner.Source.role source);
        "sha256", str (Runner.Source.sha256 source)] in
    let row = canonical (`Assoc [
        "route", `List (List.map str [Runner.Route.policy route; Runner.Route.language route; Runner.Route.variant route]);
        "source", binding source;
        "support_sources", `List (List.map binding (Runner.Route.support_sources route));
        "review_key", `List (List.map str [Runner.Route.policy route; Runner.Route.language route;
          Filename.remove_extension (Filename.basename (Runner.Source.path source))]);
        "profile", `Assoc ["id", str profile;
          "sha256", sha (E.Identity.route_profile_sha256 identity);
          "purpose", str (E.Purpose.to_string (E.Identity.purpose identity));
          "operation", str (E.Operation.to_string (E.Identity.operation identity));
          "payload", add "profile.json" (E.Route_authority.profile_payload registry)];
        "l4_core", core_json; "generations", `List [a; b]]) in
    let provenance = canonical (`Assoc ["route_profile_id", str profile;
        "publication_provenance", str "exact_public_route_v1";
        "generation_a", provenance_a; "generation_b", provenance_b]) in
    Ok { row; provenance;
         payloads = List.sort (fun (a, _) (b, _) -> String.compare a b) !files }
  with Rejected reason -> Error reason
