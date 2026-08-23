module F = Cabol_family_evidence
module R2 = F.Artifact_receipt_r2
module R3 = F.Retained_vector_r3
module R4 = F.Cost_serialization_r4
module D3 = F.Publication_input_d3

let sha value = F.Sha256_hex.to_string value

let evidence_file file =
  Driver_d3_core.
    { evidence_path=R2.File_fact.path file;
      evidence_bytes=R2.File_fact.bytes file;
      evidence_length=R2.File_fact.length file;
      evidence_sha256=sha (R2.File_fact.sha256 file) }

let tool_fact tool =
  let state = match R4.Tool.state tool with
    | R4.Available -> "available"
    | R4.Unsupported -> "unsupported"
    | R4.Tool_unavailable -> "tool-unavailable"
  in
  Driver_d3_core.
    { tool_name=R3.Tool_name.to_string (R4.Tool.name tool);
      tool_version=Option.map R3.Tool_version.to_string (R4.Tool.version tool);
      tool_state=state }

let serialization_fact value =
  let role = match R4.Serialization.role value with
    | R4.Raw_flat -> "raw-flat"
    | R4.Validated_flat -> "validated-flat"
    | R4.Double_cbor -> "double-cbor"
  and state = match R4.Serialization.state value with
    | R4.Observed -> "observed"
    | R4.Serialization_unavailable -> "unavailable"
  in
  Driver_d3_core.
    { serialization_role=role;
      serialization_state=state;
      serialization_bytes=R4.Serialization.bytes value;
      serialization_length=R4.Serialization.length value;
      serialization_sha256=Option.map sha (R4.Serialization.sha256 value);
      serialization_reason=
        Option.map R4.Reason.to_string (R4.Serialization.reason value);
      serialization_tool=tool_fact (R4.Serialization.tool value) }

let vector_fact accepted =
  let vector = R4.Accepted.vector accepted in
  let exact value =
    Driver_d3_core.
      { payload_bytes=R3.Exact_bytes.bytes value;
        payload_length=R3.Exact_bytes.length value;
        payload_sha256=sha (R3.Exact_bytes.sha256 value) }
  in
  let vector_tool = R3.Vector.tool vector in
  let support = match R3.Tool.support vector_tool with
    | R3.Supported -> "supported"
    | R3.Unsupported -> "unsupported"
    | R3.Unavailable -> "unavailable"
  in
  let cost = R4.Accepted.cost accepted in
  let cost_state = match R4.Cost.state cost with
    | R4.Measured -> "measured"
    | R4.Uncosted -> "uncosted"
    | R4.Cost_unavailable -> "unavailable"
  in
  let expected = match R3.Vector.expected vector with
    | R3.Accept -> "accept" | R3.Reject -> "reject"
  and actual = match R3.Vector.actual vector with
    | R3.Actual_accept -> "accept"
    | R3.Actual_reject -> "reject"
    | R3.Actual_unsupported -> "unsupported"
    | R3.Actual_tool_unavailable -> "tool-unavailable"
    | R3.Actual_execution_error -> "execution-error"
    | R3.Actual_infrastructure_error -> "infrastructure-error"
  in
  Driver_d3_core.
    { vector_id=R3.Vector_id.to_string (R3.Vector.id vector);
      vector_purpose=F.Purpose.to_string (R3.Vector.purpose vector);
      vector_route_profile_id=
        F.Route_profile_id.to_string (R3.Vector.route_profile_id vector);
      vector_input=exact (R3.Vector.input vector);
      vector_context=exact (R3.Vector.context vector);
      vector_expected=expected;
      vector_actual=actual;
      vector_tool=
        { tool_name=R3.Tool_name.to_string (R3.Tool.name vector_tool);
          tool_version=
            Option.map R3.Tool_version.to_string (R3.Tool.version vector_tool);
          tool_state=support };
      vector_sha256=sha (R3.Vector.sha256 vector);
      r4_sha256=sha (R4.Accepted.sha256 accepted);
      vector_cost=
        { cost_state;
          cpu=Option.map R4.Natural.to_string (R4.Cost.cpu cost);
          memory=Option.map R4.Natural.to_string (R4.Cost.memory cost);
          ledger_era=Option.map R4.Ledger_era.to_string (R4.Cost.ledger_era cost);
          cost_model_sha256=Option.map sha (R4.Cost.cost_model_sha256 cost);
          cost_reason=Option.map R4.Reason.to_string (R4.Cost.reason cost);
          cost_tool=tool_fact (R4.Cost.tool cost) };
      vector_serializations=
        [| serialization_fact (R4.Accepted.raw_flat accepted);
           serialization_fact (R4.Accepted.validated_flat accepted);
           serialization_fact (R4.Accepted.double_cbor accepted) |] }

module Production_evidence = struct
  type t = D3.Accepted.t

  let model accepted =
    let receipt = D3.Accepted.artifact_receipt accepted in
    let authority = R2.Accepted.authority receipt in
    let identity = F.Route_authority.identity authority in
    let invalid = R2.Accepted.invalid_source receipt in
    let invalid_file = R2.Invalid_source.file invalid in
    let span = R2.Invalid_source.diagnostic_span invalid in
    let artifacts =
      [ R2.Accepted.pretty_uplc receipt, "uplc";
        R2.Accepted.compact_uplc receipt, "compact-uplc";
        R2.Accepted.source_map receipt, "source-map";
        R2.Accepted.fingerprint receipt, "fingerprint" ]
      |> List.map (fun (file, artifact_kind) ->
          Driver_d3_core.{ artifact_kind; artifact_file=evidence_file file })
    in
    let artifacts = match R2.Optional_file.file (R2.Accepted.blueprint receipt) with
      | None -> artifacts
      | Some file ->
          artifacts @
          [ Driver_d3_core.
              { artifact_kind="blueprint"; artifact_file=evidence_file file } ]
    in
    Driver_d3_core.
      { language_id=F.Language_id.to_string (F.Identity.language_id identity);
        language_version=
          F.Language_version.to_string (F.Identity.language_version identity);
        route_profile_id=
          F.Route_profile_id.to_string (F.Identity.route_profile_id identity);
        cell_id=F.Cell_id.to_string (F.Identity.cell_id identity);
        purpose=F.Purpose.to_string (F.Identity.purpose identity);
        operation=F.Operation.to_string (F.Identity.operation identity);
        specialization_id=
          Option.map F.Specialization_id.to_string
            (F.Identity.specialization_id identity);
        route_profile_sha256=sha (F.Identity.route_profile_sha256 identity);
        generation_sha256=sha (R2.Generation.sha256 (R2.Accepted.generation receipt));
        artifact_group_sha256=sha (R2.Accepted.group_sha256 receipt);
        source=evidence_file (R2.Accepted.source receipt);
        invalid_source=
          { invalid_file=evidence_file invalid_file;
            diagnostic_code=
              R2.Diagnostic_code.to_string
                (R2.Invalid_source.diagnostic_code invalid);
            diagnostic_span=
              (R2.Span.line_start span, R2.Span.column_start span,
               R2.Span.line_end span, R2.Span.column_end span) };
        artifacts=Array.of_list artifacts;
        retained_set_sha256=
          sha (R3.Complete_set.sha256 (D3.Accepted.retained_vectors accepted));
        fact_root=sha (D3.Accepted.fact_root accepted);
        vectors=Array.map vector_fact (D3.Accepted.r4_facts accepted) }
end

module Production_driver = struct
  type run = Driver_d2.Run.t
  type error = Driver_d2.error
  type snapshot = Driver_d2.Snapshot.t
  type observation = Driver_d2.Snapshot.Observation.t
  type output = Driver_d2.Snapshot.Output.t
  type entry = Driver_d1.Entry.t

  let consume = Driver_d2.Run.consume
  let error_code = Driver_d2.error_code
  let error_message = Driver_d2.error_message
  let observations = Driver_d2.Snapshot.observations
  let entry = Driver_d2.Snapshot.Observation.entry
  let status value = match Driver_d2.Snapshot.Observation.status value with
    | Driver_d2.Exited code -> `Exited code
    | Driver_d2.Signaled signal -> `Signaled signal
  let disposition value = match Driver_d2.Snapshot.Observation.disposition value with
    | Driver_d2.Success -> "success"
    | Driver_d2.Controlled_reject -> "controlled-reject"
    | Driver_d2.Evidence_error -> "evidence-error"
  let stdout = Driver_d2.Snapshot.Observation.stdout
  let stderr = Driver_d2.Snapshot.Observation.stderr
  let outputs = Driver_d2.Snapshot.Observation.outputs
  let output_kind value = match Driver_d2.Snapshot.Output.kind value with
    | Driver_d1.Uplc -> "uplc"
    | Driver_d1.Compact_uplc -> "compact-uplc"
    | Driver_d1.Source_map -> "source-map"
    | Driver_d1.Fingerprint -> "fingerprint"
    | Driver_d1.Blueprint -> "blueprint"
    | Driver_d1.Flat -> "flat"
    | Driver_d1.Double_cbor -> "double-cbor"
  let output_path = Driver_d2.Snapshot.Output.path
  let output_presence value = match Driver_d2.Snapshot.Output.presence value with
    | Driver_d2.Snapshot.Missing -> `Missing
    | Driver_d2.Snapshot.Present -> `Present
  let output_bytes = Driver_d2.Snapshot.Output.bytes
  let output_length = Driver_d2.Snapshot.Output.length
  let output_sha256 value =
    Option.map sha (Driver_d2.Snapshot.Output.sha256 value)
  let route_id = Driver_d1.Entry.route_id
  let case_id = Driver_d1.Entry.case_id
  let case_class = Driver_d1.Entry.case_class
  let route_profile_id value =
    F.Route_profile_id.to_string (Driver_d1.Entry.route_profile_id value)
  let route_profile_sha256 value =
    sha (Driver_d1.Entry.route_profile_sha256 value)
  let logical_source = Driver_d1.Entry.logical_source
  let source_path = Driver_d1.Entry.source_path
end

module Core = Driver_d3_core.Make (Production_evidence) (Production_driver)
include Core
