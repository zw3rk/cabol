include Blaster_validation_internal
open Cabol_common.Ast

let spec_source ~program =
  validate_theorem_generation program;
  let pkhs, bytes, token_names, ints, utxos, script_hashes, datas =
    placeholders_for_program program
  in
  let datum_hashes = datum_hash_placeholders_for_program program in
  let _, filter_bytes, filter_token_names, filter_ints, _, _, filter_datas =
    selected_reference_input_filter_placeholders program
  in
  let filter_bytes = unique_operands filter_bytes in
  let filter_token_names = unique_operands filter_token_names in
  let filter_ints = unique_operands filter_ints in
  let filter_datas = dependency_order_operands filter_datas in
  let is_raw_data_function_operand = function
    | OpFunctionCall (name, _)
      when is_byte_theorem_operand_function_name name
           || is_integer_theorem_operand_function_name name
           || is_i_data_function_name name
           || is_b_data_function_name name
           || is_list_data_function_name name
           || is_constr_data_function_name name
           || is_head_list_function_name name
           || is_tail_list_function_name name ->
        true
    | _ -> false
  in
  let filter_operand_keys =
    List.map operand_sort_key
      (filter_bytes @ filter_token_names @ filter_ints @ filter_datas)
  in
  let is_filter_operand operand =
    List.exists
      (fun key -> key = operand_sort_key operand)
      filter_operand_keys
  in
  let bytes = List.filter (fun operand -> not (is_filter_operand operand)) bytes in
  let token_names =
    List.filter (fun operand -> not (is_filter_operand operand)) token_names
  in
  let ints = List.filter (fun operand -> not (is_filter_operand operand)) ints in
  let datas = List.filter (fun operand -> not (is_filter_operand operand)) datas in
  let datum_function_bytes, datum_function_ints, datum_function_datas =
    function_argument_placeholders datum_hashes
  in
  let datum_function_token_names =
    function_argument_token_name_placeholders datum_hashes
  in
  let integer_function_bytes, integer_function_ints, integer_function_datas =
    function_argument_placeholders ints
  in
  let integer_function_token_names =
    function_argument_token_name_placeholders ints
  in
  let bytes =
    unique_operands
      (bytes @ datum_function_bytes @ integer_function_bytes)
  in
  let token_names =
    unique_operands
      (token_names @ datum_function_token_names @ integer_function_token_names)
  in
  let ints =
    unique_operands
      (ints @ datum_function_ints @ integer_function_ints)
  in
  let datas =
    dependency_order_operands
      (datas @ datum_function_datas @ integer_function_datas)
  in
  let filter_raw_data_functions, filter_datas =
    List.partition is_raw_data_function_operand filter_datas
  in
  let raw_data_functions, datas =
    List.partition is_raw_data_function_operand datas
  in
  let selected_utxo_needed name =
    List.exists
      (function OpIdentifier id -> same_identifier id name | _ -> false)
      utxos
  in
  let external_parameter_decls = external_parameter_decls program in
  let pkh_decls_for pkhs =
    pkhs
    |> List.map (fun operand ->
         match selected_key_hash_operand_name program operand, operand with
         | _, OpFunctionCall (name, args) ->
             Printf.sprintf
               "def %s (ctx : ScriptContext) : PubKeyHash :=\n  %s"
               (placeholder_pubkey_operand_name operand)
               (lean_contextual_function_body
                  (lean_byte_function_expr name args))
         | Some _, OpIdentifier id ->
             let hash =
               match find_selected_key_hash program id with
               | Some hash -> hash
               | None -> assert false
             in
             Printf.sprintf
               "def %s (ctx : ScriptContext) : PubKeyHash :=\n  let _ctx := ctx\n  %s"
               (placeholder_pubkey_operand_name operand)
               (lean_bytes_from_hex hash)
         | Some _, _ -> assert false
         | None, _ ->
             match theorem_field_for_operand program operand with
             | Some {
                 theorem_field_source;
                 theorem_field_path;
                 theorem_field_kind = Some LeanBytes;
                 _;
               } ->
                 Printf.sprintf
                   "def %s (ctx : ScriptContext) : PubKeyHash :=\n  match %s %s ctx with\n  | some value => value\n  | none => \"\""
                   (placeholder_pubkey_operand_name operand)
                   (lean_path_accessor theorem_field_source LeanBytes)
                   (lean_nat_list theorem_field_path)
             | Some { theorem_field_kind; _ } ->
                 fail_theorem_field_type ~operand ~expected:"PubKeyHash"
                   theorem_field_kind
             | None ->
                 (match external_parameter_kind_of_operand program operand with
                  | Some BlasterParameterPubKeyHash -> ""
                  | Some kind ->
                      fail_external_parameter_type ~operand
                        ~expected:"PubKeyHash" kind
                  | None ->
                 (match selected_binding_kind_of_operand program operand with
                  | Some selected_kind ->
                      fail_selected_binding_type ~operand ~selected_kind
                        ~expected:"PubKeyHash"
                  | None ->
                      fail_unsupported_theorem_operand ~operand
                        ~expected:"PubKeyHash")))
    |> String.concat "\n"
  in
  let bytes_decls_for bytes =
    bytes
    |> dependency_order_operands
    |> List.filter_map (fun operand ->
         match (selected_script_hash_operand_name program operand,
                selected_key_hash_operand_name program operand,
                selected_byte_constant_operand_name program operand,
                operand) with
         | _, _, _, _ when current_policy_id_operand operand -> None
         | _, _, _, OpLiteral _ -> None
         | _, _, _, OpInteger _ ->
             fail_unsupported_theorem_operand ~operand ~expected:"bytes"
         | _, _, _, OpFunctionCall (name, args) ->
             Printf.sprintf
               "def %s (ctx : ScriptContext) : CurrencySymbol :=\n  %s"
               (placeholder_bytes_operand_name operand)
               (lean_contextual_function_body
                  (lean_byte_function_expr name args))
             |> Option.some
         | Some _, _, _, OpIdentifier id ->
             let hash =
               match find_selected_script_hash program id with
               | Some hash -> hash
               | None -> assert false
             in
             Printf.sprintf
               "def %s (ctx : ScriptContext) : CurrencySymbol :=\n  let _ctx := ctx\n  %s"
               (placeholder_bytes_operand_name operand)
               (lean_bytes_from_hex hash)
             |> Option.some
         | _, Some _, _, OpIdentifier id ->
             let hash =
               match find_selected_key_hash program id with
               | Some hash -> hash
               | None -> assert false
             in
             Printf.sprintf
               "def %s (ctx : ScriptContext) : CurrencySymbol :=\n  let _ctx := ctx\n  %s"
               (placeholder_bytes_operand_name operand)
               (lean_bytes_from_hex hash)
             |> Option.some
         | _, _, Some _, OpIdentifier id ->
             let kind, value =
               match find_selected_byte_constant program id with
               | Some (_, kind, value) -> (kind, value)
               | None -> assert false
             in
             Printf.sprintf
               "def %s (ctx : ScriptContext) : CurrencySymbol :=\n  let _ctx := ctx\n  %s"
               (placeholder_bytes_operand_name operand)
               (lean_selected_byte_constant kind value)
             |> Option.some
         | Some _, _, _, _ | _, Some _, _, _ | _, _, Some _, _ -> assert false
         | None, None, None, _ ->
             match external_parameter_kind_of_operand program operand with
             | Some BlasterParameterBytes -> None
             | Some kind ->
                 fail_external_parameter_type ~operand ~expected:"bytes" kind
             | None ->
             match theorem_field_for_operand program operand with
             | Some {
                 theorem_field_source;
                 theorem_field_path;
                 theorem_field_kind = Some LeanBytes;
                 _;
               } ->
                 Printf.sprintf
                   "def %s (ctx : ScriptContext) : CurrencySymbol :=\n  match %s %s ctx with\n  | some value => value\n  | none => \"\""
                   (placeholder_bytes_operand_name operand)
                   (lean_path_accessor theorem_field_source LeanBytes)
                   (lean_nat_list theorem_field_path)
                 |> Option.some
             | Some { theorem_field_kind; _ } ->
                 fail_theorem_field_type ~operand ~expected:"bytes"
                   theorem_field_kind
             | None ->
                 (match selected_binding_kind_of_operand program operand with
                  | Some selected_kind ->
                      fail_selected_binding_type ~operand ~selected_kind
                        ~expected:"bytes"
                  | None ->
                      fail_unsupported_theorem_operand ~operand
                        ~expected:"bytes"))
    |> String.concat "\n"
  in
  let filter_integer_dependent_bytes, filter_bytes =
    List.partition is_integer_dependent_byte_operand filter_bytes
  in
  let filter_bytes_decls = bytes_decls_for filter_bytes in
  let integer_dependent_bytes, bytes =
    List.partition is_integer_dependent_byte_operand bytes
  in
  let bytes_decls = bytes_decls_for bytes in
  let integer_dependent_bytes_decls =
    bytes_decls_for integer_dependent_bytes
  in
  let integer_dependent_pkhs, pkhs =
    List.partition is_integer_dependent_byte_operand pkhs
  in
  let pkh_decls = pkh_decls_for pkhs in
  let integer_dependent_pkh_decls =
    pkh_decls_for integer_dependent_pkhs
  in
  let token_name_decls_for token_names =
    token_names
    |> List.filter_map (fun operand ->
         match selected_asset_name_operand_name program operand, operand with
         | _, OpLiteral _ -> None
         | _, OpInteger _ ->
             fail_unsupported_theorem_operand ~operand ~expected:"TokenName"
         | _, OpFunctionCall (name, args) ->
             Printf.sprintf
               "def %s (ctx : ScriptContext) : TokenName :=\n  %s"
               (placeholder_token_name_operand_name operand)
               (lean_contextual_function_body
                  (lean_byte_function_expr name args))
             |> Option.some
         | Some _, OpIdentifier id ->
             let value =
               match find_selected_byte_constant program id with
               | Some (_, SelectAssetName, value) -> value
               | _ -> assert false
             in
             Printf.sprintf
               "def %s (ctx : ScriptContext) : TokenName :=\n  let _ctx := ctx\n  %s"
               (placeholder_token_name_operand_name operand)
               (lean_string value)
             |> Option.some
         | Some _, _ -> assert false
         | None, _ ->
             (match operand with
              | OpIdentifier id ->
                  (match find_selected_byte_constant program id with
                   | Some (_, kind, _) ->
                       fail_selected_binding_type ~operand
                         ~selected_kind:(SelectedByteConstant kind)
                         ~expected:"TokenName"
                   | None -> ())
              | _ -> ());
             match external_parameter_kind_of_operand program operand with
             | Some BlasterParameterTokenName -> None
             | Some kind ->
                 fail_external_parameter_type ~operand
                   ~expected:"TokenName" kind
             | None ->
             match theorem_field_for_operand program operand with
             | Some {
                 theorem_field_source;
                 theorem_field_path;
                 theorem_field_kind = Some LeanBytes;
                 _;
               } ->
                 Printf.sprintf
                   "def %s (ctx : ScriptContext) : TokenName :=\n  match %s %s ctx with\n  | some value => value\n  | none => \"\""
                   (placeholder_token_name_operand_name operand)
                   (lean_path_accessor theorem_field_source LeanBytes)
                   (lean_nat_list theorem_field_path)
                 |> Option.some
             | Some { theorem_field_kind; _ } ->
                 fail_theorem_field_type ~operand ~expected:"TokenName"
                   theorem_field_kind
             | None ->
                 (match selected_binding_kind_of_operand program operand with
                  | Some selected_kind ->
                      fail_selected_binding_type ~operand ~selected_kind
                        ~expected:"TokenName"
                  | None ->
                      fail_unsupported_theorem_operand ~operand
                        ~expected:"TokenName"))
    |> String.concat "\n"
  in
  let filter_integer_dependent_token_names, filter_token_names =
    List.partition is_integer_dependent_byte_operand filter_token_names
  in
  let filter_token_name_decls =
    token_name_decls_for filter_token_names
  in
  let filter_integer_dependent_bytes_decls =
    bytes_decls_for filter_integer_dependent_bytes
  in
  let filter_integer_dependent_token_name_decls =
    token_name_decls_for filter_integer_dependent_token_names
  in
  let integer_dependent_token_names, token_names =
    List.partition is_integer_dependent_byte_operand token_names
  in
  let token_name_decls = token_name_decls_for token_names in
  let integer_dependent_token_name_decls =
    token_name_decls_for integer_dependent_token_names
  in
  let script_hash_decls_for script_hashes =
    script_hashes
    |> List.map (fun operand ->
         match selected_script_hash_operand_name program operand, operand with
         | Some name, OpIdentifier id ->
             let hash =
               match find_selected_script_hash program id with
               | Some hash -> hash
               | None -> assert false
             in
             Printf.sprintf "def %s : ScriptHash := %s"
               name
               (lean_bytes_from_hex hash)
         | _, OpFunctionCall (name, args) ->
             Printf.sprintf
               "def %s (ctx : ScriptContext) : ScriptHash :=\n  %s"
               (placeholder_script_hash_operand_name operand)
               (lean_contextual_function_body
                  (lean_byte_function_expr name args))
         | Some _, _ -> assert false
         | None, _ ->
             match external_parameter_kind_of_operand program operand with
             | Some BlasterParameterScriptHash -> ""
             | Some kind ->
                 fail_external_parameter_type ~operand
                   ~expected:"ScriptHash" kind
             | None ->
             match theorem_field_for_operand program operand with
             | Some {
                 theorem_field_source;
                 theorem_field_path;
                 theorem_field_kind = Some LeanBytes;
                 _;
               } ->
                 Printf.sprintf
                   "def %s (ctx : ScriptContext) : ScriptHash :=\n  match %s %s ctx with\n  | some value => value\n  | none => \"\""
                   (placeholder_script_hash_operand_name operand)
                   (lean_path_accessor theorem_field_source LeanBytes)
                   (lean_nat_list theorem_field_path)
             | Some { theorem_field_kind; _ } ->
                 fail_theorem_field_type ~operand ~expected:"ScriptHash"
                   theorem_field_kind
             | None ->
                 (match selected_binding_kind_of_operand program operand with
                  | Some selected_kind ->
                      fail_selected_binding_type ~operand ~selected_kind
                        ~expected:"ScriptHash"
                  | None ->
                      fail_unsupported_theorem_operand ~operand
                        ~expected:"ScriptHash"))
    |> String.concat "\n"
  in
  let integer_dependent_script_hashes, script_hashes =
    List.partition is_integer_dependent_byte_operand script_hashes
  in
  let script_hash_decls = script_hash_decls_for script_hashes in
  let integer_dependent_script_hash_decls =
    script_hash_decls_for integer_dependent_script_hashes
  in
  let datum_hash_decls_for datum_hashes =
    datum_hashes
    |> List.filter_map (fun operand ->
         match selected_datum_hash_operand_name program operand, operand with
         | _, OpLiteral _ -> None
         | _, OpInteger _ ->
             fail_unsupported_theorem_operand ~operand ~expected:"DatumHash"
         | _, OpFunctionCall (name, args) ->
             Printf.sprintf
               "def %s (ctx : ScriptContext) : DatumHash :=\n  %s"
               (placeholder_datum_hash_operand_name operand)
               (lean_contextual_function_body
                  (lean_byte_function_expr name args))
             |> Option.some
         | Some name, OpIdentifier id ->
             let value =
               match find_selected_byte_constant program id with
               | Some (_, SelectDatumHash, value) -> value
               | _ -> assert false
             in
             Printf.sprintf "def %s : DatumHash := %s"
               name
               (lean_string value)
             |> Option.some
         | Some _, _ -> assert false
         | None, _ ->
             (match operand with
              | OpIdentifier id ->
                  (match find_selected_byte_constant program id with
                   | Some (_, kind, _) ->
                       fail_selected_binding_type ~operand
                         ~selected_kind:(SelectedByteConstant kind)
                         ~expected:"DatumHash"
                   | None -> ())
              | _ -> ());
             match external_parameter_kind_of_operand program operand with
             | Some BlasterParameterDatumHash -> None
             | Some kind ->
                 fail_external_parameter_type ~operand
                   ~expected:"DatumHash" kind
             | None ->
             match theorem_field_for_operand program operand with
             | Some {
                 theorem_field_source;
                 theorem_field_path;
                 theorem_field_kind = Some LeanBytes;
                 _;
               } ->
                 Printf.sprintf
                   "def %s (ctx : ScriptContext) : DatumHash :=\n  match %s %s ctx with\n  | some value => value\n  | none => \"\""
                   (placeholder_datum_hash_operand_name operand)
                   (lean_path_accessor theorem_field_source LeanBytes)
                   (lean_nat_list theorem_field_path)
                 |> Option.some
             | Some { theorem_field_kind; _ } ->
                 fail_theorem_field_type ~operand ~expected:"DatumHash"
                   theorem_field_kind
             | None ->
                 (match selected_binding_kind_of_operand program operand with
                  | Some selected_kind ->
                      fail_selected_binding_type ~operand ~selected_kind
                        ~expected:"DatumHash"
                  | None ->
                      fail_unsupported_theorem_operand ~operand
                        ~expected:"DatumHash"))
    |> String.concat "\n"
  in
  let integer_dependent_datum_hashes, datum_hashes =
    List.partition is_integer_dependent_byte_operand datum_hashes
  in
  let datum_hash_decls = datum_hash_decls_for datum_hashes in
  let integer_dependent_datum_hash_decls =
    datum_hash_decls_for integer_dependent_datum_hashes
  in
  let int_decls_for ints =
    ints
    |> List.filter_map (fun operand ->
         (match operand with
          | OpInteger _ -> ()
          | OpIdentifier id ->
              (match selected_binding_kind program id with
               | Some selected_kind ->
                   fail_selected_binding_type ~operand ~selected_kind
                     ~expected:"Integer"
               | None -> ())
          | _ -> ());
         match operand with
         | OpInteger _ -> None
         | OpFunctionCall (name, args) ->
             Printf.sprintf
               "def %s (ctx : ScriptContext) : Integer :=\n  %s"
               (placeholder_integer_operand_name operand)
               (lean_contextual_function_body
                  (lean_integer_function_expr program name args))
             |> Option.some
         | _ ->
         (match external_parameter_kind_of_operand program operand with
         | Some BlasterParameterInteger -> None
         | Some kind ->
             fail_external_parameter_type ~operand ~expected:"Integer" kind
         | None ->
         (match theorem_field_for_operand program operand with
         | Some {
             theorem_field_source;
             theorem_field_path;
             theorem_field_kind = Some LeanInteger;
             _;
           } ->
             Printf.sprintf
               "def %s (ctx : ScriptContext) : Integer :=\n  match %s %s ctx with\n  | some value => value\n  | none => 0"
               (placeholder_integer_operand_name operand)
               (lean_path_accessor theorem_field_source LeanInteger)
               (lean_nat_list theorem_field_path)
             |> Option.some
         | Some { theorem_field_kind; _ } ->
             fail_theorem_field_type ~operand ~expected:"Integer"
               theorem_field_kind
         | None ->
             fail_unsupported_theorem_operand ~operand ~expected:"Integer")))
    |> String.concat "\n"
  in
  let filter_int_decls = int_decls_for filter_ints in
  let ordered_ints = dependency_order_operands ints in
  let late_ints, early_ints =
    List.partition is_late_integer_operand ordered_ints
  in
  let early_int_decls = int_decls_for early_ints in
  let late_int_decls = int_decls_for late_ints in
  let data_decls_for datas =
    let data_decl_for_field operand theorem_field_source theorem_field_path =
      Printf.sprintf
        "def %s (ctx : ScriptContext) : Data :=\n  match %s %s ctx with\n  | some value => value\n  | none => Data.Constr 0 []"
        (placeholder_data_operand_name operand)
        (lean_data_path_accessor theorem_field_source)
        (lean_nat_list theorem_field_path)
    in
    datas
    |> List.filter_map (fun operand ->
         match operand with
         | OpLiteral _ | OpInteger _ -> None
         | OpFunctionCall (name, args) ->
             Printf.sprintf
               "def %s (ctx : ScriptContext) : Data :=\n  %s"
               (placeholder_data_operand_name operand)
               (lean_contextual_function_body
                  (lean_data_function_expr program name args))
             |> Option.some
         | OpIdentifier id
           when Option.is_some (find_selected_data_constant program id) ->
             let value =
               match find_selected_data_constant program id with
               | Some value -> value
               | None -> assert false
             in
             Printf.sprintf
               "def %s (ctx : ScriptContext) : Data :=\n  let _ctx := ctx\n  Data.B %s"
               (placeholder_data_operand_name operand)
               (lean_string value)
             |> Option.some
         | OpIdentifier id
           when Option.is_some (find_selected_address_constant program id) ->
             let kind, hash =
               match find_selected_address_constant program id with
               | Some (_, kind, hash) -> (kind, hash)
               | None -> assert false
             in
             Printf.sprintf
               "def %s (ctx : ScriptContext) : Data :=\n  let _ctx := ctx\n  %s"
               (placeholder_data_operand_name operand)
               (lean_selected_address_data kind hash)
             |> Option.some
         | _ ->
             (match external_parameter_kind_of_operand program operand with
              | Some (BlasterParameterData | BlasterParameterAddress) ->
                  None
              | Some kind ->
                  fail_external_parameter_type ~operand ~expected:"Data" kind
              | None ->
             (match theorem_field_for_operand program operand with
              | Some { theorem_field_source; theorem_field_path; _ } ->
                  data_decl_for_field operand theorem_field_source
                    theorem_field_path
                  |> Option.some
              | None ->
                  (match top_level_data_record_for_operand program operand with
                   | Some TopLevelDatum ->
                       Printf.sprintf
                         "def %s (ctx : ScriptContext) : Data :=\n  match cabolSpendingDatum ctx with\n  | some datum => datum\n  | none => Data.Constr 0 []"
                         (placeholder_data_operand_name operand)
                       |> Option.some
                   | Some TopLevelRedeemer ->
                       Printf.sprintf
                         "def %s (ctx : ScriptContext) : Data :=\n  ctx.scriptContextRedeemer"
                         (placeholder_data_operand_name operand)
                       |> Option.some
                   | Some (TopLevelReferenceInput name) ->
                       Printf.sprintf
                         "def %s (ctx : ScriptContext) : Data :=\n  match cabolReferenceInput_%sDatum ctx with\n  | some datum => datum\n  | none => Data.Constr 0 []"
                         (placeholder_data_operand_name operand)
                         (lower_lean_name name)
                       |> Option.some
                   | Some TopLevelCurrentCertificate ->
                       Printf.sprintf
                         "def %s (ctx : ScriptContext) : Data :=\n  match ctx.scriptContextScriptInfo with\n  | .CertifyingScript _ cert => IsData.toData cert\n  | _ => Data.Constr 0 []"
                         (placeholder_data_operand_name operand)
                       |> Option.some
                   | Some TopLevelCurrentProposalAction ->
                       Printf.sprintf
                         "def %s (ctx : ScriptContext) : Data :=\n  match ctx.scriptContextScriptInfo with\n  | .ProposingScript _ proposal => proposal.ppGovernanceAction\n  | _ => Data.Constr 0 []"
                         (placeholder_data_operand_name operand)
                       |> Option.some
                   | Some TopLevelCurrentProposal ->
                       Printf.sprintf
                         "def %s (ctx : ScriptContext) : Data :=\n  match ctx.scriptContextScriptInfo with\n  | .ProposingScript _ proposal => IsData.toData proposal\n  | _ => Data.Constr 0 []"
                         (placeholder_data_operand_name operand)
                       |> Option.some
                   | Some TopLevelCurrentStakeCredential ->
                       Printf.sprintf
                         "def %s (ctx : ScriptContext) : Data :=\n  match ctx.scriptContextScriptInfo with\n  | .RewardingScript cred => IsData.toData cred\n  | _ => Data.Constr 0 []"
                         (placeholder_data_operand_name operand)
                       |> Option.some
                   | Some TopLevelCurrentVoter ->
                       Printf.sprintf
                         "def %s (ctx : ScriptContext) : Data :=\n  match ctx.scriptContextScriptInfo with\n  | .VotingScript voter => IsData.toData voter\n  | _ => Data.Constr 0 []"
                         (placeholder_data_operand_name operand)
                       |> Option.some
                   | None ->
                       (match selected_binding_kind_of_operand program operand with
                        | Some selected_kind ->
                            fail_selected_binding_type ~operand ~selected_kind
                              ~expected:"Data"
                        | None ->
                            fail_unsupported_theorem_operand ~operand
                              ~expected:"Data")))))
    |> String.concat "\n"
  in
  let filter_data_decls = data_decls_for filter_datas in
  let filter_raw_data_function_decls =
    data_decls_for filter_raw_data_functions
  in
  let data_decls = data_decls_for datas in
  let raw_data_function_decls = data_decls_for raw_data_functions in
  let selected_utxo_decls =
    selected_utxo_refs program
    |> List.filter (fun (name, _) -> selected_utxo_needed name)
    |> List.map (fun (name, ref_id) -> lean_utxo_ref_literal name ref_id)
    |> String.concat "\n"
  in
  let selected_reference_input_decls =
    selected_reference_input_decls program
  in
  let utxo_decls =
    utxos
    |> List.filter (fun operand ->
         Option.is_none (selected_utxo_operand_name program operand))
    |> List.map (fun operand ->
         match operand with
         | OpFunctionCall (name, args) ->
             Printf.sprintf
               "def %s (ctx : ScriptContext) : TxOutRef :=\n  match cabolTxOutRefFromData (%s) with\n  | some value => value\n  | none => { txOutRefId := \"\", txOutRefIdx := 0 }"
               (placeholder_utxo_operand_name operand)
               (lean_data_function_expr program name args)
         | _ ->
         match theorem_field_for_operand program operand with
         | Some {
             theorem_field_source;
             theorem_field_path;
             theorem_field_kind = Some LeanTxOutRef;
             _;
           } ->
             Printf.sprintf
               "def %s (ctx : ScriptContext) : TxOutRef :=\n  match %s %s ctx with\n  | some value => value\n  | none => { txOutRefId := \"\", txOutRefIdx := 0 }"
               (placeholder_utxo_operand_name operand)
               (lean_path_accessor theorem_field_source LeanTxOutRef)
               (lean_nat_list theorem_field_path)
         | Some { theorem_field_kind; _ } ->
             fail_theorem_field_type ~operand ~expected:"TxOutRef"
               theorem_field_kind
         | None ->
             (match external_parameter_kind_of_operand program operand with
              | Some BlasterParameterTxOutRef -> ""
              | Some kind ->
                  fail_external_parameter_type ~operand
                    ~expected:"TxOutRef" kind
              | None ->
             (match selected_binding_kind_of_operand program operand with
              | Some selected_kind ->
                  fail_selected_binding_type ~operand ~selected_kind
                    ~expected:"TxOutRef"
              | None ->
                  fail_unsupported_theorem_operand ~operand ~expected:"TxOutRef")))
    |> String.concat "\n"
  in
  let generated_decls =
    [ external_parameter_decls; filter_data_decls; filter_bytes_decls;
      filter_token_name_decls; filter_int_decls;
      filter_integer_dependent_bytes_decls;
      filter_integer_dependent_token_name_decls;
      filter_raw_data_function_decls; selected_reference_input_decls;
      data_decls; bytes_decls; pkh_decls; token_name_decls;
      script_hash_decls; datum_hash_decls; selected_utxo_decls;
      early_int_decls; integer_dependent_bytes_decls;
      integer_dependent_pkh_decls; integer_dependent_token_name_decls;
      integer_dependent_script_hash_decls; integer_dependent_datum_hash_decls;
      late_int_decls; raw_data_function_decls; utxo_decls ]
    |> List.filter ((<>) "")
    |> String.concat "\n\n"
  in
  Printf.sprintf
    {|import CardanoLedgerApi.V3
import CardanoLedgerApi.IsData.Class
import PlutusCore.Data
import PlutusCore.Crypto.Hash
import PlutusCore.Crypto.Ed25519
import PlutusCore.Crypto.Secp256k1
import PlutusCore.Crypto.BLS12_381
import PlutusCore.Cbor
import PlutusCore.Integer
import PlutusCore.Integer.Lemmas
import PlutusCore.ByteString
import PlutusCore.Bitwise

open CardanoLedgerApi.IsData.Class
open CardanoLedgerApi.V3
open PlutusCore.Data (Data)
open PlutusCore.Data (equalsData)
open PlutusCore.Crypto.Hash
open PlutusCore.Integer (Integer addInteger subtractInteger multiplyInteger divideInteger quotientInteger remainderInteger modInteger)
open PlutusCore.ByteString (appendByteString lengthOfByteString indexByteString sliceByteString consByteStringV2 equalsByteString lessThanByteString lessThanEqualsByteString)
open PlutusCore.Bitwise (byteStringToInteger integerToByteString replicateByte andByteString orByteString xorByteString complementByteString shiftByteString rotateByteString readBit writeBits)

def cabolSpendingDatum (ctx : ScriptContext) : Option Datum :=
  match ctx.scriptContextScriptInfo with
  | .SpendingScript _ datum => datum
  | _ => none

def cabolDataPathField : List Nat -> Data -> Option Data
  | [], data => some data
  | idx :: rest, Data.Constr _ fields =>
      match fields[idx]? with
      | some field => cabolDataPathField rest field
      | none => none
  | _ :: _, _ => none

def cabolDatumPathField (path : List Nat) (ctx : ScriptContext) : Option Data :=
  match cabolSpendingDatum ctx with
  | some datum => cabolDataPathField path datum
  | none => none

def cabolDatumField (idx : Nat) (ctx : ScriptContext) : Option Data :=
  cabolDatumPathField [idx] ctx

def cabolTxInfoDataField (idx : Nat) (ctx : ScriptContext) : Option Data :=
  match IsData.toData ctx.scriptContextTxInfo with
  | Data.Constr _ fields => fields[idx]?
  | _ => none

def cabolDatumBytesPathField (path : List Nat) (ctx : ScriptContext) : Option PubKeyHash :=
  match cabolDatumPathField path ctx with
  | some (Data.B value) => some value
  | _ => none

def cabolDatumBytesField (idx : Nat) (ctx : ScriptContext) : Option PubKeyHash :=
  cabolDatumBytesPathField [idx] ctx

def cabolDatumIntegerPathField (path : List Nat) (ctx : ScriptContext) : Option Integer :=
  match cabolDatumPathField path ctx with
  | some (Data.I value) => some value
  | _ => none

def cabolDatumIntegerField (idx : Nat) (ctx : ScriptContext) : Option Integer :=
  cabolDatumIntegerPathField [idx] ctx

def cabolTxOutRefFromData : Data -> Option TxOutRef
  | Data.Constr _ fields =>
      match fields[0]?, fields[1]? with
      | some (Data.B txId), some (Data.I idx) =>
          some { txOutRefId := txId, txOutRefIdx := idx }
      | _, _ => none
  | _ => none

def cabolDatumTxOutRefPathField (path : List Nat) (ctx : ScriptContext) : Option TxOutRef :=
  match cabolDatumPathField path ctx with
  | some value => cabolTxOutRefFromData value
  | none => none

def cabolRedeemerPathField (path : List Nat) (ctx : ScriptContext) : Option Data :=
  cabolDataPathField path ctx.scriptContextRedeemer

def cabolRedeemerField (idx : Nat) (ctx : ScriptContext) : Option Data :=
  cabolRedeemerPathField [idx] ctx

def cabolRedeemerBytesPathField (path : List Nat) (ctx : ScriptContext) : Option PubKeyHash :=
  match cabolRedeemerPathField path ctx with
  | some (Data.B value) => some value
  | _ => none

def cabolRedeemerBytesField (idx : Nat) (ctx : ScriptContext) : Option PubKeyHash :=
  cabolRedeemerBytesPathField [idx] ctx

def cabolRedeemerIntegerPathField (path : List Nat) (ctx : ScriptContext) : Option Integer :=
  match cabolRedeemerPathField path ctx with
  | some (Data.I value) => some value
  | _ => none

def cabolRedeemerIntegerField (idx : Nat) (ctx : ScriptContext) : Option Integer :=
  cabolRedeemerIntegerPathField [idx] ctx

def cabolRedeemerTxOutRefPathField (path : List Nat) (ctx : ScriptContext) : Option TxOutRef :=
  match cabolRedeemerPathField path ctx with
  | some value => cabolTxOutRefFromData value
  | none => none

def cabolCurrentCertificatePathField (path : List Nat) (ctx : ScriptContext) : Option Data :=
  match ctx.scriptContextScriptInfo with
  | .CertifyingScript _ cert => cabolDataPathField path (IsData.toData cert)
  | _ => none

def cabolCurrentCertificateBytesPathField (path : List Nat) (ctx : ScriptContext) : Option PubKeyHash :=
  match cabolCurrentCertificatePathField path ctx with
  | some (Data.B value) => some value
  | _ => none

def cabolCurrentCertificateIntegerPathField (path : List Nat) (ctx : ScriptContext) : Option Integer :=
  match cabolCurrentCertificatePathField path ctx with
  | some (Data.I value) => some value
  | _ => none

def cabolCurrentCertificateTxOutRefPathField (path : List Nat) (ctx : ScriptContext) : Option TxOutRef :=
  match cabolCurrentCertificatePathField path ctx with
  | some value => cabolTxOutRefFromData value
  | none => none

def cabolCurrentProposalActionPathField (path : List Nat) (ctx : ScriptContext) : Option Data :=
  match ctx.scriptContextScriptInfo with
  | .ProposingScript _ proposal => cabolDataPathField path proposal.ppGovernanceAction
  | _ => none

def cabolCurrentProposalActionBytesPathField (path : List Nat) (ctx : ScriptContext) : Option PubKeyHash :=
  match cabolCurrentProposalActionPathField path ctx with
  | some (Data.B value) => some value
  | _ => none

def cabolCurrentProposalActionIntegerPathField (path : List Nat) (ctx : ScriptContext) : Option Integer :=
  match cabolCurrentProposalActionPathField path ctx with
  | some (Data.I value) => some value
  | _ => none

def cabolCurrentProposalActionTxOutRefPathField (path : List Nat) (ctx : ScriptContext) : Option TxOutRef :=
  match cabolCurrentProposalActionPathField path ctx with
  | some value => cabolTxOutRefFromData value
  | none => none

def cabolCurrentProposalPathField (path : List Nat) (ctx : ScriptContext) : Option Data :=
  match ctx.scriptContextScriptInfo with
  | .ProposingScript _ proposal => cabolDataPathField path (IsData.toData proposal)
  | _ => none

def cabolCurrentProposalBytesPathField (path : List Nat) (ctx : ScriptContext) : Option PubKeyHash :=
  match cabolCurrentProposalPathField path ctx with
  | some (Data.B value) => some value
  | _ => none

def cabolCurrentProposalIntegerPathField (path : List Nat) (ctx : ScriptContext) : Option Integer :=
  match cabolCurrentProposalPathField path ctx with
  | some (Data.I value) => some value
  | _ => none

def cabolCurrentProposalTxOutRefPathField (path : List Nat) (ctx : ScriptContext) : Option TxOutRef :=
  match cabolCurrentProposalPathField path ctx with
  | some value => cabolTxOutRefFromData value
  | none => none

def cabolCurrentStakeCredentialPathField (path : List Nat) (ctx : ScriptContext) : Option Data :=
  match ctx.scriptContextScriptInfo with
  | .RewardingScript cred => cabolDataPathField path (IsData.toData cred)
  | _ => none

def cabolCurrentStakeCredentialBytesPathField (path : List Nat) (ctx : ScriptContext) : Option PubKeyHash :=
  match cabolCurrentStakeCredentialPathField path ctx with
  | some (Data.B value) => some value
  | _ => none

def cabolCurrentStakeCredentialIntegerPathField (path : List Nat) (ctx : ScriptContext) : Option Integer :=
  match cabolCurrentStakeCredentialPathField path ctx with
  | some (Data.I value) => some value
  | _ => none

def cabolCurrentStakeCredentialTxOutRefPathField (path : List Nat) (ctx : ScriptContext) : Option TxOutRef :=
  match cabolCurrentStakeCredentialPathField path ctx with
  | some value => cabolTxOutRefFromData value
  | none => none

def cabolCurrentVoterPathField (path : List Nat) (ctx : ScriptContext) : Option Data :=
  match ctx.scriptContextScriptInfo with
  | .VotingScript voter => cabolDataPathField path (IsData.toData voter)
  | _ => none

def cabolCurrentVoterBytesPathField (path : List Nat) (ctx : ScriptContext) : Option PubKeyHash :=
  match cabolCurrentVoterPathField path ctx with
  | some (Data.B value) => some value
  | _ => none

def cabolCurrentVoterIntegerPathField (path : List Nat) (ctx : ScriptContext) : Option Integer :=
  match cabolCurrentVoterPathField path ctx with
  | some (Data.I value) => some value
  | _ => none

def cabolCurrentVoterTxOutRefPathField (path : List Nat) (ctx : ScriptContext) : Option TxOutRef :=
  match cabolCurrentVoterPathField path ctx with
  | some value => cabolTxOutRefFromData value
  | none => none

def cabolConsumedUtxoCount (ref : TxOutRef) (ctx : ScriptContext) : Integer :=
  if utxoConsumed ref ctx.scriptContextTxInfo.txInfoInputs then 1 else 0

def cabolReferenceInputUtxoCount (ref : TxOutRef) (ctx : ScriptContext) : Integer :=
  if utxoConsumed ref ctx.scriptContextTxInfo.txInfoReferenceInputs then 1 else 0

def cabolSerialiseData (d : Data) : CurrencySymbol :=
  match PlutusCore.Cbor.encodeData d with
  | some bytes => { data := bytes }
  | none => ""

def cabolDataConstrTag (data : Data) : Option Integer :=
  match data with
  | Data.Constr tag _ => some tag
  | _ => none

def cabolDataConstrFieldData (data : Data) (index : Nat) : Option Data :=
  match data with
  | Data.Constr _ fields =>
      match fields[index]? with
      | some value => some value
      | none => none
  | _ => none

def cabolDataConstrFieldInteger (data : Data) (index : Nat) : Option Integer :=
  match cabolDataConstrFieldData data index with
  | some (Data.I value) => some value
  | _ => none

def cabolDataConstrFieldBytes (data : Data) (index : Nat) : Option CurrencySymbol :=
  match cabolDataConstrFieldData data index with
  | some (Data.B value) => some value
  | _ => none

def cabolDataListFields : Data -> Option (List Data)
  | Data.List fields => some fields
  | _ => none

def cabolDataListHead : Data -> Option Data
  | Data.List (head :: _) => some head
  | _ => none

def cabolDataListTail : Data -> Option Data
  | Data.List (_ :: tail) => some (Data.List tail)
  | _ => none

def cabolDataListNull : Data -> Bool
  | Data.List [] => true
  | Data.List (_ :: _) => false
  | _ => true

def cabolUnIData : Data -> Option Integer
  | Data.I value => some value
  | _ => none

def cabolUnBData : Data -> Option CurrencySymbol
  | Data.B value => some value
  | _ => none

def cabolScriptCredentialMatches (scriptHash : ScriptHash) : CardanoLedgerApi.V1.Credential.Credential -> Bool
  | .ScriptCredential actual => equalsData (Data.B actual) (Data.B scriptHash)
  | _ => false

def cabolHasScriptAddress (scriptHash : ScriptHash) (output : TxOut) : Bool :=
  cabolScriptCredentialMatches scriptHash output.txOutAddress.addressCredential

def cabolInputsAtScriptHashCount (scriptHash : ScriptHash) : List TxInInfo -> Integer
  | [] => 0
  | input :: rest =>
      (if cabolHasScriptAddress scriptHash input.txInInfoResolved then 1 else 0)
      + cabolInputsAtScriptHashCount scriptHash rest

def cabolInputsAtScriptHashCountBounded : Nat -> ScriptHash -> List TxInInfo -> Integer
  | 0, _, _ => 0
  | Nat.succ _, _, [] => 0
  | Nat.succ remaining, scriptHash, input :: rest =>
      (if cabolHasScriptAddress scriptHash input.txInInfoResolved then 1 else 0)
      + cabolInputsAtScriptHashCountBounded remaining scriptHash rest

def cabolDataTxOutScriptHashMatches (scriptHash : ScriptHash) : Data -> Bool
  | Data.Constr _ fields =>
      match fields[0]? with
      | some (Data.Constr _ addressFields) =>
          match addressFields[0]? with
          | some (Data.Constr tag credentialFields) =>
              if tag = 1 then
                match credentialFields[0]? with
                | some (Data.B actual) => equalsData (Data.B actual) (Data.B scriptHash)
                | _ => false
              else false
          | _ => false
      | _ => false
  | _ => false

def cabolDataTxInResolvedScriptHashMatches (scriptHash : ScriptHash) : Data -> Bool
  | Data.Constr _ fields =>
      match fields[1]? with
      | some output => cabolDataTxOutScriptHashMatches scriptHash output
      | none => false
  | _ => false

def cabolDataTxOutInlineDatumFieldEquals (idx : Nat) (expected : Data) : Data -> Bool
  | Data.Constr _ fields =>
      match fields[2]? with
      | some (Data.Constr tag datumFields) =>
          if tag = 2 then
            match datumFields[0]? with
            | some (Data.Constr _ innerFields) =>
                match innerFields[idx]? with
                | some value => equalsData value expected
                | none => false
            | _ => false
          else false
      | _ => false
  | _ => false

def cabolDataTxInResolvedInlineDatumFieldEquals (idx : Nat) (expected : Data) : Data -> Bool
  | Data.Constr _ fields =>
      match fields[1]? with
      | some output => cabolDataTxOutInlineDatumFieldEquals idx expected output
      | none => false
  | _ => false

def cabolDataTxOutInlineDatumEquals (expected : Data) : Data -> Bool
  | Data.Constr _ fields =>
      match fields[2]? with
      | some (Data.Constr tag datumFields) =>
          if tag = 2 then
            match datumFields[0]? with
            | some actual => equalsData actual expected
            | none => false
          else false
      | _ => false
  | _ => false

def cabolDataTxInResolvedInlineDatumEquals (expected : Data) : Data -> Bool
  | Data.Constr _ fields =>
      match fields[1]? with
      | some output => cabolDataTxOutInlineDatumEquals expected output
      | none => false
  | _ => false

def cabolOutputsAtScriptHashCount (scriptHash : ScriptHash) : List TxOut -> Integer
  | [] => 0
  | output :: rest =>
      (if cabolHasScriptAddress scriptHash output then 1 else 0)
      + cabolOutputsAtScriptHashCount scriptHash rest

def cabolOutputsAtScriptHashCountBounded : Nat -> ScriptHash -> List TxOut -> Integer
  | 0, _, _ => 0
  | Nat.succ _, _, [] => 0
  | Nat.succ remaining, scriptHash, output :: rest =>
      (if cabolHasScriptAddress scriptHash output then 1 else 0)
      + cabolOutputsAtScriptHashCountBounded remaining scriptHash rest

def cabolOutputsAtScriptHashLovelaceTotalQuantity
    (scriptHash : ScriptHash) : List TxOut -> Integer
  | [] => 0
  | output :: rest =>
      (if cabolHasScriptAddress scriptHash output then
        lovelaceOf output.txOutValue
      else 0)
      + cabolOutputsAtScriptHashLovelaceTotalQuantity scriptHash rest

def cabolInputsAtScriptHashLovelaceTotalQuantity
    (scriptHash : ScriptHash) : List TxInInfo -> Integer
  | [] => 0
  | input :: rest =>
      (if cabolHasScriptAddress scriptHash input.txInInfoResolved then
        lovelaceOf input.txInInfoResolved.txOutValue
      else 0)
      + cabolInputsAtScriptHashLovelaceTotalQuantity scriptHash rest

def cabolOutputsAtScriptHashLovelaceAtLeastCount
    (scriptHash : ScriptHash)
    (minimum : Integer) : List TxOut -> Integer
  | [] => 0
  | output :: rest =>
      (if cabolHasScriptAddress scriptHash output
          && lovelaceOf output.txOutValue >= minimum then 1 else 0)
      + cabolOutputsAtScriptHashLovelaceAtLeastCount scriptHash minimum rest

def cabolInputsAtScriptHashLovelaceAtLeastCount
    (scriptHash : ScriptHash)
    (minimum : Integer) : List TxInInfo -> Integer
  | [] => 0
  | input :: rest =>
      (if cabolHasScriptAddress scriptHash input.txInInfoResolved
          && lovelaceOf input.txInInfoResolved.txOutValue >= minimum then 1 else 0)
      + cabolInputsAtScriptHashLovelaceAtLeastCount scriptHash minimum rest

def cabolOutputInlineDatumFieldEquals (idx : Nat) (expected : Data) (output : TxOut) : Bool :=
  match output.txOutDatum with
  | .OutputDatum (Data.Constr _ fields) =>
      match fields[idx]? with
      | some value => equalsData value expected
      | none => false
  | _ => false

inductive CabolIntegerComparison where
  | lessThan
  | greaterThan
  | notLessThan
  | notGreaterThan

def cabolCompareInteger
    (cmp : CabolIntegerComparison)
    (actual : Integer)
    (expected : Integer) : Bool :=
  match cmp with
  | .lessThan => if actual < expected then true else false
  | .greaterThan => if actual > expected then true else false
  | .notLessThan => if actual >= expected then true else false
  | .notGreaterThan => if actual <= expected then true else false

def cabolOutputInlineDatumFieldIntegerCompare
    (idx : Nat)
    (cmp : CabolIntegerComparison)
    (expected : Integer)
    (output : TxOut) : Bool :=
  match output.txOutDatum with
  | .OutputDatum (Data.Constr _ fields) =>
      match fields[idx]? with
      | some (Data.I actual) => cabolCompareInteger cmp actual expected
      | _ => false
  | _ => false

def cabolOutputInlineDatumEquals (expected : Data) (output : TxOut) : Bool :=
  match output.txOutDatum with
  | .OutputDatum actual => equalsData actual expected
  | _ => false

def cabolOutputsAtScriptHashDatumFieldEqualsCount
    (scriptHash : ScriptHash)
    (idx : Nat)
    (expected : Data) : List TxOut -> Integer
  | [] => 0
  | output :: rest =>
      (if cabolHasScriptAddress scriptHash output
          && cabolOutputInlineDatumFieldEquals idx expected output then 1 else 0)
      + cabolOutputsAtScriptHashDatumFieldEqualsCount scriptHash idx expected rest

def cabolOutputsAtScriptHashDatumEqualsCount
    (scriptHash : ScriptHash)
    (expected : Data) : List TxOut -> Integer
  | [] => 0
  | output :: rest =>
      (if cabolHasScriptAddress scriptHash output
          && cabolOutputInlineDatumEquals expected output then 1 else 0)
      + cabolOutputsAtScriptHashDatumEqualsCount scriptHash expected rest

def cabolInputsAtScriptHashDatumEqualsCount
    (scriptHash : ScriptHash)
    (expected : Data) : List TxInInfo -> Integer
  | [] => 0
  | input :: rest =>
      (if cabolHasScriptAddress scriptHash input.txInInfoResolved
          && cabolOutputInlineDatumEquals expected input.txInInfoResolved then 1 else 0)
      + cabolInputsAtScriptHashDatumEqualsCount scriptHash expected rest

def cabolInputsAtScriptHashDatumFieldEqualsCount
    (scriptHash : ScriptHash)
    (idx : Nat)
    (expected : Data) : List TxInInfo -> Integer
  | [] => 0
  | input :: rest =>
      (if cabolHasScriptAddress scriptHash input.txInInfoResolved
          && cabolOutputInlineDatumFieldEquals idx expected input.txInInfoResolved then 1 else 0)
      + cabolInputsAtScriptHashDatumFieldEqualsCount scriptHash idx expected rest

def cabolOutputsAtScriptHashDatumFieldIntegerCompareCount
    (scriptHash : ScriptHash)
    (idx : Nat)
    (cmp : CabolIntegerComparison)
    (expected : Integer) : List TxOut -> Integer
  | [] => 0
  | output :: rest =>
      (if cabolHasScriptAddress scriptHash output
          && cabolOutputInlineDatumFieldIntegerCompare idx cmp expected output then 1 else 0)
      + cabolOutputsAtScriptHashDatumFieldIntegerCompareCount scriptHash idx cmp expected rest

def cabolInputsAtScriptHashDatumFieldIntegerCompareCount
    (scriptHash : ScriptHash)
    (idx : Nat)
    (cmp : CabolIntegerComparison)
    (expected : Integer) : List TxInInfo -> Integer
  | [] => 0
  | input :: rest =>
      (if cabolHasScriptAddress scriptHash input.txInInfoResolved
          && cabolOutputInlineDatumFieldIntegerCompare idx cmp expected input.txInInfoResolved then 1 else 0)
      + cabolInputsAtScriptHashDatumFieldIntegerCompareCount scriptHash idx cmp expected rest

def cabolOutputInlineDatumFieldConstrTagIs (idx : Nat) (expected : Integer) (output : TxOut) : Bool :=
  match output.txOutDatum with
  | .OutputDatum (Data.Constr _ fields) =>
      match fields[idx]? with
      | some (Data.Constr tag _) => tag = expected
      | _ => false
  | _ => false

def cabolOutputsAtScriptHashDatumFieldConstrTagCount
    (scriptHash : ScriptHash)
    (idx : Nat)
    (expected : Integer) : List TxOut -> Integer
  | [] => 0
  | output :: rest =>
      (if cabolHasScriptAddress scriptHash output
          && cabolOutputInlineDatumFieldConstrTagIs idx expected output then 1 else 0)
      + cabolOutputsAtScriptHashDatumFieldConstrTagCount scriptHash idx expected rest

def cabolInputsAtScriptHashDatumFieldConstrTagCount
    (scriptHash : ScriptHash)
    (idx : Nat)
    (expected : Integer) : List TxInInfo -> Integer
  | [] => 0
  | input :: rest =>
      (if cabolHasScriptAddress scriptHash input.txInInfoResolved
          && cabolOutputInlineDatumFieldConstrTagIs idx expected input.txInInfoResolved then 1 else 0)
      + cabolInputsAtScriptHashDatumFieldConstrTagCount scriptHash idx expected rest

def cabolOutputDatumHashIs (expected : DatumHash) (output : TxOut) : Bool :=
  match output.txOutDatum with
  | .OutputDatumHash actual => actual = expected
  | _ => false

def cabolOutputsAtScriptHashDatumHashCount
    (scriptHash : ScriptHash)
    (expected : DatumHash) : List TxOut -> Integer
  | [] => 0
  | output :: rest =>
      (if cabolHasScriptAddress scriptHash output
          && cabolOutputDatumHashIs expected output then 1 else 0)
      + cabolOutputsAtScriptHashDatumHashCount scriptHash expected rest

def cabolInputsAtScriptHashDatumHashCount
    (scriptHash : ScriptHash)
    (expected : DatumHash) : List TxInInfo -> Integer
  | [] => 0
  | input :: rest =>
      (if cabolHasScriptAddress scriptHash input.txInInfoResolved
          && cabolOutputDatumHashIs expected input.txInInfoResolved then 1 else 0)
      + cabolInputsAtScriptHashDatumHashCount scriptHash expected rest

def cabolOutputAddressMatches (expected : Data) (output : TxOut) : Bool :=
  match (IsData.fromData expected : Option Address) with
  | some address => output.txOutAddress == address
  | none => false

def cabolDataTxOutAddressMatches (expected : Data) : Data -> Bool
  | Data.Constr _ fields =>
      match fields[0]? with
      | some actual => equalsData actual expected
      | none => false
  | _ => false

def cabolDataTxOutLovelace : Data -> Integer
  | Data.Constr _ fields =>
      match fields[1]? with
      | some (Data.Map ((policy, Data.Map ((name, Data.I amount) :: _)) :: _)) =>
          if policy = Data.B "" then
            if name = Data.B "" then amount else 0
          else 0
      | _ => 0
  | _ => 0

def cabolDataTxInResolvedLovelace : Data -> Integer
  | Data.Constr _ fields =>
      match fields[1]? with
      | some output => cabolDataTxOutLovelace output
      | none => 0
  | _ => 0

def cabolOutputsAtAddressCount
    (expected : Data) : List TxOut -> Integer
  | [] => 0
  | output :: rest =>
      (if cabolOutputAddressMatches expected output then 1 else 0)
      + cabolOutputsAtAddressCount expected rest

def cabolInputsAtAddressCount
    (expected : Data) : List TxInInfo -> Integer
  | [] => 0
  | input :: rest =>
      (if cabolOutputAddressMatches expected input.txInInfoResolved then 1 else 0)
      + cabolInputsAtAddressCount expected rest

def cabolOutputsAtAddressLovelaceAtLeastCount
    (expected : Data)
    (minimum : Integer) : List TxOut -> Integer
  | [] => 0
  | output :: rest =>
      (if cabolOutputAddressMatches expected output
          && lovelaceOf output.txOutValue >= minimum then 1 else 0)
      + cabolOutputsAtAddressLovelaceAtLeastCount expected minimum rest

def cabolOutputsAtAddressLovelaceAtLeastCountBounded
    : Nat -> Data -> Integer -> List TxOut -> Integer
  | 0, _, _, _ => 0
  | Nat.succ _, _, _, [] => 0
  | Nat.succ remaining, expected, minimum, output :: rest =>
      (if cabolOutputAddressMatches expected output
          && lovelaceOf output.txOutValue >= minimum then 1 else 0)
      + cabolOutputsAtAddressLovelaceAtLeastCountBounded remaining expected minimum rest

def cabolInputsAtAddressLovelaceAtLeastCount
    (expected : Data)
    (minimum : Integer) : List TxInInfo -> Integer
  | [] => 0
  | input :: rest =>
      (if cabolOutputAddressMatches expected input.txInInfoResolved
          && lovelaceOf input.txInInfoResolved.txOutValue >= minimum then 1 else 0)
      + cabolInputsAtAddressLovelaceAtLeastCount expected minimum rest

def cabolInputsAtAddressLovelaceAtLeastCountBounded
    : Nat -> Data -> Integer -> List TxInInfo -> Integer
  | 0, _, _, _ => 0
  | Nat.succ _, _, _, [] => 0
  | Nat.succ remaining, expected, minimum, input :: rest =>
      (if cabolOutputAddressMatches expected input.txInInfoResolved
          && lovelaceOf input.txInInfoResolved.txOutValue >= minimum then 1 else 0)
      + cabolInputsAtAddressLovelaceAtLeastCountBounded remaining expected minimum rest

def cabolOutputsAtAddressLovelaceTotalQuantity
    (expected : Data) : List TxOut -> Integer
  | [] => 0
  | output :: rest =>
      (if cabolOutputAddressMatches expected output then
        lovelaceOf output.txOutValue
      else 0)
      + cabolOutputsAtAddressLovelaceTotalQuantity expected rest

def cabolInputsAtAddressLovelaceTotalQuantity
    (expected : Data) : List TxInInfo -> Integer
  | [] => 0
  | input :: rest =>
      (if cabolOutputAddressMatches expected input.txInInfoResolved then
        lovelaceOf input.txInInfoResolved.txOutValue
      else 0)
      + cabolInputsAtAddressLovelaceTotalQuantity expected rest

def cabolAssetQuantityInTokens (name : TokenName) : List (Prod Data Data) -> Integer
  | [] => 0
  | (Data.B name', Data.I n) :: rest =>
      (if name == name' then n else 0)
      + cabolAssetQuantityInTokens name rest
  | _ :: rest => cabolAssetQuantityInTokens name rest

def cabolAssetQuantityInValue (cs : CurrencySymbol) (name : TokenName) : Value -> Integer
  | [] => 0
  | (Data.B cs', Data.Map tokens) :: rest =>
      (if cs == cs' then cabolAssetQuantityInTokens name tokens else 0)
      + cabolAssetQuantityInValue cs name rest
  | _ :: rest => cabolAssetQuantityInValue cs name rest

def cabolInputsAssetTotalQuantity
    (cs : CurrencySymbol)
    (name : TokenName) : List TxInInfo -> Integer
  | [] => 0
  | input :: rest =>
      cabolAssetQuantityInValue cs name input.txInInfoResolved.txOutValue
      + cabolInputsAssetTotalQuantity cs name rest

def cabolOutputsAtPubKeyAssetTotalQuantity
    (pkh : PubKeyHash)
    (cs : CurrencySymbol)
    (name : TokenName) : List TxOut -> Integer
  | [] => 0
  | output :: rest =>
      (if hasPubKeyAddress pkh output then
        cabolAssetQuantityInValue cs name output.txOutValue
      else 0)
      + cabolOutputsAtPubKeyAssetTotalQuantity pkh cs name rest

def cabolAssetPresentInTokens (name : TokenName) : List (Prod Data Data) -> Bool
  | [] => false
  | (Data.B name', Data.I n) :: rest =>
      if name == name' then
        if n == 0 then false else true
      else cabolAssetPresentInTokens name rest
  | _ :: rest => cabolAssetPresentInTokens name rest

def cabolAssetPresentInValue (cs : CurrencySymbol) (name : TokenName) : Value -> Bool
  | [] => false
  | (Data.B cs', Data.Map tokens) :: rest =>
      if cs == cs' then
        cabolAssetPresentInTokens name tokens
      else cabolAssetPresentInValue cs name rest
  | _ :: rest => cabolAssetPresentInValue cs name rest

def cabolOutputsAtAddressAssetCount
    (expected : Data)
    (cs : CurrencySymbol)
    (name : TokenName) : List TxOut -> Integer
  | [] => 0
  | output :: rest =>
      (if cabolOutputAddressMatches expected output
          && cabolAssetPresentInValue cs name output.txOutValue then 1 else 0)
      + cabolOutputsAtAddressAssetCount expected cs name rest

def cabolInputsAtAddressAssetCount
    (expected : Data)
    (cs : CurrencySymbol)
    (name : TokenName) : List TxInInfo -> Integer
  | [] => 0
  | input :: rest =>
      (if cabolOutputAddressMatches expected input.txInInfoResolved
          && cabolAssetPresentInValue cs name input.txInInfoResolved.txOutValue then 1 else 0)
      + cabolInputsAtAddressAssetCount expected cs name rest

def cabolOutputsAtAddressAssetTotalQuantity
    (expected : Data)
    (cs : CurrencySymbol)
    (name : TokenName) : List TxOut -> Integer
  | [] => 0
  | output :: rest =>
      (if cabolOutputAddressMatches expected output then
        cabolAssetQuantityInValue cs name output.txOutValue
      else 0)
      + cabolOutputsAtAddressAssetTotalQuantity expected cs name rest

def cabolInputsAtAddressAssetTotalQuantity
    (expected : Data)
    (cs : CurrencySymbol)
    (name : TokenName) : List TxInInfo -> Integer
  | [] => 0
  | input :: rest =>
      (if cabolOutputAddressMatches expected input.txInInfoResolved then
        cabolAssetQuantityInValue cs name input.txInInfoResolved.txOutValue
      else 0)
      + cabolInputsAtAddressAssetTotalQuantity expected cs name rest

def cabolOutputsAtAddressDatumFieldEqualsCount
    (expectedAddress : Data)
    (idx : Nat)
    (expectedDatum : Data) : List TxOut -> Integer
  | [] => 0
  | output :: rest =>
      (if cabolOutputAddressMatches expectedAddress output
          && cabolOutputInlineDatumFieldEquals idx expectedDatum output then 1 else 0)
      + cabolOutputsAtAddressDatumFieldEqualsCount expectedAddress idx expectedDatum rest

def cabolOutputsAtAddressDatumFieldConstrTagCount
    (expectedAddress : Data)
    (idx : Nat)
    (expectedTag : Integer) : List TxOut -> Integer
  | [] => 0
  | output :: rest =>
      (if cabolOutputAddressMatches expectedAddress output
          && cabolOutputInlineDatumFieldConstrTagIs idx expectedTag output then 1 else 0)
      + cabolOutputsAtAddressDatumFieldConstrTagCount expectedAddress idx expectedTag rest

def cabolInputsAtAddressDatumFieldEqualsCount
    (expectedAddress : Data)
    (idx : Nat)
    (expectedDatum : Data) : List TxInInfo -> Integer
  | [] => 0
  | input :: rest =>
      (if cabolOutputAddressMatches expectedAddress input.txInInfoResolved
          && cabolOutputInlineDatumFieldEquals idx expectedDatum input.txInInfoResolved then 1 else 0)
      + cabolInputsAtAddressDatumFieldEqualsCount expectedAddress idx expectedDatum rest

def cabolOutputsAtAddressDatumFieldIntegerCompareCount
    (expectedAddress : Data)
    (idx : Nat)
    (cmp : CabolIntegerComparison)
    (expected : Integer) : List TxOut -> Integer
  | [] => 0
  | output :: rest =>
      (if cabolOutputAddressMatches expectedAddress output
          && cabolOutputInlineDatumFieldIntegerCompare idx cmp expected output then 1 else 0)
      + cabolOutputsAtAddressDatumFieldIntegerCompareCount expectedAddress idx cmp expected rest

def cabolInputsAtAddressDatumFieldIntegerCompareCount
    (expectedAddress : Data)
    (idx : Nat)
    (cmp : CabolIntegerComparison)
    (expected : Integer) : List TxInInfo -> Integer
  | [] => 0
  | input :: rest =>
      (if cabolOutputAddressMatches expectedAddress input.txInInfoResolved
          && cabolOutputInlineDatumFieldIntegerCompare idx cmp expected input.txInInfoResolved then 1 else 0)
      + cabolInputsAtAddressDatumFieldIntegerCompareCount expectedAddress idx cmp expected rest

def cabolInputsAtAddressDatumFieldConstrTagCount
    (expectedAddress : Data)
    (idx : Nat)
    (expectedTag : Integer) : List TxInInfo -> Integer
  | [] => 0
  | input :: rest =>
      (if cabolOutputAddressMatches expectedAddress input.txInInfoResolved
          && cabolOutputInlineDatumFieldConstrTagIs idx expectedTag input.txInInfoResolved then 1 else 0)
      + cabolInputsAtAddressDatumFieldConstrTagCount expectedAddress idx expectedTag rest

def cabolOutputsAtAddressDatumEqualsCount
    (expectedAddress : Data)
    (expectedDatum : Data) : List TxOut -> Integer
  | [] => 0
  | output :: rest =>
      (if cabolOutputAddressMatches expectedAddress output
          && cabolOutputInlineDatumEquals expectedDatum output then 1 else 0)
      + cabolOutputsAtAddressDatumEqualsCount expectedAddress expectedDatum rest

def cabolInputsAtAddressDatumEqualsCount
    (expectedAddress : Data)
    (expectedDatum : Data) : List TxInInfo -> Integer
  | [] => 0
  | input :: rest =>
      (if cabolOutputAddressMatches expectedAddress input.txInInfoResolved
          && cabolOutputInlineDatumEquals expectedDatum input.txInInfoResolved then 1 else 0)
      + cabolInputsAtAddressDatumEqualsCount expectedAddress expectedDatum rest

def cabolOutputsAtAddressDatumHashCount
    (expectedAddress : Data)
    (expectedHash : DatumHash) : List TxOut -> Integer
  | [] => 0
  | output :: rest =>
      (if cabolOutputAddressMatches expectedAddress output
          && cabolOutputDatumHashIs expectedHash output then 1 else 0)
      + cabolOutputsAtAddressDatumHashCount expectedAddress expectedHash rest

def cabolInputsAtAddressDatumHashCount
    (expectedAddress : Data)
    (expectedHash : DatumHash) : List TxInInfo -> Integer
  | [] => 0
  | input :: rest =>
      (if cabolOutputAddressMatches expectedAddress input.txInInfoResolved
          && cabolOutputDatumHashIs expectedHash input.txInInfoResolved then 1 else 0)
      + cabolInputsAtAddressDatumHashCount expectedAddress expectedHash rest

def cabolOutputsAtScriptHashAssetTotalQuantity
    (scriptHash : ScriptHash)
    (cs : CurrencySymbol)
    (name : TokenName) : List TxOut -> Integer
  | [] => 0
  | output :: rest =>
      (if cabolHasScriptAddress scriptHash output then
        cabolAssetQuantityInValue cs name output.txOutValue
      else 0)
      + cabolOutputsAtScriptHashAssetTotalQuantity scriptHash cs name rest

def cabolOutputsAtScriptHashAssetTotalQuantityBounded
    : Nat -> ScriptHash -> CurrencySymbol -> TokenName -> List TxOut -> Integer
  | 0, _, _, _, _ => 0
  | Nat.succ _, _, _, _, [] => 0
  | Nat.succ remaining, scriptHash, cs, name, output :: rest =>
      (if cabolHasScriptAddress scriptHash output then
        cabolAssetQuantityInValue cs name output.txOutValue
      else 0)
      + cabolOutputsAtScriptHashAssetTotalQuantityBounded remaining scriptHash cs name rest

def cabolInputsAtScriptHashAssetTotalQuantity
    (scriptHash : ScriptHash)
    (cs : CurrencySymbol)
    (name : TokenName) : List TxInInfo -> Integer
  | [] => 0
  | input :: rest =>
      (if cabolHasScriptAddress scriptHash input.txInInfoResolved then
        cabolAssetQuantityInValue cs name input.txInInfoResolved.txOutValue
      else 0)
      + cabolInputsAtScriptHashAssetTotalQuantity scriptHash cs name rest

def cabolInputsAtScriptHashAssetTotalQuantityBounded
    : Nat -> ScriptHash -> CurrencySymbol -> TokenName -> List TxInInfo -> Integer
  | 0, _, _, _, _ => 0
  | Nat.succ _, _, _, _, [] => 0
  | Nat.succ remaining, scriptHash, cs, name, input :: rest =>
      (if cabolHasScriptAddress scriptHash input.txInInfoResolved then
        cabolAssetQuantityInValue cs name input.txInInfoResolved.txOutValue
      else 0)
      + cabolInputsAtScriptHashAssetTotalQuantityBounded remaining scriptHash cs name rest

def cabolOutputsAtScriptHashAssetCount
    (scriptHash : ScriptHash)
    (cs : CurrencySymbol)
    (name : TokenName) : List TxOut -> Integer
  | [] => 0
  | output :: rest =>
      (if cabolHasScriptAddress scriptHash output
          && cabolAssetPresentInValue cs name output.txOutValue then 1 else 0)
      + cabolOutputsAtScriptHashAssetCount scriptHash cs name rest

def cabolInputsAtScriptHashAssetCount
    (scriptHash : ScriptHash)
    (cs : CurrencySymbol)
    (name : TokenName) : List TxInInfo -> Integer
  | [] => 0
  | input :: rest =>
      (if cabolHasScriptAddress scriptHash input.txInInfoResolved
          && cabolAssetPresentInValue cs name input.txInInfoResolved.txOutValue then 1 else 0)
      + cabolInputsAtScriptHashAssetCount scriptHash cs name rest

def cabolTokenCountInValue (cs : CurrencySymbol) (value : Value) : Integer :=
  match value with
  | [] => 0
  | (Data.B cs', Data.Map tokens) :: rest =>
      if cs == cs' then Int.ofNat tokens.length
      else cabolTokenCountInValue cs rest
  | _ :: rest => cabolTokenCountInValue cs rest

def cabolSumTokenQuantities (tokens : List (Prod Data Data)) : Integer :=
  match tokens with
  | [] => 0
  | (_, Data.I n) :: rest => n + cabolSumTokenQuantities rest
  | _ :: rest => cabolSumTokenQuantities rest

def cabolTotalQuantityInValue (cs : CurrencySymbol) (value : Value) : Integer :=
  match value with
  | [] => 0
  | (Data.B cs', Data.Map tokens) :: rest =>
      if cs == cs' then cabolSumTokenQuantities tokens
      else cabolTotalQuantityInValue cs rest
  | _ :: rest => cabolTotalQuantityInValue cs rest

def cabolMintCurrentPolicyAssetCount (ctx : ScriptContext) : Integer :=
  match ownCurrencySymbol ctx with
  | some cs => cabolTokenCountInValue cs ctx.scriptContextTxInfo.txInfoMint
  | none => 0

def cabolMintPolicyAssetCount (cs : CurrencySymbol) (ctx : ScriptContext) : Integer :=
  cabolTokenCountInValue cs ctx.scriptContextTxInfo.txInfoMint

def cabolMintCurrentPolicyTotalQuantity (ctx : ScriptContext) : Integer :=
  match ownCurrencySymbol ctx with
  | some cs => cabolTotalQuantityInValue cs ctx.scriptContextTxInfo.txInfoMint
  | none => 0

def cabolMintCurrentPolicyAssetTotalQuantity (name : TokenName) (ctx : ScriptContext) : Integer :=
  match ownCurrencySymbol ctx with
  | some cs => cabolAssetQuantityInValue cs name ctx.scriptContextTxInfo.txInfoMint
  | none => 0

def cabolMintAssetTotalQuantity (cs : CurrencySymbol) (name : TokenName) (ctx : ScriptContext) : Integer :=
  cabolAssetQuantityInValue cs name ctx.scriptContextTxInfo.txInfoMint

def cabolCurrentPolicyIdIs (expected : CurrencySymbol) (ctx : ScriptContext) : Prop :=
  ownCurrencySymbol ctx = some expected

def cabolCurrentSpendingUtxoIs (expected : TxOutRef) (ctx : ScriptContext) : Prop :=
  match ctx.scriptContextScriptInfo with
  | .SpendingScript ref _ => ref = expected
  | _ => False

def cabolDataConstrTagIs (expected : Integer) (data : Data) : Prop :=
  match data with
  | Data.Constr tag _ => tag = expected
  | _ => False

def cabolDataIntegerCompare
    (cmp : CabolIntegerComparison)
    (expected : Integer)
    (data : Data) : Prop :=
  match data with
  | Data.I actual =>
      if cabolCompareInteger cmp actual expected then True else False
  | _ => False

def cabolCurrentRedeemerConstrTagIs (expected : Integer) (ctx : ScriptContext) : Prop :=
  cabolDataConstrTagIs expected ctx.scriptContextRedeemer

def cabolCurrentRedeemerIs (expected : Data) (ctx : ScriptContext) : Prop :=
  ctx.scriptContextRedeemer = expected

def cabolCurrentRedeemerDataFieldEquals (idx : Nat) (expected : Data) (ctx : ScriptContext) : Prop :=
  match cabolRedeemerPathField [idx] ctx with
  | some value => value = expected
  | none => False

def cabolCurrentRedeemerDataFieldIntegerCompare
    (idx : Nat)
    (cmp : CabolIntegerComparison)
    (expected : Integer)
    (ctx : ScriptContext) : Prop :=
  match cabolRedeemerPathField [idx] ctx with
  | some value => cabolDataIntegerCompare cmp expected value
  | none => False

def cabolCurrentRedeemerDataFieldConstrTagIs (idx : Nat) (expected : Integer) (ctx : ScriptContext) : Prop :=
  match cabolRedeemerPathField [idx] ctx with
  | some value => cabolDataConstrTagIs expected value
  | none => False

def cabolCurrentDatumConstrTagIs (expected : Integer) (ctx : ScriptContext) : Prop :=
  match cabolSpendingDatum ctx with
  | some datum => cabolDataConstrTagIs expected datum
  | none => False

def cabolCurrentDatumIs (expected : Data) (ctx : ScriptContext) : Prop :=
  match cabolSpendingDatum ctx with
  | some datum => datum = expected
  | none => False

def cabolCurrentDatumDataFieldEquals (idx : Nat) (expected : Data) (ctx : ScriptContext) : Prop :=
  match cabolDatumPathField [idx] ctx with
  | some value => value = expected
  | none => False

def cabolCurrentDatumDataFieldIntegerCompare
    (idx : Nat)
    (cmp : CabolIntegerComparison)
    (expected : Integer)
    (ctx : ScriptContext) : Prop :=
  match cabolDatumPathField [idx] ctx with
  | some value => cabolDataIntegerCompare cmp expected value
  | none => False

def cabolCurrentDatumDataFieldConstrTagIs (idx : Nat) (expected : Integer) (ctx : ScriptContext) : Prop :=
  match cabolDatumPathField [idx] ctx with
  | some value => cabolDataConstrTagIs expected value
  | none => False

def cabolCurrentCertificateConstrTagIs (expected : Integer) (ctx : ScriptContext) : Prop :=
  match ctx.scriptContextScriptInfo with
  | .CertifyingScript _ cert => cabolDataConstrTagIs expected (IsData.toData cert)
  | _ => False

def cabolCurrentCertificateIs (expected : Data) (ctx : ScriptContext) : Prop :=
  match ctx.scriptContextScriptInfo with
  | .CertifyingScript _ cert => IsData.toData cert = expected
  | _ => False

def cabolCurrentCertificateDataFieldEquals (idx : Nat) (expected : Data) (ctx : ScriptContext) : Prop :=
  match cabolCurrentCertificatePathField [idx] ctx with
  | some value => value = expected
  | none => False

def cabolCurrentCertificateDataFieldIntegerCompare
    (idx : Nat)
    (cmp : CabolIntegerComparison)
    (expected : Integer)
    (ctx : ScriptContext) : Prop :=
  match cabolCurrentCertificatePathField [idx] ctx with
  | some value => cabolDataIntegerCompare cmp expected value
  | none => False

def cabolCurrentCertificateDataFieldConstrTagIs (idx : Nat) (expected : Integer) (ctx : ScriptContext) : Prop :=
  match cabolCurrentCertificatePathField [idx] ctx with
  | some value => cabolDataConstrTagIs expected value
  | none => False

def cabolCurrentCertIndexIs (expected : Integer) (ctx : ScriptContext) : Prop :=
  match ctx.scriptContextScriptInfo with
  | .CertifyingScript idx _ => idx = expected
  | _ => False

def cabolCurrentCertIndexIntegerCompare
    (cmp : CabolIntegerComparison)
    (expected : Integer)
    (ctx : ScriptContext) : Prop :=
  match ctx.scriptContextScriptInfo with
  | .CertifyingScript idx _ =>
      if cabolCompareInteger cmp idx expected then True else False
  | _ => False

def cabolCurrentProposalActionConstrTagIs (expected : Integer) (ctx : ScriptContext) : Prop :=
  match ctx.scriptContextScriptInfo with
  | .ProposingScript _ proposal => cabolDataConstrTagIs expected proposal.ppGovernanceAction
  | _ => False

def cabolCurrentProposalActionIs (expected : Data) (ctx : ScriptContext) : Prop :=
  match ctx.scriptContextScriptInfo with
  | .ProposingScript _ proposal => proposal.ppGovernanceAction = expected
  | _ => False

def cabolCurrentProposalConstrTagIs (expected : Integer) (ctx : ScriptContext) : Prop :=
  match ctx.scriptContextScriptInfo with
  | .ProposingScript _ proposal => cabolDataConstrTagIs expected (IsData.toData proposal)
  | _ => False

def cabolCurrentProposalIs (expected : Data) (ctx : ScriptContext) : Prop :=
  match ctx.scriptContextScriptInfo with
  | .ProposingScript _ proposal => IsData.toData proposal = expected
  | _ => False

def cabolCurrentProposalActionDataFieldEquals (idx : Nat) (expected : Data) (ctx : ScriptContext) : Prop :=
  match cabolCurrentProposalActionPathField [idx] ctx with
  | some value => value = expected
  | none => False

def cabolCurrentProposalActionDataFieldIntegerCompare
    (idx : Nat)
    (cmp : CabolIntegerComparison)
    (expected : Integer)
    (ctx : ScriptContext) : Prop :=
  match cabolCurrentProposalActionPathField [idx] ctx with
  | some value => cabolDataIntegerCompare cmp expected value
  | none => False

def cabolCurrentProposalActionDataFieldConstrTagIs (idx : Nat) (expected : Integer) (ctx : ScriptContext) : Prop :=
  match cabolCurrentProposalActionPathField [idx] ctx with
  | some value => cabolDataConstrTagIs expected value
  | none => False

def cabolCurrentProposalDataFieldEquals (idx : Nat) (expected : Data) (ctx : ScriptContext) : Prop :=
  match cabolCurrentProposalPathField [idx] ctx with
  | some value => value = expected
  | none => False

def cabolCurrentProposalDataFieldIntegerCompare
    (idx : Nat)
    (cmp : CabolIntegerComparison)
    (expected : Integer)
    (ctx : ScriptContext) : Prop :=
  match cabolCurrentProposalPathField [idx] ctx with
  | some value => cabolDataIntegerCompare cmp expected value
  | none => False

def cabolCurrentProposalDataFieldConstrTagIs (idx : Nat) (expected : Integer) (ctx : ScriptContext) : Prop :=
  match cabolCurrentProposalPathField [idx] ctx with
  | some value => cabolDataConstrTagIs expected value
  | none => False

def cabolCurrentProposalIndexIs (expected : Integer) (ctx : ScriptContext) : Prop :=
  match ctx.scriptContextScriptInfo with
  | .ProposingScript idx _ => idx = expected
  | _ => False

def cabolCurrentProposalIndexIntegerCompare
    (cmp : CabolIntegerComparison)
    (expected : Integer)
    (ctx : ScriptContext) : Prop :=
  match ctx.scriptContextScriptInfo with
  | .ProposingScript idx _ =>
      if cabolCompareInteger cmp idx expected then True else False
  | _ => False

def cabolCurrentStakeCredentialConstrTagIs (expected : Integer) (ctx : ScriptContext) : Prop :=
  match ctx.scriptContextScriptInfo with
  | .RewardingScript cred => cabolDataConstrTagIs expected (IsData.toData cred)
  | _ => False

def cabolCurrentStakeCredentialIs (expected : Data) (ctx : ScriptContext) : Prop :=
  match ctx.scriptContextScriptInfo with
  | .RewardingScript cred => IsData.toData cred = expected
  | _ => False

def cabolCurrentStakeCredentialKeyHashIs (expected : PubKeyHash) (ctx : ScriptContext) : Prop :=
  match ctx.scriptContextScriptInfo with
  | .RewardingScript (.PubKeyCredential pkh) => pkh = expected
  | _ => False

def cabolCurrentStakeCredentialScriptHashIs (expected : ScriptHash) (ctx : ScriptContext) : Prop :=
  match ctx.scriptContextScriptInfo with
  | .RewardingScript (.ScriptCredential sh) => sh = expected
  | _ => False

def cabolCurrentStakeCredentialDataFieldEquals (idx : Nat) (expected : Data) (ctx : ScriptContext) : Prop :=
  match cabolCurrentStakeCredentialPathField [idx] ctx with
  | some value => value = expected
  | none => False

def cabolCurrentStakeCredentialDataFieldIntegerCompare
    (idx : Nat)
    (cmp : CabolIntegerComparison)
    (expected : Integer)
    (ctx : ScriptContext) : Prop :=
  match cabolCurrentStakeCredentialPathField [idx] ctx with
  | some value => cabolDataIntegerCompare cmp expected value
  | none => False

def cabolCurrentStakeCredentialDataFieldConstrTagIs (idx : Nat) (expected : Integer) (ctx : ScriptContext) : Prop :=
  match cabolCurrentStakeCredentialPathField [idx] ctx with
  | some value => cabolDataConstrTagIs expected value
  | none => False

def cabolCurrentVoterConstrTagIs (expected : Integer) (ctx : ScriptContext) : Prop :=
  match ctx.scriptContextScriptInfo with
  | .VotingScript voter => cabolDataConstrTagIs expected (IsData.toData voter)
  | _ => False

def cabolCurrentVoterIs (expected : Data) (ctx : ScriptContext) : Prop :=
  match ctx.scriptContextScriptInfo with
  | .VotingScript voter => IsData.toData voter = expected
  | _ => False

def cabolCurrentVoterCommitteeScriptHashIs (expected : ScriptHash) (ctx : ScriptContext) : Prop :=
  match ctx.scriptContextScriptInfo with
  | .VotingScript (.CommitteeVoter (.ScriptCredential sh)) => sh = expected
  | _ => False

def cabolCurrentVoterCommitteeKeyHashIs (expected : PubKeyHash) (ctx : ScriptContext) : Prop :=
  match ctx.scriptContextScriptInfo with
  | .VotingScript (.CommitteeVoter (.PubKeyCredential pkh)) => pkh = expected
  | _ => False

def cabolCurrentVoterDataFieldEquals (idx : Nat) (expected : Data) (ctx : ScriptContext) : Prop :=
  match cabolCurrentVoterPathField [idx] ctx with
  | some value => value = expected
  | none => False

def cabolCurrentVoterDataFieldIntegerCompare
    (idx : Nat)
    (cmp : CabolIntegerComparison)
    (expected : Integer)
    (ctx : ScriptContext) : Prop :=
  match cabolCurrentVoterPathField [idx] ctx with
  | some value => cabolDataIntegerCompare cmp expected value
  | none => False

def cabolCurrentVoterDataFieldConstrTagIs (idx : Nat) (expected : Integer) (ctx : ScriptContext) : Prop :=
  match cabolCurrentVoterPathField [idx] ctx with
  | some value => cabolDataConstrTagIs expected value
  | none => False

def cabolCurrentVoterDRepScriptHashIs (expected : ScriptHash) (ctx : ScriptContext) : Prop :=
  match ctx.scriptContextScriptInfo with
  | .VotingScript (.DRepVoter (.ScriptCredential sh)) => sh = expected
  | _ => False

def cabolCurrentVoterDRepKeyHashIs (expected : PubKeyHash) (ctx : ScriptContext) : Prop :=
  match ctx.scriptContextScriptInfo with
  | .VotingScript (.DRepVoter (.PubKeyCredential pkh)) => pkh = expected
  | _ => False

def cabolCurrentVoterStakePoolKeyHashIs (expected : PubKeyHash) (ctx : ScriptContext) : Prop :=
  match ctx.scriptContextScriptInfo with
  | .VotingScript (.StakePoolVoter pkh) => pkh = expected
  | _ => False

def cabolBoolHolds (b : Bool) : Prop :=
  if b then True else False

def cabolDataListContains (needle : Data) : List Data -> Bool
  | [] => false
  | head :: tail =>
      if equalsData needle head then true else cabolDataListContains needle tail

@[simp] theorem cabolDataListContains_nil (needle : Data) :
  cabolDataListContains needle [] = false := rfl

@[simp] theorem cabolDataListContains_cons (needle head : Data) (tail : List Data) :
  cabolDataListContains needle (head :: tail) =
    (if equalsData needle head then true else cabolDataListContains needle tail) := rfl

def cabolDataListContainsBounded : Nat -> Data -> List Data -> Bool
  | 0, _, _ => false
  | Nat.succ _, _, [] => false
  | Nat.succ remaining, needle, head :: tail =>
      if equalsData needle head then true
      else cabolDataListContainsBounded remaining needle tail

@[simp] theorem cabolTxInfoSignatoriesToListData_nil :
  CardanoLedgerApi.V1.Contexts.txInfoSignatoriesToListData [] = [] := rfl

@[simp] theorem cabolTxInfoSignatoriesToListData_cons
    (head : PubKeyHash)
    (tail : List PubKeyHash) :
  CardanoLedgerApi.V1.Contexts.txInfoSignatoriesToListData (head :: tail) =
    Data.B head :: CardanoLedgerApi.V1.Contexts.txInfoSignatoriesToListData tail := rfl

@[simp] theorem cabolTxInfoOutputsToListData_nil :
  CardanoLedgerApi.V2.Contexts.txInfoOutputsToListData ([] : List TxOut) = [] := rfl

@[simp] theorem cabolTxInfoOutputsToListData_cons
    (head : TxOut)
    (tail : List TxOut) :
  CardanoLedgerApi.V2.Contexts.txInfoOutputsToListData (head :: tail) =
    CardanoLedgerApi.IsData.Class.IsData.toData head ::
      CardanoLedgerApi.V2.Contexts.txInfoOutputsToListData tail := rfl

@[simp] theorem cabolTxInfoInputsToListData_nil :
  CardanoLedgerApi.V3.Contexts.txInfoInputsToListData ([] : List TxInInfo) = [] := rfl

@[simp] theorem cabolTxInfoInputsToListData_cons
    (head : TxInInfo)
    (tail : List TxInInfo) :
  CardanoLedgerApi.V3.Contexts.txInfoInputsToListData (head :: tail) =
    CardanoLedgerApi.IsData.Class.IsData.toData head ::
      CardanoLedgerApi.V3.Contexts.txInfoInputsToListData tail := rfl

@[simp] theorem cabolTxInfoDataField_validRange (ctx : ScriptContext) :
  cabolTxInfoDataField 7 ctx = some ctx.scriptContextTxInfo.txInfoValidRange := by
  rfl

@[simp] theorem cabolTxInfoDataField_signatories (ctx : ScriptContext) :
  cabolTxInfoDataField 8 ctx =
    some (Data.List
      (CardanoLedgerApi.V1.Contexts.txInfoSignatoriesToListData
        ctx.scriptContextTxInfo.txInfoSignatories)) := by
  rfl

def cabolIntegerAtLeast (actual minimum : Integer) : Prop :=
  cabolBoolHolds (PlutusCore.Integer.lessThanEqualsInteger minimum actual)

def cabolIntegerEquals (actual expected : Integer) : Prop :=
  cabolBoolHolds
    (PlutusCore.Integer.lessThanEqualsInteger actual expected
      && PlutusCore.Integer.lessThanEqualsInteger expected actual)

theorem cabolIntegerEquals_eq
    (actual expected : Integer) :
    cabolIntegerEquals actual expected ->
    actual = expected := by
  intro h
  unfold cabolIntegerEquals cabolBoolHolds at h
  cases hle :
      PlutusCore.Integer.lessThanEqualsInteger actual expected <;>
    cases hge :
      PlutusCore.Integer.lessThanEqualsInteger expected actual <;>
    simp [hle, hge] at h
  rw [PlutusCore.Integer.lessThanEqualsInteger_rfl] at hle hge
  exact Int.le_antisymm hle hge

def cabolFiniteLowerBoundStartFromData : Data -> Option Integer
  | Data.Constr _ fields =>
      match fields[0]? with
      | some (Data.Constr _ lowerFields) =>
          match lowerFields[0]? with
          | some (Data.Constr _ extendedFields) =>
              match extendedFields[0]? with
              | some (Data.I start) => some start
              | _ => none
          | _ => none
      | _ => none
  | _ => none

def cabolFiniteUpperBoundEndFromData : Data -> Option Integer
  | Data.Constr _ fields =>
      match fields[1]? with
      | some (Data.Constr _ upperFields) =>
          match upperFields[0]? with
          | some (Data.Constr _ extendedFields) =>
              match extendedFields[0]? with
              | some (Data.I finish) => some finish
              | _ => none
          | _ => none
      | _ => none
  | _ => none

def cabolValidTxRange (ctx : ScriptContext) : Prop :=
  cabolBoolHolds (validTxRange ctx.scriptContextTxInfo.txInfoValidRange)

def cabolValidSignatories (ctx : ScriptContext) : Prop :=
  cabolBoolHolds (validSigners ctx.scriptContextTxInfo.txInfoSignatories)

def cabolHasTxInputs (ctx : ScriptContext) : Prop :=
  match ctx.scriptContextTxInfo.txInfoInputs with
  | _ :: _ => True
  | [] => False

def cabolValidInputs (ctx : ScriptContext) : Prop :=
  cabolBoolHolds (CardanoLedgerApi.V3.Contexts.validInputs ctx)

def cabolValidReferenceInputs (ctx : ScriptContext) : Prop :=
  cabolBoolHolds (CardanoLedgerApi.V3.Contexts.validReferenceInputs ctx)

def cabolValidOutputs (ctx : ScriptContext) : Prop :=
  cabolBoolHolds
    (CardanoLedgerApi.V3.Contexts.validOutputs ctx.scriptContextTxInfo.txInfoOutputs)

def cabolPositiveFee (ctx : ScriptContext) : Prop :=
  cabolBoolHolds (ctx.scriptContextTxInfo.txInfoFee > 0)

def cabolTransactionFeeIntegerCompare
    (cmp : CabolIntegerComparison)
    (expected : Integer)
    (ctx : ScriptContext) : Prop :=
  if cabolCompareInteger cmp ctx.scriptContextTxInfo.txInfoFee expected then True else False

def cabolValidMintValue (ctx : ScriptContext) : Prop :=
  cabolBoolHolds
    (CardanoLedgerApi.V3.Contexts.validMintValue ctx.scriptContextTxInfo.txInfoMint)

def cabolValidWithdrawals (ctx : ScriptContext) : Prop :=
  cabolBoolHolds
    (CardanoLedgerApi.V3.Contexts.validWithdrawals ctx.scriptContextTxInfo.txInfoWdrl)

def cabolValidRedeemerMap (ctx : ScriptContext) : Prop :=
  cabolBoolHolds
    (CardanoLedgerApi.V3.Contexts.validRedeemerMap ctx.scriptContextTxInfo.txInfoRedeemers)

def cabolValidDatumMap (ctx : ScriptContext) : Prop :=
  cabolBoolHolds
    (CardanoLedgerApi.V2.validDatumMap ctx.scriptContextTxInfo.txInfoData)

def cabolValidVoterMap (ctx : ScriptContext) : Prop :=
  cabolBoolHolds
    (CardanoLedgerApi.V3.Contexts.validVoterMap ctx.scriptContextTxInfo.txInfoVotes)

def cabolValidTreasuryAmount (ctx : ScriptContext) : Prop :=
  cabolBoolHolds
    (CardanoLedgerApi.V3.Contexts.validTreasuryAmount ctx.scriptContextTxInfo.txInfoCurrentTreasuryAmount)

def cabolValidTreasuryDonation (ctx : ScriptContext) : Prop :=
  cabolBoolHolds
    (CardanoLedgerApi.V3.Contexts.validTreasuryDonation ctx.scriptContextTxInfo.txInfoTreasuryDonation)

def cabolValidScriptInfo (ctx : ScriptContext) : Prop :=
  cabolBoolHolds (CardanoLedgerApi.V3.Contexts.validScriptInfo ctx)

def cabolCurrentRedeemerPresent (ctx : ScriptContext) : Prop :=
  cabolBoolHolds
    (findRedeemer ctx.scriptContextScriptInfo.toScriptPurpose
      ctx.scriptContextTxInfo.txInfoRedeemers == some ctx.scriptContextRedeemer)

def cabolSpendingOwnInputPresent (ctx : ScriptContext) : Prop :=
  match findOwnInput ctx with
  | some _ => True
  | none => False

def cabolSpendingInputDatumValid (ctx : ScriptContext) : Prop :=
  match ctx.scriptContextScriptInfo with
  | .SpendingScript ownTxOutRef datum =>
      match resolveInput ownTxOutRef ctx.scriptContextTxInfo.txInfoInputs with
      | some tin => cabolBoolHolds (validInputDatum datum tin.txInInfoResolved ctx)
      | none => False
  | _ => False

def cabolTxSignedBy (signer : PubKeyHash) (ctx : ScriptContext) : Prop :=
  cabolBoolHolds
    (cabolDataListContains (Data.B signer)
      (CardanoLedgerApi.V1.Contexts.txInfoSignatoriesToListData
        ctx.scriptContextTxInfo.txInfoSignatories))

def cabolTxSignedByBounded (limit : Nat) (signer : PubKeyHash) (ctx : ScriptContext) : Prop :=
  cabolBoolHolds
    (cabolDataListContainsBounded limit (Data.B signer)
      (CardanoLedgerApi.V1.Contexts.txInfoSignatoriesToListData
        ctx.scriptContextTxInfo.txInfoSignatories))

@[simp] theorem cabolTxInfoDataField_signatories_contains
    (signer : PubKeyHash)
    (ctx : ScriptContext) :
  (match cabolTxInfoDataField 8 ctx with
   | some (Data.List signers) =>
       cabolBoolHolds (cabolDataListContains (Data.B signer) signers)
   | _ => False) =
    cabolTxSignedBy signer ctx := by
  rfl

@[simp] theorem cabolTxInfoDataField_signatories_contains_bounded
    (limit : Nat)
    (signer : PubKeyHash)
    (ctx : ScriptContext) :
  (match cabolTxInfoDataField 8 ctx with
   | some (Data.List signers) =>
       cabolBoolHolds
         (cabolDataListContainsBounded limit (Data.B signer) signers)
   | _ => False) =
    cabolTxSignedByBounded limit signer ctx := by
  rfl

def cabolValidityRangeStartAfter (deadline : Integer) (ctx : ScriptContext) : Prop :=
  match cabolFiniteLowerBoundStartFromData ctx.scriptContextTxInfo.txInfoValidRange with
  | some start => cabolBoolHolds (PlutusCore.Integer.lessThanInteger deadline start)
  | none => False

def cabolValidityRangeStartBefore (deadline : Integer) (ctx : ScriptContext) : Prop :=
  match cabolFiniteLowerBoundStartFromData ctx.scriptContextTxInfo.txInfoValidRange with
  | some start => cabolBoolHolds (PlutusCore.Integer.lessThanInteger start deadline)
  | none => False

def cabolValidityRangeEndAfter (deadline : Integer) (ctx : ScriptContext) : Prop :=
  match cabolFiniteUpperBoundEndFromData ctx.scriptContextTxInfo.txInfoValidRange with
  | some finish => cabolBoolHolds (PlutusCore.Integer.lessThanInteger deadline finish)
  | none => False

def cabolValidityRangeEndBefore (deadline : Integer) (ctx : ScriptContext) : Prop :=
  match cabolFiniteUpperBoundEndFromData ctx.scriptContextTxInfo.txInfoValidRange with
  | some finish => cabolBoolHolds (PlutusCore.Integer.lessThanInteger finish deadline)
  | none => False

@[simp] theorem cabolTxInfoDataField_validRange_start_after
    (deadline : Integer)
    (ctx : ScriptContext) :
  (match cabolTxInfoDataField 7 ctx with
   | some range =>
       match cabolFiniteLowerBoundStartFromData range with
       | some start =>
           cabolBoolHolds (PlutusCore.Integer.lessThanInteger deadline start)
       | none => False
   | none => False) =
    cabolValidityRangeStartAfter deadline ctx := by
  rfl

@[simp] theorem cabolTxInfoDataField_validRange_start_before
    (deadline : Integer)
    (ctx : ScriptContext) :
  (match cabolTxInfoDataField 7 ctx with
   | some range =>
       match cabolFiniteLowerBoundStartFromData range with
       | some start =>
           cabolBoolHolds (PlutusCore.Integer.lessThanInteger start deadline)
       | none => False
   | none => False) =
    cabolValidityRangeStartBefore deadline ctx := by
  rfl

@[simp] theorem cabolTxInfoDataField_validRange_end_after
    (deadline : Integer)
    (ctx : ScriptContext) :
  (match cabolTxInfoDataField 7 ctx with
   | some range =>
       match cabolFiniteUpperBoundEndFromData range with
       | some finish =>
           cabolBoolHolds (PlutusCore.Integer.lessThanInteger deadline finish)
       | none => False
   | none => False) =
    cabolValidityRangeEndAfter deadline ctx := by
  rfl

@[simp] theorem cabolTxInfoDataField_validRange_end_before
    (deadline : Integer)
    (ctx : ScriptContext) :
  (match cabolTxInfoDataField 7 ctx with
   | some range =>
       match cabolFiniteUpperBoundEndFromData range with
       | some finish =>
           cabolBoolHolds (PlutusCore.Integer.lessThanInteger finish deadline)
       | none => False
   | none => False) =
    cabolValidityRangeEndBefore deadline ctx := by
  rfl

def cabolTransactionSignedByCount
    (signers : List PubKeyHash)
    (txInfo : TxInfo) : Integer :=
  match signers with
  | [] => 0
  | signer :: rest =>
      (if txSignedBy signer txInfo then 1 else 0)
      + cabolTransactionSignedByCount rest txInfo

def cabolCountSignaturesIn
    (pairs : List (Integer × PubKeyHash))
    (txInfo : TxInfo) : Integer :=
  match pairs with
  | [] => 0
  | (present, signer) :: rest =>
      let restCount := cabolCountSignaturesIn rest txInfo
      if PlutusCore.Integer.equalsInteger present 1 then
        if txSignedBy signer txInfo then
          if PlutusCore.Integer.lessThanInteger restCount 0 then
            -1
          else
            1 + restCount
        else
          -1
      else
        restCount

%s
|}
    generated_decls
