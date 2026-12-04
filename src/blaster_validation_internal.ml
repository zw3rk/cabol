include Blaster_theorem_model_internal
open Cabol_common.Ast

let fail_theorem_operand_validation theorem message =
  failwith
    (with_source_location theorem.loc
       (Printf.sprintf "Blaster theorem %s: %s"
          theorem.node.theorem_name message))

let validate_external_parameter_for_theorem theorem ~operand ~expected kind =
  fail_theorem_operand_validation theorem
    (Printf.sprintf
       "parameter %s is declared USAGE %s, but is used as %s"
       (show_operand operand)
       (show_blaster_parameter_kind kind)
       expected)

let validate_field_kind_for_theorem theorem ~operand ~expected actual =
  failwith
    (with_source_location theorem.loc
       (Printf.sprintf
          "Blaster theorem field %s is used as %s, but field is %s"
          (show_operand operand)
          expected
          (show_optional_lean_field_kind actual)))

let validate_selected_kind_for_theorem theorem ~operand ~expected selected_kind =
  failwith
    (with_source_location theorem.loc
       (Printf.sprintf
          "Blaster theorem operand %s is used as %s, but selected binding is %s"
          (show_operand operand)
          expected
          (show_selected_binding_kind selected_kind)))

let validate_theorem_field_for_operand program theorem operand =
  try theorem_field_for_operand program operand with
  | Failure message
    when string_has_prefix ~prefix:"Blaster theorem field " message ->
      failwith (with_source_location theorem.loc message)

let validate_unsupported_operand_for_theorem program theorem ~operand ~expected =
  match operand with
  | OpFunctionCall _ ->
      fail_theorem_operand_validation theorem
        (Printf.sprintf
           "operand %s is used as %s, but FUNCTION operands are not yet supported by Blaster theorem lowering; bind the value in a theorem linkage field, selected binding, or PARAMETER"
           (show_operand operand)
           expected)
  | _ ->
      (match external_parameter_kind_of_operand program operand with
       | Some _ ->
           fail_theorem_operand_validation theorem
             (Printf.sprintf
                "parameter %s is declared in another THEOREM block, but theorem parameters are scoped to the theorem that declares them; declare it in this theorem before using it as %s"
                (show_operand operand)
                expected)
       | None ->
           fail_theorem_operand_validation theorem
             (Printf.sprintf
                "operand %s is used as %s, but it is not a supported theorem linkage field, selected binding, or literal"
                (show_operand operand)
                expected))

let rec validate_data_like_function_argument program theorem operand =
  match operand with
  | OpLiteral _ | OpInteger _ -> ()
  | OpIdentifier id when Option.is_some (find_selected_data_constant program id) ->
      ()
  | OpIdentifier id when Option.is_some (find_selected_address_constant program id) ->
      ()
  | OpFunctionCall (name, args)
    when is_data_constr_field_data_function_name name ->
      (match args with
       | [data_arg; OpInteger index] when index >= 0 ->
           validate_data_like_function_argument program theorem data_arg
       | [_; OpInteger _] ->
           fail_theorem_operand_validation theorem
             (Printf.sprintf
                "operand %s is used as Data, but FUNCTION %s field index must be non-negative when used as a Data theorem operand"
                (show_operand operand)
                name)
       | [_; _] ->
           fail_theorem_operand_validation theorem
             (Printf.sprintf
                "operand %s is used as Data, but FUNCTION %s field index must be a non-negative integer literal when used as a Data theorem operand"
                (show_operand operand)
                name)
       | _ ->
           fail_theorem_operand_validation theorem
             (Printf.sprintf
                "operand %s is used as Data, but FUNCTION %s expects 2 arguments when used as a Data theorem operand"
                (show_operand operand)
                name))
  | _ ->
      (match validate_theorem_field_for_operand program theorem operand with
       | Some _ -> ()
       | None ->
           (match top_level_data_record_for_operand program operand with
            | Some _ -> ()
            | None ->
                (match external_parameter_kind_of_theorem theorem.node operand with
                 | Some (BlasterParameterData | BlasterParameterAddress) -> ()
                 | Some kind ->
                     validate_external_parameter_for_theorem theorem ~operand
                       ~expected:"Data" kind
                 | None ->
                     (match selected_binding_kind_of_operand program operand with
                      | Some selected_kind ->
                          validate_selected_kind_for_theorem theorem ~operand
                            ~expected:"Data" selected_kind
                      | None ->
                          validate_unsupported_operand_for_theorem program theorem
                            ~operand ~expected:"Data"))))

let rec validate_bls_g1_operand_with ~validate_bytes ~validate_integer theorem operand =
  match operand with
  | OpFunctionCall (name, args)
    when is_bls_g1_uncompress_function_name name ->
      (match args with
       | [bytes_arg] -> validate_bytes bytes_arg
       | _ ->
           fail_theorem_operand_validation theorem
             (Printf.sprintf
                "operand %s is used as a BLS12-381 G1 theorem operand, but FUNCTION %s expects 1 argument"
                (show_operand operand)
                name))
  | OpFunctionCall (name, args)
    when is_bls_g1_hash_to_group_function_name name ->
      (match args with
       | [message; dst] ->
           validate_bytes message;
           validate_bytes dst
       | _ ->
           fail_theorem_operand_validation theorem
             (Printf.sprintf
                "operand %s is used as a BLS12-381 G1 theorem operand, but FUNCTION %s expects 2 arguments"
                (show_operand operand)
                name))
  | OpFunctionCall (name, args)
    when is_bls_g1_add_function_name name ->
      (match args with
       | [left; right] ->
           validate_bls_g1_operand_with ~validate_bytes ~validate_integer
             theorem left;
           validate_bls_g1_operand_with ~validate_bytes ~validate_integer
             theorem right
       | _ ->
           fail_theorem_operand_validation theorem
             (Printf.sprintf
                "operand %s is used as a BLS12-381 G1 theorem operand, but FUNCTION %s expects 2 arguments"
                (show_operand operand)
                name))
  | OpFunctionCall (name, args)
    when is_bls_g1_neg_function_name name ->
      (match args with
       | [arg] ->
           validate_bls_g1_operand_with ~validate_bytes ~validate_integer
             theorem arg
       | _ ->
           fail_theorem_operand_validation theorem
             (Printf.sprintf
                "operand %s is used as a BLS12-381 G1 theorem operand, but FUNCTION %s expects 1 argument"
                (show_operand operand)
                name))
  | OpFunctionCall (name, args)
    when is_bls_g1_scalar_mul_function_name name ->
      (match args with
       | [scalar; point] ->
           validate_integer scalar;
           validate_bls_g1_operand_with ~validate_bytes ~validate_integer
             theorem point
       | _ ->
           fail_theorem_operand_validation theorem
             (Printf.sprintf
                "operand %s is used as a BLS12-381 G1 theorem operand, but FUNCTION %s expects 2 arguments"
                (show_operand operand)
                name))
  | OpFunctionCall (name, _) ->
      fail_theorem_operand_validation theorem
        (Printf.sprintf
           "operand %s is used as a BLS12-381 G1 theorem operand, but FUNCTION %s is not supported as a BLS12-381 G1 theorem operand"
           (show_operand operand)
           name)
  | _ ->
      fail_theorem_operand_validation theorem
        (Printf.sprintf
           "operand %s is used as a BLS12-381 G1 theorem operand, but only BLS12-381 G1 FUNCTION calls are supported"
           (show_operand operand))

let rec validate_bls_g2_operand_with ~validate_bytes ~validate_integer theorem operand =
  match operand with
  | OpFunctionCall (name, args)
    when is_bls_g2_uncompress_function_name name ->
      (match args with
       | [bytes_arg] -> validate_bytes bytes_arg
       | _ ->
           fail_theorem_operand_validation theorem
             (Printf.sprintf
                "operand %s is used as a BLS12-381 G2 theorem operand, but FUNCTION %s expects 1 argument"
                (show_operand operand)
                name))
  | OpFunctionCall (name, args)
    when is_bls_g2_hash_to_group_function_name name ->
      (match args with
       | [message; dst] ->
           validate_bytes message;
           validate_bytes dst
       | _ ->
           fail_theorem_operand_validation theorem
             (Printf.sprintf
                "operand %s is used as a BLS12-381 G2 theorem operand, but FUNCTION %s expects 2 arguments"
                (show_operand operand)
                name))
  | OpFunctionCall (name, args)
    when is_bls_g2_add_function_name name ->
      (match args with
       | [left; right] ->
           validate_bls_g2_operand_with ~validate_bytes ~validate_integer
             theorem left;
           validate_bls_g2_operand_with ~validate_bytes ~validate_integer
             theorem right
       | _ ->
           fail_theorem_operand_validation theorem
             (Printf.sprintf
                "operand %s is used as a BLS12-381 G2 theorem operand, but FUNCTION %s expects 2 arguments"
                (show_operand operand)
                name))
  | OpFunctionCall (name, args)
    when is_bls_g2_neg_function_name name ->
      (match args with
       | [arg] ->
           validate_bls_g2_operand_with ~validate_bytes ~validate_integer
             theorem arg
       | _ ->
           fail_theorem_operand_validation theorem
             (Printf.sprintf
                "operand %s is used as a BLS12-381 G2 theorem operand, but FUNCTION %s expects 1 argument"
                (show_operand operand)
                name))
  | OpFunctionCall (name, args)
    when is_bls_g2_scalar_mul_function_name name ->
      (match args with
       | [scalar; point] ->
           validate_integer scalar;
           validate_bls_g2_operand_with ~validate_bytes ~validate_integer
             theorem point
       | _ ->
           fail_theorem_operand_validation theorem
             (Printf.sprintf
                "operand %s is used as a BLS12-381 G2 theorem operand, but FUNCTION %s expects 2 arguments"
                (show_operand operand)
                name))
  | OpFunctionCall (name, _) ->
      fail_theorem_operand_validation theorem
        (Printf.sprintf
           "operand %s is used as a BLS12-381 G2 theorem operand, but FUNCTION %s is not supported as a BLS12-381 G2 theorem operand"
           (show_operand operand)
           name)
  | _ ->
      fail_theorem_operand_validation theorem
        (Printf.sprintf
           "operand %s is used as a BLS12-381 G2 theorem operand, but only BLS12-381 G2 FUNCTION calls are supported"
           (show_operand operand))

let rec validate_hash_function_operand program theorem ~operand ~expected name args =
  match lean_hash_function_name name with
  | Some _ ->
      if List.length args <> 1 then
        fail_theorem_operand_validation theorem
          (Printf.sprintf
             "operand %s is used as %s, but FUNCTION %s expects 1 argument when used as a byte-string theorem operand"
             (show_operand operand)
             expected
             name)
      else
        List.iter (validate_bytes_operand program theorem) args
  | None when is_serialise_data_function_name name ->
      if List.length args <> 1 then
        fail_theorem_operand_validation theorem
          (Printf.sprintf
             "operand %s is used as %s, but FUNCTION %s expects 1 argument when used as a byte-string theorem operand"
             (show_operand operand)
             expected
             name)
      else
        List.iter (validate_data_like_function_argument program theorem) args
  | None when is_append_bytestring_function_name name ->
      if List.length args <> 2 then
        fail_theorem_operand_validation theorem
          (Printf.sprintf
             "operand %s is used as %s, but FUNCTION %s expects 2 arguments when used as a byte-string theorem operand"
             (show_operand operand)
             expected
             name)
      else
        List.iter (validate_bytes_operand program theorem) args
  | None when is_slice_bytestring_function_name name ->
      (match args with
       | [start; length; bytes_arg] ->
           validate_integer_operand program theorem start;
           validate_integer_operand program theorem length;
           validate_bytes_operand program theorem bytes_arg
       | _ ->
           fail_theorem_operand_validation theorem
             (Printf.sprintf
                "operand %s is used as %s, but FUNCTION %s expects 3 arguments when used as a byte-string theorem operand"
                (show_operand operand)
                expected
                name))
  | None when is_cons_bytestring_function_name name ->
      (match args with
       | [byte; bytes_arg] ->
           validate_integer_operand program theorem byte;
           validate_bytes_operand program theorem bytes_arg
       | _ ->
           fail_theorem_operand_validation theorem
             (Printf.sprintf
                "operand %s is used as %s, but FUNCTION %s expects 2 arguments when used as a byte-string theorem operand"
                (show_operand operand)
                expected
                name))
  | None when is_integer_to_bytestring_function_name name ->
      (match args with
       | [OpBool _; size; value] ->
           validate_integer_operand program theorem size;
           validate_integer_operand program theorem value
       | [_; _; _] ->
           fail_theorem_operand_validation theorem
             (Printf.sprintf
                "operand %s is used as %s, but FUNCTION %s endianness argument must be TRUE or FALSE when used as a byte-string theorem operand"
                (show_operand operand)
                expected
                name)
       | _ ->
           fail_theorem_operand_validation theorem
             (Printf.sprintf
                "operand %s is used as %s, but FUNCTION %s expects 3 arguments when used as a byte-string theorem operand"
                (show_operand operand)
                expected
                name))
  | None when is_replicate_byte_function_name name ->
      (match args with
       | [length; byte] ->
           validate_integer_operand program theorem length;
           validate_integer_operand program theorem byte
       | _ ->
           fail_theorem_operand_validation theorem
             (Printf.sprintf
                "operand %s is used as %s, but FUNCTION %s expects 2 arguments when used as a byte-string theorem operand"
                (show_operand operand)
                expected
                name))
  | None when Option.is_some
                (lean_binary_bitwise_bytestring_function_name name) ->
      (match args with
       | [OpBool _; left; right] ->
           validate_bytes_operand program theorem left;
           validate_bytes_operand program theorem right
       | [_; _; _] ->
           fail_theorem_operand_validation theorem
             (Printf.sprintf
                "operand %s is used as %s, but FUNCTION %s extension argument must be TRUE or FALSE when used as a byte-string theorem operand"
                (show_operand operand)
                expected
                name)
       | _ ->
           fail_theorem_operand_validation theorem
             (Printf.sprintf
                "operand %s is used as %s, but FUNCTION %s expects 3 arguments when used as a byte-string theorem operand"
                (show_operand operand)
                expected
                name))
  | None when is_complement_bytestring_function_name name ->
      (match args with
       | [bytes_arg] -> validate_bytes_operand program theorem bytes_arg
       | _ ->
           fail_theorem_operand_validation theorem
             (Printf.sprintf
                "operand %s is used as %s, but FUNCTION %s expects 1 argument when used as a byte-string theorem operand"
                (show_operand operand)
                expected
                name))
  | None when Option.is_some
                (lean_integer_shift_bytestring_function_name name) ->
      (match args with
       | [bytes_arg; amount] ->
           validate_bytes_operand program theorem bytes_arg;
           validate_integer_operand program theorem amount
       | _ ->
           fail_theorem_operand_validation theorem
             (Printf.sprintf
                "operand %s is used as %s, but FUNCTION %s expects 2 arguments when used as a byte-string theorem operand"
                (show_operand operand)
                expected
                name))
  | None when is_write_bit_bytestring_function_name name ->
      (match args with
       | [bytes_arg; index; OpBool _] ->
           validate_bytes_operand program theorem bytes_arg;
           validate_integer_operand program theorem index
       | [_; _; _] ->
           fail_theorem_operand_validation theorem
             (Printf.sprintf
                "operand %s is used as %s, but FUNCTION %s value argument must be TRUE or FALSE when used as a byte-string theorem operand"
                (show_operand operand)
                expected
                name)
       | _ ->
           fail_theorem_operand_validation theorem
             (Printf.sprintf
                "operand %s is used as %s, but FUNCTION %s expects 3 arguments when used as a byte-string theorem operand"
                (show_operand operand)
                expected
                name))
  | None when is_un_b_data_function_name name ->
      (match args with
       | [arg] -> validate_data_like_function_argument program theorem arg
       | _ ->
           fail_theorem_operand_validation theorem
             (Printf.sprintf
                "operand %s is used as %s, but FUNCTION %s expects 1 argument when used as a byte-string theorem operand"
                (show_operand operand)
                expected
                name))
  | None when is_data_constr_field_bytes_function_name name ->
      (match args with
       | [data_arg; OpInteger index] when index >= 0 ->
           validate_data_like_function_argument program theorem data_arg
       | [_; OpInteger _] ->
           fail_theorem_operand_validation theorem
             (Printf.sprintf
                "operand %s is used as %s, but FUNCTION %s field index must be non-negative when used as a byte-string theorem operand"
                (show_operand operand)
                expected
                name)
       | [_; _] ->
           fail_theorem_operand_validation theorem
             (Printf.sprintf
                "operand %s is used as %s, but FUNCTION %s field index must be a non-negative integer literal when used as a byte-string theorem operand"
                (show_operand operand)
                expected
                name)
       | _ ->
           fail_theorem_operand_validation theorem
             (Printf.sprintf
                "operand %s is used as %s, but FUNCTION %s expects 2 arguments when used as a byte-string theorem operand"
                (show_operand operand)
                expected
                name))
  | None when is_bls_g1_compress_function_name name ->
      (match args with
       | [arg] ->
           validate_bls_g1_operand_with
             ~validate_bytes:(validate_bytes_operand program theorem)
             ~validate_integer:(validate_integer_operand program theorem)
             theorem arg
       | _ ->
           fail_theorem_operand_validation theorem
             (Printf.sprintf
                "operand %s is used as %s, but FUNCTION %s expects 1 argument when used as a byte-string theorem operand"
                (show_operand operand)
                expected
                name))
  | None when is_bls_g2_compress_function_name name ->
      (match args with
       | [arg] ->
           validate_bls_g2_operand_with
             ~validate_bytes:(validate_bytes_operand program theorem)
             ~validate_integer:(validate_integer_operand program theorem)
             theorem arg
       | _ ->
           fail_theorem_operand_validation theorem
             (Printf.sprintf
                "operand %s is used as %s, but FUNCTION %s expects 1 argument when used as a byte-string theorem operand"
                (show_operand operand)
                expected
                name))
  | None ->
      validate_unsupported_operand_for_theorem program theorem ~operand
        ~expected

and validate_bytes_operand program theorem operand =
  match operand with
  | OpLiteral _ -> ()
  | OpIdentifier _ when current_policy_id_operand operand ->
      let purpose = theorem_effective_purpose program theorem in
      if purpose <> Minting then
        fail_theorem_operand_validation theorem
          (Printf.sprintf
             "operand CURRENT-POLICY-ID is used as bytes, but CURRENT-POLICY-ID requires MINTING and theorem targets %s"
             (show_script_purpose purpose))
  | OpInteger _ ->
      fail_theorem_operand_validation theorem
        (Printf.sprintf
           "operand %s is used as bytes, but integer literals are not bytes"
           (show_operand operand))
  | OpFunctionCall (name, args) ->
      validate_hash_function_operand program theorem ~operand ~expected:"bytes"
        name args
  | _ ->
      (match (selected_script_hash_operand_name program operand,
              selected_key_hash_operand_name program operand,
              selected_byte_constant_operand_name program operand) with
       | Some _, _, _ | _, Some _, _ | _, _, Some _ -> ()
       | None, None, None ->
           (match validate_theorem_field_for_operand program theorem operand with
            | Some { theorem_field_kind = Some LeanBytes; _ } -> ()
            | Some { theorem_field_kind; _ } ->
                validate_field_kind_for_theorem theorem ~operand
                  ~expected:"bytes" theorem_field_kind
            | None ->
                (match external_parameter_kind_of_theorem theorem.node operand with
                 | Some BlasterParameterBytes -> ()
                 | Some kind ->
                     validate_external_parameter_for_theorem theorem ~operand
                       ~expected:"bytes" kind
                 | None ->
                (match selected_binding_kind_of_operand program operand with
                 | Some selected_kind ->
                     validate_selected_kind_for_theorem theorem ~operand
                       ~expected:"bytes" selected_kind
                 | None ->
                     validate_unsupported_operand_for_theorem program theorem ~operand
                       ~expected:"bytes"))))

and validate_integer_operand program theorem operand =
  match operand with
  | OpInteger _ -> ()
  | OpFunctionCall (name, args) ->
      let validate_function_script_hash script_hash =
        match script_hash with
        | OpLiteral _ -> ()
        | OpInteger _ ->
            fail_theorem_operand_validation theorem
              (Printf.sprintf
                 "operand %s is used as ScriptHash, but integer literals are not bytes"
                 (show_operand script_hash))
        | OpFunctionCall (arg_name, arg_args) ->
            validate_hash_function_operand program theorem
              ~operand:script_hash ~expected:"ScriptHash" arg_name arg_args
        | _ ->
            (match selected_script_hash_operand_name program script_hash with
             | Some _ -> ()
             | None ->
                 (match validate_theorem_field_for_operand program theorem
                          script_hash with
                  | Some { theorem_field_kind = Some LeanBytes; _ } -> ()
                  | Some { theorem_field_kind; _ } ->
                      validate_field_kind_for_theorem theorem
                        ~operand:script_hash ~expected:"ScriptHash"
                        theorem_field_kind
                  | None ->
                      (match external_parameter_kind_of_theorem theorem.node
                               script_hash with
                       | Some BlasterParameterScriptHash -> ()
                       | Some kind ->
                           validate_external_parameter_for_theorem theorem
                             ~operand:script_hash ~expected:"ScriptHash" kind
                       | None ->
                           (match selected_binding_kind_of_operand program
                                    script_hash with
                            | Some selected_kind ->
                                validate_selected_kind_for_theorem theorem
                                  ~operand:script_hash
                                  ~expected:"ScriptHash" selected_kind
                            | None ->
                                validate_unsupported_operand_for_theorem
                                  program theorem ~operand:script_hash
                                  ~expected:"ScriptHash"))))
      in
      let validate_function_pubkey pubkey_hash =
        match pubkey_hash with
        | OpLiteral _ -> ()
        | OpInteger _ ->
            fail_theorem_operand_validation theorem
              (Printf.sprintf
                 "operand %s is used as PubKeyHash, but integer literals are not public key hashes"
                 (show_operand pubkey_hash))
        | OpFunctionCall (arg_name, arg_args) ->
            validate_hash_function_operand program theorem
              ~operand:pubkey_hash ~expected:"PubKeyHash" arg_name arg_args
        | _ ->
            (match selected_key_hash_operand_name program pubkey_hash with
             | Some _ -> ()
             | None ->
                 (match validate_theorem_field_for_operand program theorem
                          pubkey_hash with
                  | Some { theorem_field_kind = Some LeanBytes; _ } -> ()
                  | Some { theorem_field_kind; _ } ->
                      validate_field_kind_for_theorem theorem
                        ~operand:pubkey_hash ~expected:"PubKeyHash"
                        theorem_field_kind
                  | None ->
                      (match external_parameter_kind_of_theorem theorem.node
                               pubkey_hash with
                       | Some BlasterParameterPubKeyHash -> ()
                       | Some kind ->
                           validate_external_parameter_for_theorem theorem
                             ~operand:pubkey_hash ~expected:"PubKeyHash" kind
                       | None ->
                           (match selected_binding_kind_of_operand program
                                    pubkey_hash with
                            | Some selected_kind ->
                                validate_selected_kind_for_theorem theorem
                                  ~operand:pubkey_hash
                                  ~expected:"PubKeyHash" selected_kind
                            | None ->
                                validate_unsupported_operand_for_theorem
                                  program theorem ~operand:pubkey_hash
                                  ~expected:"PubKeyHash"))))
      in
      let validate_function_token_name asset_name =
        match asset_name with
        | OpLiteral _ -> ()
        | OpInteger _ ->
            fail_theorem_operand_validation theorem
              (Printf.sprintf
                 "operand %s is used as TokenName, but integer literals are not token names"
                 (show_operand asset_name))
        | OpFunctionCall (arg_name, arg_args) ->
            validate_hash_function_operand program theorem ~operand:asset_name
              ~expected:"TokenName" arg_name arg_args
        | _ ->
            (match selected_asset_name_operand_name program asset_name with
             | Some _ -> ()
             | None ->
                 (match asset_name with
                  | OpIdentifier id ->
                      (match find_selected_byte_constant program id with
                       | Some (_, kind, _) ->
                           validate_selected_kind_for_theorem theorem
                             ~operand:asset_name ~expected:"TokenName"
                             (SelectedByteConstant kind)
                       | None -> ())
                  | _ -> ());
                 (match validate_theorem_field_for_operand program theorem
                          asset_name with
                  | Some { theorem_field_kind = Some LeanBytes; _ } -> ()
                  | Some { theorem_field_kind; _ } ->
                      validate_field_kind_for_theorem theorem
                        ~operand:asset_name ~expected:"TokenName"
                        theorem_field_kind
                  | None ->
                      (match external_parameter_kind_of_theorem theorem.node
                               asset_name with
                       | Some BlasterParameterTokenName -> ()
                       | Some kind ->
                           validate_external_parameter_for_theorem theorem
                             ~operand:asset_name ~expected:"TokenName" kind
                       | None ->
                           (match selected_binding_kind_of_operand program
                                    asset_name with
                            | Some selected_kind ->
                                validate_selected_kind_for_theorem theorem
                                  ~operand:asset_name ~expected:"TokenName"
                                  selected_kind
                            | None ->
                                validate_unsupported_operand_for_theorem
                                  program theorem ~operand:asset_name
                                  ~expected:"TokenName"))))
      in
      if is_data_constr_tag_function_name name then begin
        match args with
        | [arg] -> validate_data_like_function_argument program theorem arg
        | _ ->
            fail_theorem_operand_validation theorem
              (Printf.sprintf
                 "operand %s is used as Integer, but FUNCTION %s expects 1 argument when used as an integer theorem operand"
                 (show_operand operand)
                 name)
      end else if is_data_constr_field_int_function_name name then begin
        match args with
        | [data_arg; OpInteger index] when index >= 0 ->
            validate_data_like_function_argument program theorem data_arg
        | [_; OpInteger _] ->
            fail_theorem_operand_validation theorem
              (Printf.sprintf
                 "operand %s is used as Integer, but FUNCTION %s field index must be non-negative when used as an integer theorem operand"
                 (show_operand operand)
                 name)
        | [_; _] ->
            fail_theorem_operand_validation theorem
              (Printf.sprintf
                 "operand %s is used as Integer, but FUNCTION %s field index must be a non-negative integer literal when used as an integer theorem operand"
                 (show_operand operand)
                 name)
        | _ ->
            fail_theorem_operand_validation theorem
              (Printf.sprintf
                 "operand %s is used as Integer, but FUNCTION %s expects 2 arguments when used as an integer theorem operand"
                 (show_operand operand)
                 name)
      end else if is_length_bytestring_function_name name then begin
        match args with
        | [arg] -> validate_bytes_operand program theorem arg
        | _ ->
            fail_theorem_operand_validation theorem
              (Printf.sprintf
                 "operand %s is used as Integer, but FUNCTION %s expects 1 argument when used as an integer theorem operand"
                 (show_operand operand)
                 name)
      end else if is_index_bytestring_function_name name then begin
        match args with
        | [bytes_arg; index] ->
            validate_bytes_operand program theorem bytes_arg;
            validate_integer_operand program theorem index
        | _ ->
            fail_theorem_operand_validation theorem
              (Printf.sprintf
                 "operand %s is used as Integer, but FUNCTION %s expects 2 arguments when used as an integer theorem operand"
                 (show_operand operand)
                 name)
      end else if is_bytestring_to_integer_function_name name then begin
        match args with
        | [OpBool _; bytes_arg] -> validate_bytes_operand program theorem bytes_arg
        | [_; _] ->
            fail_theorem_operand_validation theorem
              (Printf.sprintf
                 "operand %s is used as Integer, but FUNCTION %s endianness argument must be TRUE or FALSE when used as an integer theorem operand"
                 (show_operand operand)
                 name)
        | _ ->
            fail_theorem_operand_validation theorem
              (Printf.sprintf
                 "operand %s is used as Integer, but FUNCTION %s expects 2 arguments when used as an integer theorem operand"
                 (show_operand operand)
                 name)
      end else if is_tx_valid_from_function_name name
                 || is_tx_valid_to_function_name name then begin
        match args with
        | [] -> ()
        | _ ->
            fail_theorem_operand_validation theorem
              (Printf.sprintf
                 "operand %s is used as Integer, but FUNCTION %s expects 0 arguments when used as an integer theorem operand"
                 (show_operand operand)
                 name)
      end else if Option.is_some (lean_binary_integer_function_name name) then begin
        match args with
        | [left; right] ->
            validate_integer_operand program theorem left;
            validate_integer_operand program theorem right
        | _ ->
            fail_theorem_operand_validation theorem
              (Printf.sprintf
                 "operand %s is used as Integer, but FUNCTION %s expects 2 arguments when used as an integer theorem operand"
                 (show_operand operand)
                 name)
      end else if is_un_i_data_function_name name then begin
        match args with
        | [arg] -> validate_data_like_function_argument program theorem arg
        | _ ->
            fail_theorem_operand_validation theorem
              (Printf.sprintf
                 "operand %s is used as Integer, but FUNCTION %s expects 1 argument when used as an integer theorem operand"
                 (show_operand operand)
                 name)
      end else if is_value_asset_function_name name then begin
        let validate_asset_name asset_name =
          match asset_name with
          | OpLiteral _ -> ()
          | OpInteger _ ->
              fail_theorem_operand_validation theorem
                (Printf.sprintf
                   "operand %s is used as TokenName, but integer literals are not token names"
                   (show_operand asset_name))
          | OpFunctionCall (arg_name, arg_args) ->
              validate_hash_function_operand program theorem ~operand:asset_name
                ~expected:"TokenName" arg_name arg_args
          | _ ->
              (match selected_asset_name_operand_name program asset_name with
               | Some _ -> ()
               | None ->
                   (match asset_name with
                    | OpIdentifier id ->
                        (match find_selected_byte_constant program id with
                         | Some (_, kind, _) ->
                             validate_selected_kind_for_theorem theorem
                               ~operand:asset_name ~expected:"TokenName"
                               (SelectedByteConstant kind)
                         | None -> ())
                    | _ -> ());
                   (match validate_theorem_field_for_operand program theorem
                            asset_name with
                    | Some { theorem_field_kind = Some LeanBytes; _ } -> ()
                    | Some { theorem_field_kind; _ } ->
                        validate_field_kind_for_theorem theorem
                          ~operand:asset_name ~expected:"TokenName"
                          theorem_field_kind
                    | None ->
                        (match external_parameter_kind_of_theorem
                                 theorem.node asset_name with
                         | Some BlasterParameterTokenName -> ()
                         | Some kind ->
                             validate_external_parameter_for_theorem theorem
                               ~operand:asset_name ~expected:"TokenName" kind
                         | None ->
                             (match selected_binding_kind_of_operand program
                                      asset_name with
                              | Some selected_kind ->
                                  validate_selected_kind_for_theorem theorem
                                    ~operand:asset_name ~expected:"TokenName"
                                    selected_kind
                              | None ->
                                  validate_unsupported_operand_for_theorem
                                    program theorem ~operand:asset_name
                                    ~expected:"TokenName"))))
        in
        let validate_value_args policy_id asset_name =
            validate_bytes_operand program theorem policy_id;
            validate_asset_name asset_name
        in
        match is_indexed_value_asset_function_name name, args with
        | true, [OpInteger index; policy_id; asset_name] when index >= 0 ->
            validate_value_args policy_id asset_name
        | true, [OpInteger _; _; _] ->
            fail_theorem_operand_validation theorem
              (Printf.sprintf
                 "operand %s is used as Integer, but FUNCTION %s %s index must be non-negative when used as an integer theorem operand"
                 (show_operand operand)
                 name
                 (indexed_value_asset_label name))
        | true, [_; _; _] ->
            fail_theorem_operand_validation theorem
              (Printf.sprintf
                 "operand %s is used as Integer, but FUNCTION %s %s index must be a non-negative integer literal when used as an integer theorem operand"
                 (show_operand operand)
                 name
                 (indexed_value_asset_label name))
        | true, _ ->
            fail_theorem_operand_validation theorem
              (Printf.sprintf
                 "operand %s is used as Integer, but FUNCTION %s expects 3 arguments when used as an integer theorem operand"
                 (show_operand operand)
                 name)
        | false, [policy_id; asset_name] ->
            validate_value_args policy_id asset_name
        | false, _ ->
            fail_theorem_operand_validation theorem
              (Printf.sprintf
                 "operand %s is used as Integer, but FUNCTION %s expects 2 arguments when used as an integer theorem operand"
                 (show_operand operand)
                 name)
      end else if is_value_paid_to_pubkey_function_name name then begin
        match args with
        | [pubkey_hash; policy_id; asset_name] ->
            validate_function_pubkey pubkey_hash;
            validate_bytes_operand program theorem policy_id;
            validate_function_token_name asset_name
        | _ ->
            fail_theorem_operand_validation theorem
              (Printf.sprintf
                 "operand %s is used as Integer, but FUNCTION %s expects 3 arguments when used as an integer theorem operand"
                 (show_operand operand)
                 name)
      end else if is_count_signatures_in_function_name name then begin
        match count_signature_pairs_of_args args with
        | Some (_ :: _ as pairs) ->
            List.iter
              (fun (present, signer) ->
                 validate_integer_operand program theorem present;
                 validate_function_pubkey signer)
              pairs
        | Some [] ->
            fail_theorem_operand_validation theorem
              (Printf.sprintf
                 "operand %s is used as Integer, but FUNCTION %s expects at least one present-flag/signer pair when used as an integer theorem operand"
                 (show_operand operand)
                 name)
        | None ->
            fail_theorem_operand_validation theorem
              (Printf.sprintf
                 "operand %s is used as Integer, but FUNCTION %s expects an even number of arguments when used as an integer theorem operand"
                 (show_operand operand)
                 name)
      end else if is_count_tx_at_script_function_name name then begin
        match args with
        | [script_hash] -> validate_function_script_hash script_hash
        | _ ->
            fail_theorem_operand_validation theorem
              (Printf.sprintf
                 "operand %s is used as Integer, but FUNCTION %s expects 1 argument when used as an integer theorem operand"
                 (show_operand operand)
                 name)
      end else if is_sum_value_at_script_function_name name then begin
        let validate_asset_name asset_name =
          match asset_name with
          | OpLiteral _ -> ()
          | OpInteger _ ->
              fail_theorem_operand_validation theorem
                (Printf.sprintf
                   "operand %s is used as TokenName, but integer literals are not token names"
                   (show_operand asset_name))
          | OpFunctionCall (arg_name, arg_args) ->
              validate_hash_function_operand program theorem ~operand:asset_name
                ~expected:"TokenName" arg_name arg_args
          | _ ->
              (match selected_asset_name_operand_name program asset_name with
               | Some _ -> ()
               | None ->
                   (match asset_name with
                    | OpIdentifier id ->
                        (match find_selected_byte_constant program id with
                         | Some (_, kind, _) ->
                             validate_selected_kind_for_theorem theorem
                               ~operand:asset_name ~expected:"TokenName"
                               (SelectedByteConstant kind)
                         | None -> ())
                    | _ -> ());
                   (match validate_theorem_field_for_operand program theorem
                            asset_name with
                    | Some { theorem_field_kind = Some LeanBytes; _ } -> ()
                    | Some { theorem_field_kind; _ } ->
                        validate_field_kind_for_theorem theorem
                          ~operand:asset_name ~expected:"TokenName"
                          theorem_field_kind
                    | None ->
                        (match external_parameter_kind_of_theorem
                                 theorem.node asset_name with
                         | Some BlasterParameterTokenName -> ()
                         | Some kind ->
                             validate_external_parameter_for_theorem theorem
                               ~operand:asset_name ~expected:"TokenName" kind
                         | None ->
                             (match selected_binding_kind_of_operand program
                                      asset_name with
                              | Some selected_kind ->
                                  validate_selected_kind_for_theorem theorem
                                    ~operand:asset_name ~expected:"TokenName"
                                    selected_kind
                              | None ->
                                  validate_unsupported_operand_for_theorem
                                    program theorem ~operand:asset_name
                                    ~expected:"TokenName"))))
        in
        match args with
        | [script_hash; policy_id; asset_name] ->
            validate_function_script_hash script_hash;
            validate_bytes_operand program theorem policy_id;
            validate_asset_name asset_name
        | _ ->
            fail_theorem_operand_validation theorem
              (Printf.sprintf
                 "operand %s is used as Integer, but FUNCTION %s expects 3 arguments when used as an integer theorem operand"
                 (show_operand operand)
                 name)
      end else if is_sum_output_value_at_address_function_name name then begin
        match args with
        | [address; policy_id; asset_name] ->
            validate_data_like_function_argument program theorem address;
            validate_bytes_operand program theorem policy_id;
            validate_function_token_name asset_name
        | _ ->
            fail_theorem_operand_validation theorem
              (Printf.sprintf
                 "operand %s is used as Integer, but FUNCTION %s expects 3 arguments when used as an integer theorem operand"
                 (show_operand operand)
                 name)
      end else if is_sum_input_value_at_address_function_name name then begin
        match args with
        | [address; policy_id; asset_name] ->
            validate_data_like_function_argument program theorem address;
            validate_bytes_operand program theorem policy_id;
            validate_function_token_name asset_name
        | _ ->
            fail_theorem_operand_validation theorem
              (Printf.sprintf
                 "operand %s is used as Integer, but FUNCTION %s expects 3 arguments when used as an integer theorem operand"
                 (show_operand operand)
                 name)
      end else if is_count_tx_outputs_at_address_lovelace_at_least_function_name name then begin
        match args with
        | [address; minimum] ->
            validate_data_like_function_argument program theorem address;
            validate_integer_operand program theorem minimum
        | _ ->
            fail_theorem_operand_validation theorem
              (Printf.sprintf
                 "operand %s is used as Integer, but FUNCTION %s expects 2 arguments when used as an integer theorem operand"
                 (show_operand operand)
                 name)
      end else if is_count_tx_inputs_at_address_lovelace_at_least_function_name name then begin
        match args with
        | [address; minimum] ->
            validate_data_like_function_argument program theorem address;
            validate_integer_operand program theorem minimum
        | _ ->
            fail_theorem_operand_validation theorem
              (Printf.sprintf
                 "operand %s is used as Integer, but FUNCTION %s expects 2 arguments when used as an integer theorem operand"
                 (show_operand operand)
                 name)
      end else
        validate_unsupported_operand_for_theorem program theorem ~operand
          ~expected:"Integer"
  | _ ->
      (match operand with
       | OpIdentifier id ->
           (match selected_binding_kind program id with
            | Some selected_kind ->
                validate_selected_kind_for_theorem theorem ~operand
                  ~expected:"Integer" selected_kind
            | None -> ())
       | _ -> ());
      match validate_theorem_field_for_operand program theorem operand with
      | Some { theorem_field_kind = Some LeanInteger; _ } -> ()
      | Some { theorem_field_kind; _ } ->
          validate_field_kind_for_theorem theorem ~operand
            ~expected:"Integer" theorem_field_kind
      | None ->
          (match external_parameter_kind_of_theorem theorem.node operand with
           | Some BlasterParameterInteger -> ()
           | Some kind ->
               validate_external_parameter_for_theorem theorem ~operand
                 ~expected:"Integer" kind
           | None ->
               validate_unsupported_operand_for_theorem program theorem ~operand
                 ~expected:"Integer")

let rec validate_raw_data_operand program theorem operand =
  match operand with
  | OpFunctionCall (name, _)
    when is_data_constr_field_data_function_name name ->
      validate_data_like_function_argument program theorem operand
  | OpFunctionCall (name, _)
    when is_i_data_function_name name || is_b_data_function_name name ->
      (match name, operand with
       | _, OpFunctionCall (_, [arg]) when is_i_data_function_name name ->
           validate_integer_operand program theorem arg
       | _, OpFunctionCall (_, [arg]) when is_b_data_function_name name ->
           validate_bytes_operand program theorem arg
       | _, OpFunctionCall (_, _) ->
           fail_theorem_operand_validation theorem
             (Printf.sprintf
                "operand %s is used as Data, but FUNCTION %s expects 1 argument when used as a Data theorem operand"
                (show_operand operand)
                name)
       | _ -> assert false)
  | OpFunctionCall (name, args) when is_list_data_function_name name ->
      List.iter (validate_raw_data_operand program theorem) args
  | OpFunctionCall (name, args) when is_constr_data_function_name name ->
      (match args with
       | [tag; fields] ->
           validate_integer_operand program theorem tag;
           validate_raw_data_operand program theorem fields
       | _ ->
           fail_theorem_operand_validation theorem
             (Printf.sprintf
                "operand %s is used as Data, but FUNCTION %s expects 2 arguments when used as a Data theorem operand"
                (show_operand operand)
                name))
  | OpFunctionCall (name, args)
    when is_head_list_function_name name
      || is_tail_list_function_name name ->
      (match args with
       | [arg] -> validate_raw_data_operand program theorem arg
       | _ ->
           fail_theorem_operand_validation theorem
             (Printf.sprintf
                "operand %s is used as Data, but FUNCTION %s expects 1 argument when used as a Data theorem operand"
                (show_operand operand)
                name))
  | OpFunctionCall (name, _)
    when is_byte_theorem_operand_function_name name ->
      validate_bytes_operand program theorem operand
  | OpFunctionCall (name, _)
    when is_integer_theorem_operand_function_name name ->
      validate_integer_operand program theorem operand
  | OpFunctionCall (name, _) ->
      fail_theorem_operand_validation theorem
        (Printf.sprintf
           "operand %s is used as Data, but FUNCTION %s is not yet supported by Blaster theorem lowering"
           (show_operand operand)
           name)
  | _ -> validate_data_like_function_argument program theorem operand

let validate_pubkey_operand program theorem operand =
  match operand with
  | OpLiteral _ -> ()
  | OpInteger _ ->
      fail_theorem_operand_validation theorem
        (Printf.sprintf
           "operand %s is used as PubKeyHash, but integer literals are not public key hashes"
           (show_operand operand))
  | OpFunctionCall (name, args) ->
      validate_hash_function_operand program theorem ~operand
        ~expected:"PubKeyHash" name args
  | _ ->
      (match selected_key_hash_operand_name program operand with
       | Some _ -> ()
       | None ->
           (match validate_theorem_field_for_operand program theorem operand with
            | Some { theorem_field_kind = Some LeanBytes; _ } -> ()
            | Some { theorem_field_kind; _ } ->
                validate_field_kind_for_theorem theorem ~operand
                  ~expected:"PubKeyHash" theorem_field_kind
            | None ->
                (match external_parameter_kind_of_theorem theorem.node operand with
                 | Some BlasterParameterPubKeyHash -> ()
                 | Some kind ->
                     validate_external_parameter_for_theorem theorem ~operand
                       ~expected:"PubKeyHash" kind
                 | None ->
                     (match selected_binding_kind_of_operand program operand with
                      | Some selected_kind ->
                          validate_selected_kind_for_theorem theorem ~operand
                            ~expected:"PubKeyHash" selected_kind
                      | None ->
                          validate_unsupported_operand_for_theorem program theorem ~operand
                            ~expected:"PubKeyHash"))))

let rec validate_bls_g1_operand program theorem operand =
  validate_bls_g1_operand_with
    ~validate_bytes:(validate_bytes_operand program theorem)
    ~validate_integer:(validate_integer_operand program theorem)
    theorem operand

and validate_bls_g2_operand program theorem operand =
  validate_bls_g2_operand_with
    ~validate_bytes:(validate_bytes_operand program theorem)
    ~validate_integer:(validate_integer_operand program theorem)
    theorem operand

and validate_bls_ml_operand program theorem operand =
  match operand with
  | OpFunctionCall (name, args)
    when is_bls_miller_loop_function_name name ->
      (match args with
       | [g1; g2] ->
           validate_bls_g1_operand program theorem g1;
           validate_bls_g2_operand program theorem g2
       | _ ->
           fail_theorem_operand_validation theorem
             (Printf.sprintf
                "operand %s is used as a BLS12-381 Miller-loop theorem operand, but FUNCTION %s expects 2 arguments"
                (show_operand operand)
                name))
  | OpFunctionCall (name, args)
    when is_bls_mul_ml_result_function_name name ->
      (match args with
       | [left; right] ->
           validate_bls_ml_operand program theorem left;
           validate_bls_ml_operand program theorem right
       | _ ->
           fail_theorem_operand_validation theorem
             (Printf.sprintf
                "operand %s is used as a BLS12-381 Miller-loop theorem operand, but FUNCTION %s expects 2 arguments"
                (show_operand operand)
                name))
  | OpFunctionCall (name, _) ->
      fail_theorem_operand_validation theorem
        (Printf.sprintf
           "operand %s is used as a BLS12-381 Miller-loop theorem operand, but FUNCTION %s is not supported as a BLS12-381 Miller-loop theorem operand"
           (show_operand operand)
           name)
  | _ ->
      fail_theorem_operand_validation theorem
        (Printf.sprintf
           "operand %s is used as a BLS12-381 Miller-loop theorem operand, but only BLS12-381 pairing FUNCTION calls are supported"
           (show_operand operand))

let validate_bls_bool_function_operand program theorem operand name args =
  if is_bls_g1_equal_function_name name then begin
    match args with
    | [left; right] ->
        validate_bls_g1_operand program theorem left;
        validate_bls_g1_operand program theorem right
    | _ ->
        fail_theorem_operand_validation theorem
          (Printf.sprintf
             "operand %s is used as a boolean theorem predicate, but FUNCTION %s expects 2 arguments"
             (show_operand operand)
             name)
  end else if is_bls_g2_equal_function_name name then begin
    match args with
    | [left; right] ->
        validate_bls_g2_operand program theorem left;
        validate_bls_g2_operand program theorem right
    | _ ->
        fail_theorem_operand_validation theorem
          (Printf.sprintf
             "operand %s is used as a boolean theorem predicate, but FUNCTION %s expects 2 arguments"
             (show_operand operand)
             name)
  end else if is_bls_final_verify_function_name name then begin
    match args with
    | [left; right] ->
        validate_bls_ml_operand program theorem left;
        validate_bls_ml_operand program theorem right
    | _ ->
        fail_theorem_operand_validation theorem
          (Printf.sprintf
             "operand %s is used as a boolean theorem predicate, but FUNCTION %s expects 2 arguments"
             (show_operand operand)
             name)
  end else
    fail_theorem_operand_validation theorem
      (Printf.sprintf
         "operand %s is used as a boolean theorem predicate, but FUNCTION %s is not yet supported as a boolean theorem predicate"
         (show_operand operand)
         name)

let validate_bool_function_operand program theorem operand =
  match operand with
  | OpFunctionCall (name, args)
    when is_null_list_function_name name ->
      (match args with
       | [arg] -> validate_raw_data_operand program theorem arg
       | _ ->
           fail_theorem_operand_validation theorem
             (Printf.sprintf
                "operand %s is used as a boolean theorem predicate, but FUNCTION %s expects 1 argument"
                (show_operand operand)
                name))
  | OpFunctionCall (name, args)
    when is_test_bit_bytestring_function_name name ->
      (match args with
       | [bytes_arg; index] ->
           validate_bytes_operand program theorem bytes_arg;
           validate_integer_operand program theorem index
       | _ ->
           fail_theorem_operand_validation theorem
             (Printf.sprintf
                "operand %s is used as a boolean theorem predicate, but FUNCTION %s expects 2 arguments"
                (show_operand operand)
                name))
  | OpFunctionCall (name, args)
    when Option.is_some (lean_bool_bytestring_function_name name) ->
      (match args with
       | [left; right] ->
           validate_bytes_operand program theorem left;
           validate_bytes_operand program theorem right
       | _ ->
           fail_theorem_operand_validation theorem
             (Printf.sprintf
               "operand %s is used as a boolean theorem predicate, but FUNCTION %s expects 2 arguments"
               (show_operand operand)
               name))
  | OpFunctionCall (name, args)
    when Option.is_some (lean_bool_integer_function_name name) ->
      (match args with
       | [left; right] ->
           validate_integer_operand program theorem left;
           validate_integer_operand program theorem right
       | _ ->
           fail_theorem_operand_validation theorem
             (Printf.sprintf
                "operand %s is used as a boolean theorem predicate, but FUNCTION %s expects 2 arguments"
                (show_operand operand)
                name))
  | OpFunctionCall (name, args)
    when Option.is_some (lean_bool_data_function_name name) ->
      (match args with
       | [left; right] ->
           validate_raw_data_operand program theorem left;
           validate_raw_data_operand program theorem right
       | _ ->
           fail_theorem_operand_validation theorem
             (Printf.sprintf
                "operand %s is used as a boolean theorem predicate, but FUNCTION %s expects 2 arguments"
                (show_operand operand)
                name))
  | OpFunctionCall (name, args)
    when Option.is_some (lean_signature_bool_function_name name) ->
      (match args with
       | [public_key; message; signature] ->
           validate_bytes_operand program theorem public_key;
           validate_bytes_operand program theorem message;
           validate_bytes_operand program theorem signature
       | _ ->
           fail_theorem_operand_validation theorem
             (Printf.sprintf
                "operand %s is used as a boolean theorem predicate, but FUNCTION %s expects 3 arguments"
                (show_operand operand)
                name))
  | OpFunctionCall (name, args)
    when is_bls_bool_function_name name ->
      validate_bls_bool_function_operand program theorem operand name args
  | OpFunctionCall (name, _) ->
      fail_theorem_operand_validation theorem
        (Printf.sprintf
           "operand %s is used as a boolean theorem predicate, but FUNCTION %s is not yet supported as a boolean theorem predicate"
           (show_operand operand)
           name)
  | _ ->
      fail_theorem_operand_validation theorem
        (Printf.sprintf
           "operand %s is used as a boolean theorem predicate, but only FUNCTION calls are supported"
           (show_operand operand))

let validate_token_name_operand program theorem operand =
  match operand with
  | OpLiteral _ -> ()
  | OpInteger _ ->
      fail_theorem_operand_validation theorem
        (Printf.sprintf
           "operand %s is used as TokenName, but integer literals are not token names"
           (show_operand operand))
  | OpFunctionCall (name, args) ->
      validate_hash_function_operand program theorem ~operand
        ~expected:"TokenName" name args
  | _ ->
      (match selected_asset_name_operand_name program operand with
       | Some _ -> ()
       | None ->
           (match operand with
            | OpIdentifier id ->
                (match find_selected_byte_constant program id with
                 | Some (_, kind, _) ->
                     validate_selected_kind_for_theorem theorem ~operand
                       ~expected:"TokenName" (SelectedByteConstant kind)
                 | None -> ())
            | _ -> ());
           (match validate_theorem_field_for_operand program theorem operand with
            | Some { theorem_field_kind = Some LeanBytes; _ } -> ()
            | Some { theorem_field_kind; _ } ->
                validate_field_kind_for_theorem theorem ~operand
                  ~expected:"TokenName" theorem_field_kind
            | None ->
                (match external_parameter_kind_of_theorem theorem.node operand with
                 | Some BlasterParameterTokenName -> ()
                 | Some kind ->
                     validate_external_parameter_for_theorem theorem ~operand
                       ~expected:"TokenName" kind
                 | None ->
                (match selected_binding_kind_of_operand program operand with
                 | Some selected_kind ->
                     validate_selected_kind_for_theorem theorem ~operand
                       ~expected:"TokenName" selected_kind
                 | None ->
                     validate_unsupported_operand_for_theorem program theorem ~operand
                       ~expected:"TokenName"))))

let validate_script_hash_operand program theorem operand =
  match operand with
  | OpLiteral _ -> ()
  | OpInteger _ ->
      fail_theorem_operand_validation theorem
        (Printf.sprintf
           "operand %s is used as ScriptHash, but integer literals are not bytes"
           (show_operand operand))
  | OpFunctionCall (name, args) ->
      validate_hash_function_operand program theorem ~operand
        ~expected:"ScriptHash" name args
  | _ ->
      (match selected_script_hash_operand_name program operand with
       | Some _ -> ()
       | None ->
           (match validate_theorem_field_for_operand program theorem operand with
            | Some { theorem_field_kind = Some LeanBytes; _ } -> ()
            | Some { theorem_field_kind; _ } ->
                validate_field_kind_for_theorem theorem ~operand
                  ~expected:"ScriptHash" theorem_field_kind
            | None ->
                (match external_parameter_kind_of_theorem theorem.node operand with
                 | Some BlasterParameterScriptHash -> ()
                 | Some kind ->
                     validate_external_parameter_for_theorem theorem ~operand
                       ~expected:"ScriptHash" kind
                 | None ->
                (match selected_binding_kind_of_operand program operand with
                 | Some selected_kind ->
                     validate_selected_kind_for_theorem theorem ~operand
                       ~expected:"ScriptHash" selected_kind
                 | None ->
                     validate_unsupported_operand_for_theorem program theorem ~operand
                       ~expected:"ScriptHash"))))

let validate_datum_hash_operand program theorem operand =
  match operand with
  | OpLiteral _ -> ()
  | OpInteger _ ->
      fail_theorem_operand_validation theorem
        (Printf.sprintf
           "operand %s is used as DatumHash, but integer literals are not datum hashes"
           (show_operand operand))
  | OpFunctionCall (name, args) ->
      validate_hash_function_operand program theorem ~operand
        ~expected:"DatumHash" name args
  | _ ->
      (match selected_datum_hash_operand_name program operand with
       | Some _ -> ()
       | None ->
           (match operand with
            | OpIdentifier id ->
                (match find_selected_byte_constant program id with
                 | Some (_, kind, _) ->
                     validate_selected_kind_for_theorem theorem ~operand
                       ~expected:"DatumHash" (SelectedByteConstant kind)
                 | None -> ())
            | _ -> ());
           match validate_theorem_field_for_operand program theorem operand with
           | Some { theorem_field_kind = Some LeanBytes; _ } -> ()
           | Some { theorem_field_kind; _ } ->
               validate_field_kind_for_theorem theorem ~operand
                 ~expected:"DatumHash" theorem_field_kind
           | None ->
               (match external_parameter_kind_of_theorem theorem.node operand with
                | Some BlasterParameterDatumHash -> ()
                | Some kind ->
                    validate_external_parameter_for_theorem theorem ~operand
                      ~expected:"DatumHash" kind
                | None ->
               (match selected_binding_kind_of_operand program operand with
                | Some selected_kind ->
                    validate_selected_kind_for_theorem theorem ~operand
                      ~expected:"DatumHash" selected_kind
                | None ->
                    validate_unsupported_operand_for_theorem program theorem ~operand
                      ~expected:"DatumHash")))

let validate_data_operand program theorem operand =
  match operand with
  | OpLiteral _ | OpInteger _ -> ()
  | OpIdentifier id when Option.is_some (find_selected_data_constant program id) ->
      ()
  | OpIdentifier id when Option.is_some (find_selected_address_constant program id) ->
      ()
  | OpFunctionCall (name, _)
    when is_data_constr_field_data_function_name name ->
      validate_data_like_function_argument program theorem operand
  | OpFunctionCall _ ->
      validate_raw_data_operand program theorem operand
  | _ ->
      (match validate_theorem_field_for_operand program theorem operand with
       | Some _ -> ()
       | None ->
           (match top_level_data_record_for_operand program operand with
           | Some _ -> ()
           | None ->
                (match external_parameter_kind_of_theorem theorem.node operand with
                 | Some (BlasterParameterData | BlasterParameterAddress) -> ()
                 | Some kind ->
                     validate_external_parameter_for_theorem theorem ~operand
                       ~expected:"Data" kind
                 | None ->
                (match selected_binding_kind_of_operand program operand with
                 | Some selected_kind ->
                     validate_selected_kind_for_theorem theorem ~operand
                       ~expected:"Data" selected_kind
                 | None ->
                validate_unsupported_operand_for_theorem program theorem ~operand
                  ~expected:"Data"))))

let validate_address_operand program theorem operand =
  match operand with
  | OpLiteral _ ->
      fail_theorem_operand_validation theorem
        (Printf.sprintf
           "operand %s is used as Address, but byte string literals are not addresses"
           (show_operand operand))
  | OpInteger _ ->
      fail_theorem_operand_validation theorem
        (Printf.sprintf
           "operand %s is used as Address, but integer literals are not addresses"
           (show_operand operand))
  | _ ->
      (match external_parameter_kind_of_theorem theorem.node operand with
       | Some BlasterParameterAddress -> ()
       | Some kind ->
           validate_external_parameter_for_theorem theorem ~operand
             ~expected:"Address" kind
       | None -> validate_data_operand program theorem operand)

let validate_utxo_operand program theorem operand =
  match selected_utxo_operand_name program operand with
  | Some _ -> ()
  | None ->
      match operand with
      | OpFunctionCall _ ->
          validate_raw_data_operand program theorem operand
      | _ ->
      (match validate_theorem_field_for_operand program theorem operand with
       | Some { theorem_field_kind = Some LeanTxOutRef; _ } -> ()
       | Some { theorem_field_kind; _ } ->
           validate_field_kind_for_theorem theorem ~operand
             ~expected:"TxOutRef" theorem_field_kind
       | None ->
           (match external_parameter_kind_of_theorem theorem.node operand with
            | Some BlasterParameterTxOutRef -> ()
            | Some kind ->
                validate_external_parameter_for_theorem theorem ~operand
                  ~expected:"TxOutRef" kind
            | None ->
           (match selected_binding_kind_of_operand program operand with
            | Some selected_kind ->
                validate_selected_kind_for_theorem theorem ~operand
                  ~expected:"TxOutRef" selected_kind
            | None ->
                validate_unsupported_operand_for_theorem program theorem ~operand
                  ~expected:"TxOutRef")))

let validate_no_selected_reference_filter_cycle program theorem selector_name operand =
  match validate_theorem_field_for_operand program theorem operand with
  | Some { theorem_field_source = SourceReferenceInput _; _ } ->
      fail_theorem_operand_validation theorem
        (Printf.sprintf
           "selected reference input %s filter operand %s depends on a selected reference input; filter operands must come from datum/redeemer/current records, selected constants, or literals"
           selector_name
           (show_operand operand))
  | _ ->
      (match top_level_data_record_for_operand program operand with
       | Some (TopLevelReferenceInput _) ->
           fail_theorem_operand_validation theorem
             (Printf.sprintf
                "selected reference input %s filter operand %s depends on a selected reference input; filter operands must come from datum/redeemer/current records, selected constants, or literals"
                selector_name
                (show_operand operand))
       | Some (TopLevelDatum | TopLevelRedeemer | TopLevelCurrentCertificate
              | TopLevelCurrentProposalAction | TopLevelCurrentProposal
              | TopLevelCurrentStakeCredential | TopLevelCurrentVoter)
       | None ->
           ())

let validate_selected_reference_input_filter_operands program theorem selector_name
    filters =
  filters
  |> List.iter (function
       | ReferenceInputContainingAsset (policy_id, asset_name) ->
           validate_no_selected_reference_filter_cycle program theorem
             selector_name policy_id;
           validate_no_selected_reference_filter_cycle program theorem
             selector_name asset_name;
           validate_bytes_operand program theorem policy_id;
           validate_token_name_operand program theorem asset_name
       | ReferenceInputDatumFieldEquals (_, expected) ->
           validate_no_selected_reference_filter_cycle program theorem
             selector_name expected;
           validate_data_operand program theorem expected
       | ReferenceInputDatumFieldCompare (_, op, expected) ->
           validate_no_selected_reference_filter_cycle program theorem
             selector_name expected;
           validate_integer_operand program theorem expected;
           (match op with
            | LessThan | GreaterThan | NotLessThan | NotGreaterThan -> ()
            | Equal | NotEqual ->
                fail_theorem_operand_validation theorem
                  "selected reference input datum-field comparisons support LESS THAN, GREATER THAN, NOT LESS THAN, and NOT GREATER THAN")
       | ReferenceInputDatumFieldConstrTagIs (_, expected) ->
           validate_no_selected_reference_filter_cycle program theorem
             selector_name expected;
           validate_integer_operand program theorem expected)

let validate_datum_from_replacements program theorem =
  let validate ~context source replacements =
    try
      let fields = theorem_leaf_fields_for_source ~context program source in
      validate_datum_replacements ~context ~source fields replacements
    with
    | Failure message
      when string_has_prefix ~prefix:"Blaster theorem " message ->
        failwith (with_source_location theorem.loc message)
  in
  let validate_predicate = function
    | BlasterInputsAtScriptHashDatumFromCount (_, source, replacements, _)
    | BlasterReferenceInputsAtScriptHashDatumFromCount
        (_, source, replacements, _)
    | BlasterOutputsAtScriptHashDatumFromCount (_, source, replacements, _) ->
        validate ~context:"AT SCRIPT-HASH" source replacements
    | BlasterInputsAtAddressDatumFromCount (_, source, replacements, _)
    | BlasterReferenceInputsAtAddressDatumFromCount
        (_, source, replacements, _)
    | BlasterOutputsAtAddressDatumFromCount (_, source, replacements, _) ->
        validate ~context:"AT ADDRESS" source replacements
    | _ -> ()
  in
  match theorem.node.conclusion with
  | BlasterAcceptsImplies predicates
  | BlasterPredicatesImplyAccepts predicates ->
      List.iter validate_predicate predicates

let validate_bool_function_predicates program theorem =
  let validate_predicate = function
    | BlasterFunctionBoolIs (operand, _) ->
        validate_bool_function_operand program theorem operand
    | _ -> ()
  in
  match theorem.node.conclusion with
  | BlasterAcceptsImplies predicates
  | BlasterPredicatesImplyAccepts predicates ->
      List.iter validate_predicate predicates

let selected_binding_for_lean_name program lean_name =
  selected_binding_declarations program
  |> List.find_map (fun (name, kind) ->
       if
         List.exists
           (fun selected_lean_name -> selected_lean_name = lean_name)
           (selected_binding_lean_names name kind)
       then
         Some (name, kind)
       else
         None)

let theorem_field_operand field =
  match field.theorem_field_qualifiers with
  | [] -> OpIdentifier field.theorem_field_name
  | [ qualifier ] -> OpQualified (field.theorem_field_name, qualifier)
  | qualifiers -> OpQualifiedMulti (field.theorem_field_name, qualifiers)

let theorem_field_lean_names_for_operand field operand =
  let data_name = placeholder_data_operand_name operand in
  match field.theorem_field_kind with
  | Some LeanBytes ->
      [ placeholder_bytes_operand_name operand;
        placeholder_pubkey_operand_name operand;
        placeholder_token_name_operand_name operand;
        placeholder_script_hash_operand_name operand;
        placeholder_datum_hash_operand_name operand;
        data_name ]
  | Some LeanInteger -> [ placeholder_integer_operand_name operand; data_name ]
  | Some LeanTxOutRef -> [ placeholder_utxo_operand_name operand; data_name ]
  | None -> [ data_name ]

let theorem_field_lean_names field =
  theorem_field_lean_names_for_operand field
    (OpIdentifier field.theorem_field_name)

let theorem_field_qualified_lean_names field =
  theorem_field_lean_names_for_operand field (theorem_field_operand field)

let theorem_field_for_lean_name program lean_name =
  theorem_fields program
  |> List.find_opt (fun field ->
       List.exists
         (fun field_lean_name -> field_lean_name = lean_name)
         (theorem_field_lean_names field))

let validate_placeholder_lean_name_collisions program =
  let seen = Hashtbl.create 32 in
  let check theorem ~usage lean_name_of operands =
    operands
    |> unique_operands
    |> List.iter (fun operand ->
         let label = show_operand operand in
         let lean_name = lean_name_of operand in
         (match selected_binding_for_lean_name program lean_name with
          | Some (selected_name, selected_kind)
            when not (same_identifier selected_name label) ->
              fail_theorem_operand_validation theorem
                (Printf.sprintf
                   "operand %s lowers to Lean name %s as %s, already used by selected binding %s as %s; rename or qualify one operand"
                   label lean_name usage selected_name selected_kind)
          | Some _ | None -> ());
         match Hashtbl.find_opt seen lean_name with
         | None ->
             Hashtbl.add seen lean_name
               (label, theorem.node.theorem_name, usage)
         | Some (first_label, _, _)
           when same_identifier first_label label ->
             ()
         | Some (first_label, first_theorem, first_usage) ->
             fail_theorem_operand_validation theorem
               (Printf.sprintf
                  "operand %s lowers to Lean name %s as %s, already used by operand %s in theorem %s as %s; rename or qualify one operand"
                  label lean_name usage first_label first_theorem first_usage))
  in
  program.verification.node.blaster_theorems
  |> List.iter (fun theorem ->
       let pkhs, bytes, token_names, ints, utxos, scripts, datas =
         placeholders_for_theorem ~program theorem.node
       in
       let datum_hashes = datum_hash_placeholders_for_theorem theorem.node in
       check theorem ~usage:"PubKeyHash" placeholder_pubkey_operand_name
         pkhs;
       check theorem ~usage:"bytes" placeholder_bytes_operand_name bytes;
       check theorem ~usage:"TokenName" placeholder_token_name_operand_name
         token_names;
       check theorem ~usage:"Integer" placeholder_integer_operand_name ints;
       check theorem ~usage:"TxOutRef" placeholder_utxo_operand_name utxos;
       check theorem ~usage:"ScriptHash" placeholder_script_hash_operand_name
         scripts;
       check theorem ~usage:"DatumHash" placeholder_datum_hash_operand_name
         datum_hashes;
       check theorem ~usage:"Data" placeholder_data_operand_name datas)

let validate_external_parameter_declarations program =
  let seen_names = Hashtbl.create 16 in
  let seen_lean_names = Hashtbl.create 16 in
  program.verification.node.blaster_theorems
  |> List.iter (fun theorem ->
       let theorem_seen_names = Hashtbl.create 16 in
       theorem.node.theorem_parameters
       |> List.iter (fun parameter ->
            let name = parameter.blaster_parameter_name in
            let operand = OpIdentifier name in
            let key = String.uppercase_ascii name in
            (match Hashtbl.find_opt theorem_seen_names key with
             | None ->
                 Hashtbl.add theorem_seen_names key
                   parameter.blaster_parameter_kind
             | Some first_kind
               when first_kind = parameter.blaster_parameter_kind ->
                 fail_theorem_operand_validation theorem
                   (Printf.sprintf
                      "parameter %s is declared more than once in this THEOREM block; remove the duplicate declaration"
                      name)
             | Some _ -> ());
            (match Hashtbl.find_opt seen_names key with
             | None ->
                 Hashtbl.add seen_names key
                   (name, parameter.blaster_parameter_kind)
             | Some (_, first_kind)
               when first_kind = parameter.blaster_parameter_kind ->
                (* DEF-G-14: same kind under a case-variant spelling is
                   accepted and records nothing — the stored spelling is
                   never read, and the old Hashtbl.replace wrote back
                   exactly the values it had just read. *)
                ()
             | Some (first_name, first_kind) ->
                 fail_theorem_operand_validation theorem
                   (Printf.sprintf
                      "parameter %s is declared USAGE %s, but %s was already declared USAGE %s; theorem parameter names must be globally compatible"
                      name
                      (show_blaster_parameter_kind
                         parameter.blaster_parameter_kind)
                      first_name
                      (show_blaster_parameter_kind first_kind)));
            let lean_name = external_parameter_placeholder_name parameter in
            (match Hashtbl.find_opt seen_lean_names lean_name with
             | None -> Hashtbl.add seen_lean_names lean_name name
             | Some first_name
               when String.uppercase_ascii first_name =
                    String.uppercase_ascii name -> ()
             | Some first_name ->
                 fail_theorem_operand_validation theorem
                   (Printf.sprintf
                      "parameter %s lowers to Lean name %s, already used by parameter %s; rename one theorem parameter"
                      name lean_name first_name));
            (match selected_binding_kind program name with
             | None -> ()
             | Some selected_kind ->
                 fail_theorem_operand_validation theorem
                   (Printf.sprintf
                      "parameter %s collides with selected binding %s; rename the parameter or the selected binding"
                      name
                      (show_selected_binding_kind selected_kind)));
            (match validate_theorem_field_for_operand program theorem operand with
             | None -> ()
             | Some _ ->
                 fail_theorem_operand_validation theorem
                   (Printf.sprintf
                      "parameter %s collides with a theorem linkage field; rename the parameter or qualify the linkage field"
                      name));
            (match selected_binding_for_lean_name program lean_name with
             | None -> ()
             | Some (selected_name, selected_kind) ->
                 fail_theorem_operand_validation theorem
                   (Printf.sprintf
                      "parameter %s lowers to Lean name %s, already used by selected binding %s as %s; rename the parameter or the selected binding"
                      name lean_name selected_name selected_kind));
            (match theorem_field_for_lean_name program lean_name with
             | None -> ()
             | Some field ->
                 fail_theorem_operand_validation theorem
                   (Printf.sprintf
                      "parameter %s lowers to Lean name %s, already used by theorem linkage field %s; rename the parameter or qualify the linkage field"
                      name lean_name field.theorem_field_name))))

let validate_theorem_generation_operands program =
  program.verification.node.blaster_theorems
  |> List.iter (fun theorem ->
       let pkhs, bytes, token_names, ints, utxos, scripts, datas =
         try placeholders_for_theorem ~program theorem.node with
         | Failure message ->
             if string_contains
                  ~needle:"not a supported theorem linkage field"
                  message then
               fail_theorem_operand_validation theorem message
             else
               failwith message
       in
       let datum_hashes =
         try datum_hash_placeholders_for_theorem theorem.node with
         | Failure message ->
             if string_contains
                  ~needle:"not a supported theorem linkage field"
                  message then
               fail_theorem_operand_validation theorem message
             else
               failwith message
       in
       let address_operands = address_operands_for_theorem theorem.node in
       let address_operand_keys =
         List.map show_operand address_operands
       in
       let datas =
         List.filter
           (fun operand ->
              not
                (List.exists
                   (fun key -> key = show_operand operand)
                   address_operand_keys))
           datas
       in
       List.iter (validate_pubkey_operand program theorem) pkhs;
       List.iter (validate_bytes_operand program theorem) bytes;
       List.iter (validate_token_name_operand program theorem) token_names;
       List.iter (validate_integer_operand program theorem) ints;
       List.iter (validate_utxo_operand program theorem) utxos;
       List.iter (validate_script_hash_operand program theorem) scripts;
       List.iter (validate_datum_hash_operand program theorem) datum_hashes;
       List.iter (validate_address_operand program theorem) address_operands;
       List.iter (validate_data_operand program theorem) datas;
       referenced_selected_reference_input_names_for_theorem
         ~program theorem.node
       |> List.iter (fun name ->
            match find_selected_reference_input program name with
            | Some (_, _, filters) ->
                validate_selected_reference_input_filter_operands
                  program theorem name filters
            | None -> ()))

let validate_theorem_generation program =
  validate_theorems program;
  validate_unique_selected_bindings program;
  validate_unique_selected_binding_lean_names program;
  validate_external_parameter_declarations program;
  program.verification.node.blaster_theorems
  |> List.iter (validate_datum_from_replacements program);
  program.verification.node.blaster_theorems
  |> List.iter (validate_bool_function_predicates program);
  validate_placeholder_lean_name_collisions program;
  validate_theorem_generation_operands program

let unique_blaster_theorem_parameters program =
  let seen = Hashtbl.create 16 in
  blaster_theorem_parameters program
  |> List.filter (fun parameter ->
       let key = String.uppercase_ascii parameter.blaster_parameter_name in
       if Hashtbl.mem seen key then
         false
       else begin
         Hashtbl.add seen key ();
         true
       end)

let external_parameter_decl parameter =
  let lean_name = external_parameter_placeholder_name parameter in
  let lean_type =
    lean_type_of_blaster_parameter_kind parameter.blaster_parameter_kind
  in
  match parameter.blaster_parameter_kind with
  | BlasterParameterData | BlasterParameterAddress
  | BlasterParameterTxOutRef ->
      Printf.sprintf "axiom %s : ScriptContext -> %s" lean_name lean_type
  | BlasterParameterPubKeyHash | BlasterParameterBytes
  | BlasterParameterTokenName | BlasterParameterInteger
  | BlasterParameterScriptHash | BlasterParameterDatumHash ->
      Printf.sprintf "opaque %s : ScriptContext -> %s" lean_name lean_type

let external_parameter_decls program =
  unique_blaster_theorem_parameters program
  |> List.map external_parameter_decl
  |> String.concat "\n"
