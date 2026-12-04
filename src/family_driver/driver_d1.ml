module Evidence = Cabol_family_evidence
module R1 = Evidence.Route_profile_d1

module Production_authority = struct
  type profile_id = Evidence.Route_profile_id.t
  type authority = Evidence.Route_authority.t
  type slot = R1.Slot.t
  type binding = R1.Binding.t
  type invocation = R1.Invocation.t

  let profile_id_of_string = Evidence.Route_profile_id.of_string
  let profile_id_to_string = Evidence.Route_profile_id.to_string
  let lookup = Evidence.Route_authority.lookup
  let source_suffix authority = R1.Source_suffix.to_string (R1.source_suffix authority)
  let profile_digest authority =
    Evidence.Sha256_hex.to_string (R1.profile_sha256 authority)

  let accepts_case_class authority value =
    let value = match value with
      | `Positive -> R1.Positive | `Negative -> R1.Negative | `Invalid -> R1.Invalid in
    Array.exists (( = ) value) (R1.case_classes authority)

  let slots authority = R1.Template.slots (R1.template authority)
  let slot_id slot =
    R1.Slot.id slot |> R1.Slot_id.to_string
    |> Driver_d1_core.require_slot_id "invalid-profile-slot-id" "profile.slot"
    |> Result.to_option

  let slot_kind slot =
    match R1.Slot.direction slot, R1.Slot.path_policy slot with
    | R1.Input R1.Case_source, R1.Case_source_path -> Some Driver_d1_core.Case_source
    | R1.Input (R1.File_input _), R1.Root_relative_input ->
        Some Driver_d1_core.Root_relative_file
    | R1.Input (R1.Runtime_fixture | R1.Runtime_arguments), R1.Whole_token ->
        Some Driver_d1_core.Whole_tokens
    | R1.Output (R1.Artifact_output _), R1.Private_route_output ->
        Some Driver_d1_core.Private_output
    | _ -> None

  let artifact_kind = function
    | R1.Uplc -> Driver_d1_core.Uplc
    | R1.Compact_uplc -> Driver_d1_core.Compact_uplc
    | R1.Source_map -> Driver_d1_core.Source_map
    | R1.Fingerprint -> Driver_d1_core.Fingerprint
    | R1.Blueprint -> Driver_d1_core.Blueprint
    | R1.Flat -> Driver_d1_core.Flat
    | R1.Double_cbor -> Driver_d1_core.Double_cbor

  let slot_output_kind slot =
    match R1.Slot.direction slot with
    | R1.Output (R1.Artifact_output kind) -> Some (artifact_kind kind)
    | R1.Input _ -> None

  let slot_cardinality = R1.Slot.exact_cardinality
  let output_leaf = R1.Slot.output_leaf
  let classify_exit authority status =
    match R1.Exit_policy.classify (R1.exit_policy authority) status with
    | R1.Success -> Driver_d1_core.Success
    | R1.Controlled_reject -> Driver_d1_core.Controlled_reject
    | R1.Evidence_error -> Driver_d1_core.Evidence_error
  let executable_token authority = R1.Template.executable_token (R1.template authority)
  let option_of_result = function Ok value -> Some value | Error _ -> None
  let case_source_binding slot path = option_of_result (R1.Binding.case_source slot ~absolute_path:path)
  let root_file_binding slot path = option_of_result (R1.Binding.root_relative_file slot ~absolute_path:path)
  let whole_tokens_binding slot tokens = option_of_result (R1.Binding.whole_tokens slot tokens)
  let private_output_binding slot ~route_cwd ~argv_token ~absolute_path =
    option_of_result (R1.Binding.private_output slot ~route_cwd ~argv_token ~absolute_path)

  let instantiate authority case_class bindings =
    let case_class = match case_class with
      | `Positive -> R1.Positive | `Negative -> R1.Negative | `Invalid -> R1.Invalid in
    option_of_result (R1.instantiate authority ~case_class bindings)

  let invocation_argv = R1.Invocation.argv
  let invocation_cwd = R1.Invocation.cwd
end

module Core = Driver_d1_core.Make (Production_authority)

type error = Core.error

type artifact_kind = R1.artifact_kind =
  | Uplc
  | Compact_uplc
  | Source_map
  | Fingerprint
  | Blueprint
  | Flat
  | Double_cbor

type exit_disposition = R1.exit_disposition =
  | Success
  | Controlled_reject
  | Evidence_error

let public_artifact_kind = function
  | Driver_d1_core.Uplc -> Uplc
  | Driver_d1_core.Compact_uplc -> Compact_uplc
  | Driver_d1_core.Source_map -> Source_map
  | Driver_d1_core.Fingerprint -> Fingerprint
  | Driver_d1_core.Blueprint -> Blueprint
  | Driver_d1_core.Flat -> Flat
  | Driver_d1_core.Double_cbor -> Double_cbor

let public_disposition = function
  | Driver_d1_core.Success -> Success
  | Driver_d1_core.Controlled_reject -> Controlled_reject
  | Driver_d1_core.Evidence_error -> Evidence_error

module Entry = struct
  type t = Core.entry
  let route_id = Core.entry_route_id
  let case_id = Core.entry_case_id
  let case_class = Core.entry_case_class
  let route_profile_id = Core.entry_profile_id
  let route_profile_sha256 entry =
    match
      Cabol_family_evidence.Sha256_hex.of_string (Core.entry_profile_digest entry)
    with
    | Some hex -> hex
    | None ->
        raise
          (Driver_d1_core.Driver_internal_error
             "entry profile digest is not hex")
  let argv = Core.entry_argv
  let cwd = Core.entry_cwd
  let logical_source = Core.entry_logical_source
  let source_path = Core.entry_source_path
  let artifact_directory = Core.entry_artifact_directory
  let outputs entry =
    Core.entry_outputs entry
    |> Array.map (fun (kind, path) -> (public_artifact_kind kind, path))
  let classify_exit entry status =
    Core.entry_classify_exit entry status |> public_disposition
end

module Plan = struct
  type t = Core.plan
  let entries = Core.entries
  let artifact_root = Core.artifact_root
  let invocation_directory = Core.invocation_directory
  let revalidate = Core.revalidate
  let release_unstarted = Core.release_unstarted
end

let prepare = Core.prepare
let error_code = Core.error_code
let error_message value =
  let _stable_location = Core.error_location value in
  Core.error_message value
