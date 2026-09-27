include Blaster_operand_internal
open Cabol_common.Ast

type lean_field_kind =
  | LeanBytes
  | LeanInteger
  | LeanTxOutRef

type theorem_field_source =
  | SourceDatum
  | SourceRedeemer
  | SourceReferenceInput of string
  | SourceCurrentCertificate
  | SourceCurrentProposalAction
  | SourceCurrentProposal
  | SourceCurrentStakeCredential
  | SourceCurrentVoter

type theorem_field = {
  theorem_field_name : string;
  theorem_field_qualifiers : string list;
  theorem_field_source : theorem_field_source;
  theorem_field_path : int list;
  theorem_field_kind : lean_field_kind option;
}

let show_lean_field_kind = function
  | LeanBytes -> "bytes"
  | LeanInteger -> "integer"
  | LeanTxOutRef -> "tx-out-ref"

let show_optional_lean_field_kind = function
  | Some kind -> show_lean_field_kind kind
  | None -> "data"

let fail_theorem_field_type ~operand ~expected actual =
  failwith
    (Printf.sprintf
       "Blaster theorem field %s is used as %s, but field is %s"
       (show_operand operand)
       expected
       (show_optional_lean_field_kind actual))

let fail_unsupported_theorem_operand ~operand ~expected =
  match operand with
  | OpFunctionCall _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem operand %s is used as %s, but FUNCTION operands are not yet supported by Blaster theorem lowering; bind the value in a theorem linkage field, selected binding, or PARAMETER"
           (show_operand operand)
           expected)
  | _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem operand %s is used as %s, but it is not a supported theorem linkage field, selected binding, or literal"
           (show_operand operand)
           expected)

let fail_selected_binding_type ~operand ~selected_kind ~expected =
  failwith
    (Printf.sprintf
       "Blaster theorem operand %s is used as %s, but selected binding is %s"
       (show_operand operand)
       expected
       (show_selected_binding_kind selected_kind))

let usage_field_kind = function
  | Display -> None
  | Comp5 | Binary -> Some LeanInteger
  | Data -> None
  | OctetVector -> Some LeanBytes
  | ComputationalX -> Some LeanInteger
  | Blockchain (PKH | PolicyId | TxHash | ScriptHash | AssetName
               | DatumHash | StakeCredential | RewardAddress) ->
      Some LeanBytes
  | Blockchain (Lovelace | TokenAmount | Timestamp | Slot | Epoch | Bps) ->
      Some LeanInteger

let picture_field_kind picture =
  let picture = String.uppercase_ascii picture in
  if string_has_prefix ~prefix:"X" picture then Some LeanBytes
  else if string_has_prefix ~prefix:"S9" picture
          || string_has_prefix ~prefix:"9" picture then
    Some LeanInteger
  else
    None

let data_description_field_kind desc =
  match desc.usage with
  | Some usage -> usage_field_kind usage
  | None ->
      Option.bind desc.picture picture_field_kind

let data_children entries =
  entries
  |> List.filter_map (fun entry ->
       match entry.node with
       | ConditionName _ -> None
       | DataDescription desc -> Some desc)

let child_kind_at position children =
  children
  |> List.mapi (fun sibling_idx desc ->
       let child_position = Option.value desc.field_index ~default:sibling_idx in
       (child_position, data_description_field_kind desc))
  |> List.find_map (fun (child_position, kind) ->
       if child_position = position then kind else None)

let tx_out_ref_group_kind children =
  match child_kind_at 0 children, child_kind_at 1 children with
  | Some LeanBytes, Some LeanInteger -> Some LeanTxOutRef
  | _ -> None

let rec fields_of_descriptions qualifiers base_path descriptions =
  descriptions
  |> List.mapi (fun sibling_idx desc ->
       let position = Option.value desc.field_index ~default:sibling_idx in
       let path = base_path @ [position] in
       match data_children desc.subordinates with
       | [] ->
           [{
             theorem_field_name = desc.name;
             theorem_field_qualifiers = qualifiers;
             theorem_field_source = SourceDatum;
             theorem_field_path = path;
             theorem_field_kind = data_description_field_kind desc;
           }]
       | children ->
           let group_field =
             match tx_out_ref_group_kind children with
             | None -> []
             | Some kind ->
                 [{
                   theorem_field_name = desc.name;
                   theorem_field_qualifiers = qualifiers;
                   theorem_field_source = SourceDatum;
                   theorem_field_path = path;
                   theorem_field_kind = Some kind;
                 }]
           in
           group_field
           @ fields_of_descriptions (desc.name :: qualifiers) path children)
  |> List.concat

let fields_at_path source record_name base_path entries =
  fields_of_descriptions [record_name] base_path (data_children entries)
  |> List.map (fun field -> { field with theorem_field_source = source })

let rec find_group_in_entries pred entries =
  match entries with
  | [] -> None
  | entry :: rest -> (
      match entry.node with
      | DataDescription desc ->
          if pred desc.name then Some (desc.name, dummy_loc, desc.subordinates)
          else (
            match find_group_in_entries pred desc.subordinates with
            | Some _ as found -> found
            | None -> find_group_in_entries pred rest)
      | ConditionName _ -> find_group_in_entries pred rest)

let find_group_in_records pred records =
  let rec walk = function
    | [] -> None
    | (name, loc, entries) :: rest ->
        if pred name then Some (name, loc, entries)
        else (
          match find_group_in_entries pred entries with
          | Some _ as found -> found
          | None -> walk rest)
  in
  walk records

let find_record_by_suffix records ~exact ~suffix =
  find_group_in_records
    (fun name ->
      let name = String.uppercase_ascii name in
      name = exact || string_has_suffix ~suffix name)
    records

let find_record_by_names records names =
  let names = List.map String.uppercase_ascii names in
  find_group_in_records
    (fun name ->
      let name = String.uppercase_ascii name in
      List.exists
        (fun candidate ->
           name = candidate
           || string_has_suffix ~suffix:("-" ^ candidate) name)
        names)
    records

let fields_from_record source = function
  | None -> []
  | Some (record_name, _, entries) -> fields_at_path source record_name [] entries

let datum_record_fields program =
  match program.identification.node.script_purpose with
  | Spending ->
      let records = program.data.node.linkage_records in
      let datum_record =
        match find_record_by_suffix records ~exact:"DATUM" ~suffix:"-DATUM" with
        | Some _ as found -> found
        | None ->
            match records with
            | first :: _ -> Some first
            | [] -> None
      in
      fields_from_record SourceDatum datum_record
  | Minting | Certifying | Rewarding | Voting | Proposing -> []

let redeemer_record_fields program =
  let redeemer_record =
    find_record_by_suffix program.data.node.linkage_records
      ~exact:"REDEEMER"
      ~suffix:"-REDEEMER"
  in
  fields_from_record SourceRedeemer redeemer_record

let selected_reference_input_record_fields program =
  let same_identifier a b =
    String.uppercase_ascii a = String.uppercase_ascii b
  in
  selected_reference_inputs program
  |> List.concat_map (fun (name, _, _) ->
       let record =
         program.data.node.linkage_records
         |> List.find_opt (fun (record_name, _, _) ->
              same_identifier record_name name)
       in
       fields_from_record (SourceReferenceInput name) record)

type top_level_data_record_source =
  | TopLevelDatum
  | TopLevelRedeemer
  | TopLevelReferenceInput of string
  | TopLevelCurrentCertificate
  | TopLevelCurrentProposalAction
  | TopLevelCurrentProposal
  | TopLevelCurrentStakeCredential
  | TopLevelCurrentVoter

let top_level_data_record_for_operand program = function
  | OpIdentifier id ->
      let same_identifier a b =
        String.uppercase_ascii a = String.uppercase_ascii b
      in
      let records = program.data.node.linkage_records in
      let datum_record =
        match find_record_by_suffix records ~exact:"DATUM" ~suffix:"-DATUM" with
        | Some record -> Some record
        | None ->
            (match program.identification.node.script_purpose, records with
             | Spending, record :: _ -> Some record
             | _, _ -> None)
      in
      let redeemer_record =
        find_record_by_suffix records ~exact:"REDEEMER" ~suffix:"-REDEEMER"
      in
      let selected_reference_records =
        selected_reference_inputs program
        |> List.filter_map (fun (selected_name, _, _) ->
             records
             |> List.find_opt (fun (record_name, _, _) ->
                  same_identifier record_name selected_name)
             |> Option.map (fun record ->
                  (TopLevelReferenceInput selected_name, record)))
      in
      let current_records =
        match program.identification.node.script_purpose with
        | Certifying ->
            find_record_by_names records ["CERTIFICATE"]
            |> Option.to_list
            |> List.map (fun record -> (TopLevelCurrentCertificate, record))
        | Proposing ->
            let action_records =
              find_record_by_names records
                ["PROPOSAL-ACTION"; "GOVERNANCE-ACTION"]
              |> Option.to_list
              |> List.map (fun record ->
                   (TopLevelCurrentProposalAction, record))
            in
            let proposal_records =
              find_record_by_names records
                ["PROPOSAL"; "PROPOSAL-PROCEDURE"]
              |> Option.to_list
              |> List.map (fun record -> (TopLevelCurrentProposal, record))
            in
            action_records @ proposal_records
        | Rewarding ->
            find_record_by_names records ["STAKE-CRED"; "STAKE-CREDENTIAL"]
            |> Option.to_list
            |> List.map (fun record ->
                 (TopLevelCurrentStakeCredential, record))
        | Voting ->
            find_record_by_names records ["VOTER"]
            |> Option.to_list
            |> List.map (fun record -> (TopLevelCurrentVoter, record))
        | Spending | Minting -> []
      in
      let candidates =
        (match datum_record with
         | Some record -> [(TopLevelDatum, record)]
         | None -> [])
        @ (match redeemer_record with
           | Some record -> [(TopLevelRedeemer, record)]
           | None -> [])
        @ selected_reference_records
        @ current_records
      in
      candidates
      |> List.find_map (fun (source, (name, _, _)) ->
           if same_identifier name id then Some source else None)
  | _ -> None

let current_certificate_record_fields program =
  match program.identification.node.script_purpose with
  | Certifying ->
      let certificate_record =
        find_record_by_names program.data.node.linkage_records
          ["CERTIFICATE"]
      in
      fields_from_record SourceCurrentCertificate certificate_record
  | Spending | Minting | Rewarding | Voting | Proposing -> []

let current_proposal_record_fields program =
  match program.identification.node.script_purpose with
  | Proposing ->
      let records = program.data.node.linkage_records in
      let action_record =
        find_record_by_names records ["PROPOSAL-ACTION"; "GOVERNANCE-ACTION"]
      in
      let proposal_record =
        find_record_by_names records ["PROPOSAL"; "PROPOSAL-PROCEDURE"]
      in
      fields_from_record SourceCurrentProposalAction action_record
      @ fields_from_record SourceCurrentProposal proposal_record
  | Spending | Minting | Certifying | Rewarding | Voting -> []

let current_stake_credential_record_fields program =
  match program.identification.node.script_purpose with
  | Rewarding ->
      let stake_record =
        find_record_by_names program.data.node.linkage_records
          ["STAKE-CRED"; "STAKE-CREDENTIAL"]
      in
      fields_from_record SourceCurrentStakeCredential stake_record
  | Spending | Minting | Certifying | Voting | Proposing -> []

let current_voter_record_fields program =
  match program.identification.node.script_purpose with
  | Voting ->
      let voter_record =
        find_record_by_names program.data.node.linkage_records ["VOTER"]
      in
      fields_from_record SourceCurrentVoter voter_record
  | Spending | Minting | Certifying | Rewarding | Proposing -> []

let theorem_fields program =
  datum_record_fields program
  @ redeemer_record_fields program
  @ selected_reference_input_record_fields program
  @ current_certificate_record_fields program
  @ current_proposal_record_fields program
  @ current_stake_credential_record_fields program
  @ current_voter_record_fields program

let theorem_field program id =
  let matches =
    theorem_fields program
    |> List.filter (fun field -> same_identifier field.theorem_field_name id)
  in
  match matches with
  | [] -> None
  | [field] -> Some field
  | _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem field %s is ambiguous across theorem linkage fields; rename duplicate fields or use a unique theorem field name"
           id)

let normalize_name = String.uppercase_ascii

let qualifier_chain_matches ~wanted ~actual =
  let wanted = List.map normalize_name wanted in
  let actual = List.map normalize_name actual in
  let rec loop wanted actual =
    match wanted, actual with
    | [], _ -> true
    | _ :: _, [] -> false
    | w :: ws, a :: rest when w = a -> loop ws rest
    | _, _ :: rest -> loop wanted rest
  in
  loop wanted actual

let qualified_theorem_field program ~label ~field_name ~qualifiers =
  let matches =
    theorem_fields program
    |> List.filter (fun field ->
         normalize_name field.theorem_field_name = normalize_name field_name
         && qualifier_chain_matches
              ~wanted:qualifiers
              ~actual:field.theorem_field_qualifiers)
  in
  match matches with
  | [] ->
      failwith
        (Printf.sprintf
           "Blaster theorem field %s was not found in the declared theorem linkage records"
           label)
  | [field] -> Some field
  | _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem field %s is ambiguous; add more OF qualifiers"
           label)

let theorem_field_for_operand program = function
  | OpIdentifier id -> theorem_field program id
  | OpQualified (field_name, qualifier) ->
      qualified_theorem_field program
        ~label:(show_operand (OpQualified (field_name, qualifier)))
        ~field_name
        ~qualifiers:[qualifier]
  | OpQualifiedMulti (field_name, qualifiers) ->
      qualified_theorem_field program
        ~label:(show_operand (OpQualifiedMulti (field_name, qualifiers)))
        ~field_name
        ~qualifiers
  | _ -> None

let lean_nat_list ns =
  Printf.sprintf "[%s]"
    (String.concat ", " (List.map string_of_int ns))

let lean_path_accessor source kind =
  match source, kind with
  | SourceDatum, LeanBytes -> "cabolDatumBytesPathField"
  | SourceDatum, LeanInteger -> "cabolDatumIntegerPathField"
  | SourceDatum, LeanTxOutRef -> "cabolDatumTxOutRefPathField"
  | SourceRedeemer, LeanBytes -> "cabolRedeemerBytesPathField"
  | SourceRedeemer, LeanInteger -> "cabolRedeemerIntegerPathField"
  | SourceRedeemer, LeanTxOutRef -> "cabolRedeemerTxOutRefPathField"
  | SourceReferenceInput name, LeanBytes ->
      "cabolReferenceInput_" ^ lower_lean_name name ^ "BytesPathField"
  | SourceReferenceInput name, LeanInteger ->
      "cabolReferenceInput_" ^ lower_lean_name name ^ "IntegerPathField"
  | SourceReferenceInput name, LeanTxOutRef ->
      "cabolReferenceInput_" ^ lower_lean_name name ^ "TxOutRefPathField"
  | SourceCurrentCertificate, LeanBytes ->
      "cabolCurrentCertificateBytesPathField"
  | SourceCurrentCertificate, LeanInteger ->
      "cabolCurrentCertificateIntegerPathField"
  | SourceCurrentCertificate, LeanTxOutRef ->
      "cabolCurrentCertificateTxOutRefPathField"
  | SourceCurrentProposalAction, LeanBytes ->
      "cabolCurrentProposalActionBytesPathField"
  | SourceCurrentProposalAction, LeanInteger ->
      "cabolCurrentProposalActionIntegerPathField"
  | SourceCurrentProposalAction, LeanTxOutRef ->
      "cabolCurrentProposalActionTxOutRefPathField"
  | SourceCurrentProposal, LeanBytes ->
      "cabolCurrentProposalBytesPathField"
  | SourceCurrentProposal, LeanInteger ->
      "cabolCurrentProposalIntegerPathField"
  | SourceCurrentProposal, LeanTxOutRef ->
      "cabolCurrentProposalTxOutRefPathField"
  | SourceCurrentStakeCredential, LeanBytes ->
      "cabolCurrentStakeCredentialBytesPathField"
  | SourceCurrentStakeCredential, LeanInteger ->
      "cabolCurrentStakeCredentialIntegerPathField"
  | SourceCurrentStakeCredential, LeanTxOutRef ->
      "cabolCurrentStakeCredentialTxOutRefPathField"
  | SourceCurrentVoter, LeanBytes ->
      "cabolCurrentVoterBytesPathField"
  | SourceCurrentVoter, LeanInteger ->
      "cabolCurrentVoterIntegerPathField"
  | SourceCurrentVoter, LeanTxOutRef ->
      "cabolCurrentVoterTxOutRefPathField"

let lean_data_path_accessor = function
  | SourceDatum -> "cabolDatumPathField"
  | SourceRedeemer -> "cabolRedeemerPathField"
  | SourceReferenceInput name ->
      "cabolReferenceInput_" ^ lower_lean_name name ^ "PathField"
  | SourceCurrentCertificate -> "cabolCurrentCertificatePathField"
  | SourceCurrentProposalAction -> "cabolCurrentProposalActionPathField"
  | SourceCurrentProposal -> "cabolCurrentProposalPathField"
  | SourceCurrentStakeCredential -> "cabolCurrentStakeCredentialPathField"
  | SourceCurrentVoter -> "cabolCurrentVoterPathField"

let rec int_list_is_prefix prefix xs =
  match prefix, xs with
  | [], _ -> true
  | _ :: _, [] -> false
  | p :: ps, x :: xs -> p = x && int_list_is_prefix ps xs

let theorem_leaf_fields_for_source ?(context = "AT SCRIPT-HASH")
    program source =
  let fields =
    theorem_fields program
    |> List.filter (fun field ->
         qualifier_chain_matches
           ~wanted:[source]
           ~actual:field.theorem_field_qualifiers)
  in
  let leaf_fields =
    fields
    |> List.filter (fun field ->
         not
           (List.exists
              (fun other ->
                 List.length other.theorem_field_path >
                   List.length field.theorem_field_path
                 && int_list_is_prefix field.theorem_field_path
                      other.theorem_field_path)
              fields))
  in
  match leaf_fields with
  | [] ->
      failwith
        (Printf.sprintf
           "Blaster theorem %s WITH DATUM FROM %s: source record not found or has no leaf fields"
           context source)
  | fields -> fields

let validate_datum_replacements ?(context = "AT SCRIPT-HASH")
    ~source fields replacements =
  List.iter
    (fun r ->
       let matches =
         List.filter
           (fun field -> same_identifier r.replace_field field.theorem_field_name)
           fields
       in
       match matches with
       | [] ->
           failwith
             (Printf.sprintf
                "Blaster theorem %s WITH DATUM FROM %s: replacement field %s not found"
                context source r.replace_field)
       | _ -> ())
    replacements;
  replacements
  |> List.iter (fun r ->
       let duplicates =
         List.filter
           (fun other -> same_identifier r.replace_field other.replace_field)
           replacements
       in
       match duplicates with
       | [] | [_] -> ()
       | _ ->
           failwith
             (Printf.sprintf
                "Blaster theorem %s WITH DATUM FROM %s: duplicate replacement for %s"
                context source r.replace_field))

let replacement_for_field field replacements =
  replacements
  |> List.find_map (fun r ->
       if same_identifier r.replace_field field.theorem_field_name then
         Some r.replace_value
       else
         None)

let lean_data_expr_for_theorem_field ?(context = "AT SCRIPT-HASH")
    field =
  let path = lean_nat_list field.theorem_field_path in
  match field.theorem_field_kind with
  | Some LeanBytes ->
      Printf.sprintf
        "(match %s %s ctx with\n       | some value => Data.B value\n       | none => Data.B \"\")"
        (lean_path_accessor field.theorem_field_source LeanBytes)
        path
  | Some LeanInteger ->
      Printf.sprintf
        "(match %s %s ctx with\n       | some value => Data.I value\n       | none => Data.I 0)"
        (lean_path_accessor field.theorem_field_source LeanInteger)
        path
  | Some LeanTxOutRef ->
      failwith
        (Printf.sprintf
           "Blaster theorem %s WITH DATUM FROM cannot synthesize grouped TxOutRef field %s; replace its leaf fields explicitly"
           context field.theorem_field_name)
  | None ->
      Printf.sprintf
        "(match %s %s ctx with\n       | some value => value\n       | none => Data.Constr 0 [])"
        (lean_data_path_accessor field.theorem_field_source)
        path

let lean_datum_from_expr ?(context = "AT SCRIPT-HASH")
    program source replacements =
  let fields = theorem_leaf_fields_for_source ~context program source in
  validate_datum_replacements ~context ~source fields replacements;
  let field_exprs =
    fields
    |> List.map (fun field ->
         match replacement_for_field field replacements with
         | Some operand -> lean_data_operand operand
         | None -> lean_data_expr_for_theorem_field ~context field)
  in
  Printf.sprintf "Data.Constr 0 [%s]"
    (String.concat ", " field_exprs)

let datum_replacement_operands ?(context = "AT SCRIPT-HASH")
    program source replacements =
  let fields = theorem_leaf_fields_for_source ~context program source in
  validate_datum_replacements ~context ~source fields replacements;
  List.map (fun r -> r.replace_value) replacements

let unique xs =
  List.sort_uniq String.compare xs

let placeholders_for_predicate ~program = function
  | BlasterFunctionBoolIs (operand, _) ->
      (match operand with
       | OpFunctionCall (name, [arg])
         when is_null_list_function_name name ->
           ([], [], [], [], [], [], data_placeholders_of_operand arg)
       | OpFunctionCall (name, [bytes_arg; index])
         when is_test_bit_bytestring_function_name name ->
           ([], bytes_placeholders_of_operand bytes_arg, [],
            integer_placeholders_of_operand index, [], [], [])
       | OpFunctionCall (name, [left; right])
         when Option.is_some (lean_bool_bytestring_function_name name) ->
           ([], bytes_placeholders_of_operand left
                @ bytes_placeholders_of_operand right,
            [], [], [], [], [])
       | OpFunctionCall (name, [left; right])
         when Option.is_some (lean_bool_integer_function_name name) ->
           ([], [], [],
            integer_placeholders_of_operand left
            @ integer_placeholders_of_operand right,
            [], [], [])
       | OpFunctionCall (name, [left; right])
         when Option.is_some (lean_bool_data_function_name name) ->
           ([], [], [], [], [], [],
            data_placeholders_of_operand left
            @ data_placeholders_of_operand right)
       | OpFunctionCall (name, [public_key; message; signature])
         when Option.is_some (lean_signature_bool_function_name name) ->
           ([], bytes_placeholders_of_operand public_key
                @ bytes_placeholders_of_operand message
                @ bytes_placeholders_of_operand signature,
            [], [], [], [], [])
       | OpFunctionCall (name, args)
         when is_bls_bool_function_name name ->
           let bytes, ints = bls_bool_placeholders_of_function name args in
           ([], bytes, [], ints, [], [], [])
       | OpFunctionCall _ -> ([], [], [], [], [], [], [])
       | _ -> ([], [], [], [], [], [], []))
  | BlasterTransactionSignedBy operand -> ([operand], [], [], [], [], [], [])
  | BlasterTransactionSignedByAtLeast (signers, threshold) ->
      (signers, [], [],
       integer_placeholders_of_operand threshold, [], [], [])
  | BlasterTransactionFeeIs expected ->
      ([], [], [], integer_placeholders_of_operand expected, [], [], [])
  | BlasterTransactionFeeCompare (_, expected) ->
      ([], [], [], integer_placeholders_of_operand expected, [], [], [])
  | BlasterValidityRangeStartAfter operand ->
      ([], [], [], integer_placeholders_of_operand operand, [], [], [])
  | BlasterValidityRangeStartBefore operand ->
      ([], [], [], integer_placeholders_of_operand operand, [], [], [])
  | BlasterValidityRangeEndAfter operand ->
      ([], [], [], integer_placeholders_of_operand operand, [], [], [])
  | BlasterValidityRangeEndBefore operand ->
      ([], [], [], integer_placeholders_of_operand operand, [], [], [])
  | BlasterInputsContainCount (target, expected) ->
      ([], [], [], integer_placeholders_of_count_expectation expected,
       [target], [], [])
  | BlasterReferenceInputsContainCount (target, expected) ->
      ([], [], [], integer_placeholders_of_count_expectation expected,
       [target], [], [])
  | BlasterInputsAtScriptHashCount (script_hash, expected) ->
      ([], [], [], integer_placeholders_of_count_expectation expected, [],
       script_hash_placeholders_of_operand script_hash, [])
  | BlasterReferenceInputsAtScriptHashCount (script_hash, expected) ->
      ([], [], [], integer_placeholders_of_count_expectation expected, [],
       script_hash_placeholders_of_operand script_hash, [])
  | BlasterInputsAtScriptHashDatumFieldEqualsCount
      (script_hash, _, expected, count) ->
      ([], [], [], integer_placeholders_of_count_expectation count, [],
       script_hash_placeholders_of_operand script_hash,
       data_placeholders_of_operand expected)
  | BlasterReferenceInputsAtScriptHashDatumFieldEqualsCount
      (script_hash, _, expected, count) ->
      ([], [], [], integer_placeholders_of_count_expectation count, [],
       script_hash_placeholders_of_operand script_hash,
       data_placeholders_of_operand expected)
  | BlasterInputsAtScriptHashDatumFieldCompareCount
      (script_hash, _, _, expected, count)
  | BlasterReferenceInputsAtScriptHashDatumFieldCompareCount
      (script_hash, _, _, expected, count) ->
      ([], [], [],
       integer_placeholders_of_operand expected
       @ integer_placeholders_of_count_expectation count,
       [], script_hash_placeholders_of_operand script_hash, [])
  | BlasterInputsAtScriptHashDatumFieldConstrTagCount
      (script_hash, _, expected, count) ->
      ([], [], [], integer_placeholders_of_operand expected
       @ integer_placeholders_of_count_expectation count, [],
       script_hash_placeholders_of_operand script_hash, [])
  | BlasterReferenceInputsAtScriptHashDatumFieldConstrTagCount
      (script_hash, _, expected, count) ->
      ([], [], [], integer_placeholders_of_operand expected
       @ integer_placeholders_of_count_expectation count, [],
       script_hash_placeholders_of_operand script_hash, [])
  | BlasterOutputsAtScriptHashCount (script_hash, expected) ->
      ([], [], [], integer_placeholders_of_count_expectation expected, [],
       script_hash_placeholders_of_operand script_hash, [])
  | BlasterInputAtScriptHash (_, script_hash) ->
      ([], [], [], [], [],
       script_hash_placeholders_of_operand script_hash, [])
  | BlasterInputAtScriptHashDatumFieldEquals
      (_, script_hash, _, expected) ->
      ([], [], [], [], [],
       script_hash_placeholders_of_operand script_hash,
       data_placeholders_of_operand expected)
  | BlasterInputAtScriptHashLovelaceTotalQuantity
      (_, script_hash, expected) ->
      ([], [], [], integer_placeholders_of_operand expected, [],
       script_hash_placeholders_of_operand script_hash, [])
  | BlasterInputAtScriptHashAssetTotalQuantity
      (_, script_hash, policy_id, asset_name, expected) ->
      ([], bytes_placeholders_of_operand policy_id,
       token_name_placeholders_of_operand asset_name,
       integer_placeholders_of_operand expected, [],
       script_hash_placeholders_of_operand script_hash, [])
  | BlasterOutputAtScriptHash (_, script_hash) ->
      ([], [], [], [], [],
       script_hash_placeholders_of_operand script_hash, [])
  | BlasterOutputAtScriptHashDatumFieldEquals
      (_, script_hash, _, expected) ->
      ([], [], [], [], [],
       script_hash_placeholders_of_operand script_hash,
       data_placeholders_of_operand expected)
  | BlasterOutputAtScriptHashLovelaceTotalQuantity
      (_, script_hash, expected) ->
      ([], [], [], integer_placeholders_of_operand expected, [],
       script_hash_placeholders_of_operand script_hash, [])
  | BlasterOutputAtScriptHashAssetTotalQuantity
      (_, script_hash, policy_id, asset_name, expected) ->
      ([], bytes_placeholders_of_operand policy_id,
       token_name_placeholders_of_operand asset_name,
       integer_placeholders_of_operand expected, [],
       script_hash_placeholders_of_operand script_hash, [])
  | BlasterOutputAtAddress (_, address) ->
      ([], [], [], [], [], [], data_placeholders_of_operand address)
  | BlasterOutputAtAddressLovelaceAtLeast
      (_, address, minimum) ->
      ([], [], [], integer_placeholders_of_operand minimum, [], [],
       data_placeholders_of_operand address)
  | BlasterOutputAtAddressAssetTotalQuantity
      (_, address, policy_id, asset_name, expected) ->
      ([], bytes_placeholders_of_operand policy_id,
       token_name_placeholders_of_operand asset_name,
       integer_placeholders_of_operand expected, [],
       [],
       data_placeholders_of_operand address)
  | BlasterInputsAtScriptHashAssetCount
      (script_hash, policy_id, asset_name, expected)
  | BlasterReferenceInputsAtScriptHashAssetCount
      (script_hash, policy_id, asset_name, expected)
  | BlasterOutputsAtScriptHashAssetCount
      (script_hash, policy_id, asset_name, expected) ->
      ([], bytes_placeholders_of_operand policy_id,
       token_name_placeholders_of_operand asset_name,
       integer_placeholders_of_count_expectation expected, [],
       script_hash_placeholders_of_operand script_hash, [])
  | BlasterInputsAtScriptHashAssetTotalQuantity
      (script_hash, policy_id, asset_name, expected) ->
      ([], bytes_placeholders_of_operand policy_id,
       token_name_placeholders_of_operand asset_name,
       integer_placeholders_of_operand expected, [],
       script_hash_placeholders_of_operand script_hash, [])
  | BlasterReferenceInputsAtScriptHashAssetTotalQuantity
      (script_hash, policy_id, asset_name, expected) ->
      ([], bytes_placeholders_of_operand policy_id,
       token_name_placeholders_of_operand asset_name,
       integer_placeholders_of_operand expected, [],
       script_hash_placeholders_of_operand script_hash, [])
  | BlasterOutputsAtScriptHashAssetTotalQuantity
      (script_hash, policy_id, asset_name, expected) ->
      ([], bytes_placeholders_of_operand policy_id,
       token_name_placeholders_of_operand asset_name,
       integer_placeholders_of_operand expected, [],
       script_hash_placeholders_of_operand script_hash, [])
  | BlasterInputsAtScriptHashLovelaceTotalQuantity
      (script_hash, expected)
  | BlasterReferenceInputsAtScriptHashLovelaceTotalQuantity
      (script_hash, expected)
  | BlasterOutputsAtScriptHashLovelaceTotalQuantity
      (script_hash, expected) ->
      ([], [], [], integer_placeholders_of_operand expected, [],
       script_hash_placeholders_of_operand script_hash, [])
  | BlasterInputsAtScriptHashLovelaceAtLeastCount
      (script_hash, minimum, count)
  | BlasterReferenceInputsAtScriptHashLovelaceAtLeastCount
      (script_hash, minimum, count)
  | BlasterOutputsAtScriptHashLovelaceAtLeastCount
      (script_hash, minimum, count) ->
      ([], [], [],
       integer_placeholders_of_operand minimum
       @ integer_placeholders_of_count_expectation count, [],
       script_hash_placeholders_of_operand script_hash, [])
  | BlasterOutputsAtScriptHashDatumFieldEqualsCount
      (script_hash, _, expected, count) ->
      ([], [], [], integer_placeholders_of_count_expectation count, [],
       script_hash_placeholders_of_operand script_hash,
       data_placeholders_of_operand expected)
  | BlasterOutputsAtScriptHashDatumFieldCompareCount
      (script_hash, _, _, expected, count) ->
      ([], [], [],
       integer_placeholders_of_operand expected
       @ integer_placeholders_of_count_expectation count,
       [], script_hash_placeholders_of_operand script_hash, [])
  | BlasterOutputsAtScriptHashDatumFieldConstrTagCount
      (script_hash, _, expected, count) ->
      ([], [], [], integer_placeholders_of_operand expected
       @ integer_placeholders_of_count_expectation count, [],
       script_hash_placeholders_of_operand script_hash, [])
  | BlasterInputsAtScriptHashDatumFromCount
      (script_hash, source, replacements, count) ->
      let replacement_operands =
        datum_replacement_operands program source replacements
      in
      ([], [], [], integer_placeholders_of_count_expectation count, [],
       script_hash_placeholders_of_operand script_hash,
       List.concat_map data_placeholders_of_operand replacement_operands)
  | BlasterReferenceInputsAtScriptHashDatumFromCount
      (script_hash, source, replacements, count) ->
      let replacement_operands =
        datum_replacement_operands program source replacements
      in
      ([], [], [], integer_placeholders_of_count_expectation count, [],
       script_hash_placeholders_of_operand script_hash,
       List.concat_map data_placeholders_of_operand replacement_operands)
  | BlasterOutputsAtScriptHashDatumFromCount
      (script_hash, source, replacements, count) ->
      let replacement_operands =
        datum_replacement_operands program source replacements
      in
      ([], [], [], integer_placeholders_of_count_expectation count, [],
       script_hash_placeholders_of_operand script_hash,
       List.concat_map data_placeholders_of_operand replacement_operands)
  | BlasterInputsAtScriptHashDatumHashCount
      (script_hash, expected, count) ->
      let _ = datum_hash_placeholders_of_operand expected in
      ([], [], [], integer_placeholders_of_count_expectation count, [],
       script_hash_placeholders_of_operand script_hash, [])
  | BlasterReferenceInputsAtScriptHashDatumHashCount
      (script_hash, expected, count) ->
      let _ = datum_hash_placeholders_of_operand expected in
      ([], [], [], integer_placeholders_of_count_expectation count, [],
       script_hash_placeholders_of_operand script_hash, [])
  | BlasterOutputsAtScriptHashDatumHashCount
      (script_hash, expected, count) ->
      let _ = datum_hash_placeholders_of_operand expected in
      ([], [], [], integer_placeholders_of_count_expectation count, [],
       script_hash_placeholders_of_operand script_hash, [])
  | BlasterOutputsAtAddressLovelaceAtLeastCount
      (address, minimum, count) ->
      ([], [], [],
       integer_placeholders_of_operand minimum
       @ integer_placeholders_of_count_expectation count, [],
       [],
       data_placeholders_of_operand address)
  | BlasterInputsAtAddressCount (address, expected)
  | BlasterReferenceInputsAtAddressCount (address, expected)
  | BlasterOutputsAtAddressCount (address, expected) ->
      ([], [], [], integer_placeholders_of_count_expectation expected, [], [],
       data_placeholders_of_operand address)
  | BlasterInputsAtAddressLovelaceAtLeastCount
      (address, minimum, count) ->
      ([], [], [],
       integer_placeholders_of_operand minimum
       @ integer_placeholders_of_count_expectation count, [],
       [],
       data_placeholders_of_operand address)
  | BlasterReferenceInputsAtAddressLovelaceAtLeastCount
      (address, minimum, count) ->
      ([], [], [],
       integer_placeholders_of_operand minimum
       @ integer_placeholders_of_count_expectation count, [],
       [],
       data_placeholders_of_operand address)
  | BlasterOutputsAtAddressLovelaceTotalQuantity
      (address, expected)
  | BlasterInputsAtAddressLovelaceTotalQuantity
      (address, expected)
  | BlasterReferenceInputsAtAddressLovelaceTotalQuantity
      (address, expected) ->
      ([], [], [], integer_placeholders_of_operand expected, [], [],
       data_placeholders_of_operand address)
  | BlasterOutputsAtAddressAssetCount
      (address, policy_id, asset_name, expected) ->
      ([], bytes_placeholders_of_operand policy_id,
       token_name_placeholders_of_operand asset_name,
       integer_placeholders_of_count_expectation expected, [],
       [],
       data_placeholders_of_operand address)
  | BlasterOutputsAtAddressAssetTotalQuantity
      (address, policy_id, asset_name, expected) ->
      ([], bytes_placeholders_of_operand policy_id,
       token_name_placeholders_of_operand asset_name,
       integer_placeholders_of_operand expected, [],
       [],
       data_placeholders_of_operand address)
  | BlasterInputsAtAddressAssetCount
      (address, policy_id, asset_name, expected) ->
      ([], bytes_placeholders_of_operand policy_id,
       token_name_placeholders_of_operand asset_name,
       integer_placeholders_of_count_expectation expected, [],
       [],
       data_placeholders_of_operand address)
  | BlasterInputsAtAddressAssetTotalQuantity
      (address, policy_id, asset_name, expected) ->
      ([], bytes_placeholders_of_operand policy_id,
       token_name_placeholders_of_operand asset_name,
       integer_placeholders_of_operand expected, [],
       [],
       data_placeholders_of_operand address)
  | BlasterReferenceInputsAtAddressAssetCount
      (address, policy_id, asset_name, expected) ->
      ([], bytes_placeholders_of_operand policy_id,
       token_name_placeholders_of_operand asset_name,
       integer_placeholders_of_count_expectation expected, [],
       [],
       data_placeholders_of_operand address)
  | BlasterReferenceInputsAtAddressAssetTotalQuantity
      (address, policy_id, asset_name, expected) ->
      ([], bytes_placeholders_of_operand policy_id,
       token_name_placeholders_of_operand asset_name,
       integer_placeholders_of_operand expected, [],
       [],
       data_placeholders_of_operand address)
  | BlasterInputsAtAddressDatumFieldEqualsCount
      (address, _, expected, count)
  | BlasterReferenceInputsAtAddressDatumFieldEqualsCount
      (address, _, expected, count) ->
      ([], [], [], integer_placeholders_of_count_expectation count, [], [],
       data_placeholders_of_operand address
       @ data_placeholders_of_operand expected)
  | BlasterInputsAtAddressDatumFieldCompareCount
      (address, _, _, expected, count)
  | BlasterReferenceInputsAtAddressDatumFieldCompareCount
      (address, _, _, expected, count) ->
      ([], [], [],
       integer_placeholders_of_operand expected
       @ integer_placeholders_of_count_expectation count,
       [], [], data_placeholders_of_operand address)
  | BlasterInputsAtAddressDatumFieldConstrTagCount
      (address, _, expected, count)
  | BlasterReferenceInputsAtAddressDatumFieldConstrTagCount
      (address, _, expected, count) ->
      ([], [], [],
       integer_placeholders_of_operand expected
       @ integer_placeholders_of_count_expectation count,
       [], [], data_placeholders_of_operand address)
  | BlasterOutputsAtAddressDatumFieldEqualsCount
      (address, _, expected, count) ->
      ([], [], [], integer_placeholders_of_count_expectation count, [], [],
       data_placeholders_of_operand address
       @ data_placeholders_of_operand expected)
  | BlasterOutputsAtAddressDatumFieldCompareCount
      (address, _, _, expected, count) ->
      ([], [], [],
       integer_placeholders_of_operand expected
       @ integer_placeholders_of_count_expectation count,
       [], [], data_placeholders_of_operand address)
  | BlasterOutputsAtAddressDatumFieldConstrTagCount
      (address, _, expected, count) ->
      ([], [], [],
       integer_placeholders_of_operand expected
       @ integer_placeholders_of_count_expectation count,
       [], [], data_placeholders_of_operand address)
  | BlasterInputsAtAddressDatumFromCount
      (address, source, replacements, count)
  | BlasterReferenceInputsAtAddressDatumFromCount
      (address, source, replacements, count)
  | BlasterOutputsAtAddressDatumFromCount
      (address, source, replacements, count) ->
      let replacement_operands =
        datum_replacement_operands
          ~context:"AT ADDRESS" program source replacements
      in
      ([], [], [], integer_placeholders_of_count_expectation count, [], [],
       data_placeholders_of_operand address
       @ List.concat_map data_placeholders_of_operand replacement_operands)
  | BlasterInputsAtAddressDatumHashCount
      (address, expected, count)
  | BlasterReferenceInputsAtAddressDatumHashCount
      (address, expected, count)
  | BlasterOutputsAtAddressDatumHashCount
      (address, expected, count) ->
      let _ = datum_hash_placeholders_of_operand expected in
      ([], [], [], integer_placeholders_of_count_expectation count, [],
       [], data_placeholders_of_operand address)
  | BlasterCurrentDatumIs expected ->
      ([], [], [], [], [], [], data_placeholders_of_operand expected)
  | BlasterCurrentDatumConstrTagIs expected ->
      ([], [], [], integer_placeholders_of_operand expected, [], [], [])
  | BlasterCurrentDatumDataFieldEquals (_, expected) ->
      ([], [], [], [], [], [], data_placeholders_of_operand expected)
  | BlasterCurrentDatumDataFieldCompare (_, _, expected) ->
      ([], [], [], integer_placeholders_of_operand expected, [], [], [])
  | BlasterCurrentDatumDataFieldConstrTagIs (_, expected) ->
      ([], [], [], integer_placeholders_of_operand expected, [], [], [])
  | BlasterCurrentRedeemerIs expected ->
      ([], [], [], [], [], [], data_placeholders_of_operand expected)
  | BlasterCurrentRedeemerConstrTagIs expected ->
      ([], [], [], integer_placeholders_of_operand expected, [], [], [])
  | BlasterCurrentRedeemerDataFieldEquals (_, expected) ->
      ([], [], [], [], [], [], data_placeholders_of_operand expected)
  | BlasterCurrentRedeemerDataFieldCompare (_, _, expected) ->
      ([], [], [], integer_placeholders_of_operand expected, [], [], [])
  | BlasterCurrentRedeemerDataFieldConstrTagIs (_, expected) ->
      ([], [], [], integer_placeholders_of_operand expected, [], [], [])
  | BlasterCurrentPolicyIdIs expected ->
      ([], bytes_placeholders_of_operand expected, [], [], [], [], [])
  | BlasterCurrentSpendingUtxoIs expected ->
      ([], [], [], [], [expected], [], [])
  | BlasterCurrentSpendingUtxoIsInput _ ->
      ([], [], [], [], [], [], [])
  | BlasterCurrentCertificateIs expected ->
      ([], [], [], [], [], [], data_placeholders_of_operand expected)
  | BlasterCurrentCertificateConstrTagIs expected ->
      ([], [], [], integer_placeholders_of_operand expected, [], [], [])
  | BlasterCurrentCertificateDataFieldEquals (_, expected) ->
      ([], [], [], [], [], [], data_placeholders_of_operand expected)
  | BlasterCurrentCertificateDataFieldCompare (_, _, expected) ->
      ([], [], [], integer_placeholders_of_operand expected, [], [], [])
  | BlasterCurrentCertificateDataFieldConstrTagIs (_, expected) ->
      ([], [], [], integer_placeholders_of_operand expected, [], [], [])
  | BlasterCurrentCertIndexIs expected ->
      ([], [], [], integer_placeholders_of_operand expected, [], [], [])
  | BlasterCurrentCertIndexCompare (_, expected) ->
      ([], [], [], integer_placeholders_of_operand expected, [], [], [])
  | BlasterCurrentProposalActionIs expected ->
      ([], [], [], [], [], [], data_placeholders_of_operand expected)
  | BlasterCurrentProposalActionConstrTagIs expected ->
      ([], [], [], integer_placeholders_of_operand expected, [], [], [])
  | BlasterCurrentProposalActionDataFieldEquals (_, expected) ->
      ([], [], [], [], [], [], data_placeholders_of_operand expected)
  | BlasterCurrentProposalActionDataFieldCompare (_, _, expected) ->
      ([], [], [], integer_placeholders_of_operand expected, [], [], [])
  | BlasterCurrentProposalActionDataFieldConstrTagIs (_, expected) ->
      ([], [], [], integer_placeholders_of_operand expected, [], [], [])
  | BlasterCurrentProposalIs expected ->
      ([], [], [], [], [], [], data_placeholders_of_operand expected)
  | BlasterCurrentProposalConstrTagIs expected ->
      ([], [], [], integer_placeholders_of_operand expected, [], [], [])
  | BlasterCurrentProposalDataFieldEquals (_, expected) ->
      ([], [], [], [], [], [], data_placeholders_of_operand expected)
  | BlasterCurrentProposalDataFieldCompare (_, _, expected) ->
      ([], [], [], integer_placeholders_of_operand expected, [], [], [])
  | BlasterCurrentProposalDataFieldConstrTagIs (_, expected) ->
      ([], [], [], integer_placeholders_of_operand expected, [], [], [])
  | BlasterCurrentProposalIndexIs expected ->
      ([], [], [], integer_placeholders_of_operand expected, [], [], [])
  | BlasterCurrentProposalIndexCompare (_, expected) ->
      ([], [], [], integer_placeholders_of_operand expected, [], [], [])
  | BlasterCurrentStakeCredentialIs expected ->
      ([], [], [], [], [], [], data_placeholders_of_operand expected)
  | BlasterCurrentStakeCredentialConstrTagIs expected ->
      ([], [], [], integer_placeholders_of_operand expected, [], [], [])
  | BlasterCurrentStakeCredentialKeyHashIs expected ->
      (pubkey_placeholders_of_operand expected, [], [], [], [], [], [])
  | BlasterCurrentStakeCredentialScriptHashIs expected ->
      ([], [], [], [], [], script_hash_placeholders_of_operand expected, [])
  | BlasterCurrentStakeCredentialDataFieldEquals (_, expected) ->
      ([], [], [], [], [], [], data_placeholders_of_operand expected)
  | BlasterCurrentStakeCredentialDataFieldCompare (_, _, expected) ->
      ([], [], [], integer_placeholders_of_operand expected, [], [], [])
  | BlasterCurrentStakeCredentialDataFieldConstrTagIs (_, expected) ->
      ([], [], [], integer_placeholders_of_operand expected, [], [], [])
  | BlasterCurrentVoterIs expected ->
      ([], [], [], [], [], [], data_placeholders_of_operand expected)
  | BlasterCurrentVoterConstrTagIs expected ->
      ([], [], [], integer_placeholders_of_operand expected, [], [], [])
  | BlasterCurrentVoterDataFieldEquals (_, expected) ->
      ([], [], [], [], [], [], data_placeholders_of_operand expected)
  | BlasterCurrentVoterDataFieldCompare (_, _, expected) ->
      ([], [], [], integer_placeholders_of_operand expected, [], [], [])
  | BlasterCurrentVoterDataFieldConstrTagIs (_, expected) ->
      ([], [], [], integer_placeholders_of_operand expected, [], [], [])
  | BlasterCurrentVoterCommitteeKeyHashIs expected ->
      (pubkey_placeholders_of_operand expected, [], [], [], [], [], [])
  | BlasterCurrentVoterCommitteeScriptHashIs expected ->
      ([], [], [], [], [], script_hash_placeholders_of_operand expected, [])
  | BlasterCurrentVoterDRepKeyHashIs expected ->
      (pubkey_placeholders_of_operand expected, [], [], [], [], [], [])
  | BlasterCurrentVoterDRepScriptHashIs expected ->
      ([], [], [], [], [], script_hash_placeholders_of_operand expected, [])
  | BlasterCurrentVoterStakePoolKeyHashIs expected ->
      (pubkey_placeholders_of_operand expected, [], [], [], [], [], [])
  | BlasterMintCurrentPolicyAssetCount expected ->
      ([], [], [], integer_placeholders_of_count_expectation expected, [], [],
       [])
  | BlasterMintPolicyAssetCount (policy_id, expected) ->
      ([], bytes_placeholders_of_operand policy_id, [],
       integer_placeholders_of_count_expectation expected, [], [], [])
  | BlasterMintCurrentPolicyTotalQuantity expected ->
      ([], [], [], integer_placeholders_of_operand expected, [], [], [])
  | BlasterMintCurrentPolicyAssetTotalQuantity (asset_name, expected) ->
      ([], [], token_name_placeholders_of_operand asset_name,
       integer_placeholders_of_operand expected, [], [], [])
  | BlasterMintAssetTotalQuantity (policy_id, asset_name, expected) ->
      ([], bytes_placeholders_of_operand policy_id,
       token_name_placeholders_of_operand asset_name,
       integer_placeholders_of_operand expected, [], [], [])

let rec function_argument_placeholders operands =
  operands
  |> List.fold_left
       (fun (bytes, ints, datas) -> function
          | OpFunctionCall (name, args)
            when Option.is_some (lean_hash_function_name name) ->
              let nested_bytes, nested_ints, nested_datas =
                function_argument_placeholders args
              in
              (List.concat_map bytes_placeholders_of_operand args
               @ nested_bytes @ bytes,
               nested_ints @ ints,
               nested_datas @ datas)
          | OpFunctionCall (name, args)
            when is_append_bytestring_function_name name ->
              let nested_bytes, nested_ints, nested_datas =
                function_argument_placeholders args
              in
              (List.concat_map bytes_placeholders_of_operand args
               @ nested_bytes @ bytes,
               nested_ints @ ints,
               nested_datas @ datas)
          | OpFunctionCall (name, args)
            when is_slice_bytestring_function_name name ->
              let nested_bytes, nested_ints, nested_datas =
                function_argument_placeholders args
              in
              (match args with
               | [start; length; bytes_arg] ->
                   (bytes_placeholders_of_operand bytes_arg
                    @ nested_bytes @ bytes,
                    integer_placeholders_of_operand start
                    @ integer_placeholders_of_operand length
                    @ nested_ints @ ints,
                    nested_datas @ datas)
               | _ -> (nested_bytes @ bytes, nested_ints @ ints,
                       nested_datas @ datas))
          | OpFunctionCall (name, args)
            when is_cons_bytestring_function_name name ->
              let nested_bytes, nested_ints, nested_datas =
                function_argument_placeholders args
              in
              (match args with
               | [byte; bytes_arg] ->
                   (bytes_placeholders_of_operand bytes_arg
                    @ nested_bytes @ bytes,
                    integer_placeholders_of_operand byte
                    @ nested_ints @ ints,
                    nested_datas @ datas)
               | _ -> (nested_bytes @ bytes, nested_ints @ ints,
                       nested_datas @ datas))
          | OpFunctionCall (name, args)
            when is_length_bytestring_function_name name ->
              let nested_bytes, nested_ints, nested_datas =
                function_argument_placeholders args
              in
              (List.concat_map bytes_placeholders_of_operand args
               @ nested_bytes @ bytes,
               nested_ints @ ints,
               nested_datas @ datas)
          | OpFunctionCall (name, args)
            when is_index_bytestring_function_name name ->
              let nested_bytes, nested_ints, nested_datas =
                function_argument_placeholders args
              in
              (match args with
               | [bytes_arg; index] ->
                   (bytes_placeholders_of_operand bytes_arg
                    @ nested_bytes @ bytes,
                    integer_placeholders_of_operand index
                    @ nested_ints @ ints,
                    nested_datas @ datas)
               | _ -> (nested_bytes @ bytes, nested_ints @ ints,
                       nested_datas @ datas))
          | OpFunctionCall (name, args)
            when is_value_asset_function_name name ->
              let nested_bytes, nested_ints, nested_datas =
                function_argument_placeholders args
              in
              (match is_indexed_value_asset_function_name name, args with
               | false, [policy_id; _asset_name] ->
                   (bytes_placeholders_of_operand policy_id
                    @ nested_bytes @ bytes,
                    nested_ints @ ints,
                    nested_datas @ datas)
               | true, [_index; policy_id; _asset_name] ->
                   (bytes_placeholders_of_operand policy_id
                    @ nested_bytes @ bytes,
                    nested_ints @ ints,
                    nested_datas @ datas)
               | _ -> (nested_bytes @ bytes, nested_ints @ ints,
                       nested_datas @ datas))
          | OpFunctionCall (name, args)
            when is_value_paid_to_pubkey_function_name name ->
              let nested_bytes, nested_ints, nested_datas =
                function_argument_placeholders args
              in
              (match args with
               | [_pubkey_hash; policy_id; _asset_name] ->
                   (bytes_placeholders_of_operand policy_id
                    @ nested_bytes @ bytes,
                    nested_ints @ ints,
                    nested_datas @ datas)
               | _ -> (nested_bytes @ bytes, nested_ints @ ints,
                       nested_datas @ datas))
          | OpFunctionCall (name, args)
            when is_count_signatures_in_function_name name ->
              let nested_bytes, nested_ints, nested_datas =
                function_argument_placeholders args
              in
              let present_ints =
                match count_signature_pairs_of_args args with
                | Some pairs ->
                    List.concat_map
                      (fun (present, _) ->
                         integer_placeholders_of_operand present)
                      pairs
                | None -> []
              in
              (nested_bytes @ bytes,
               present_ints @ nested_ints @ ints,
               nested_datas @ datas)
          | OpFunctionCall (name, args)
            when is_sum_value_at_script_function_name name ->
              let nested_bytes, nested_ints, nested_datas =
                function_argument_placeholders args
              in
              (match args with
               | [_script_hash; policy_id; _asset_name] ->
                   (bytes_placeholders_of_operand policy_id
                    @ nested_bytes @ bytes,
                    nested_ints @ ints,
                    nested_datas @ datas)
               | _ -> (nested_bytes @ bytes, nested_ints @ ints,
                       nested_datas @ datas))
          | OpFunctionCall (name, args)
            when is_sum_output_value_at_address_function_name name ->
              let nested_bytes, nested_ints, nested_datas =
                function_argument_placeholders args
              in
              (match args with
               | [address; policy_id; _asset_name] ->
                   (bytes_placeholders_of_operand policy_id
                    @ nested_bytes @ bytes,
                    nested_ints @ ints,
                    data_placeholders_of_operand address
                    @ nested_datas @ datas)
               | _ -> (nested_bytes @ bytes, nested_ints @ ints,
                       nested_datas @ datas))
          | OpFunctionCall (name, args)
            when is_sum_input_value_at_address_function_name name ->
              let nested_bytes, nested_ints, nested_datas =
                function_argument_placeholders args
              in
              (match args with
               | [address; policy_id; _asset_name] ->
                   (bytes_placeholders_of_operand policy_id
                    @ nested_bytes @ bytes,
                    nested_ints @ ints,
                    data_placeholders_of_operand address
                    @ nested_datas @ datas)
               | _ -> (nested_bytes @ bytes, nested_ints @ ints,
                       nested_datas @ datas))
          | OpFunctionCall (name, args)
            when is_count_tx_outputs_at_address_lovelace_at_least_function_name name ->
              let nested_bytes, nested_ints, nested_datas =
                function_argument_placeholders args
              in
              (match args with
               | [address; minimum] ->
                   (nested_bytes @ bytes,
                    integer_placeholders_of_operand minimum
                    @ nested_ints @ ints,
                    data_placeholders_of_operand address
                    @ nested_datas @ datas)
               | _ -> (nested_bytes @ bytes, nested_ints @ ints,
                       nested_datas @ datas))
          | OpFunctionCall (name, args)
            when is_count_tx_inputs_at_address_lovelace_at_least_function_name name ->
              let nested_bytes, nested_ints, nested_datas =
                function_argument_placeholders args
              in
              (match args with
               | [address; minimum] ->
                   (nested_bytes @ bytes,
                    integer_placeholders_of_operand minimum
                    @ nested_ints @ ints,
                    data_placeholders_of_operand address
                    @ nested_datas @ datas)
               | _ -> (nested_bytes @ bytes, nested_ints @ ints,
                       nested_datas @ datas))
          | OpFunctionCall (name, args)
            when is_bytestring_to_integer_function_name name ->
              let nested_bytes, nested_ints, nested_datas =
                function_argument_placeholders args
              in
              ((match args with
                | [_endian; bytes_arg] ->
                    bytes_placeholders_of_operand bytes_arg
                | _ -> [])
               @ nested_bytes @ bytes,
               nested_ints @ ints,
               nested_datas @ datas)
          | OpFunctionCall (name, args)
            when is_un_i_data_function_name name ->
              let nested_bytes, nested_ints, nested_datas =
                function_argument_placeholders args
              in
              (nested_bytes @ bytes,
               nested_ints @ ints,
               List.concat_map data_placeholders_of_operand args
               @ nested_datas @ datas)
          | OpFunctionCall (name, args)
            when Option.is_some (lean_binary_integer_function_name name) ->
              let nested_bytes, nested_ints, nested_datas =
                function_argument_placeholders args
              in
              (nested_bytes @ bytes,
               List.concat_map integer_placeholders_of_operand args
               @ nested_ints @ ints,
               nested_datas @ datas)
          | OpFunctionCall (name, args)
            when Option.is_some (lean_bool_integer_function_name name) ->
              let nested_bytes, nested_ints, nested_datas =
                function_argument_placeholders args
              in
              (nested_bytes @ bytes,
               List.concat_map integer_placeholders_of_operand args
               @ nested_ints @ ints,
               nested_datas @ datas)
          | OpFunctionCall (name, args)
            when is_integer_to_bytestring_function_name name ->
              let nested_bytes, nested_ints, nested_datas =
                function_argument_placeholders args
              in
              (nested_bytes @ bytes,
               List.concat_map
                 (function
                   | OpBool _ -> []
                   | arg -> integer_placeholders_of_operand arg)
                 args
               @ nested_ints @ ints,
               nested_datas @ datas)
          | OpFunctionCall (name, args)
            when is_replicate_byte_function_name name ->
              let nested_bytes, nested_ints, nested_datas =
                function_argument_placeholders args
              in
              (nested_bytes @ bytes,
               List.concat_map integer_placeholders_of_operand args
               @ nested_ints @ ints,
               nested_datas @ datas)
          | OpFunctionCall (name, args)
            when Option.is_some
                   (lean_binary_bitwise_bytestring_function_name name) ->
              let nested_bytes, nested_ints, nested_datas =
                function_argument_placeholders args
              in
              (match args with
               | [OpBool _; left; right] ->
                   (bytes_placeholders_of_operand left
                    @ bytes_placeholders_of_operand right
                    @ nested_bytes @ bytes,
                    nested_ints @ ints,
                    nested_datas @ datas)
               | _ -> (nested_bytes @ bytes, nested_ints @ ints,
                       nested_datas @ datas))
          | OpFunctionCall (name, args)
            when is_complement_bytestring_function_name name ->
              let nested_bytes, nested_ints, nested_datas =
                function_argument_placeholders args
              in
              (List.concat_map bytes_placeholders_of_operand args
               @ nested_bytes @ bytes,
               nested_ints @ ints,
               nested_datas @ datas)
          | OpFunctionCall (name, args)
            when Option.is_some
                   (lean_integer_shift_bytestring_function_name name) ->
              let nested_bytes, nested_ints, nested_datas =
                function_argument_placeholders args
              in
              (match args with
               | [bytes_arg; amount] ->
                   (bytes_placeholders_of_operand bytes_arg
                    @ nested_bytes @ bytes,
                    integer_placeholders_of_operand amount
                    @ nested_ints @ ints,
                    nested_datas @ datas)
               | _ -> (nested_bytes @ bytes, nested_ints @ ints,
                       nested_datas @ datas))
          | OpFunctionCall (name, args)
            when is_write_bit_bytestring_function_name name ->
              let nested_bytes, nested_ints, nested_datas =
                function_argument_placeholders args
              in
              (match args with
               | [bytes_arg; index; _] ->
                   (bytes_placeholders_of_operand bytes_arg
                    @ nested_bytes @ bytes,
                    integer_placeholders_of_operand index
                    @ nested_ints @ ints,
                    nested_datas @ datas)
               | _ -> (nested_bytes @ bytes, nested_ints @ ints,
                       nested_datas @ datas))
          | OpFunctionCall (name, args)
            when is_un_b_data_function_name name ->
              let nested_bytes, nested_ints, nested_datas =
                function_argument_placeholders args
              in
              (nested_bytes @ bytes,
               nested_ints @ ints,
               List.concat_map data_placeholders_of_operand args
               @ nested_datas @ datas)
          | OpFunctionCall (name, args)
            when is_bls_g1_compress_function_name name ->
              let nested_bytes, nested_ints, nested_datas =
                function_argument_placeholders args
              in
              (match args with
               | [arg] ->
                   let g1_bytes, g1_ints =
                     bls_g1_placeholders_of_operand arg
                   in
                   (g1_bytes @ nested_bytes @ bytes,
                    g1_ints @ nested_ints @ ints,
                    nested_datas @ datas)
               | _ -> (nested_bytes @ bytes, nested_ints @ ints,
                       nested_datas @ datas))
          | OpFunctionCall (name, args)
            when is_bls_g2_compress_function_name name ->
              let nested_bytes, nested_ints, nested_datas =
                function_argument_placeholders args
              in
              (match args with
               | [arg] ->
                   let g2_bytes, g2_ints =
                     bls_g2_placeholders_of_operand arg
                   in
                   (g2_bytes @ nested_bytes @ bytes,
                    g2_ints @ nested_ints @ ints,
                    nested_datas @ datas)
               | _ -> (nested_bytes @ bytes, nested_ints @ ints,
                       nested_datas @ datas))
          | OpFunctionCall (name, args)
            when is_test_bit_bytestring_function_name name ->
              let nested_bytes, nested_ints, nested_datas =
                function_argument_placeholders args
              in
              (match args with
               | [bytes_arg; index] ->
                   (bytes_placeholders_of_operand bytes_arg
                    @ nested_bytes @ bytes,
                    integer_placeholders_of_operand index
                    @ nested_ints @ ints,
                    nested_datas @ datas)
               | _ -> (nested_bytes @ bytes, nested_ints @ ints,
                       nested_datas @ datas))
          | OpFunctionCall (name, args)
            when is_serialise_data_function_name name ->
              let nested_bytes, nested_ints, nested_datas =
                function_argument_placeholders args
              in
              (nested_bytes @ bytes,
               nested_ints @ ints,
               List.concat_map data_placeholders_of_operand args
               @ nested_datas @ datas)
          | OpFunctionCall (name, args)
            when is_i_data_function_name name ->
              let nested_bytes, nested_ints, nested_datas =
                function_argument_placeholders args
              in
              (nested_bytes @ bytes,
               List.concat_map integer_placeholders_of_operand args
               @ nested_ints @ ints,
               nested_datas @ datas)
          | OpFunctionCall (name, args)
            when is_b_data_function_name name ->
              let nested_bytes, nested_ints, nested_datas =
                function_argument_placeholders args
              in
              (List.filter_map
                 (function
                   | OpLiteral _ | OpInteger _ -> None
                   | operand -> Some operand)
                 args
               @ nested_bytes @ bytes,
               nested_ints @ ints,
               nested_datas @ datas)
          | OpFunctionCall (name, args)
            when is_list_data_function_name name ->
              let nested_bytes, nested_ints, nested_datas =
                function_argument_placeholders args
              in
              (nested_bytes @ bytes,
               nested_ints @ ints,
               List.concat_map data_placeholders_of_operand args
               @ nested_datas @ datas)
          | OpFunctionCall (name, args)
            when is_constr_data_function_name name ->
              let nested_bytes, nested_ints, nested_datas =
                function_argument_placeholders args
              in
              (match args with
               | [tag; fields] ->
                   (nested_bytes @ bytes,
                    integer_placeholders_of_operand tag
                    @ nested_ints @ ints,
                    data_placeholders_of_operand fields
                    @ nested_datas @ datas)
               | _ ->
                   (nested_bytes @ bytes,
                    nested_ints @ ints,
                    nested_datas @ datas))
          | OpFunctionCall (name, args)
            when is_head_list_function_name name
              || is_tail_list_function_name name ->
              let nested_bytes, nested_ints, nested_datas =
                function_argument_placeholders args
              in
              (match args with
               | [arg] ->
                   (nested_bytes @ bytes,
                    nested_ints @ ints,
                    data_placeholders_of_operand arg
                    @ nested_datas @ datas)
               | _ ->
                   (nested_bytes @ bytes,
                    nested_ints @ ints,
                    nested_datas @ datas))
          | OpFunctionCall (name, args)
            when is_data_constr_tag_function_name name ->
              let nested_bytes, nested_ints, nested_datas =
                function_argument_placeholders args
              in
              (nested_bytes @ bytes,
               nested_ints @ ints,
               List.concat_map data_placeholders_of_operand args
               @ nested_datas @ datas)
          | OpFunctionCall (name, args)
            when is_data_constr_field_data_function_name name
              || is_data_constr_field_int_function_name name
              || is_data_constr_field_bytes_function_name name ->
              let nested_bytes, nested_ints, nested_datas =
                function_argument_placeholders args
              in
              (nested_bytes @ bytes,
               nested_ints @ ints,
               List.concat_map data_placeholders_of_operand args
               @ nested_datas @ datas)
          | _ -> (bytes, ints, datas))
       ([], [], [])

let rec function_argument_token_name_placeholders operands =
  operands
  |> List.fold_left
       (fun token_names -> function
          | OpFunctionCall (name, args) ->
              let nested_token_names =
                function_argument_token_name_placeholders args
              in
              if is_value_asset_function_name name then
                match is_indexed_value_asset_function_name name, args with
                | false, [_policy_id; asset_name] ->
                    (match asset_name with
                     | OpLiteral _ | OpInteger _ -> []
                     | operand -> [operand])
                    @ nested_token_names @ token_names
                | true, [_index; _policy_id; asset_name] ->
                    (match asset_name with
                     | OpLiteral _ | OpInteger _ -> []
                     | operand -> [operand])
                    @ nested_token_names @ token_names
                | _ -> nested_token_names @ token_names
              else if is_value_paid_to_pubkey_function_name name then
                match args with
                | [_pubkey_hash; _policy_id; asset_name] ->
                    (match asset_name with
                     | OpLiteral _ | OpInteger _ -> []
                     | operand -> [operand])
                    @ nested_token_names @ token_names
                | _ -> nested_token_names @ token_names
              else if is_sum_value_at_script_function_name name then
                match args with
                | [_script_hash; _policy_id; asset_name] ->
                    (match asset_name with
                     | OpLiteral _ | OpInteger _ -> []
                     | operand -> [operand])
                    @ nested_token_names @ token_names
                | _ -> nested_token_names @ token_names
              else if is_sum_output_value_at_address_function_name name then
                match args with
                | [_address; _policy_id; asset_name] ->
                    (match asset_name with
                     | OpLiteral _ | OpInteger _ -> []
                     | operand -> [operand])
                    @ nested_token_names @ token_names
                | _ -> nested_token_names @ token_names
              else if is_sum_input_value_at_address_function_name name then
                match args with
                | [_address; _policy_id; asset_name] ->
                    (match asset_name with
                     | OpLiteral _ | OpInteger _ -> []
                     | operand -> [operand])
                    @ nested_token_names @ token_names
                | _ -> nested_token_names @ token_names
              else
                nested_token_names @ token_names
          | _ -> token_names)
       []

let safe_bytes_placeholders_of_function_argument = function
  | OpLiteral _ | OpInteger _ -> []
  | operand -> [operand]

let rec value_asset_function_bytes_placeholders operands =
  operands
  |> List.fold_left
       (fun bytes -> function
          | OpFunctionCall (name, args) ->
              let nested_bytes =
                value_asset_function_bytes_placeholders args
              in
              if is_value_asset_function_name name then
                match is_indexed_value_asset_function_name name, args with
                | false, [policy_id; _asset_name] ->
                    safe_bytes_placeholders_of_function_argument policy_id
                    @ nested_bytes @ bytes
                | true, [_index; policy_id; _asset_name] ->
                    safe_bytes_placeholders_of_function_argument policy_id
                    @ nested_bytes @ bytes
                | _ -> nested_bytes @ bytes
              else if is_value_paid_to_pubkey_function_name name then
                match args with
                | [_pubkey_hash; policy_id; _asset_name] ->
                    safe_bytes_placeholders_of_function_argument policy_id
                    @ nested_bytes @ bytes
                | _ -> nested_bytes @ bytes
              else if is_sum_value_at_script_function_name name then
                match args with
                | [_script_hash; policy_id; _asset_name] ->
                    safe_bytes_placeholders_of_function_argument policy_id
                    @ nested_bytes @ bytes
                | _ -> nested_bytes @ bytes
              else if is_sum_output_value_at_address_function_name name then
                match args with
                | [_address; policy_id; _asset_name] ->
                    safe_bytes_placeholders_of_function_argument policy_id
                    @ nested_bytes @ bytes
                | _ -> nested_bytes @ bytes
              else if is_sum_input_value_at_address_function_name name then
                match args with
                | [_address; policy_id; _asset_name] ->
                    safe_bytes_placeholders_of_function_argument policy_id
                    @ nested_bytes @ bytes
                | _ -> nested_bytes @ bytes
              else
                nested_bytes @ bytes
          | _ -> bytes)
       []

let rec function_argument_pubkey_placeholders operands =
  operands
  |> List.fold_left
       (fun pkhs -> function
          | OpFunctionCall (name, args) ->
              let nested_pkhs =
                function_argument_pubkey_placeholders args
              in
              if is_value_paid_to_pubkey_function_name name then
                match args with
                | [pubkey_hash; _policy_id; _asset_name] ->
                    (match pubkey_hash with
                     | OpLiteral _ | OpInteger _ -> []
                     | operand -> [operand])
                    @ nested_pkhs @ pkhs
                | _ -> nested_pkhs @ pkhs
              else if is_count_signatures_in_function_name name then
                match count_signature_pairs_of_args args with
                | Some pairs ->
                    let signer_pkhs =
                      pairs
                      |> List.filter_map (fun (_, signer) ->
                           match signer with
                           | OpLiteral _ | OpInteger _ -> None
                           | operand -> Some operand)
                    in
                    signer_pkhs @ nested_pkhs @ pkhs
                | None -> nested_pkhs @ pkhs
              else
                nested_pkhs @ pkhs
          | _ -> pkhs)
       []

let rec function_argument_script_hash_placeholders operands =
  operands
  |> List.fold_left
       (fun script_hashes -> function
          | OpFunctionCall (name, args) ->
              let nested_script_hashes =
                function_argument_script_hash_placeholders args
              in
              if is_sum_value_at_script_function_name name then
                match args with
                | [script_hash; _policy_id; _asset_name] ->
                    (match script_hash with
                     | OpLiteral _ | OpInteger _ -> []
                     | operand -> [operand])
                    @ nested_script_hashes @ script_hashes
                | _ -> nested_script_hashes @ script_hashes
              else if is_count_tx_at_script_function_name name then
                match args with
                | [script_hash] ->
                    (match script_hash with
                     | OpLiteral _ | OpInteger _ -> []
                     | operand -> [operand])
                    @ nested_script_hashes @ script_hashes
                | _ -> nested_script_hashes @ script_hashes
              else
                nested_script_hashes @ script_hashes
          | _ -> script_hashes)
       []

let add_function_argument_placeholders
    (pkhs, bytes, token_names, ints, utxos, scripts, datas) =
  let operands =
    pkhs @ bytes @ token_names @ ints @ utxos @ scripts @ datas
  in
  let function_bytes, function_ints, function_datas =
    function_argument_placeholders operands
  in
  let function_token_names =
    function_argument_token_name_placeholders operands
  in
  let value_asset_function_bytes =
    value_asset_function_bytes_placeholders ints
  in
  let function_pkhs =
    function_argument_pubkey_placeholders operands
  in
  let function_script_hashes =
    function_argument_script_hash_placeholders operands
  in
  (pkhs @ function_pkhs,
   bytes @ function_bytes @ value_asset_function_bytes,
   token_names @ function_token_names,
   ints @ function_ints, utxos, scripts @ function_script_hashes,
   datas @ function_datas)

let placeholders_for_theorem ~program theorem =
  match theorem.conclusion with
  | BlasterAcceptsImplies predicates ->
      List.fold_left
        (fun (pkhs, bytes, token_names, ints, utxos, scripts, datas) pred ->
           let p, b, tn, i, u, s, d =
             placeholders_for_predicate ~program pred
           in
           (p @ pkhs, b @ bytes, tn @ token_names, i @ ints,
            u @ utxos, s @ scripts, d @ datas))
        ([], [], [], [], [], [], []) predicates
      |> add_function_argument_placeholders
  | BlasterPredicatesImplyAccepts predicates ->
      List.fold_left
        (fun (pkhs, bytes, token_names, ints, utxos, scripts, datas) pred ->
           let p, b, tn, i, u, s, d =
             placeholders_for_predicate ~program pred
           in
           (p @ pkhs, b @ bytes, tn @ token_names, i @ ints,
            u @ utxos, s @ scripts, d @ datas))
        ([], [], [], [], [], [], []) predicates
      |> add_function_argument_placeholders

let datum_hash_placeholders_for_predicate = function
  | BlasterInputsAtScriptHashDatumHashCount (_, expected, _)
  | BlasterReferenceInputsAtScriptHashDatumHashCount (_, expected, _)
  | BlasterOutputsAtScriptHashDatumHashCount (_, expected, _)
  | BlasterInputsAtAddressDatumHashCount (_, expected, _)
  | BlasterReferenceInputsAtAddressDatumHashCount (_, expected, _)
  | BlasterOutputsAtAddressDatumHashCount (_, expected, _) ->
      datum_hash_placeholders_of_operand expected
  | _ -> []

let datum_hash_placeholders_for_theorem theorem =
  let predicates =
    match theorem.conclusion with
    | BlasterAcceptsImplies predicates
    | BlasterPredicatesImplyAccepts predicates ->
        predicates
  in
  predicates |> List.concat_map datum_hash_placeholders_for_predicate

let address_operands_for_predicate = function
  | BlasterInputsAtAddressCount (address, _)
  | BlasterReferenceInputsAtAddressCount (address, _)
  | BlasterOutputsAtAddressCount (address, _)
  | BlasterOutputAtAddress (_, address)
  | BlasterOutputAtAddressLovelaceAtLeast (_, address, _)
  | BlasterOutputAtAddressAssetTotalQuantity (_, address, _, _, _)
  | BlasterInputsAtAddressLovelaceAtLeastCount (address, _, _)
  | BlasterReferenceInputsAtAddressLovelaceAtLeastCount
      (address, _, _)
  | BlasterOutputsAtAddressLovelaceAtLeastCount (address, _, _)
  | BlasterInputsAtAddressLovelaceTotalQuantity (address, _)
  | BlasterReferenceInputsAtAddressLovelaceTotalQuantity (address, _)
  | BlasterOutputsAtAddressLovelaceTotalQuantity (address, _)
  | BlasterInputsAtAddressAssetCount (address, _, _, _)
  | BlasterReferenceInputsAtAddressAssetCount (address, _, _, _)
  | BlasterOutputsAtAddressAssetCount (address, _, _, _)
  | BlasterInputsAtAddressAssetTotalQuantity (address, _, _, _)
  | BlasterReferenceInputsAtAddressAssetTotalQuantity
      (address, _, _, _)
  | BlasterOutputsAtAddressAssetTotalQuantity (address, _, _, _)
  | BlasterInputsAtAddressDatumFieldEqualsCount (address, _, _, _)
  | BlasterReferenceInputsAtAddressDatumFieldEqualsCount
      (address, _, _, _)
  | BlasterOutputsAtAddressDatumFieldEqualsCount (address, _, _, _)
  | BlasterInputsAtAddressDatumFieldCompareCount (address, _, _, _, _)
  | BlasterReferenceInputsAtAddressDatumFieldCompareCount
      (address, _, _, _, _)
  | BlasterOutputsAtAddressDatumFieldCompareCount
      (address, _, _, _, _)
  | BlasterInputsAtAddressDatumFieldConstrTagCount
      (address, _, _, _)
  | BlasterReferenceInputsAtAddressDatumFieldConstrTagCount
      (address, _, _, _)
  | BlasterOutputsAtAddressDatumFieldConstrTagCount
      (address, _, _, _)
  | BlasterInputsAtAddressDatumFromCount (address, _, _, _)
  | BlasterReferenceInputsAtAddressDatumFromCount (address, _, _, _)
  | BlasterOutputsAtAddressDatumFromCount (address, _, _, _)
  | BlasterInputsAtAddressDatumHashCount (address, _, _)
  | BlasterReferenceInputsAtAddressDatumHashCount (address, _, _)
  | BlasterOutputsAtAddressDatumHashCount (address, _, _) ->
      [address]
  | _ -> []

let address_operands_for_theorem theorem =
  let predicates =
    match theorem.conclusion with
    | BlasterAcceptsImplies predicates
    | BlasterPredicatesImplyAccepts predicates ->
        predicates
  in
  predicates
  |> List.concat_map address_operands_for_predicate
  |> List.sort_uniq
       (fun a b -> String.compare (show_operand a) (show_operand b))

let referenced_fields_for_operand program operand =
  match theorem_field_for_operand program operand with
  | Some field -> [field]
  | None -> []

let datum_from_source_fields program = function
  | BlasterInputsAtScriptHashDatumFromCount (_, source, _, _)
  | BlasterReferenceInputsAtScriptHashDatumFromCount (_, source, _, _)
  | BlasterOutputsAtScriptHashDatumFromCount (_, source, _, _) ->
      theorem_leaf_fields_for_source program source
  | BlasterInputsAtAddressDatumFromCount (_, source, _, _)
  | BlasterReferenceInputsAtAddressDatumFromCount (_, source, _, _)
  | BlasterOutputsAtAddressDatumFromCount (_, source, _, _) ->
      theorem_leaf_fields_for_source ~context:"AT ADDRESS" program source
  | BlasterFunctionBoolIs _
  | BlasterTransactionSignedBy _
  | BlasterTransactionSignedByAtLeast _
  | BlasterTransactionFeeIs _
  | BlasterTransactionFeeCompare _
  | BlasterValidityRangeStartAfter _
  | BlasterValidityRangeStartBefore _
  | BlasterValidityRangeEndAfter _
  | BlasterValidityRangeEndBefore _
  | BlasterInputsContainCount _
  | BlasterReferenceInputsContainCount _
  | BlasterInputsAtScriptHashCount _
  | BlasterReferenceInputsAtScriptHashCount _
  | BlasterInputsAtScriptHashDatumFieldEqualsCount _
  | BlasterReferenceInputsAtScriptHashDatumFieldEqualsCount _
  | BlasterInputsAtScriptHashDatumFieldCompareCount _
  | BlasterReferenceInputsAtScriptHashDatumFieldCompareCount _
  | BlasterInputsAtScriptHashDatumFieldConstrTagCount _
  | BlasterReferenceInputsAtScriptHashDatumFieldConstrTagCount _
  | BlasterOutputsAtScriptHashCount _
  | BlasterInputAtScriptHash _
  | BlasterInputAtScriptHashDatumFieldEquals _
  | BlasterInputAtScriptHashLovelaceTotalQuantity _
  | BlasterInputAtScriptHashAssetTotalQuantity _
  | BlasterOutputAtScriptHash _
  | BlasterOutputAtScriptHashDatumFieldEquals _
  | BlasterOutputAtScriptHashLovelaceTotalQuantity _
  | BlasterOutputAtScriptHashAssetTotalQuantity _
  | BlasterOutputAtAddress _
  | BlasterOutputAtAddressLovelaceAtLeast _
  | BlasterOutputAtAddressAssetTotalQuantity _
  | BlasterInputsAtScriptHashAssetCount _
  | BlasterReferenceInputsAtScriptHashAssetCount _
  | BlasterOutputsAtScriptHashAssetCount _
  | BlasterInputsAtScriptHashAssetTotalQuantity _
  | BlasterReferenceInputsAtScriptHashAssetTotalQuantity _
  | BlasterOutputsAtScriptHashAssetTotalQuantity _
  | BlasterInputsAtScriptHashLovelaceTotalQuantity _
  | BlasterReferenceInputsAtScriptHashLovelaceTotalQuantity _
  | BlasterOutputsAtScriptHashLovelaceTotalQuantity _
  | BlasterInputsAtScriptHashLovelaceAtLeastCount _
  | BlasterReferenceInputsAtScriptHashLovelaceAtLeastCount _
  | BlasterOutputsAtScriptHashLovelaceAtLeastCount _
  | BlasterOutputsAtScriptHashDatumFieldEqualsCount _
  | BlasterOutputsAtScriptHashDatumFieldCompareCount _
  | BlasterOutputsAtScriptHashDatumFieldConstrTagCount _
  | BlasterInputsAtScriptHashDatumHashCount _
  | BlasterReferenceInputsAtScriptHashDatumHashCount _
  | BlasterOutputsAtScriptHashDatumHashCount _
  | BlasterInputsAtAddressLovelaceAtLeastCount _
  | BlasterReferenceInputsAtAddressLovelaceAtLeastCount _
  | BlasterOutputsAtAddressLovelaceAtLeastCount _
  | BlasterInputsAtAddressCount _
  | BlasterReferenceInputsAtAddressCount _
  | BlasterOutputsAtAddressCount _
  | BlasterInputsAtAddressLovelaceTotalQuantity _
  | BlasterReferenceInputsAtAddressLovelaceTotalQuantity _
  | BlasterOutputsAtAddressLovelaceTotalQuantity _
  | BlasterInputsAtAddressAssetCount _
  | BlasterReferenceInputsAtAddressAssetCount _
  | BlasterOutputsAtAddressAssetCount _
  | BlasterInputsAtAddressAssetTotalQuantity _
  | BlasterReferenceInputsAtAddressAssetTotalQuantity _
  | BlasterOutputsAtAddressAssetTotalQuantity _
  | BlasterInputsAtAddressDatumFieldEqualsCount _
  | BlasterReferenceInputsAtAddressDatumFieldEqualsCount _
  | BlasterInputsAtAddressDatumFieldCompareCount _
  | BlasterReferenceInputsAtAddressDatumFieldCompareCount _
  | BlasterInputsAtAddressDatumFieldConstrTagCount _
  | BlasterReferenceInputsAtAddressDatumFieldConstrTagCount _
  | BlasterOutputsAtAddressDatumFieldEqualsCount _
  | BlasterOutputsAtAddressDatumFieldCompareCount _
  | BlasterOutputsAtAddressDatumFieldConstrTagCount _
  | BlasterInputsAtAddressDatumHashCount _
  | BlasterReferenceInputsAtAddressDatumHashCount _
  | BlasterOutputsAtAddressDatumHashCount _
  | BlasterCurrentDatumIs _
  | BlasterCurrentDatumConstrTagIs _
  | BlasterCurrentDatumDataFieldEquals _
  | BlasterCurrentDatumDataFieldCompare _
  | BlasterCurrentDatumDataFieldConstrTagIs _
  | BlasterCurrentRedeemerIs _
  | BlasterCurrentRedeemerConstrTagIs _
  | BlasterCurrentRedeemerDataFieldEquals _
  | BlasterCurrentRedeemerDataFieldCompare _
  | BlasterCurrentRedeemerDataFieldConstrTagIs _
  | BlasterCurrentPolicyIdIs _
  | BlasterCurrentSpendingUtxoIs _
  | BlasterCurrentSpendingUtxoIsInput _
  | BlasterCurrentCertificateIs _
  | BlasterCurrentCertificateConstrTagIs _
  | BlasterCurrentCertificateDataFieldEquals _
  | BlasterCurrentCertificateDataFieldCompare _
  | BlasterCurrentCertificateDataFieldConstrTagIs _
  | BlasterCurrentCertIndexIs _
  | BlasterCurrentCertIndexCompare _
  | BlasterCurrentProposalActionIs _
  | BlasterCurrentProposalActionConstrTagIs _
  | BlasterCurrentProposalActionDataFieldEquals _
  | BlasterCurrentProposalActionDataFieldCompare _
  | BlasterCurrentProposalActionDataFieldConstrTagIs _
  | BlasterCurrentProposalIs _
  | BlasterCurrentProposalConstrTagIs _
  | BlasterCurrentProposalDataFieldEquals _
  | BlasterCurrentProposalDataFieldCompare _
  | BlasterCurrentProposalDataFieldConstrTagIs _
  | BlasterCurrentProposalIndexIs _
  | BlasterCurrentProposalIndexCompare _
  | BlasterCurrentStakeCredentialIs _
  | BlasterCurrentStakeCredentialConstrTagIs _
  | BlasterCurrentStakeCredentialKeyHashIs _
  | BlasterCurrentStakeCredentialScriptHashIs _
  | BlasterCurrentStakeCredentialDataFieldEquals _
  | BlasterCurrentStakeCredentialDataFieldCompare _
  | BlasterCurrentStakeCredentialDataFieldConstrTagIs _
  | BlasterCurrentVoterIs _
  | BlasterCurrentVoterConstrTagIs _
  | BlasterCurrentVoterDataFieldEquals _
  | BlasterCurrentVoterDataFieldCompare _
  | BlasterCurrentVoterDataFieldConstrTagIs _
  | BlasterCurrentVoterCommitteeKeyHashIs _
  | BlasterCurrentVoterCommitteeScriptHashIs _
  | BlasterCurrentVoterDRepKeyHashIs _
  | BlasterCurrentVoterDRepScriptHashIs _
  | BlasterCurrentVoterStakePoolKeyHashIs _
  | BlasterMintCurrentPolicyAssetCount _
  | BlasterMintPolicyAssetCount _
  | BlasterMintCurrentPolicyTotalQuantity _
  | BlasterMintCurrentPolicyAssetTotalQuantity _
  | BlasterMintAssetTotalQuantity _ ->
      []

let referenced_fields_for_predicate ~program predicate =
  let pkhs, bytes, token_names, ints, utxos, scripts, datas =
    placeholders_for_predicate ~program predicate
  in
  let datum_hashes = datum_hash_placeholders_for_predicate predicate in
  let operands =
    pkhs @ bytes @ token_names @ ints @ utxos @ scripts @ datas
    @ datum_hashes
  in
  List.concat_map (referenced_fields_for_operand program) operands
  @ datum_from_source_fields program predicate

let referenced_fields_for_theorem ~program theorem =
  let predicates =
    match theorem.conclusion with
    | BlasterAcceptsImplies predicates
    | BlasterPredicatesImplyAccepts predicates ->
        predicates
  in
  List.concat_map (referenced_fields_for_predicate ~program) predicates

let referenced_selected_reference_input_field_names_for_theorem ~program theorem =
  referenced_fields_for_theorem ~program theorem
  |> List.filter_map (fun field ->
       match field.theorem_field_source with
       | SourceReferenceInput name -> Some name
       | SourceDatum | SourceRedeemer | SourceCurrentCertificate
       | SourceCurrentProposalAction | SourceCurrentProposal
       | SourceCurrentStakeCredential | SourceCurrentVoter ->
           None)
  |> unique

let referenced_selected_reference_input_data_names_for_theorem ~program theorem =
  let _, _, _, _, _, _, datas =
    placeholders_for_theorem ~program theorem
  in
  datas
  |> List.filter_map (fun operand ->
       match top_level_data_record_for_operand program operand with
       | Some (TopLevelReferenceInput name) -> Some name
       | Some (TopLevelDatum | TopLevelRedeemer | TopLevelCurrentCertificate
              | TopLevelCurrentProposalAction | TopLevelCurrentProposal
              | TopLevelCurrentStakeCredential | TopLevelCurrentVoter)
       | None ->
           None)
  |> unique

let referenced_selected_reference_input_names_for_theorem ~program theorem =
  referenced_selected_reference_input_field_names_for_theorem ~program theorem
  @ referenced_selected_reference_input_data_names_for_theorem ~program theorem
  |> unique

let referenced_selected_reference_input_names program =
  program.verification.node.blaster_theorems
  |> List.concat_map (fun theorem ->
       referenced_selected_reference_input_names_for_theorem
         ~program theorem.node)
  |> unique

let placeholders_for_reference_input_filters filters =
  filters
  |> List.fold_left
       (fun (pkhs, bytes, token_names, ints, utxos, scripts, datas) -> function
          | ReferenceInputContainingAsset (policy_id, asset_name) ->
              (pkhs, bytes_placeholders_of_operand policy_id @ bytes,
               token_name_placeholders_of_operand asset_name @ token_names,
               ints, utxos, scripts, datas)
          | ReferenceInputDatumFieldEquals (_, expected) ->
              (pkhs, bytes, token_names, ints, utxos, scripts,
               data_placeholders_of_operand expected @ datas)
          | ReferenceInputDatumFieldCompare (_, _, expected) ->
              (pkhs, bytes, token_names,
               integer_placeholders_of_operand expected @ ints, utxos, scripts,
               datas)
          | ReferenceInputDatumFieldConstrTagIs (_, expected) ->
              (pkhs, bytes, token_names,
               integer_placeholders_of_operand expected @ ints, utxos, scripts,
               datas))
       ([], [], [], [], [], [], [])

let selected_reference_input_filter_placeholders_for_names program names =
  names
  |> List.fold_left
       (fun (pkhs, bytes, token_names, ints, utxos, scripts, datas) name ->
          match find_selected_reference_input program name with
          | None -> (pkhs, bytes, token_names, ints, utxos, scripts, datas)
          | Some (_, _, filters) ->
              let p, b, tn, i, u, s, d =
                placeholders_for_reference_input_filters filters
              in
              (p @ pkhs, b @ bytes, tn @ token_names, i @ ints,
               u @ utxos, s @ scripts, d @ datas))
       ([], [], [], [], [], [], [])

let selected_reference_input_filter_placeholders program =
  let names = referenced_selected_reference_input_names program in
  selected_reference_input_filter_placeholders_for_names program names
  |> add_function_argument_placeholders

let lean_script_hash_target program name = function
  (* DEF-G-12: a script credential compares against raw on-chain bytes, so
     the hex text must be emitted as a decoded byte literal
     (lean_bytes_from_hex), not as ASCII text via lean_string — the old
     form made cabolScriptCredentialMatches vacuously false. Malformed hex
     fails loudly in hex_byte_values. *)
  | ScriptHashLiteral hash -> lean_bytes_from_hex hash
  | ScriptHashBinding binding ->
      (match find_selected_script_hash program binding with
       | Some hash -> lean_bytes_from_hex hash
       | None ->
           failwith
             (Printf.sprintf
                "Blaster theorem selected reference input %s uses unknown SCRIPT-HASH binding %s"
                name binding))

let lean_selected_reference_input_filter_expr prefix = function
  | ReferenceInputContainingAsset (policy_id, asset_name) ->
      Printf.sprintf "%sAssetPresentInValue (%s) (%s) output.txOutValue"
        prefix
        (lean_bytes_operand policy_id)
        (lean_token_name_operand asset_name)
  | ReferenceInputDatumFieldEquals (idx, expected) ->
      Printf.sprintf
        "(match output.txOutDatum with\n       | .OutputDatum (Data.Constr _ fields) =>\n           match fields[%d]? with\n           | some value => equalsData value (%s)\n           | none => false\n       | _ => false)"
        idx
        (lean_data_operand expected)
  | ReferenceInputDatumFieldCompare (idx, op, expected) ->
      let cmp =
        match op with
        | LessThan -> "actual < expected"
        | GreaterThan -> "actual > expected"
        | NotLessThan -> "actual >= expected"
        | NotGreaterThan -> "actual <= expected"
        | Equal | NotEqual ->
            failwith
              "Blaster selected reference input datum-field comparisons support LESS THAN, GREATER THAN, NOT LESS THAN, and NOT GREATER THAN"
      in
      Printf.sprintf
        "(match output.txOutDatum with\n       | .OutputDatum (Data.Constr _ fields) =>\n           match fields[%d]? with\n           | some (Data.I actual) =>\n               let expected := %s\n               if %s then true else false\n           | _ => false\n       | _ => false)"
        idx
        (lean_integer_operand expected)
        cmp
  | ReferenceInputDatumFieldConstrTagIs (idx, expected) ->
      Printf.sprintf
        "(match output.txOutDatum with\n       | .OutputDatum (Data.Constr _ fields) =>\n           match fields[%d]? with\n           | some (Data.Constr tag _) => tag = (%s)\n           | _ => false\n       | _ => false)"
        idx
        (lean_integer_operand expected)

let lean_selected_reference_input_declaration program name script_hash filters =
  let prefix = "cabolReferenceInput_" ^ lower_lean_name name in
  let script_hash_expr = lean_script_hash_target program name script_hash in
  let filter_expr =
    let checks =
      "cabolHasScriptAddress scriptHash output"
      :: List.map (lean_selected_reference_input_filter_expr prefix) filters
    in
    String.concat " &&\n     " checks
  in
  Printf.sprintf
    {|def %sAssetPresentInTokens (name : TokenName) : List (Prod Data Data) -> Bool
  | [] => false
  | (Data.B name', Data.I n) :: rest =>
      if name == name' then
        if n == 0 then false else true
      else %sAssetPresentInTokens name rest
  | _ :: rest => %sAssetPresentInTokens name rest

def %sAssetPresentInValue (cs : CurrencySymbol) (name : TokenName) : Value -> Bool
  | [] => false
  | (Data.B cs', Data.Map tokens) :: rest =>
      if cs == cs' then
        %sAssetPresentInTokens name tokens
      else %sAssetPresentInValue cs name rest
  | _ :: rest => %sAssetPresentInValue cs name rest

def %sOutputMatches (scriptHash : ScriptHash) (ctx : ScriptContext) (output : TxOut) : Bool :=
  let _ctx := ctx
  %s

def %sDatumFromList (scriptHash : ScriptHash) (ctx : ScriptContext) : List TxInInfo -> Option Data
  | [] => none
  | input :: rest =>
      if %sOutputMatches scriptHash ctx input.txInInfoResolved then
        match input.txInInfoResolved.txOutDatum with
        | .OutputDatum datum => some datum
        | _ => %sDatumFromList scriptHash ctx rest
      else %sDatumFromList scriptHash ctx rest

def %sDatum (ctx : ScriptContext) : Option Data :=
  %sDatumFromList %s ctx ctx.scriptContextTxInfo.txInfoReferenceInputs

def %sPathField (path : List Nat) (ctx : ScriptContext) : Option Data :=
  match %sDatum ctx with
  | some datum => cabolDataPathField path datum
  | none => none

def %sBytesPathField (path : List Nat) (ctx : ScriptContext) : Option PubKeyHash :=
  match %sPathField path ctx with
  | some (Data.B value) => some value
  | _ => none

def %sIntegerPathField (path : List Nat) (ctx : ScriptContext) : Option Integer :=
  match %sPathField path ctx with
  | some (Data.I value) => some value
  | _ => none

def %sTxOutRefPathField (path : List Nat) (ctx : ScriptContext) : Option TxOutRef :=
  match %sPathField path ctx with
  | some value => cabolTxOutRefFromData value
  | none => none|}
    prefix
    prefix
    prefix
    prefix
    prefix
    prefix
    prefix
    prefix
    filter_expr
    prefix
    prefix
    prefix
    prefix
    prefix
    prefix
    script_hash_expr
    prefix
    prefix
    prefix
    prefix
    prefix
    prefix
    prefix
    prefix

let selected_reference_input_decls program =
  referenced_selected_reference_input_names program
  |> List.map (fun name ->
       match find_selected_reference_input program name with
       | Some (_, script_hash, filters) ->
           lean_selected_reference_input_declaration program name script_hash filters
       | None ->
           failwith
             (Printf.sprintf
                "Blaster theorem references selected reference input %s, but no matching REFERENCE-INPUT selector was found"
                name))
  |> String.concat "\n\n"

let placeholders_for_program program =
  program.verification.node.blaster_theorems
  |> List.fold_left
       (fun (pkhs, bytes, token_names, ints, utxos, scripts, datas) theorem ->
          let p, b, tn, i, u, s, d =
            placeholders_for_theorem ~program theorem.node
          in
          (p @ pkhs, b @ bytes, tn @ token_names, i @ ints,
           u @ utxos, s @ scripts, d @ datas))
       ([], [], [], [], [], [], [])
  |> fun (pkhs, bytes, token_names, ints, utxos, scripts, datas) ->
      (unique_operands pkhs, unique_operands bytes,
       unique_operands token_names, unique_operands ints, unique_operands utxos,
       unique_operands scripts, dependency_order_operands datas)

let datum_hash_placeholders_for_program program =
  program.verification.node.blaster_theorems
  |> List.concat_map (fun theorem ->
       datum_hash_placeholders_for_theorem theorem.node)
  |> unique_operands
