module type NOMINAL = sig
  type t
  val of_string : string -> t option
  val to_string : t -> string
  val equal : t -> t -> bool
end

let bounded_ascii predicate maximum value =
  let length = String.length value in
  length > 0 && length <= maximum
  && String.for_all (fun character -> Char.code character < 128 && predicate character) value

let version_character character =
  (character >= 'a' && character <= 'z')
  || (character >= 'A' && character <= 'Z')
  || (character >= '0' && character <= '9')
  || character = '.' || character = '-'

let id_character character =
  (character >= 'a' && character <= 'z')
  || (character >= '0' && character <= '9')
  || character = '.' || character = '-'

let bounded_version value =
  bounded_ascii version_character 64 value
  && value <> "." && value <> ".."
  && value.[0] <> '.' && value.[String.length value - 1] <> '.'
  && value.[0] <> '-' && value.[String.length value - 1] <> '-'

let bounded_id value =
  bounded_ascii id_character 96 value
  && value <> "." && value <> ".."
  && value.[0] <> '.' && value.[String.length value - 1] <> '.'
  && value.[0] <> '-' && value.[String.length value - 1] <> '-'
  && not (String.contains value '/')
  && not (String.contains value '\\')

module Language_id = struct
  type t = string
  let of_string = function
    | ("pascard" | "adabasic" | "cardalog" | "karda") as value -> Some value
    | _ -> None
  let to_string value = value
  let equal = String.equal
end

module Language_version = struct
  type t = string
  let of_string value = if bounded_version value then Some value else None
  let to_string value = value
  let equal = String.equal
end

module Route_profile_id = struct
  type t = string
  let of_string value = if bounded_id value then Some value else None
  let to_string value = value
  let equal = String.equal
end

module Cell_id = struct
  type t = string
  let of_string = function
    | ("fc00" | "fc01" | "fc02" | "fc03" | "fc04" | "fc05" | "fc06" | "fc07"
      | "native-showcase") as value -> Some value
    | _ -> None
  let to_string value = value
  let equal = String.equal
end

module Purpose = struct
  type t = string
  let of_string = function
    | ("spending" | "minting" | "certifying" | "rewarding" | "voting" | "proposing") as value -> Some value
    | _ -> None
  let to_string value = value
  let equal = String.equal
end

module Operation = struct
  type t = string
  let of_string = function
    | ("compile" | "check" | "eval" | "cost" | "version") as value -> Some value
    | _ -> None
  let to_string value = value
  let equal = String.equal
end

module Specialization_id = struct
  type t = string
  let of_string value = if bounded_id value then Some value else None
  let to_string value = value
  let equal = String.equal
end

module Sha256_hex = struct
  type t = string
  let of_string value =
    if String.length value = 64
       && String.for_all
            (fun character ->
              (character >= '0' && character <= '9')
              || (character >= 'a' && character <= 'f')) value
    then Some value
    else None
  let to_string value = value
  let equal = String.equal
end

type identity = {
  language_id : Language_id.t;
  language_version : Language_version.t;
  route_profile_id : Route_profile_id.t;
  cell_id : Cell_id.t;
  purpose : Purpose.t;
  operation : Operation.t;
  specialization_id : Specialization_id.t option;
  route_profile_sha256 : Sha256_hex.t;
}

module Identity = struct
  type t = identity
  let equal left right =
    Language_id.equal left.language_id right.language_id
    && Language_version.equal left.language_version right.language_version
    && Route_profile_id.equal left.route_profile_id right.route_profile_id
    && Cell_id.equal left.cell_id right.cell_id
    && Purpose.equal left.purpose right.purpose
    && Operation.equal left.operation right.operation
    && (match left.specialization_id, right.specialization_id with
        | None, None -> true
        | Some left, Some right -> Specialization_id.equal left right
        | _ -> false)
    && Sha256_hex.equal left.route_profile_sha256 right.route_profile_sha256
  let language_id value = value.language_id
  let language_version value = value.language_version
  let route_profile_id value = value.route_profile_id
  let cell_id value = value.cell_id
  let purpose value = value.purpose
  let operation value = value.operation
  let specialization_id value = value.specialization_id
  let route_profile_sha256 value = value.route_profile_sha256
end

module Route_profile_d1_internal = struct
  type case_class = Positive | Negative | Invalid

  type artifact_kind =
    | Uplc
    | Compact_uplc
    | Source_map
    | Fingerprint
    | Blueprint
    | Flat
    | Double_cbor

  type input_role =
    | Case_source
    | File_input of artifact_kind
    | Runtime_fixture
    | Runtime_arguments

  type output_role = Artifact_output of artifact_kind

  type direction = Input of input_role | Output of output_role

  type path_policy =
    | Case_source_path
    | Root_relative_input
    | Whole_token
    | Private_route_output

  type capability =
    | Compile
    | Check
    | Eval
    | Cost
    | Version
    | Invalid_case
    | File_input_capability of artifact_kind
    | Runtime_fixture_capability
    | Runtime_arguments_capability
    | Artifact_output_capability of artifact_kind

  type publication = No_publication | Atomic_outputs

  type exit_disposition = Success | Controlled_reject | Evidence_error

  module Slot_id = struct
    type t = string
    let of_string value = if bounded_id value then Some value else None
    let to_string value = value
    let equal = String.equal
  end

  module Source_suffix = struct
    type t = string
    let to_string value = value
    let equal = String.equal
  end

  type slot = {
    slot_id : Slot_id.t;
    slot_direction : direction;
    slot_path_policy : path_policy;
    slot_cardinality : int;
    slot_output_leaf : string option;
    slot_profile_digest : Sha256_hex.t;
  }

  type token = Fixed of string | Slot of slot

  type template = {
    template_tokens : token array;
    template_slots : slot array;
    template_executable : string;
  }

  type exit_policy = { exit_entries : (int * exit_disposition) array }

  type route_profile = {
    profile_source_suffix : Source_suffix.t;
    profile_cases : case_class array;
    profile_template : template;
    profile_publication : publication;
    profile_exit_policy : exit_policy;
    profile_capabilities : capability array;
    profile_payload : bytes;
    profile_digest : Sha256_hex.t;
  }

  type binding_kind =
    | Case_source_binding
    | Root_relative_file_binding
    | Whole_tokens_binding
    | Private_output_binding

  type private_output = {
    absolute_path : string;
    route_cwd : string;
    argv_token : string;
  }

  type binding_payload =
    | Input_values of string array
    | Private_output_value of private_output

  type binding = {
    binding_profile_digest : Sha256_hex.t;
    binding_slot : slot;
    binding_kind : binding_kind;
    binding_payload : binding_payload;
  }

  type invocation = { invocation_argv : string array; invocation_cwd : string option;
                      invocation_digest : Sha256_hex.t }

  type binding_error =
    | Binding_role_mismatch
    | Binding_cardinality_mismatch
    | Binding_value_invalid
    | Binding_output_leaf_mismatch

  type instantiate_error =
    | Unsupported_case_class
    | Missing_binding
    | Extra_binding
    | Cross_profile_binding
    | Expanded_argv_too_large

  module Exit_policy = struct
    type t = exit_policy
    let entries value = Array.copy value.exit_entries
    let classify value status =
      match Array.find_opt (fun (candidate, _) -> candidate = status) value.exit_entries with
      | Some (_, disposition) -> disposition
      | None -> Evidence_error
  end

  module Slot = struct
    type t = slot
    let id value = value.slot_id
    let direction value = value.slot_direction
    let path_policy value = value.slot_path_policy
    let exact_cardinality value = value.slot_cardinality
    let output_leaf value = value.slot_output_leaf
  end

  module Template = struct
    type t = template
    let tokens value =
      Array.map
        (function
          | Fixed token -> Fixed token
          | Slot slot -> Slot slot)
        value.template_tokens
    let slots value = Array.copy value.template_slots
    let find_slot value slot_id =
      Array.find_opt (fun slot -> Slot_id.equal slot.slot_id slot_id) value.template_slots
    let executable_token value = value.template_executable
  end

  module Binding = struct
    type t = binding
    type error = binding_error

    let copy_values values = Array.map (fun value -> value) values

    let checked_path value =
      let length = String.length value in
      let components =
        match String.split_on_char '/' value with
        | "" :: rest -> rest
        | values -> values
      in
      length > 0 && length <= 4096 && value.[0] = '/'
      && value.[length - 1] <> '/'
      && not (String.contains value '\000')
      && String.for_all (fun character -> Char.code character >= 0x20 && character <> '\x7f') value
      && not (List.exists (fun component -> component = "" || component = "." || component = "..") components)

    let checked_token value =
      let length = String.length value in
      length > 0 && length <= 4096
      && not (String.contains value '\000')
      && String.for_all (fun character -> Char.code character >= 0x20 && Char.code character <> 0x7f) value

    let make slot kind values =
      { binding_profile_digest = slot.slot_profile_digest; binding_slot = slot;
        binding_kind = kind; binding_payload = Input_values (copy_values values) }

    let case_source slot ~absolute_path =
      match slot.slot_direction, slot.slot_path_policy, slot.slot_cardinality with
      | Input Case_source, Case_source_path, 1 when checked_path absolute_path ->
          Ok (make slot Case_source_binding [| absolute_path |])
      | Input Case_source, Case_source_path, 1 -> Error Binding_value_invalid
      | _ -> Error Binding_role_mismatch

    let root_relative_file slot ~absolute_path =
      match slot.slot_direction, slot.slot_path_policy, slot.slot_cardinality with
      | Input (File_input _), Root_relative_input, 1 when checked_path absolute_path ->
          Ok (make slot Root_relative_file_binding [| absolute_path |])
      | Input (File_input _), Root_relative_input, 1 -> Error Binding_value_invalid
      | _ -> Error Binding_role_mismatch

    let whole_tokens slot values =
      let correct_role =
        match slot.slot_direction, slot.slot_path_policy with
        | Input (Runtime_fixture | Runtime_arguments), Whole_token -> true
        | _ -> false
      in
      if not correct_role then Error Binding_role_mismatch
      else if Array.length values <> slot.slot_cardinality then Error Binding_cardinality_mismatch
      else if not (Array.for_all checked_token values) then Error Binding_value_invalid
      else Ok (make slot Whole_tokens_binding values)

    let checked_output slot output =
      checked_path output.route_cwd && checked_path output.absolute_path
      && checked_token output.argv_token
      && output.argv_token <> "." && output.argv_token <> ".."
      && not (String.contains output.argv_token '/')
      && not (String.contains output.argv_token '\\')
      && slot.slot_output_leaf = Some output.argv_token
      && String.equal output.absolute_path
           (Filename.concat output.route_cwd output.argv_token)

    let private_output slot ~absolute_path ~route_cwd ~argv_token =
      match slot.slot_direction, slot.slot_path_policy, slot.slot_cardinality with
      | Output (Artifact_output _), Private_route_output, 1 ->
          let output = { absolute_path; route_cwd; argv_token } in
          if checked_output slot output then
            Ok { binding_profile_digest = slot.slot_profile_digest;
                 binding_slot = slot; binding_kind = Private_output_binding;
                 binding_payload = Private_output_value output }
          else if slot.slot_output_leaf <> Some argv_token then
            Error Binding_output_leaf_mismatch
          else Error Binding_value_invalid
      | _ -> Error Binding_role_mismatch
  end

  module Invocation = struct
    type t = invocation
    let argv value = Array.map (fun item -> item) value.invocation_argv
    let cwd value = value.invocation_cwd
    let profile_sha256 value = value.invocation_digest
  end

  let case_tag = function Invalid -> "invalid" | Negative -> "negative" | Positive -> "positive"

  let artifact_tag = function
    | Uplc -> "uplc"
    | Compact_uplc -> "compact-uplc"
    | Source_map -> "source-map"
    | Fingerprint -> "fingerprint"
    | Blueprint -> "blueprint"
    | Flat -> "flat"
    | Double_cbor -> "double-cbor"

  let input_role_tag = function
    | Case_source -> "case-source"
    | File_input kind -> "file-input:" ^ artifact_tag kind
    | Runtime_fixture -> "runtime-fixture"
    | Runtime_arguments -> "runtime-arguments"

  let direction_tag = function
    | Input role -> "input:" ^ input_role_tag role
    | Output (Artifact_output kind) -> "output:artifact:" ^ artifact_tag kind

  let path_policy_tag = function
    | Case_source_path -> "case-source-path"
    | Root_relative_input -> "root-relative-input"
    | Whole_token -> "whole-token"
    | Private_route_output -> "private-route-output-leaf-cwd"

  let capability_tag = function
    | Compile -> "compile"
    | Check -> "check"
    | Eval -> "eval"
    | Cost -> "cost"
    | Version -> "version"
    | Invalid_case -> "invalid-case"
    | File_input_capability kind -> "file-input:" ^ artifact_tag kind
    | Runtime_fixture_capability -> "runtime-fixture"
    | Runtime_arguments_capability -> "runtime-arguments"
    | Artifact_output_capability kind -> "artifact-output:" ^ artifact_tag kind

  let publication_tag = function No_publication -> "none" | Atomic_outputs -> "atomic-outputs"

  let exit_tag = function
    | Success -> "success"
    | Controlled_reject -> "controlled-reject"
    | Evidence_error -> "evidence-error"

  let operation_capability operation =
    match Operation.to_string operation with
    | "compile" -> Compile
    | "check" -> Check
    | "eval" -> Eval
    | "cost" -> Cost
    | "version" -> Version
    | _ -> Version

  let operation_consumes_source operation = Operation.to_string operation <> "version"

  let valid_text ?(maximum = 4096) value =
    String.length value > 0 && String.length value <= maximum
    && not (String.contains value '\000')
    && String.for_all (fun character -> Char.code character >= 0x20 && Char.code character <> 0x7f) value

  let valid_suffix value =
    valid_text ~maximum:32 value && value.[0] = '.'
    && not (String.contains value '/') && not (String.contains value '\\')
    && not (String.contains (String.sub value 1 (String.length value - 1)) '.')
    && String.for_all
         (fun character ->
           (character >= 'a' && character <= 'z')
           || (character >= 'A' && character <= 'Z')
           || (character >= '0' && character <= '9')
           || character = '-' || character = '_')
         (String.sub value 1 (String.length value - 1))

  let valid_output_leaf value =
    valid_text ~maximum:128 value && value <> "." && value <> ".."
    && value.[0] <> '~' && not (String.contains value '/')
    && not (String.contains value '\\')

  let valid_fixed_token value =
    let lower = String.lowercase_ascii value in
    valid_text value && not (String.contains value '/') && not (String.contains value '\\')
    && value <> "." && value <> ".." && value.[0] <> '~'
    && not (String.contains value '$') && not (String.contains value '%')
    && not (String.contains value '<') && not (String.contains value '>')
    && not (String.contains value '{') && not (String.contains value '}')
    && not (String.contains value '[') && not (String.contains value ']')
    && lower <> "cwd" && lower <> "current-directory"
    && lower <> "temp" && lower <> "tmp" && lower <> "tmpdir"
    && lower <> "environment" && lower <> "env" && lower <> "home"
    && lower <> "path" && lower <> "pwd"
    && not (String.contains value '=')
    && not (String.contains lower ' ')
    && not (String.contains lower '\t')
    && not (String.contains lower '\n')

  let valid_executable value = valid_fixed_token value

  let valid_identity identity =
    let same parser value =
      match parser value with Some checked -> String.equal checked value | None -> false
    in
    same Language_id.of_string identity.language_id
    && same Language_version.of_string identity.language_version
    && same Route_profile_id.of_string identity.route_profile_id
    && same Cell_id.of_string identity.cell_id
    && same Purpose.of_string identity.purpose
    && same Operation.of_string identity.operation
    && (match identity.specialization_id with
        | None -> true
        | Some value -> same Specialization_id.of_string value)
    && Sha256_hex.of_string (Sha256_hex.to_string identity.route_profile_sha256) <> None

  let append_u64 buffer value =
    let value = Int64.of_int value in
    for index = 0 to 7 do
      let shift = 56 - (8 * index) in
      let byte = Int64.logand (Int64.shift_right_logical value shift) 0xffL in
      Buffer.add_char buffer (Char.chr (Int64.to_int byte))
    done

  let append_part buffer tag value =
    append_u64 buffer (String.length tag);
    Buffer.add_string buffer tag;
    append_u64 buffer (String.length value);
    Buffer.add_string buffer value

  let canonical_profile_transcript identity source_suffix cases template template_slots publication exits capabilities =
    let buffer = Buffer.create 2048 in
    Buffer.add_string buffer "cabol.family.route-profile/v2\000";
    append_part buffer "identity.language_id" (Language_id.to_string identity.language_id);
    append_part buffer "identity.language_version" (Language_version.to_string identity.language_version);
    append_part buffer "identity.route_profile_id" (Route_profile_id.to_string identity.route_profile_id);
    append_part buffer "identity.cell_id" (Cell_id.to_string identity.cell_id);
    append_part buffer "identity.purpose" (Purpose.to_string identity.purpose);
    append_part buffer "identity.operation" (Operation.to_string identity.operation);
    (match identity.specialization_id with
     | None -> append_part buffer "identity.specialization_id:none" ""
     | Some value -> append_part buffer "identity.specialization_id:some" (Specialization_id.to_string value));
    append_part buffer "source_suffix" (Source_suffix.to_string source_suffix);
    Array.iter (fun case_class -> append_part buffer "case" (case_tag case_class)) cases;
    Array.iter
      (function
        | Fixed token -> append_part buffer "template.fixed" token
        | Slot slot -> append_part buffer "template.slot" (Slot_id.to_string slot.slot_id))
      template.template_tokens;
    Array.iter
      (fun slot ->
        append_part buffer "slot.id" (Slot_id.to_string slot.slot_id);
        append_part buffer "slot.direction" (direction_tag slot.slot_direction);
        append_part buffer "slot.path-policy" (path_policy_tag slot.slot_path_policy);
        append_part buffer "slot.cardinality" (string_of_int slot.slot_cardinality);
        (match slot.slot_output_leaf with
         | None -> append_part buffer "slot.output-leaf:none" ""
         | Some leaf -> append_part buffer "slot.output-leaf:some" leaf))
      template_slots;
    append_part buffer "publication" (publication_tag publication);
    Array.iter
      (fun (status, disposition) ->
        append_part buffer "exit.status" (string_of_int status);
        append_part buffer "exit.disposition" (exit_tag disposition))
      exits;
    Array.iter (fun capability -> append_part buffer "capability" (capability_tag capability)) capabilities;
    Bytes.of_string (Buffer.contents buffer)

  let sort_unique_strings values =
    let sorted = List.sort String.compare values in
    let rec unique previous = function
      | [] -> []
      | value :: rest when Some value = previous -> unique previous rest
      | value :: rest -> value :: unique (Some value) rest
    in
    unique None sorted

  let sorted_cases cases =
    List.map
      (fun tag ->
        match tag with
        | "invalid" -> Invalid
        | "negative" -> Negative
        | _ -> Positive)
      (sort_unique_strings (List.map case_tag cases))

  let same_slot left right =
    Slot_id.equal left.slot_id right.slot_id
    && left.slot_direction = right.slot_direction
    && left.slot_path_policy = right.slot_path_policy
    && left.slot_cardinality = right.slot_cardinality
    && left.slot_output_leaf = right.slot_output_leaf

  let sorted_slots slots =
    Array.of_list (List.sort (fun left right -> String.compare (Slot_id.to_string left.slot_id) (Slot_id.to_string right.slot_id))
                    (Array.to_list slots))

  let derived_capabilities identity cases slots =
    let operation = [ operation_capability identity.operation ] in
    let cases = if List.exists (( = ) Invalid) cases then [ Invalid_case ] else [] in
    let slots =
      Array.to_list slots
      |> List.filter_map (fun slot ->
           match slot.slot_direction with
           | Input (File_input kind) -> Some (File_input_capability kind)
           | Input Runtime_fixture -> Some Runtime_fixture_capability
           | Input Runtime_arguments -> Some Runtime_arguments_capability
           | Input Case_source -> None
           | Output (Artifact_output kind) -> Some (Artifact_output_capability kind))
    in
    let values = List.map capability_tag (operation @ cases @ slots) |> sort_unique_strings in
    Array.of_list
      (List.map
         (fun tag ->
           match tag with
           | "compile" -> Compile
           | "check" -> Check
           | "eval" -> Eval
           | "cost" -> Cost
           | "version" -> Version
           | "invalid-case" -> Invalid_case
           | "runtime-fixture" -> Runtime_fixture_capability
           | "runtime-arguments" -> Runtime_arguments_capability
           | value when String.length value > 11 && String.sub value 0 11 = "file-input:" ->
               let kind = String.sub value 11 (String.length value - 11) in
               File_input_capability
                 (match kind with
                  | "uplc" -> Uplc | "compact-uplc" -> Compact_uplc | "source-map" -> Source_map
                  | "fingerprint" -> Fingerprint | "blueprint" -> Blueprint
                  | "flat" -> Flat | _ -> Double_cbor)
           | value when String.length value > 16 && String.sub value 0 16 = "artifact-output:" ->
               let kind = String.sub value 16 (String.length value - 16) in
               Artifact_output_capability
                 (match kind with
                  | "uplc" -> Uplc | "compact-uplc" -> Compact_uplc | "source-map" -> Source_map
                  | "fingerprint" -> Fingerprint | "blueprint" -> Blueprint
                  | "flat" -> Flat | _ -> Double_cbor)
           | _ -> Version)
         values)

  let role_policy_match slot =
    match slot.slot_direction, slot.slot_path_policy, slot.slot_output_leaf with
    | Input Case_source, Case_source_path, None when slot.slot_cardinality = 1 -> true
    | Input (File_input _), Root_relative_input, None when slot.slot_cardinality = 1 -> true
    | Input (Runtime_fixture | Runtime_arguments), Whole_token, None -> true
    | Output (Artifact_output _), Private_route_output, Some leaf
      when slot.slot_cardinality = 1 -> valid_output_leaf leaf
    | _ -> false

  let[@warning "-32"] make_slot profile_digest slot_id direction path_policy cardinality output_leaf =
    { slot_id; slot_direction = direction; slot_path_policy = path_policy;
      slot_cardinality = cardinality; slot_output_leaf = output_leaf;
      slot_profile_digest = profile_digest }

  let validate_profile identity source_suffix cases template_slots template_tokens publication exits =
    let fail () = Error "invalid route profile" in
    if not (valid_identity identity) || not (valid_suffix (Source_suffix.to_string source_suffix)) then fail ()
    else if Array.length template_tokens = 0 || Array.length template_tokens > 128
            || Array.length template_slots > 32 || cases = [] then fail ()
    else
      let case_tags = List.map case_tag cases in
      let duplicate_cases = List.length case_tags <> List.length (sort_unique_strings case_tags) in
      let cases = sorted_cases cases in
      if duplicate_cases then fail ()
      else
        match template_tokens.(0) with
        | Fixed executable when valid_executable executable ->
            let slot_ids = Array.map (fun slot -> Slot_id.to_string slot.slot_id) template_slots in
            if Array.exists (fun slot -> not (bounded_id (Slot_id.to_string slot.slot_id))) template_slots
               || List.length (sort_unique_strings (Array.to_list slot_ids)) <> Array.length slot_ids
               || Array.exists (fun slot -> slot.slot_cardinality < 1 || slot.slot_cardinality > 64
                                             || not (role_policy_match slot)) template_slots
            then fail ()
            else
              let canonical_slots = sorted_slots template_slots in
              let referenced = Array.fold_left
                  (fun (seen, ok) token ->
                    match token with
                    | Fixed value -> seen, ok && valid_fixed_token value
                    | Slot slot ->
                        let matches = Array.to_list canonical_slots |> List.filter (fun declared -> same_slot declared slot) in
                        match matches with
                        | [ declared ] ->
                            let id = Slot_id.to_string declared.slot_id in
                            if List.mem id seen then seen, false else id :: seen, ok
                        | _ -> seen, false)
                  ([], true) template_tokens in
              let all_referenced = Array.for_all (fun slot -> List.mem (Slot_id.to_string slot.slot_id) (fst referenced)) canonical_slots in
              let source_slots = Array.to_list canonical_slots |> List.filter (fun slot -> match slot.slot_direction with Input Case_source -> true | _ -> false) in
              let output_slots = Array.to_list canonical_slots |> List.filter (fun slot -> match slot.slot_direction with Output _ -> true | _ -> false) in
              let leaves = List.filter_map (fun slot -> slot.slot_output_leaf) output_slots in
              let exits_ok =
                List.length exits >= 1 && List.length exits <= 16
                && List.for_all (fun (status, disposition) ->
                     status >= 0 && status <= 255
                     && (if status = 0 then disposition = Success else disposition <> Success)) exits
                && List.length (sort_unique_strings (List.map (fun (status, _) -> string_of_int status) exits)) = List.length exits
                && List.exists (fun (status, disposition) -> status = 0 && disposition = Success) exits
              in
              let expected_source = operation_consumes_source identity.operation in
              let source_ok = (expected_source && List.length source_slots = 1) || ((not expected_source) && source_slots = []) in
              let publication_ok =
                (output_slots = [] && publication = No_publication)
                || (output_slots <> [] && publication = Atomic_outputs)
              in
              if not (snd referenced && all_referenced && source_ok && publication_ok && exits_ok)
                 || List.length (sort_unique_strings leaves) <> List.length leaves then fail ()
              else
                let exits = List.sort (fun (left, _) (right, _) -> compare left right) exits |> Array.of_list in
                let capabilities = derived_capabilities identity cases canonical_slots in
                let template = { template_tokens = Array.copy template_tokens; template_slots = canonical_slots; template_executable = executable } in
                let payload = canonical_profile_transcript identity source_suffix (Array.of_list cases) template canonical_slots publication exits capabilities in
                if Bytes.length payload > 65536 then fail ()
                else
                  let digest = Sha256_hex.of_string (Cabol_common.Sha256.hex_bytes payload) in
                  (match digest with
                   | None -> fail ()
                   | Some digest when not (Sha256_hex.equal digest identity.route_profile_sha256) -> fail ()
                   | Some digest ->
                       let slots = Array.map (fun slot -> { slot with slot_profile_digest = digest }) canonical_slots in
                       let tokens = Array.map (function Fixed value -> Fixed value | Slot slot -> Slot { slot with slot_profile_digest = digest }) template_tokens in
                       Ok { profile_source_suffix = source_suffix;
                            profile_cases = Array.of_list cases;
                            profile_template = { template_tokens = tokens; template_slots = slots; template_executable = executable };
                            profile_publication = publication;
                            profile_exit_policy = { exit_entries = exits };
                            profile_capabilities = capabilities;
                            profile_payload = Bytes.copy payload;
                            profile_digest = digest })
        | _ -> fail ()

  let[@warning "-32"] profile_digest_for identity source_suffix cases template_slots template_tokens publication exits =
    let canonical_slots = sorted_slots template_slots in
    let cases = Array.of_list (sorted_cases cases) in
    let capabilities = derived_capabilities identity (Array.to_list cases) canonical_slots in
    let exits = List.sort (fun (left, _) (right, _) -> compare left right) exits |> Array.of_list in
    canonical_profile_transcript identity source_suffix cases
      { template_tokens; template_slots = canonical_slots; template_executable =
          (match Array.to_list template_tokens with
           | Fixed executable :: _ -> executable
           | _ -> "") }
      canonical_slots publication exits capabilities

  let source_suffix authority = authority.profile_source_suffix
  let case_classes authority = Array.copy authority.profile_cases
  let capabilities authority = Array.copy authority.profile_capabilities
  let publication authority = authority.profile_publication
  let exit_policy authority = authority.profile_exit_policy
  let template authority = authority.profile_template
  let profile_sha256 authority = authority.profile_digest

  let binding_slot_matches profile_slot binding_slot =
    same_slot profile_slot binding_slot
    && Sha256_hex.equal profile_slot.slot_profile_digest binding_slot.slot_profile_digest

  let instantiate authority ~case_class bindings =
    let profile = authority in
    if not (Array.exists (( = ) case_class) profile.profile_cases) then Error Unsupported_case_class
    else
      let slots = profile.profile_template.template_slots in
      let seen = Hashtbl.create (Array.length bindings) in
      let values = Hashtbl.create (Array.length bindings) in
      let outputs = Hashtbl.create (Array.length bindings) in
      let cwd = ref None in
      let valid_binding binding =
        if not (Sha256_hex.equal binding.binding_profile_digest profile.profile_digest) then false
        else
          match Array.find_opt (fun slot -> Slot_id.equal slot.slot_id binding.binding_slot.slot_id) slots with
          | None -> false
          | Some slot when not (binding_slot_matches slot binding.binding_slot) -> false
          | Some slot ->
              if Hashtbl.mem seen (Slot_id.to_string slot.slot_id) then false
              else
                let expected_kind, expected_values =
                  match slot.slot_direction, slot.slot_path_policy with
                  | Input Case_source, Case_source_path -> Case_source_binding, 1
                  | Input (File_input _), Root_relative_input -> Root_relative_file_binding, 1
                  | Input (Runtime_fixture | Runtime_arguments), Whole_token -> Whole_tokens_binding, slot.slot_cardinality
                  | Output (Artifact_output _), Private_route_output -> Private_output_binding, 1
                  | _ -> Case_source_binding, 0
                in
                let accepted_values =
                  match binding.binding_kind, binding.binding_payload with
                  | (Case_source_binding | Root_relative_file_binding), Input_values items
                    when Array.for_all Binding.checked_path items -> Some items
                  | Whole_tokens_binding, Input_values items
                    when Array.for_all Binding.checked_token items -> Some items
                  | Private_output_binding, Private_output_value output
                    when Binding.checked_output slot output
                         && (match !cwd with None -> true
                             | Some directory -> String.equal directory output.route_cwd)
                         && not (Hashtbl.mem outputs output.absolute_path) ->
                      cwd := Some output.route_cwd;
                      Hashtbl.add outputs output.absolute_path ();
                      Some [| output.argv_token |]
                  | _ -> None
                in
                match accepted_values with
                | Some items when binding.binding_kind = expected_kind
                                  && Array.length items = expected_values ->
                    Hashtbl.add seen (Slot_id.to_string slot.slot_id) ();
                    Hashtbl.add values (Slot_id.to_string slot.slot_id) items;
                    true
                | _ -> false
      in
      if not (Array.for_all valid_binding bindings) then Error Cross_profile_binding
      else if Hashtbl.length seen <> Array.length slots then
        if Array.length bindings < Array.length slots then Error Missing_binding else Error Extra_binding
      else
        let argv = ref [] in
        let total_bytes = ref 0 in
        let valid = ref true in
        Array.iter
          (function
            | Fixed token -> if !valid then (argv := token :: !argv; total_bytes := !total_bytes + String.length token)
            | Slot slot ->
                (match Hashtbl.find_opt values (Slot_id.to_string slot.slot_id) with
                 | None -> valid := false
                 | Some slot_values ->
                     Array.iter (fun value -> argv := value :: !argv; total_bytes := !total_bytes + String.length value) slot_values))
          profile.profile_template.template_tokens;
        let argv = Array.of_list (List.rev !argv) in
        if not !valid then Error Missing_binding
        else if Array.length argv > 256 || !total_bytes > 262144 then Error Expanded_argv_too_large
        else Ok { invocation_argv = Array.copy argv; invocation_cwd = !cwd;
                  invocation_digest = profile.profile_digest }

  let[@warning "-32"] make_profile identity source_suffix cases template_slots template_tokens publication exits =
    validate_profile identity source_suffix cases template_slots template_tokens publication exits
end

type authority = { authority_identity : identity; profile : Route_profile_d1_internal.route_profile }

module Family_production_registry_internal = struct
  module R = Route_profile_d1_internal

  let require label = function
    | Some value -> value
    | None -> invalid_arg ("family route registry: " ^ label)

  let zero_digest =
    require "zero digest" (Sha256_hex.of_string (String.make 64 '0'))

  let purpose ~cell_id =
    let purpose_name =
      match cell_id with
      | "fc04" -> Some "minting"
      | "fc00" | "fc01" | "fc02" | "fc03" | "fc05" | "fc06"
      | "fc07" | "native-showcase" -> Some "spending"
      | _ -> None
    in
    Option.bind purpose_name Purpose.of_string

  let make_slot digest slot_id direction path_policy cardinality output_leaf =
    R.make_slot digest (require "slot id" (R.Slot_id.of_string slot_id))
      direction path_policy cardinality output_leaf

  let compile_profile ~executable ~language_id ~language_version ~cell_id
      ~variant:_ ~suffix ~route_id =
    let route_profile_id = require "route profile id" (Route_profile_id.of_string route_id) in
    let identity0 = {
      language_id = require "language id" (Language_id.of_string language_id);
      language_version =
        require "language version" (Language_version.of_string language_version);
      route_profile_id;
      cell_id = require "cell id" (Cell_id.of_string cell_id);
      purpose = require "cell purpose" (purpose ~cell_id);
      operation = require "operation" (Operation.of_string "compile");
      specialization_id = None;
      route_profile_sha256 = zero_digest;
    } in
    let source_suffix = suffix in
    let cases = [ R.Positive; R.Negative; R.Invalid ] in
    let slots =
      [| make_slot zero_digest "source" (R.Input R.Case_source) R.Case_source_path 1 None;
         make_slot zero_digest "pretty" (R.Output (R.Artifact_output R.Uplc))
           R.Private_route_output 1 (Some "out.uplc");
         make_slot zero_digest "compact"
           (R.Output (R.Artifact_output R.Compact_uplc))
           R.Private_route_output 1 (Some "out.compact.uplc");
         make_slot zero_digest "map"
           (R.Output (R.Artifact_output R.Source_map))
           R.Private_route_output 1 (Some "out.uplc.map");
         make_slot zero_digest "fingerprint"
           (R.Output (R.Artifact_output R.Fingerprint))
           R.Private_route_output 1 (Some "out.fingerprint");
         make_slot zero_digest "blueprint"
           (R.Output (R.Artifact_output R.Blueprint))
           R.Private_route_output 1 (Some "out.blueprint") |]
    in
    let tokens =
      [| R.Fixed executable; R.Fixed "compile"; R.Fixed "--family-diagnostic";
         R.Fixed "--source"; R.Slot slots.(0); R.Fixed "--out"; R.Slot slots.(1);
         R.Fixed "--compact-out"; R.Slot slots.(2); R.Fixed "--map";
         R.Slot slots.(3); R.Fixed "--fingerprint"; R.Slot slots.(4);
         R.Fixed "--blueprint"; R.Slot slots.(5) |]
    in
    let exits =
      [ (0, R.Success); (1, R.Controlled_reject); (2, R.Evidence_error) ]
    in
    let transcript =
      R.profile_digest_for identity0 source_suffix cases slots tokens R.Atomic_outputs
        exits
    in
    let digest =
      require "profile digest"
        (Sha256_hex.of_string (Cabol_common.Sha256.hex_bytes transcript))
    in
    let identity = { identity0 with route_profile_sha256 = digest } in
    let slots =
      Array.map (fun slot -> { slot with R.slot_profile_digest = digest }) slots
    in
    let tokens =
      Array.map
        (function
          | R.Fixed value -> R.Fixed value
          | R.Slot slot -> R.Slot { slot with R.slot_profile_digest = digest })
        tokens
    in
    match
      R.make_profile identity source_suffix cases slots tokens R.Atomic_outputs
        exits
    with
    | Ok profile -> { authority_identity = identity; profile }
    | Error message ->
        invalid_arg
          ("family route registry rejected profile " ^ route_id ^ ": " ^ message)

  type spec = {
    language_id : string;
    language_version : string;
    suffix : string;
    executable : string;
    cell : string;
    variant : string;
  }

  let specs =
    let langs =
      [ ("pascard", "0.1.0-rc1", ".pascard", "pascard");
        ("adabasic", "0.0.0", ".abas", "adabasic");
        ("cardalog", "0.0.0", ".clog", "cardalog");
        ("karda", "0.0.0", ".karda", "karda") ]
    in
    let cells =
      [ ("fc00", "always-accept");
        ("fc01", "claim");
        ("fc01", "port");
        ("fc01", "refund");
        ("fc02", "hello-owner");
        ("fc03", "multisig-threshold");
        ("fc04", "nft-mint-one-shot");
        ("fc05", "vault-claim-cancel");
        ("fc06", "htlc-hashlock");
        ("fc07", "gift-simple") ]
    in
    List.concat_map
      (fun (language_id, language_version, suffix, executable) ->
        List.map
          (fun (cell, variant) ->
            { language_id; language_version; suffix; executable; cell; variant })
          cells)
      langs

  let route_id spec =
    spec.language_id ^ "." ^ spec.cell ^ "." ^ spec.variant ^ ".compile"

  let route_profile_id ~language_id ~cell_id ~variant =
    language_id ^ "." ^ cell_id ^ "." ^ variant ^ ".compile"

  let authorities =
    Array.of_list
      (List.map
         (fun spec ->
           compile_profile ~executable:spec.executable
             ~language_id:spec.language_id
             ~language_version:spec.language_version ~cell_id:spec.cell
             ~variant:spec.variant ~suffix:spec.suffix ~route_id:(route_id spec))
         specs)

  let count () = Array.length authorities
end

module Family_production_registry = struct
  include Family_production_registry_internal
end

(* Production registry enrolls the forty declared family compile routes. *)
let production_authority =
  Family_production_registry_internal.authorities

module Route_authority = struct
  type t = authority
  let lookup profile_id =
    Array.find_opt
      (fun entry -> Route_profile_id.equal profile_id entry.authority_identity.route_profile_id)
      production_authority
  let count () = Array.length production_authority
  let identity entry = entry.authority_identity
  let profile_payload entry = Bytes.copy entry.profile.profile_payload
end

module Route_profile_d1 = struct
  include Route_profile_d1_internal

  let source_suffix (authority : authority) =
    Route_profile_d1_internal.source_suffix authority.profile

  let case_classes (authority : authority) =
    Route_profile_d1_internal.case_classes authority.profile

  let capabilities (authority : authority) =
    Route_profile_d1_internal.capabilities authority.profile

  let publication (authority : authority) =
    Route_profile_d1_internal.publication authority.profile

  let exit_policy (authority : authority) =
    Route_profile_d1_internal.exit_policy authority.profile

  let template (authority : authority) =
    Route_profile_d1_internal.template authority.profile

  let profile_sha256 (authority : authority) =
    Route_profile_d1_internal.profile_sha256 authority.profile

  let instantiate (authority : authority) ~case_class bindings =
    Route_profile_d1_internal.instantiate authority.profile ~case_class bindings
end

type error_code =
  | Input_too_large
  | Invalid_utf8
  | Byte_order_mark
  | Raw_nul
  | Invalid_json
  | Non_object_root
  | Duplicate_field
  | Unknown_field
  | Missing_field
  | Wrong_type
  | Unsupported_format
  | Invalid_nominal
  | Invalid_sha256
  | Unknown_accepted_profile
  | Accepted_profile_mismatch

type error = { code : error_code; path : string; message : string }

let make_error code path message = Error { code; path; message }
let error_code error = error.code
let error_path error = error.path
let error_message error = error.message
let ( let* ) result fn = Result.bind result fn

let json_escape value =
  let buffer = Buffer.create (String.length value + 8) in
  let hex = "0123456789abcdef" in
  String.iter
    (fun character ->
      match Char.code character with
      | 0x08 -> Buffer.add_string buffer "\\b"
      | 0x09 -> Buffer.add_string buffer "\\t"
      | 0x0a -> Buffer.add_string buffer "\\n"
      | 0x0c -> Buffer.add_string buffer "\\f"
      | 0x0d -> Buffer.add_string buffer "\\r"
      | code when code < 0x20 ->
          Buffer.add_string buffer "\\u00";
          Buffer.add_char buffer hex.[code lsr 4];
          Buffer.add_char buffer hex.[code land 0x0f]
      | 0x22 -> Buffer.add_string buffer "\\\""
      | 0x5c -> Buffer.add_string buffer "\\\\"
      | _ -> Buffer.add_char buffer character)
    value;
  Buffer.contents buffer

let unknown_path key = "$[\"" ^ json_escape key ^ "\"]"
let field_path field = "$." ^ field

let validate_utf8 raw =
  let length = Bytes.length raw in
  let continuation index =
    index < length && let value = Char.code (Bytes.get raw index) in value land 0xc0 = 0x80
  in
  let rec loop index =
    if index = length then Ok ()
    else
      let value = Char.code (Bytes.get raw index) in
      if value = 0 then make_error Raw_nul "$" "raw NUL is not allowed"
      else if value < 0x80 then loop (index + 1)
      else if value >= 0xc2 && value <= 0xdf && continuation (index + 1) then
        loop (index + 2)
      else if value = 0xe0 && index + 2 < length
              && Char.code (Bytes.get raw (index + 1)) >= 0xa0
              && Char.code (Bytes.get raw (index + 1)) <= 0xbf
              && continuation (index + 2) then loop (index + 3)
      else if value >= 0xe1 && value <= 0xec && index + 2 < length
              && continuation (index + 1) && continuation (index + 2) then loop (index + 3)
      else if value = 0xed && index + 2 < length
              && Char.code (Bytes.get raw (index + 1)) >= 0x80
              && Char.code (Bytes.get raw (index + 1)) <= 0x9f
              && continuation (index + 2) then loop (index + 3)
      else if value >= 0xee && value <= 0xef && index + 2 < length
              && continuation (index + 1) && continuation (index + 2) then loop (index + 3)
      else if value = 0xf0 && index + 3 < length
              && Char.code (Bytes.get raw (index + 1)) >= 0x90
              && Char.code (Bytes.get raw (index + 1)) <= 0xbf
              && continuation (index + 2) && continuation (index + 3) then loop (index + 4)
      else if value >= 0xf1 && value <= 0xf3 && index + 3 < length
              && continuation (index + 1) && continuation (index + 2) && continuation (index + 3) then loop (index + 4)
      else if value = 0xf4 && index + 3 < length
              && Char.code (Bytes.get raw (index + 1)) >= 0x80
              && Char.code (Bytes.get raw (index + 1)) <= 0x8f
              && continuation (index + 2) && continuation (index + 3) then loop (index + 4)
      else make_error Invalid_utf8 "$" "input is not valid UTF-8"
  in
  loop 0

let is_hex character =
  (character >= '0' && character <= '9')
  || (character >= 'a' && character <= 'f')
  || (character >= 'A' && character <= 'F')

let strict_lexical_scan raw =
  let length = Bytes.length raw in
  let token count =
    if count = 256 then make_error Invalid_json "$" "JSON token limit exceeded"
    else Ok (count + 1)
  in
  let whitespace character = character = ' ' || character = '\t'
                                  || character = '\n' || character = '\r' in
  let rec string_end index =
    if index >= length then make_error Invalid_json "$" "unterminated JSON string"
    else
      match Bytes.get raw index with
      | '"' -> Ok (index + 1)
      | character when Char.code character < 0x20 ->
          make_error Invalid_json "$" "control byte in JSON string"
      | '\\' ->
          if index + 1 >= length then make_error Invalid_json "$" "bad JSON escape"
          else (
            match Bytes.get raw (index + 1) with
            | ('"' | '\\' | '/' | 'b' | 'f' | 'n' | 'r' | 't') -> string_end (index + 2)
            | 'u' when index + 5 < length
                       && is_hex (Bytes.get raw (index + 2))
                       && is_hex (Bytes.get raw (index + 3))
                       && is_hex (Bytes.get raw (index + 4))
                       && is_hex (Bytes.get raw (index + 5)) -> string_end (index + 6)
            | _ -> make_error Invalid_json "$" "bad JSON escape")
      | _ -> string_end (index + 1)
  in
  let rec loop index depth count =
    if index = length then
      if depth = 0 then Ok () else make_error Invalid_json "$" "unclosed JSON container"
    else
      let character = Bytes.get raw index in
      if whitespace character then loop (index + 1) depth count
      else
        let* count = token count in
        match character with
        | '{' | '[' ->
            if depth = 32 then make_error Invalid_json "$" "JSON nesting limit exceeded"
            else loop (index + 1) (depth + 1) count
        | '}' | ']' ->
            if depth = 0 then make_error Invalid_json "$" "unexpected JSON close"
            else loop (index + 1) (depth - 1) count
        | '"' -> let* next = string_end (index + 1) in loop next depth count
        | ':' | ',' -> loop (index + 1) depth count
        | 't' when index + 4 <= length && Bytes.sub_string raw index 4 = "true" -> loop (index + 4) depth count
        | 'f' when index + 5 <= length && Bytes.sub_string raw index 5 = "false" -> loop (index + 5) depth count
        | 'n' when index + 4 <= length && Bytes.sub_string raw index 4 = "null" -> loop (index + 4) depth count
        | '-' | '0'..'9' ->
            let rec number_end cursor =
              if cursor = length then cursor
              else
                match Bytes.get raw cursor with
                | ' ' | '\t' | '\n' | '\r' | '{' | '}' | '[' | ']' | ':' | ',' -> cursor
                | _ -> number_end (cursor + 1)
            in
            loop (number_end (index + 1)) depth count
        | _ -> make_error Invalid_json "$" "invalid JSON token"
  in
  loop 0 0 0

let required_fields =
  [ "schema"; "format_version"; "language_id"; "language_version";
    "route_profile_id"; "cell_id"; "purpose"; "operation";
    "specialization_id"; "route_profile_sha256" ]

let find_field fields name = List.assoc_opt name fields

type parsed = {
  raw : bytes;
  identity : identity;
  raw_sha256 : Sha256_hex.t;
  transcript : bytes;
  identity_sha256 : Sha256_hex.t;
}

let parse_raw raw_input =
  if Bytes.length raw_input > 16384 then
    make_error Input_too_large "$" "receipt input exceeds 16384 bytes"
  else
    let raw = Bytes.copy raw_input in
    if Bytes.length raw >= 3
       && Bytes.get raw 0 = '\xef' && Bytes.get raw 1 = '\xbb' && Bytes.get raw 2 = '\xbf' then
      make_error Byte_order_mark "$" "UTF-8 BOM is not allowed"
    else
      let* () = validate_utf8 raw in
      let* () = strict_lexical_scan raw in
      let json =
        try Ok (Yojson.Safe.from_string (Bytes.to_string raw))
        with Yojson.Json_error _ -> make_error Invalid_json "$" "invalid JSON"
      in
      let* json = json in
      let* fields =
        match json with
        | `Assoc fields -> Ok fields
        | _ -> make_error Non_object_root "$" "receipt root must be a JSON object"
      in
      let rec duplicates seen = function
        | [] -> Ok ()
        | (key, _) :: rest ->
            if List.mem key seen then
              let path = if List.mem key required_fields then field_path key else unknown_path key in
              make_error Duplicate_field path "duplicate receipt field"
            else duplicates (key :: seen) rest
      in
      let* () = duplicates [] fields in
      let* () =
        match List.find_opt (fun (key, _) -> not (List.mem key required_fields)) fields with
        | None -> Ok ()
        | Some (key, _) -> make_error Unknown_field (unknown_path key) "unknown receipt field"
      in
      let* () =
        match List.find_opt (fun key -> find_field fields key = None) required_fields with
        | None -> Ok ()
        | Some key -> make_error Missing_field (field_path key) "missing receipt field"
      in
      let type_error path message = make_error Wrong_type path message in
      let* schema =
        match find_field fields "schema" with Some (`String value) -> Ok value | _ -> type_error "$.schema" "schema must be a string"
      in
      let* format_version =
        match find_field fields "format_version" with
        | Some (`Int value) -> Ok (`Int value)
        | Some (`Intlit value) -> Ok (`Intlit value)
        | _ -> type_error "$.format_version" "format_version must be an integer"
      in
      let string_field key =
        match find_field fields key with
        | Some (`String value) -> Ok value
        | _ -> type_error (field_path key) "receipt field must be a string"
      in
      let* language_id = string_field "language_id" in
      let* language_version = string_field "language_version" in
      let* route_profile_id = string_field "route_profile_id" in
      let* cell_id = string_field "cell_id" in
      let* purpose = string_field "purpose" in
      let* operation = string_field "operation" in
      let* specialization =
        match find_field fields "specialization_id" with
        | Some `Null -> Ok None
        | Some (`String value) -> Ok (Some value)
        | _ -> type_error "$.specialization_id" "specialization_id must be null or a string"
      in
      let* route_profile_sha256 = string_field "route_profile_sha256" in
      let* () =
        if schema = "cabol.family.receipt-identity" then Ok ()
        else make_error Unsupported_format "$.schema" "unsupported receipt schema"
      in
      let* () =
        match format_version with
        | `Int 1 -> Ok ()
        | _ -> make_error Unsupported_format "$.format_version" "unsupported receipt format version"
      in
      let nominal parser path value code_message =
        match parser value with
        | Some parsed -> Ok parsed
        | None -> make_error Invalid_nominal path code_message
      in
      let* language_id = nominal Language_id.of_string "$.language_id" language_id "invalid language_id" in
      let* language_version = nominal Language_version.of_string "$.language_version" language_version "invalid language_version" in
      let* route_profile_id = nominal Route_profile_id.of_string "$.route_profile_id" route_profile_id "invalid route_profile_id" in
      let* cell_id = nominal Cell_id.of_string "$.cell_id" cell_id "invalid cell_id" in
      let* purpose = nominal Purpose.of_string "$.purpose" purpose "invalid purpose" in
      let* operation = nominal Operation.of_string "$.operation" operation "invalid operation" in
      let* specialization_id =
        match specialization with
        | None -> Ok None
        | Some value ->
            let* parsed = nominal Specialization_id.of_string "$.specialization_id" value "invalid specialization_id" in
            Ok (Some parsed)
      in
      let* route_profile_sha256 =
        match Sha256_hex.of_string route_profile_sha256 with
        | Some parsed -> Ok parsed
        | None -> make_error Invalid_sha256 "$.route_profile_sha256" "invalid route_profile_sha256"
      in
      let identity =
        { language_id; language_version; route_profile_id; cell_id; purpose; operation;
          specialization_id; route_profile_sha256 }
      in
      let normalized_specialization =
        match specialization_id with
        | None -> "none"
        | Some value -> "some:" ^ Specialization_id.to_string value
      in
      let fields_for_transcript =
        [ ("format_version", "1");
          ("language_id", Language_id.to_string language_id);
          ("language_version", Language_version.to_string language_version);
          ("route_profile_id", Route_profile_id.to_string route_profile_id);
          ("cell_id", Cell_id.to_string cell_id);
          ("purpose", Purpose.to_string purpose);
          ("operation", Operation.to_string operation);
          ("specialization", normalized_specialization);
          ("route_profile_sha256", Sha256_hex.to_string route_profile_sha256) ]
      in
      let append_u64 buffer value =
        let value = Int64.of_int (String.length value) in
        for index = 0 to 7 do
          let shift = 56 - (8 * index) in
          let byte = Int64.logand (Int64.shift_right_logical value shift) 0xffL in
          Buffer.add_char buffer (Char.chr (Int64.to_int byte))
        done
      in
      let transcript =
        let buffer = Buffer.create 512 in
        Buffer.add_string buffer "cabol.family.receipt-identity/v1\000";
        List.iter
          (fun (name, value) -> append_u64 buffer name; Buffer.add_string buffer name;
            append_u64 buffer value; Buffer.add_string buffer value)
          fields_for_transcript;
        Bytes.of_string (Buffer.contents buffer)
      in
      let raw_sha256 =
        Option.get (Sha256_hex.of_string (Cabol_common.Sha256.hex_bytes raw))
      in
      let identity_sha256 =
        Option.get (Sha256_hex.of_string (Cabol_common.Sha256.hex_bytes transcript))
      in
      Ok { raw; identity; raw_sha256; transcript; identity_sha256 }

module Receipt_r1 = struct
  type nonrec error = error
  type nonrec error_code = error_code
  let error_code = error_code
  let error_path = error_path
  let error_message = error_message
  module Parsed = struct
    type t = parsed
    let identity value = value.identity
    let raw_bytes value = Bytes.copy value.raw
    let raw_sha256 value = value.raw_sha256
    let identity_transcript value = Bytes.copy value.transcript
    let identity_sha256 value = value.identity_sha256
  end
  type accepted = { accepted_identity : identity; accepted_authority : authority; accepted_raw_sha256 : Sha256_hex.t; accepted_identity_sha256 : Sha256_hex.t }
  module Accepted = struct
    type t = accepted
    let identity value = value.accepted_identity
    let authority value = value.accepted_authority
    let raw_sha256 value = value.accepted_raw_sha256
    let identity_sha256 value = value.accepted_identity_sha256
  end
  let parse_raw = parse_raw
  let authorize parsed =
    match Route_authority.lookup parsed.identity.route_profile_id with
    | None -> make_error Unknown_accepted_profile "$.route_profile_id" "no accepted route profile"
    | Some authority ->
        if Identity.equal parsed.identity (Route_authority.identity authority) then
          Ok { accepted_identity = parsed.identity; accepted_authority = authority;
               accepted_raw_sha256 = parsed.raw_sha256;
               accepted_identity_sha256 = parsed.identity_sha256 }
        else make_error Accepted_profile_mismatch "$" "receipt identity does not match accepted profile"
  let parse_accepted raw =
    match parse_raw raw with
    | Error error -> Error error
    | Ok parsed -> authorize parsed
end

module Artifact_receipt_r2_internal = struct
  type error_code =
    | Invalid_generation
    | Invalid_path
    | Empty_bytes
    | Length_mismatch
    | Digest_mismatch
    | Generation_mismatch
    | Diagnostic_code_mismatch
    | Diagnostic_span_mismatch
    | Invalid_source_path_mismatch
    | Source_path_mismatch
    | Artifact_path_mismatch
    | Optional_artifact_mismatch
    | Route_profile_mismatch

  type r2_error = { r2_code : error_code; r2_message : string }
  type error = r2_error

  let error_code error = error.r2_code
  let error_message error = error.r2_message

  let string_of_error_code = function
    | Invalid_generation -> "invalid-generation"
    | Invalid_path -> "invalid-path"
    | Empty_bytes -> "empty-bytes"
    | Length_mismatch -> "length-mismatch"
    | Digest_mismatch -> "digest-mismatch"
    | Generation_mismatch -> "generation-mismatch"
    | Diagnostic_code_mismatch -> "diagnostic-code-mismatch"
    | Diagnostic_span_mismatch -> "diagnostic-span-mismatch"
    | Invalid_source_path_mismatch -> "invalid-source-path-mismatch"
    | Source_path_mismatch -> "source-path-mismatch"
    | Artifact_path_mismatch -> "artifact-path-mismatch"
    | Optional_artifact_mismatch -> "optional-artifact-mismatch"
    | Route_profile_mismatch -> "route-profile-mismatch"

  let r2_error code message = Error { r2_code = code; r2_message = message }

  type generation = {
    generation_bytes : bytes;
    generation_sha256 : Sha256_hex.t;
  }

  module Generation = struct
    type t = generation

    let capture exact_bytes =
      let length = Bytes.length exact_bytes in
      if length = 0 || length > 65536 then
        r2_error Invalid_generation
          "generation evidence must contain 1..65536 exact bytes"
      else
        let copied = Bytes.copy exact_bytes in
        let digest =
          Option.get
            (Sha256_hex.of_string (Cabol_common.Sha256.hex_bytes copied))
        in
        Ok { generation_bytes = copied; generation_sha256 = digest }

    let exact_bytes value = Bytes.copy value.generation_bytes
    let sha256 value = value.generation_sha256
  end

  let same_generation left right =
    Sha256_hex.equal left.generation_sha256 right.generation_sha256
    && Bytes.equal left.generation_bytes right.generation_bytes

  let valid_logical_path value =
    let length = String.length value in
    let components = String.split_on_char '/' value in
    length > 0 && length <= 4096 && value.[0] <> '/'
    && value.[length - 1] <> '/'
    && not (String.contains value '\\')
    && not (String.contains value '\000')
    && String.for_all
         (fun character ->
           Char.code character >= 0x20 && Char.code character <> 0x7f)
         value
    && not
         (List.exists
            (fun component -> component = "" || component = "." || component = "..")
            components)

  type file_fact = {
    file_generation : generation;
    file_path : string;
    file_bytes : bytes;
    file_length : int;
    file_sha256 : Sha256_hex.t;
  }

  module File_fact = struct
    type t = file_fact

    let capture ~generation ~path ~bytes ~declared_length ~declared_sha256 =
      if not (valid_logical_path path) then
        r2_error Invalid_path "artifact paths must be canonical relative paths"
      else if Bytes.length bytes = 0 then
        r2_error Empty_bytes "R2 cannot bind an empty source or artifact"
      else if declared_length <> Bytes.length bytes then
        r2_error Length_mismatch "declared byte length does not match exact bytes"
      else
        let copied = Bytes.copy bytes in
        let actual =
          Option.get
            (Sha256_hex.of_string (Cabol_common.Sha256.hex_bytes copied))
        in
        if not (Sha256_hex.equal declared_sha256 actual) then
          r2_error Digest_mismatch "declared SHA-256 does not match exact bytes"
        else
          Ok
            { file_generation = generation; file_path = path; file_bytes = copied;
              file_length = declared_length; file_sha256 = actual }

    let generation value = value.file_generation
    let path value = value.file_path
    let bytes value = Bytes.copy value.file_bytes
    let length value = value.file_length
    let sha256 value = value.file_sha256
  end

  module Diagnostic_code = struct
    type t = string

    let valid_character character =
      (character >= 'a' && character <= 'z')
      || (character >= 'A' && character <= 'Z')
      || (character >= '0' && character <= '9')
      || character = '-' || character = '_' || character = '.'

    let alphanumeric character =
      (character >= 'a' && character <= 'z')
      || (character >= 'A' && character <= 'Z')
      || (character >= '0' && character <= '9')

    let of_string value =
      let length = String.length value in
      if length > 0 && length <= 64
         && alphanumeric value.[0] && alphanumeric value.[length - 1]
         && String.for_all valid_character value
      then Some value
      else None

    let to_string value = value
    let equal = String.equal
  end

  type span = {
    span_line_start : int;
    span_column_start : int;
    span_line_end : int;
    span_column_end : int;
  }

  module Span = struct
    type t = span

    let make ~line_start ~column_start ~line_end ~column_end =
      let bounded value = value > 0 && value <= 1_000_000_000 in
      if bounded line_start && bounded column_start && bounded line_end
         && bounded column_end
         && (line_start < line_end
             || (line_start = line_end && column_start <= column_end))
      then
        Some
          { span_line_start = line_start; span_column_start = column_start;
            span_line_end = line_end; span_column_end = column_end }
      else None

    let line_start value = value.span_line_start
    let column_start value = value.span_column_start
    let line_end value = value.span_line_end
    let column_end value = value.span_column_end
    let equal = ( = )
  end

  type invalid_source = {
    invalid_file : file_fact;
    invalid_code : Diagnostic_code.t;
    invalid_span : span;
  }

  module Invalid_source = struct
    type t = invalid_source

    let capture ~file ~expected_code ~expected_span ~observed_code
        ~observed_span =
      if not (Diagnostic_code.equal expected_code observed_code) then
        r2_error Diagnostic_code_mismatch
          "observed invalid-source diagnostic code does not match the expected code"
      else if not (Span.equal expected_span observed_span) then
        r2_error Diagnostic_span_mismatch
          "observed invalid-source diagnostic span does not match the expected span"
      else
        Ok
          { invalid_file = file; invalid_code = observed_code;
            invalid_span = observed_span }

    let file value = value.invalid_file
    let diagnostic_code value = value.invalid_code
    let diagnostic_span value = value.invalid_span
  end

  type optional_file = File_absent | File_present of file_fact

  module Optional_file = struct
    type state = Absent | Present
    type t = optional_file
    let absent = File_absent
    let present value = File_present value
    let state = function File_absent -> Absent | File_present _ -> Present
    let file = function File_absent -> None | File_present value -> Some value
  end

  type candidate = {
    candidate_generation : generation;
    candidate_source : file_fact;
    candidate_invalid_source : invalid_source;
    candidate_pretty_uplc : file_fact;
    candidate_compact_uplc : file_fact;
    candidate_source_map : file_fact;
    candidate_fingerprint : file_fact;
    candidate_blueprint : optional_file;
    candidate_group_sha256 : Sha256_hex.t;
  }

  let append_u64 buffer value =
    let value = Int64.of_int value in
    for index = 0 to 7 do
      let shift = 56 - (8 * index) in
      let byte = Int64.logand (Int64.shift_right_logical value shift) 0xffL in
      Buffer.add_char buffer (Char.chr (Int64.to_int byte))
    done

  let append_part buffer tag value =
    append_u64 buffer (String.length tag);
    Buffer.add_string buffer tag;
    append_u64 buffer (String.length value);
    Buffer.add_string buffer value

  let append_file buffer role file =
    append_part buffer (role ^ ".path") file.file_path;
    append_part buffer (role ^ ".length") (string_of_int file.file_length);
    append_part buffer (role ^ ".sha256")
      (Sha256_hex.to_string file.file_sha256)

  let group_digest generation source invalid_source pretty_uplc compact_uplc
      source_map fingerprint blueprint =
    let buffer = Buffer.create 2048 in
    Buffer.add_string buffer "cabol.family.artifact-group/v1\000";
    append_part buffer "generation.sha256"
      (Sha256_hex.to_string generation.generation_sha256);
    append_file buffer "source" source;
    append_file buffer "invalid-source" invalid_source.invalid_file;
    append_part buffer "invalid-source.diagnostic-code"
      (Diagnostic_code.to_string invalid_source.invalid_code);
    append_part buffer "invalid-source.line-start"
      (string_of_int invalid_source.invalid_span.span_line_start);
    append_part buffer "invalid-source.column-start"
      (string_of_int invalid_source.invalid_span.span_column_start);
    append_part buffer "invalid-source.line-end"
      (string_of_int invalid_source.invalid_span.span_line_end);
    append_part buffer "invalid-source.column-end"
      (string_of_int invalid_source.invalid_span.span_column_end);
    append_file buffer "pretty-uplc" pretty_uplc;
    append_file buffer "compact-uplc" compact_uplc;
    append_file buffer "source-map" source_map;
    append_file buffer "fingerprint" fingerprint;
    (match blueprint with
     | File_absent -> append_part buffer "blueprint.state" "absent"
     | File_present file ->
         append_part buffer "blueprint.state" "present";
         append_file buffer "blueprint" file);
    Option.get
      (Sha256_hex.of_string
         (Cabol_common.Sha256.hex_string (Buffer.contents buffer)))

  let candidate_files source invalid_source pretty_uplc compact_uplc source_map
      fingerprint blueprint =
    [ source; invalid_source.invalid_file; pretty_uplc; compact_uplc; source_map;
      fingerprint ]
    @ match blueprint with File_absent -> [] | File_present file -> [ file ]

  module Candidate = struct
    type t = candidate

    let create ~generation ~source ~invalid_source ~pretty_uplc ~compact_uplc
        ~source_map ~fingerprint ~blueprint =
      let files =
        candidate_files source invalid_source pretty_uplc compact_uplc source_map
          fingerprint blueprint
      in
      if
        not
          (List.for_all
             (fun file -> same_generation generation file.file_generation)
             files)
      then
        r2_error Generation_mismatch
          "every R2 fact must belong to the same captured generation"
      else if String.equal source.file_path invalid_source.invalid_file.file_path then
        r2_error Invalid_source_path_mismatch
          "valid and invalid source paths must be distinct"
      else
        let paths = List.map (fun file -> file.file_path) files in
        if List.length paths <> List.length (List.sort_uniq String.compare paths) then
          r2_error Artifact_path_mismatch
            "each R2 source and artifact role must own a distinct path"
        else
          let digest =
            group_digest generation source invalid_source pretty_uplc compact_uplc
              source_map fingerprint blueprint
          in
          Ok
            { candidate_generation = generation; candidate_source = source;
              candidate_invalid_source = invalid_source;
              candidate_pretty_uplc = pretty_uplc;
              candidate_compact_uplc = compact_uplc;
              candidate_source_map = source_map;
              candidate_fingerprint = fingerprint;
              candidate_blueprint = blueprint;
              candidate_group_sha256 = digest }
  end

  type r2_accepted = {
    r2_authority : authority;
    r2_candidate : candidate;
    r2_group_sha256 : Sha256_hex.t;
  }

  module Accepted = struct
    type t = r2_accepted
    let authority value = value.r2_authority
    let generation value = value.r2_candidate.candidate_generation
    let group_sha256 value = value.r2_group_sha256
    let source value = value.r2_candidate.candidate_source
    let invalid_source value = value.r2_candidate.candidate_invalid_source
    let pretty_uplc value = value.r2_candidate.candidate_pretty_uplc
    let compact_uplc value = value.r2_candidate.candidate_compact_uplc
    let source_map value = value.r2_candidate.candidate_source_map
    let fingerprint value = value.r2_candidate.candidate_fingerprint
    let blueprint value = value.r2_candidate.candidate_blueprint
  end

  let ends_with value suffix =
    let value_length = String.length value in
    let suffix_length = String.length suffix in
    suffix_length <= value_length
    && String.sub value (value_length - suffix_length) suffix_length = suffix

  let path_leaf path =
    match List.rev (String.split_on_char '/' path) with
    | leaf :: _ -> leaf
    | [] -> ""

  let exactly_required_cases authority =
    Route_profile_d1.case_classes authority
    = [| Route_profile_d1.Invalid; Route_profile_d1.Negative;
         Route_profile_d1.Positive |]

  let output_leaves authority =
    Route_profile_d1.Template.slots (Route_profile_d1.template authority)
    |> Array.to_list
    |> List.filter_map (fun slot ->
           match Route_profile_d1.Slot.direction slot,
                 Route_profile_d1.Slot.output_leaf slot with
           | Route_profile_d1.Output
               (Route_profile_d1.Artifact_output kind),
             Some leaf -> Some (kind, leaf)
           | _ -> None)

  let find_exact_output kind outputs =
    match List.filter (fun (candidate, _) -> candidate = kind) outputs with
    | [ (_, leaf) ] -> Some leaf
    | _ -> None

  let accepted_group_digest authority candidate =
    let identity = Route_authority.identity authority in
    let buffer = Buffer.create 1024 in
    Buffer.add_string buffer "cabol.family.accepted-artifact-group/v1\000";
    append_part buffer "language-id"
      (Language_id.to_string (Identity.language_id identity));
    append_part buffer "language-version"
      (Language_version.to_string (Identity.language_version identity));
    append_part buffer "route-profile-id"
      (Route_profile_id.to_string (Identity.route_profile_id identity));
    append_part buffer "cell-id" (Cell_id.to_string (Identity.cell_id identity));
    append_part buffer "purpose" (Purpose.to_string (Identity.purpose identity));
    append_part buffer "operation"
      (Operation.to_string (Identity.operation identity));
    (match Identity.specialization_id identity with
     | None -> append_part buffer "specialization" "none"
     | Some value ->
         append_part buffer "specialization"
           ("some:" ^ Specialization_id.to_string value));
    append_part buffer "route-profile-sha256"
      (Sha256_hex.to_string (Identity.route_profile_sha256 identity));
    append_part buffer "artifact-facts-sha256"
      (Sha256_hex.to_string candidate.candidate_group_sha256);
    Option.get
      (Sha256_hex.of_string
         (Cabol_common.Sha256.hex_string (Buffer.contents buffer)))

  let accept_authority authority candidate =
    let identity = Route_authority.identity authority in
    let suffix =
      Route_profile_d1.Source_suffix.to_string
        (Route_profile_d1.source_suffix authority)
    in
    let outputs = output_leaves authority in
    let allowed_kind = function
      | Route_profile_d1.Uplc | Route_profile_d1.Compact_uplc
      | Route_profile_d1.Source_map | Route_profile_d1.Fingerprint
      | Route_profile_d1.Blueprint -> true
      | Route_profile_d1.Flat | Route_profile_d1.Double_cbor -> false
    in
    let output_kinds_valid =
      List.length outputs
      = 4
        + (if find_exact_output Route_profile_d1.Blueprint outputs = None then 0
           else 1)
      && List.for_all (fun (kind, _) -> allowed_kind kind) outputs
      && List.for_all
           (fun kind -> Option.is_some (find_exact_output kind outputs))
           [ Route_profile_d1.Uplc; Route_profile_d1.Compact_uplc;
             Route_profile_d1.Source_map; Route_profile_d1.Fingerprint ]
    in
    if Operation.to_string (Identity.operation identity) <> "compile"
       || not (exactly_required_cases authority)
       || Route_profile_d1.publication authority
          <> Route_profile_d1.Atomic_outputs
       || not output_kinds_valid
    then
      r2_error Route_profile_mismatch
        "R2 requires an accepted compile profile with positive, negative, invalid, and atomic-output facts"
    else if not (ends_with candidate.candidate_source.file_path suffix) then
      r2_error Source_path_mismatch
        "source path does not match the accepted route source suffix"
    else if
      not
        (ends_with candidate.candidate_invalid_source.invalid_file.file_path
           suffix)
    then
      r2_error Invalid_source_path_mismatch
        "invalid-source path does not match the accepted route source suffix"
    else
      let required =
        [ Route_profile_d1.Uplc, candidate.candidate_pretty_uplc;
          Route_profile_d1.Compact_uplc, candidate.candidate_compact_uplc;
          Route_profile_d1.Source_map, candidate.candidate_source_map;
          Route_profile_d1.Fingerprint, candidate.candidate_fingerprint ]
      in
      let mandatory_paths_match =
        List.for_all
          (fun (kind, file) ->
            match find_exact_output kind outputs with
            | Some leaf -> String.equal leaf (path_leaf file.file_path)
            | None -> false)
          required
      in
      if not mandatory_paths_match then
        r2_error Artifact_path_mismatch
          "artifact roles and leaves do not match the accepted route profile"
      else
        let blueprint_leaf =
          find_exact_output Route_profile_d1.Blueprint outputs
        in
        let blueprint_matches =
          match blueprint_leaf, candidate.candidate_blueprint with
          | None, File_absent -> true
          | Some leaf, File_present file ->
              String.equal leaf (path_leaf file.file_path)
          | _ -> false
        in
        if not blueprint_matches then
          r2_error Optional_artifact_mismatch
            "blueprint absent/present state does not match the accepted route profile"
        else
          Ok
            { r2_authority = authority; r2_candidate = candidate;
              r2_group_sha256 = accepted_group_digest authority candidate }

  let accept accepted_r1 candidate =
    accept_authority (Receipt_r1.Accepted.authority accepted_r1) candidate
end

module Artifact_receipt_r2 = Artifact_receipt_r2_internal

module Retained_vector_r3_internal = struct
  module R2 = Artifact_receipt_r2

  type error_code =
    | Length_mismatch
    | Digest_mismatch
    | Payload_role_mismatch
    | Cross_vector_substitution
    | Generation_mismatch
    | Purpose_mismatch
    | Route_identity_mismatch
    | Tool_state_mismatch
    | Outcome_mismatch
    | Unsupported_evidence
    | Tool_unavailable_evidence
    | Execution_error_evidence
    | Infrastructure_error_evidence
    | Receipt_mismatch
    | Duplicate_vector
    | Missing_vector
    | Unexpected_vector
    | Expected_outcome_mismatch
    | Cardinality_unfrozen

  type r3_error = { r3_code : error_code; r3_message : string }
  type error = r3_error

  let error_code error = error.r3_code
  let error_message error = error.r3_message

  let string_of_error_code = function
    | Length_mismatch -> "length-mismatch"
    | Digest_mismatch -> "digest-mismatch"
    | Payload_role_mismatch -> "payload-role-mismatch"
    | Cross_vector_substitution -> "cross-vector-substitution"
    | Generation_mismatch -> "generation-mismatch"
    | Purpose_mismatch -> "purpose-mismatch"
    | Route_identity_mismatch -> "route-identity-mismatch"
    | Tool_state_mismatch -> "tool-state-mismatch"
    | Outcome_mismatch -> "outcome-mismatch"
    | Unsupported_evidence -> "unsupported-evidence"
    | Tool_unavailable_evidence -> "tool-unavailable-evidence"
    | Execution_error_evidence -> "execution-error-evidence"
    | Infrastructure_error_evidence -> "infrastructure-error-evidence"
    | Receipt_mismatch -> "receipt-mismatch"
    | Duplicate_vector -> "duplicate-vector"
    | Missing_vector -> "missing-vector"
    | Unexpected_vector -> "unexpected-vector"
    | Expected_outcome_mismatch -> "expected-outcome-mismatch"
    | Cardinality_unfrozen -> "cardinality-unfrozen"

  let r3_error code message = Error { r3_code = code; r3_message = message }

  let bounded_evidence_text maximum value =
    let length = String.length value in
    length > 0 && length <= maximum
    && String.for_all
         (fun character ->
           Char.code character >= 0x20 && Char.code character < 0x7f)
         value

  module Vector_id = struct
    type t = string
    let of_string value = if bounded_id value then Some value else None
    let to_string value = value
    let equal = String.equal
  end

  module Tool_name = struct
    type t = string
    let of_string value =
      if bounded_evidence_text 128 value then Some value else None
    let to_string value = value
    let equal = String.equal
  end

  module Tool_version = struct
    type t = string
    let of_string value =
      if bounded_evidence_text 256 value then Some value else None
    let to_string value = value
    let equal = String.equal
  end

  let same_generation left right =
    Sha256_hex.equal (R2.Generation.sha256 left) (R2.Generation.sha256 right)
    && Bytes.equal
         (R2.Generation.exact_bytes left)
         (R2.Generation.exact_bytes right)

  type exact_role = Retained_input | Script_context

  type exact_bytes = {
    exact_generation : R2.Generation.t;
    exact_vector_id : Vector_id.t;
    exact_role : exact_role;
    exact_bytes : bytes;
    exact_length : int;
    exact_sha256 : Sha256_hex.t;
  }

  module Exact_bytes = struct
    type t = exact_bytes

    let capture ~generation ~vector_id ~role ~bytes ~declared_length
        ~declared_sha256 =
      if declared_length <> Bytes.length bytes then
        r3_error Length_mismatch
          "declared retained byte length does not match the exact bytes"
      else
        let copied = Bytes.copy bytes in
        let actual =
          Option.get
            (Sha256_hex.of_string (Cabol_common.Sha256.hex_bytes copied))
        in
        if not (Sha256_hex.equal declared_sha256 actual) then
          r3_error Digest_mismatch
            "declared retained SHA-256 does not match the exact bytes"
        else
          Ok
            { exact_generation = generation; exact_vector_id = vector_id;
              exact_role = role; exact_bytes = copied;
              exact_length = declared_length; exact_sha256 = actual }

    let generation value = value.exact_generation
    let vector_id value = value.exact_vector_id
    let role value = value.exact_role
    let bytes value = Bytes.copy value.exact_bytes
    let length value = value.exact_length
    let sha256 value = value.exact_sha256
  end

  type support_state = Supported | Unsupported | Unavailable

  type tool = {
    tool_generation : R2.Generation.t;
    tool_vector_id : Vector_id.t;
    tool_name : Tool_name.t;
    tool_version : Tool_version.t option;
    tool_support : support_state;
  }

  module Tool = struct
    type t = tool

    let capture ~generation ~vector_id ~name ~version ~support =
      match support, version with
      | (Supported | Unsupported), Some _
      | Unavailable, None ->
          Ok
            { tool_generation = generation; tool_vector_id = vector_id;
              tool_name = name; tool_version = version;
              tool_support = support }
      | (Supported | Unsupported), None
      | Unavailable, Some _ ->
          r3_error Tool_state_mismatch
            "supported tools require a version and unavailable tools cannot claim one"

    let generation value = value.tool_generation
    let vector_id value = value.tool_vector_id
    let name value = value.tool_name
    let version value = value.tool_version
    let support value = value.tool_support
  end

  type expected_outcome = Accept | Reject

  type actual_outcome =
    | Actual_accept
    | Actual_reject
    | Actual_unsupported
    | Actual_tool_unavailable
    | Actual_execution_error
    | Actual_infrastructure_error

  let append_u64 buffer value =
    let value = Int64.of_int value in
    for index = 0 to 7 do
      let shift = 56 - (8 * index) in
      let byte = Int64.logand (Int64.shift_right_logical value shift) 0xffL in
      Buffer.add_char buffer (Char.chr (Int64.to_int byte))
    done

  let append_part buffer tag value =
    append_u64 buffer (String.length tag);
    Buffer.add_string buffer tag;
    append_u64 buffer (String.length value);
    Buffer.add_string buffer value

  let digest_buffer buffer =
    Option.get
      (Sha256_hex.of_string
         (Cabol_common.Sha256.hex_string (Buffer.contents buffer)))

  let expected_tag = function Accept -> "accept" | Reject -> "reject"

  let actual_tag = function
    | Actual_accept -> "accept"
    | Actual_reject -> "reject"
    | Actual_unsupported -> "unsupported"
    | Actual_tool_unavailable -> "tool-unavailable"
    | Actual_execution_error -> "execution-error"
    | Actual_infrastructure_error -> "infrastructure-error"

  let support_tag = function
    | Supported -> "supported"
    | Unsupported -> "unsupported"
    | Unavailable -> "unavailable"

  type vector = {
    vector_receipt : R2.Accepted.t;
    vector_id : Vector_id.t;
    vector_purpose : Purpose.t;
    vector_route_profile_id : Route_profile_id.t;
    vector_input : exact_bytes;
    vector_context : exact_bytes;
    vector_expected : expected_outcome;
    vector_actual : actual_outcome;
    vector_tool : tool;
    vector_sha256 : Sha256_hex.t;
  }

  let vector_digest receipt id purpose route_profile_id input context expected
      actual tool =
    let buffer = Buffer.create 1024 in
    Buffer.add_string buffer "cabol.family.retained-vector/v1\000";
    append_part buffer "artifact-group-sha256"
      (Sha256_hex.to_string (R2.Accepted.group_sha256 receipt));
    append_part buffer "vector-id" (Vector_id.to_string id);
    append_part buffer "purpose" (Purpose.to_string purpose);
    append_part buffer "route-profile-id"
      (Route_profile_id.to_string route_profile_id);
    append_part buffer "generation-sha256"
      (Sha256_hex.to_string
         (R2.Generation.sha256 (R2.Accepted.generation receipt)));
    append_part buffer "input-length" (string_of_int input.exact_length);
    append_part buffer "input-sha256"
      (Sha256_hex.to_string input.exact_sha256);
    append_part buffer "context-length" (string_of_int context.exact_length);
    append_part buffer "context-sha256"
      (Sha256_hex.to_string context.exact_sha256);
    append_part buffer "expected" (expected_tag expected);
    append_part buffer "actual" (actual_tag actual);
    append_part buffer "tool-name" (Tool_name.to_string tool.tool_name);
    append_part buffer "tool-version"
      (match tool.tool_version with
       | None -> "none"
       | Some value -> "some:" ^ Tool_version.to_string value);
    append_part buffer "tool-support" (support_tag tool.tool_support);
    digest_buffer buffer

  let tool_outcome_consistent support actual =
    match support, actual with
    | Supported,
      (Actual_accept | Actual_reject | Actual_execution_error
      | Actual_infrastructure_error)
    | Unsupported, Actual_unsupported
    | Unavailable, Actual_tool_unavailable -> true
    | _ -> false

  module Vector = struct
    type t = vector

    let seal receipt ~id ~purpose ~route_profile_id ~input ~context ~expected
        ~actual ~tool =
      let identity =
        Route_authority.identity (R2.Accepted.authority receipt)
      in
      let generation = R2.Accepted.generation receipt in
      if input.exact_role <> Retained_input
         || context.exact_role <> Script_context
      then
        r3_error Payload_role_mismatch
          "retained input and script context roles cannot be exchanged"
      else if
        not (Vector_id.equal id input.exact_vector_id)
        || not (Vector_id.equal id context.exact_vector_id)
        || not (Vector_id.equal id tool.tool_vector_id)
      then
        r3_error Cross_vector_substitution
          "every retained observation fact must belong to this vector ID"
      else if
        not (same_generation generation input.exact_generation)
        || not (same_generation generation context.exact_generation)
        || not (same_generation generation tool.tool_generation)
      then
        r3_error Generation_mismatch
          "every R3 fact must belong to the accepted R2 generation"
      else if not (Purpose.equal purpose (Identity.purpose identity)) then
        r3_error Purpose_mismatch
          "runtime purpose does not match the accepted R2 route identity"
      else if
        not
          (Route_profile_id.equal route_profile_id
             (Identity.route_profile_id identity))
      then
        r3_error Route_identity_mismatch
          "runtime route does not match the accepted R2 route identity"
      else if not (tool_outcome_consistent tool.tool_support actual) then
        r3_error Tool_state_mismatch
          "tool support state and actual outcome are inconsistent"
      else
        match actual with
        | Actual_unsupported ->
            r3_error Unsupported_evidence
              "unsupported execution is evidence failure, not rejection"
        | Actual_tool_unavailable ->
            r3_error Tool_unavailable_evidence
              "an unavailable tool cannot produce runtime verdict evidence"
        | Actual_execution_error ->
            r3_error Execution_error_evidence
              "execution error is neither acceptance nor rejection"
        | Actual_infrastructure_error ->
            r3_error Infrastructure_error_evidence
              "infrastructure error is neither acceptance nor rejection"
        | Actual_accept when expected <> Accept ->
            r3_error Outcome_mismatch
              "actual retained result does not match the expected verdict"
        | Actual_reject when expected <> Reject ->
            r3_error Outcome_mismatch
              "actual retained result does not match the expected verdict"
        | Actual_accept | Actual_reject ->
            let digest =
              vector_digest receipt id purpose route_profile_id input context
                expected actual tool
            in
            Ok
              { vector_receipt = receipt; vector_id = id;
                vector_purpose = purpose;
                vector_route_profile_id = route_profile_id;
                vector_input = input; vector_context = context;
                vector_expected = expected; vector_actual = actual;
                vector_tool = tool; vector_sha256 = digest }

    let artifact_receipt value = value.vector_receipt
    let id value = value.vector_id
    let purpose value = value.vector_purpose
    let route_profile_id value = value.vector_route_profile_id
    let input value = value.vector_input
    let context value = value.vector_context
    let expected value = value.vector_expected
    let actual value = value.vector_actual
    let tool value = value.vector_tool
    let sha256 value = value.vector_sha256
  end

  let same_receipt expected actual =
    let expected_identity =
      Route_authority.identity (R2.Accepted.authority expected)
    in
    let actual_identity =
      Route_authority.identity (R2.Accepted.authority actual)
    in
    Identity.equal expected_identity actual_identity
    && Sha256_hex.equal
         (R2.Accepted.group_sha256 expected)
         (R2.Accepted.group_sha256 actual)
    && same_generation
         (R2.Accepted.generation expected)
         (R2.Accepted.generation actual)

  (* R3-FROZEN-VECTORS-GENERATED-BEGIN *)
  let generated_required_vectors =
    [|
      ("fc00", "always-accept",
       [|
         ("fc00-accept", Accept);
         ("fc00-datum-arbitrary", Accept);
         ("fc00-redeemer-arbitrary", Accept);
         ("abi-always-accept-wrong-known-purpose", Reject);
         ("abi-always-accept-unknown-scriptinfo-tag", Reject);
         ("abi-always-accept-short-scriptinfo-fields", Reject);
         ("abi-always-accept-long-scriptinfo-fields", Reject);
         ("abi-always-accept-malformed-outer-scriptcontext", Reject);
         ("abi-always-accept-malformed-consumed-txinfo-or-scriptinfo-field", Reject);
       |]);
      ("fc01", "claim",
       [|
         ("fc01-claim-accept", Accept);
         ("fc01-claim-early", Reject);
         ("fc01-claim-missing-beneficiary", Reject);
         ("fc01-claim-wrong-signer", Reject);
         ("fc01-claim-payment-noninterference", Accept);
         ("abi-vesting-claim-wrong-known-purpose", Reject);
         ("abi-vesting-claim-unknown-scriptinfo-tag", Reject);
         ("abi-vesting-claim-short-scriptinfo-fields", Reject);
         ("abi-vesting-claim-long-scriptinfo-fields", Reject);
         ("abi-vesting-claim-malformed-outer-scriptcontext", Reject);
         ("abi-vesting-claim-malformed-consumed-txinfo-or-scriptinfo-field", Reject);
       |]);
      ("fc01", "port",
       [|
         ("fc01-claim-accept", Accept);
         ("fc01-claim-early", Reject);
         ("fc01-claim-missing-beneficiary", Reject);
         ("fc01-claim-wrong-signer", Reject);
         ("fc01-claim-payment-noninterference", Accept);
         ("abi-vesting-claim-wrong-known-purpose", Reject);
         ("abi-vesting-claim-unknown-scriptinfo-tag", Reject);
         ("abi-vesting-claim-short-scriptinfo-fields", Reject);
         ("abi-vesting-claim-long-scriptinfo-fields", Reject);
         ("abi-vesting-claim-malformed-outer-scriptcontext", Reject);
         ("abi-vesting-claim-malformed-consumed-txinfo-or-scriptinfo-field", Reject);
       |]);
      ("fc01", "refund",
       [|
         ("fc01-refund-accept", Accept);
         ("fc01-refund-wrong-custodian", Reject);
         ("fc01-refund-missing-custodian", Reject);
         ("fc01-refund-time-noninterference", Accept);
         ("fc01-refund-payment-noninterference", Accept);
         ("abi-vesting-refund-wrong-known-purpose", Reject);
         ("abi-vesting-refund-unknown-scriptinfo-tag", Reject);
         ("abi-vesting-refund-short-scriptinfo-fields", Reject);
         ("abi-vesting-refund-long-scriptinfo-fields", Reject);
         ("abi-vesting-refund-malformed-outer-scriptcontext", Reject);
         ("abi-vesting-refund-malformed-consumed-txinfo-or-scriptinfo-field", Reject);
       |]);
      ("fc02", "hello-owner",
       [|
         ("fc02-accept", Accept);
         ("fc02-message-missing-bang", Reject);
         ("fc02-message-extra-nul", Reject);
         ("fc02-message-wrong", Reject);
         ("fc02-redeemer-wrong-data-shape", Reject);
         ("fc02-owner-signer", Reject);
         ("fc02-output-noninterference", Accept);
         ("fc02-unused-context-noninterference", Accept);
         ("abi-hello-owner-wrong-known-purpose", Reject);
         ("abi-hello-owner-unknown-scriptinfo-tag", Reject);
         ("abi-hello-owner-short-scriptinfo-fields", Reject);
         ("abi-hello-owner-long-scriptinfo-fields", Reject);
         ("abi-hello-owner-malformed-outer-scriptcontext", Reject);
         ("abi-hello-owner-malformed-consumed-txinfo-or-scriptinfo-field", Reject);
       |]);
      ("fc03", "multisig-threshold",
       [|
         ("fc03-accept", Accept);
         ("fc03-a1-a1-a2-accept", Accept);
         ("fc03-a1-a2-other-accept", Accept);
         ("fc03-a1-a1-reject", Reject);
         ("fc03-a1-other-reject", Reject);
         ("fc03-one-reject", Reject);
         ("fc03-none-reject", Reject);
         ("fc03-more-than-eight-reject", Reject);
         ("abi-multisig-threshold-wrong-known-purpose", Reject);
         ("abi-multisig-threshold-unknown-scriptinfo-tag", Reject);
         ("abi-multisig-threshold-short-scriptinfo-fields", Reject);
         ("abi-multisig-threshold-long-scriptinfo-fields", Reject);
         ("abi-multisig-threshold-malformed-outer-scriptcontext", Reject);
         ("abi-multisig-threshold-malformed-consumed-txinfo-or-scriptinfo-field", Reject);
       |]);
      ("fc04", "nft-mint-one-shot",
       [|
         ("fc04-accept", Accept);
         ("fc04-missing-authority", Reject);
         ("fc04-duplicate-authority", Reject);
         ("fc04-wrong-authority", Reject);
         ("fc04-mint-missing", Reject);
         ("fc04-mint-current-zero", Reject);
         ("fc04-mint-current-extra-zero", Reject);
         ("fc04-mint-alternate-token-accept", Accept);
         ("fc04-mint-unrelated-policy-accept", Accept);
         ("fc04-mint-wrong-policy", Reject);
         ("fc04-mint-negative", Reject);
         ("fc04-input-noninterference", Accept);
         ("abi-nft-mint-one-shot-wrong-known-purpose", Reject);
         ("abi-nft-mint-one-shot-unknown-scriptinfo-tag", Reject);
         ("abi-nft-mint-one-shot-short-scriptinfo-fields", Reject);
         ("abi-nft-mint-one-shot-long-scriptinfo-fields", Reject);
         ("abi-nft-mint-one-shot-malformed-outer-scriptcontext", Reject);
         ("abi-nft-mint-one-shot-malformed-consumed-txinfo-or-scriptinfo-field", Reject);
       |]);
      ("fc05", "vault-claim-cancel",
       [|
         ("fc05-claim-accept", Accept);
         ("fc05-claim-wrong-signer", Reject);
         ("fc05-claim-early", Reject);
         ("fc05-claim-underpayment", Reject);
         ("fc05-cancel-accept", Accept);
         ("fc05-cancel-wrong-custodian", Reject);
         ("fc05-unknown", Reject);
         ("fc05-claim-wrong-arity", Reject);
         ("fc05-cancel-wrong-arity", Reject);
         ("fc05-claim-fee-noninterference", Accept);
         ("fc05-cancel-fee-noninterference", Accept);
         ("fc05-cancel-payment-noninterference", Accept);
         ("fc05-cancel-time-noninterference", Accept);
         ("abi-vault-claim-cancel-wrong-known-purpose", Reject);
         ("abi-vault-claim-cancel-unknown-scriptinfo-tag", Reject);
         ("abi-vault-claim-cancel-short-scriptinfo-fields", Reject);
         ("abi-vault-claim-cancel-long-scriptinfo-fields", Reject);
         ("abi-vault-claim-cancel-malformed-outer-scriptcontext", Reject);
         ("abi-vault-claim-cancel-malformed-consumed-txinfo-or-scriptinfo-field", Reject);
       |]);
      ("fc06", "htlc-hashlock",
       [|
         ("fc06-claim-accept", Accept);
         ("fc06-unknown-action", Reject);
         ("fc06-wrong-preimage", Reject);
         ("fc06-empty-preimage", Reject);
         ("fc06-wrong-hash", Reject);
         ("fc06-missing-buyer", Reject);
         ("fc06-wrong-buyer", Reject);
         ("fc06-datum-wrong-arity", Reject);
         ("fc06-claim-redeemer-wrong-arity", Reject);
         ("fc06-refund-accept", Accept);
         ("fc06-refund-lower-equal", Reject);
         ("fc06-refund-lower-minus-one", Reject);
         ("fc06-refund-missing-seller", Reject);
         ("fc06-refund-wrong-seller", Reject);
         ("fc06-refund-buyer-noninterference", Accept);
         ("fc06-refund-hashlock-noninterference", Accept);
         ("fc06-refund-redeemer-wrong-arity", Reject);
         ("abi-htlc-hashlock-wrong-known-purpose", Reject);
         ("abi-htlc-hashlock-unknown-scriptinfo-tag", Reject);
         ("abi-htlc-hashlock-short-scriptinfo-fields", Reject);
         ("abi-htlc-hashlock-long-scriptinfo-fields", Reject);
         ("abi-htlc-hashlock-malformed-outer-scriptcontext", Reject);
         ("abi-htlc-hashlock-malformed-consumed-txinfo-or-scriptinfo-field", Reject);
       |]);
      ("fc07", "gift-simple",
       [|
         ("fc07-accept", Accept);
         ("fc07-wrong-beneficiary", Reject);
         ("fc07-wrong-signer", Reject);
         ("fc07-missing-signer", Reject);
         ("fc07-wrong-redeemer", Accept);
         ("fc07-unrelated-txid-noninterference", Accept);
         ("abi-gift-simple-wrong-known-purpose", Reject);
         ("abi-gift-simple-unknown-scriptinfo-tag", Reject);
         ("abi-gift-simple-short-scriptinfo-fields", Reject);
         ("abi-gift-simple-long-scriptinfo-fields", Reject);
         ("abi-gift-simple-malformed-outer-scriptcontext", Reject);
         ("abi-gift-simple-malformed-consumed-txinfo-or-scriptinfo-field", Reject);
       |]);
    |]
  (* R3-FROZEN-VECTORS-GENERATED-END *)

  let registered_spec identity =
    let profile_id = Identity.route_profile_id identity in
    match Route_authority.lookup profile_id with
    | Some authority
      when Identity.equal identity (Route_authority.identity authority) ->
        Family_production_registry_internal.specs
        |> List.find_opt
             (fun (spec : Family_production_registry_internal.spec) ->
               Route_profile_id.to_string profile_id
               = Family_production_registry_internal.route_id spec)
    | Some _ | None -> None

  let required_vectors identity =
    if Cell_id.to_string (Identity.cell_id identity) = "native-showcase" then
      Some [ "native-positive", Accept; "native-negative", Reject ]
    else
      match registered_spec identity with
      | None -> None
      | Some spec ->
          Array.find_opt
            (fun (cell, variant, _) ->
              cell = spec.cell && variant = spec.variant)
            generated_required_vectors
          |> Option.map (fun (_, _, vectors) -> Array.to_list vectors)

  let required_purpose cell_id =
    Family_production_registry_internal.purpose
      ~cell_id:(Cell_id.to_string cell_id)

  type complete_set = {
    complete_receipt : R2.Accepted.t;
    complete_vectors : vector array;
    complete_sha256 : Sha256_hex.t;
  }

  let complete_digest receipt vectors =
    let buffer = Buffer.create 1024 in
    Buffer.add_string buffer "cabol.family.retained-vector-set/v1\000";
    append_part buffer "artifact-group-sha256"
      (Sha256_hex.to_string (R2.Accepted.group_sha256 receipt));
    vectors
    |> Array.to_list
    |> List.sort (fun left right ->
           String.compare
             (Vector_id.to_string left.vector_id)
             (Vector_id.to_string right.vector_id))
    |> List.iter (fun vector ->
           append_part buffer "vector-id"
             (Vector_id.to_string vector.vector_id);
           append_part buffer "vector-sha256"
             (Sha256_hex.to_string vector.vector_sha256));
    digest_buffer buffer

  module Complete_set = struct
    type t = complete_set

    let seal receipt vectors =
      let identity =
        Route_authority.identity (R2.Accepted.authority receipt)
      in
      let required_purpose_matches =
        match required_purpose (Identity.cell_id identity) with
        | None -> true
        | Some expected -> Purpose.equal expected (Identity.purpose identity)
      in
      if not required_purpose_matches then
        let expected =
          required_purpose (Identity.cell_id identity)
          |> Option.map Purpose.to_string
          |> Option.value ~default:"the registered"
        in
        r3_error Purpose_mismatch
          ("the frozen common vector set requires " ^ expected ^ " purpose")
      else
        match required_vectors identity with
        | None ->
            r3_error Cardinality_unfrozen
              "this route identity has no frozen exact runtime-vector authority"
        | Some required ->
            if
              not
                (Array.for_all
                   (fun vector -> same_receipt receipt vector.vector_receipt)
                   vectors)
          then
            r3_error Receipt_mismatch
              "every vector must refer to this exact accepted R2 receipt"
          else
            let ids =
              Array.to_list vectors
              |> List.map (fun vector -> Vector_id.to_string vector.vector_id)
            in
            if List.length ids <> List.length (List.sort_uniq String.compare ids)
            then
              r3_error Duplicate_vector
                "a complete retained-vector set cannot contain duplicate IDs"
            else if Array.length vectors < List.length required then
              r3_error Missing_vector
                "the retained-vector set omits a required frozen vector"
            else
              let expected id = List.assoc_opt id required in
              match
                Array.find_opt
                  (fun vector ->
                    Option.is_none
                      (expected (Vector_id.to_string vector.vector_id)))
                  vectors
              with
              | Some _ ->
                  r3_error Unexpected_vector
                    "the retained-vector set contains an unfrozen or lent vector"
              | None when Array.length vectors > List.length required ->
                  r3_error Unexpected_vector
                    "the retained-vector set contains too many vectors"
              | None ->
                  (match
                     Array.find_opt
                       (fun vector ->
                         match expected (Vector_id.to_string vector.vector_id) with
                         | Some outcome -> outcome <> vector.vector_expected
                         | None -> false)
                       vectors
                   with
                   | Some _ ->
                       r3_error Expected_outcome_mismatch
                         "a frozen vector ID has the wrong expected verdict"
                   | None ->
                       let copied = Array.copy vectors in
                       Ok
                         { complete_receipt = receipt;
                           complete_vectors = copied;
                           complete_sha256 = complete_digest receipt copied })

    let artifact_receipt value = value.complete_receipt
    let vectors value = Array.copy value.complete_vectors
    let sha256 value = value.complete_sha256
  end
end

module Retained_vector_r3 = Retained_vector_r3_internal

module Cost_serialization_r4_internal = struct
  module R2 = Artifact_receipt_r2
  module R3 = Retained_vector_r3

  type error_code =
    | Empty_bytes
    | Length_mismatch
    | Digest_mismatch
    | Serialization_role_mismatch
    | Cross_vector_substitution
    | Generation_mismatch
    | Tool_state_mismatch
    | Cost_state_mismatch
    | Serialization_state_mismatch
    | Receipt_mismatch

  type r4_error = { r4_code : error_code; r4_message : string }
  type error = r4_error

  let error_code error = error.r4_code
  let error_message error = error.r4_message

  let string_of_error_code = function
    | Empty_bytes -> "empty-bytes"
    | Length_mismatch -> "length-mismatch"
    | Digest_mismatch -> "digest-mismatch"
    | Serialization_role_mismatch -> "serialization-role-mismatch"
    | Cross_vector_substitution -> "cross-vector-substitution"
    | Generation_mismatch -> "generation-mismatch"
    | Tool_state_mismatch -> "tool-state-mismatch"
    | Cost_state_mismatch -> "cost-state-mismatch"
    | Serialization_state_mismatch -> "serialization-state-mismatch"
    | Receipt_mismatch -> "receipt-mismatch"

  let r4_error code message = Error { r4_code = code; r4_message = message }

  let bounded_evidence_text maximum value =
    let length = String.length value in
    length > 0 && length <= maximum
    && String.for_all
         (fun character ->
           Char.code character >= 0x20 && Char.code character < 0x7f)
         value

  module Natural = struct
    type t = string

    let of_string value =
      let length = String.length value in
      if length = 0
         || (length > 1 && Char.equal value.[0] '0')
         || not
              (String.for_all
                 (fun character -> character >= '0' && character <= '9')
                 value)
      then None
      else Some value

    let to_string value = value
    let equal = String.equal
  end

  module Ledger_era = struct
    type t = string
    let of_string value =
      if bounded_evidence_text 128 value then Some value else None
    let to_string value = value
    let equal = String.equal
  end

  module Reason = struct
    type t = string
    let of_string value =
      if bounded_evidence_text 512 value then Some value else None
    let to_string value = value
    let equal = String.equal
  end

  let same_generation left right =
    Sha256_hex.equal (R2.Generation.sha256 left) (R2.Generation.sha256 right)
    && Bytes.equal
         (R2.Generation.exact_bytes left)
         (R2.Generation.exact_bytes right)

  let vector_generation vector =
    R2.Accepted.generation (R3.Vector.artifact_receipt vector)

  type tool_state = Available | Unsupported | Tool_unavailable

  type tool = {
    tool_generation : R2.Generation.t;
    tool_vector_id : R3.Vector_id.t;
    tool_vector_sha256 : Sha256_hex.t;
    tool_name : R3.Tool_name.t;
    tool_version : R3.Tool_version.t option;
    tool_state : tool_state;
  }

  module Tool = struct
    type t = tool

    let capture vector ~name ~version ~state =
      match state, version with
      | (Available | Unsupported), Some _
      | Tool_unavailable, None ->
          Ok
            { tool_generation = vector_generation vector;
              tool_vector_id = R3.Vector.id vector;
              tool_vector_sha256 = R3.Vector.sha256 vector;
              tool_name = name; tool_version = version; tool_state = state }
      | (Available | Unsupported), None
      | Tool_unavailable, Some _ ->
          r4_error Tool_state_mismatch
            "available or unsupported tools require a version, while an unavailable tool cannot claim one"

    let generation value = value.tool_generation
    let vector_id value = value.tool_vector_id
    let vector_sha256 value = value.tool_vector_sha256
    let name value = value.tool_name
    let version value = value.tool_version
    let state value = value.tool_state
  end

  let check_binding vector generation vector_id vector_sha256 =
    if not (same_generation (vector_generation vector) generation) then
      r4_error Generation_mismatch
        "the R4 fact belongs to a different R2 generation"
    else if not (R3.Vector_id.equal (R3.Vector.id vector) vector_id) then
      r4_error Cross_vector_substitution
        "the R4 fact belongs to a different retained vector ID"
    else if not (Sha256_hex.equal (R3.Vector.sha256 vector) vector_sha256) then
      r4_error Receipt_mismatch
        "the R4 fact belongs to a different accepted R3 vector receipt"
    else Ok ()

  let check_tool vector tool =
    check_binding vector tool.tool_generation tool.tool_vector_id
      tool.tool_vector_sha256

  type cost_state = Measured | Uncosted | Cost_unavailable

  type cost = {
    cost_generation : R2.Generation.t;
    cost_vector_id : R3.Vector_id.t;
    cost_vector_sha256 : Sha256_hex.t;
    cost_state : cost_state;
    cost_cpu : Natural.t option;
    cost_memory : Natural.t option;
    cost_ledger_era : Ledger_era.t option;
    cost_model_sha256 : Sha256_hex.t option;
    cost_reason : Reason.t option;
    cost_tool : tool;
  }

  module Cost = struct
    type t = cost

    let capture vector ~state ~cpu ~memory ~ledger_era ~cost_model_sha256
        ~reason ~tool =
      match check_tool vector tool with
      | Error error -> Error error
      | Ok () ->
          let valid_state =
            match state, cpu, memory, ledger_era, cost_model_sha256, reason,
                  tool.tool_state with
            | Measured, Some _, Some _, Some _, Some _, None, Available -> true
            | Uncosted, None, None, None, None, Some _, Available -> true
            | Cost_unavailable, None, None, None, None, Some _,
              (Unsupported | Tool_unavailable) -> true
            | _ -> false
          in
          if not valid_state then
            r4_error Cost_state_mismatch
              "measured cost requires exact units and pinned cost-model provenance without a reason; uncosted and unavailable states require a nonempty reason and cannot claim units"
          else
            Ok
              { cost_generation = vector_generation vector;
                cost_vector_id = R3.Vector.id vector;
                cost_vector_sha256 = R3.Vector.sha256 vector;
                cost_state = state; cost_cpu = cpu; cost_memory = memory;
                cost_ledger_era = ledger_era;
                cost_model_sha256; cost_reason = reason; cost_tool = tool }

    let generation value = value.cost_generation
    let vector_id value = value.cost_vector_id
    let vector_sha256 value = value.cost_vector_sha256
    let state value = value.cost_state
    let cpu value = value.cost_cpu
    let memory value = value.cost_memory
    let ledger_era value = value.cost_ledger_era
    let cost_model_sha256 value = value.cost_model_sha256
    let reason value = value.cost_reason
    let tool value = value.cost_tool
  end

  type serialization_role = Raw_flat | Validated_flat | Double_cbor
  type serialization_state = Observed | Serialization_unavailable

  type serialization = {
    serialization_generation : R2.Generation.t;
    serialization_vector_id : R3.Vector_id.t;
    serialization_vector_sha256 : Sha256_hex.t;
    serialization_role : serialization_role;
    serialization_state : serialization_state;
    serialization_bytes : bytes option;
    serialization_length : int option;
    serialization_sha256 : Sha256_hex.t option;
    serialization_reason : Reason.t option;
    serialization_tool : tool;
  }

  module Serialization = struct
    type t = serialization

    let capture vector ~role ~state ~bytes ~declared_length ~declared_sha256
        ~reason ~tool =
      match check_tool vector tool with
      | Error error -> Error error
      | Ok () ->
          match state, bytes, declared_length, declared_sha256, reason with
          | Serialization_unavailable, None, None, None, Some _ ->
              Ok
                { serialization_generation = vector_generation vector;
                  serialization_vector_id = R3.Vector.id vector;
                  serialization_vector_sha256 = R3.Vector.sha256 vector;
                  serialization_role = role; serialization_state = state;
                  serialization_bytes = None; serialization_length = None;
                  serialization_sha256 = None;
                  serialization_reason = reason; serialization_tool = tool }
          | Observed, Some bytes, Some declared_length, Some declared_sha256,
            None ->
              if tool.tool_state <> Available then
                r4_error Tool_state_mismatch
                  "observed serialization bytes require an available versioned tool"
              else if Bytes.length bytes = 0 then
                r4_error Empty_bytes
                  "observed serialization bytes cannot be empty"
              else if declared_length <> Bytes.length bytes then
                r4_error Length_mismatch
                  "declared serialization length does not match the exact bytes"
              else
                let copied = Bytes.copy bytes in
                let actual =
                  Option.get
                    (Sha256_hex.of_string
                       (Cabol_common.Sha256.hex_bytes copied))
                in
                if not (Sha256_hex.equal declared_sha256 actual) then
                  r4_error Digest_mismatch
                    "declared serialization SHA-256 does not match the exact bytes"
                else
                  Ok
                    { serialization_generation = vector_generation vector;
                      serialization_vector_id = R3.Vector.id vector;
                      serialization_vector_sha256 = R3.Vector.sha256 vector;
                      serialization_role = role; serialization_state = state;
                      serialization_bytes = Some copied;
                      serialization_length = Some declared_length;
                      serialization_sha256 = Some actual;
                      serialization_reason = None;
                      serialization_tool = tool }
          | _ ->
              r4_error Serialization_state_mismatch
                "observed serialization requires exact bytes, length, and digest without a reason; unavailable serialization requires a nonempty reason and cannot claim bytes"

    let generation value = value.serialization_generation
    let vector_id value = value.serialization_vector_id
    let vector_sha256 value = value.serialization_vector_sha256
    let role value = value.serialization_role
    let state value = value.serialization_state
    let bytes value = Option.map Bytes.copy value.serialization_bytes
    let length value = value.serialization_length
    let sha256 value = value.serialization_sha256
    let reason value = value.serialization_reason
    let tool value = value.serialization_tool
  end

  let append_u64 buffer value =
    let value = Int64.of_int value in
    for index = 0 to 7 do
      let shift = 56 - (8 * index) in
      let byte = Int64.logand (Int64.shift_right_logical value shift) 0xffL in
      Buffer.add_char buffer (Char.chr (Int64.to_int byte))
    done

  let append_part buffer tag value =
    append_u64 buffer (String.length tag);
    Buffer.add_string buffer tag;
    append_u64 buffer (String.length value);
    Buffer.add_string buffer value

  let digest_buffer buffer =
    Option.get
      (Sha256_hex.of_string
         (Cabol_common.Sha256.hex_string (Buffer.contents buffer)))

  let option_text render = function
    | None -> "none"
    | Some value -> "some:" ^ render value

  let tool_state_tag = function
    | Available -> "available"
    | Unsupported -> "unsupported"
    | Tool_unavailable -> "unavailable"

  let append_tool buffer prefix tool =
    append_part buffer (prefix ^ "-name")
      (R3.Tool_name.to_string tool.tool_name);
    append_part buffer (prefix ^ "-version")
      (option_text R3.Tool_version.to_string tool.tool_version);
    append_part buffer (prefix ^ "-state")
      (tool_state_tag tool.tool_state)

  let serialization_role_tag = function
    | Raw_flat -> "raw-flat"
    | Validated_flat -> "validated-flat"
    | Double_cbor -> "double-cbor"

  let append_serialization buffer value =
    let prefix = serialization_role_tag value.serialization_role in
    let state =
      match value.serialization_state with
      | Observed -> "observed"
      | Serialization_unavailable -> "unavailable"
    in
    append_part buffer (prefix ^ "-state") state;
    append_part buffer (prefix ^ "-length")
      (option_text string_of_int value.serialization_length);
    append_part buffer (prefix ^ "-sha256")
      (option_text Sha256_hex.to_string value.serialization_sha256);
    append_part buffer (prefix ^ "-reason")
      (option_text Reason.to_string value.serialization_reason);
    append_tool buffer (prefix ^ "-tool") value.serialization_tool

  let receipt_digest vector cost raw_flat validated_flat double_cbor =
    let buffer = Buffer.create 1024 in
    Buffer.add_string buffer "cabol.family.cost-serialization/v1\000";
    append_part buffer "retained-vector-sha256"
      (Sha256_hex.to_string (R3.Vector.sha256 vector));
    append_part buffer "cost-state"
      (match cost.cost_state with
       | Measured -> "measured"
       | Uncosted -> "uncosted"
       | Cost_unavailable -> "unavailable");
    append_part buffer "cost-cpu"
      (option_text Natural.to_string cost.cost_cpu);
    append_part buffer "cost-memory"
      (option_text Natural.to_string cost.cost_memory);
    append_part buffer "cost-ledger-era"
      (option_text Ledger_era.to_string cost.cost_ledger_era);
    append_part buffer "cost-model-sha256"
      (option_text Sha256_hex.to_string cost.cost_model_sha256);
    append_part buffer "cost-reason"
      (option_text Reason.to_string cost.cost_reason);
    append_tool buffer "cost-tool" cost.cost_tool;
    append_serialization buffer raw_flat;
    append_serialization buffer validated_flat;
    append_serialization buffer double_cbor;
    digest_buffer buffer

  type accepted = {
    accepted_vector : R3.Vector.t;
    accepted_cost : cost;
    accepted_raw_flat : serialization;
    accepted_validated_flat : serialization;
    accepted_double_cbor : serialization;
    accepted_sha256 : Sha256_hex.t;
  }

  module Accepted = struct
    type t = accepted

    let seal vector ~cost ~raw_flat ~validated_flat ~double_cbor =
      let check_fact generation vector_id vector_sha256 =
        check_binding vector generation vector_id vector_sha256
      in
      match
        check_fact cost.cost_generation cost.cost_vector_id
          cost.cost_vector_sha256
      with
      | Error error -> Error error
      | Ok () ->
          let serializations = [ raw_flat; validated_flat; double_cbor ] in
          let rec check_serializations = function
            | [] -> Ok ()
            | value :: rest ->
                (match
                   check_fact value.serialization_generation
                     value.serialization_vector_id
                     value.serialization_vector_sha256
                 with
                 | Error error -> Error error
                 | Ok () -> check_serializations rest)
          in
          (match check_serializations serializations with
           | Error error -> Error error
           | Ok () ->
               if raw_flat.serialization_role <> Raw_flat
                  || validated_flat.serialization_role <> Validated_flat
                  || double_cbor.serialization_role <> Double_cbor
               then
                 r4_error Serialization_role_mismatch
                   "raw Flat, validated Flat, and double-CBOR roles cannot be exchanged or conflated"
               else
                 let digest =
                   receipt_digest vector cost raw_flat validated_flat
                     double_cbor
                 in
                 Ok
                   { accepted_vector = vector; accepted_cost = cost;
                     accepted_raw_flat = raw_flat;
                     accepted_validated_flat = validated_flat;
                     accepted_double_cbor = double_cbor;
                     accepted_sha256 = digest })

    let vector value = value.accepted_vector
    let cost value = value.accepted_cost
    let raw_flat value = value.accepted_raw_flat
    let validated_flat value = value.accepted_validated_flat
    let double_cbor value = value.accepted_double_cbor
    let sha256 value = value.accepted_sha256
  end
end

module Cost_serialization_r4 = Cost_serialization_r4_internal

module Publication_input_d3_internal = struct
  module R2 = Artifact_receipt_r2
  module R3 = Retained_vector_r3
  module R4 = Cost_serialization_r4

  type error_code =
    | Receipt_mismatch
    | Generation_mismatch
    | Missing_r4_fact
    | Duplicate_r4_fact
    | Unexpected_r4_fact
    | Vector_receipt_mismatch

  type d3_input_error = {
    d3_input_code : error_code;
    d3_input_message : string;
  }

  type error = d3_input_error

  let error_code error = error.d3_input_code
  let error_message error = error.d3_input_message

  let string_of_error_code = function
    | Receipt_mismatch -> "receipt-mismatch"
    | Generation_mismatch -> "generation-mismatch"
    | Missing_r4_fact -> "missing-r4-fact"
    | Duplicate_r4_fact -> "duplicate-r4-fact"
    | Unexpected_r4_fact -> "unexpected-r4-fact"
    | Vector_receipt_mismatch -> "vector-receipt-mismatch"

  let d3_input_error code message =
    Error { d3_input_code = code; d3_input_message = message }

  let same_generation left right =
    Sha256_hex.equal (R2.Generation.sha256 left) (R2.Generation.sha256 right)
    && Bytes.equal
         (R2.Generation.exact_bytes left)
         (R2.Generation.exact_bytes right)

  let same_receipt left right =
    Identity.equal
      (Route_authority.identity (R2.Accepted.authority left))
      (Route_authority.identity (R2.Accepted.authority right))
    && Sha256_hex.equal
         (R2.Accepted.group_sha256 left)
         (R2.Accepted.group_sha256 right)
    && same_generation
         (R2.Accepted.generation left)
         (R2.Accepted.generation right)

  let append_u64 buffer value =
    let value = Int64.of_int value in
    for index = 0 to 7 do
      let shift = 56 - (8 * index) in
      let byte = Int64.logand (Int64.shift_right_logical value shift) 0xffL in
      Buffer.add_char buffer (Char.chr (Int64.to_int byte))
    done

  let append_part buffer tag value =
    append_u64 buffer (String.length tag);
    Buffer.add_string buffer tag;
    append_u64 buffer (String.length value);
    Buffer.add_string buffer value

  let fact_id fact =
    R3.Vector.id (R4.Accepted.vector fact)

  let sort_facts facts =
    Array.to_list facts
    |> List.sort (fun left right ->
           String.compare
             (R3.Vector_id.to_string (fact_id left))
             (R3.Vector_id.to_string (fact_id right)))
    |> Array.of_list

  let fact_root receipt complete facts =
    let buffer = Buffer.create 1024 in
    Buffer.add_string buffer "cabol.family.publication-input-d3/v1\000";
    append_part buffer "artifact-group-sha256"
      (Sha256_hex.to_string (R2.Accepted.group_sha256 receipt));
    append_part buffer "generation-sha256"
      (Sha256_hex.to_string
         (R2.Generation.sha256 (R2.Accepted.generation receipt)));
    append_part buffer "retained-vector-set-sha256"
      (Sha256_hex.to_string (R3.Complete_set.sha256 complete));
    Array.iter
      (fun fact ->
        let vector = R4.Accepted.vector fact in
        append_part buffer "vector-id"
          (R3.Vector_id.to_string (R3.Vector.id vector));
        append_part buffer "vector-sha256"
          (Sha256_hex.to_string (R3.Vector.sha256 vector));
        append_part buffer "r4-sha256"
          (Sha256_hex.to_string (R4.Accepted.sha256 fact)))
      facts;
    Option.get
      (Sha256_hex.of_string
         (Cabol_common.Sha256.hex_string (Buffer.contents buffer)))

  type accepted = {
    accepted_artifact_receipt : R2.Accepted.t;
    accepted_retained_vectors : R3.Complete_set.t;
    accepted_r4_facts : R4.Accepted.t array;
    accepted_fact_root : Sha256_hex.t;
  }

  module Accepted = struct
    type t = accepted

    let artifact_receipt value = value.accepted_artifact_receipt
    let retained_vectors value = value.accepted_retained_vectors
    let r4_facts value = Array.copy value.accepted_r4_facts
    let fact_root value = value.accepted_fact_root
  end

  let seal receipt complete facts =
    let complete_receipt = R3.Complete_set.artifact_receipt complete in
    if not (same_receipt receipt complete_receipt) then
      d3_input_error Receipt_mismatch
        "the complete R3 set belongs to a different accepted R2 receipt"
    else
      let expected = R3.Complete_set.vectors complete in
      let expected_by_id id =
        Array.find_opt
          (fun vector -> R3.Vector_id.equal id (R3.Vector.id vector))
          expected
      in
      let ids =
        Array.to_list facts
        |> List.map (fun fact ->
               R3.Vector_id.to_string (fact_id fact))
      in
      if List.length ids <> List.length (List.sort_uniq String.compare ids) then
        d3_input_error Duplicate_r4_fact
          "a D3 publication input cannot contain duplicate R4 vector facts"
      else
        let rec check index =
          if index = Array.length facts then Ok ()
          else
            let fact = facts.(index) in
            let actual_vector = R4.Accepted.vector fact in
            let id = R3.Vector.id actual_vector in
            match expected_by_id id with
            | None ->
                d3_input_error Unexpected_r4_fact
                  "an R4 fact names a vector outside the complete R3 set"
            | Some expected_vector ->
                let actual_receipt =
                  R3.Vector.artifact_receipt actual_vector
                in
                if
                  not
                    (same_generation
                       (R2.Accepted.generation receipt)
                       (R2.Accepted.generation actual_receipt))
                then
                  d3_input_error Generation_mismatch
                    "an R4 fact belongs to a different artifact generation"
                else if not (same_receipt receipt actual_receipt) then
                  d3_input_error Receipt_mismatch
                    "an R4 fact belongs to a different accepted R2 receipt"
                else if
                  not
                    (Sha256_hex.equal
                       (R3.Vector.sha256 expected_vector)
                       (R3.Vector.sha256 actual_vector))
                then
                  d3_input_error Vector_receipt_mismatch
                    "an R4 fact belongs to a substituted R3 vector receipt"
                else check (index + 1)
        in
        match check 0 with
        | Error error -> Error error
        | Ok () when Array.length facts < Array.length expected ->
            d3_input_error Missing_r4_fact
              "the D3 publication input omits a required R4 vector fact"
        | Ok () when Array.length facts > Array.length expected ->
            d3_input_error Unexpected_r4_fact
              "the D3 publication input contains too many R4 vector facts"
        | Ok () ->
            let sorted = sort_facts facts in
            Ok
              { accepted_artifact_receipt = receipt;
                accepted_retained_vectors = complete;
                accepted_r4_facts = sorted;
                accepted_fact_root = fact_root receipt complete sorted }
end

module Publication_input_d3 = Publication_input_d3_internal

module Family_diagnostic_v1_internal = struct
  module R2 = Artifact_receipt_r2_internal

  let schema_id = "cabol.family.diagnostic/v1"
  let max_code_length = 64

  type error_code =
    | Invalid_schema
    | Invalid_code
    | Invalid_span
    | Missing_field
    | Unexpected_field

  type diagnostic_error = {
    diagnostic_code : error_code;
    diagnostic_message : string;
  }

  type error = diagnostic_error

  let error_code error = error.diagnostic_code
  let error_message error = error.diagnostic_message

  let string_of_error_code = function
    | Invalid_schema -> "invalid-schema"
    | Invalid_code -> "invalid-code"
    | Invalid_span -> "invalid-span"
    | Missing_field -> "missing-field"
    | Unexpected_field -> "unexpected-field"

  let diagnostic_error code message =
    Error { diagnostic_code = code; diagnostic_message = message }

  type t = {
    diagnostic_code : R2.Diagnostic_code.t;
    diagnostic_span : R2.Span.t;
  }

  let json_string_field obj key =
    match obj with
    | `Assoc fields -> (
        match List.assoc_opt key fields with
        | Some (`String value) -> Ok value
        | Some _ -> diagnostic_error Invalid_schema (key ^ " must be a string")
        | None -> diagnostic_error Missing_field ("missing " ^ key))
    | _ -> diagnostic_error Invalid_schema "diagnostic must be a JSON object"

  let json_int_field obj key =
    match obj with
    | `Assoc fields -> (
        match List.assoc_opt key fields with
        | Some (`Int value) when value >= 0 -> Ok value
        | Some (`Int _) ->
            diagnostic_error Invalid_span (key ^ " must be non-negative")
        | Some _ -> diagnostic_error Invalid_schema (key ^ " must be an integer")
        | None -> diagnostic_error Missing_field ("missing " ^ key))
    | _ -> diagnostic_error Invalid_schema "diagnostic must be a JSON object"

  let span_of_json obj =
    let* line_start = json_int_field obj "line_start" in
    let* column_start = json_int_field obj "column_start" in
    let* line_end = json_int_field obj "line_end" in
    let* column_end = json_int_field obj "column_end" in
    if line_start < 1 || line_end < 1 then
      diagnostic_error Invalid_span "line numbers must be at least 1"
    else
      match
        R2.Span.make ~line_start ~column_start ~line_end ~column_end
      with
      | None -> diagnostic_error Invalid_span "diagnostic span is out of range"
      | Some span -> Ok span

  let of_json json =
    match json with
    | `Assoc fields -> (
        let unexpected =
          List.filter
            (fun (key, _) ->
              key <> "schema" && key <> "code" && key <> "span")
            fields
        in
        if unexpected <> [] then
          diagnostic_error Unexpected_field
            "cabol.family.diagnostic/v1 accepts only schema, code, and span"
        else
          let* schema = json_string_field json "schema" in
          if schema <> schema_id then
            diagnostic_error Invalid_schema
              "diagnostic schema must be cabol.family.diagnostic/v1"
          else
            let* code_text = json_string_field json "code" in
            if code_text = "" || String.length code_text > max_code_length then
              diagnostic_error Invalid_code
                "diagnostic code must be nonempty and bounded"
            else
              match R2.Diagnostic_code.of_string code_text with
              | None ->
                  diagnostic_error Invalid_code
                    "diagnostic code is not an accepted located code"
              | Some code -> (
                  match List.assoc_opt "span" fields with
                  | Some span_json ->
                      let* span = span_of_json span_json in
                      Ok { diagnostic_code = code; diagnostic_span = span }
                  | None ->
                      diagnostic_error Missing_field "missing span"))
    | _ -> diagnostic_error Invalid_schema "diagnostic must be a JSON object"

  let span_to_json span =
    `Assoc
      [ ("line_start", `Int (R2.Span.line_start span));
        ("column_start", `Int (R2.Span.column_start span));
        ("line_end", `Int (R2.Span.line_end span));
        ("column_end", `Int (R2.Span.column_end span)) ]

  let to_json value =
    `Assoc
      [ ("schema", `String schema_id);
        ("code", `String (R2.Diagnostic_code.to_string value.diagnostic_code));
        ("span", span_to_json value.diagnostic_span) ]

  let code value = value.diagnostic_code
  let span value = value.diagnostic_span

  let equal left right =
    R2.Diagnostic_code.equal left.diagnostic_code right.diagnostic_code
    && R2.Span.equal left.diagnostic_span right.diagnostic_span

  let make ~code ~span = { diagnostic_code = code; diagnostic_span = span }

  let encode_stderr value =
    (Yojson.Safe.to_string (to_json value)) ^ "\n"
end

module Family_diagnostic_v1 = Family_diagnostic_v1_internal

module Reproducibility_r5_internal = struct
  module D3 = Publication_input_d3_internal
  module R2 = Artifact_receipt_r2_internal
  module R3 = Retained_vector_r3_internal
  module R4 = Cost_serialization_r4_internal

  type error_code =
    | Route_mismatch
    | Generation_not_distinct
    | Vector_cardinality_mismatch
    | Vector_id_mismatch
    | Artifact_mismatch
    | Vector_semantics_mismatch
    | R4_fact_mismatch

  type r5_error = { r5_code : error_code; r5_message : string }
  type error = r5_error

  let error_code error = error.r5_code
  let error_message error = error.r5_message

  let string_of_error_code = function
    | Route_mismatch -> "route-mismatch"
    | Generation_not_distinct -> "generation-not-distinct"
    | Vector_cardinality_mismatch -> "vector-cardinality-mismatch"
    | Vector_id_mismatch -> "vector-id-mismatch"
    | Artifact_mismatch -> "artifact-mismatch"
    | Vector_semantics_mismatch -> "vector-semantics-mismatch"
    | R4_fact_mismatch -> "r4-fact-mismatch"

  let r5_error code message = Error { r5_code = code; r5_message = message }

  let same_generation left right =
    Sha256_hex.equal (R2.Generation.sha256 left) (R2.Generation.sha256 right)
    && Bytes.equal
         (R2.Generation.exact_bytes left)
         (R2.Generation.exact_bytes right)

  let same_file_content left right =
    String.equal (R2.File_fact.path left) (R2.File_fact.path right)
    && R2.File_fact.length left = R2.File_fact.length right
    && Sha256_hex.equal (R2.File_fact.sha256 left) (R2.File_fact.sha256 right)

  let same_optional_file left right =
    match (left, right) with
    | R2.File_absent, R2.File_absent -> true
    | R2.File_present left_file, R2.File_present right_file ->
        same_file_content left_file right_file
    | _ -> false

  let same_route left right =
    Identity.equal
      (Route_authority.identity (R2.Accepted.authority left))
      (Route_authority.identity (R2.Accepted.authority right))

  let same_invalid_source left right =
    same_file_content
      (R2.Invalid_source.file left)
      (R2.Invalid_source.file right)
    && R2.Diagnostic_code.equal
         (R2.Invalid_source.diagnostic_code left)
         (R2.Invalid_source.diagnostic_code right)
    && R2.Span.equal
         (R2.Invalid_source.diagnostic_span left)
         (R2.Invalid_source.diagnostic_span right)

  let same_r2_artifacts_excluding_generation left right =
    same_route left right
    && same_file_content (R2.Accepted.source left) (R2.Accepted.source right)
    && same_invalid_source
         (R2.Accepted.invalid_source left)
         (R2.Accepted.invalid_source right)
    && same_file_content
         (R2.Accepted.pretty_uplc left)
         (R2.Accepted.pretty_uplc right)
    && same_file_content
         (R2.Accepted.compact_uplc left)
         (R2.Accepted.compact_uplc right)
    && same_file_content
         (R2.Accepted.source_map left)
         (R2.Accepted.source_map right)
    && same_file_content
         (R2.Accepted.fingerprint left)
         (R2.Accepted.fingerprint right)
    && same_optional_file
         (R2.Accepted.blueprint left)
         (R2.Accepted.blueprint right)

  let same_exact_payload left right =
    R3.Vector_id.equal (R3.Exact_bytes.vector_id left)
      (R3.Exact_bytes.vector_id right)
    && R3.Exact_bytes.role left = R3.Exact_bytes.role right
    && R3.Exact_bytes.length left = R3.Exact_bytes.length right
    && Sha256_hex.equal (R3.Exact_bytes.sha256 left)
         (R3.Exact_bytes.sha256 right)

  let same_tool_semantics left right =
    R3.Tool_name.equal (R3.Tool.name left) (R3.Tool.name right)
    && (match R3.Tool.version left, R3.Tool.version right with
        | None, None -> true
        | Some left, Some right -> R3.Tool_version.equal left right
        | _ -> false)
    && R3.Tool.support left = R3.Tool.support right

  let same_vector_semantics left right =
    R3.Vector_id.equal (R3.Vector.id left) (R3.Vector.id right)
    && Purpose.equal (R3.Vector.purpose left) (R3.Vector.purpose right)
    && Route_profile_id.equal
         (R3.Vector.route_profile_id left)
         (R3.Vector.route_profile_id right)
    && same_exact_payload (R3.Vector.input left) (R3.Vector.input right)
    && same_exact_payload (R3.Vector.context left) (R3.Vector.context right)
    && R3.Vector.expected left = R3.Vector.expected right
    && R3.Vector.actual left = R3.Vector.actual right
    && same_tool_semantics (R3.Vector.tool left) (R3.Vector.tool right)

  let option_equal equal left right =
    match (left, right) with
    | None, None -> true
    | Some left, Some right -> equal left right
    | _ -> false

  let same_tool_state left right =
    R3.Tool_name.equal (R4.Tool.name left) (R4.Tool.name right)
    && option_equal R3.Tool_version.equal (R4.Tool.version left)
         (R4.Tool.version right)
    && R4.Tool.state left = R4.Tool.state right

  let same_serialization_semantics left right =
    R4.Serialization.role left = R4.Serialization.role right
    && R4.Serialization.state left = R4.Serialization.state right
    && option_equal ( = ) (R4.Serialization.length left)
         (R4.Serialization.length right)
    && option_equal Sha256_hex.equal (R4.Serialization.sha256 left)
         (R4.Serialization.sha256 right)
    && option_equal R4.Reason.equal (R4.Serialization.reason left)
         (R4.Serialization.reason right)
    && same_tool_state (R4.Serialization.tool left)
         (R4.Serialization.tool right)

  let same_cost_semantics left right =
    R4.Cost.state left = R4.Cost.state right
    && option_equal R4.Natural.equal (R4.Cost.cpu left) (R4.Cost.cpu right)
    && option_equal R4.Natural.equal (R4.Cost.memory left)
         (R4.Cost.memory right)
    && option_equal R4.Ledger_era.equal (R4.Cost.ledger_era left)
         (R4.Cost.ledger_era right)
    && option_equal Sha256_hex.equal (R4.Cost.cost_model_sha256 left)
         (R4.Cost.cost_model_sha256 right)
    && option_equal R4.Reason.equal (R4.Cost.reason left)
         (R4.Cost.reason right)
    && same_tool_state (R4.Cost.tool left) (R4.Cost.tool right)

  let same_r4_semantics left right =
    R3.Vector_id.equal
      (R3.Vector.id (R4.Accepted.vector left))
      (R3.Vector.id (R4.Accepted.vector right))
    && same_cost_semantics (R4.Accepted.cost left) (R4.Accepted.cost right)
    && same_serialization_semantics
         (R4.Accepted.raw_flat left)
         (R4.Accepted.raw_flat right)
    && same_serialization_semantics
         (R4.Accepted.validated_flat left)
         (R4.Accepted.validated_flat right)
    && same_serialization_semantics
         (R4.Accepted.double_cbor left)
         (R4.Accepted.double_cbor right)

  let append_u64 buffer value =
    let value = Int64.of_int value in
    for index = 0 to 7 do
      let shift = 56 - (8 * index) in
      let byte = Int64.logand (Int64.shift_right_logical value shift) 0xffL in
      Buffer.add_char buffer (Char.chr (Int64.to_int byte))
    done

  let append_part buffer tag value =
    append_u64 buffer (String.length tag);
    Buffer.add_string buffer tag;
    append_u64 buffer (String.length value);
    Buffer.add_string buffer value

  let reproducibility_digest first second =
    let buffer = Buffer.create 1024 in
    Buffer.add_string buffer "cabol.family.reproducibility-r5/v1\000";
    append_part buffer "first-publication-input-root"
      (Sha256_hex.to_string (D3.Accepted.fact_root first));
    append_part buffer "second-publication-input-root"
      (Sha256_hex.to_string (D3.Accepted.fact_root second));
    Option.get
      (Sha256_hex.of_string
         (Cabol_common.Sha256.hex_string (Buffer.contents buffer)))

  type accepted = {
    accepted_first : D3.Accepted.t;
    accepted_second : D3.Accepted.t;
    accepted_sha256 : Sha256_hex.t;
  }

  module Reproducible = struct
    type t = accepted
    let first value = value.accepted_first
    let second value = value.accepted_second
    let sha256 value = value.accepted_sha256
  end

  let seal first second =
    let receipt_first = D3.Accepted.artifact_receipt first in
    let receipt_second = D3.Accepted.artifact_receipt second in
    if not (same_route receipt_first receipt_second) then
      r5_error Route_mismatch
        "R5 requires two publication inputs for the same accepted route"
    else if
      same_generation
        (R2.Accepted.generation receipt_first)
        (R2.Accepted.generation receipt_second)
    then
      r5_error Generation_not_distinct
        "R5 requires two independent runs with distinct generations"
    else if
      not
        (same_r2_artifacts_excluding_generation receipt_first receipt_second)
    then
      r5_error Artifact_mismatch
        "artifact facts differ aside from the across-run generation"
    else
      let vectors_first = R3.Complete_set.vectors (D3.Accepted.retained_vectors first) in
      let vectors_second =
        R3.Complete_set.vectors (D3.Accepted.retained_vectors second)
      in
      if Array.length vectors_first <> Array.length vectors_second then
        r5_error Vector_cardinality_mismatch
          "the two publication inputs must retain the same vector cardinality"
      else
        let rec compare_vectors index =
          if index = Array.length vectors_first then Ok ()
          else
            let left = vectors_first.(index) in
            let right = vectors_second.(index) in
            if
              not
                (R3.Vector_id.equal (R3.Vector.id left) (R3.Vector.id right))
            then
              r5_error Vector_id_mismatch
                "retained vectors must appear in the same canonical order and IDs"
            else if not (same_vector_semantics left right) then
              r5_error Vector_semantics_mismatch
                "retained vector semantics differ aside from generation"
            else compare_vectors (index + 1)
        in
        match compare_vectors 0 with
        | Error error -> Error error
        | Ok () ->
            let facts_first = D3.Accepted.r4_facts first in
            let facts_second = D3.Accepted.r4_facts second in
            if Array.length facts_first <> Array.length facts_second then
              r5_error R4_fact_mismatch
                "the two publication inputs must contain the same R4 cardinality"
            else
              let rec compare_facts index =
                if index = Array.length facts_first then Ok ()
                else
                  let left = facts_first.(index) in
                  let right = facts_second.(index) in
                  if not (same_r4_semantics left right) then
                    r5_error R4_fact_mismatch
                      "R4 facts differ aside from generation"
                  else compare_facts (index + 1)
              in
              match compare_facts 0 with
              | Error error -> Error error
              | Ok () ->
                  Ok
                    { accepted_first = first; accepted_second = second;
                      accepted_sha256 = reproducibility_digest first second }
end

module Reproducibility_r5 = Reproducibility_r5_internal

module L4_facts_v1_internal = struct
  module D3 = Publication_input_d3_internal
  module R5 = Reproducibility_r5_internal
  module Diag = Family_diagnostic_v1_internal

  let schema_id = "cabol.family.l4-facts/v1"

  type error_code =
    | Invalid_schema
    | Invalid_root
    | Invalid_diagnostic
    | Missing_field
    | Unexpected_field

  type l4_error = { l4_code : error_code; l4_message : string }
  type error = l4_error

  let error_code error = error.l4_code
  let error_message error = error.l4_message

  let string_of_error_code = function
    | Invalid_schema -> "invalid-schema"
    | Invalid_root -> "invalid-root"
    | Invalid_diagnostic -> "invalid-diagnostic"
    | Missing_field -> "missing-field"
    | Unexpected_field -> "unexpected-field"

  let l4_error code message = Error { l4_code = code; l4_message = message }

  type t = {
    publication_input_root : Sha256_hex.t;
    reproducibility_root : Sha256_hex.t;
    diagnostic : Diag.t;
    route_enrolled : bool;
  }

  let json_string_field obj key =
    match obj with
    | `Assoc fields -> (
        match List.assoc_opt key fields with
        | Some (`String value) -> Ok value
        | Some _ -> l4_error Invalid_schema (key ^ " must be a string")
        | None -> l4_error Missing_field ("missing " ^ key))
    | _ -> l4_error Invalid_schema "l4 facts must be a JSON object"

  let json_bool_field obj key =
    match obj with
    | `Assoc fields -> (
        match List.assoc_opt key fields with
        | Some (`Bool value) -> Ok value
        | Some _ -> l4_error Invalid_schema (key ^ " must be a boolean")
        | None -> l4_error Missing_field ("missing " ^ key))
    | _ -> l4_error Invalid_schema "l4 facts must be a JSON object"

  let parse_root text =
    if String.length text <> 64 then l4_error Invalid_root "root must be 64 hex"
    else
      match Sha256_hex.of_string text with
      | None -> l4_error Invalid_root "root must be lowercase hex sha256"
      | Some value -> Ok value

  let of_json json =
    match json with
    | `Assoc fields -> (
        let allowed =
          [ "schema"; "publication_input_root"; "reproducibility_root";
            "diagnostic"; "route_enrolled" ]
        in
        let unexpected =
          List.filter (fun (key, _) -> not (List.mem key allowed)) fields
        in
        if unexpected <> [] then
          l4_error Unexpected_field
            "cabol.family.l4-facts/v1 accepts only the closed publication fields"
        else
          let* schema = json_string_field json "schema" in
          if schema <> schema_id then
            l4_error Invalid_schema
              "l4 facts schema must be cabol.family.l4-facts/v1"
          else
            let* publication_text = json_string_field json "publication_input_root" in
            let* reproducibility_text =
              json_string_field json "reproducibility_root"
            in
            let* route_enrolled = json_bool_field json "route_enrolled" in
            let* publication_input_root = parse_root publication_text in
            let* reproducibility_root = parse_root reproducibility_text in
            match List.assoc_opt "diagnostic" fields with
            | Some diagnostic_json -> (
                match Diag.of_json diagnostic_json with
                | Ok diagnostic ->
                    Ok
                      { publication_input_root; reproducibility_root;
                        diagnostic; route_enrolled }
                | Error error ->
                    l4_error Invalid_diagnostic
                      ("diagnostic: " ^ Diag.error_message error))
            | None -> l4_error Missing_field "missing diagnostic")
    | _ -> l4_error Invalid_schema "l4 facts must be a JSON object"

  let to_json value =
    `Assoc
      [ ("schema", `String schema_id);
        ("publication_input_root",
         `String (Sha256_hex.to_string value.publication_input_root));
        ("reproducibility_root",
         `String (Sha256_hex.to_string value.reproducibility_root));
        ("diagnostic", Diag.to_json value.diagnostic);
        ("route_enrolled", `Bool value.route_enrolled) ]

  let publication_input_root value = value.publication_input_root
  let reproducibility_root value = value.reproducibility_root
  let diagnostic value = value.diagnostic
  let route_enrolled value = value.route_enrolled

  let accepts_publication facts publication reproducibility =
    Sha256_hex.equal
      (D3.Accepted.fact_root publication)
      facts.publication_input_root
    && Sha256_hex.equal
         (R5.Reproducible.sha256 reproducibility)
         facts.reproducibility_root
end

module L4_facts_v1 = L4_facts_v1_internal

module Family_diagnostic_cli = struct
  module R2 = Artifact_receipt_r2

  let stderr_line ~code ~line_start ~column_start ~line_end ~column_end =
    match
      ( R2.Diagnostic_code.of_string code,
        R2.Span.make ~line_start ~column_start ~line_end ~column_end )
    with
    | Some diagnostic_code, Some diagnostic_span ->
        Some
          (Family_diagnostic_v1.encode_stderr
             (Family_diagnostic_v1.make ~code:diagnostic_code
                ~span:diagnostic_span))
    | _ -> None
end
