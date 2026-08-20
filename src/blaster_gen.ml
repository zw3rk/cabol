(** Blaster project generation for CABOL theorem annotations. *)

open Cabol_common.Ast

let rec ensure_dir dir =
  if Sys.file_exists dir then begin
    if not (Sys.is_directory dir) then
      failwith (Printf.sprintf "%s exists but is not a directory" dir)
  end else begin
    let parent = Filename.dirname dir in
    if parent <> dir && parent <> "." then ensure_dir parent;
    Sys.mkdir dir 0o755
  end

let write_text_file path content =
  let oc = open_out path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr oc)
    (fun () -> output_string oc content)

let write_binary_file path bytes =
  let oc = open_out_bin path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr oc)
    (fun () -> output_bytes oc bytes)

let sanitize_lean_name s =
  let b = Buffer.create (String.length s) in
  String.iteri
    (fun i c ->
      let ok =
        (c >= 'A' && c <= 'Z')
        || (c >= 'a' && c <= 'z')
        || (c >= '0' && c <= '9')
        || c = '_'
      in
      let c = if ok then c else '_' in
      if i = 0 && c >= '0' && c <= '9' then Buffer.add_char b '_';
      Buffer.add_char b c)
    s;
  let out = Buffer.contents b in
  if out = "" then "cabol_contract" else out

let lower_lean_name s = sanitize_lean_name (String.lowercase_ascii s)

let lean_string s = Printf.sprintf "%S" s

let json_string s = Yojson.Safe.to_string (`String s)

let hex_char_value = function
  | '0' .. '9' as c -> Char.code c - Char.code '0'
  | 'a' .. 'f' as c -> Char.code c - Char.code 'a' + 10
  | 'A' .. 'F' as c -> Char.code c - Char.code 'A' + 10
  | c ->
      failwith
        (Printf.sprintf
           "Invalid hexadecimal character in Blaster byte literal: %c" c)

let hex_byte_values hex =
  let len = String.length hex in
  if len mod 2 <> 0 then
    failwith
      (Printf.sprintf
         "Invalid hexadecimal byte literal for Blaster: odd length %d" len);
  List.init (len / 2) (fun i ->
    let hi = hex_char_value hex.[i * 2] in
    let lo = hex_char_value hex.[(i * 2) + 1] in
    (hi lsl 4) lor lo)

let lean_byte_string_literal bytes =
  let b = Buffer.create ((List.length bytes * 4) + 2) in
  Buffer.add_char b '"';
  List.iter
    (fun byte ->
      if byte < 0 || byte > 255 then
        invalid_arg
          (Printf.sprintf "Lean byte literal out of UInt8 range: %d" byte);
      Buffer.add_string b (Printf.sprintf "\\x%02X" byte))
    bytes;
  Buffer.add_char b '"';
  Buffer.contents b

let lean_bytes_from_hex hex =
  Printf.sprintf "{ data := %s }"
    (lean_byte_string_literal (hex_byte_values hex))

let lean_selected_byte_constant kind value =
  match kind with
  | SelectAssetName -> lean_string value
  | SelectPolicyId | SelectDatumHash -> lean_bytes_from_hex value

let show_script_purpose = function
  | Spending -> "SPENDING"
  | Minting -> "MINTING"
  | Certifying -> "CERTIFYING"
  | Rewarding -> "REWARDING"
  | Voting -> "VOTING"
  | Proposing -> "PROPOSING"

let theorem_effective_purpose program theorem =
  Option.value theorem.node.theorem_purpose
    ~default:program.identification.node.script_purpose

let current_policy_id_operand = function
  | OpIdentifier id ->
      String.equal (String.uppercase_ascii id) "CURRENT-POLICY-ID"
  | _ -> false

let show_source_location loc =
  if loc.filename = "" then
    "unknown source location"
  else
    Printf.sprintf "%s:%d:%d-%d:%d"
      loc.filename
      loc.line_start
      loc.col_start
      loc.line_end
      loc.col_end

let loc_filename loc =
  if loc.filename = "" then None else Some loc.filename

let program_source_filename program =
  let theorem_locs =
    program.verification.node.blaster_theorems
    |> List.map (fun theorem -> theorem.loc)
  in
  [
    program.identification.loc;
    program.environment.loc;
    program.data.loc;
    program.verification.loc;
    program.procedure.loc;
  ]
  @ theorem_locs
  |> List.find_map loc_filename
  |> Option.value ~default:""

let with_source_location loc message =
  Printf.sprintf "%s (at %s)" message (show_source_location loc)

let validate_theorem_purposes program =
  let contract_purpose = program.identification.node.script_purpose in
  program.verification.node.blaster_theorems
  |> List.iter (fun theorem ->
       match theorem.node.theorem_purpose with
       | None -> ()
       | Some purpose when purpose = contract_purpose -> ()
       | Some purpose ->
           failwith
             (with_source_location theorem.loc
                (Printf.sprintf
                   "Blaster theorem %s targets %s, but contract purpose is %s"
                   theorem.node.theorem_name
                   (show_script_purpose purpose)
                   (show_script_purpose contract_purpose))))

let lean_input_constructor = function
  | Spending -> "spendingInputs"
  | Minting -> "mintingInputs"
  | Certifying -> "certifyingInputs"
  | Rewarding -> "rewardingInputs"
  | Voting -> "votingInputs"
  | Proposing -> "proposingInputs"

let rec show_operand = function
  | OpIdentifier id -> id
  | OpQualified (field, record) -> Printf.sprintf "%s OF %s" field record
  | OpQualifiedMulti (field, records) ->
      Printf.sprintf "%s OF %s" field (String.concat " OF " records)
  | OpLiteral lit -> Printf.sprintf "%S" lit
  | OpInteger n -> string_of_int n
  | OpBool true -> "TRUE"
  | OpBool false -> "FALSE"
  | OpArrayAccess (arr, indices) ->
      Printf.sprintf "%s(%s)" arr
        (String.concat ", " (List.map show_operand indices))
  | OpQualifiedArray (field, record, indices) ->
      Printf.sprintf "%s OF %s(%s)" field record
        (String.concat ", " (List.map show_operand indices))
  | OpFunctionCall (name, args) ->
      Printf.sprintf "FUNCTION %s(%s)" name
        (String.concat ", " (List.map show_operand args))

let operand_sort_key operand = String.uppercase_ascii (show_operand operand)

let unique_operands xs =
  List.sort_uniq
    (fun a b -> String.compare (operand_sort_key a) (operand_sort_key b))
    xs

let rec operand_function_depth = function
  | OpFunctionCall (_, args) ->
      1 + List.fold_left
            (fun max_depth operand ->
               max max_depth (operand_function_depth operand))
            0 args
  | _ -> 0

let dependency_order_operands xs =
  xs
  |> unique_operands
  |> List.sort
       (fun a b ->
          match compare (operand_function_depth a) (operand_function_depth b) with
          | 0 -> String.compare (operand_sort_key a) (operand_sort_key b)
          | n -> n)

let show_theorem_comparison_op = function
  | LessThan -> "IS LESS THAN"
  | GreaterThan -> "IS GREATER THAN"
  | NotLessThan -> "IS NOT LESS THAN"
  | NotGreaterThan -> "IS NOT GREATER THAN"
  | Equal -> "IS EQUAL TO"
  | NotEqual -> "IS NOT EQUAL TO"

let show_count_expectation = function
  | BlasterCountExactly expected -> show_operand expected
  | BlasterCountAtLeast expected ->
      Printf.sprintf "AT LEAST %s" (show_operand expected)

let show_predicate = function
  | BlasterFunctionBoolIs (operand, expected) ->
      Printf.sprintf "%s IS %s"
        (show_operand operand)
        (if expected then "TRUE" else "FALSE")
  | BlasterTransactionSignedBy operand ->
      Printf.sprintf "TRANSACTION SIGNED BY %s" (show_operand operand)
  | BlasterTransactionSignedByAtLeast (signers, threshold) ->
      Printf.sprintf "TRANSACTION SIGNED BY %s AT LEAST %s"
        (String.concat ", " (List.map show_operand signers))
        (show_operand threshold)
  | BlasterTransactionFeeIs expected ->
      Printf.sprintf "TRANSACTION FEE IS %s" (show_operand expected)
  | BlasterTransactionFeeCompare (op, expected) ->
      Printf.sprintf "TRANSACTION FEE %s %s"
        (show_theorem_comparison_op op)
        (show_operand expected)
  | BlasterValidityRangeStartAfter operand ->
      Printf.sprintf "VALIDITY-RANGE START IS AFTER %s" (show_operand operand)
  | BlasterValidityRangeStartBefore operand ->
      Printf.sprintf "VALIDITY-RANGE START IS BEFORE %s" (show_operand operand)
  | BlasterValidityRangeEndAfter operand ->
      Printf.sprintf "VALIDITY-RANGE END IS AFTER %s" (show_operand operand)
  | BlasterValidityRangeEndBefore operand ->
      Printf.sprintf "VALIDITY-RANGE END IS BEFORE %s" (show_operand operand)
  | BlasterInputsContainCount (target, expected) ->
      Printf.sprintf "INPUTS CONTAIN %s COUNT %s"
        (show_operand target) (show_count_expectation expected)
  | BlasterReferenceInputsContainCount (target, expected) ->
      Printf.sprintf "REFERENCE-INPUTS CONTAIN %s COUNT %s"
        (show_operand target) (show_count_expectation expected)
  | BlasterInputsAtScriptHashCount (script_hash, expected) ->
      Printf.sprintf "INPUTS AT SCRIPT-HASH %s COUNT %s"
        (show_operand script_hash) (show_count_expectation expected)
  | BlasterReferenceInputsAtScriptHashCount (script_hash, expected) ->
      Printf.sprintf "REFERENCE-INPUTS AT SCRIPT-HASH %s COUNT %s"
        (show_operand script_hash) (show_count_expectation expected)
  | BlasterInputsAtScriptHashDatumFieldEqualsCount
      (script_hash, idx, expected, count) ->
      Printf.sprintf
        "INPUTS AT SCRIPT-HASH %s WITH DATUM-FIELD %d EQUAL TO %s COUNT %s"
        (show_operand script_hash)
        idx
        (show_operand expected)
        (show_count_expectation count)
  | BlasterReferenceInputsAtScriptHashDatumFieldEqualsCount
      (script_hash, idx, expected, count) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT SCRIPT-HASH %s WITH DATUM-FIELD %d EQUAL TO %s COUNT %s"
        (show_operand script_hash)
        idx
        (show_operand expected)
        (show_count_expectation count)
  | BlasterInputsAtScriptHashDatumFieldCompareCount
      (script_hash, idx, op, expected, count) ->
      Printf.sprintf
        "INPUTS AT SCRIPT-HASH %s WITH DATUM-FIELD %d %s %s COUNT %s"
        (show_operand script_hash)
        idx
        (show_theorem_comparison_op op)
        (show_operand expected)
        (show_count_expectation count)
  | BlasterReferenceInputsAtScriptHashDatumFieldCompareCount
      (script_hash, idx, op, expected, count) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT SCRIPT-HASH %s WITH DATUM-FIELD %d %s %s COUNT %s"
        (show_operand script_hash)
        idx
        (show_theorem_comparison_op op)
        (show_operand expected)
        (show_count_expectation count)
  | BlasterInputsAtScriptHashDatumFieldConstrTagCount
      (script_hash, idx, expected, count) ->
      Printf.sprintf
        "INPUTS AT SCRIPT-HASH %s WITH DATUM-FIELD %d CONSTR-TAG IS %s COUNT %s"
        (show_operand script_hash)
        idx
        (show_operand expected)
        (show_count_expectation count)
  | BlasterReferenceInputsAtScriptHashDatumFieldConstrTagCount
      (script_hash, idx, expected, count) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT SCRIPT-HASH %s WITH DATUM-FIELD %d CONSTR-TAG IS %s COUNT %s"
        (show_operand script_hash)
        idx
        (show_operand expected)
        (show_count_expectation count)
  | BlasterOutputsAtScriptHashCount (script_hash, expected) ->
      Printf.sprintf "OUTPUTS AT SCRIPT-HASH %s COUNT %s"
        (show_operand script_hash) (show_count_expectation expected)
  | BlasterInputAtScriptHash (index, script_hash) ->
      Printf.sprintf "INPUT %d AT SCRIPT-HASH %s"
        index
        (show_operand script_hash)
  | BlasterInputAtScriptHashDatumFieldEquals
      (input_index, script_hash, field_index, expected) ->
      Printf.sprintf
        "INPUT %d AT SCRIPT-HASH %s WITH DATUM-FIELD %d EQUAL TO %s"
        input_index
        (show_operand script_hash)
        field_index
        (show_operand expected)
  | BlasterInputAtScriptHashLovelaceTotalQuantity
      (input_index, script_hash, expected) ->
      Printf.sprintf
        "INPUT %d AT SCRIPT-HASH %s WITH LOVELACE TOTAL-QUANTITY %s"
        input_index
        (show_operand script_hash)
        (show_operand expected)
  | BlasterInputAtScriptHashAssetTotalQuantity
      (input_index, script_hash, policy_id, asset_name, expected) ->
      Printf.sprintf
        "INPUT %d AT SCRIPT-HASH %s CONTAINING ASSET %s %s TOTAL-QUANTITY %s"
        input_index
        (show_operand script_hash)
        (show_operand policy_id)
        (show_operand asset_name)
        (show_operand expected)
  | BlasterOutputAtScriptHash (index, script_hash) ->
      Printf.sprintf "OUTPUT %d AT SCRIPT-HASH %s"
        index
        (show_operand script_hash)
  | BlasterOutputAtScriptHashDatumFieldEquals
      (output_index, script_hash, field_index, expected) ->
      Printf.sprintf
        "OUTPUT %d AT SCRIPT-HASH %s WITH DATUM-FIELD %d EQUAL TO %s"
        output_index
        (show_operand script_hash)
        field_index
        (show_operand expected)
  | BlasterOutputAtScriptHashLovelaceTotalQuantity
      (output_index, script_hash, expected) ->
      Printf.sprintf
        "OUTPUT %d AT SCRIPT-HASH %s WITH LOVELACE TOTAL-QUANTITY %s"
        output_index
        (show_operand script_hash)
        (show_operand expected)
  | BlasterOutputAtScriptHashAssetTotalQuantity
      (output_index, script_hash, policy_id, asset_name, expected) ->
      Printf.sprintf
        "OUTPUT %d AT SCRIPT-HASH %s CONTAINING ASSET %s %s TOTAL-QUANTITY %s"
        output_index
        (show_operand script_hash)
        (show_operand policy_id)
        (show_operand asset_name)
        (show_operand expected)
  | BlasterOutputAtAddress (index, address) ->
      Printf.sprintf "OUTPUT %d AT ADDRESS %s"
        index
        (show_operand address)
  | BlasterOutputAtAddressLovelaceAtLeast
      (output_index, address, minimum) ->
      Printf.sprintf
        "OUTPUT %d AT ADDRESS %s WITH LOVELACE AT LEAST %s"
        output_index
        (show_operand address)
        (show_operand minimum)
  | BlasterOutputAtAddressAssetTotalQuantity
      (output_index, address, policy_id, asset_name, expected) ->
      Printf.sprintf
        "OUTPUT %d AT ADDRESS %s CONTAINING ASSET %s %s TOTAL-QUANTITY %s"
        output_index
        (show_operand address)
        (show_operand policy_id)
        (show_operand asset_name)
        (show_operand expected)
  | BlasterInputsAtScriptHashAssetCount
      (script_hash, policy_id, asset_name, expected) ->
      Printf.sprintf
        "INPUTS AT SCRIPT-HASH %s CONTAINING ASSET %s %s COUNT %s"
        (show_operand script_hash)
        (show_operand policy_id)
        (show_operand asset_name)
        (show_count_expectation expected)
  | BlasterReferenceInputsAtScriptHashAssetCount
      (script_hash, policy_id, asset_name, expected) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT SCRIPT-HASH %s CONTAINING ASSET %s %s COUNT %s"
        (show_operand script_hash)
        (show_operand policy_id)
        (show_operand asset_name)
        (show_count_expectation expected)
  | BlasterOutputsAtScriptHashAssetCount
      (script_hash, policy_id, asset_name, expected) ->
      Printf.sprintf
        "OUTPUTS AT SCRIPT-HASH %s CONTAINING ASSET %s %s COUNT %s"
        (show_operand script_hash)
        (show_operand policy_id)
        (show_operand asset_name)
        (show_count_expectation expected)
  | BlasterInputsAtScriptHashAssetTotalQuantity
      (script_hash, policy_id, asset_name, expected) ->
      Printf.sprintf
        "INPUTS AT SCRIPT-HASH %s CONTAINING ASSET %s %s TOTAL-QUANTITY %s"
        (show_operand script_hash)
        (show_operand policy_id)
        (show_operand asset_name)
        (show_operand expected)
  | BlasterReferenceInputsAtScriptHashAssetTotalQuantity
      (script_hash, policy_id, asset_name, expected) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT SCRIPT-HASH %s CONTAINING ASSET %s %s TOTAL-QUANTITY %s"
        (show_operand script_hash)
        (show_operand policy_id)
        (show_operand asset_name)
        (show_operand expected)
  | BlasterOutputsAtScriptHashAssetTotalQuantity
      (script_hash, policy_id, asset_name, expected) ->
      Printf.sprintf
        "OUTPUTS AT SCRIPT-HASH %s CONTAINING ASSET %s %s TOTAL-QUANTITY %s"
        (show_operand script_hash)
        (show_operand policy_id)
        (show_operand asset_name)
        (show_operand expected)
  | BlasterInputsAtScriptHashLovelaceTotalQuantity
      (script_hash, expected) ->
      Printf.sprintf
        "INPUTS AT SCRIPT-HASH %s WITH LOVELACE TOTAL-QUANTITY %s"
        (show_operand script_hash)
        (show_operand expected)
  | BlasterReferenceInputsAtScriptHashLovelaceTotalQuantity
      (script_hash, expected) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT SCRIPT-HASH %s WITH LOVELACE TOTAL-QUANTITY %s"
        (show_operand script_hash)
        (show_operand expected)
  | BlasterOutputsAtScriptHashLovelaceTotalQuantity
      (script_hash, expected) ->
      Printf.sprintf
        "OUTPUTS AT SCRIPT-HASH %s WITH LOVELACE TOTAL-QUANTITY %s"
        (show_operand script_hash)
        (show_operand expected)
  | BlasterInputsAtScriptHashLovelaceAtLeastCount
      (script_hash, minimum, count) ->
      Printf.sprintf
        "INPUTS AT SCRIPT-HASH %s WITH LOVELACE AT LEAST %s COUNT %s"
        (show_operand script_hash)
        (show_operand minimum)
        (show_count_expectation count)
  | BlasterReferenceInputsAtScriptHashLovelaceAtLeastCount
      (script_hash, minimum, count) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT SCRIPT-HASH %s WITH LOVELACE AT LEAST %s COUNT %s"
        (show_operand script_hash)
        (show_operand minimum)
        (show_count_expectation count)
  | BlasterInputsAtAddressCount (address, expected) ->
      Printf.sprintf "INPUTS AT ADDRESS %s COUNT %s"
        (show_operand address) (show_count_expectation expected)
  | BlasterReferenceInputsAtAddressCount (address, expected) ->
      Printf.sprintf "REFERENCE-INPUTS AT ADDRESS %s COUNT %s"
        (show_operand address) (show_count_expectation expected)
  | BlasterOutputsAtAddressCount (address, expected) ->
      Printf.sprintf "OUTPUTS AT ADDRESS %s COUNT %s"
        (show_operand address) (show_count_expectation expected)
  | BlasterCurrentDatumIs expected ->
      Printf.sprintf "CURRENT-DATUM IS %s"
        (show_operand expected)
  | BlasterCurrentRedeemerIs expected ->
      Printf.sprintf "CURRENT-REDEEMER IS %s"
        (show_operand expected)
  | BlasterOutputsAtScriptHashLovelaceAtLeastCount
      (script_hash, minimum, count) ->
      Printf.sprintf
        "OUTPUTS AT SCRIPT-HASH %s WITH LOVELACE AT LEAST %s COUNT %s"
        (show_operand script_hash)
        (show_operand minimum)
        (show_count_expectation count)
  | BlasterOutputsAtScriptHashDatumFieldEqualsCount
      (script_hash, idx, expected, count) ->
      Printf.sprintf
        "OUTPUTS AT SCRIPT-HASH %s WITH DATUM-FIELD %d EQUAL TO %s COUNT %s"
        (show_operand script_hash)
        idx
        (show_operand expected)
        (show_count_expectation count)
  | BlasterOutputsAtScriptHashDatumFieldCompareCount
      (script_hash, idx, op, expected, count) ->
      Printf.sprintf
        "OUTPUTS AT SCRIPT-HASH %s WITH DATUM-FIELD %d %s %s COUNT %s"
        (show_operand script_hash)
        idx
        (show_theorem_comparison_op op)
        (show_operand expected)
        (show_count_expectation count)
  | BlasterOutputsAtScriptHashDatumFieldConstrTagCount
      (script_hash, idx, expected, count) ->
      Printf.sprintf
        "OUTPUTS AT SCRIPT-HASH %s WITH DATUM-FIELD %d CONSTR-TAG IS %s COUNT %s"
        (show_operand script_hash)
        idx
        (show_operand expected)
        (show_count_expectation count)
  | BlasterInputsAtScriptHashDatumFromCount
      (script_hash, source, replacements, count) ->
      let replacement_text =
        match replacements with
        | [] -> ""
        | rs ->
            " REPLACING "
            ^ String.concat " "
                (List.map
                   (fun r ->
                      Printf.sprintf "%s BY %s"
                        r.replace_field
                        (show_operand r.replace_value))
                   rs)
      in
      Printf.sprintf
        "INPUTS AT SCRIPT-HASH %s WITH DATUM FROM %s%s COUNT %s"
        (show_operand script_hash)
        source
        replacement_text
        (show_count_expectation count)
  | BlasterReferenceInputsAtScriptHashDatumFromCount
      (script_hash, source, replacements, count) ->
      let replacement_text =
        match replacements with
        | [] -> ""
        | rs ->
            " REPLACING "
            ^ String.concat " "
                (List.map
                   (fun r ->
                      Printf.sprintf "%s BY %s"
                        r.replace_field
                        (show_operand r.replace_value))
                   rs)
      in
      Printf.sprintf
        "REFERENCE-INPUTS AT SCRIPT-HASH %s WITH DATUM FROM %s%s COUNT %s"
        (show_operand script_hash)
        source
        replacement_text
        (show_count_expectation count)
  | BlasterOutputsAtScriptHashDatumFromCount
      (script_hash, source, replacements, count) ->
      let replacement_text =
        match replacements with
        | [] -> ""
        | rs ->
            " REPLACING "
            ^ String.concat " "
                (List.map
                   (fun r ->
                      Printf.sprintf "%s BY %s"
                        r.replace_field
                        (show_operand r.replace_value))
                   rs)
      in
      Printf.sprintf
        "OUTPUTS AT SCRIPT-HASH %s WITH DATUM FROM %s%s COUNT %s"
        (show_operand script_hash)
        source
        replacement_text
        (show_count_expectation count)
  | BlasterInputsAtScriptHashDatumHashCount
      (script_hash, expected, count) ->
      Printf.sprintf
        "INPUTS AT SCRIPT-HASH %s WITH DATUM-HASH %s COUNT %s"
        (show_operand script_hash)
        (show_operand expected)
        (show_count_expectation count)
  | BlasterReferenceInputsAtScriptHashDatumHashCount
      (script_hash, expected, count) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT SCRIPT-HASH %s WITH DATUM-HASH %s COUNT %s"
        (show_operand script_hash)
        (show_operand expected)
        (show_count_expectation count)
  | BlasterOutputsAtScriptHashDatumHashCount
      (script_hash, expected, count) ->
      Printf.sprintf
        "OUTPUTS AT SCRIPT-HASH %s WITH DATUM-HASH %s COUNT %s"
        (show_operand script_hash)
        (show_operand expected)
        (show_count_expectation count)
  | BlasterInputsAtAddressLovelaceAtLeastCount
      (address, minimum, count) ->
      Printf.sprintf
        "INPUTS AT ADDRESS %s WITH LOVELACE AT LEAST %s COUNT %s"
        (show_operand address)
        (show_operand minimum)
        (show_count_expectation count)
  | BlasterReferenceInputsAtAddressLovelaceAtLeastCount
      (address, minimum, count) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT ADDRESS %s WITH LOVELACE AT LEAST %s COUNT %s"
        (show_operand address)
        (show_operand minimum)
        (show_count_expectation count)
  | BlasterInputsAtAddressLovelaceTotalQuantity (address, expected) ->
      Printf.sprintf
        "INPUTS AT ADDRESS %s WITH LOVELACE TOTAL-QUANTITY %s"
        (show_operand address)
        (show_operand expected)
  | BlasterReferenceInputsAtAddressLovelaceTotalQuantity
      (address, expected) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT ADDRESS %s WITH LOVELACE TOTAL-QUANTITY %s"
        (show_operand address)
        (show_operand expected)
  | BlasterInputsAtAddressAssetCount
      (address, policy_id, asset_name, expected) ->
      Printf.sprintf
        "INPUTS AT ADDRESS %s CONTAINING ASSET %s %s COUNT %s"
        (show_operand address)
        (show_operand policy_id)
        (show_operand asset_name)
        (show_count_expectation expected)
  | BlasterReferenceInputsAtAddressAssetCount
      (address, policy_id, asset_name, expected) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT ADDRESS %s CONTAINING ASSET %s %s COUNT %s"
        (show_operand address)
        (show_operand policy_id)
        (show_operand asset_name)
        (show_count_expectation expected)
  | BlasterInputsAtAddressAssetTotalQuantity
      (address, policy_id, asset_name, expected) ->
      Printf.sprintf
        "INPUTS AT ADDRESS %s CONTAINING ASSET %s %s TOTAL-QUANTITY %s"
        (show_operand address)
        (show_operand policy_id)
        (show_operand asset_name)
        (show_operand expected)
  | BlasterReferenceInputsAtAddressAssetTotalQuantity
      (address, policy_id, asset_name, expected) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT ADDRESS %s CONTAINING ASSET %s %s TOTAL-QUANTITY %s"
        (show_operand address)
        (show_operand policy_id)
        (show_operand asset_name)
        (show_operand expected)
  | BlasterOutputsAtAddressLovelaceAtLeastCount
      (address, minimum, count) ->
      Printf.sprintf
        "OUTPUTS AT ADDRESS %s WITH LOVELACE AT LEAST %s COUNT %s"
        (show_operand address)
        (show_operand minimum)
        (show_count_expectation count)
  | BlasterOutputsAtAddressLovelaceTotalQuantity (address, expected) ->
      Printf.sprintf
        "OUTPUTS AT ADDRESS %s WITH LOVELACE TOTAL-QUANTITY %s"
        (show_operand address)
        (show_operand expected)
  | BlasterOutputsAtAddressAssetCount
      (address, policy_id, asset_name, expected) ->
      Printf.sprintf
        "OUTPUTS AT ADDRESS %s CONTAINING ASSET %s %s COUNT %s"
        (show_operand address)
        (show_operand policy_id)
        (show_operand asset_name)
        (show_count_expectation expected)
  | BlasterOutputsAtAddressAssetTotalQuantity
      (address, policy_id, asset_name, expected) ->
      Printf.sprintf
        "OUTPUTS AT ADDRESS %s CONTAINING ASSET %s %s TOTAL-QUANTITY %s"
        (show_operand address)
        (show_operand policy_id)
        (show_operand asset_name)
        (show_operand expected)
  | BlasterInputsAtAddressDatumFieldEqualsCount
      (address, idx, expected, count) ->
      Printf.sprintf
        "INPUTS AT ADDRESS %s WITH DATUM-FIELD %d EQUAL TO %s COUNT %s"
        (show_operand address)
        idx
        (show_operand expected)
        (show_count_expectation count)
  | BlasterReferenceInputsAtAddressDatumFieldEqualsCount
      (address, idx, expected, count) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT ADDRESS %s WITH DATUM-FIELD %d EQUAL TO %s COUNT %s"
        (show_operand address)
        idx
        (show_operand expected)
        (show_count_expectation count)
  | BlasterInputsAtAddressDatumFieldCompareCount
      (address, idx, op, expected, count) ->
      Printf.sprintf
        "INPUTS AT ADDRESS %s WITH DATUM-FIELD %d %s %s COUNT %s"
        (show_operand address)
        idx
        (show_theorem_comparison_op op)
        (show_operand expected)
        (show_count_expectation count)
  | BlasterReferenceInputsAtAddressDatumFieldCompareCount
      (address, idx, op, expected, count) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT ADDRESS %s WITH DATUM-FIELD %d %s %s COUNT %s"
        (show_operand address)
        idx
        (show_theorem_comparison_op op)
        (show_operand expected)
        (show_count_expectation count)
  | BlasterInputsAtAddressDatumFieldConstrTagCount
      (address, idx, expected, count) ->
      Printf.sprintf
        "INPUTS AT ADDRESS %s WITH DATUM-FIELD %d CONSTR-TAG IS %s COUNT %s"
        (show_operand address)
        idx
        (show_operand expected)
        (show_count_expectation count)
  | BlasterReferenceInputsAtAddressDatumFieldConstrTagCount
      (address, idx, expected, count) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT ADDRESS %s WITH DATUM-FIELD %d CONSTR-TAG IS %s COUNT %s"
        (show_operand address)
        idx
        (show_operand expected)
        (show_count_expectation count)
  | BlasterInputsAtAddressDatumFromCount
      (address, source, replacements, count) ->
      let replacement_text =
        match replacements with
        | [] -> ""
        | rs ->
            " REPLACING "
            ^ String.concat " "
                (List.map
                   (fun r ->
                      Printf.sprintf "%s BY %s"
                        r.replace_field
                        (show_operand r.replace_value))
                   rs)
      in
      Printf.sprintf
        "INPUTS AT ADDRESS %s WITH DATUM FROM %s%s COUNT %s"
        (show_operand address)
        source
        replacement_text
        (show_count_expectation count)
  | BlasterReferenceInputsAtAddressDatumFromCount
      (address, source, replacements, count) ->
      let replacement_text =
        match replacements with
        | [] -> ""
        | rs ->
            " REPLACING "
            ^ String.concat " "
                (List.map
                   (fun r ->
                      Printf.sprintf "%s BY %s"
                        r.replace_field
                        (show_operand r.replace_value))
                   rs)
      in
      Printf.sprintf
        "REFERENCE-INPUTS AT ADDRESS %s WITH DATUM FROM %s%s COUNT %s"
        (show_operand address)
        source
        replacement_text
        (show_count_expectation count)
  | BlasterOutputsAtAddressDatumFieldEqualsCount
      (address, idx, expected, count) ->
      Printf.sprintf
        "OUTPUTS AT ADDRESS %s WITH DATUM-FIELD %d EQUAL TO %s COUNT %s"
        (show_operand address)
        idx
        (show_operand expected)
        (show_count_expectation count)
  | BlasterOutputsAtAddressDatumFieldCompareCount
      (address, idx, op, expected, count) ->
      Printf.sprintf
        "OUTPUTS AT ADDRESS %s WITH DATUM-FIELD %d %s %s COUNT %s"
        (show_operand address)
        idx
        (show_theorem_comparison_op op)
        (show_operand expected)
        (show_count_expectation count)
  | BlasterOutputsAtAddressDatumFieldConstrTagCount
      (address, idx, expected, count) ->
      Printf.sprintf
        "OUTPUTS AT ADDRESS %s WITH DATUM-FIELD %d CONSTR-TAG IS %s COUNT %s"
        (show_operand address)
        idx
        (show_operand expected)
        (show_count_expectation count)
  | BlasterOutputsAtAddressDatumFromCount
      (address, source, replacements, count) ->
      let replacement_text =
        match replacements with
        | [] -> ""
        | rs ->
            " REPLACING "
            ^ String.concat " "
                (List.map
                   (fun r ->
                      Printf.sprintf "%s BY %s"
                        r.replace_field
                        (show_operand r.replace_value))
                   rs)
      in
      Printf.sprintf
        "OUTPUTS AT ADDRESS %s WITH DATUM FROM %s%s COUNT %s"
        (show_operand address)
        source
        replacement_text
        (show_count_expectation count)
  | BlasterInputsAtAddressDatumHashCount
      (address, expected, count) ->
      Printf.sprintf
        "INPUTS AT ADDRESS %s WITH DATUM-HASH %s COUNT %s"
        (show_operand address)
        (show_operand expected)
        (show_count_expectation count)
  | BlasterReferenceInputsAtAddressDatumHashCount
      (address, expected, count) ->
      Printf.sprintf
        "REFERENCE-INPUTS AT ADDRESS %s WITH DATUM-HASH %s COUNT %s"
        (show_operand address)
        (show_operand expected)
        (show_count_expectation count)
  | BlasterOutputsAtAddressDatumHashCount
      (address, expected, count) ->
      Printf.sprintf
        "OUTPUTS AT ADDRESS %s WITH DATUM-HASH %s COUNT %s"
        (show_operand address)
        (show_operand expected)
        (show_count_expectation count)
  | BlasterCurrentDatumConstrTagIs expected ->
      Printf.sprintf "CURRENT-DATUM CONSTR-TAG IS %s"
        (show_operand expected)
  | BlasterCurrentDatumDataFieldEquals (idx, expected) ->
      Printf.sprintf "CURRENT-DATUM DATA-FIELD %d EQUAL TO %s"
        idx
        (show_operand expected)
  | BlasterCurrentDatumDataFieldCompare (idx, op, expected) ->
      Printf.sprintf "CURRENT-DATUM DATA-FIELD %d %s %s"
        idx
        (show_theorem_comparison_op op)
        (show_operand expected)
  | BlasterCurrentDatumDataFieldConstrTagIs (idx, expected) ->
      Printf.sprintf "CURRENT-DATUM DATA-FIELD %d CONSTR-TAG IS %s"
        idx
        (show_operand expected)
  | BlasterCurrentRedeemerConstrTagIs expected ->
      Printf.sprintf "CURRENT-REDEEMER CONSTR-TAG IS %s"
        (show_operand expected)
  | BlasterCurrentRedeemerDataFieldEquals (idx, expected) ->
      Printf.sprintf "CURRENT-REDEEMER DATA-FIELD %d EQUAL TO %s"
        idx
        (show_operand expected)
  | BlasterCurrentRedeemerDataFieldCompare (idx, op, expected) ->
      Printf.sprintf "CURRENT-REDEEMER DATA-FIELD %d %s %s"
        idx
        (show_theorem_comparison_op op)
        (show_operand expected)
  | BlasterCurrentRedeemerDataFieldConstrTagIs (idx, expected) ->
      Printf.sprintf "CURRENT-REDEEMER DATA-FIELD %d CONSTR-TAG IS %s"
        idx
        (show_operand expected)
  | BlasterCurrentPolicyIdIs expected ->
      Printf.sprintf "CURRENT-POLICY-ID IS %s" (show_operand expected)
  | BlasterCurrentSpendingUtxoIs expected ->
      Printf.sprintf "CURRENT-SPENDING-UTXO IS %s" (show_operand expected)
  | BlasterCurrentSpendingUtxoIsInput index ->
      Printf.sprintf "CURRENT-SPENDING-UTXO IS INPUT %d" index
  | BlasterCurrentCertificateIs expected ->
      Printf.sprintf "CURRENT-CERTIFICATE IS %s" (show_operand expected)
  | BlasterCurrentCertificateConstrTagIs expected ->
      Printf.sprintf "CURRENT-CERTIFICATE CONSTR-TAG IS %s"
        (show_operand expected)
  | BlasterCurrentCertificateDataFieldEquals (idx, expected) ->
      Printf.sprintf "CURRENT-CERTIFICATE DATA-FIELD %d EQUAL TO %s"
        idx
        (show_operand expected)
  | BlasterCurrentCertificateDataFieldCompare (idx, op, expected) ->
      Printf.sprintf "CURRENT-CERTIFICATE DATA-FIELD %d %s %s"
        idx
        (show_theorem_comparison_op op)
        (show_operand expected)
  | BlasterCurrentCertificateDataFieldConstrTagIs (idx, expected) ->
      Printf.sprintf "CURRENT-CERTIFICATE DATA-FIELD %d CONSTR-TAG IS %s"
        idx
        (show_operand expected)
  | BlasterCurrentCertIndexIs expected ->
      Printf.sprintf "CURRENT-CERT-INDEX IS %s" (show_operand expected)
  | BlasterCurrentCertIndexCompare (op, expected) ->
      Printf.sprintf "CURRENT-CERT-INDEX %s %s"
        (show_theorem_comparison_op op)
        (show_operand expected)
  | BlasterCurrentProposalActionIs expected ->
      Printf.sprintf "CURRENT-PROPOSAL-ACTION IS %s"
        (show_operand expected)
  | BlasterCurrentProposalActionConstrTagIs expected ->
      Printf.sprintf "CURRENT-PROPOSAL ACTION CONSTR-TAG IS %s"
        (show_operand expected)
  | BlasterCurrentProposalActionDataFieldEquals (idx, expected) ->
      Printf.sprintf "CURRENT-PROPOSAL ACTION DATA-FIELD %d EQUAL TO %s"
        idx
        (show_operand expected)
  | BlasterCurrentProposalActionDataFieldCompare (idx, op, expected) ->
      Printf.sprintf "CURRENT-PROPOSAL ACTION DATA-FIELD %d %s %s"
        idx
        (show_theorem_comparison_op op)
        (show_operand expected)
  | BlasterCurrentProposalActionDataFieldConstrTagIs (idx, expected) ->
      Printf.sprintf
        "CURRENT-PROPOSAL ACTION DATA-FIELD %d CONSTR-TAG IS %s"
        idx
        (show_operand expected)
  | BlasterCurrentProposalIs expected ->
      Printf.sprintf "CURRENT-PROPOSAL IS %s" (show_operand expected)
  | BlasterCurrentProposalConstrTagIs expected ->
      Printf.sprintf "CURRENT-PROPOSAL CONSTR-TAG IS %s"
        (show_operand expected)
  | BlasterCurrentProposalDataFieldEquals (idx, expected) ->
      Printf.sprintf "CURRENT-PROPOSAL DATA-FIELD %d EQUAL TO %s"
        idx
        (show_operand expected)
  | BlasterCurrentProposalDataFieldCompare (idx, op, expected) ->
      Printf.sprintf "CURRENT-PROPOSAL DATA-FIELD %d %s %s"
        idx
        (show_theorem_comparison_op op)
        (show_operand expected)
  | BlasterCurrentProposalDataFieldConstrTagIs (idx, expected) ->
      Printf.sprintf "CURRENT-PROPOSAL DATA-FIELD %d CONSTR-TAG IS %s"
        idx
        (show_operand expected)
  | BlasterCurrentProposalIndexIs expected ->
      Printf.sprintf "CURRENT-PROPOSAL-INDEX IS %s" (show_operand expected)
  | BlasterCurrentProposalIndexCompare (op, expected) ->
      Printf.sprintf "CURRENT-PROPOSAL-INDEX %s %s"
        (show_theorem_comparison_op op)
        (show_operand expected)
  | BlasterCurrentStakeCredentialIs expected ->
      Printf.sprintf "CURRENT-STAKE-CRED IS %s" (show_operand expected)
  | BlasterCurrentStakeCredentialConstrTagIs expected ->
      Printf.sprintf "CURRENT-STAKE-CRED CONSTR-TAG IS %s"
        (show_operand expected)
  | BlasterCurrentStakeCredentialKeyHashIs expected ->
      Printf.sprintf "CURRENT-STAKE-CRED KEY-HASH IS %s"
        (show_operand expected)
  | BlasterCurrentStakeCredentialScriptHashIs expected ->
      Printf.sprintf "CURRENT-STAKE-CRED SCRIPT-HASH IS %s"
        (show_operand expected)
  | BlasterCurrentStakeCredentialDataFieldEquals (idx, expected) ->
      Printf.sprintf "CURRENT-STAKE-CRED DATA-FIELD %d EQUAL TO %s"
        idx
        (show_operand expected)
  | BlasterCurrentStakeCredentialDataFieldCompare (idx, op, expected) ->
      Printf.sprintf "CURRENT-STAKE-CRED DATA-FIELD %d %s %s"
        idx
        (show_theorem_comparison_op op)
        (show_operand expected)
  | BlasterCurrentStakeCredentialDataFieldConstrTagIs (idx, expected) ->
      Printf.sprintf "CURRENT-STAKE-CRED DATA-FIELD %d CONSTR-TAG IS %s"
        idx
        (show_operand expected)
  | BlasterCurrentVoterIs expected ->
      Printf.sprintf "CURRENT-VOTER IS %s" (show_operand expected)
  | BlasterCurrentVoterConstrTagIs expected ->
      Printf.sprintf "CURRENT-VOTER CONSTR-TAG IS %s"
        (show_operand expected)
  | BlasterCurrentVoterDataFieldEquals (idx, expected) ->
      Printf.sprintf "CURRENT-VOTER DATA-FIELD %d EQUAL TO %s"
        idx
        (show_operand expected)
  | BlasterCurrentVoterDataFieldCompare (idx, op, expected) ->
      Printf.sprintf "CURRENT-VOTER DATA-FIELD %d %s %s"
        idx
        (show_theorem_comparison_op op)
        (show_operand expected)
  | BlasterCurrentVoterDataFieldConstrTagIs (idx, expected) ->
      Printf.sprintf "CURRENT-VOTER DATA-FIELD %d CONSTR-TAG IS %s"
        idx
        (show_operand expected)
  | BlasterCurrentVoterCommitteeKeyHashIs expected ->
      Printf.sprintf "CURRENT-VOTER COMMITTEE KEY-HASH IS %s"
        (show_operand expected)
  | BlasterCurrentVoterCommitteeScriptHashIs expected ->
      Printf.sprintf "CURRENT-VOTER COMMITTEE SCRIPT-HASH IS %s"
        (show_operand expected)
  | BlasterCurrentVoterDRepKeyHashIs expected ->
      Printf.sprintf "CURRENT-VOTER DREP KEY-HASH IS %s"
        (show_operand expected)
  | BlasterCurrentVoterDRepScriptHashIs expected ->
      Printf.sprintf "CURRENT-VOTER DREP SCRIPT-HASH IS %s"
        (show_operand expected)
  | BlasterCurrentVoterStakePoolKeyHashIs expected ->
      Printf.sprintf "CURRENT-VOTER STAKE-POOL KEY-HASH IS %s"
        (show_operand expected)
  | BlasterMintCurrentPolicyAssetCount expected ->
      Printf.sprintf "MINT CONTAINS CURRENT-POLICY-ID ASSET-COUNT %s"
        (show_count_expectation expected)
  | BlasterMintPolicyAssetCount (policy_id, expected) ->
      Printf.sprintf "MINT CONTAINS %s ASSET-COUNT %s"
        (show_operand policy_id)
        (show_count_expectation expected)
  | BlasterMintCurrentPolicyTotalQuantity expected ->
      Printf.sprintf "MINT CONTAINS CURRENT-POLICY-ID TOTAL-QUANTITY %s"
        (show_operand expected)
  | BlasterMintCurrentPolicyAssetTotalQuantity (asset_name, expected) ->
      Printf.sprintf
        "MINT CONTAINING ASSET CURRENT-POLICY-ID %s TOTAL-QUANTITY %s"
        (show_operand asset_name)
        (show_operand expected)
  | BlasterMintAssetTotalQuantity (policy_id, asset_name, expected) ->
      Printf.sprintf
        "MINT CONTAINING ASSET %s %s TOTAL-QUANTITY %s"
        (show_operand policy_id)
        (show_operand asset_name)
        (show_operand expected)

let show_conclusion = function
  | BlasterAcceptsImplies [] -> "SCRIPT ACCEPTS THEN TRUE"
  | BlasterAcceptsImplies predicates ->
      Printf.sprintf "SCRIPT ACCEPTS THEN %s"
        (String.concat " AND " (List.map show_predicate predicates))
  | BlasterPredicatesImplyAccepts predicates ->
      Printf.sprintf "%s THEN SCRIPT ACCEPTS"
        (String.concat " AND " (List.map show_predicate predicates))

let conclusion_direction = function
  | BlasterAcceptsImplies _ -> "accepts-implies"
  | BlasterPredicatesImplyAccepts _ -> "predicates-imply-accepts"

let conclusion_predicates = function
  | BlasterAcceptsImplies predicates
  | BlasterPredicatesImplyAccepts predicates ->
      predicates

let source_location_json loc =
  Printf.sprintf
    {|{
        "filename": %s,
        "lineStart": %d,
        "lineEnd": %d,
        "columnStart": %d,
        "columnEnd": %d
      }|}
    (json_string loc.filename)
    loc.line_start
    loc.line_end
    loc.col_start
    loc.col_end

let source_file_json filename =
  Printf.sprintf
    {|{
    "filename": %s
  }|}
    (json_string filename)

let predicate_required_purpose = function
  | BlasterCurrentDatumIs _
  | BlasterCurrentDatumConstrTagIs _
  | BlasterCurrentDatumDataFieldEquals _
  | BlasterCurrentDatumDataFieldCompare _
  | BlasterCurrentDatumDataFieldConstrTagIs _
  | BlasterCurrentSpendingUtxoIs _
  | BlasterCurrentSpendingUtxoIsInput _ ->
      Some Spending
  | BlasterCurrentPolicyIdIs _
  | BlasterMintCurrentPolicyAssetCount _
  | BlasterMintCurrentPolicyTotalQuantity _
  | BlasterMintCurrentPolicyAssetTotalQuantity _ ->
      Some Minting
  | BlasterCurrentCertificateIs _
  | BlasterCurrentCertificateConstrTagIs _
  | BlasterCurrentCertificateDataFieldEquals _
  | BlasterCurrentCertificateDataFieldCompare _
  | BlasterCurrentCertificateDataFieldConstrTagIs _
  | BlasterCurrentCertIndexIs _
  | BlasterCurrentCertIndexCompare _ ->
      Some Certifying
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
  | BlasterCurrentProposalIndexCompare _ ->
      Some Proposing
  | BlasterCurrentStakeCredentialIs _
  | BlasterCurrentStakeCredentialConstrTagIs _
  | BlasterCurrentStakeCredentialKeyHashIs _
  | BlasterCurrentStakeCredentialScriptHashIs _
  | BlasterCurrentStakeCredentialDataFieldEquals _
  | BlasterCurrentStakeCredentialDataFieldCompare _
  | BlasterCurrentStakeCredentialDataFieldConstrTagIs _ ->
      Some Rewarding
  | BlasterCurrentVoterIs _
  | BlasterCurrentVoterConstrTagIs _
  | BlasterCurrentVoterDataFieldEquals _
  | BlasterCurrentVoterDataFieldCompare _
  | BlasterCurrentVoterDataFieldConstrTagIs _
  | BlasterCurrentVoterCommitteeKeyHashIs _
  | BlasterCurrentVoterCommitteeScriptHashIs _
  | BlasterCurrentVoterDRepKeyHashIs _
  | BlasterCurrentVoterDRepScriptHashIs _
  | BlasterCurrentVoterStakePoolKeyHashIs _ ->
      Some Voting
  | BlasterTransactionSignedBy _
  | BlasterFunctionBoolIs _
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
  | BlasterInputsAtScriptHashDatumFromCount _
  | BlasterReferenceInputsAtScriptHashDatumFromCount _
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
  | BlasterMintAssetTotalQuantity _
  | BlasterMintPolicyAssetCount _
  | BlasterOutputsAtScriptHashDatumFieldEqualsCount _
  | BlasterOutputsAtScriptHashDatumFieldCompareCount _
  | BlasterOutputsAtScriptHashDatumFieldConstrTagCount _
  | BlasterOutputsAtScriptHashDatumFromCount _
  | BlasterInputsAtScriptHashDatumHashCount _
  | BlasterReferenceInputsAtScriptHashDatumHashCount _
  | BlasterOutputsAtScriptHashDatumHashCount _
  | BlasterOutputsAtAddressLovelaceAtLeastCount _
  | BlasterInputsAtAddressLovelaceAtLeastCount _
  | BlasterReferenceInputsAtAddressLovelaceAtLeastCount _
  | BlasterOutputsAtAddressCount _
  | BlasterInputsAtAddressCount _
  | BlasterReferenceInputsAtAddressCount _
  | BlasterOutputsAtAddressLovelaceTotalQuantity _
  | BlasterInputsAtAddressLovelaceTotalQuantity _
  | BlasterReferenceInputsAtAddressLovelaceTotalQuantity _
  | BlasterCurrentRedeemerConstrTagIs _
  | BlasterCurrentRedeemerDataFieldEquals _
  | BlasterCurrentRedeemerDataFieldCompare _
  | BlasterCurrentRedeemerIs _
  | BlasterCurrentRedeemerDataFieldConstrTagIs _
  | BlasterInputsAtAddressAssetCount _
  | BlasterReferenceInputsAtAddressAssetCount _
  | BlasterInputsAtAddressAssetTotalQuantity _
  | BlasterReferenceInputsAtAddressAssetTotalQuantity _
  | BlasterOutputsAtAddressAssetCount _
  | BlasterOutputsAtAddressAssetTotalQuantity _
  | BlasterInputsAtAddressDatumFieldEqualsCount _
  | BlasterReferenceInputsAtAddressDatumFieldEqualsCount _
  | BlasterInputsAtAddressDatumFieldCompareCount _
  | BlasterReferenceInputsAtAddressDatumFieldCompareCount _
  | BlasterInputsAtAddressDatumFieldConstrTagCount _
  | BlasterReferenceInputsAtAddressDatumFieldConstrTagCount _
  | BlasterInputsAtAddressDatumFromCount _
  | BlasterReferenceInputsAtAddressDatumFromCount _
  | BlasterOutputsAtAddressDatumFieldEqualsCount _
  | BlasterOutputsAtAddressDatumFieldCompareCount _
  | BlasterOutputsAtAddressDatumFieldConstrTagCount _
  | BlasterOutputsAtAddressDatumFromCount _
  | BlasterInputsAtAddressDatumHashCount _
  | BlasterReferenceInputsAtAddressDatumHashCount _
  | BlasterOutputsAtAddressDatumHashCount _ ->
      None

let validate_theorem_predicate_purposes program =
  let contract_purpose = program.identification.node.script_purpose in
  let check_predicate theorem pred =
    let theorem_purpose =
      Option.value theorem.node.theorem_purpose ~default:contract_purpose
    in
    match predicate_required_purpose pred with
    | None -> ()
    | Some required when required = theorem_purpose -> ()
    | Some required ->
        failwith
          (with_source_location theorem.loc
             (Printf.sprintf
                "Blaster theorem %s uses %s, but that predicate requires %s and theorem targets %s"
                theorem.node.theorem_name
                (show_predicate pred)
                (show_script_purpose required)
                (show_script_purpose theorem_purpose)))
  in
  let check_conclusion theorem = function
    | BlasterAcceptsImplies predicates ->
        List.iter (check_predicate theorem) predicates
    | BlasterPredicatesImplyAccepts predicates ->
        List.iter (check_predicate theorem) predicates
  in
  List.iter
    (fun theorem -> check_conclusion theorem theorem.node.conclusion)
    program.verification.node.blaster_theorems

let validate_theorem_names program =
  let seen = Hashtbl.create 16 in
  program.verification.node.blaster_theorems
  |> List.iter (fun theorem ->
       let source_name = theorem.node.theorem_name in
       let lean_name = lower_lean_name source_name in
       match Hashtbl.find_opt seen lean_name with
       | None -> Hashtbl.add seen lean_name (source_name, theorem.loc)
       | Some (previous, previous_loc) ->
           failwith
             (with_source_location theorem.loc
                (Printf.sprintf
                   "Blaster theorem %s lowers to Lean name %s, already used by theorem %s at %s; theorem names must be unique after Lean sanitization"
                   source_name
                   lean_name
                   previous
                   (show_source_location previous_loc))))

let validate_theorems program =
  validate_theorem_names program;
  validate_theorem_purposes program;
  validate_theorem_predicate_purposes program

let split_once c s =
  match String.index_opt s c with
  | None -> None
  | Some i ->
      let left = String.sub s 0 i in
      let right = String.sub s (i + 1) (String.length s - i - 1) in
      Some (left, right)

let string_has_prefix ~prefix s =
  let prefix_len = String.length prefix in
  String.length s >= prefix_len
  && String.sub s 0 prefix_len = prefix

let string_has_suffix ~suffix s =
  let suffix_len = String.length suffix in
  let len = String.length s in
  len >= suffix_len
  && String.sub s (len - suffix_len) suffix_len = suffix

let string_contains ~needle s =
  let needle_len = String.length needle in
  let len = String.length s in
  if needle_len = 0 then true
  else if needle_len > len then false
  else
    let rec loop i =
      i + needle_len <= len
      && (String.sub s i needle_len = needle || loop (i + 1))
    in
    loop 0

let lean_identifier_char = function
  | 'A' .. 'Z' | 'a' .. 'z' | '0' .. '9' | '_' | '\'' -> true
  | _ -> false

let string_contains_lean_identifier ~needle s =
  let needle_len = String.length needle in
  let len = String.length s in
  if needle_len = 0 then true
  else if needle_len > len then false
  else
    let rec loop i =
      if i + needle_len > len then
        false
      else if String.sub s i needle_len = needle then
        let before_ok =
          i = 0 || not (lean_identifier_char s.[i - 1])
        in
        let after_index = i + needle_len in
        let after_ok =
          after_index = len || not (lean_identifier_char s.[after_index])
        in
        (before_ok && after_ok) || loop (i + 1)
      else
        loop (i + 1)
    in
    loop 0

let count_substring ~needle s =
  let needle_len = String.length needle in
  let len = String.length s in
  if needle_len = 0 || needle_len > len then 0
  else
    let rec loop i acc =
      if i + needle_len > len then acc
      else if String.sub s i needle_len = needle then
        loop (i + needle_len) (acc + 1)
      else
        loop (i + 1) acc
    in
    loop 0 0

let count_lines s =
  let len = String.length s in
  if len = 0 then 0
  else
    let rec loop i acc =
      if i >= len then acc
      else
        loop (i + 1) (if s.[i] = '\n' then acc + 1 else acc)
    in
    loop 0 1

let entry_paragraph_is_unconditional_accept program =
  match program.procedure.node.paragraphs with
  | [] -> false
  | entry :: _ ->
      (match List.concat entry.node.sentences with
       | [{ node = AcceptStmt; _ }] -> true
       | _ -> false)

let txinfo_occurs_bound program target =
  let rec search_entries entries =
    match entries with
    | [] -> None
    | entry :: rest ->
        (match entry.node with
         | DataDescription desc ->
             let here =
               match desc.field_index, desc.occurs with
               | Some idx, Some (count, _) when idx = target -> Some count
               | _ -> search_entries desc.subordinates
             in
             (match here with Some _ -> here | None -> search_entries rest)
         | ConditionName _ -> search_entries rest)
  in
  let rec search_records = function
    | [] -> None
    | (_, _, entries) :: rest ->
        (match search_entries entries with
         | Some _ as found -> found
         | None -> search_records rest)
  in
  search_records program.data.node.linkage_records

let signatories_occurs_bound program =
  txinfo_occurs_bound program Cabol_common.Plutus_v3.TxInfo.signatories

let inputs_occurs_bound program =
  txinfo_occurs_bound program Cabol_common.Plutus_v3.TxInfo.inputs

let reference_inputs_occurs_bound program =
  txinfo_occurs_bound program Cabol_common.Plutus_v3.TxInfo.reference_inputs

let outputs_occurs_bound program =
  txinfo_occurs_bound program Cabol_common.Plutus_v3.TxInfo.outputs

let linkage_occurs_bound_by_name linkage_records names =
  let normalized = List.map String.uppercase_ascii names in
  let same name =
    let upper = String.uppercase_ascii name in
    List.exists
      (fun expected ->
         upper = expected
         || string_has_suffix ~suffix:("-" ^ expected) upper)
      normalized
  in
  let rec scan_entries entries =
    match entries with
    | [] -> None
    | entry :: rest ->
        (match entry.node with
         | DataDescription desc ->
             let here =
               if same desc.name then
                 match desc.occurs with
                 | Some (count, _) -> Some count
                 | None -> None
               else
                 scan_entries desc.subordinates
             in
             (match here with Some _ -> here | None -> scan_entries rest)
         | ConditionName _ -> scan_entries rest)
  in
  let rec scan_records = function
    | [] -> None
    | (_, _, entries) :: rest ->
        (match scan_entries entries with
         | Some _ as found -> found
         | None -> scan_records rest)
  in
  scan_records linkage_records

let output_value_map_bounds program =
  match
    ( linkage_occurs_bound_by_name program.data.node.linkage_records
        [ "OUTPUT-VALUE-POLICIES"; "OUTPUT-ASSET-POLICIES" ],
      linkage_occurs_bound_by_name program.data.node.linkage_records
        [ "OUTPUT-VALUE-TOKENS"; "OUTPUT-ASSET-TOKENS" ] )
  with
  | Some policy_limit, Some token_limit ->
      Some (policy_limit, token_limit)
  | _ -> None

let input_value_map_bounds program =
  match
    ( linkage_occurs_bound_by_name program.data.node.linkage_records
        [ "INPUT-VALUE-POLICIES"; "INPUT-ASSET-POLICIES" ],
      linkage_occurs_bound_by_name program.data.node.linkage_records
        [ "INPUT-VALUE-TOKENS"; "INPUT-ASSET-TOKENS" ] )
  with
  | Some policy_limit, Some token_limit ->
      Some (policy_limit, token_limit)
  | _ -> None

let mint_value_map_bounds program =
  match
    ( linkage_occurs_bound_by_name program.data.node.linkage_records
        [
          "MINT-VALUE-POLICIES";
          "MINT-ASSET-POLICIES";
          "MINTED-VALUE-POLICIES";
          "MINTED-ASSET-POLICIES";
        ],
      linkage_occurs_bound_by_name program.data.node.linkage_records
        [
          "MINT-VALUE-TOKENS";
          "MINT-ASSET-TOKENS";
          "MINTED-VALUE-TOKENS";
          "MINTED-ASSET-TOKENS";
        ] )
  with
  | Some policy_limit, Some token_limit ->
      Some (policy_limit, token_limit)
  | _ -> None

type proof_preparation_profile = {
  recursive_uplc : bool;
  recursive_list_walker : bool;
  uplc_text_bytes : int;
  uplc_text_lines : int;
  uplc_builtin_count : int;
}

let nonrecursive_proof_preparation_profile =
  {
    recursive_uplc = false;
    recursive_list_walker = false;
    uplc_text_bytes = 0;
    uplc_text_lines = 0;
    uplc_builtin_count = 0;
  }

let proof_preparation_profile_of_uplc_text uplc_text =
  let recursive_uplc =
    string_contains ~needle:"(lam x [f (lam v [x x v])])" uplc_text
    || string_contains ~needle:"[x x v]" uplc_text
  in
  let recursive_list_walker =
    recursive_uplc
    && string_contains ~needle:"builtin nullList" uplc_text
    && string_contains ~needle:"builtin headList" uplc_text
    && string_contains ~needle:"builtin tailList" uplc_text
  in
  {
    recursive_uplc;
    recursive_list_walker;
    uplc_text_bytes = String.length uplc_text;
    uplc_text_lines = count_lines uplc_text;
    uplc_builtin_count = count_substring ~needle:"builtin " uplc_text;
  }

let same_identifier a b =
  String.uppercase_ascii a = String.uppercase_ascii b

let assoc_identifier name entries =
  entries
  |> List.find_map (fun (entry_name, value) ->
       if same_identifier entry_name name then Some value else None)

let selected_utxo_refs program =
  program.environment.node.reference_inputs
  |> List.filter_map (function
       | SelectUtxo (name, ref_id) -> Some (name, ref_id)
       | SelectScript _ | SelectKeyHash _ | SelectBytes _ | SelectData _
       | SelectAddress _ | SelectReferenceInput _ -> None)

let find_selected_utxo program name =
  selected_utxo_refs program |> assoc_identifier name

let selected_script_hashes program =
  program.environment.node.reference_scripts
  |> List.filter_map (function
       | SelectScript (name, hash) -> Some (name, hash)
       | SelectKeyHash _ | SelectBytes _ | SelectData _ | SelectAddress _
       | SelectUtxo _ | SelectReferenceInput _ -> None)

let find_selected_script_hash program name =
  selected_script_hashes program |> assoc_identifier name

let selected_key_hashes program =
  program.environment.node.reference_scripts
  |> List.filter_map (function
       | SelectKeyHash (name, hash) -> Some (name, hash)
       | SelectScript _ | SelectBytes _ | SelectData _ | SelectAddress _
       | SelectUtxo _ | SelectReferenceInput _ -> None)

let find_selected_key_hash program name =
  selected_key_hashes program |> assoc_identifier name

let selected_byte_constants program =
  program.environment.node.reference_scripts
  |> List.filter_map (function
       | SelectBytes (name, kind, value) -> Some (name, kind, value)
       | SelectScript _ | SelectKeyHash _ | SelectData _ | SelectAddress _
       | SelectUtxo _ | SelectReferenceInput _ -> None)

let find_selected_byte_constant program name =
  selected_byte_constants program
  |> List.find_opt (fun (selected_name, _, _) ->
       same_identifier selected_name name)

let selected_data_constants program =
  program.environment.node.reference_scripts
  |> List.filter_map (function
       | SelectData (name, value) -> Some (name, value)
       | SelectScript _ | SelectKeyHash _ | SelectBytes _ | SelectAddress _
       | SelectUtxo _ | SelectReferenceInput _ -> None)

let find_selected_data_constant program name =
  selected_data_constants program |> assoc_identifier name

let selected_address_constants program =
  program.environment.node.reference_scripts
  |> List.filter_map (function
       | SelectAddress (name, kind, hash) -> Some (name, kind, hash)
       | SelectScript _ | SelectKeyHash _ | SelectBytes _ | SelectData _
       | SelectUtxo _ | SelectReferenceInput _ -> None)

let find_selected_address_constant program name =
  selected_address_constants program
  |> List.find_opt (fun (selected_name, _, _) ->
       same_identifier selected_name name)

let selected_reference_inputs program =
  program.environment.node.reference_inputs
  |> List.filter_map (function
       | SelectReferenceInput (name, script_hash, filters) ->
           Some (name, script_hash, filters)
       | SelectScript _ | SelectKeyHash _ | SelectBytes _ | SelectData _
       | SelectAddress _ | SelectUtxo _ -> None)

let find_selected_reference_input program name =
  selected_reference_inputs program
  |> List.find_opt (fun (selected_name, _, _) ->
       String.uppercase_ascii selected_name = String.uppercase_ascii name)

let show_select_bytes_kind = function
  | SelectPolicyId -> "POLICY-ID"
  | SelectAssetName -> "ASSET-NAME"
  | SelectDatumHash -> "DATUM-HASH"

let show_select_address_kind = function
  | SelectScriptAddress -> "ADDRESS AT SCRIPT-HASH"
  | SelectKeyAddress -> "ADDRESS AT KEY-HASH"

let selected_binding_declarations program =
  let from_selector = function
    | SelectScript (name, _) -> Some (name, "SCRIPT-HASH")
    | SelectKeyHash (name, _) -> Some (name, "KEY-HASH")
    | SelectBytes (name, kind, _) -> Some (name, show_select_bytes_kind kind)
    | SelectData (name, _) -> Some (name, "DATUM")
    | SelectAddress (name, kind, _) ->
        Some (name, show_select_address_kind kind)
    | SelectUtxo (name, _) -> Some (name, "UTXO-REFERENCE")
    | SelectReferenceInput (name, _, _) -> Some (name, "REFERENCE-INPUT")
  in
  List.filter_map from_selector program.environment.node.reference_scripts
  @ List.filter_map from_selector program.environment.node.reference_inputs

let validate_unique_selected_bindings program =
  let seen = Hashtbl.create 16 in
  selected_binding_declarations program
  |> List.iter (fun (name, kind) ->
       let key = String.uppercase_ascii name in
       match Hashtbl.find_opt seen key with
       | None -> Hashtbl.add seen key (name, kind)
       | Some (first_name, first_kind) ->
           failwith
             (Printf.sprintf
                "Blaster theorem selected binding %s is declared more than once (%s as %s, %s as %s); selected theorem operands must be unambiguous"
                key first_name first_kind name kind))

let selected_binding_lean_names name kind =
  let stem = lower_lean_name name in
  let prefixed prefix = prefix ^ stem in
  match kind with
  | "SCRIPT-HASH" ->
      [ prefixed "cabolScriptHash_"; prefixed "cabolBytes_" ]
  | "KEY-HASH" ->
      [ prefixed "cabolPubKeyHash_"; prefixed "cabolBytes_" ]
  | "POLICY-ID" -> [ prefixed "cabolBytes_" ]
  | "ASSET-NAME" ->
      [ prefixed "cabolBytes_"; prefixed "cabolTokenName_" ]
  | "DATUM-HASH" ->
      [ prefixed "cabolBytes_"; prefixed "cabolDatumHash_" ]
  | "DATUM" -> [ prefixed "cabolData_" ]
  | "ADDRESS AT SCRIPT-HASH" | "ADDRESS AT KEY-HASH" ->
      [ prefixed "cabolData_" ]
  | "UTXO-REFERENCE" -> [ prefixed "cabolUtxoRef_" ]
  | "REFERENCE-INPUT" ->
      [ prefixed "cabolReferenceInput_"; prefixed "cabolData_" ]
  | _ -> []

let validate_unique_selected_binding_lean_names program =
  let seen = Hashtbl.create 16 in
  selected_binding_declarations program
  |> List.iter (fun (name, kind) ->
       selected_binding_lean_names name kind
       |> List.iter (fun lean_name ->
            match Hashtbl.find_opt seen lean_name with
            | None -> Hashtbl.add seen lean_name (name, kind)
            | Some (first_name, _first_kind)
              when same_identifier first_name name ->
                ()
            | Some (first_name, first_kind) ->
                failwith
                  (Printf.sprintf
                     "Blaster theorem selected binding %s as %s lowers to Lean name %s, already used by selected binding %s as %s; rename one selected binding"
                     name kind lean_name first_name first_kind)))

type selected_binding_kind =
  | SelectedUtxoRef
  | SelectedReferenceInput
  | SelectedScriptHash
  | SelectedKeyHash
  | SelectedByteConstant of select_bytes_kind
  | SelectedData
  | SelectedAddress of select_address_kind

let show_selected_binding_kind = function
  | SelectedUtxoRef -> "UTXO-REFERENCE"
  | SelectedReferenceInput -> "REFERENCE-INPUT"
  | SelectedScriptHash -> "SCRIPT-HASH"
  | SelectedKeyHash -> "KEY-HASH"
  | SelectedByteConstant kind -> show_select_bytes_kind kind
  | SelectedData -> "DATUM"
  | SelectedAddress kind -> show_select_address_kind kind

let selected_binding_kind program name =
  match find_selected_utxo program name with
  | Some _ -> Some SelectedUtxoRef
  | None ->
      match find_selected_script_hash program name with
      | Some _ -> Some SelectedScriptHash
      | None ->
          match find_selected_key_hash program name with
          | Some _ -> Some SelectedKeyHash
          | None ->
              match find_selected_byte_constant program name with
              | Some (_, kind, _) -> Some (SelectedByteConstant kind)
              | None ->
                  match find_selected_data_constant program name with
                  | Some _ -> Some SelectedData
                  | None ->
                      match find_selected_address_constant program name with
                      | Some (_, kind, _) -> Some (SelectedAddress kind)
                      | None ->
                          Option.map
                            (fun _ -> SelectedReferenceInput)
                            (find_selected_reference_input program name)

let selected_binding_kind_of_operand program = function
  | OpIdentifier id -> selected_binding_kind program id
  | _ -> None

let lean_utxo_ref_literal name ref_id =
  match split_once '#' ref_id with
  | Some (tx_id, idx) ->
      let idx =
        match int_of_string_opt idx with
        | Some n -> n
        | None ->
            failwith
              (Printf.sprintf
                 "Invalid UTXO reference index for Blaster theorem %s: %s"
                 name ref_id)
      in
      Printf.sprintf
        "def %s : TxOutRef := { txOutRefId := %s, txOutRefIdx := %d }"
        ("cabolUtxoRef_" ^ lower_lean_name name)
        (lean_bytes_from_hex tx_id)
        idx
  | None ->
      failwith
        (Printf.sprintf
           "Invalid UTXO reference for Blaster theorem %s: %s" name ref_id)

let placeholder_integer_name label =
  "cabolInteger_" ^ lower_lean_name label

let placeholder_pubkey_name label =
  "cabolPubKeyHash_" ^ lower_lean_name label

let placeholder_bytes_name label =
  "cabolBytes_" ^ lower_lean_name label

let placeholder_token_name_name label =
  "cabolTokenName_" ^ lower_lean_name label

let placeholder_data_name label =
  "cabolData_" ^ lower_lean_name label

let placeholder_script_hash_name label =
  "cabolScriptHash_" ^ lower_lean_name label

let placeholder_datum_hash_name label =
  "cabolDatumHash_" ^ lower_lean_name label

let placeholder_utxo_name label =
  "cabolUtxoRef_" ^ lower_lean_name label

let placeholder_integer_operand_name operand =
  placeholder_integer_name (show_operand operand)

let placeholder_pubkey_operand_name operand =
  placeholder_pubkey_name (show_operand operand)

let placeholder_bytes_operand_name operand =
  placeholder_bytes_name (show_operand operand)

let placeholder_token_name_operand_name operand =
  placeholder_token_name_name (show_operand operand)

let placeholder_data_operand_name operand =
  placeholder_data_name (show_operand operand)

let placeholder_script_hash_operand_name operand =
  placeholder_script_hash_name (show_operand operand)

let placeholder_datum_hash_operand_name operand =
  placeholder_datum_hash_name (show_operand operand)

let placeholder_utxo_operand_name operand =
  placeholder_utxo_name (show_operand operand)

let lean_hash_function_name name =
  match String.uppercase_ascii name with
  | "SHA-256" | "SHA2-256" | "SHA_256" | "SHA2_256" | "SHA256" ->
      Some "sha2_256"
  | "SHA3-256" | "SHA3_256" -> Some "sha3_256"
  | "BLAKE2B-224" | "BLAKE2B_224" -> Some "blake2b_224"
  | "BLAKE2B-256" | "BLAKE2B_256" -> Some "blake2b_256"
  | "KECCAK-256" | "KECCAK_256" -> Some "keccak_256"
  | _ -> None

let is_serialise_data_function_name name =
  match String.uppercase_ascii name with
  | "SERIALISE-DATA" | "SERIALISE_DATA" | "SERIALIZE-DATA"
  | "SERIALIZE_DATA" ->
      true
  | _ -> false

let is_append_bytestring_function_name name =
  match String.uppercase_ascii name with
  | "APPEND-BYTESTRING" | "APPEND_BYTESTRING" | "APPEND-BYTES"
  | "APPEND_BYTES" ->
      true
  | _ -> false

let is_slice_bytestring_function_name name =
  match String.uppercase_ascii name with
  | "SLICE-BYTESTRING" | "SLICE_BYTESTRING" | "SLICE-BYTES"
  | "SLICE_BYTES" ->
      true
  | _ -> false

let is_cons_bytestring_function_name name =
  match String.uppercase_ascii name with
  | "CONS-BYTESTRING" | "CONS_BYTESTRING" | "CONS-BYTES"
  | "CONS_BYTES" ->
      true
  | _ -> false

let is_length_bytestring_function_name name =
  match String.uppercase_ascii name with
  | "LENGTH-BYTESTRING" | "LENGTH_BYTESTRING" | "LENGTH-BYTES"
  | "LENGTH_BYTES" ->
      true
  | _ -> false

let is_index_bytestring_function_name name =
  match String.uppercase_ascii name with
  | "INDEX-BYTESTRING" | "INDEX_BYTESTRING" | "INDEX-BYTES"
  | "INDEX_BYTES" ->
      true
  | _ -> false

let is_tx_valid_from_function_name name =
  match String.uppercase_ascii name with
  | "TX-VALID-FROM" | "TX_VALID_FROM" -> true
  | _ -> false

let is_tx_valid_to_function_name name =
  match String.uppercase_ascii name with
  | "TX-VALID-TO" | "TX_VALID_TO" -> true
  | _ -> false

let lean_binary_integer_function_name name =
  match String.uppercase_ascii name with
  | "ADD-INTEGER" | "ADD_INTEGER" -> Some "addInteger"
  | "SUBTRACT-INTEGER" | "SUBTRACT_INTEGER" -> Some "subtractInteger"
  | "MULTIPLY-INTEGER" | "MULTIPLY_INTEGER" -> Some "multiplyInteger"
  | "DIVIDE-INTEGER" | "DIVIDE_INTEGER" -> Some "divideInteger"
  | "QUOTIENT-INTEGER" | "QUOTIENT_INTEGER" -> Some "quotientInteger"
  | "REMAINDER-INTEGER" | "REMAINDER_INTEGER" -> Some "remainderInteger"
  | "MOD-INTEGER" | "MOD_INTEGER" -> Some "modInteger"
  | _ -> None

let binary_integer_function_returns_except name =
  match String.uppercase_ascii name with
  | "DIVIDE-INTEGER" | "DIVIDE_INTEGER"
  | "QUOTIENT-INTEGER" | "QUOTIENT_INTEGER"
  | "REMAINDER-INTEGER" | "REMAINDER_INTEGER"
  | "MOD-INTEGER" | "MOD_INTEGER" ->
      true
  | _ -> false

let is_i_data_function_name name =
  match String.uppercase_ascii name with
  | "I-DATA" | "I_DATA" -> true
  | _ -> false

let is_b_data_function_name name =
  match String.uppercase_ascii name with
  | "B-DATA" | "B_DATA" -> true
  | _ -> false

let is_list_data_function_name name =
  match String.uppercase_ascii name with
  | "LIST-DATA" | "LIST_DATA" -> true
  | _ -> false

let is_constr_data_function_name name =
  match String.uppercase_ascii name with
  | "CONSTR-DATA" | "CONSTR_DATA" -> true
  | _ -> false

let is_head_list_function_name name =
  match String.uppercase_ascii name with
  | "HEAD-LIST" | "HEAD_LIST" -> true
  | _ -> false

let is_tail_list_function_name name =
  match String.uppercase_ascii name with
  | "TAIL-LIST" | "TAIL_LIST" -> true
  | _ -> false

let is_null_list_function_name name =
  match String.uppercase_ascii name with
  | "NULL-LIST" | "NULL_LIST" -> true
  | _ -> false

let is_un_i_data_function_name name =
  match String.uppercase_ascii name with
  | "UN-I-DATA" | "UN_I_DATA" -> true
  | _ -> false

let is_un_b_data_function_name name =
  match String.uppercase_ascii name with
  | "UN-B-DATA" | "UN_B_DATA" -> true
  | _ -> false

let is_value_of_mint_asset_function_name name =
  match String.uppercase_ascii name with
  | "VALUE-OF-MINT-ASSET" | "VALUE_OF_MINT_ASSET" -> true
  | _ -> false

let is_value_of_output_asset_function_name name =
  match String.uppercase_ascii name with
  | "VALUE-OF-OUTPUT-ASSET" | "VALUE_OF_OUTPUT_ASSET" -> true
  | _ -> false

let is_value_of_input_asset_function_name name =
  match String.uppercase_ascii name with
  | "VALUE-OF-INPUT-ASSET" | "VALUE_OF_INPUT_ASSET" -> true
  | _ -> false

let is_indexed_value_asset_function_name name =
  is_value_of_output_asset_function_name name
  || is_value_of_input_asset_function_name name

let indexed_value_asset_label name =
  if is_value_of_input_asset_function_name name then "input" else "output"

let is_value_spent_of_asset_function_name name =
  match String.uppercase_ascii name with
  | "VALUE-SPENT-OF-ASSET" | "VALUE_SPENT_OF_ASSET" -> true
  | _ -> false

let is_value_paid_to_pubkey_function_name name =
  match String.uppercase_ascii name with
  | "VALUE-PAID-TO-PUBKEY" | "VALUE_PAID_TO_PUBKEY" -> true
  | _ -> false

let is_count_signatures_in_function_name name =
  match String.uppercase_ascii name with
  | "COUNT-SIGNATURES-IN" | "COUNT_SIGNATURES_IN" -> true
  | _ -> false

let rec count_signature_pairs_of_args = function
  | [] -> Some []
  | present :: signer :: rest ->
      Option.map
        (fun pairs -> (present, signer) :: pairs)
        (count_signature_pairs_of_args rest)
  | _ -> None

let is_value_asset_function_name name =
  is_value_of_mint_asset_function_name name
  || is_value_of_output_asset_function_name name
  || is_value_of_input_asset_function_name name
  || is_value_spent_of_asset_function_name name

let is_sum_input_value_at_script_function_name name =
  match String.uppercase_ascii name with
  | "SUM-INPUT-VALUE-AT-SCRIPT" | "SUM_INPUT_VALUE_AT_SCRIPT" -> true
  | _ -> false

let is_sum_output_value_at_script_function_name name =
  match String.uppercase_ascii name with
  | "SUM-OUTPUT-VALUE-AT-SCRIPT" | "SUM_OUTPUT_VALUE_AT_SCRIPT" -> true
  | _ -> false

let is_sum_value_at_script_function_name name =
  is_sum_input_value_at_script_function_name name
  || is_sum_output_value_at_script_function_name name

let is_sum_output_value_at_address_function_name name =
  match String.uppercase_ascii name with
  | "SUM-OUTPUT-VALUE-AT-ADDRESS" | "SUM_OUTPUT_VALUE_AT_ADDRESS" ->
      true
  | _ -> false

let is_sum_input_value_at_address_function_name name =
  match String.uppercase_ascii name with
  | "SUM-INPUT-VALUE-AT-ADDRESS" | "SUM_INPUT_VALUE_AT_ADDRESS" ->
      true
  | _ -> false

let is_count_tx_inputs_at_script_function_name name =
  match String.uppercase_ascii name with
  | "COUNT-TX-INPUTS-AT-SCRIPT" | "COUNT_TX_INPUTS_AT_SCRIPT" -> true
  | _ -> false

let is_count_tx_outputs_at_script_function_name name =
  match String.uppercase_ascii name with
  | "COUNT-TX-OUTPUTS-AT-SCRIPT" | "COUNT_TX_OUTPUTS_AT_SCRIPT" -> true
  | _ -> false

let is_count_tx_at_script_function_name name =
  is_count_tx_inputs_at_script_function_name name
  || is_count_tx_outputs_at_script_function_name name

let is_count_tx_outputs_at_address_lovelace_at_least_function_name name =
  match String.uppercase_ascii name with
  | "COUNT-TX-OUTPUTS-AT-ADDRESS-WITH-LOVELACE-AT-LEAST"
  | "COUNT_TX_OUTPUTS_AT_ADDRESS_WITH_LOVELACE_AT_LEAST" ->
      true
  | _ -> false

let is_count_tx_inputs_at_address_lovelace_at_least_function_name name =
  match String.uppercase_ascii name with
  | "COUNT-TX-INPUTS-AT-ADDRESS-WITH-LOVELACE-AT-LEAST"
  | "COUNT_TX_INPUTS_AT_ADDRESS_WITH_LOVELACE_AT_LEAST" ->
      true
  | _ -> false

let is_bytestring_to_integer_function_name name =
  match String.uppercase_ascii name with
  | "BYTESTRING-TO-INTEGER" | "BYTESTRING_TO_INTEGER"
  | "BYTES-TO-INTEGER" | "BYTES_TO_INTEGER" ->
      true
  | _ -> false

let is_integer_to_bytestring_function_name name =
  match String.uppercase_ascii name with
  | "INTEGER-TO-BYTESTRING" | "INTEGER_TO_BYTESTRING"
  | "INTEGER-TO-BYTES" | "INTEGER_TO_BYTES" ->
      true
  | _ -> false

let is_replicate_byte_function_name name =
  match String.uppercase_ascii name with
  | "REPLICATE-BYTE" | "REPLICATE_BYTE" -> true
  | _ -> false

let lean_binary_bitwise_bytestring_function_name name =
  match String.uppercase_ascii name with
  | "AND-BYTESTRING" | "AND_BYTESTRING" | "AND-BYTES" | "AND_BYTES" ->
      Some "andByteString"
  | "OR-BYTESTRING" | "OR_BYTESTRING" | "OR-BYTES" | "OR_BYTES" ->
      Some "orByteString"
  | "XOR-BYTESTRING" | "XOR_BYTESTRING" | "XOR-BYTES" | "XOR_BYTES" ->
      Some "xorByteString"
  | _ -> None

let is_complement_bytestring_function_name name =
  match String.uppercase_ascii name with
  | "COMPLEMENT-BYTESTRING" | "COMPLEMENT_BYTESTRING"
  | "COMPLEMENT-BYTES" | "COMPLEMENT_BYTES" ->
      true
  | _ -> false

let lean_integer_shift_bytestring_function_name name =
  match String.uppercase_ascii name with
  | "SHIFT-BYTESTRING" | "SHIFT_BYTESTRING"
  | "SHIFT-BYTES" | "SHIFT_BYTES" ->
      Some "shiftByteString"
  | "ROTATE-BYTESTRING" | "ROTATE_BYTESTRING"
  | "ROTATE-BYTES" | "ROTATE_BYTES" ->
      Some "rotateByteString"
  | _ -> None

let is_write_bit_bytestring_function_name name =
  match String.uppercase_ascii name with
  | "WRITE-BIT-BYTESTRING" | "WRITE_BIT_BYTESTRING"
  | "WRITE-BIT-BYTES" | "WRITE_BIT_BYTES" ->
      true
  | _ -> false

let is_test_bit_bytestring_function_name name =
  match String.uppercase_ascii name with
  | "TEST-BIT-BYTESTRING" | "TEST_BIT_BYTESTRING"
  | "TEST-BIT-BYTES" | "TEST_BIT_BYTES" ->
      true
  | _ -> false

let lean_bool_bytestring_function_name name =
  match String.uppercase_ascii name with
  | "EQ-BYTESTRING" | "EQ_BYTESTRING"
  | "EQUALS-BYTESTRING" | "EQUALS_BYTESTRING"
  | "EQ-BYTES" | "EQ_BYTES"
  | "EQUALS-BYTES" | "EQUALS_BYTES" ->
      Some "equalsByteString"
  | "LT-BYTESTRING" | "LT_BYTESTRING"
  | "LESS-THAN-BYTESTRING" | "LESS_THAN_BYTESTRING"
  | "LT-BYTES" | "LT_BYTES"
  | "LESS-THAN-BYTES" | "LESS_THAN_BYTES" ->
      Some "lessThanByteString"
  | "LE-BYTESTRING" | "LE_BYTESTRING"
  | "LESS-THAN-EQUALS-BYTESTRING"
  | "LESS_THAN_EQUALS_BYTESTRING"
  | "LESS-THAN-OR-EQUAL-BYTESTRING"
  | "LESS_THAN_OR_EQUAL_BYTESTRING"
  | "LESS-THAN-EQUAL-BYTESTRING"
  | "LESS_THAN_EQUAL_BYTESTRING"
  | "LE-BYTES" | "LE_BYTES"
  | "LESS-THAN-EQUALS-BYTES"
  | "LESS_THAN_EQUALS_BYTES"
  | "LESS-THAN-OR-EQUAL-BYTES"
  | "LESS_THAN_OR_EQUAL_BYTES"
  | "LESS-THAN-EQUAL-BYTES"
  | "LESS_THAN_EQUAL_BYTES" ->
      Some "lessThanEqualsByteString"
  | _ -> None

let lean_bool_integer_function_name name =
  match String.uppercase_ascii name with
  | "EQ-INTEGER" | "EQ_INTEGER"
  | "EQUALS-INTEGER" | "EQUALS_INTEGER" ->
      Some `Equals
  | "LT-INTEGER" | "LT_INTEGER"
  | "LESS-THAN-INTEGER" | "LESS_THAN_INTEGER" ->
      Some `LessThan
  | "LE-INTEGER" | "LE_INTEGER"
  | "LESS-THAN-EQUALS-INTEGER"
  | "LESS_THAN_EQUALS_INTEGER"
  | "LESS-THAN-OR-EQUAL-INTEGER"
  | "LESS_THAN_OR_EQUAL_INTEGER"
  | "LESS-THAN-EQUAL-INTEGER"
  | "LESS_THAN_EQUAL_INTEGER" ->
      Some `LessThanEquals
  | _ -> None

let lean_bool_data_function_name name =
  match String.uppercase_ascii name with
  | "EQ-DATA" | "EQ_DATA"
  | "EQUALS-DATA" | "EQUALS_DATA"
  | "DATA-EQUALS" | "DATA_EQUALS" ->
      Some "equalsData"
  | _ -> None

let lean_signature_bool_function_name name =
  match String.uppercase_ascii name with
  | "VERIFY-ED25519" | "VERIFY_ED25519"
  | "VERIFY-ED25519-SIGNATURE" | "VERIFY_ED25519_SIGNATURE" ->
      Some "PlutusCore.Crypto.Ed25519.verifyEd25519Signature"
  | "VERIFY-ECDSA-SECP256K1-SIGNATURE"
  | "VERIFY_ECDSA_SECP256K1_SIGNATURE" ->
      Some "PlutusCore.Crypto.Secp256k1.verifyEcdsaSecp256k1Signature"
  | "VERIFY-SCHNORR-SECP256K1-SIGNATURE"
  | "VERIFY_SCHNORR_SECP256K1_SIGNATURE" ->
      Some "PlutusCore.Crypto.Secp256k1.verifySchnorrSecp256k1Signature"
  | _ -> None

let is_bls_g1_uncompress_function_name name =
  match String.uppercase_ascii name with
  | "BLS12-381-G1-UNCOMPRESS" | "BLS12_381_G1_UNCOMPRESS" -> true
  | _ -> false

let is_bls_g1_compress_function_name name =
  match String.uppercase_ascii name with
  | "BLS12-381-G1-COMPRESS" | "BLS12_381_G1_COMPRESS" -> true
  | _ -> false

let is_bls_g1_hash_to_group_function_name name =
  match String.uppercase_ascii name with
  | "BLS12-381-G1-HASHTOGROUP" | "BLS12_381_G1_HASHTOGROUP" -> true
  | _ -> false

let is_bls_g1_add_function_name name =
  match String.uppercase_ascii name with
  | "BLS12-381-G1-ADD" | "BLS12_381_G1_ADD" -> true
  | _ -> false

let is_bls_g1_neg_function_name name =
  match String.uppercase_ascii name with
  | "BLS12-381-G1-NEG" | "BLS12_381_G1_NEG" -> true
  | _ -> false

let is_bls_g1_scalar_mul_function_name name =
  match String.uppercase_ascii name with
  | "BLS12-381-G1-SCALARMUL" | "BLS12_381_G1_SCALARMUL" -> true
  | _ -> false

let is_bls_g1_equal_function_name name =
  match String.uppercase_ascii name with
  | "BLS12-381-G1-EQUAL" | "BLS12_381_G1_EQUAL" -> true
  | _ -> false

let is_bls_g2_uncompress_function_name name =
  match String.uppercase_ascii name with
  | "BLS12-381-G2-UNCOMPRESS" | "BLS12_381_G2_UNCOMPRESS" -> true
  | _ -> false

let is_bls_g2_compress_function_name name =
  match String.uppercase_ascii name with
  | "BLS12-381-G2-COMPRESS" | "BLS12_381_G2_COMPRESS" -> true
  | _ -> false

let is_bls_g2_hash_to_group_function_name name =
  match String.uppercase_ascii name with
  | "BLS12-381-G2-HASHTOGROUP" | "BLS12_381_G2_HASHTOGROUP" -> true
  | _ -> false

let is_bls_g2_add_function_name name =
  match String.uppercase_ascii name with
  | "BLS12-381-G2-ADD" | "BLS12_381_G2_ADD" -> true
  | _ -> false

let is_bls_g2_neg_function_name name =
  match String.uppercase_ascii name with
  | "BLS12-381-G2-NEG" | "BLS12_381_G2_NEG" -> true
  | _ -> false

let is_bls_g2_scalar_mul_function_name name =
  match String.uppercase_ascii name with
  | "BLS12-381-G2-SCALARMUL" | "BLS12_381_G2_SCALARMUL" -> true
  | _ -> false

let is_bls_g2_equal_function_name name =
  match String.uppercase_ascii name with
  | "BLS12-381-G2-EQUAL" | "BLS12_381_G2_EQUAL" -> true
  | _ -> false

let is_bls_miller_loop_function_name name =
  match String.uppercase_ascii name with
  | "BLS12-381-MILLERLOOP" | "BLS12_381_MILLERLOOP" -> true
  | _ -> false

let is_bls_mul_ml_result_function_name name =
  match String.uppercase_ascii name with
  | "BLS12-381-MULMLRESULT" | "BLS12_381_MULMLRESULT" -> true
  | _ -> false

let is_bls_final_verify_function_name name =
  match String.uppercase_ascii name with
  | "BLS12-381-FINALVERIFY" | "BLS12_381_FINALVERIFY" -> true
  | _ -> false

let is_bls_bool_function_name name =
  is_bls_g1_equal_function_name name
  || is_bls_g2_equal_function_name name
  || is_bls_final_verify_function_name name

let is_data_constr_tag_function_name name =
  match String.uppercase_ascii name with
  | "DATA-CONSTR-TAG" | "DATA_CONSTR_TAG" -> true
  | _ -> false

let is_data_constr_field_data_function_name name =
  match String.uppercase_ascii name with
  | "DATA-CONSTR-FIELD-DATA" | "DATA_CONSTR_FIELD_DATA" -> true
  | _ -> false

let is_data_constr_field_int_function_name name =
  match String.uppercase_ascii name with
  | "DATA-CONSTR-FIELD-INT" | "DATA_CONSTR_FIELD_INT" -> true
  | _ -> false

let is_data_constr_field_bytes_function_name name =
  match String.uppercase_ascii name with
  | "DATA-CONSTR-FIELD-BYTES" | "DATA_CONSTR_FIELD_BYTES" -> true
  | _ -> false

let show_blaster_parameter_kind = function
  | BlasterParameterPubKeyHash -> "PUBKEY-HASH"
  | BlasterParameterBytes -> "BYTESTRING"
  | BlasterParameterTokenName -> "TOKEN-NAME"
  | BlasterParameterInteger -> "INTEGER"
  | BlasterParameterData -> "DATA"
  | BlasterParameterAddress -> "ADDRESS"
  | BlasterParameterScriptHash -> "SCRIPT-HASH"
  | BlasterParameterDatumHash -> "DATUM-HASH"
  | BlasterParameterTxOutRef -> "UTXO-REFERENCE"

let lean_type_of_blaster_parameter_kind = function
  | BlasterParameterPubKeyHash -> "PubKeyHash"
  | BlasterParameterBytes -> "CurrencySymbol"
  | BlasterParameterTokenName -> "TokenName"
  | BlasterParameterInteger -> "Integer"
  | BlasterParameterData -> "Data"
  | BlasterParameterAddress -> "Data"
  | BlasterParameterScriptHash -> "ScriptHash"
  | BlasterParameterDatumHash -> "DatumHash"
  | BlasterParameterTxOutRef -> "TxOutRef"

let external_parameter_placeholder_name parameter =
  let operand = OpIdentifier parameter.blaster_parameter_name in
  match parameter.blaster_parameter_kind with
  | BlasterParameterPubKeyHash -> placeholder_pubkey_operand_name operand
  | BlasterParameterBytes -> placeholder_bytes_operand_name operand
  | BlasterParameterTokenName -> placeholder_token_name_operand_name operand
  | BlasterParameterInteger -> placeholder_integer_operand_name operand
  | BlasterParameterData -> placeholder_data_operand_name operand
  | BlasterParameterAddress -> placeholder_data_operand_name operand
  | BlasterParameterScriptHash -> placeholder_script_hash_operand_name operand
  | BlasterParameterDatumHash -> placeholder_datum_hash_operand_name operand
  | BlasterParameterTxOutRef -> placeholder_utxo_operand_name operand

let blaster_theorem_parameters program =
  program.verification.node.blaster_theorems
  |> List.concat_map (fun theorem -> theorem.node.theorem_parameters)

let external_parameter_kind_of_operand program = function
  | OpIdentifier id ->
      blaster_theorem_parameters program
      |> List.find_map (fun parameter ->
           if String.uppercase_ascii parameter.blaster_parameter_name =
              String.uppercase_ascii id then
             Some parameter.blaster_parameter_kind
           else
             None)
  | _ -> None

let external_parameter_kind_of_theorem theorem = function
  | OpIdentifier id ->
      theorem.theorem_parameters
      |> List.find_map (fun parameter ->
           if String.uppercase_ascii parameter.blaster_parameter_name =
              String.uppercase_ascii id then
             Some parameter.blaster_parameter_kind
           else
             None)
  | _ -> None

let fail_external_parameter_type ~operand ~expected actual =
  failwith
    (Printf.sprintf
       "Blaster theorem parameter %s is declared USAGE %s, but is used as %s"
       (show_operand operand)
       (show_blaster_parameter_kind actual)
       expected)

let lean_integer_operand operand =
  match operand with
  | OpInteger n -> string_of_int n
  | _ -> placeholder_integer_operand_name operand ^ " ctx"

let lean_bytes_operand operand =
  match operand with
  | OpLiteral s -> lean_string s
  | OpIdentifier _ when current_policy_id_operand operand ->
      Printf.sprintf
        "(match ownCurrencySymbol ctx with | some cs => cs | none => %s)"
        (lean_string "")
  | OpInteger _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem operand %s is used as bytes, but integer literals are not bytes"
           (show_operand operand))
  | _ -> placeholder_bytes_operand_name operand ^ " ctx"

let lean_raw_bytes_operand operand =
  match operand with
  | OpLiteral s -> lean_string s
  | OpInteger _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem operand %s is used as bytes, but integer literals are not bytes"
           (show_operand operand))
  | _ -> Printf.sprintf "(%s ctx).data" (placeholder_bytes_operand_name operand)

let lean_token_name_operand operand =
  match operand with
  | OpLiteral s -> lean_string s
  | OpInteger _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem operand %s is used as TokenName, but integer literals are not token names"
           (show_operand operand))
  | _ -> placeholder_token_name_operand_name operand ^ " ctx"

let is_empty_literal_operand = function
  | OpLiteral "" -> true
  | _ -> false

let lean_data_operand operand =
  match operand with
  | OpLiteral s -> "Data.B " ^ lean_string s
  | OpInteger n -> "Data.I " ^ string_of_int n
  | _ -> placeholder_data_operand_name operand ^ " ctx"

let lean_contextual_function_body expr =
  if string_contains ~needle:"ctx" expr then expr
  else "let _ctx := ctx\n  " ^ expr

let lean_data_constr_field_data_expr name args =
  match is_data_constr_field_data_function_name name, args with
  | true, [data_arg; OpInteger index] when index >= 0 ->
      Printf.sprintf "cabolDataConstrFieldData (%s) %d"
        (lean_data_operand data_arg)
        index
  | true, [_; OpInteger _] ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s field index must be non-negative when used as a Data theorem operand"
           name)
  | true, [_; _] ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s field index must be a non-negative integer literal when used as a Data theorem operand"
           name)
  | true, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 2 arguments when used as a Data theorem operand"
           name)
  | false, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s is not yet supported by Blaster theorem lowering"
           name)

let lean_data_constr_field_bytes_expr name args =
  match is_data_constr_field_bytes_function_name name, args with
  | true, [data_arg; OpInteger index] when index >= 0 ->
      Printf.sprintf "cabolDataConstrFieldBytes (%s) %d"
        (lean_data_operand data_arg)
        index
  | true, [_; OpInteger _] ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s field index must be non-negative when used as a byte-string theorem operand"
           name)
  | true, [_; _] ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s field index must be a non-negative integer literal when used as a byte-string theorem operand"
           name)
  | true, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 2 arguments when used as a byte-string theorem operand"
           name)
  | false, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s is not yet supported by Blaster theorem lowering"
           name)

let lean_bls_bind2 left_expr right_expr result_expr =
  Printf.sprintf
    "(match %s with\n   | Except.ok left =>\n     match %s with\n     | Except.ok right => Except.ok (%s)\n     | Except.error err => Except.error err\n   | Except.error err => Except.error err)"
    left_expr
    right_expr
    result_expr

let rec lean_byte_function_expr name args =
  if is_bls_g1_compress_function_name name then begin
    match args with
    | [arg] ->
        Printf.sprintf
          "(match %s with\n   | Except.ok value => PlutusCore.Crypto.BLS12_381.G1.bls12_381_G1_compress value\n   | Except.error _ => \"\")"
          (lean_bls_g1_except_expr arg)
    | _ ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects 1 argument when used as a byte-string theorem operand"
             name)
  end else if is_bls_g2_compress_function_name name then begin
    match args with
    | [arg] ->
        Printf.sprintf
          "(match %s with\n   | Except.ok value => PlutusCore.Crypto.BLS12_381.G2.bls12_381_G2_compress value\n   | Except.error _ => \"\")"
          (lean_bls_g2_except_expr arg)
    | _ ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects 1 argument when used as a byte-string theorem operand"
             name)
  end else
    match (lean_hash_function_name name,
           is_serialise_data_function_name name,
           is_append_bytestring_function_name name,
           is_slice_bytestring_function_name name,
           is_data_constr_field_bytes_function_name name,
           is_integer_to_bytestring_function_name name,
           is_cons_bytestring_function_name name,
           is_replicate_byte_function_name name,
           lean_binary_bitwise_bytestring_function_name name,
           is_complement_bytestring_function_name name,
           lean_integer_shift_bytestring_function_name name,
           is_write_bit_bytestring_function_name name,
           is_un_b_data_function_name name,
           args) with
  | Some lean_name, _, _, _, _, _, _, _, _, _, _, _, _, [arg] ->
      Printf.sprintf "%s (%s)" lean_name (lean_bytes_operand arg)
  | Some _, _, _, _, _, _, _, _, _, _, _, _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 1 argument when used as a byte-string theorem operand"
           name)
  | None, true, _, _, _, _, _, _, _, _, _, _, _, [arg] ->
      Printf.sprintf "cabolSerialiseData (%s)" (lean_data_operand arg)
  | None, true, _, _, _, _, _, _, _, _, _, _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 1 argument when used as a byte-string theorem operand"
           name)
  | None, false, true, _, _, _, _, _, _, _, _, _, _, [left; right] ->
      Printf.sprintf "appendByteString (%s) (%s)"
        (lean_bytes_operand left)
        (lean_bytes_operand right)
  | None, false, true, _, _, _, _, _, _, _, _, _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 2 arguments when used as a byte-string theorem operand"
           name)
  | None, false, false, true, _, _, _, _, _, _, _, _,
    _, [start; length; bytes_arg] ->
      Printf.sprintf "sliceByteString (%s) (%s) (%s)"
        (lean_integer_operand start)
        (lean_integer_operand length)
        (lean_bytes_operand bytes_arg)
  | None, false, false, true, _, _, _, _, _, _, _, _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 3 arguments when used as a byte-string theorem operand"
           name)
  | None, false, false, false, true, _, _, _, _, _, _, _, _, _ ->
      lean_data_constr_field_bytes_expr name args
  | None, false, false, false, false, true, _, _, _, _, _, _,
    _, [OpBool endian; size; value] ->
      Printf.sprintf
        "(match integerToByteString %s (%s) (%s) with\n   | .ok value => value\n   | .error _ => \"\")"
        (if endian then "true" else "false")
        (lean_integer_operand size)
        (lean_integer_operand value)
  | None, false, false, false, false, true, _, _, _, _, _, _, _, [_; _; _] ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s endianness argument must be TRUE or FALSE when used as a byte-string theorem operand"
           name)
  | None, false, false, false, false, true, _, _, _, _, _, _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 3 arguments when used as a byte-string theorem operand"
           name)
  | None, false, false, false, false, false, true, _, _, _, _, _,
    _, [byte; bytes_arg] ->
      Printf.sprintf
        "(match consByteStringV2 (%s) (%s) with\n   | .ok value => value\n   | .error _ => \"\")"
        (lean_integer_operand byte)
        (lean_bytes_operand bytes_arg)
  | None, false, false, false, false, false, true, _, _, _, _, _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 2 arguments when used as a byte-string theorem operand"
           name)
  | None, false, false, false, false, false, false, true, _, _, _, _,
    _, [length; byte] ->
      Printf.sprintf
        "(match replicateByte (%s) (%s) with\n   | .ok value => value\n   | .error _ => \"\")"
        (lean_integer_operand length)
        (lean_integer_operand byte)
  | None, false, false, false, false, false, false, true, _, _, _, _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 2 arguments when used as a byte-string theorem operand"
           name)
  | None, false, false, false, false, false, false, false,
    Some lean_name, _, _, _, _, [OpBool extend; left; right] ->
      Printf.sprintf "%s %s (%s) (%s)"
        lean_name
        (if extend then "true" else "false")
        (lean_raw_bytes_operand left)
        (lean_raw_bytes_operand right)
  | None, false, false, false, false, false, false, false,
    Some _, _, _, _, _, [_; _; _] ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s extension argument must be TRUE or FALSE when used as a byte-string theorem operand"
           name)
  | None, false, false, false, false, false, false, false,
    Some _, _, _, _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 3 arguments when used as a byte-string theorem operand"
           name)
  | None, false, false, false, false, false, false, false,
    None, true, _, _, _, [bytes_arg] ->
      Printf.sprintf "complementByteString (%s)"
        (lean_raw_bytes_operand bytes_arg)
  | None, false, false, false, false, false, false, false,
    None, true, _, _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 1 argument when used as a byte-string theorem operand"
           name)
  | None, false, false, false, false, false, false, false,
    None, false, Some lean_name, _, _, [bytes_arg; amount] ->
      Printf.sprintf "%s (%s) (%s)"
        lean_name
        (lean_raw_bytes_operand bytes_arg)
        (lean_integer_operand amount)
  | None, false, false, false, false, false, false, false,
    None, false, Some _, _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 2 arguments when used as a byte-string theorem operand"
           name)
  | None, false, false, false, false, false, false, false,
    None, false, None, true, _, [bytes_arg; index; OpBool value] ->
      Printf.sprintf
        "(match writeBits (%s) [%s] %s with\n   | .ok value => value\n   | .error _ => \"\")"
        (lean_raw_bytes_operand bytes_arg)
        (lean_integer_operand index)
        (if value then "true" else "false")
  | None, false, false, false, false, false, false, false,
    None, false, None, true, _, [_; _; _] ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s value argument must be TRUE or FALSE when used as a byte-string theorem operand"
           name)
  | None, false, false, false, false, false, false, false,
    None, false, None, true, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 3 arguments when used as a byte-string theorem operand"
           name)
  | None, false, false, false, false, false, false, false,
    None, false, None, false, true, [arg] ->
      Printf.sprintf "cabolUnBData (%s)" (lean_data_operand arg)
  | None, false, false, false, false, false, false, false,
    None, false, None, false, true, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 1 argument when used as a byte-string theorem operand"
           name)
  | None, false, false, false, false, false, false, false,
    None, false, None, false, false, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s is not yet supported by Blaster theorem lowering"
           name)

and lean_bls_g1_except_expr operand =
  match operand with
  | OpFunctionCall (name, [bytes_arg])
    when is_bls_g1_uncompress_function_name name ->
      Printf.sprintf
        "PlutusCore.Crypto.BLS12_381.G1.bls12_381_G1_uncompress (%s)"
        (lean_bytes_operand bytes_arg)
  | OpFunctionCall (name, [message; dst])
    when is_bls_g1_hash_to_group_function_name name ->
      Printf.sprintf
        "PlutusCore.Crypto.BLS12_381.G1.bls12_381_G1_hashToGroup (%s) (%s)"
        (lean_bytes_operand message)
        (lean_bytes_operand dst)
  | OpFunctionCall (name, [left; right])
    when is_bls_g1_add_function_name name ->
      lean_bls_bind2
        (lean_bls_g1_except_expr left)
        (lean_bls_g1_except_expr right)
        "PlutusCore.Crypto.BLS12_381.G1.bls12_381_G1_add left right"
  | OpFunctionCall (name, [arg])
    when is_bls_g1_neg_function_name name ->
      Printf.sprintf
        "(match %s with\n   | Except.ok value => Except.ok (PlutusCore.Crypto.BLS12_381.G1.bls12_381_G1_neg value)\n   | Except.error err => Except.error err)"
        (lean_bls_g1_except_expr arg)
  | OpFunctionCall (name, [scalar; point])
    when is_bls_g1_scalar_mul_function_name name ->
      Printf.sprintf
        "(match %s with\n   | Except.ok value => Except.ok (PlutusCore.Crypto.BLS12_381.G1.bls12_381_G1_scalarMul (%s) value)\n   | Except.error err => Except.error err)"
        (lean_bls_g1_except_expr point)
        (lean_integer_operand scalar)
  | OpFunctionCall (name, _) ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s is not supported as a BLS12-381 G1 theorem operand"
           name)
  | _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem operand %s is used as a BLS12-381 G1 theorem operand, but only BLS12-381 G1 FUNCTION calls are supported"
           (show_operand operand))

and lean_bls_g2_except_expr operand =
  match operand with
  | OpFunctionCall (name, [bytes_arg])
    when is_bls_g2_uncompress_function_name name ->
      Printf.sprintf
        "PlutusCore.Crypto.BLS12_381.G2.bls12_381_G2_uncompress (%s)"
        (lean_bytes_operand bytes_arg)
  | OpFunctionCall (name, [message; dst])
    when is_bls_g2_hash_to_group_function_name name ->
      Printf.sprintf
        "PlutusCore.Crypto.BLS12_381.G2.bls12_381_G2_hashToGroup (%s) (%s)"
        (lean_bytes_operand message)
        (lean_bytes_operand dst)
  | OpFunctionCall (name, [left; right])
    when is_bls_g2_add_function_name name ->
      lean_bls_bind2
        (lean_bls_g2_except_expr left)
        (lean_bls_g2_except_expr right)
        "PlutusCore.Crypto.BLS12_381.G2.bls12_381_G2_add left right"
  | OpFunctionCall (name, [arg])
    when is_bls_g2_neg_function_name name ->
      Printf.sprintf
        "(match %s with\n   | Except.ok value => Except.ok (PlutusCore.Crypto.BLS12_381.G2.bls12_381_G2_neg value)\n   | Except.error err => Except.error err)"
        (lean_bls_g2_except_expr arg)
  | OpFunctionCall (name, [scalar; point])
    when is_bls_g2_scalar_mul_function_name name ->
      Printf.sprintf
        "(match %s with\n   | Except.ok value => Except.ok (PlutusCore.Crypto.BLS12_381.G2.bls12_381_G2_scalarMul (%s) value)\n   | Except.error err => Except.error err)"
        (lean_bls_g2_except_expr point)
        (lean_integer_operand scalar)
  | OpFunctionCall (name, _) ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s is not supported as a BLS12-381 G2 theorem operand"
           name)
  | _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem operand %s is used as a BLS12-381 G2 theorem operand, but only BLS12-381 G2 FUNCTION calls are supported"
           (show_operand operand))

and lean_bls_ml_except_expr operand =
  match operand with
  | OpFunctionCall (name, [g1; g2])
    when is_bls_miller_loop_function_name name ->
      lean_bls_bind2
        (lean_bls_g1_except_expr g1)
        (lean_bls_g2_except_expr g2)
        "PlutusCore.Crypto.BLS12_381.Pairing.bls12_381_millerLoop left right"
  | OpFunctionCall (name, [left; right])
    when is_bls_mul_ml_result_function_name name ->
      lean_bls_bind2
        (lean_bls_ml_except_expr left)
        (lean_bls_ml_except_expr right)
        "PlutusCore.Crypto.BLS12_381.Pairing.bls12_381_mulMlResult left right"
  | OpFunctionCall (name, _) ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s is not supported as a BLS12-381 Miller-loop theorem operand"
           name)
  | _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem operand %s is used as a BLS12-381 Miller-loop theorem operand, but only BLS12-381 pairing FUNCTION calls are supported"
           (show_operand operand))

let lean_bls_bool_except_expr name args =
  if is_bls_g1_equal_function_name name then begin
    match args with
    | [left; right] ->
        lean_bls_bind2
          (lean_bls_g1_except_expr left)
          (lean_bls_g1_except_expr right)
          "PlutusCore.Crypto.BLS12_381.G1.bls12_381_G1_equal left right"
    | _ ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects 2 arguments when used as a boolean theorem predicate"
             name)
  end else if is_bls_g2_equal_function_name name then begin
    match args with
    | [left; right] ->
        lean_bls_bind2
          (lean_bls_g2_except_expr left)
          (lean_bls_g2_except_expr right)
          "PlutusCore.Crypto.BLS12_381.G2.bls12_381_G2_equal left right"
    | _ ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects 2 arguments when used as a boolean theorem predicate"
             name)
  end else if is_bls_final_verify_function_name name then begin
    match args with
    | [left; right] ->
        lean_bls_bind2
          (lean_bls_ml_except_expr left)
          (lean_bls_ml_except_expr right)
          "PlutusCore.Crypto.BLS12_381.Pairing.bls12_381_finalVerify left right"
    | _ ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects 2 arguments when used as a boolean theorem predicate"
             name)
  end else
    failwith
      (Printf.sprintf
         "Blaster theorem FUNCTION %s is not yet supported as a boolean theorem predicate"
         name)

let lean_bool_function_prop_expr name args expected =
  if is_null_list_function_name name then
    match args with
    | [arg] ->
        let bool_expr =
          Printf.sprintf "cabolDataListNull (%s)" (lean_data_operand arg)
        in
        if expected then Printf.sprintf "cabolBoolHolds (%s)" bool_expr
        else Printf.sprintf "if %s then False else True" bool_expr
    | _ ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects 1 argument when used as a boolean theorem predicate"
             name)
  else
  match (is_test_bit_bytestring_function_name name,
         lean_bool_bytestring_function_name name,
         lean_bool_integer_function_name name,
         lean_bool_data_function_name name,
         lean_signature_bool_function_name name,
         is_bls_bool_function_name name,
         args) with
  | true, _, _, _, _, _, [bytes_arg; index] ->
      let bit_expr =
        Printf.sprintf "PlutusCore.Bitwise.readBit (%s) (%s)"
        (lean_raw_bytes_operand bytes_arg)
        (lean_integer_operand index)
      in
      if expected then
        Printf.sprintf
          "(match %s with\n   | .ok value => cabolBoolHolds value\n   | .error _ => False)"
          bit_expr
      else
        Printf.sprintf
          "(match %s with\n   | .ok value => if value then False else True\n   | .error _ => False)"
          bit_expr
  | true, _, _, _, _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 2 arguments when used as a boolean theorem predicate"
           name)
  | false, Some lean_name, _, _, _, _, [left; right] ->
      let bool_expr =
        Printf.sprintf "%s (%s) (%s)"
          lean_name
          (lean_bytes_operand left)
          (lean_bytes_operand right)
      in
      if expected then Printf.sprintf "cabolBoolHolds (%s)" bool_expr
      else Printf.sprintf "if %s then False else True" bool_expr
  | false, Some _, _, _, _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 2 arguments when used as a boolean theorem predicate"
           name)
  | false, None, Some `Equals, _, _, _, [left; right] ->
      let bool_expr =
        Printf.sprintf "cabolIntegerEquals (%s) (%s)"
          (lean_integer_operand left)
          (lean_integer_operand right)
      in
      if expected then bool_expr else Printf.sprintf "Not (%s)" bool_expr
  | false, None, Some `LessThan, _, _, _, [left; right] ->
      let bool_expr =
        Printf.sprintf "PlutusCore.Integer.lessThanInteger (%s) (%s)"
          (lean_integer_operand left)
          (lean_integer_operand right)
      in
      if expected then Printf.sprintf "cabolBoolHolds (%s)" bool_expr
      else Printf.sprintf "if %s then False else True" bool_expr
  | false, None, Some `LessThanEquals, _, _, _, [left; right] ->
      let bool_expr =
        Printf.sprintf "PlutusCore.Integer.lessThanEqualsInteger (%s) (%s)"
          (lean_integer_operand left)
          (lean_integer_operand right)
      in
      if expected then Printf.sprintf "cabolBoolHolds (%s)" bool_expr
      else Printf.sprintf "if %s then False else True" bool_expr
  | false, None, Some _, _, _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 2 arguments when used as a boolean theorem predicate"
           name)
  | false, None, None, Some lean_name, _, _, [left; right] ->
      let bool_expr =
        Printf.sprintf "%s (%s) (%s)"
          lean_name
          (lean_data_operand left)
          (lean_data_operand right)
      in
      if expected then Printf.sprintf "cabolBoolHolds (%s)" bool_expr
      else Printf.sprintf "if %s then False else True" bool_expr
  | false, None, None, Some _, _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 2 arguments when used as a boolean theorem predicate"
           name)
  | false, None, None, None, Some lean_name, _, [public_key; message; signature] ->
      let signature_expr =
        Printf.sprintf "%s (%s) (%s) (%s)"
          lean_name
          (lean_bytes_operand public_key)
          (lean_bytes_operand message)
          (lean_bytes_operand signature)
      in
      if expected then
        Printf.sprintf
          "(match %s with\n   | .ok value => cabolBoolHolds value\n   | .error _ => False)"
          signature_expr
      else
        Printf.sprintf
          "(match %s with\n   | .ok value => if value then False else True\n   | .error _ => False)"
          signature_expr
  | false, None, None, None, Some _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 3 arguments when used as a boolean theorem predicate"
           name)
  | false, None, None, None, None, true, _ ->
      let bls_expr = lean_bls_bool_except_expr name args in
      if expected then
        Printf.sprintf
          "(match %s with\n   | Except.ok value => cabolBoolHolds value\n   | Except.error _ => False)"
          bls_expr
      else
        Printf.sprintf
          "(match %s with\n   | Except.ok value => if value then False else True\n   | Except.error _ => False)"
          bls_expr
  | false, None, None, None, None, false, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s is not yet supported as a boolean theorem predicate"
           name)

let lean_selected_address_data kind hash =
  let credential_tag =
    match kind with
    | SelectKeyAddress -> 0
    | SelectScriptAddress -> 1
  in
  Printf.sprintf
    "Data.Constr 0 [Data.Constr %d [Data.B %s], Data.Constr 1 []]"
    credential_tag
    (lean_bytes_from_hex hash)

let selected_utxo_operand_name program = function
  | OpIdentifier id when Option.is_some (find_selected_utxo program id) ->
      Some ("cabolUtxoRef_" ^ lower_lean_name id)
  | _ -> None

let selected_script_hash_operand_name program = function
  | OpIdentifier id when Option.is_some (find_selected_script_hash program id) ->
      Some ("cabolScriptHash_" ^ lower_lean_name id)
  | _ -> None

let selected_key_hash_operand_name program = function
  | OpIdentifier id when Option.is_some (find_selected_key_hash program id) ->
      Some (placeholder_pubkey_name id)
  | _ -> None

let selected_byte_constant_operand_name program = function
  | OpIdentifier id
    when Option.is_some (find_selected_byte_constant program id) ->
      Some ("cabolBytes_" ^ lower_lean_name id)
  | _ -> None

let selected_asset_name_operand_name program = function
  | OpIdentifier id ->
      (match find_selected_byte_constant program id with
       | Some (_, SelectAssetName, _) ->
           Some ("cabolTokenName_" ^ lower_lean_name id)
       | _ -> None)
  | _ -> None

let selected_datum_hash_operand_name program = function
  | OpIdentifier id ->
      (match find_selected_byte_constant program id with
       | Some (_, SelectDatumHash, _) ->
           Some ("cabolDatumHash_" ^ lower_lean_name id)
       | _ -> None)
  | _ -> None

let lean_pubkey_operand operand =
  match operand with
  | OpLiteral s -> lean_string s
  | OpInteger _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem operand %s is used as PubKeyHash, but integer literals are not public key hashes"
           (show_operand operand))
  | _ -> placeholder_pubkey_operand_name operand ^ " ctx"

let lean_script_hash_operand program operand =
  match operand with
  | OpLiteral s -> lean_string s
  | OpInteger _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem operand %s is used as ScriptHash, but integer literals are not bytes"
           (show_operand operand))
  | _ ->
      (match selected_script_hash_operand_name program operand with
       | Some name -> name
       | None -> "(" ^ placeholder_script_hash_operand_name operand ^ " ctx)")

let lean_datum_hash_operand program operand =
  match operand with
  | OpLiteral s -> lean_string s
  | OpInteger _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem operand %s is used as DatumHash, but integer literals are not datum hashes"
           (show_operand operand))
  | _ ->
      (match selected_datum_hash_operand_name program operand with
       | Some name -> name
       | None -> placeholder_datum_hash_operand_name operand ^ " ctx")

let lean_utxo_operand program operand =
  match selected_utxo_operand_name program operand with
  | Some name -> name
  | None -> "(" ^ placeholder_utxo_operand_name operand ^ " ctx)"

let lean_integer_function_expr program name args =
  if is_indexed_value_asset_function_name name then begin
    match args with
    | [OpInteger index; policy_id; asset_name] when index >= 0 ->
        let policy_expr = lean_bytes_operand policy_id in
        let name_expr = lean_token_name_operand asset_name in
        if is_value_of_input_asset_function_name name then
          Printf.sprintf
            "(match ctx.scriptContextTxInfo.txInfoInputs[%d]? with\n   | some input => cabolAssetQuantityInValue (%s) (%s) input.txInInfoResolved.txOutValue\n   | none => 0)"
            index policy_expr name_expr
        else
          Printf.sprintf
            "(match ctx.scriptContextTxInfo.txInfoOutputs[%d]? with\n   | some output => cabolAssetQuantityInValue (%s) (%s) output.txOutValue\n   | none => 0)"
            index policy_expr name_expr
    | [OpInteger _; _; _] ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s %s index must be non-negative when used as an integer theorem operand"
             name (indexed_value_asset_label name))
    | [_; _; _] ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s %s index must be a non-negative integer literal when used as an integer theorem operand"
             name (indexed_value_asset_label name))
    | _ ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects 3 arguments when used as an integer theorem operand"
             name)
  end else if is_value_of_mint_asset_function_name name then begin
    match args with
    | [policy_id; asset_name] ->
        Printf.sprintf
          "cabolAssetQuantityInValue (%s) (%s) ctx.scriptContextTxInfo.txInfoMint"
          (lean_bytes_operand policy_id)
          (lean_token_name_operand asset_name)
    | _ ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects 2 arguments when used as an integer theorem operand"
             name)
  end else if is_value_spent_of_asset_function_name name then begin
    match args with
    | [policy_id; asset_name] ->
        Printf.sprintf
          "cabolInputsAssetTotalQuantity (%s) (%s) ctx.scriptContextTxInfo.txInfoInputs"
          (lean_bytes_operand policy_id)
          (lean_token_name_operand asset_name)
    | _ ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects 2 arguments when used as an integer theorem operand"
             name)
  end else if is_value_paid_to_pubkey_function_name name then begin
    match args with
    | [pubkey_hash; policy_id; asset_name] ->
        Printf.sprintf
          "cabolOutputsAtPubKeyAssetTotalQuantity (%s) (%s) (%s) ctx.scriptContextTxInfo.txInfoOutputs"
          (lean_pubkey_operand pubkey_hash)
          (lean_bytes_operand policy_id)
          (lean_token_name_operand asset_name)
    | _ ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects 3 arguments when used as an integer theorem operand"
             name)
  end else if is_count_signatures_in_function_name name then begin
    match count_signature_pairs_of_args args with
    | Some (_ :: _ as pairs) ->
        let pair_exprs =
          pairs
          |> List.map (fun (present, signer) ->
               Printf.sprintf "(%s, %s)"
                 (lean_integer_operand present)
                 (lean_pubkey_operand signer))
          |> String.concat ", "
        in
        Printf.sprintf
          "cabolCountSignaturesIn [%s] ctx.scriptContextTxInfo"
          pair_exprs
    | Some [] ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects at least one present-flag/signer pair when used as an integer theorem operand"
             name)
    | None ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects an even number of arguments when used as an integer theorem operand"
             name)
  end else if is_count_tx_at_script_function_name name then begin
    match args with
    | [script_hash] ->
        let helper, list_expr =
          if is_count_tx_inputs_at_script_function_name name then
            match inputs_occurs_bound program with
            | Some limit ->
                (Printf.sprintf "cabolInputsAtScriptHashCountBounded %d"
                   limit,
                 "ctx.scriptContextTxInfo.txInfoInputs")
            | None ->
                ("cabolInputsAtScriptHashCount",
                 "ctx.scriptContextTxInfo.txInfoInputs")
          else
            match outputs_occurs_bound program with
            | Some limit ->
                (Printf.sprintf "cabolOutputsAtScriptHashCountBounded %d"
                   limit,
                 "ctx.scriptContextTxInfo.txInfoOutputs")
            | None ->
                ("cabolOutputsAtScriptHashCount",
                 "ctx.scriptContextTxInfo.txInfoOutputs")
        in
        Printf.sprintf "%s %s %s"
          helper
          (lean_script_hash_operand program script_hash)
          list_expr
    | _ ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects 1 argument when used as an integer theorem operand"
             name)
  end else if is_sum_value_at_script_function_name name then begin
    match args with
    | [script_hash; policy_id; asset_name] ->
        let helper, list_expr =
          if is_sum_input_value_at_script_function_name name then
            match inputs_occurs_bound program with
            | Some limit ->
                (Printf.sprintf
                   "cabolInputsAtScriptHashAssetTotalQuantityBounded %d"
                   limit,
                 "ctx.scriptContextTxInfo.txInfoInputs")
            | None ->
                ("cabolInputsAtScriptHashAssetTotalQuantity",
                 "ctx.scriptContextTxInfo.txInfoInputs")
          else
            match outputs_occurs_bound program with
            | Some limit ->
                (Printf.sprintf
                   "cabolOutputsAtScriptHashAssetTotalQuantityBounded %d"
                   limit,
                 "ctx.scriptContextTxInfo.txInfoOutputs")
            | None ->
                ("cabolOutputsAtScriptHashAssetTotalQuantity",
                 "ctx.scriptContextTxInfo.txInfoOutputs")
        in
        Printf.sprintf "%s %s (%s) (%s) %s"
          helper
          (lean_script_hash_operand program script_hash)
          (lean_bytes_operand policy_id)
          (lean_token_name_operand asset_name)
          list_expr
    | _ ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects 3 arguments when used as an integer theorem operand"
             name)
  end else if is_sum_output_value_at_address_function_name name then begin
    match args with
    | [address; policy_id; asset_name] ->
        Printf.sprintf
          "cabolOutputsAtAddressAssetTotalQuantity (%s) (%s) (%s) ctx.scriptContextTxInfo.txInfoOutputs"
          (lean_data_operand address)
          (lean_bytes_operand policy_id)
          (lean_token_name_operand asset_name)
    | _ ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects 3 arguments when used as an integer theorem operand"
             name)
  end else if is_sum_input_value_at_address_function_name name then begin
    match args with
    | [address; policy_id; asset_name] ->
        Printf.sprintf
          "cabolInputsAtAddressAssetTotalQuantity (%s) (%s) (%s) ctx.scriptContextTxInfo.txInfoInputs"
          (lean_data_operand address)
          (lean_bytes_operand policy_id)
          (lean_token_name_operand asset_name)
    | _ ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects 3 arguments when used as an integer theorem operand"
             name)
  end else if is_count_tx_outputs_at_address_lovelace_at_least_function_name name then begin
    match args with
    | [address; minimum] ->
        (match outputs_occurs_bound program with
         | Some limit ->
             Printf.sprintf
               "cabolOutputsAtAddressLovelaceAtLeastCountBounded %d (%s) (%s) ctx.scriptContextTxInfo.txInfoOutputs"
               limit
               (lean_data_operand address)
               (lean_integer_operand minimum)
         | None ->
             Printf.sprintf
               "cabolOutputsAtAddressLovelaceAtLeastCount (%s) (%s) ctx.scriptContextTxInfo.txInfoOutputs"
               (lean_data_operand address)
               (lean_integer_operand minimum))
    | _ ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects 2 arguments when used as an integer theorem operand"
             name)
  end else if is_count_tx_inputs_at_address_lovelace_at_least_function_name name then begin
    match args with
    | [address; minimum] ->
        (match inputs_occurs_bound program with
         | Some limit ->
             Printf.sprintf
               "cabolInputsAtAddressLovelaceAtLeastCountBounded %d (%s) (%s) ctx.scriptContextTxInfo.txInfoInputs"
               limit
               (lean_data_operand address)
               (lean_integer_operand minimum)
         | None ->
             Printf.sprintf
               "cabolInputsAtAddressLovelaceAtLeastCount (%s) (%s) ctx.scriptContextTxInfo.txInfoInputs"
               (lean_data_operand address)
               (lean_integer_operand minimum))
    | _ ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects 2 arguments when used as an integer theorem operand"
             name)
  end else
  match (is_data_constr_tag_function_name name,
         is_data_constr_field_int_function_name name,
         is_length_bytestring_function_name name,
         is_bytestring_to_integer_function_name name,
         is_index_bytestring_function_name name,
         is_tx_valid_from_function_name name,
         is_tx_valid_to_function_name name,
         lean_binary_integer_function_name name,
         is_un_i_data_function_name name,
         args) with
  | true, _, _, _, _, _, _, _, _, [arg] ->
      Printf.sprintf "cabolDataConstrTag (%s)" (lean_data_operand arg)
  | true, _, _, _, _, _, _, _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 1 argument when used as an integer theorem operand"
           name)
  | false, true, _, _, _, _, _, _, _, [data_arg; OpInteger index]
    when index >= 0 ->
      Printf.sprintf "cabolDataConstrFieldInteger (%s) %d"
        (lean_data_operand data_arg)
        index
  | false, true, _, _, _, _, _, _, _, [_; OpInteger _] ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s field index must be non-negative when used as an integer theorem operand"
           name)
  | false, true, _, _, _, _, _, _, _, [_; _] ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s field index must be a non-negative integer literal when used as an integer theorem operand"
           name)
  | false, true, _, _, _, _, _, _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 2 arguments when used as an integer theorem operand"
           name)
  | false, false, true, _, _, _, _, _, _, [arg] ->
      Printf.sprintf "lengthOfByteString (%s)" (lean_bytes_operand arg)
  | false, false, true, _, _, _, _, _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 1 argument when used as an integer theorem operand"
           name)
  | false, false, false, true, _, _, _, _, _, [OpBool endian; bytes_arg] ->
      Printf.sprintf "byteStringToInteger %s (%s)"
        (if endian then "true" else "false")
        (lean_raw_bytes_operand bytes_arg)
  | false, false, false, true, _, _, _, _, _, [_; _] ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s endianness argument must be TRUE or FALSE when used as an integer theorem operand"
           name)
  | false, false, false, true, _, _, _, _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 2 arguments when used as an integer theorem operand"
           name)
  | false, false, false, false, true, _, _, _, _, [bytes_arg; index] ->
      Printf.sprintf
        "(match indexByteString (%s) (%s) with\n   | .ok value => value\n   | .error _ => 0)"
        (lean_bytes_operand bytes_arg)
        (lean_integer_operand index)
  | false, false, false, false, true, _, _, _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 2 arguments when used as an integer theorem operand"
           name)
  | false, false, false, false, false, true, _, _, _, [] ->
      "(match cabolFiniteLowerBoundStartFromData ctx.scriptContextTxInfo.txInfoValidRange with\n   | some start => start\n   | none => 0)"
  | false, false, false, false, false, true, _, _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 0 arguments when used as an integer theorem operand"
           name)
  | false, false, false, false, false, false, true, _, _, [] ->
      "(match cabolFiniteUpperBoundEndFromData ctx.scriptContextTxInfo.txInfoValidRange with\n   | some finish => finish\n   | none => 0)"
  | false, false, false, false, false, false, true, _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 0 arguments when used as an integer theorem operand"
           name)
  | false, false, false, false, false, false, false, Some lean_name,
    _, [left; right] ->
      let expr =
        Printf.sprintf "%s (%s) (%s)"
          lean_name
          (lean_integer_operand left)
          (lean_integer_operand right)
      in
      if binary_integer_function_returns_except name then
        Printf.sprintf
          "(match %s with\n   | .ok value => value\n   | .error _ => 0)"
          expr
      else expr
  | false, false, false, false, false, false, false, Some _, _, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 2 arguments when used as an integer theorem operand"
           name)
  | false, false, false, false, false, false, false, None, true, [arg] ->
      Printf.sprintf "cabolUnIData (%s)" (lean_data_operand arg)
  | false, false, false, false, false, false, false, None, true, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s expects 1 argument when used as an integer theorem operand"
           name)
  | false, false, false, false, false, false, false, None, false, _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem FUNCTION %s is not yet supported by Blaster theorem lowering"
           name)

let is_byte_theorem_operand_function_name name =
  Option.is_some (lean_hash_function_name name)
  || is_serialise_data_function_name name
  || is_append_bytestring_function_name name
  || is_slice_bytestring_function_name name
  || is_data_constr_field_bytes_function_name name
  || is_integer_to_bytestring_function_name name
  || is_cons_bytestring_function_name name
  || is_replicate_byte_function_name name
  || Option.is_some (lean_binary_bitwise_bytestring_function_name name)
  || is_complement_bytestring_function_name name
  || Option.is_some (lean_integer_shift_bytestring_function_name name)
  || is_write_bit_bytestring_function_name name
  || is_bls_g1_compress_function_name name
  || is_bls_g2_compress_function_name name
  || is_un_b_data_function_name name

let is_integer_theorem_operand_function_name name =
  is_indexed_value_asset_function_name name
  || is_value_of_mint_asset_function_name name
  || is_value_spent_of_asset_function_name name
  || is_value_paid_to_pubkey_function_name name
  || is_count_signatures_in_function_name name
  || is_count_tx_at_script_function_name name
  || is_sum_value_at_script_function_name name
  || is_sum_output_value_at_address_function_name name
  || is_sum_input_value_at_address_function_name name
  || is_count_tx_outputs_at_address_lovelace_at_least_function_name name
  || is_count_tx_inputs_at_address_lovelace_at_least_function_name name
  || is_data_constr_tag_function_name name
  || is_data_constr_field_int_function_name name
  || is_length_bytestring_function_name name
  || is_bytestring_to_integer_function_name name
  || is_index_bytestring_function_name name
  || is_tx_valid_from_function_name name
  || is_tx_valid_to_function_name name
  || Option.is_some (lean_binary_integer_function_name name)
  || is_un_i_data_function_name name

let is_contextual_integer_function_name name =
  is_indexed_value_asset_function_name name
  || is_value_of_mint_asset_function_name name
  || is_value_spent_of_asset_function_name name
  || is_value_paid_to_pubkey_function_name name
  || is_count_signatures_in_function_name name
  || is_count_tx_at_script_function_name name
  || is_sum_value_at_script_function_name name
  || is_sum_output_value_at_address_function_name name
  || is_sum_input_value_at_address_function_name name
  || is_count_tx_outputs_at_address_lovelace_at_least_function_name name
  || is_count_tx_inputs_at_address_lovelace_at_least_function_name name

let rec is_late_integer_operand = function
  | OpFunctionCall (name, args) ->
      is_contextual_integer_function_name name
      || List.exists is_late_integer_operand args
  | _ -> false

let rec is_integer_dependent_byte_operand = function
  | OpFunctionCall (name, args) ->
      is_integer_to_bytestring_function_name name
      || is_slice_bytestring_function_name name
      || is_cons_bytestring_function_name name
      || is_replicate_byte_function_name name
      || Option.is_some (lean_integer_shift_bytestring_function_name name)
      || is_write_bit_bytestring_function_name name
      || is_bls_g1_scalar_mul_function_name name
      || is_bls_g2_scalar_mul_function_name name
      || List.exists is_integer_dependent_operand args
  | _ -> false

and is_integer_dependent_operand = function
  | OpFunctionCall (name, _) when is_integer_theorem_operand_function_name name ->
      true
  | OpFunctionCall (name, _) as operand
    when is_byte_theorem_operand_function_name name ->
      is_integer_dependent_byte_operand operand
  | OpFunctionCall (name, args)
    when is_data_constr_field_data_function_name name
      || is_bls_g1_uncompress_function_name name
      || is_bls_g1_hash_to_group_function_name name
      || is_bls_g1_add_function_name name
      || is_bls_g1_neg_function_name name
      || is_bls_g1_scalar_mul_function_name name
      || is_bls_g2_uncompress_function_name name
      || is_bls_g2_hash_to_group_function_name name
      || is_bls_g2_add_function_name name
      || is_bls_g2_neg_function_name name
      || is_bls_g2_scalar_mul_function_name name
      || is_bls_miller_loop_function_name name
      || is_bls_mul_ml_result_function_name name ->
      List.exists is_integer_dependent_operand args
  | _ -> false

let lean_data_function_expr program name args =
  if is_i_data_function_name name then
    match args with
    | [arg] -> Printf.sprintf "Data.I (%s)" (lean_integer_operand arg)
    | _ ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects 1 argument when used as a Data theorem operand"
             name)
  else if is_b_data_function_name name then
    match args with
    | [arg] -> Printf.sprintf "Data.B (%s)" (lean_bytes_operand arg)
    | _ ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects 1 argument when used as a Data theorem operand"
             name)
  else if is_list_data_function_name name then
    Printf.sprintf "Data.List [%s]"
      (String.concat ", " (List.map lean_data_operand args))
  else if is_constr_data_function_name name then
    match args with
    | [tag; fields] ->
        Printf.sprintf "Data.Constr (%s) (cabolDataListFields (%s))"
          (lean_integer_operand tag)
          (lean_data_operand fields)
    | _ ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects 2 arguments when used as a Data theorem operand"
             name)
  else if is_head_list_function_name name then
    match args with
    | [arg] ->
        Printf.sprintf "cabolDataListHead (%s)" (lean_data_operand arg)
    | _ ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects 1 argument when used as a Data theorem operand"
             name)
  else if is_tail_list_function_name name then
    match args with
    | [arg] ->
        Printf.sprintf "cabolDataListTail (%s)" (lean_data_operand arg)
    | _ ->
        failwith
          (Printf.sprintf
             "Blaster theorem FUNCTION %s expects 1 argument when used as a Data theorem operand"
             name)
  else if is_data_constr_field_data_function_name name then
    lean_data_constr_field_data_expr name args
  else if is_byte_theorem_operand_function_name name then
    Printf.sprintf "Data.B (%s)" (lean_byte_function_expr name args)
  else if is_integer_theorem_operand_function_name name then
    Printf.sprintf "Data.I (%s)"
      (lean_contextual_function_body
         (lean_integer_function_expr program name args))
  else
    failwith
      (Printf.sprintf
         "Blaster theorem FUNCTION %s is not yet supported by Blaster theorem lowering"
         name)

let integer_placeholders_of_operand operand =
  match operand with
  | OpInteger _ -> []
  | _ -> [operand]

let count_expectation_operand = function
  | BlasterCountExactly expected
  | BlasterCountAtLeast expected -> expected

let integer_placeholders_of_count_expectation expectation =
  integer_placeholders_of_operand (count_expectation_operand expectation)

let bytes_placeholders_of_operand operand =
  match operand with
  | OpLiteral _ -> []
  | OpIdentifier _ when current_policy_id_operand operand -> [operand]
  | OpInteger _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem operand %s is used as bytes, but integer literals are not bytes"
           (show_operand operand))
  | OpFunctionCall _ -> [operand]
  | _ -> [operand]

let pubkey_placeholders_of_operand operand =
  match operand with
  | OpLiteral _ -> []
  | OpInteger _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem operand %s is used as PubKeyHash, but integer literals are not public key hashes"
           (show_operand operand))
  | _ -> [operand]

let token_name_placeholders_of_operand operand =
  match operand with
  | OpLiteral _ -> []
  | OpInteger _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem operand %s is used as TokenName, but integer literals are not token names"
           (show_operand operand))
  | _ -> [operand]

let rec data_placeholders_of_operand operand =
  match operand with
  | OpLiteral _ | OpInteger _ -> []
  | OpFunctionCall (name, [data_arg; OpInteger _])
    when is_data_constr_field_data_function_name name ->
      data_placeholders_of_operand data_arg @ [operand]
  | OpFunctionCall (name, [_])
    when is_i_data_function_name name || is_b_data_function_name name ->
      [operand]
  | _ -> [operand]

let rec bls_g1_placeholders_of_operand operand =
  match operand with
  | OpFunctionCall (name, [bytes_arg])
    when is_bls_g1_uncompress_function_name name ->
      (bytes_placeholders_of_operand bytes_arg, [])
  | OpFunctionCall (name, [message; dst])
    when is_bls_g1_hash_to_group_function_name name ->
      (bytes_placeholders_of_operand message
       @ bytes_placeholders_of_operand dst,
       [])
  | OpFunctionCall (name, [left; right])
    when is_bls_g1_add_function_name name ->
      let left_bytes, left_ints = bls_g1_placeholders_of_operand left in
      let right_bytes, right_ints = bls_g1_placeholders_of_operand right in
      (left_bytes @ right_bytes, left_ints @ right_ints)
  | OpFunctionCall (name, [arg])
    when is_bls_g1_neg_function_name name ->
      bls_g1_placeholders_of_operand arg
  | OpFunctionCall (name, [scalar; point])
    when is_bls_g1_scalar_mul_function_name name ->
      let bytes, ints = bls_g1_placeholders_of_operand point in
      (bytes, integer_placeholders_of_operand scalar @ ints)
  | _ -> ([], [])

and bls_g2_placeholders_of_operand operand =
  match operand with
  | OpFunctionCall (name, [bytes_arg])
    when is_bls_g2_uncompress_function_name name ->
      (bytes_placeholders_of_operand bytes_arg, [])
  | OpFunctionCall (name, [message; dst])
    when is_bls_g2_hash_to_group_function_name name ->
      (bytes_placeholders_of_operand message
       @ bytes_placeholders_of_operand dst,
       [])
  | OpFunctionCall (name, [left; right])
    when is_bls_g2_add_function_name name ->
      let left_bytes, left_ints = bls_g2_placeholders_of_operand left in
      let right_bytes, right_ints = bls_g2_placeholders_of_operand right in
      (left_bytes @ right_bytes, left_ints @ right_ints)
  | OpFunctionCall (name, [arg])
    when is_bls_g2_neg_function_name name ->
      bls_g2_placeholders_of_operand arg
  | OpFunctionCall (name, [scalar; point])
    when is_bls_g2_scalar_mul_function_name name ->
      let bytes, ints = bls_g2_placeholders_of_operand point in
      (bytes, integer_placeholders_of_operand scalar @ ints)
  | _ -> ([], [])

and bls_ml_placeholders_of_operand operand =
  match operand with
  | OpFunctionCall (name, [g1; g2])
    when is_bls_miller_loop_function_name name ->
      let g1_bytes, g1_ints = bls_g1_placeholders_of_operand g1 in
      let g2_bytes, g2_ints = bls_g2_placeholders_of_operand g2 in
      (g1_bytes @ g2_bytes, g1_ints @ g2_ints)
  | OpFunctionCall (name, [left; right])
    when is_bls_mul_ml_result_function_name name ->
      let left_bytes, left_ints = bls_ml_placeholders_of_operand left in
      let right_bytes, right_ints = bls_ml_placeholders_of_operand right in
      (left_bytes @ right_bytes, left_ints @ right_ints)
  | _ -> ([], [])

let bls_bool_placeholders_of_function name args =
  if is_bls_g1_equal_function_name name then begin
    match args with
    | [left; right] ->
        let left_bytes, left_ints = bls_g1_placeholders_of_operand left in
        let right_bytes, right_ints = bls_g1_placeholders_of_operand right in
        (left_bytes @ right_bytes, left_ints @ right_ints)
    | _ -> ([], [])
  end else if is_bls_g2_equal_function_name name then begin
    match args with
    | [left; right] ->
        let left_bytes, left_ints = bls_g2_placeholders_of_operand left in
        let right_bytes, right_ints = bls_g2_placeholders_of_operand right in
        (left_bytes @ right_bytes, left_ints @ right_ints)
    | _ -> ([], [])
  end else if is_bls_final_verify_function_name name then begin
    match args with
    | [left; right] ->
        let left_bytes, left_ints = bls_ml_placeholders_of_operand left in
        let right_bytes, right_ints = bls_ml_placeholders_of_operand right in
        (left_bytes @ right_bytes, left_ints @ right_ints)
    | _ -> ([], [])
  end else
    ([], [])

let script_hash_placeholders_of_operand operand =
  match operand with
  | OpLiteral _ -> []
  | OpInteger _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem operand %s is used as ScriptHash, but integer literals are not bytes"
           (show_operand operand))
  | OpFunctionCall _ -> [operand]
  | _ -> [operand]

let datum_hash_placeholders_of_operand operand =
  match operand with
  | OpLiteral _ -> []
  | OpInteger _ ->
      failwith
        (Printf.sprintf
           "Blaster theorem operand %s is used as DatumHash, but integer literals are not datum hashes"
           (show_operand operand))
  | OpFunctionCall _ -> [operand]
  | _ -> [operand]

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
  | ScriptHashLiteral hash -> lean_string hash
  | ScriptHashBinding binding ->
      (match find_selected_script_hash program binding with
       | Some hash -> lean_string hash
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
             | Some (first_name, first_kind)
               when first_kind = parameter.blaster_parameter_kind ->
                 if first_name <> name then
                   Hashtbl.replace seen_names key
                     (first_name, first_kind)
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

def cabolDataConstrTag (data : Data) : Integer :=
  match data with
  | Data.Constr tag _ => tag
  | _ => 0

def cabolDataConstrFieldData (data : Data) (index : Nat) : Data :=
  match data with
  | Data.Constr _ fields =>
      match fields[index]? with
      | some value => value
      | none => Data.Constr 0 []
  | _ => Data.Constr 0 []

def cabolDataConstrFieldInteger (data : Data) (index : Nat) : Integer :=
  match cabolDataConstrFieldData data index with
  | Data.I value => value
  | _ => 0

def cabolDataConstrFieldBytes (data : Data) (index : Nat) : CurrencySymbol :=
  match cabolDataConstrFieldData data index with
  | Data.B value => value
  | _ => ""

def cabolDataListFields : Data -> List Data
  | Data.List fields => fields
  | _ => []

def cabolDataListHead : Data -> Data
  | Data.List (head :: _) => head
  | _ => Data.Constr 0 []

def cabolDataListTail : Data -> Data
  | Data.List (_ :: tail) => Data.List tail
  | Data.List [] => Data.List []
  | _ => Data.List []

def cabolDataListNull : Data -> Bool
  | Data.List [] => true
  | Data.List (_ :: _) => false
  | _ => true

def cabolUnIData : Data -> Integer
  | Data.I value => value
  | _ => 0

def cabolUnBData : Data -> CurrencySymbol
  | Data.B value => value
  | _ => ""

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

let lean_integer_equals actual expected =
  Printf.sprintf "cabolIntegerEquals (%s) (%s)" actual expected

let lean_bounded_data_count_expr ~head_prefix ~tail_prefix ~list_expr limit
    ~predicate =
  let rec loop n list_expr =
    if n <= 0 then "0"
    else
      let head = Printf.sprintf "%s%d" head_prefix n in
      let tail =
        if n = 1 then "_" else Printf.sprintf "%s%d" tail_prefix n
      in
      Printf.sprintf
        "(match %s with | [] => 0 | %s :: %s => (if %s then 1 else 0) + %s)"
        list_expr
        head
        tail
        (predicate head)
        (loop (n - 1) tail)
  in
  loop limit list_expr

let lean_bounded_data_sum_expr ~head_prefix ~tail_prefix ~list_expr limit
    ~amount =
  let rec loop n list_expr =
    if n <= 0 then "0"
    else
      let head = Printf.sprintf "%s%d" head_prefix n in
      let tail =
        if n = 1 then "_" else Printf.sprintf "%s%d" tail_prefix n
      in
      let tail_expr = if n = 1 then "[]" else tail in
      Printf.sprintf
        "(match %s with | [] => 0 | %s :: %s => (%s) + %s)"
        list_expr head tail (amount head) (loop (n - 1) tail_expr)
  in
  loop limit list_expr

let lean_bounded_data_value_asset_quantity_expr
    ~policy_limit ~token_limit ~policy_expr ~token_expr ~value_expr =
  let integer_zero = "(0 : PlutusCore.Integer.Integer)" in
  let rec scan_tokens n tokens_expr =
    if n <= 0 then integer_zero
    else
      let token_key = Printf.sprintf "tokenKey%d" n in
      let amount = Printf.sprintf "tokenAmount%d" n in
      let rest =
        if n = 1 then "_" else Printf.sprintf "tokenRest%d" n
      in
      let rest_expr = if n = 1 then "[]" else rest in
      Printf.sprintf
        "(match %s with | [] => %s | (Data.B %s, Data.I %s) :: %s => if (%s) == %s then %s else %s | _ :: %s => %s)"
        tokens_expr
        integer_zero
        token_key
        amount
        rest
        token_expr
        token_key
        amount
        (scan_tokens (n - 1) rest_expr)
        rest
        (scan_tokens (n - 1) rest_expr)
  in
  let rec scan_policies n value_expr =
    if n <= 0 then integer_zero
    else
      let policy_key = Printf.sprintf "policyKey%d" n in
      let token_map = Printf.sprintf "tokenMap%d" n in
      let rest =
        if n = 1 then "_" else Printf.sprintf "policyRest%d" n
      in
      let rest_expr = if n = 1 then "[]" else rest in
      Printf.sprintf
        "(match %s with | [] => %s | (Data.B %s, Data.Map %s) :: %s => if (%s) == %s then %s else %s | _ :: %s => %s)"
        value_expr
        integer_zero
        policy_key
        token_map
        rest
        policy_expr
        policy_key
        (scan_tokens token_limit token_map)
        (scan_policies (n - 1) rest_expr)
        rest
        (scan_policies (n - 1) rest_expr)
  in
  Printf.sprintf "(%s : PlutusCore.Integer.Integer)"
    (scan_policies policy_limit value_expr)

let lean_bounded_data_txout_address_asset_quantity_expr
    ~policy_limit ~token_limit ~address_expr ~policy_expr ~token_expr
    output_expr =
  let value_name = "outputValue" in
  Printf.sprintf
    "(if cabolDataTxOutAddressMatches (%s) %s then (match %s with | Data.Constr _ fields => (match fields[1]? with | some (Data.Map %s) => %s | _ => 0) | _ => 0) else 0)"
    address_expr
    output_expr
    output_expr
    value_name
    (lean_bounded_data_value_asset_quantity_expr
       ~policy_limit
       ~token_limit
       ~policy_expr
       ~token_expr
       ~value_expr:value_name)

let lean_bounded_txout_address_asset_quantity_expr
    ~policy_limit ~token_limit ~address_expr ~policy_expr ~token_expr
    output_expr =
  let value_expr = Printf.sprintf "%s.txOutValue" output_expr in
  Printf.sprintf
    "(if cabolOutputAddressMatches (%s) %s then %s else 0)"
    address_expr
    output_expr
    (lean_bounded_data_value_asset_quantity_expr
       ~policy_limit
       ~token_limit
       ~policy_expr
       ~token_expr
       ~value_expr)

let lean_bounded_data_txout_script_hash_asset_quantity_expr
    ~policy_limit ~token_limit ~script_hash_expr ~policy_expr ~token_expr
    output_expr =
  let value_name = "outputValue" in
  Printf.sprintf
    "(if cabolDataTxOutScriptHashMatches %s %s then (match %s with | Data.Constr _ fields => (match fields[1]? with | some (Data.Map %s) => %s | _ => 0) | _ => 0) else 0)"
    script_hash_expr
    output_expr
    output_expr
    value_name
    (lean_bounded_data_value_asset_quantity_expr
       ~policy_limit
       ~token_limit
       ~policy_expr
       ~token_expr
       ~value_expr:value_name)

let lean_bounded_txout_script_hash_asset_quantity_expr
    ~policy_limit ~token_limit ~script_hash_expr ~policy_expr ~token_expr
    output_expr =
  let value_expr = Printf.sprintf "%s.txOutValue" output_expr in
  Printf.sprintf
    "(if cabolHasScriptAddress %s %s then %s else 0)"
    script_hash_expr
    output_expr
    (lean_bounded_data_value_asset_quantity_expr
       ~policy_limit
       ~token_limit
       ~policy_expr
       ~token_expr
       ~value_expr)

let lean_bounded_data_txin_script_hash_asset_quantity_expr
    ~policy_limit ~token_limit ~script_hash_expr ~policy_expr ~token_expr
    input_expr =
  let resolved_name = "inputResolvedOutput" in
  Printf.sprintf
    "(match %s with | Data.Constr _ fields => (match fields[1]? with | some %s => %s | _ => 0) | _ => 0)"
    input_expr
    resolved_name
    (lean_bounded_data_txout_script_hash_asset_quantity_expr
       ~policy_limit
       ~token_limit
       ~script_hash_expr
       ~policy_expr
       ~token_expr
       resolved_name)

let lean_bounded_txin_script_hash_asset_quantity_expr
    ~policy_limit ~token_limit ~script_hash_expr ~policy_expr ~token_expr
    input_expr =
  let value_expr =
    Printf.sprintf "%s.txInInfoResolved.txOutValue" input_expr
  in
  Printf.sprintf
    "(if cabolHasScriptAddress %s %s.txInInfoResolved then %s else 0)"
    script_hash_expr
    input_expr
    (lean_bounded_data_value_asset_quantity_expr
       ~policy_limit
       ~token_limit
       ~policy_expr
       ~token_expr
       ~value_expr)

let lean_native_asset_quantity_in_value_expr ~bounds ~policy_id ~asset_name
    ~policy_expr ~token_expr ~value_expr =
  if
    is_empty_literal_operand policy_id
    && is_empty_literal_operand asset_name
  then
    Printf.sprintf
      "cabolAssetQuantityInValue (%s) (%s) %s"
      policy_expr
      token_expr
      value_expr
  else
    match bounds with
    | Some (policy_limit, token_limit) ->
        lean_bounded_data_value_asset_quantity_expr
          ~policy_limit
          ~token_limit
          ~policy_expr
          ~token_expr
          ~value_expr
    | None ->
        Printf.sprintf
          "cabolAssetQuantityInValue (%s) (%s) %s"
          policy_expr
          token_expr
          value_expr

let lean_bool_prop bool_expr =
  (* Compound Bool predicates use `&&` / `||` (higher precedence than
     `=`). Parenthesize those RHS forms so negation/affirmation always
     wraps the whole predicate; leave simple atoms unparenthesized to
     match existing generator golden substrings. *)
  let rhs =
    if String.contains bool_expr '&' || String.contains bool_expr '|' then
      Printf.sprintf "(%s)" bool_expr
    else
      bool_expr
  in
  Printf.sprintf "(true = %s)" rhs

let lean_not_bool_prop bool_expr =
  let rhs =
    if String.contains bool_expr '&' || String.contains bool_expr '|' then
      Printf.sprintf "(%s)" bool_expr
    else
      bool_expr
  in
  Printf.sprintf "(false = %s)" rhs

let lean_prop_and left right =
  match left, right with
  | "False", _ | _, "False" -> "False"
  | "True", other | other, "True" -> other
  | _ -> Printf.sprintf "%s /\\ %s" left right

let lean_prop_or left right =
  match left, right with
  | "True", _ | _, "True" -> "True"
  | "False", other | other, "False" -> other
  | _ -> Printf.sprintf "(%s) \\/ (%s)" left right

let lean_bounded_data_exact_count_prop ~head_prefix ~tail_prefix
    ~list_expr limit expected ~predicate =
  let rec exact remaining expected list_expr =
    if expected < 0 || expected > remaining then "False"
    else if remaining <= 0 then
      if expected = 0 then "True" else "False"
    else
      let head = Printf.sprintf "%s%d" head_prefix remaining in
      let tail =
        if remaining = 1 then "_"
        else Printf.sprintf "%s%d" tail_prefix remaining
      in
      let bool_expr = predicate head in
      let tail_expr =
        if remaining = 1 then "[]" else tail
      in
      let body =
        if expected = 0 then
          lean_prop_and
            (lean_not_bool_prop bool_expr)
            (exact (remaining - 1) 0 tail_expr)
        else if expected = remaining then
          lean_prop_and
            (lean_bool_prop bool_expr)
            (exact (remaining - 1) (expected - 1) tail_expr)
        else
          lean_prop_or
            (lean_prop_and
               (lean_bool_prop bool_expr)
               (exact (remaining - 1) (expected - 1) tail_expr))
            (lean_prop_and
               (lean_not_bool_prop bool_expr)
               (exact (remaining - 1) expected tail_expr))
      in
      Printf.sprintf
        "(match %s with | [] => %s | %s :: %s => %s)"
        list_expr
        (if expected = 0 then "True" else "False")
        head
        tail
        body
  in
  exact limit expected list_expr

let lean_bounded_data_at_least_count_prop ~head_prefix ~tail_prefix
    ~list_expr limit minimum ~predicate =
  let rec at_least remaining minimum list_expr =
    if minimum <= 0 then "True"
    else if minimum > remaining then "False"
    else if remaining <= 0 then "False"
    else
      let head = Printf.sprintf "%s%d" head_prefix remaining in
      let tail =
        if remaining = 1 then "_"
        else Printf.sprintf "%s%d" tail_prefix remaining
      in
      let bool_expr = predicate head in
      let tail_expr = if remaining = 1 then "[]" else tail in
      let body =
        if minimum = remaining then
          lean_prop_and
            (lean_bool_prop bool_expr)
            (at_least (remaining - 1) (minimum - 1) tail_expr)
        else
          lean_prop_or
            (lean_prop_and
               (lean_bool_prop bool_expr)
               (at_least (remaining - 1) (minimum - 1) tail_expr))
            (lean_prop_and
               (lean_not_bool_prop bool_expr)
               (at_least (remaining - 1) minimum tail_expr))
      in
      Printf.sprintf
        "(match %s with | [] => False | %s :: %s => %s)"
        list_expr
        head
        tail
        body
  in
  at_least limit minimum list_expr

let lean_bounded_data_exact_count ~head_prefix ~tail_prefix ~list_expr
    ~limit ~expected ~predicate =
  match expected with
  | OpInteger count ->
      lean_bounded_data_exact_count_prop ~head_prefix ~tail_prefix
        ~list_expr limit count ~predicate
  | _ ->
      lean_integer_equals
        (lean_bounded_data_count_expr ~head_prefix ~tail_prefix
           ~list_expr limit ~predicate)
        (lean_integer_operand expected)

let lean_integer_at_least actual minimum =
  Printf.sprintf "cabolIntegerAtLeast (%s) (%s)" actual minimum

let lean_count_expectation actual = function
  | BlasterCountExactly expected ->
      lean_integer_equals actual (lean_integer_operand expected)
  | BlasterCountAtLeast expected ->
      lean_integer_at_least actual (lean_integer_operand expected)

let lean_bounded_data_count_expectation ~head_prefix ~tail_prefix
    ~list_expr ~limit ~expectation ~predicate =
  match expectation with
  | BlasterCountExactly expected ->
      lean_bounded_data_exact_count ~head_prefix ~tail_prefix
        ~list_expr ~limit ~expected ~predicate
  | BlasterCountAtLeast (OpInteger minimum) ->
      lean_bounded_data_at_least_count_prop ~head_prefix ~tail_prefix
        ~list_expr limit minimum ~predicate
  | BlasterCountAtLeast expected ->
      lean_integer_at_least
        (lean_bounded_data_count_expr ~head_prefix ~tail_prefix
           ~list_expr limit ~predicate)
        (lean_integer_operand expected)

let lean_integer_comparison = function
  | LessThan -> "CabolIntegerComparison.lessThan"
  | GreaterThan -> "CabolIntegerComparison.greaterThan"
  | NotLessThan -> "CabolIntegerComparison.notLessThan"
  | NotGreaterThan -> "CabolIntegerComparison.notGreaterThan"
  | Equal | NotEqual ->
      failwith
        "Blaster datum-field integer comparisons support LESS THAN, GREATER THAN, NOT LESS THAN, and NOT GREATER THAN"

let predicate_expr ~program = function
  | BlasterFunctionBoolIs (OpFunctionCall (name, args), expected) ->
      lean_bool_function_prop_expr name args expected
  | BlasterFunctionBoolIs (operand, _) ->
      failwith
        (Printf.sprintf
           "Blaster theorem operand %s is used as a boolean theorem predicate, but only FUNCTION calls are supported"
           (show_operand operand))
  | BlasterTransactionSignedBy operand ->
      let signer = placeholder_pubkey_operand_name operand in
      (match signatories_occurs_bound program with
       | Some limit ->
           Printf.sprintf
             "cabolTxSignedByBounded %d (%s ctx) ctx"
             limit signer
       | None ->
           Printf.sprintf
             "cabolTxSignedBy (%s ctx) ctx"
             signer)
  | BlasterTransactionSignedByAtLeast (signers, threshold) ->
      let signer_exprs =
        signers
        |> List.map (fun signer ->
             Printf.sprintf "(%s ctx)"
               (placeholder_pubkey_operand_name signer))
        |> String.concat ", "
      in
      lean_integer_at_least
        (Printf.sprintf
           "cabolTransactionSignedByCount [%s] ctx.scriptContextTxInfo"
           signer_exprs)
        (lean_integer_operand threshold)
  | BlasterTransactionFeeIs expected ->
      lean_integer_equals
        "ctx.scriptContextTxInfo.txInfoFee"
        (lean_integer_operand expected)
  | BlasterTransactionFeeCompare (op, expected) ->
      Printf.sprintf
        "cabolTransactionFeeIntegerCompare %s (%s) ctx"
        (lean_integer_comparison op)
        (lean_integer_operand expected)
  | BlasterValidityRangeStartAfter operand ->
      Printf.sprintf
        "cabolValidityRangeStartAfter (%s) ctx"
        (lean_integer_operand operand)
  | BlasterValidityRangeStartBefore operand ->
      Printf.sprintf
        "cabolValidityRangeStartBefore (%s) ctx"
        (lean_integer_operand operand)
  | BlasterValidityRangeEndAfter operand ->
      Printf.sprintf
        "cabolValidityRangeEndAfter (%s) ctx"
        (lean_integer_operand operand)
  | BlasterValidityRangeEndBefore operand ->
      Printf.sprintf
        "cabolValidityRangeEndBefore (%s) ctx"
        (lean_integer_operand operand)
  | BlasterInputsContainCount (target, expected) ->
      lean_count_expectation
        (Printf.sprintf "cabolConsumedUtxoCount %s ctx"
           (lean_utxo_operand program target))
        expected
  | BlasterReferenceInputsContainCount (target, expected) ->
      lean_count_expectation
        (Printf.sprintf "cabolReferenceInputUtxoCount %s ctx"
           (lean_utxo_operand program target))
        expected
  | BlasterInputsAtScriptHashCount (script_hash, expected) ->
      let script_hash_expr = lean_script_hash_operand program script_hash in
      (match inputs_occurs_bound program with
       | Some limit ->
           lean_bounded_data_count_expectation
             ~head_prefix:"inputData"
             ~tail_prefix:"inputDataRest"
             ~list_expr:"ctx.scriptContextTxInfo.txInfoInputs"
             ~limit
             ~expectation:expected
             ~predicate:(fun head ->
               Printf.sprintf
                 "cabolHasScriptAddress %s %s.txInInfoResolved"
                 script_hash_expr head)
       | None ->
           lean_count_expectation
             (Printf.sprintf
                "cabolInputsAtScriptHashCount %s ctx.scriptContextTxInfo.txInfoInputs"
                script_hash_expr)
             expected)
  | BlasterReferenceInputsAtScriptHashCount (script_hash, expected) ->
      let script_hash_expr = lean_script_hash_operand program script_hash in
      (match reference_inputs_occurs_bound program with
       | Some limit ->
           lean_bounded_data_count_expectation
             ~head_prefix:"referenceInputData"
             ~tail_prefix:"referenceInputDataRest"
             ~list_expr:"ctx.scriptContextTxInfo.txInfoReferenceInputs"
             ~limit
             ~expectation:expected
             ~predicate:(fun head ->
               Printf.sprintf
                 "cabolHasScriptAddress %s %s.txInInfoResolved"
                 script_hash_expr head)
       | None ->
           lean_count_expectation
             (Printf.sprintf
                "cabolInputsAtScriptHashCount %s ctx.scriptContextTxInfo.txInfoReferenceInputs"
                script_hash_expr)
             expected)
  | BlasterInputsAtScriptHashDatumFieldEqualsCount
      (script_hash, idx, expected, count) ->
      let script_hash_expr = lean_script_hash_operand program script_hash in
      let expected_expr = lean_data_operand expected in
      (match inputs_occurs_bound program with
       | Some limit ->
           lean_bounded_data_count_expectation
             ~head_prefix:"inputData"
             ~tail_prefix:"inputDataRest"
             ~list_expr:"ctx.scriptContextTxInfo.txInfoInputs"
             ~limit
             ~expectation:count
             ~predicate:(fun head ->
               Printf.sprintf
                 "cabolHasScriptAddress %s %s.txInInfoResolved && cabolOutputInlineDatumFieldEquals %d (%s) %s.txInInfoResolved"
                 script_hash_expr head idx expected_expr head)
       | None ->
           lean_count_expectation
             (Printf.sprintf
                "cabolInputsAtScriptHashDatumFieldEqualsCount %s %d (%s) ctx.scriptContextTxInfo.txInfoInputs"
                script_hash_expr idx expected_expr)
             count)
  | BlasterReferenceInputsAtScriptHashDatumFieldEqualsCount
      (script_hash, idx, expected, count) ->
      let script_hash_expr = lean_script_hash_operand program script_hash in
      let expected_expr = lean_data_operand expected in
      (match reference_inputs_occurs_bound program with
       | Some limit ->
           lean_bounded_data_count_expectation
             ~head_prefix:"referenceInputData"
             ~tail_prefix:"referenceInputDataRest"
             ~list_expr:"ctx.scriptContextTxInfo.txInfoReferenceInputs"
             ~limit
             ~expectation:count
             ~predicate:(fun head ->
               Printf.sprintf
                 "cabolHasScriptAddress %s %s.txInInfoResolved && cabolOutputInlineDatumFieldEquals %d (%s) %s.txInInfoResolved"
                 script_hash_expr head idx expected_expr head)
       | None ->
           lean_count_expectation
             (Printf.sprintf
                "cabolInputsAtScriptHashDatumFieldEqualsCount %s %d (%s) ctx.scriptContextTxInfo.txInfoReferenceInputs"
                script_hash_expr idx expected_expr)
             count)
  | BlasterInputsAtScriptHashDatumFieldCompareCount
      (script_hash, idx, op, expected, count) ->
      lean_count_expectation
        (Printf.sprintf
           "cabolInputsAtScriptHashDatumFieldIntegerCompareCount %s %d %s (%s) ctx.scriptContextTxInfo.txInfoInputs"
           (lean_script_hash_operand program script_hash)
           idx
           (lean_integer_comparison op)
           (lean_integer_operand expected))
        count
  | BlasterReferenceInputsAtScriptHashDatumFieldCompareCount
      (script_hash, idx, op, expected, count) ->
      lean_count_expectation
        (Printf.sprintf
           "cabolInputsAtScriptHashDatumFieldIntegerCompareCount %s %d %s (%s) ctx.scriptContextTxInfo.txInfoReferenceInputs"
           (lean_script_hash_operand program script_hash)
           idx
           (lean_integer_comparison op)
           (lean_integer_operand expected))
        count
  | BlasterInputsAtScriptHashDatumFieldConstrTagCount
      (script_hash, idx, expected, count) ->
      lean_count_expectation
        (Printf.sprintf
           "cabolInputsAtScriptHashDatumFieldConstrTagCount %s %d (%s) ctx.scriptContextTxInfo.txInfoInputs"
           (lean_script_hash_operand program script_hash)
           idx
           (lean_integer_operand expected))
        count
  | BlasterReferenceInputsAtScriptHashDatumFieldConstrTagCount
      (script_hash, idx, expected, count) ->
      lean_count_expectation
        (Printf.sprintf
           "cabolInputsAtScriptHashDatumFieldConstrTagCount %s %d (%s) ctx.scriptContextTxInfo.txInfoReferenceInputs"
           (lean_script_hash_operand program script_hash)
           idx
           (lean_integer_operand expected))
        count
  | BlasterOutputsAtScriptHashCount (script_hash, expected) ->
      let script_hash_expr = lean_script_hash_operand program script_hash in
      (match outputs_occurs_bound program with
       | Some limit ->
           lean_bounded_data_count_expectation
             ~head_prefix:"outputData"
             ~tail_prefix:"outputDataRest"
             ~list_expr:"ctx.scriptContextTxInfo.txInfoOutputs"
             ~limit
             ~expectation:expected
             ~predicate:(fun head ->
               Printf.sprintf
                 "cabolHasScriptAddress %s %s"
                 script_hash_expr head)
       | None ->
           lean_count_expectation
             (Printf.sprintf
                "cabolOutputsAtScriptHashCount %s ctx.scriptContextTxInfo.txInfoOutputs"
                script_hash_expr)
             expected)
  | BlasterInputAtScriptHash (index, script_hash) ->
      let script_hash_expr = lean_script_hash_operand program script_hash in
      Printf.sprintf
        "(match ctx.scriptContextTxInfo.txInfoInputs[%d]? with\n   | some inputData => %s\n   | none => False)"
        index
        (lean_bool_prop
           (Printf.sprintf
              "cabolHasScriptAddress %s inputData.txInInfoResolved"
              script_hash_expr))
  | BlasterInputAtScriptHashDatumFieldEquals
      (input_index, script_hash, field_index, expected) ->
      let script_hash_expr = lean_script_hash_operand program script_hash in
      let expected_expr = lean_data_operand expected in
      let has_script =
        lean_bool_prop
          (Printf.sprintf
             "cabolHasScriptAddress %s inputData.txInInfoResolved"
             script_hash_expr)
      in
      let has_datum =
        lean_bool_prop
          (Printf.sprintf
             "cabolOutputInlineDatumFieldEquals %d (%s) inputData.txInInfoResolved"
             field_index expected_expr)
      in
      Printf.sprintf
        "(match ctx.scriptContextTxInfo.txInfoInputs[%d]? with\n   | some inputData => %s\n   | none => False)"
        input_index
        (lean_prop_and has_script has_datum)
  | BlasterInputAtScriptHashLovelaceTotalQuantity
      (input_index, script_hash, expected) ->
      let script_hash_expr = lean_script_hash_operand program script_hash in
      let expected_expr = lean_integer_operand expected in
      let has_script =
        lean_bool_prop
          (Printf.sprintf
             "cabolHasScriptAddress %s inputData.txInInfoResolved"
             script_hash_expr)
      in
      let has_lovelace =
        Printf.sprintf
          "lovelaceOf inputData.txInInfoResolved.txOutValue = (%s)"
          expected_expr
      in
      Printf.sprintf
        "(match ctx.scriptContextTxInfo.txInfoInputs[%d]? with\n   | some inputData => %s\n   | none => False)"
        input_index
        (lean_prop_and has_script has_lovelace)
  | BlasterInputAtScriptHashAssetTotalQuantity
      (input_index, script_hash, policy_id, asset_name, expected) ->
      let script_hash_expr = lean_script_hash_operand program script_hash in
      let policy_expr = lean_bytes_operand policy_id in
      let token_expr = lean_token_name_operand asset_name in
      let expected_expr = lean_integer_operand expected in
      let has_script =
        lean_bool_prop
          (Printf.sprintf
             "cabolHasScriptAddress %s inputData.txInInfoResolved"
             script_hash_expr)
      in
      let has_quantity =
        let quantity_expr =
          lean_native_asset_quantity_in_value_expr
            ~bounds:(input_value_map_bounds program)
            ~policy_id
            ~asset_name
            ~policy_expr
            ~token_expr
            ~value_expr:"inputData.txInInfoResolved.txOutValue"
        in
        Printf.sprintf
          "%s = (%s)"
          quantity_expr
          expected_expr
      in
      Printf.sprintf
        "(match ctx.scriptContextTxInfo.txInfoInputs[%d]? with\n   | some inputData => %s\n   | none => False)"
        input_index
        (lean_prop_and has_script has_quantity)
  | BlasterOutputAtScriptHash (index, script_hash) ->
      let script_hash_expr = lean_script_hash_operand program script_hash in
      Printf.sprintf
        "(match ctx.scriptContextTxInfo.txInfoOutputs[%d]? with\n   | some outputData => %s\n   | none => False)"
        index
        (lean_bool_prop
           (Printf.sprintf "cabolHasScriptAddress %s outputData"
              script_hash_expr))
  | BlasterOutputAtScriptHashDatumFieldEquals
      (output_index, script_hash, field_index, expected) ->
      let script_hash_expr = lean_script_hash_operand program script_hash in
      let expected_expr = lean_data_operand expected in
      let has_script =
        lean_bool_prop
          (Printf.sprintf "cabolHasScriptAddress %s outputData"
             script_hash_expr)
      in
      let has_datum =
        lean_bool_prop
          (Printf.sprintf
             "cabolOutputInlineDatumFieldEquals %d (%s) outputData"
             field_index expected_expr)
      in
      Printf.sprintf
        "(match ctx.scriptContextTxInfo.txInfoOutputs[%d]? with\n   | some outputData => %s\n   | none => False)"
        output_index
        (lean_prop_and has_script has_datum)
  | BlasterOutputAtScriptHashLovelaceTotalQuantity
      (output_index, script_hash, expected) ->
      let script_hash_expr = lean_script_hash_operand program script_hash in
      let expected_expr = lean_integer_operand expected in
      let has_script =
        lean_bool_prop
          (Printf.sprintf "cabolHasScriptAddress %s outputData"
             script_hash_expr)
      in
      let has_lovelace =
        Printf.sprintf "lovelaceOf outputData.txOutValue = (%s)"
          expected_expr
      in
      Printf.sprintf
        "(match ctx.scriptContextTxInfo.txInfoOutputs[%d]? with\n   | some outputData => %s\n   | none => False)"
        output_index
        (lean_prop_and has_script has_lovelace)
  | BlasterOutputAtScriptHashAssetTotalQuantity
      (output_index, script_hash, policy_id, asset_name, expected) ->
      let script_hash_expr = lean_script_hash_operand program script_hash in
      let policy_expr = lean_bytes_operand policy_id in
      let token_expr = lean_token_name_operand asset_name in
      let expected_expr = lean_integer_operand expected in
      let has_script =
        lean_bool_prop
          (Printf.sprintf "cabolHasScriptAddress %s outputData"
             script_hash_expr)
      in
      let has_quantity =
        let quantity_expr =
          lean_native_asset_quantity_in_value_expr
            ~bounds:(output_value_map_bounds program)
            ~policy_id
            ~asset_name
            ~policy_expr
            ~token_expr
            ~value_expr:"outputData.txOutValue"
        in
        Printf.sprintf
          "%s = (%s)"
          quantity_expr
          expected_expr
      in
      Printf.sprintf
        "(match ctx.scriptContextTxInfo.txInfoOutputs[%d]? with\n   | some outputData => %s\n   | none => False)"
        output_index
        (lean_prop_and has_script has_quantity)
  | BlasterInputsAtScriptHashAssetCount
      (script_hash, policy_id, asset_name, expected) ->
      lean_count_expectation
        (Printf.sprintf
           "cabolInputsAtScriptHashAssetCount %s (%s) (%s) ctx.scriptContextTxInfo.txInfoInputs"
           (lean_script_hash_operand program script_hash)
           (lean_bytes_operand policy_id)
           (lean_token_name_operand asset_name))
        expected
  | BlasterReferenceInputsAtScriptHashAssetCount
      (script_hash, policy_id, asset_name, expected) ->
      lean_count_expectation
        (Printf.sprintf
           "cabolInputsAtScriptHashAssetCount %s (%s) (%s) ctx.scriptContextTxInfo.txInfoReferenceInputs"
           (lean_script_hash_operand program script_hash)
           (lean_bytes_operand policy_id)
           (lean_token_name_operand asset_name))
        expected
  | BlasterOutputsAtScriptHashAssetCount
      (script_hash, policy_id, asset_name, expected) ->
      lean_count_expectation
        (Printf.sprintf
           "cabolOutputsAtScriptHashAssetCount %s (%s) (%s) ctx.scriptContextTxInfo.txInfoOutputs"
           (lean_script_hash_operand program script_hash)
           (lean_bytes_operand policy_id)
           (lean_token_name_operand asset_name))
        expected
  | BlasterInputsAtScriptHashAssetTotalQuantity
      (script_hash, policy_id, asset_name, expected) ->
      let script_hash_expr = lean_script_hash_operand program script_hash in
      let policy_expr = lean_bytes_operand policy_id in
      let token_expr = lean_token_name_operand asset_name in
      if
        is_empty_literal_operand policy_id
        && is_empty_literal_operand asset_name
      then
        match inputs_occurs_bound program with
        | Some limit ->
            lean_integer_equals
              (lean_bounded_data_sum_expr
                 ~head_prefix:"inputData"
                 ~tail_prefix:"inputDataRest"
                 ~list_expr:"ctx.scriptContextTxInfo.txInfoInputs"
                 limit
                 ~amount:(fun head ->
                   Printf.sprintf
                     "if cabolHasScriptAddress %s %s.txInInfoResolved then lovelaceOf %s.txInInfoResolved.txOutValue else 0"
                     script_hash_expr head head))
              (lean_integer_operand expected)
        | None ->
            lean_integer_equals
              (Printf.sprintf
                 "cabolInputsAtScriptHashAssetTotalQuantity %s (%s) (%s) ctx.scriptContextTxInfo.txInfoInputs"
                 script_hash_expr
                 policy_expr
                 token_expr)
              (lean_integer_operand expected)
      else
        (match inputs_occurs_bound program, input_value_map_bounds program with
         | Some input_limit, Some (policy_limit, token_limit) ->
             lean_integer_equals
               (lean_bounded_data_sum_expr
                  ~head_prefix:"inputData"
                  ~tail_prefix:"inputDataRest"
                 ~list_expr:"ctx.scriptContextTxInfo.txInfoInputs"
                 input_limit
                 ~amount:
                   (lean_bounded_txin_script_hash_asset_quantity_expr
                       ~policy_limit
                       ~token_limit
                       ~script_hash_expr
                       ~policy_expr
                       ~token_expr))
             (lean_integer_operand expected)
         | _ ->
             lean_integer_equals
               (Printf.sprintf
                  "cabolInputsAtScriptHashAssetTotalQuantity %s (%s) (%s) ctx.scriptContextTxInfo.txInfoInputs"
                  script_hash_expr
                  policy_expr
                  token_expr)
               (lean_integer_operand expected))
  | BlasterReferenceInputsAtScriptHashAssetTotalQuantity
      (script_hash, policy_id, asset_name, expected) ->
      let script_hash_expr = lean_script_hash_operand program script_hash in
      if
        is_empty_literal_operand policy_id
        && is_empty_literal_operand asset_name
      then
        match reference_inputs_occurs_bound program with
        | Some limit ->
            lean_integer_equals
              (lean_bounded_data_sum_expr
                 ~head_prefix:"referenceInputData"
                 ~tail_prefix:"referenceInputDataRest"
                 ~list_expr:"ctx.scriptContextTxInfo.txInfoReferenceInputs"
                 limit
                 ~amount:(fun head ->
                   Printf.sprintf
                     "if cabolHasScriptAddress %s %s.txInInfoResolved then lovelaceOf %s.txInInfoResolved.txOutValue else 0"
                     script_hash_expr head head))
              (lean_integer_operand expected)
        | None ->
            lean_integer_equals
              (Printf.sprintf
                 "cabolInputsAtScriptHashAssetTotalQuantity %s (%s) (%s) ctx.scriptContextTxInfo.txInfoReferenceInputs"
                 script_hash_expr
                 (lean_bytes_operand policy_id)
                 (lean_token_name_operand asset_name))
              (lean_integer_operand expected)
      else
        lean_integer_equals
          (Printf.sprintf
             "cabolInputsAtScriptHashAssetTotalQuantity %s (%s) (%s) ctx.scriptContextTxInfo.txInfoReferenceInputs"
             script_hash_expr
             (lean_bytes_operand policy_id)
             (lean_token_name_operand asset_name))
          (lean_integer_operand expected)
  | BlasterOutputsAtScriptHashAssetTotalQuantity
      (script_hash, policy_id, asset_name, expected) ->
      let script_hash_expr = lean_script_hash_operand program script_hash in
      let policy_expr = lean_bytes_operand policy_id in
      let token_expr = lean_token_name_operand asset_name in
      if
        is_empty_literal_operand policy_id
        && is_empty_literal_operand asset_name
      then
        match outputs_occurs_bound program with
        | Some limit ->
            lean_integer_equals
              (lean_bounded_data_sum_expr
                 ~head_prefix:"outputData"
                 ~tail_prefix:"outputDataRest"
                 ~list_expr:"ctx.scriptContextTxInfo.txInfoOutputs"
                 limit
                 ~amount:(fun head ->
                   Printf.sprintf
                     "if cabolHasScriptAddress %s %s then lovelaceOf %s.txOutValue else 0"
                     script_hash_expr head head))
              (lean_integer_operand expected)
        | None ->
            lean_integer_equals
              (Printf.sprintf
                 "cabolOutputsAtScriptHashAssetTotalQuantity %s (%s) (%s) ctx.scriptContextTxInfo.txInfoOutputs"
                 script_hash_expr
                 policy_expr
                 token_expr)
              (lean_integer_operand expected)
      else
        (match outputs_occurs_bound program, output_value_map_bounds program with
         | Some output_limit, Some (policy_limit, token_limit) ->
             lean_integer_equals
               (lean_bounded_data_sum_expr
                  ~head_prefix:"outputData"
                  ~tail_prefix:"outputDataRest"
                 ~list_expr:"ctx.scriptContextTxInfo.txInfoOutputs"
                 output_limit
                 ~amount:
                   (lean_bounded_txout_script_hash_asset_quantity_expr
                       ~policy_limit
                       ~token_limit
                       ~script_hash_expr
                       ~policy_expr
                       ~token_expr))
             (lean_integer_operand expected)
         | _ ->
             lean_integer_equals
               (Printf.sprintf
                  "cabolOutputsAtScriptHashAssetTotalQuantity %s (%s) (%s) ctx.scriptContextTxInfo.txInfoOutputs"
                  script_hash_expr
                  policy_expr
                  token_expr)
               (lean_integer_operand expected))
  | BlasterInputsAtScriptHashLovelaceTotalQuantity
      (script_hash, expected) ->
      lean_integer_equals
        (Printf.sprintf
           "cabolInputsAtScriptHashLovelaceTotalQuantity %s ctx.scriptContextTxInfo.txInfoInputs"
           (lean_script_hash_operand program script_hash))
        (lean_integer_operand expected)
  | BlasterReferenceInputsAtScriptHashLovelaceTotalQuantity
      (script_hash, expected) ->
      lean_integer_equals
        (Printf.sprintf
           "cabolInputsAtScriptHashLovelaceTotalQuantity %s ctx.scriptContextTxInfo.txInfoReferenceInputs"
           (lean_script_hash_operand program script_hash))
        (lean_integer_operand expected)
  | BlasterOutputsAtScriptHashLovelaceTotalQuantity
      (script_hash, expected) ->
      lean_integer_equals
        (Printf.sprintf
           "cabolOutputsAtScriptHashLovelaceTotalQuantity %s ctx.scriptContextTxInfo.txInfoOutputs"
           (lean_script_hash_operand program script_hash))
        (lean_integer_operand expected)
  | BlasterInputsAtScriptHashLovelaceAtLeastCount
      (script_hash, minimum, count) ->
      lean_count_expectation
        (Printf.sprintf
           "cabolInputsAtScriptHashLovelaceAtLeastCount %s (%s) ctx.scriptContextTxInfo.txInfoInputs"
           (lean_script_hash_operand program script_hash)
           (lean_integer_operand minimum))
        count
  | BlasterReferenceInputsAtScriptHashLovelaceAtLeastCount
      (script_hash, minimum, count) ->
      lean_count_expectation
        (Printf.sprintf
           "cabolInputsAtScriptHashLovelaceAtLeastCount %s (%s) ctx.scriptContextTxInfo.txInfoReferenceInputs"
           (lean_script_hash_operand program script_hash)
           (lean_integer_operand minimum))
        count
  | BlasterOutputsAtScriptHashLovelaceAtLeastCount
      (script_hash, minimum, count) ->
      lean_count_expectation
        (Printf.sprintf
           "cabolOutputsAtScriptHashLovelaceAtLeastCount %s (%s) ctx.scriptContextTxInfo.txInfoOutputs"
           (lean_script_hash_operand program script_hash)
           (lean_integer_operand minimum))
        count
  | BlasterOutputsAtScriptHashDatumFieldEqualsCount
      (script_hash, idx, expected, count) ->
      let script_hash_expr = lean_script_hash_operand program script_hash in
      let expected_expr = lean_data_operand expected in
      (match outputs_occurs_bound program with
       | Some limit ->
           lean_bounded_data_count_expectation
             ~head_prefix:"outputData"
             ~tail_prefix:"outputDataRest"
             ~list_expr:"ctx.scriptContextTxInfo.txInfoOutputs"
             ~limit
             ~expectation:count
             ~predicate:(fun head ->
               Printf.sprintf
                 "cabolHasScriptAddress %s %s && cabolOutputInlineDatumFieldEquals %d (%s) %s"
                 script_hash_expr head idx expected_expr head)
       | None ->
           lean_count_expectation
             (Printf.sprintf
                "cabolOutputsAtScriptHashDatumFieldEqualsCount %s %d (%s) ctx.scriptContextTxInfo.txInfoOutputs"
                script_hash_expr idx expected_expr)
             count)
  | BlasterOutputsAtScriptHashDatumFieldCompareCount
      (script_hash, idx, op, expected, count) ->
      lean_count_expectation
        (Printf.sprintf
           "cabolOutputsAtScriptHashDatumFieldIntegerCompareCount %s %d %s (%s) ctx.scriptContextTxInfo.txInfoOutputs"
           (lean_script_hash_operand program script_hash)
           idx
           (lean_integer_comparison op)
           (lean_integer_operand expected))
        count
  | BlasterOutputsAtScriptHashDatumFieldConstrTagCount
      (script_hash, idx, expected, count) ->
      lean_count_expectation
        (Printf.sprintf
           "cabolOutputsAtScriptHashDatumFieldConstrTagCount %s %d (%s) ctx.scriptContextTxInfo.txInfoOutputs"
           (lean_script_hash_operand program script_hash)
           idx
           (lean_integer_operand expected))
        count
  | BlasterInputsAtScriptHashDatumFromCount
      (script_hash, source, replacements, count) ->
      let script_hash_expr = lean_script_hash_operand program script_hash in
      let expected_expr = lean_datum_from_expr program source replacements in
      (match inputs_occurs_bound program with
       | Some limit ->
           lean_bounded_data_count_expectation
             ~head_prefix:"inputData"
             ~tail_prefix:"inputDataRest"
             ~list_expr:"ctx.scriptContextTxInfo.txInfoInputs"
             ~limit
             ~expectation:count
             ~predicate:(fun head ->
               Printf.sprintf
                 "cabolHasScriptAddress %s %s.txInInfoResolved && cabolOutputInlineDatumEquals (%s) %s.txInInfoResolved"
                 script_hash_expr head expected_expr head)
       | None ->
           lean_count_expectation
             (Printf.sprintf
                "cabolInputsAtScriptHashDatumEqualsCount %s (%s) ctx.scriptContextTxInfo.txInfoInputs"
                script_hash_expr expected_expr)
             count)
  | BlasterReferenceInputsAtScriptHashDatumFromCount
      (script_hash, source, replacements, count) ->
      let script_hash_expr = lean_script_hash_operand program script_hash in
      let expected_expr = lean_datum_from_expr program source replacements in
      (match reference_inputs_occurs_bound program with
       | Some limit ->
           lean_bounded_data_count_expectation
             ~head_prefix:"referenceInputData"
             ~tail_prefix:"referenceInputDataRest"
             ~list_expr:"ctx.scriptContextTxInfo.txInfoReferenceInputs"
             ~limit
             ~expectation:count
             ~predicate:(fun head ->
               Printf.sprintf
                 "cabolHasScriptAddress %s %s.txInInfoResolved && cabolOutputInlineDatumEquals (%s) %s.txInInfoResolved"
                 script_hash_expr head expected_expr head)
       | None ->
           lean_count_expectation
             (Printf.sprintf
                "cabolInputsAtScriptHashDatumEqualsCount %s (%s) ctx.scriptContextTxInfo.txInfoReferenceInputs"
                script_hash_expr expected_expr)
             count)
  | BlasterOutputsAtScriptHashDatumFromCount
      (script_hash, source, replacements, count) ->
      let script_hash_expr = lean_script_hash_operand program script_hash in
      let expected_expr = lean_datum_from_expr program source replacements in
      (match outputs_occurs_bound program with
       | Some limit ->
           lean_bounded_data_count_expectation
             ~head_prefix:"outputData"
             ~tail_prefix:"outputDataRest"
             ~list_expr:"ctx.scriptContextTxInfo.txInfoOutputs"
             ~limit
             ~expectation:count
             ~predicate:(fun head ->
               Printf.sprintf
                 "cabolHasScriptAddress %s %s && cabolOutputInlineDatumEquals (%s) %s"
                 script_hash_expr head expected_expr head)
       | None ->
           lean_count_expectation
             (Printf.sprintf
                "cabolOutputsAtScriptHashDatumEqualsCount %s (%s) ctx.scriptContextTxInfo.txInfoOutputs"
                script_hash_expr expected_expr)
             count)
  | BlasterInputsAtScriptHashDatumHashCount
      (script_hash, expected, count) ->
      lean_count_expectation
        (Printf.sprintf
           "cabolInputsAtScriptHashDatumHashCount %s (%s) ctx.scriptContextTxInfo.txInfoInputs"
           (lean_script_hash_operand program script_hash)
           (lean_datum_hash_operand program expected))
        count
  | BlasterReferenceInputsAtScriptHashDatumHashCount
      (script_hash, expected, count) ->
      lean_count_expectation
        (Printf.sprintf
           "cabolInputsAtScriptHashDatumHashCount %s (%s) ctx.scriptContextTxInfo.txInfoReferenceInputs"
           (lean_script_hash_operand program script_hash)
           (lean_datum_hash_operand program expected))
        count
  | BlasterOutputsAtScriptHashDatumHashCount
      (script_hash, expected, count) ->
      lean_count_expectation
        (Printf.sprintf
           "cabolOutputsAtScriptHashDatumHashCount %s (%s) ctx.scriptContextTxInfo.txInfoOutputs"
           (lean_script_hash_operand program script_hash)
           (lean_datum_hash_operand program expected))
        count
  | BlasterOutputsAtAddressLovelaceAtLeastCount
      (address, minimum, count) ->
      let address_expr = lean_data_operand address in
      let minimum_expr = lean_integer_operand minimum in
      (match outputs_occurs_bound program with
       | Some limit ->
           lean_bounded_data_count_expectation
             ~head_prefix:"outputData"
             ~tail_prefix:"outputDataRest"
             ~list_expr:"ctx.scriptContextTxInfo.txInfoOutputs"
             ~limit
             ~expectation:count
             ~predicate:(fun head ->
               Printf.sprintf
                 "cabolOutputAddressMatches (%s) %s && lovelaceOf %s.txOutValue >= (%s)"
                 address_expr head head minimum_expr)
       | None ->
           lean_count_expectation
             (Printf.sprintf
                "cabolOutputsAtAddressLovelaceAtLeastCount (%s) (%s) ctx.scriptContextTxInfo.txInfoOutputs"
                address_expr minimum_expr)
             count)
  | BlasterOutputAtAddress (index, address) ->
      let address_expr = lean_data_operand address in
      Printf.sprintf
        "(match ctx.scriptContextTxInfo.txInfoOutputs[%d]? with\n   | some outputData => %s\n   | none => False)"
        index
        (lean_bool_prop
           (Printf.sprintf "cabolOutputAddressMatches (%s) outputData"
              address_expr))
  | BlasterOutputAtAddressLovelaceAtLeast
      (output_index, address, minimum) ->
      let address_expr = lean_data_operand address in
      let minimum_expr = lean_integer_operand minimum in
      Printf.sprintf
        "(match ctx.scriptContextTxInfo.txInfoOutputs[%d]? with\n   | some outputData => %s\n   | none => False)"
        output_index
        (lean_bool_prop
           (Printf.sprintf
              "cabolOutputAddressMatches (%s) outputData && lovelaceOf outputData.txOutValue >= (%s)"
              address_expr minimum_expr))
  | BlasterOutputAtAddressAssetTotalQuantity
      (output_index, address, policy_id, asset_name, expected) ->
      let address_expr = lean_data_operand address in
      let policy_expr = lean_bytes_operand policy_id in
      let token_expr = lean_token_name_operand asset_name in
      let expected_expr = lean_integer_operand expected in
      let has_address =
        lean_bool_prop
          (Printf.sprintf "cabolOutputAddressMatches (%s) outputData"
             address_expr)
      in
      let has_quantity =
        let quantity_expr =
          lean_native_asset_quantity_in_value_expr
            ~bounds:(output_value_map_bounds program)
            ~policy_id
            ~asset_name
            ~policy_expr
            ~token_expr
            ~value_expr:"outputData.txOutValue"
        in
        Printf.sprintf
          "%s = (%s)"
          quantity_expr
          expected_expr
      in
      Printf.sprintf
        "(match ctx.scriptContextTxInfo.txInfoOutputs[%d]? with\n   | some outputData => %s\n   | none => False)"
        output_index
        (lean_prop_and has_address has_quantity)
  | BlasterInputsAtAddressCount (address, expected) ->
      lean_count_expectation
        (Printf.sprintf
           "cabolInputsAtAddressCount (%s) ctx.scriptContextTxInfo.txInfoInputs"
           (lean_data_operand address))
        expected
  | BlasterReferenceInputsAtAddressCount (address, expected) ->
      lean_count_expectation
        (Printf.sprintf
           "cabolInputsAtAddressCount (%s) ctx.scriptContextTxInfo.txInfoReferenceInputs"
           (lean_data_operand address))
        expected
  | BlasterOutputsAtAddressCount (address, expected) ->
      lean_count_expectation
        (Printf.sprintf
           "cabolOutputsAtAddressCount (%s) ctx.scriptContextTxInfo.txInfoOutputs"
           (lean_data_operand address))
        expected
  | BlasterInputsAtAddressLovelaceAtLeastCount
      (address, minimum, count) ->
      lean_count_expectation
        (Printf.sprintf
           "cabolInputsAtAddressLovelaceAtLeastCount (%s) (%s) ctx.scriptContextTxInfo.txInfoInputs"
           (lean_data_operand address)
           (lean_integer_operand minimum))
        count
  | BlasterReferenceInputsAtAddressLovelaceAtLeastCount
      (address, minimum, count) ->
      lean_count_expectation
        (Printf.sprintf
           "cabolInputsAtAddressLovelaceAtLeastCount (%s) (%s) ctx.scriptContextTxInfo.txInfoReferenceInputs"
           (lean_data_operand address)
           (lean_integer_operand minimum))
        count
  | BlasterOutputsAtAddressLovelaceTotalQuantity
      (address, expected) ->
      lean_integer_equals
        (Printf.sprintf
           "cabolOutputsAtAddressLovelaceTotalQuantity (%s) ctx.scriptContextTxInfo.txInfoOutputs"
           (lean_data_operand address))
        (lean_integer_operand expected)
  | BlasterInputsAtAddressLovelaceTotalQuantity
      (address, expected) ->
      lean_integer_equals
        (Printf.sprintf
           "cabolInputsAtAddressLovelaceTotalQuantity (%s) ctx.scriptContextTxInfo.txInfoInputs"
           (lean_data_operand address))
        (lean_integer_operand expected)
  | BlasterReferenceInputsAtAddressLovelaceTotalQuantity
      (address, expected) ->
      lean_integer_equals
        (Printf.sprintf
           "cabolInputsAtAddressLovelaceTotalQuantity (%s) ctx.scriptContextTxInfo.txInfoReferenceInputs"
           (lean_data_operand address))
        (lean_integer_operand expected)
  | BlasterOutputsAtAddressAssetCount
      (address, policy_id, asset_name, expected) ->
      lean_count_expectation
        (Printf.sprintf
           "cabolOutputsAtAddressAssetCount (%s) (%s) (%s) ctx.scriptContextTxInfo.txInfoOutputs"
           (lean_data_operand address)
           (lean_bytes_operand policy_id)
           (lean_token_name_operand asset_name))
        expected
  | BlasterInputsAtAddressAssetCount
      (address, policy_id, asset_name, expected) ->
      lean_count_expectation
        (Printf.sprintf
           "cabolInputsAtAddressAssetCount (%s) (%s) (%s) ctx.scriptContextTxInfo.txInfoInputs"
           (lean_data_operand address)
           (lean_bytes_operand policy_id)
           (lean_token_name_operand asset_name))
        expected
  | BlasterReferenceInputsAtAddressAssetCount
      (address, policy_id, asset_name, expected) ->
      lean_count_expectation
        (Printf.sprintf
           "cabolInputsAtAddressAssetCount (%s) (%s) (%s) ctx.scriptContextTxInfo.txInfoReferenceInputs"
           (lean_data_operand address)
           (lean_bytes_operand policy_id)
           (lean_token_name_operand asset_name))
        expected
  | BlasterOutputsAtAddressAssetTotalQuantity
      (address, policy_id, asset_name, expected) ->
      let address_expr = lean_data_operand address in
      let policy_expr = lean_bytes_operand policy_id in
      let token_expr = lean_token_name_operand asset_name in
      (match outputs_occurs_bound program, output_value_map_bounds program with
       | Some output_limit, Some (policy_limit, token_limit) ->
           lean_integer_equals
             (lean_bounded_data_sum_expr
                ~head_prefix:"outputData"
                ~tail_prefix:"outputDataRest"
                ~list_expr:"ctx.scriptContextTxInfo.txInfoOutputs"
                output_limit
                ~amount:
                  (lean_bounded_txout_address_asset_quantity_expr
                     ~policy_limit
                     ~token_limit
                     ~address_expr
                     ~policy_expr
                     ~token_expr))
             (lean_integer_operand expected)
       | _ ->
           lean_integer_equals
             (Printf.sprintf
                "cabolOutputsAtAddressAssetTotalQuantity (%s) (%s) (%s) ctx.scriptContextTxInfo.txInfoOutputs"
                address_expr
                policy_expr
                token_expr)
             (lean_integer_operand expected))
  | BlasterInputsAtAddressAssetTotalQuantity
      (address, policy_id, asset_name, expected) ->
      lean_integer_equals
        (Printf.sprintf
           "cabolInputsAtAddressAssetTotalQuantity (%s) (%s) (%s) ctx.scriptContextTxInfo.txInfoInputs"
           (lean_data_operand address)
           (lean_bytes_operand policy_id)
           (lean_token_name_operand asset_name))
        (lean_integer_operand expected)
  | BlasterReferenceInputsAtAddressAssetTotalQuantity
      (address, policy_id, asset_name, expected) ->
      lean_integer_equals
        (Printf.sprintf
           "cabolInputsAtAddressAssetTotalQuantity (%s) (%s) (%s) ctx.scriptContextTxInfo.txInfoReferenceInputs"
           (lean_data_operand address)
           (lean_bytes_operand policy_id)
           (lean_token_name_operand asset_name))
        (lean_integer_operand expected)
  | BlasterInputsAtAddressDatumFieldEqualsCount
      (address, idx, expected, count) ->
      lean_count_expectation
        (Printf.sprintf
           "cabolInputsAtAddressDatumFieldEqualsCount (%s) %d (%s) ctx.scriptContextTxInfo.txInfoInputs"
           (lean_data_operand address)
           idx
           (lean_data_operand expected))
        count
  | BlasterReferenceInputsAtAddressDatumFieldEqualsCount
      (address, idx, expected, count) ->
      lean_count_expectation
        (Printf.sprintf
           "cabolInputsAtAddressDatumFieldEqualsCount (%s) %d (%s) ctx.scriptContextTxInfo.txInfoReferenceInputs"
           (lean_data_operand address)
           idx
           (lean_data_operand expected))
        count
  | BlasterInputsAtAddressDatumFieldCompareCount
      (address, idx, op, expected, count) ->
      lean_count_expectation
        (Printf.sprintf
           "cabolInputsAtAddressDatumFieldIntegerCompareCount (%s) %d %s (%s) ctx.scriptContextTxInfo.txInfoInputs"
           (lean_data_operand address)
           idx
           (lean_integer_comparison op)
           (lean_integer_operand expected))
        count
  | BlasterReferenceInputsAtAddressDatumFieldCompareCount
      (address, idx, op, expected, count) ->
      lean_count_expectation
        (Printf.sprintf
           "cabolInputsAtAddressDatumFieldIntegerCompareCount (%s) %d %s (%s) ctx.scriptContextTxInfo.txInfoReferenceInputs"
           (lean_data_operand address)
           idx
           (lean_integer_comparison op)
           (lean_integer_operand expected))
        count
  | BlasterInputsAtAddressDatumFieldConstrTagCount
      (address, idx, expected, count) ->
      lean_count_expectation
        (Printf.sprintf
           "cabolInputsAtAddressDatumFieldConstrTagCount (%s) %d (%s) ctx.scriptContextTxInfo.txInfoInputs"
           (lean_data_operand address)
           idx
           (lean_integer_operand expected))
        count
  | BlasterReferenceInputsAtAddressDatumFieldConstrTagCount
      (address, idx, expected, count) ->
      lean_count_expectation
        (Printf.sprintf
           "cabolInputsAtAddressDatumFieldConstrTagCount (%s) %d (%s) ctx.scriptContextTxInfo.txInfoReferenceInputs"
           (lean_data_operand address)
           idx
           (lean_integer_operand expected))
        count
  | BlasterOutputsAtAddressDatumFieldEqualsCount
      (address, idx, expected, count) ->
      lean_count_expectation
        (Printf.sprintf
           "cabolOutputsAtAddressDatumFieldEqualsCount (%s) %d (%s) ctx.scriptContextTxInfo.txInfoOutputs"
           (lean_data_operand address)
           idx
           (lean_data_operand expected))
        count
  | BlasterOutputsAtAddressDatumFieldCompareCount
      (address, idx, op, expected, count) ->
      lean_count_expectation
        (Printf.sprintf
           "cabolOutputsAtAddressDatumFieldIntegerCompareCount (%s) %d %s (%s) ctx.scriptContextTxInfo.txInfoOutputs"
           (lean_data_operand address)
           idx
           (lean_integer_comparison op)
           (lean_integer_operand expected))
        count
  | BlasterOutputsAtAddressDatumFieldConstrTagCount
      (address, idx, expected, count) ->
      lean_count_expectation
        (Printf.sprintf
           "cabolOutputsAtAddressDatumFieldConstrTagCount (%s) %d (%s) ctx.scriptContextTxInfo.txInfoOutputs"
           (lean_data_operand address)
           idx
           (lean_integer_operand expected))
        count
  | BlasterInputsAtAddressDatumFromCount
      (address, source, replacements, count) ->
      lean_count_expectation
        (Printf.sprintf
           "cabolInputsAtAddressDatumEqualsCount (%s) (%s) ctx.scriptContextTxInfo.txInfoInputs"
           (lean_data_operand address)
           (lean_datum_from_expr
              ~context:"AT ADDRESS" program source replacements))
        count
  | BlasterReferenceInputsAtAddressDatumFromCount
      (address, source, replacements, count) ->
      lean_count_expectation
        (Printf.sprintf
           "cabolInputsAtAddressDatumEqualsCount (%s) (%s) ctx.scriptContextTxInfo.txInfoReferenceInputs"
           (lean_data_operand address)
           (lean_datum_from_expr
              ~context:"AT ADDRESS" program source replacements))
        count
  | BlasterOutputsAtAddressDatumFromCount
      (address, source, replacements, count) ->
      lean_count_expectation
        (Printf.sprintf
           "cabolOutputsAtAddressDatumEqualsCount (%s) (%s) ctx.scriptContextTxInfo.txInfoOutputs"
           (lean_data_operand address)
           (lean_datum_from_expr
              ~context:"AT ADDRESS" program source replacements))
        count
  | BlasterInputsAtAddressDatumHashCount
      (address, expected, count) ->
      lean_count_expectation
        (Printf.sprintf
           "cabolInputsAtAddressDatumHashCount (%s) (%s) ctx.scriptContextTxInfo.txInfoInputs"
           (lean_data_operand address)
           (lean_datum_hash_operand program expected))
        count
  | BlasterReferenceInputsAtAddressDatumHashCount
      (address, expected, count) ->
      lean_count_expectation
        (Printf.sprintf
           "cabolInputsAtAddressDatumHashCount (%s) (%s) ctx.scriptContextTxInfo.txInfoReferenceInputs"
           (lean_data_operand address)
           (lean_datum_hash_operand program expected))
        count
  | BlasterOutputsAtAddressDatumHashCount
      (address, expected, count) ->
      lean_count_expectation
        (Printf.sprintf
           "cabolOutputsAtAddressDatumHashCount (%s) (%s) ctx.scriptContextTxInfo.txInfoOutputs"
           (lean_data_operand address)
           (lean_datum_hash_operand program expected))
        count
  | BlasterCurrentDatumConstrTagIs expected ->
      Printf.sprintf
        "cabolCurrentDatumConstrTagIs (%s) ctx"
        (lean_integer_operand expected)
  | BlasterCurrentDatumIs expected ->
      Printf.sprintf
        "cabolCurrentDatumIs (%s) ctx"
        (lean_data_operand expected)
  | BlasterCurrentDatumDataFieldEquals (idx, expected) ->
      Printf.sprintf
        "cabolCurrentDatumDataFieldEquals %d (%s) ctx"
        idx
        (lean_data_operand expected)
  | BlasterCurrentDatumDataFieldCompare (idx, op, expected) ->
      Printf.sprintf
        "cabolCurrentDatumDataFieldIntegerCompare %d %s (%s) ctx"
        idx
        (lean_integer_comparison op)
        (lean_integer_operand expected)
  | BlasterCurrentDatumDataFieldConstrTagIs (idx, expected) ->
      Printf.sprintf
        "cabolCurrentDatumDataFieldConstrTagIs %d (%s) ctx"
        idx
        (lean_integer_operand expected)
  | BlasterCurrentRedeemerConstrTagIs expected ->
      Printf.sprintf
        "cabolCurrentRedeemerConstrTagIs (%s) ctx"
        (lean_integer_operand expected)
  | BlasterCurrentRedeemerIs expected ->
      Printf.sprintf
        "cabolCurrentRedeemerIs (%s) ctx"
        (lean_data_operand expected)
  | BlasterCurrentRedeemerDataFieldEquals (idx, expected) ->
      Printf.sprintf
        "cabolCurrentRedeemerDataFieldEquals %d (%s) ctx"
        idx
        (lean_data_operand expected)
  | BlasterCurrentRedeemerDataFieldCompare (idx, op, expected) ->
      Printf.sprintf
        "cabolCurrentRedeemerDataFieldIntegerCompare %d %s (%s) ctx"
        idx
        (lean_integer_comparison op)
        (lean_integer_operand expected)
  | BlasterCurrentRedeemerDataFieldConstrTagIs (idx, expected) ->
      Printf.sprintf
        "cabolCurrentRedeemerDataFieldConstrTagIs %d (%s) ctx"
        idx
        (lean_integer_operand expected)
  | BlasterCurrentPolicyIdIs expected ->
      Printf.sprintf
        "cabolCurrentPolicyIdIs (%s) ctx"
        (lean_bytes_operand expected)
  | BlasterCurrentSpendingUtxoIs expected ->
      Printf.sprintf
        "cabolCurrentSpendingUtxoIs %s ctx"
        (lean_utxo_operand program expected)
  | BlasterCurrentSpendingUtxoIsInput index ->
      Printf.sprintf
        "(match ctx.scriptContextScriptInfo with\n   | .SpendingScript ownTxOutRef _ =>\n       (match ctx.scriptContextTxInfo.txInfoInputs[%d]? with\n        | some inputData => inputData.txInInfoOutRef = ownTxOutRef\n        | none => False)\n   | _ => False)"
        index
  | BlasterCurrentCertificateIs expected ->
      Printf.sprintf
        "cabolCurrentCertificateIs (%s) ctx"
        (lean_data_operand expected)
  | BlasterCurrentCertificateConstrTagIs expected ->
      Printf.sprintf
        "cabolCurrentCertificateConstrTagIs (%s) ctx"
        (lean_integer_operand expected)
  | BlasterCurrentCertificateDataFieldEquals (idx, expected) ->
      Printf.sprintf
        "cabolCurrentCertificateDataFieldEquals %d (%s) ctx"
        idx
        (lean_data_operand expected)
  | BlasterCurrentCertificateDataFieldCompare (idx, op, expected) ->
      Printf.sprintf
        "cabolCurrentCertificateDataFieldIntegerCompare %d %s (%s) ctx"
        idx
        (lean_integer_comparison op)
        (lean_integer_operand expected)
  | BlasterCurrentCertificateDataFieldConstrTagIs (idx, expected) ->
      Printf.sprintf
        "cabolCurrentCertificateDataFieldConstrTagIs %d (%s) ctx"
        idx
        (lean_integer_operand expected)
  | BlasterCurrentCertIndexIs expected ->
      Printf.sprintf
        "cabolCurrentCertIndexIs (%s) ctx"
        (lean_integer_operand expected)
  | BlasterCurrentCertIndexCompare (op, expected) ->
      Printf.sprintf
        "cabolCurrentCertIndexIntegerCompare %s (%s) ctx"
        (lean_integer_comparison op)
        (lean_integer_operand expected)
  | BlasterCurrentProposalActionConstrTagIs expected ->
      Printf.sprintf
        "cabolCurrentProposalActionConstrTagIs (%s) ctx"
        (lean_integer_operand expected)
  | BlasterCurrentProposalActionIs expected ->
      Printf.sprintf
        "cabolCurrentProposalActionIs (%s) ctx"
        (lean_data_operand expected)
  | BlasterCurrentProposalIs expected ->
      Printf.sprintf
        "cabolCurrentProposalIs (%s) ctx"
        (lean_data_operand expected)
  | BlasterCurrentProposalConstrTagIs expected ->
      Printf.sprintf
        "cabolCurrentProposalConstrTagIs (%s) ctx"
        (lean_integer_operand expected)
  | BlasterCurrentProposalActionDataFieldEquals (idx, expected) ->
      Printf.sprintf
        "cabolCurrentProposalActionDataFieldEquals %d (%s) ctx"
        idx
        (lean_data_operand expected)
  | BlasterCurrentProposalActionDataFieldCompare (idx, op, expected) ->
      Printf.sprintf
        "cabolCurrentProposalActionDataFieldIntegerCompare %d %s (%s) ctx"
        idx
        (lean_integer_comparison op)
        (lean_integer_operand expected)
  | BlasterCurrentProposalActionDataFieldConstrTagIs (idx, expected) ->
      Printf.sprintf
        "cabolCurrentProposalActionDataFieldConstrTagIs %d (%s) ctx"
        idx
        (lean_integer_operand expected)
  | BlasterCurrentProposalDataFieldEquals (idx, expected) ->
      Printf.sprintf
        "cabolCurrentProposalDataFieldEquals %d (%s) ctx"
        idx
        (lean_data_operand expected)
  | BlasterCurrentProposalDataFieldCompare (idx, op, expected) ->
      Printf.sprintf
        "cabolCurrentProposalDataFieldIntegerCompare %d %s (%s) ctx"
        idx
        (lean_integer_comparison op)
        (lean_integer_operand expected)
  | BlasterCurrentProposalDataFieldConstrTagIs (idx, expected) ->
      Printf.sprintf
        "cabolCurrentProposalDataFieldConstrTagIs %d (%s) ctx"
        idx
        (lean_integer_operand expected)
  | BlasterCurrentProposalIndexIs expected ->
      Printf.sprintf
        "cabolCurrentProposalIndexIs (%s) ctx"
        (lean_integer_operand expected)
  | BlasterCurrentProposalIndexCompare (op, expected) ->
      Printf.sprintf
        "cabolCurrentProposalIndexIntegerCompare %s (%s) ctx"
        (lean_integer_comparison op)
        (lean_integer_operand expected)
  | BlasterCurrentStakeCredentialIs expected ->
      Printf.sprintf
        "cabolCurrentStakeCredentialIs (%s) ctx"
        (lean_data_operand expected)
  | BlasterCurrentStakeCredentialConstrTagIs expected ->
      Printf.sprintf
        "cabolCurrentStakeCredentialConstrTagIs (%s) ctx"
        (lean_integer_operand expected)
  | BlasterCurrentStakeCredentialKeyHashIs expected ->
      Printf.sprintf
        "cabolCurrentStakeCredentialKeyHashIs (%s) ctx"
        (lean_pubkey_operand expected)
  | BlasterCurrentStakeCredentialScriptHashIs expected ->
      Printf.sprintf
        "cabolCurrentStakeCredentialScriptHashIs (%s) ctx"
        (lean_script_hash_operand program expected)
  | BlasterCurrentStakeCredentialDataFieldEquals (idx, expected) ->
      Printf.sprintf
        "cabolCurrentStakeCredentialDataFieldEquals %d (%s) ctx"
        idx
        (lean_data_operand expected)
  | BlasterCurrentStakeCredentialDataFieldCompare (idx, op, expected) ->
      Printf.sprintf
        "cabolCurrentStakeCredentialDataFieldIntegerCompare %d %s (%s) ctx"
        idx
        (lean_integer_comparison op)
        (lean_integer_operand expected)
  | BlasterCurrentStakeCredentialDataFieldConstrTagIs (idx, expected) ->
      Printf.sprintf
        "cabolCurrentStakeCredentialDataFieldConstrTagIs %d (%s) ctx"
        idx
        (lean_integer_operand expected)
  | BlasterCurrentVoterIs expected ->
      Printf.sprintf
        "cabolCurrentVoterIs (%s) ctx"
        (lean_data_operand expected)
  | BlasterCurrentVoterConstrTagIs expected ->
      Printf.sprintf
        "cabolCurrentVoterConstrTagIs (%s) ctx"
        (lean_integer_operand expected)
  | BlasterCurrentVoterDataFieldEquals (idx, expected) ->
      Printf.sprintf
        "cabolCurrentVoterDataFieldEquals %d (%s) ctx"
        idx
        (lean_data_operand expected)
  | BlasterCurrentVoterDataFieldCompare (idx, op, expected) ->
      Printf.sprintf
        "cabolCurrentVoterDataFieldIntegerCompare %d %s (%s) ctx"
        idx
        (lean_integer_comparison op)
        (lean_integer_operand expected)
  | BlasterCurrentVoterDataFieldConstrTagIs (idx, expected) ->
      Printf.sprintf
        "cabolCurrentVoterDataFieldConstrTagIs %d (%s) ctx"
        idx
        (lean_integer_operand expected)
  | BlasterCurrentVoterCommitteeKeyHashIs expected ->
      Printf.sprintf
        "cabolCurrentVoterCommitteeKeyHashIs (%s) ctx"
        (lean_pubkey_operand expected)
  | BlasterCurrentVoterCommitteeScriptHashIs expected ->
      Printf.sprintf
        "cabolCurrentVoterCommitteeScriptHashIs (%s) ctx"
        (lean_script_hash_operand program expected)
  | BlasterCurrentVoterDRepKeyHashIs expected ->
      Printf.sprintf
        "cabolCurrentVoterDRepKeyHashIs (%s) ctx"
        (lean_pubkey_operand expected)
  | BlasterCurrentVoterDRepScriptHashIs expected ->
      Printf.sprintf
        "cabolCurrentVoterDRepScriptHashIs (%s) ctx"
        (lean_script_hash_operand program expected)
  | BlasterCurrentVoterStakePoolKeyHashIs expected ->
      Printf.sprintf
        "cabolCurrentVoterStakePoolKeyHashIs (%s) ctx"
        (lean_pubkey_operand expected)
  | BlasterMintCurrentPolicyAssetCount expected ->
      lean_count_expectation
        "cabolMintCurrentPolicyAssetCount ctx"
        expected
  | BlasterMintPolicyAssetCount (policy_id, expected) ->
      lean_count_expectation
        (Printf.sprintf "cabolMintPolicyAssetCount (%s) ctx"
           (lean_bytes_operand policy_id))
        expected
  | BlasterMintCurrentPolicyTotalQuantity expected ->
      lean_integer_equals
        "cabolMintCurrentPolicyTotalQuantity ctx"
        (lean_integer_operand expected)
  | BlasterMintCurrentPolicyAssetTotalQuantity (asset_name, expected) ->
      let token_expr = lean_token_name_operand asset_name in
      let quantity_expr =
        match mint_value_map_bounds program with
        | Some (policy_limit, token_limit) ->
            Printf.sprintf
              "(match ownCurrencySymbol ctx with | some cs => %s | none => 0)"
              (lean_bounded_data_value_asset_quantity_expr
                 ~policy_limit
                 ~token_limit
                 ~policy_expr:"cs"
                 ~token_expr
                 ~value_expr:"ctx.scriptContextTxInfo.txInfoMint")
        | None ->
            Printf.sprintf
              "cabolMintCurrentPolicyAssetTotalQuantity (%s) ctx"
              token_expr
      in
      lean_integer_equals quantity_expr (lean_integer_operand expected)
  | BlasterMintAssetTotalQuantity (policy_id, asset_name, expected) ->
      let policy_expr = lean_bytes_operand policy_id in
      let token_expr = lean_token_name_operand asset_name in
      let quantity_expr =
        match mint_value_map_bounds program with
        | Some (policy_limit, token_limit) ->
            lean_bounded_data_value_asset_quantity_expr
              ~policy_limit
              ~token_limit
              ~policy_expr
              ~token_expr
              ~value_expr:"ctx.scriptContextTxInfo.txInfoMint"
        | None ->
            Printf.sprintf "cabolMintAssetTotalQuantity (%s) (%s) ctx"
              policy_expr
              token_expr
      in
      lean_integer_equals quantity_expr (lean_integer_operand expected)

let conclusion_expr ~program = function
  | BlasterAcceptsImplies predicates ->
      let exprs = List.map (predicate_expr ~program) predicates in
      (match exprs with
      | [] -> "True"
      | [ p ] -> p
      | ps ->
          Printf.sprintf "(%s)"
            (String.concat "\n     /\\ " ps))
  | BlasterPredicatesImplyAccepts _ ->
      invalid_arg
        "BlasterPredicatesImplyAccepts does not have an accept-implies conclusion expression"

let theorem_purpose program theorem =
  Option.value theorem.theorem_purpose
    ~default:program.identification.node.script_purpose

let purpose_context_expr = function
  | Spending ->
      "(match ctx.scriptContextScriptInfo with | .SpendingScript _ _ => True | _ => False)"
  | Minting ->
      "(match ctx.scriptContextScriptInfo with | .MintingScript _ => True | _ => False)"
  | Certifying ->
      "(match ctx.scriptContextScriptInfo with | .CertifyingScript _ _ => True | _ => False)"
  | Rewarding ->
      "(match ctx.scriptContextScriptInfo with | .RewardingScript _ => True | _ => False)"
  | Voting ->
      "(match ctx.scriptContextScriptInfo with | .VotingScript _ => True | _ => False)"
  | Proposing ->
      "(match ctx.scriptContextScriptInfo with | .ProposingScript _ _ => True | _ => False)"

let purpose_shape_guards = function
  | Spending ->
      [ "cabolSpendingInputDatumValid ctx";
        "cabolSpendingOwnInputPresent ctx" ]
  | Minting | Certifying | Rewarding | Voting | Proposing -> []

let transparent_singleton_spending_input_guard ~program purpose =
  match purpose, inputs_occurs_bound program with
  | Spending, Some 1 ->
      [
        "(match ctx.scriptContextScriptInfo with | .SpendingScript ownTxOutRef _ => (match ctx.scriptContextTxInfo.txInfoInputs with | inputData1 :: [] => inputData1.txInInfoOutRef = ownTxOutRef | _ => False) | _ => False)";
      ]
  | _ -> []

let predicate_needs_bounded_spending_input_context = function
  | BlasterInputAtScriptHash _
  | BlasterInputAtScriptHashDatumFieldEquals _
  | BlasterInputAtScriptHashLovelaceTotalQuantity _
  | BlasterInputAtScriptHashAssetTotalQuantity _
  | BlasterCurrentDatumIs _
  | BlasterCurrentDatumConstrTagIs _
  | BlasterCurrentDatumDataFieldEquals _
  | BlasterCurrentDatumDataFieldCompare _
  | BlasterCurrentDatumDataFieldConstrTagIs _
  | BlasterCurrentSpendingUtxoIs _
  | BlasterCurrentSpendingUtxoIsInput _ ->
      true
  | _ -> false

let theorem_needs_bounded_spending_input_context theorem =
  match theorem.conclusion with
  | BlasterAcceptsImplies predicates
  | BlasterPredicatesImplyAccepts predicates ->
      List.exists predicate_needs_bounded_spending_input_context predicates

let transparent_bounded_spending_input_guard ~program theorem purpose =
  (* Always pin ownTxOutRef ∈ txInfoInputs for multi-input spending.
     Residual CEK (findOwnInput / spendingInputs) rejects when own is
     missing; without this transparent guard SMT can invent an unbound
     own ref while COUNT-only hyps still hold (ctf-08 Falsified model:
     own index 8 vs inputs 5/6). Previously gated on
     theorem_needs_bounded_spending_input_context, which only fired for
     indexed-input / current-utxo predicates — COUNT-only multi-input
     theorems (ctf-08) were left unguarded. [theorem] retained for API
     symmetry with sibling guards. *)
  let _ = theorem in
  match purpose, inputs_occurs_bound program with
  | Spending, Some limit when limit > 1 ->
      let rec input_ref_match index list_expr =
        let input_name = Printf.sprintf "inputData%d" index in
        if index >= limit then
          Printf.sprintf
            "(match %s with | %s :: _ => %s.txInInfoOutRef = ownTxOutRef | [] => False)"
            list_expr
            input_name
            input_name
        else
          let rest_name = Printf.sprintf "inputRest%d" index in
          Printf.sprintf
            "(match %s with | %s :: %s => %s.txInInfoOutRef = ownTxOutRef \\/ %s | [] => False)"
            list_expr
            input_name
            rest_name
            input_name
            (input_ref_match (index + 1) rest_name)
      in
      [
        Printf.sprintf
          "(match ctx.scriptContextScriptInfo with | .SpendingScript ownTxOutRef _ => %s | _ => False)"
          (input_ref_match 1 "ctx.scriptContextTxInfo.txInfoInputs");
      ]
  | _ -> []

let theorem_references_spending_datum ~program theorem =
  referenced_fields_for_theorem ~program theorem
  |> List.exists (fun field ->
       match field.theorem_field_source with
       | SourceDatum -> true
       | SourceRedeemer
       | SourceReferenceInput _
       | SourceCurrentCertificate
       | SourceCurrentProposalAction
       | SourceCurrentProposal
       | SourceCurrentStakeCredential
       | SourceCurrentVoter ->
           false)

let transparent_singleton_spending_datum_guard ~program theorem purpose =
  match purpose, inputs_occurs_bound program with
  | Spending, Some 1 when theorem_references_spending_datum ~program theorem
    ->
      [
        "(match ctx.scriptContextScriptInfo with | .SpendingScript _ (some datum) => (match ctx.scriptContextTxInfo.txInfoInputs with | inputData1 :: [] => inputData1.txInInfoResolved.txOutDatum = CardanoLedgerApi.V2.Tx.OutputDatum.OutputDatum datum | _ => False) | .SpendingScript _ none => True | _ => False)";
      ]
  | _ -> []

let transparent_bounded_spending_datum_guard ~program theorem purpose =
  match purpose, inputs_occurs_bound program with
  | Spending, Some limit
    when limit > 1 && theorem_needs_bounded_spending_input_context theorem
    ->
      let input_datum_condition input_name =
        Printf.sprintf
          "(%s.txInInfoOutRef = ownTxOutRef /\\ %s.txInInfoResolved.txOutDatum = CardanoLedgerApi.V2.Tx.OutputDatum.OutputDatum datum)"
          input_name
          input_name
      in
      let rec input_datum_match index list_expr =
        let input_name = Printf.sprintf "inputData%d" index in
        let condition = input_datum_condition input_name in
        if index >= limit then
          Printf.sprintf
            "(match %s with | %s :: _ => %s | [] => False)"
            list_expr
            input_name
            condition
        else
          let rest_name = Printf.sprintf "inputRest%d" index in
          Printf.sprintf
            "(match %s with | %s :: %s => %s \\/ %s | [] => False)"
            list_expr
            input_name
            rest_name
            condition
            (input_datum_match (index + 1) rest_name)
      in
      [
        Printf.sprintf
          "(match ctx.scriptContextScriptInfo with | .SpendingScript ownTxOutRef (some datum) => %s | .SpendingScript _ none => True | _ => False)"
          (input_datum_match 1 "ctx.scriptContextTxInfo.txInfoInputs");
      ]
  | _ -> []

let transparent_singleton_txout_value_validity_guards ~program purpose =
  match purpose with
  | Spending ->
      let input_guards =
        match inputs_occurs_bound program with
        | Some 1 ->
            [
              "(match ctx.scriptContextTxInfo.txInfoInputs with | inputData1 :: [] => cabolBoolHolds (CardanoLedgerApi.V2.validTxOutValue inputData1.txInInfoResolved.txOutValue) | _ => False)";
            ]
        | _ -> []
      in
      let output_guards =
        match outputs_occurs_bound program with
        | Some 1 ->
            [
              "(match ctx.scriptContextTxInfo.txInfoOutputs with | [] => True | outputData1 :: [] => cabolBoolHolds (CardanoLedgerApi.V2.validTxOutValue outputData1.txOutValue) | _ => False)";
            ]
        | _ -> []
      in
      input_guards @ output_guards
  | Minting | Certifying | Rewarding | Voting | Proposing -> []

let theorem_list_length_at_most_guard ~tail_prefix list_expr limit =
  let rec loop remaining expr =
    if remaining <= 0 then
      Printf.sprintf "(match %s with | [] => True | _ :: _ => False)"
        expr
    else
      let tail = Printf.sprintf "%s%d" tail_prefix remaining in
      Printf.sprintf
        "(match %s with | [] => True | _ :: %s => %s)"
        expr
        tail
        (loop (remaining - 1) tail)
  in
  loop limit list_expr

let theorem_context_bound_guards program =
  let guard tail_prefix list_expr = function
    | Some limit ->
        Some
          (theorem_list_length_at_most_guard ~tail_prefix list_expr
             limit)
    | None -> None
  in
  [ guard "inputBoundRest" "ctx.scriptContextTxInfo.txInfoInputs"
      (inputs_occurs_bound program);
    guard "referenceInputBoundRest"
      "ctx.scriptContextTxInfo.txInfoReferenceInputs"
      (reference_inputs_occurs_bound program);
    guard "outputBoundRest" "ctx.scriptContextTxInfo.txInfoOutputs"
      (outputs_occurs_bound program) ]
  |> List.filter_map (fun bound -> bound)

let theorem_field_guard_expr field =
  let accessor =
    match field.theorem_field_kind with
    | Some kind -> lean_path_accessor field.theorem_field_source kind
    | None -> lean_data_path_accessor field.theorem_field_source
  in
  Printf.sprintf "(match %s %s ctx with | some _ => True | none => False)"
    accessor
    (lean_nat_list field.theorem_field_path)

let proper_prefixes = function
  | [] -> [ [] ]
  | _ :: _ as path ->
      let rec go acc current = function
        | [] -> List.rev acc
        | [ _ ] -> List.rev (current :: acc)
        | x :: rest -> go (current :: acc) (current @ [x]) rest
      in
      go [] [] path

let theorem_constructor_guard_expr source path =
  match source, path with
  | SourceDatum, [] ->
      Some
        "(match cabolSpendingDatum ctx with | some (Data.Constr 0 _) => True | _ => False)"
  | SourceRedeemer, [] ->
      Some
        "(match ctx.scriptContextRedeemer with | Data.Constr 0 _ => True | _ => False)"
  | (SourceDatum | SourceRedeemer), _ ->
      Some
        (Printf.sprintf
           "(match %s %s ctx with | some (Data.Constr 0 _) => True | _ => False)"
           (lean_data_path_accessor source)
           (lean_nat_list path))
  | (SourceCurrentCertificate
    | SourceReferenceInput _
    | SourceCurrentProposalAction
    | SourceCurrentProposal
    | SourceCurrentStakeCredential
    | SourceCurrentVoter), _ ->
      None

let theorem_constructor_guard_exprs field =
  proper_prefixes field.theorem_field_path
  |> List.filter_map
       (theorem_constructor_guard_expr field.theorem_field_source)

let theorem_linkage_root_guard_exprs program =
  theorem_fields program
  |> List.filter_map (fun field ->
       match field.theorem_field_source with
       | SourceDatum | SourceRedeemer ->
           theorem_constructor_guard_expr field.theorem_field_source []
       | SourceCurrentCertificate
       | SourceReferenceInput _
       | SourceCurrentProposalAction
       | SourceCurrentProposal
       | SourceCurrentStakeCredential
       | SourceCurrentVoter ->
           None)
  |> List.sort_uniq String.compare

let valid_context_guards ~program theorem =
  let purpose = theorem_purpose program theorem in
  let purpose_guards =
    purpose_context_expr purpose
    :: (purpose_shape_guards purpose
       @ transparent_singleton_spending_input_guard ~program purpose
       @ transparent_bounded_spending_input_guard ~program theorem purpose
       @ transparent_singleton_spending_datum_guard ~program theorem purpose
       @ transparent_bounded_spending_datum_guard ~program theorem purpose)
  in
  if not theorem.assume_valid_context then
    purpose_guards
  else
    let guards =
      purpose_guards
      @ theorem_context_bound_guards program
      @ [ "cabolCurrentRedeemerPresent ctx";
        "cabolHasTxInputs ctx";
        "cabolValidInputs ctx";
        "cabolValidReferenceInputs ctx";
        "cabolValidOutputs ctx";
        "cabolPositiveFee ctx";
        "cabolValidMintValue ctx";
        "cabolValidWithdrawals ctx";
        "cabolValidRedeemerMap ctx";
        "cabolValidDatumMap ctx";
        "cabolValidVoterMap ctx";
        "cabolValidTreasuryAmount ctx";
        "cabolValidTreasuryDonation ctx";
        "cabolValidScriptInfo ctx";
        "cabolValidTxRange ctx";
        "cabolValidSignatories ctx" ]
      @ theorem_linkage_root_guard_exprs program
      @
      (referenced_fields_for_theorem ~program theorem
       |> List.concat_map (fun field ->
            theorem_constructor_guard_exprs field
            @ [theorem_field_guard_expr field]))
      @ transparent_singleton_txout_value_validity_guards ~program purpose
    in
    guards
    |> List.sort_uniq String.compare

let valid_context_hypothesis_lines ~program theorem =
  valid_context_guards ~program theorem
    |> List.map (fun guard -> Printf.sprintf "    %s ->\n" guard)
    |> String.concat ""

let hypothesis_lines ~program predicates =
  predicates
  |> List.map (fun pred ->
       Printf.sprintf "    %s ->\n" (predicate_expr ~program pred))
  |> String.concat ""

let prop_conjunction exprs =
  match exprs with
  | [] -> "True"
  | [expr] -> expr
  | exprs ->
      exprs
      |> List.map (fun expr -> Printf.sprintf "(%s)" expr)
      |> String.concat "\n  /\\ "

let diagnostic_theorem_name theorem_name suffix =
  Printf.sprintf "cabolBlasterDiagnostic_%s_%s"
    (lower_lean_name theorem_name)
    suffix

let contains_substring haystack needle =
  let haystack_len = String.length haystack in
  let needle_len = String.length needle in
  let rec loop idx =
    if idx + needle_len > haystack_len then
      false
    else if String.sub haystack idx needle_len = needle then
      true
    else
      loop (idx + 1)
  in
  needle_len = 0 || loop 0

let diagnostic_definition_body body =
  if not (contains_substring body "ctx") then
    Printf.sprintf "let _ := ctx; %s" body
  else
    body

let conjunction_projection base count index =
  if count <= 1 then
    base
  else if index = 0 then
    base ^ ".left"
  else
    let rights =
      List.init index (fun _ -> ".right") |> String.concat ""
    in
    let tail = if index = count - 1 then "" else ".left" in
    base ^ rights ^ tail

let projection_theorem_params theorem =
  match theorem.conclusion with
  | BlasterAcceptsImplies _ -> "(scriptAccepts : Prop) (ctx : ScriptContext)"
  | BlasterPredicatesImplyAccepts _ -> "(ctx : ScriptContext)"

let source_hypotheses_call_for theorem ~script_accepts =
  match theorem.conclusion with
  | BlasterAcceptsImplies _ ->
      Printf.sprintf "%s %s ctx"
        (diagnostic_theorem_name theorem.theorem_name "source_hypotheses")
        script_accepts
  | BlasterPredicatesImplyAccepts _ ->
      Printf.sprintf "%s ctx"
        (diagnostic_theorem_name theorem.theorem_name "source_hypotheses")

let source_hypotheses_call theorem =
  source_hypotheses_call_for theorem ~script_accepts:"scriptAccepts"

let hypotheses_call theorem =
  match theorem.conclusion with
  | BlasterAcceptsImplies _ ->
      Printf.sprintf "%s scriptAccepts ctx"
        (diagnostic_theorem_name theorem.theorem_name "hypotheses")
  | BlasterPredicatesImplyAccepts _ ->
      Printf.sprintf "%s ctx"
        (diagnostic_theorem_name theorem.theorem_name "hypotheses")

let source_hypotheses_exprs ~program theorem =
  match theorem.conclusion with
  | BlasterAcceptsImplies _ -> ["scriptAccepts"]
  | BlasterPredicatesImplyAccepts predicates ->
      List.map (predicate_expr ~program) predicates

let source_hypotheses_exprs_for ~program theorem ~script_accepts =
  match theorem.conclusion with
  | BlasterAcceptsImplies _ -> [script_accepts]
  | BlasterPredicatesImplyAccepts predicates ->
      List.map (predicate_expr ~program) predicates

let indexed_input_predicate_index = function
  | BlasterInputAtScriptHash (index, _)
  | BlasterInputAtScriptHashDatumFieldEquals (index, _, _, _)
  | BlasterInputAtScriptHashLovelaceTotalQuantity (index, _, _)
  | BlasterInputAtScriptHashAssetTotalQuantity (index, _, _, _, _)
  | BlasterCurrentSpendingUtxoIsInput index ->
      Some index
  | _ -> None

let indexed_output_predicate_index = function
  | BlasterOutputAtScriptHash (index, _)
  | BlasterOutputAtScriptHashDatumFieldEquals (index, _, _, _)
  | BlasterOutputAtScriptHashLovelaceTotalQuantity (index, _, _)
  | BlasterOutputAtScriptHashAssetTotalQuantity (index, _, _, _, _)
  | BlasterOutputAtAddress (index, _)
  | BlasterOutputAtAddressLovelaceAtLeast (index, _, _)
  | BlasterOutputAtAddressAssetTotalQuantity (index, _, _, _, _) ->
      Some index
  | _ -> None

let max_indexed_output_index theorem =
  let predicates =
    match theorem.conclusion with
    | BlasterAcceptsImplies predicates
    | BlasterPredicatesImplyAccepts predicates ->
        predicates
  in
  predicates
  |> List.filter_map indexed_output_predicate_index
  |> List.fold_left max 0

let theorem_prefers_opaque_output_tail theorem =
  match theorem.conclusion with
  | BlasterAcceptsImplies _ -> false
  | BlasterPredicatesImplyAccepts predicates ->
      let has_first_output_datum_witness =
        List.exists
          (function
            | BlasterOutputAtScriptHashDatumFieldEquals (0, _, _, _) ->
                true
            | _ -> false)
          predicates
      in
      let has_later_script_value_witness =
        List.exists
          (function
            | BlasterOutputAtScriptHashLovelaceTotalQuantity
                (index, _, _) ->
                index > 0
            | _ -> false)
          predicates
      in
      let has_later_address_witness =
        List.exists
          (function
            | BlasterOutputAtAddress (index, _)
            | BlasterOutputAtAddressLovelaceAtLeast (index, _, _) ->
                index > 0
            | _ -> false)
          predicates
      in
      has_first_output_datum_witness
      && has_later_script_value_witness
      && has_later_address_witness

let max_indexed_input_index theorem =
  let predicates =
    match theorem.conclusion with
    | BlasterAcceptsImplies predicates
    | BlasterPredicatesImplyAccepts predicates ->
        predicates
  in
  predicates
  |> List.filter_map indexed_input_predicate_index
  |> List.fold_left max 0

let input_datum_record_name index =
  if index = 0 then "inputDatum"
  else Printf.sprintf "inputDatum%d" (index + 1)

let input_out_ref_record_name index =
  if index = 0 then "inputOutRef"
  else Printf.sprintf "inputOutRef%d" (index + 1)

let output_datum_record_name index =
  if index = 0 then "outputDatum"
  else Printf.sprintf "outputDatum%d" (index + 1)

let indexed_input_datum_field_source_facts theorem =
  match theorem.conclusion with
  | BlasterPredicatesImplyAccepts predicates ->
      predicates
      |> List.mapi (fun index predicate ->
           match predicate with
           | BlasterInputAtScriptHashDatumFieldEquals
               (input_index, _, field_index, _) ->
               Some
                 ( input_index,
                   field_index,
                   Printf.sprintf "hSource%d" (index + 1) )
           | _ -> None)
      |> List.filter_map (fun fact -> fact)
  | BlasterAcceptsImplies _ -> []

let indexed_output_datum_field_source_facts theorem =
  match theorem.conclusion with
  | BlasterPredicatesImplyAccepts predicates ->
      predicates
      |> List.mapi (fun index predicate ->
           match predicate with
           | BlasterOutputAtScriptHashDatumFieldEquals
               (output_index, _, field_index, _) ->
               Some
                 ( output_index,
                   field_index,
                   Printf.sprintf "hSource%d" (index + 1) )
           | _ -> None)
      |> List.filter_map (fun fact -> fact)
  | BlasterAcceptsImplies _ -> []

let indexed_output_source_fact_projection_blocks
    ?(max_output_projection_index = max_int) theorem =
  match theorem.conclusion with
  | BlasterAcceptsImplies _ -> ("", "")
  | BlasterPredicatesImplyAccepts predicates ->
      let output_projection_lines predicate lines =
        match indexed_output_predicate_index predicate with
        | Some output_index
          when output_index >= max_output_projection_index ->
            []
        | _ -> lines
      in
      let projection_lines, clear_lines =
        predicates
        |> List.mapi (fun index predicate ->
             let fact_name = Printf.sprintf "hSource%d" (index + 1) in
             match predicate with
             | BlasterInputAtScriptHash _ ->
                 Some
                   ( [ Printf.sprintf
                         "    try have %sIndexedInput := %s\n"
                         fact_name
                         fact_name ],
                     Printf.sprintf "    try clear %s\n" fact_name )
             | BlasterInputAtScriptHashDatumFieldEquals _ ->
                 Some
                   ( [ Printf.sprintf
                         "    try have %sIndexedScript := %s.left\n"
                         fact_name
                         fact_name;
                       Printf.sprintf
                         "    try have %sIndexedDatumField := %s.right\n"
                         fact_name
                         fact_name ],
                     Printf.sprintf "    try clear %s\n" fact_name )
             | BlasterInputAtScriptHashLovelaceTotalQuantity _ ->
                 Some
                   ( [ Printf.sprintf
                         "    try have %sIndexedScript := %s.left\n"
                         fact_name
                         fact_name;
                       Printf.sprintf
                         "    try have %sIndexedLovelace := %s.right\n"
                         fact_name
                         fact_name ],
                     Printf.sprintf "    try clear %s\n" fact_name )
             | BlasterInputAtScriptHashAssetTotalQuantity _ ->
                 Some
                   ( [ Printf.sprintf
                         "    try have %sIndexedScript := %s.left\n"
                         fact_name
                         fact_name;
                       Printf.sprintf
                         "    try have %sIndexedAsset := %s.right\n"
                         fact_name
                         fact_name ],
                     Printf.sprintf "    try clear %s\n" fact_name )
             | BlasterCurrentSpendingUtxoIsInput input_index ->
                 let input_ref_name =
                   input_out_ref_record_name input_index
                 in
                 Some
                   ( [ Printf.sprintf
                         "    try have %sIndexedOwnInput : %s = ownTxOutRef := by simpa using %s\n"
                         fact_name
                         input_ref_name
                         fact_name ],
                     Printf.sprintf "    try clear %s\n" fact_name )
             | BlasterOutputAtScriptHash _ ->
                 Some
                   ( output_projection_lines predicate
                       [ Printf.sprintf
                           "    try have %sIndexedOutput := %s\n"
                           fact_name
                           fact_name ],
                     Printf.sprintf "    try clear %s\n" fact_name )
             | BlasterOutputAtScriptHashDatumFieldEquals _ ->
                 Some
                   ( output_projection_lines predicate
                       [ Printf.sprintf
                           "    try have %sIndexedScript := %s.left\n"
                           fact_name
                           fact_name;
                         Printf.sprintf
                           "    try have %sIndexedDatumField := %s.right\n"
                           fact_name
                           fact_name ],
                     Printf.sprintf "    try clear %s\n" fact_name )
             | BlasterOutputAtScriptHashLovelaceTotalQuantity _ ->
                 Some
                   ( output_projection_lines predicate
                       [ Printf.sprintf
                           "    try have %sIndexedScript := %s.left\n"
                           fact_name
                           fact_name;
                         Printf.sprintf
                           "    try have %sIndexedLovelace := %s.right\n"
                           fact_name
                           fact_name ],
                     Printf.sprintf "    try clear %s\n" fact_name )
             | BlasterOutputAtScriptHashAssetTotalQuantity _ ->
                 Some
                   ( output_projection_lines predicate
                       [ Printf.sprintf
                           "    try have %sIndexedScript := %s.left\n"
                           fact_name
                           fact_name;
                         Printf.sprintf
                           "    try have %sIndexedAsset := %s.right\n"
                           fact_name
                           fact_name ],
                     Printf.sprintf "    try clear %s\n" fact_name )
             | BlasterOutputAtAddress _
             | BlasterOutputAtAddressLovelaceAtLeast _ ->
                 Some
                   ( output_projection_lines predicate
                       [ Printf.sprintf
                           "    try have %sIndexedOutput := %s\n"
                           fact_name
                           fact_name ],
                     Printf.sprintf "    try clear %s\n" fact_name )
             | BlasterOutputAtAddressAssetTotalQuantity _ ->
                 Some
                   ( output_projection_lines predicate
                       [ Printf.sprintf
                           "    try have %sIndexedAddress := %s.left\n"
                           fact_name
                           fact_name;
                         Printf.sprintf
                           "    try have %sIndexedAsset := %s.right\n"
                           fact_name
                           fact_name ],
                     Printf.sprintf "    try clear %s\n" fact_name )
             | _ -> None)
        |> List.filter_map (fun projection -> projection)
        |> List.split
      in
      let projection_lines = List.concat projection_lines in
      if projection_lines = [] then
        ("", "")
      else
        ( "  all_goals\n" ^ String.concat "" projection_lines,
          "  all_goals\n" ^ String.concat "" clear_lines )

let indexed_projection_lemma ~name ~params ~source ~unfold_name ~target
    ~projection =
  Printf.sprintf
    {|theorem %s %s :
  %s -> %s := by
  intro h
  unfold %s at h
  exact %s
|}
    name
    params
    source
    target
    unfold_name
    projection

let diagnostic_hypothesis_projection_defs ~program theorem valid_context =
  let valid_context_name =
    diagnostic_theorem_name theorem.theorem_name "valid_context"
  in
  let source_hypotheses_name =
    diagnostic_theorem_name theorem.theorem_name "source_hypotheses"
  in
  let hypotheses_name =
    diagnostic_theorem_name theorem.theorem_name "hypotheses"
  in
  let source_hypotheses = source_hypotheses_exprs ~program theorem in
  let source_params = projection_theorem_params theorem in
  let source_call = source_hypotheses_call theorem in
  let hypotheses_call = hypotheses_call theorem in
  let bundle_projection suffix target projection =
    indexed_projection_lemma
      ~name:(diagnostic_theorem_name theorem.theorem_name suffix)
      ~params:source_params
      ~source:hypotheses_call
      ~unfold_name:hypotheses_name
      ~target
      ~projection
  in
  let bundle_lemmas =
    [ bundle_projection "hypotheses_valid_context"
        (Printf.sprintf "%s ctx" valid_context_name)
        "h.left";
      bundle_projection "hypotheses_source_hypotheses"
        source_call
        "h.right" ]
  in
  let valid_context_lemmas =
    valid_context
    |> List.mapi (fun index guard ->
         indexed_projection_lemma
           ~name:
             (diagnostic_theorem_name theorem.theorem_name
                (Printf.sprintf "valid_context_hypothesis_%d" (index + 1)))
           ~params:"(ctx : ScriptContext)"
           ~source:(Printf.sprintf "%s ctx" valid_context_name)
           ~unfold_name:valid_context_name
           ~target:guard
           ~projection:
             (conjunction_projection "h" (List.length valid_context) index))
  in
  let source_lemmas =
    source_hypotheses
    |> List.mapi (fun index hypothesis ->
         indexed_projection_lemma
           ~name:
             (diagnostic_theorem_name theorem.theorem_name
                (Printf.sprintf "source_hypothesis_%d" (index + 1)))
           ~params:source_params
           ~source:source_call
           ~unfold_name:source_hypotheses_name
           ~target:hypothesis
           ~projection:
             (conjunction_projection "h" (List.length source_hypotheses)
                index))
  in
  bundle_lemmas @ valid_context_lemmas @ source_lemmas
  |> String.concat "\n\n"

let theorem_projection_args theorem ~script_accepts =
  match theorem.conclusion with
  | BlasterAcceptsImplies _ -> Printf.sprintf "%s ctx" script_accepts
  | BlasterPredicatesImplyAccepts _ -> "ctx"

let theorem_have_line name typ expr =
  Printf.sprintf
    "  have %s :\n      %s :=\n    %s\n"
    name typ expr

let theorem_hypothesis_is_integer_equals hypothesis =
  string_has_prefix
    ~prefix:"cabolIntegerEquals "
    (String.trim hypothesis)

let theorem_source_fact_name index hypothesis =
  if theorem_hypothesis_is_integer_equals hypothesis then
    Printf.sprintf "hSource%dEq" (index + 1)
  else
    Printf.sprintf "hSource%d" (index + 1)

let theorem_can_clear_projection_facts ~program theorem =
  match theorem.conclusion with
  | BlasterPredicatesImplyAccepts _ ->
      entry_paragraph_is_unconditional_accept program
  | BlasterAcceptsImplies _ -> false

let theorem_can_clear_valid_context_facts theorem =
  match theorem.conclusion with
  | BlasterPredicatesImplyAccepts _ -> true
  | BlasterAcceptsImplies _ -> false

let theorem_should_preserve_valid_context_fact ~program theorem guard =
  let guard = String.trim guard in
  let preserve_current_redeemer =
    theorem_purpose program theorem = Spending
  in
  string_contains ~needle:"ctx.scriptContextScriptInfo" guard
  (* Spending structural splits simp `cabolValidOutputs` even when the
     theorem body never mentions outputs (ctf-02 after OCCURS-1 pin).
     Clearing it then simping it yields Unknown identifier. *)
  || String.equal guard "cabolValidOutputs ctx"
  || (preserve_current_redeemer
      && string_contains ~needle:"cabolCurrentRedeemerPresent ctx" guard)
  || string_contains ~needle:"cabolSpendingInputDatumValid ctx" guard
  || string_contains ~needle:"cabolSpendingOwnInputPresent ctx" guard
  || string_has_prefix ~prefix:"(match ctx.scriptContextTxInfo" guard
  ||
  (string_has_prefix ~prefix:"(match " guard
   &&
   (string_contains ~needle:"PathField" guard
    || string_contains ~needle:"cabolSpendingDatum" guard
    || string_contains ~needle:"ctx.scriptContextRedeemer" guard
    || string_contains ~needle:"ownTxOutRef" guard))

let theorem_projection_fact_lines ~program ~applied_name theorem =
  let valid_context = valid_context_guards ~program theorem in
  let script_accepts =
    Printf.sprintf "(isSuccessful (%s.prop ctx))" applied_name
  in
  let args = theorem_projection_args theorem ~script_accepts in
  let valid_context_name =
    diagnostic_theorem_name theorem.theorem_name "valid_context"
  in
  let source_call =
    source_hypotheses_call_for theorem ~script_accepts
  in
  let source_hypotheses =
    source_hypotheses_exprs_for ~program theorem ~script_accepts
  in
  let base_facts =
    [ theorem_have_line "hValidContext"
        (Printf.sprintf "%s ctx" valid_context_name)
        (Printf.sprintf "%s %s hHypotheses"
           (diagnostic_theorem_name theorem.theorem_name
              "hypotheses_valid_context")
           args);
      theorem_have_line "hSourceHypotheses"
        source_call
        (Printf.sprintf "%s %s hHypotheses"
           (diagnostic_theorem_name theorem.theorem_name
              "hypotheses_source_hypotheses")
           args) ]
  in
  let valid_facts =
    valid_context
    |> List.mapi (fun index guard ->
         theorem_have_line
           (Printf.sprintf "hValidContext%d" (index + 1))
           guard
           (Printf.sprintf "%s ctx hValidContext"
              (diagnostic_theorem_name theorem.theorem_name
                 (Printf.sprintf "valid_context_hypothesis_%d"
                    (index + 1)))))
  in
  let source_facts =
    source_hypotheses
    |> List.mapi (fun index hypothesis ->
         let source_name = Printf.sprintf "hSource%d" (index + 1) in
         let base =
           theorem_have_line
             source_name
             hypothesis
             (Printf.sprintf "%s %s hSourceHypotheses"
                (diagnostic_theorem_name theorem.theorem_name
                   (Printf.sprintf "source_hypothesis_%d" (index + 1)))
                args)
         in
         if theorem_hypothesis_is_integer_equals hypothesis then
           base
           ^ Printf.sprintf
               "  have %s :=\n    cabolIntegerEquals_eq _ _ %s\n  clear %s\n"
               (theorem_source_fact_name index hypothesis)
               source_name
               source_name
         else
           base)
  in
  let clear_projection_facts =
    let valid_names =
      if theorem_can_clear_valid_context_facts theorem then
        valid_context
        |> List.mapi (fun index guard ->
             if
               theorem_should_preserve_valid_context_fact
                 ~program
                 theorem
                 guard
             then
               None
             else
               Some
                 (Printf.sprintf "hValidContext%d" (index + 1)))
        |> List.filter_map (fun name -> name)
      else
        []
    in
    let source_names =
      if theorem_can_clear_projection_facts ~program theorem then
        source_hypotheses
        |> List.mapi (fun index hypothesis ->
             theorem_source_fact_name index hypothesis)
      else
        []
    in
    match valid_names @ source_names with
    | [] -> ""
    | names ->
        Printf.sprintf
          "  clear %s\n"
          (String.concat " " names)
  in
  base_facts @ valid_facts @ source_facts
  |> String.concat ""
  |> fun facts ->
  facts ^ "  clear hHypotheses hValidContext hSourceHypotheses\n"
  ^ clear_projection_facts

let theorem_minting_script_info_split_lines ~program ~applied_name theorem =
  let valid_context = valid_context_guards ~program theorem in
  let script_accepts =
    Printf.sprintf "(isSuccessful (%s.prop ctx))" applied_name
  in
  let source_hypotheses =
    source_hypotheses_exprs_for ~program theorem ~script_accepts
  in
  let valid_fact_names pred =
    valid_context
    |> List.mapi (fun index guard ->
         if pred guard then
           Some (Printf.sprintf "hValidContext%d" (index + 1))
         else
           None)
    |> List.filter_map (fun name -> name)
  in
  let source_fact_names pred =
    source_hypotheses
    |> List.mapi (fun index hypothesis ->
         if pred hypothesis then
           Some (theorem_source_fact_name index hypothesis)
         else
           None)
    |> List.filter_map (fun name -> name)
  in
  let script_info_facts =
    valid_fact_names (fun guard ->
        string_contains ~needle:"ctx.scriptContextScriptInfo" guard)
    @ source_fact_names (fun hypothesis ->
          string_contains ~needle:"ownCurrencySymbol ctx" hypothesis
          || string_contains ~needle:"ctx.scriptContextScriptInfo"
               hypothesis)
  in
  let output_facts =
    valid_fact_names (fun guard ->
        string_contains ~needle:"ctx.scriptContextTxInfo.txInfoOutputs"
          guard)
    @ source_fact_names (fun hypothesis ->
          string_contains ~needle:"ctx.scriptContextTxInfo.txInfoOutputs"
            hypothesis)
  in
  let input_facts =
    valid_fact_names (fun guard ->
        string_contains ~needle:"ctx.scriptContextTxInfo.txInfoInputs" guard)
    @ source_fact_names (fun hypothesis ->
          string_contains ~needle:"ctx.scriptContextTxInfo.txInfoInputs"
            hypothesis)
  in
  let has_input_bound_guard =
    List.exists
      (fun guard ->
        string_contains ~needle:"ctx.scriptContextTxInfo.txInfoInputs" guard
        && string_contains ~needle:"inputBoundRest1" guard)
      valid_context
  in
  let script_info_split =
    match script_info_facts with
    | [] -> ""
    | facts ->
        Printf.sprintf
          "  cases ctx\n  rename_i txInfo redeemer scriptInfo\n  cases scriptInfo <;>\n    simp at %s ⊢\n  rename_i currentPolicy\n"
          (String.concat " " facts)
  in
  (* Minting residual CEK needs a concrete inputs spine when source hyps
     constrain inputs (e.g. bank-06 first-at-bank-script). Without the
     split, SMT finds abstract TxInfo!val!0 models that falsify residual
     while still satisfying Lean hyps (measured 2026-07-30). *)
  let input_split =
    match has_input_bound_guard, input_facts, script_info_split with
    | true, facts, split when split <> "" && facts <> [] ->
        (* Use <;> style (not `cases … with`) so the singleton-input branch
           remains open for the trailing all_goals blaster, matching spending
           input_split. Empty / length≥2 branches close via try contradiction
           against source/bound hyps (measured bank-06 fix 2026-07-30). *)
        let fact_names = String.concat " " facts in
        Printf.sprintf
          "  cases txInfo\n  rename_i txInfoInputs txInfoReferenceInputs txInfoOutputs txInfoFee txInfoMint txInfoTxCerts txInfoWdrl txInfoValidRange txInfoSignatories txInfoRedeemers txInfoData txInfoId txInfoVotes txInfoProposalProcedures txInfoCurrentTreasuryAmount txInfoTreasuryDonation\n  cases txInfoInputs <;>\n    simp at %s ⊢\n  try contradiction\n  rename_i inputData1 inputBoundRest\n  cases inputBoundRest <;>\n    simp at %s ⊢\n  try contradiction\n"
          fact_names
          fact_names
    | _ -> ""
  in
  let output_split =
    match output_facts with
    | [] -> ""
    | facts ->
        let fact_names = String.concat " " facts in
        (* If input_split already cased txInfo, only case outputs. *)
        if input_split <> "" then
          Printf.sprintf
            "  cases txInfoOutputs <;>\n    simp at %s ⊢\n  rename_i outputData2 outputRest2\n  rcases outputData2 with ⟨outputAddress2, outputValue2, outputDatum2, outputRefScript2⟩\n  simp at %s ⊢\n"
            fact_names
            fact_names
        else
          Printf.sprintf
            "  cases txInfo\n  rename_i txInfoInputs txInfoReferenceInputs txInfoOutputs txInfoFee txInfoMint txInfoTxCerts txInfoWdrl txInfoValidRange txInfoSignatories txInfoRedeemers txInfoData txInfoId txInfoVotes txInfoProposalProcedures txInfoCurrentTreasuryAmount txInfoTreasuryDonation\n  cases txInfoOutputs <;>\n    simp at %s ⊢\n  rename_i outputData2 outputRest2\n  rcases outputData2 with ⟨outputAddress2, outputValue2, outputDatum2, outputRefScript2⟩\n  simp at %s ⊢\n"
            fact_names
            fact_names
  in
  script_info_split ^ input_split ^ output_split

let theorem_structural_split_lines ~program ~applied_name theorem =
  match theorem_purpose program theorem with
  | Minting ->
      theorem_minting_script_info_split_lines ~program ~applied_name theorem
  | Spending ->
    let valid_context = valid_context_guards ~program theorem in
    let script_accepts =
      Printf.sprintf "(isSuccessful (%s.prop ctx))" applied_name
    in
    let source_hypotheses =
      source_hypotheses_exprs_for ~program theorem ~script_accepts
    in
    let has_input_bound_guard =
      List.exists
        (fun guard ->
          string_contains ~needle:"ctx.scriptContextTxInfo.txInfoInputs"
            guard
          && string_contains ~needle:"inputBoundRest1" guard)
        valid_context
    in
    let has_output_bound_guard =
      List.exists
        (fun guard ->
          string_contains ~needle:"ctx.scriptContextTxInfo.txInfoOutputs"
            guard
          && string_contains ~needle:"outputBoundRest1" guard)
        valid_context
    in
    (* Spending without OCCURS-bound inputs/outputs (e.g. ctf-02 vesting)
       previously emitted *no* structural splits, leaving blaster on fully
       abstract ScriptContext residual → unsolved goals (measured 2026-07-30).
       Emit a minimal scriptInfo/datum/redeemer split in that case. *)
    if not (has_input_bound_guard || has_output_bound_guard) then
      let valid_fact_names pred =
        valid_context
        |> List.mapi (fun index guard ->
             if pred guard then
               Some (Printf.sprintf "hValidContext%d" (index + 1))
             else
               None)
        |> List.filter_map (fun name -> name)
      in
      let script_info_facts =
        valid_fact_names (fun guard ->
            string_contains ~needle:"ctx.scriptContextScriptInfo" guard
            || string_contains ~needle:"cabolCurrentRedeemerPresent" guard
            || string_contains ~needle:"cabolSpendingDatum" guard
            || string_contains ~needle:"cabolSpendingInputDatumValid" guard
            || string_contains ~needle:"cabolSpendingOwnInputPresent" guard
            || string_contains ~needle:"cabolDatum" guard
            || string_contains ~needle:"cabolRedeemer" guard)
      in
      let source_fact_names =
        source_hypotheses
        |> List.mapi (fun index _ ->
             theorem_source_fact_name index
               (List.nth source_hypotheses index))
      in
      let all_facts =
        script_info_facts @ source_fact_names
        |> List.sort_uniq String.compare
      in
      let fact_names =
        match all_facts with
        | [] -> "⊢"
        | names -> String.concat " " names ^ " ⊢"
      in
      Printf.sprintf
        "  cases ctx\n  rename_i txInfo redeemer scriptInfo\n  cases txInfo\n  rename_i txInfoInputs txInfoReferenceInputs txInfoOutputs txInfoFee txInfoMint txInfoTxCerts txInfoWdrl txInfoValidRange txInfoSignatories txInfoRedeemers txInfoData txInfoId txInfoVotes txInfoProposalProcedures txInfoCurrentTreasuryAmount txInfoTreasuryDonation\n  cases scriptInfo <;>\n    simp at %s\n  rename_i ownTxOutRef ownDatum\n  all_goals\n    cases ownDatum <;>\n      try simp at %s\n    try contradiction\n  all_goals\n    try rename_i spendingDatum\n    try cases spendingDatum <;>\n      try simp at %s\n    try contradiction\n    try rename_i spendingDatumTag spendingDatumFields\n  all_goals\n    try cases spendingDatumFields <;>\n      try simp at %s\n    try contradiction\n    try rename_i spendingDatumField_0 spendingDatumFieldRest\n  all_goals\n    try cases spendingDatumFieldRest <;>\n      try simp at %s\n    try contradiction\n    try rename_i spendingDatumField_1 spendingDatumFieldRest1\n  all_goals\n    cases redeemer\n  all_goals\n    try simp at %s\n    try contradiction\n    try rename_i redeemerTag redeemerFields\n  all_goals\n    try cases redeemerFields <;>\n      try simp at %s\n    try contradiction\n  all_goals\n    try cases txInfoInputs <;>\n      try simp at %s\n    try contradiction\n    try rename_i inputData1 inputRest\n  all_goals\n    try cases inputRest <;>\n      try simp at %s\n    try contradiction\n  all_goals\n    try (rcases inputData1 with ⟨inputOutRef, inputResolved⟩)\n    try (rcases inputResolved with ⟨inputAddress, inputValue, inputDatum, inputRefScript⟩)\n    try simp at %s\n"
        fact_names
        fact_names
        fact_names
        fact_names
        fact_names
        fact_names
        fact_names
        fact_names
        fact_names
        fact_names
    else
      let valid_fact_names pred =
        valid_context
        |> List.mapi (fun index guard ->
             if pred guard then
               Some (Printf.sprintf "hValidContext%d" (index + 1))
             else
               None)
        |> List.filter_map (fun name -> name)
      in
      let source_fact_names pred =
        source_hypotheses
        |> List.mapi (fun index hypothesis ->
             if pred hypothesis then
               Some (theorem_source_fact_name index hypothesis)
             else
               None)
        |> List.filter_map (fun name -> name)
      in
      let input_facts =
        valid_fact_names (fun guard ->
            string_contains ~needle:"ctx.scriptContextTxInfo.txInfoInputs"
              guard)
        @ source_fact_names (fun hypothesis ->
              string_contains ~needle:"ctx.scriptContextTxInfo.txInfoInputs"
                hypothesis)
      in
      let output_facts =
        valid_fact_names (fun guard ->
            string_contains ~needle:"ctx.scriptContextTxInfo.txInfoOutputs"
              guard
            || String.equal guard "cabolValidOutputs ctx")
        @ source_fact_names (fun hypothesis ->
              string_contains ~needle:"ctx.scriptContextTxInfo.txInfoOutputs"
                hypothesis)
      in
      let script_info_facts =
        valid_fact_names (fun guard ->
            string_contains ~needle:"ctx.scriptContextScriptInfo" guard
            || string_contains ~needle:"cabolCurrentRedeemerPresent" guard
            || string_contains ~needle:"cabolSpendingDatum" guard
            || string_contains ~needle:"cabolSpendingInputDatumValid" guard
            || string_contains ~needle:"cabolSpendingOwnInputPresent" guard)
        @ source_fact_names (fun hypothesis ->
              string_contains ~needle:"ctx.scriptContextTxInfo" hypothesis
              || string_contains ~needle:"cabolCurrentDatum" hypothesis)
      in
      let simp_line_with_indent indent names =
        Printf.sprintf "%ssimp at %s ⊢\n" indent
          (String.concat " " names)
      in
      let simp_line names =
        simp_line_with_indent "    " names
      in
      let input_split_count =
        let indexed_slots = max_indexed_input_index theorem + 1 in
        match inputs_occurs_bound program with
        | Some limit -> max indexed_slots limit
        | None -> indexed_slots
      in
      let output_split_count =
        let indexed_slots = max_indexed_output_index theorem + 1 in
        match outputs_occurs_bound program with
        | Some limit -> max indexed_slots limit
        | None -> indexed_slots
      in
      let output_split_count =
        if theorem_prefers_opaque_output_tail theorem then
          1
        else
          output_split_count
      in
      let has_indexed_output_predicate =
        let predicates =
          match theorem.conclusion with
          | BlasterAcceptsImplies predicates
          | BlasterPredicatesImplyAccepts predicates ->
              predicates
        in
        List.exists
          (fun predicate ->
            Option.is_some (indexed_output_predicate_index predicate))
          predicates
      in
      let has_indexed_output_datum_field_predicate =
        indexed_output_datum_field_source_facts theorem <> []
      in
      let suppress_broad_address_split =
        (not has_indexed_output_predicate)
        && input_split_count > 1
        && output_split_count >= 3
        && List.exists
             (string_contains ~needle:"cabolOutputAddressMatches")
             source_hypotheses
      in
      let suppress_output_address_list_split_simp =
        suppress_broad_address_split
        && List.exists
             (string_contains ~needle:"cabolHasScriptAddress")
             source_hypotheses
      in
      let suppress_split_time_source_hypothesis hypothesis =
        suppress_output_address_list_split_simp
        && string_contains ~needle:"cabolOutputAddressMatches" hypothesis
      in
      let script_info_split_facts =
        valid_fact_names (fun guard ->
            string_contains ~needle:"ctx.scriptContextScriptInfo" guard
            || string_contains ~needle:"cabolCurrentRedeemerPresent" guard
            || string_contains ~needle:"cabolSpendingDatum" guard
            || string_contains ~needle:"cabolSpendingInputDatumValid" guard
            || string_contains ~needle:"cabolSpendingOwnInputPresent" guard)
        @ source_fact_names (fun hypothesis ->
              (string_contains ~needle:"ctx.scriptContextTxInfo" hypothesis
               || string_contains ~needle:"cabolCurrentDatum" hypothesis)
              && not (suppress_split_time_source_hypothesis hypothesis))
      in
      let output_list_split_facts =
        valid_fact_names (fun guard ->
            string_contains ~needle:"ctx.scriptContextTxInfo.txInfoOutputs"
              guard
            || String.equal guard "cabolValidOutputs ctx")
        @ source_fact_names (fun hypothesis ->
              string_contains ~needle:"ctx.scriptContextTxInfo.txInfoOutputs"
                hypothesis
              && not (suppress_split_time_source_hypothesis hypothesis))
      in
      let declared_redeemer_fields = redeemer_record_fields program in
      let referenced_redeemer_lean_names =
        declared_redeemer_fields
        |> List.concat_map theorem_field_qualified_lean_names
        |> List.filter (fun lean_name ->
             List.exists
               (string_contains_lean_identifier ~needle:lean_name)
               (valid_context @ source_hypotheses))
        |> List.sort_uniq String.compare
      in
      let text_mentions_redeemer_field_accessor text =
        List.exists
          (fun lean_name ->
            string_contains_lean_identifier ~needle:lean_name text)
          referenced_redeemer_lean_names
      in
      let source_mentions_lean_name lean_name =
        List.exists
          (string_contains_lean_identifier ~needle:lean_name)
          source_hypotheses
      in
      let theorem_source_mentions_typed_redeemer_field_as_data =
        List.exists
          (fun field ->
            match field.theorem_field_kind with
            | None -> false
            | Some _ ->
                let operand = theorem_field_operand field in
                let data_name = placeholder_data_operand_name operand in
                let typed_names =
                  theorem_field_lean_names_for_operand field operand
                  |> List.filter (fun lean_name -> lean_name <> data_name)
                in
                source_mentions_lean_name data_name
                && List.exists source_mentions_lean_name typed_names)
          declared_redeemer_fields
      in
      let theorem_text_mentions_redeemer =
        List.exists
          (fun text ->
            string_contains ~needle:"ctx.scriptContextRedeemer" text
            || string_contains ~needle:"cabolCurrentRedeemer" text
            || string_contains ~needle:"cabolRedeemer" text
            || text_mentions_redeemer_field_accessor text)
          (valid_context @ source_hypotheses)
      in
      let theorem_source_mentions_redeemer =
        List.exists
          (fun hypothesis ->
            string_contains ~needle:"ctx.scriptContextRedeemer" hypothesis
            || string_contains ~needle:"cabolCurrentRedeemer" hypothesis)
          source_hypotheses
        || List.exists text_mentions_redeemer_field_accessor
             source_hypotheses
        || theorem_source_mentions_typed_redeemer_field_as_data
      in
      let referenced_redeemer_fields =
        if
          theorem_source_mentions_redeemer && theorem_text_mentions_redeemer
        then
          declared_redeemer_fields
        else
          []
      in
      let source_fact_names_with_projections pred =
        let predicates =
          match theorem.conclusion with
          | BlasterAcceptsImplies predicates
          | BlasterPredicatesImplyAccepts predicates ->
              predicates
        in
        let rec loop index hypotheses predicates =
          match hypotheses, predicates with
          | hypothesis :: rest_hypotheses, predicate :: rest_predicates ->
              let names =
                if pred hypothesis then
                  let fact_name =
                    theorem_source_fact_name index hypothesis
                  in
                  let projected_names =
                    match theorem.conclusion, predicate with
                    | BlasterPredicatesImplyAccepts _,
                      BlasterInputAtScriptHash _ ->
                        [ fact_name ^ "IndexedInput" ]
                    | BlasterPredicatesImplyAccepts _,
                      BlasterInputAtScriptHashDatumFieldEquals _ ->
                        [ fact_name ^ "IndexedScript";
                          fact_name ^ "IndexedDatumField" ]
                    | BlasterPredicatesImplyAccepts _,
                      BlasterInputAtScriptHashLovelaceTotalQuantity _ ->
                        [ fact_name ^ "IndexedScript";
                          fact_name ^ "IndexedLovelace" ]
                    | BlasterPredicatesImplyAccepts _,
                      BlasterInputAtScriptHashAssetTotalQuantity _ ->
                        [ fact_name ^ "IndexedScript";
                          fact_name ^ "IndexedAsset" ]
                    | BlasterPredicatesImplyAccepts _,
                      BlasterCurrentSpendingUtxoIsInput _ ->
                        [ fact_name ^ "IndexedOwnInput" ]
                    | BlasterPredicatesImplyAccepts _,
                      BlasterOutputAtScriptHash _ ->
                        (match indexed_output_predicate_index predicate with
                         | Some output_index
                           when output_index >= output_split_count ->
                             []
                         | _ -> [ fact_name ^ "IndexedOutput" ])
                    | BlasterPredicatesImplyAccepts _,
                      BlasterOutputAtScriptHashDatumFieldEquals _ ->
                        (match indexed_output_predicate_index predicate with
                         | Some output_index
                           when output_index >= output_split_count ->
                             []
                         | _ ->
                             [ fact_name ^ "IndexedScript";
                               fact_name ^ "IndexedDatumField" ])
                    | BlasterPredicatesImplyAccepts _,
                      BlasterOutputAtScriptHashLovelaceTotalQuantity _ ->
                        (match indexed_output_predicate_index predicate with
                         | Some output_index
                           when output_index >= output_split_count ->
                             []
                         | _ ->
                             [ fact_name ^ "IndexedScript";
                               fact_name ^ "IndexedLovelace" ])
                    | BlasterPredicatesImplyAccepts _,
                      BlasterOutputAtScriptHashAssetTotalQuantity _ ->
                        (match indexed_output_predicate_index predicate with
                         | Some output_index
                           when output_index >= output_split_count ->
                             []
                         | _ ->
                             [ fact_name ^ "IndexedScript";
                               fact_name ^ "IndexedAsset" ])
                    | BlasterPredicatesImplyAccepts _,
                      (BlasterOutputAtAddress _
                      | BlasterOutputAtAddressLovelaceAtLeast _) ->
                        (match indexed_output_predicate_index predicate with
                         | Some output_index
                           when output_index >= output_split_count ->
                             []
                         | _ -> [ fact_name ^ "IndexedOutput" ])
                    | BlasterPredicatesImplyAccepts _,
                      BlasterOutputAtAddressAssetTotalQuantity _ ->
                        (match indexed_output_predicate_index predicate with
                         | Some output_index
                           when output_index >= output_split_count ->
                             []
                         | _ ->
                             [ fact_name ^ "IndexedAddress";
                               fact_name ^ "IndexedAsset" ])
                    | _ -> []
                  in
                  fact_name :: projected_names
                else
                  []
              in
              names @ loop (index + 1) rest_hypotheses rest_predicates
          | _ -> []
        in
        loop 0 source_hypotheses predicates
        |> List.sort_uniq String.compare
      in
      let indexed_projection_names =
        source_fact_names_with_projections (fun _ -> true)
        |> List.filter (fun name ->
             string_contains ~needle:"Indexed" name)
      in
      let script_info_split =
        match script_info_split_facts with
        | [] -> ""
        | facts ->
            Printf.sprintf
              "  cases scriptInfo <;>\n%s  rename_i ownTxOutRef ownDatum\n"
              (simp_line facts)
      in
      let input_split =
        match has_input_bound_guard, input_facts with
        | false, _ | _, [] -> ""
        | true, facts ->
            let rec tail_splits indent index rest_name =
              let child_indent = indent ^ "  " in
              let body_indent = indent ^ "      " in
              let split_simp =
                simp_line_with_indent child_indent facts
              in
              if index >= input_split_count then
                Printf.sprintf
                  "%sall_goals\n%s  cases %s <;>\n%s%s  try contradiction\n"
                  indent
                  indent
                  rest_name
                  split_simp
                  indent
              else
                let data_name = Printf.sprintf "inputData%d" (index + 1) in
                let next_rest_name =
                  Printf.sprintf "inputRest%d" (index + 1)
                in
                Printf.sprintf
                  "%sall_goals\n%s  cases %s <;>\n%s%s  try contradiction\n%s  all_goals\n%s    try (\n%s      rename_i %s %s\n%s%s    )\n"
                  indent
                  indent
                  rest_name
                  split_simp
                  indent
                  indent
                  indent
                  indent
                  data_name
                  next_rest_name
                  (tail_splits body_indent (index + 1) next_rest_name)
                  indent
            in
            Printf.sprintf
              "  cases txInfoInputs <;>\n%s  try contradiction\n  rename_i inputData1 inputRest\n%s"
              (simp_line facts)
              (tail_splits "  " 1 "inputRest")
      in
      let output_split =
        match has_output_bound_guard, output_list_split_facts with
        | false, _ | _, [] -> ""
        | true, facts ->
            let rec tail_splits indent index rest_name =
              let child_indent = indent ^ "  " in
              let body_indent = indent ^ "      " in
              let split_simp =
                simp_line_with_indent child_indent facts
              in
              if index >= output_split_count then
                Printf.sprintf
                  "%sall_goals\n%s  cases %s <;>\n%s%s  try contradiction\n"
                  indent
                  indent
                  rest_name
                  split_simp
                  indent
              else
                let data_name =
                  Printf.sprintf "outputData%d" (index + 1)
                in
                let next_rest_name =
                  Printf.sprintf "outputRest%d" (index + 1)
                in
                Printf.sprintf
                  "%sall_goals\n%s  cases %s <;>\n%s%s  try contradiction\n%s  all_goals\n%s    try (\n%s      rename_i %s %s\n%s%s    )\n"
                  indent
                  indent
                  rest_name
                  split_simp
                  indent
                  indent
                  indent
                  indent
                  data_name
                  next_rest_name
                  (tail_splits body_indent (index + 1) next_rest_name)
                  indent
            in
            let split_simp = simp_line_with_indent "      " facts in
            let tail_split = tail_splits "  " 1 "outputRest" in
            Printf.sprintf
              "  all_goals\n    cases txInfoOutputs <;>\n%s    try contradiction\n    rename_i outputData1 outputRest\n%s"
              split_simp
              tail_split
      in
      let record_facts =
        script_info_facts @ input_facts @ output_facts
        |> List.sort_uniq String.compare
      in
      let transparent_datum_facts =
        valid_fact_names (fun guard ->
            string_contains
              ~needle:"inputData1.txInInfoResolved.txOutDatum"
              guard)
      in
      let record_split =
        match record_facts with
        | [] -> ""
        | facts ->
            let input_record_split =
              if has_input_bound_guard && input_facts <> [] then
                let extra_input_splits =
                  List.init (max 0 (input_split_count - 1)) (fun i ->
                      let index = i + 2 in
                      Printf.sprintf
                        "    try (rcases inputData%d with ⟨inputOutRef%d, inputResolved%d⟩)\n    try (rcases inputResolved%d with ⟨inputAddress%d, inputValue%d, inputDatum%d, inputRefScript%d⟩)\n"
                        index index index index index index index index)
                  |> String.concat ""
                in
                "    rcases inputData1 with ⟨inputOutRef, inputResolved⟩\n    rcases inputResolved with ⟨inputAddress, inputValue, inputDatum, inputRefScript⟩\n"
                ^ extra_input_splits
              else
                ""
            in
            let output_record_split =
              if has_output_bound_guard && output_facts <> [] then
                let extra_output_splits =
                  List.init (max 0 (output_split_count - 1)) (fun i ->
                      let index = i + 2 in
                      Printf.sprintf
                        "    try (rcases outputData%d with ⟨outputAddress%d, outputValue%d, outputDatum%d, outputRefScript%d⟩)\n"
                        index index index index index)
                  |> String.concat ""
                in
                Printf.sprintf
                  "    rcases outputData1 with ⟨outputAddress, outputValue, outputDatum, outputRefScript⟩\n%s"
                  extra_output_splits
              else
                ""
            in
            if input_record_split = "" && output_record_split = "" then
              ""
            else
              Printf.sprintf
                "  all_goals\n%s%s    simp at %s ⊢\n"
              input_record_split
              output_record_split
              (String.concat " " facts)
      in
      let address_split =
        let source_uses_script_address =
          List.exists
            (fun hypothesis ->
              string_contains ~needle:"AtScriptHash" hypothesis
              || string_contains ~needle:"cabolHasScriptAddress" hypothesis)
            source_hypotheses
        in
        match record_facts with
        | [] -> ""
        | _ when suppress_broad_address_split -> ""
        | facts when source_uses_script_address ->
            let fact_names = String.concat " " facts in
            let input_address_split =
              if has_input_bound_guard && input_facts <> [] then
                Printf.sprintf
                  "  all_goals\n    rcases inputAddress with ⟨inputCredential, inputStakeCredential⟩\n    cases inputCredential <;>\n      try simp [cabolHasScriptAddress, cabolScriptCredentialMatches] at %s ⊢\n"
                  fact_names
                ^ (List.init (max 0 (input_split_count - 1)) (fun i ->
                     let index = i + 2 in
                     Printf.sprintf
                       "  all_goals\n    try (\n      rcases inputAddress%d with ⟨inputCredential%d, inputStakeCredential%d⟩\n      cases inputCredential%d <;>\n        try simp [cabolHasScriptAddress, cabolScriptCredentialMatches] at %s ⊢\n    )\n"
                       index index index index fact_names)
                   |> String.concat "")
              else
                ""
            in
            let output_address_split =
              if has_output_bound_guard && output_facts <> [] then
                let extra_output_address_splits =
                  List.init (max 0 (output_split_count - 1)) (fun i ->
                      let index = i + 2 in
                      Printf.sprintf
                        "  all_goals\n    try (\n      rcases outputAddress%d with ⟨outputCredential%d, outputStakeCredential%d⟩\n      cases outputCredential%d <;>\n        try simp [cabolHasScriptAddress, cabolScriptCredentialMatches] at %s ⊢\n    )\n"
                        index index index index fact_names)
                  |> String.concat ""
                in
                Printf.sprintf
                  "  all_goals\n    rcases outputAddress with ⟨outputCredential, outputStakeCredential⟩\n    cases outputCredential <;>\n      try simp [cabolHasScriptAddress, cabolScriptCredentialMatches] at %s ⊢\n"
                  fact_names
                ^ extra_output_address_splits
              else
                ""
            in
            input_address_split ^ output_address_split
        | _ -> ""
      in
      let datum_simp_args hypotheses =
        let defs =
          []
          |> (fun acc ->
               if
                 List.exists
                   (string_contains ~needle:"cabolOutputInlineDatumEquals")
                   hypotheses
               then "cabolOutputInlineDatumEquals" :: acc
               else acc)
          |> (fun acc ->
               if
                 List.exists
                   (string_contains
                      ~needle:"cabolOutputInlineDatumFieldEquals")
                   hypotheses
               then "cabolOutputInlineDatumFieldEquals" :: acc
               else acc)
          |> List.rev
        in
        match defs with
        | [] -> ""
        | defs -> Printf.sprintf "[%s] " (String.concat ", " defs)
      in
      let output_datum_split =
        let has_datum_predicate hypothesis =
          string_contains ~needle:"cabolOutputInlineDatumEquals"
            hypothesis
          || string_contains
               ~needle:"cabolOutputInlineDatumFieldEquals"
               hypothesis
        in
        let is_indexed_output_predicate hypothesis =
          string_contains
            ~needle:"ctx.scriptContextTxInfo.txInfoOutputs["
            hypothesis
        in
        let has_output_datum_fact =
          List.exists
            (fun hypothesis ->
              string_contains ~needle:"ctx.scriptContextTxInfo.txInfoOutputs"
                hypothesis
              && has_datum_predicate hypothesis
              && not (is_indexed_output_predicate hypothesis))
            source_hypotheses
        in
        if not (has_output_bound_guard && has_output_datum_fact) then
          ""
        else
          let output_datum_hypotheses =
            List.filter
              (fun hypothesis ->
                string_contains ~needle:"ctx.scriptContextTxInfo.txInfoOutputs"
                  hypothesis
                && has_datum_predicate hypothesis
                && not (is_indexed_output_predicate hypothesis))
              source_hypotheses
          in
          Printf.sprintf
            "  all_goals\n    cases outputDatum <;>\n      try simp %sat %s ⊢\n"
            (datum_simp_args output_datum_hypotheses)
            (String.concat " " record_facts)
          ^ "    try contradiction\n"
      in
      let output_datum_field_split =
        let field_facts =
          indexed_output_datum_field_source_facts theorem
        in
        let add_fact grouped (output_index, field_index, fact_name) =
          let rec loop = function
            | [] -> [(output_index, field_index, [fact_name])]
            | (existing_output, max_field, facts) :: rest
              when existing_output = output_index ->
                ( existing_output,
                  max max_field field_index,
                  fact_name :: facts )
                :: rest
            | head :: rest -> head :: loop rest
          in
          loop grouped
        in
        let split_field_list ~facts ~max_field_index ~fields_name
            ~field_prefix ~rest_prefix =
          let rec loop indent index list_name =
            if index > max_field_index then
              ""
            else
              let field_name =
                Printf.sprintf "%s%d" field_prefix index
              in
              let rest_name =
                if index = 0 then
                  rest_prefix
                else
                  Printf.sprintf "%s%d" rest_prefix index
              in
              let tail_split =
                if index >= max_field_index then
                  ""
                else
                  Printf.sprintf
                    "%s  try (\n%s    rename_i %s %s\n%s%s  )\n"
                    indent
                    indent
                    field_name
                    rest_name
                    (loop (indent ^ "    ") (index + 1) rest_name)
                    indent
              in
              Printf.sprintf
                "%sall_goals\n%s  try cases %s <;>\n%s    try simp [cabolOutputInlineDatumFieldEquals] at %s ⊢\n%s  try contradiction\n%s"
                indent
                indent
                list_name
                indent
                facts
                indent
                tail_split
          in
          loop "  " 0 fields_name
        in
        match field_facts, record_facts with
        | [], _ | _, [] -> ""
        | _ ->
            field_facts
            |> List.fold_left add_fact []
            |> List.sort (fun (left, _, _) (right, _, _) ->
                 compare left right)
            |> List.map (fun (output_index, max_field_index, facts) ->
                 let datum_name = output_datum_record_name output_index in
                 let suffix =
                   if output_index = 0 then
                     ""
                   else
                     string_of_int (output_index + 1)
                 in
                 let inline_name =
                   Printf.sprintf "outputInlineDatum%s" suffix
                 in
                 let tag_name =
                   Printf.sprintf "outputDatumTag%s" suffix
                 in
                 let fields_name =
                   Printf.sprintf "outputDatumFields%s" suffix
                 in
                 let field_prefix =
                   Printf.sprintf "outputDatumField%s_" suffix
                 in
                 let rest_prefix =
                   Printf.sprintf "outputDatumFieldRest%s" suffix
                 in
                 let fact_names =
                   record_facts @ facts
                   |> List.sort_uniq String.compare
                   |> String.concat " "
                 in
                 let datum_cases =
                   Printf.sprintf
                     "  all_goals\n    try (\n      cases %s <;>\n        try simp [cabolOutputInlineDatumFieldEquals] at %s ⊢\n      try contradiction\n    )\n"
                     datum_name
                     fact_names
                 in
                 datum_cases
                 ^ Printf.sprintf
                     "  all_goals\n    try rename_i %s\n    try cases %s <;>\n      try simp [cabolOutputInlineDatumFieldEquals] at %s ⊢\n    try contradiction\n  all_goals\n    try rename_i %s %s\n"
                     inline_name
                     inline_name
                     fact_names
                     tag_name
                     fields_name
                 ^ split_field_list
                     ~facts:fact_names
                     ~max_field_index
                     ~fields_name
                     ~field_prefix
                     ~rest_prefix)
            |> String.concat ""
      in
      let input_datum_field_split =
        let field_facts =
          indexed_input_datum_field_source_facts theorem
        in
        let add_fact grouped (input_index, field_index, fact_name) =
          let rec loop = function
            | [] -> [(input_index, field_index, [fact_name])]
            | (existing_input, max_field, facts) :: rest
              when existing_input = input_index ->
                ( existing_input,
                  max max_field field_index,
                  fact_name :: facts )
                :: rest
            | head :: rest -> head :: loop rest
          in
          loop grouped
        in
        let split_field_list ~facts ~max_field_index ~fields_name
            ~field_prefix ~rest_prefix =
          let rec loop indent index list_name =
            if index > max_field_index then
              ""
            else
              let field_name =
                Printf.sprintf "%s%d" field_prefix index
              in
              let rest_name =
                if index = 0 then
                  rest_prefix
                else
                  Printf.sprintf "%s%d" rest_prefix index
              in
              let tail_split =
                if index >= max_field_index then
                  ""
                else
                  Printf.sprintf
                    "%s  try (\n%s    rename_i %s %s\n%s%s  )\n"
                    indent
                    indent
                    field_name
                    rest_name
                    (loop (indent ^ "    ") (index + 1) rest_name)
                    indent
              in
              Printf.sprintf
                "%sall_goals\n%s  try cases %s <;>\n%s    try simp [cabolOutputInlineDatumFieldEquals] at %s ⊢\n%s  try contradiction\n%s"
                indent
                indent
                list_name
                indent
                facts
                indent
                tail_split
          in
          loop "  " 0 fields_name
        in
        match field_facts, record_facts with
        | [], _ | _, [] -> ""
        | _ ->
            field_facts
            |> List.fold_left add_fact []
            |> List.sort (fun (left, _, _) (right, _, _) ->
                 compare left right)
            |> List.map (fun (input_index, max_field_index, facts) ->
                 let datum_name = input_datum_record_name input_index in
                 let suffix =
                   if input_index = 0 then
                     ""
                   else
                     string_of_int (input_index + 1)
                 in
                 let inline_name =
                   Printf.sprintf "inputInlineDatum%s" suffix
                 in
                 let tag_name =
                   Printf.sprintf "inputDatumTag%s" suffix
                 in
                 let fields_name =
                   Printf.sprintf "inputDatumFields%s" suffix
                 in
                 let field_prefix =
                   Printf.sprintf "inputDatumField%s_" suffix
                 in
                 let rest_prefix =
                   Printf.sprintf "inputDatumFieldRest%s" suffix
                 in
                 let fact_names =
                   record_facts @ facts
                   |> List.sort_uniq String.compare
                   |> String.concat " "
                 in
                 let datum_cases =
                   Printf.sprintf
                     "  all_goals\n    try (\n      cases %s <;>\n        try simp [cabolOutputInlineDatumFieldEquals] at %s ⊢\n      try contradiction\n    )\n"
                     datum_name
                     fact_names
                 in
                 datum_cases
                 ^ Printf.sprintf
                     "  all_goals\n    try rename_i %s\n    try cases %s <;>\n      try simp [cabolOutputInlineDatumFieldEquals] at %s ⊢\n    try contradiction\n  all_goals\n    try rename_i %s %s\n"
                     inline_name
                     inline_name
                     fact_names
                     tag_name
                     fields_name
                 ^ split_field_list
                     ~facts:fact_names
                     ~max_field_index
                     ~fields_name
                     ~field_prefix
                     ~rest_prefix)
            |> String.concat ""
      in
      let input_datum_split =
        let has_datum_predicate hypothesis =
          string_contains ~needle:"cabolOutputInlineDatumEquals"
            hypothesis
          || string_contains
               ~needle:"cabolOutputInlineDatumFieldEquals"
               hypothesis
        in
        let has_input_datum_fact =
          List.exists
            (fun hypothesis ->
              string_contains
                ~needle:"ctx.scriptContextTxInfo.txInfoInputs"
                hypothesis
              && has_datum_predicate hypothesis)
            source_hypotheses
        in
        let has_transparent_datum_guard =
          List.exists
            (fun guard ->
              string_contains
                ~needle:"inputData1.txInInfoResolved.txOutDatum"
                guard)
            valid_context
        in
        if
          not
            (has_input_bound_guard
             && (has_input_datum_fact || has_transparent_datum_guard))
        then
          ""
        else
          let input_datum_hypotheses =
            List.filter
              (fun hypothesis ->
                string_contains
                  ~needle:"ctx.scriptContextTxInfo.txInfoInputs"
                  hypothesis
                && has_datum_predicate hypothesis)
              source_hypotheses
          in
          Printf.sprintf
            "  all_goals\n    cases inputDatum <;>\n      try simp %sat %s ⊢\n"
            (datum_simp_args input_datum_hypotheses)
            (String.concat " " record_facts)
          ^ "    try contradiction\n"
      in
      let transparent_datum_contradiction =
        if has_input_bound_guard && transparent_datum_facts <> [] then
          "  all_goals\n"
          ^ (transparent_datum_facts
            |> List.map (Printf.sprintf "    try cases %s\n")
            |> String.concat "")
          ^ "    try contradiction\n"
        else
          ""
      in
      let projected_data_equality_simp =
        match indexed_projection_names with
        | [] -> ""
        | names ->
            Printf.sprintf
              "  all_goals\n    try simp [PlutusCore.Data.equalsData] at %s\n"
              (String.concat " " names)
      in
      let datum_split =
        let has_spending_datum_fact =
          List.exists
            (fun guard ->
              string_contains ~needle:"cabolSpendingDatum" guard
              || string_contains ~needle:"cabolDatumPathField" guard
              || string_contains ~needle:"cabolDatumBytesPathField" guard
              || string_contains ~needle:"cabolDatumIntegerPathField"
                   guard
              || string_contains ~needle:"cabolDatumTxOutRefPathField"
                   guard)
            valid_context
        in
        if transparent_datum_facts = [] && not has_spending_datum_fact then
          ""
        else
          Printf.sprintf
            "  all_goals\n    cases ownDatum <;>\n      try simp at %s ⊢\n"
            (String.concat " " record_facts)
          ^ "    try contradiction\n"
      in
      (* Spending-datum Constr field spine (ctf-02 vesting etc.): after
         ownDatum/inputDatum pin, residual still has abstract Datum for
         path-field hyps and CEK UnConstrData. Case tag + top fields.
         Gate on datum path-field valid_context guards only — not
         redeemer integers (cabolInteger_ prefix) which would false-trigger
         on ctf-08 and emit rename_i over a missing spendingDatum. *)
      let spending_datum_field_split =
        let has_spending_path_field_guard =
          List.exists
            (fun guard ->
              string_contains ~needle:"cabolDatumPathField" guard
              || string_contains ~needle:"cabolDatumBytesPathField" guard
              || string_contains ~needle:"cabolDatumIntegerPathField" guard
              || string_contains ~needle:"cabolDatumTxOutRefPathField" guard)
            valid_context
        in
        let path_field_facts =
          valid_fact_names (fun guard ->
              string_contains ~needle:"cabolDatumPathField" guard
              || string_contains ~needle:"cabolDatumBytesPathField" guard
              || string_contains ~needle:"cabolDatumIntegerPathField" guard
              || string_contains ~needle:"cabolDatumTxOutRefPathField" guard
              || string_contains ~needle:"cabolSpendingDatum" guard)
          @ source_fact_names (fun hypothesis ->
                string_contains ~needle:"cabolDatumBytesPathField" hypothesis
                || string_contains ~needle:"cabolDatumIntegerPathField"
                     hypothesis
                || string_contains ~needle:"cabolDatumPathField" hypothesis
                || string_contains ~needle:"cabolPubKeyHash_" hypothesis
                || string_contains ~needle:"cabolInteger_lock" hypothesis)
          |> List.sort_uniq String.compare
        in
        let max_top_index =
          datum_record_fields program
          |> List.filter_map (fun field ->
               match field.theorem_field_path with
               | index :: _ -> Some index
               | [] -> None)
          |> List.fold_left max (-1)
        in
        if
          (not has_spending_path_field_guard)
          || path_field_facts = []
          || max_top_index < 0
        then
          ""
        else
          let fact_names = String.concat " " path_field_facts in
          let rec field_list_split index list_name =
            if index > max_top_index then
              ""
            else
              let field_name =
                Printf.sprintf "spendingDatumField_%d" index
              in
              let rest_name =
                if index = 0 then
                  "spendingDatumFieldRest"
                else
                  Printf.sprintf "spendingDatumFieldRest%d" index
              in
              Printf.sprintf
                "  all_goals\n    try cases %s <;>\n      try simp at %s ⊢\n    try contradiction\n    try rename_i %s %s\n%s"
                list_name
                fact_names
                field_name
                rest_name
                (field_list_split (index + 1) rest_name)
          in
          let type_splits =
            datum_record_fields program
            |> List.filter_map (fun field ->
                 match
                   field.theorem_field_path, field.theorem_field_kind
                 with
                 | [ index ], Some (LeanInteger | LeanBytes) -> Some index
                 | _ -> None)
            |> List.sort_uniq compare
            |> List.map (fun index ->
                 Printf.sprintf
                   "  all_goals\n    try cases spendingDatumField_%d <;>\n      try simp at %s ⊢\n    try contradiction\n"
                   index
                   fact_names)
            |> String.concat ""
          in
          Printf.sprintf
            "  all_goals\n    try rename_i spendingDatum\n    try cases spendingDatum <;>\n      try simp at %s ⊢\n    try contradiction\n    try rename_i spendingDatumTag spendingDatumFields\n"
            fact_names
          ^ field_list_split 0 "spendingDatumFields"
          ^ type_splits
      in
      (* Validity-range nested Constr spine when theorem mentions range
         bounds (ctf-02). Matches cabolFinite{Lower,Upper}Bound*FromData. *)
      let validity_range_split =
        let range_facts =
          source_fact_names (fun hypothesis ->
              string_contains ~needle:"cabolValidityRange" hypothesis
              || string_contains ~needle:"txInfoValidRange" hypothesis)
          @ valid_fact_names (fun guard ->
                string_contains ~needle:"cabolValidTxRange" guard
                || string_contains ~needle:"txInfoValidRange" guard)
          |> List.sort_uniq String.compare
        in
        let source_uses_range =
          List.exists
            (fun hypothesis ->
              string_contains ~needle:"cabolValidityRange" hypothesis)
            source_hypotheses
        in
        if (not source_uses_range) || range_facts = [] then
          ""
        else
          let fact_names = String.concat " " range_facts in
          let simp = Printf.sprintf "try simp at %s ⊢" fact_names in
          Printf.sprintf
            "  all_goals\n    try cases txInfoValidRange <;>\n      %s\n    try contradiction\n    try rename_i rangeTag rangeFields\n  all_goals\n    try cases rangeFields <;>\n      %s\n    try contradiction\n    try rename_i rangeLower rangeFieldRest\n  all_goals\n    try cases rangeFieldRest <;>\n      %s\n    try contradiction\n    try rename_i rangeUpper rangeFieldRest1\n  all_goals\n    try cases rangeLower <;>\n      %s\n    try contradiction\n    try rename_i rangeLowerTag rangeLowerFields\n  all_goals\n    try cases rangeLowerFields <;>\n      %s\n    try contradiction\n    try rename_i rangeLowerExt rangeLowerRest\n  all_goals\n    try cases rangeLowerExt <;>\n      %s\n    try contradiction\n    try rename_i rangeLowerExtTag rangeLowerExtFields\n  all_goals\n    try cases rangeLowerExtFields <;>\n      %s\n    try contradiction\n    try rename_i rangeLowerStart rangeLowerExtRest\n  all_goals\n    try cases rangeLowerStart <;>\n      %s\n    try contradiction\n  all_goals\n    try cases rangeUpper <;>\n      %s\n    try contradiction\n    try rename_i rangeUpperTag rangeUpperFields\n  all_goals\n    try cases rangeUpperFields <;>\n      %s\n    try contradiction\n    try rename_i rangeUpperExt rangeUpperRest\n  all_goals\n    try cases rangeUpperExt <;>\n      %s\n    try contradiction\n    try rename_i rangeUpperExtTag rangeUpperExtFields\n  all_goals\n    try cases rangeUpperExtFields <;>\n      %s\n    try contradiction\n    try rename_i rangeUpperEnd rangeUpperExtRest\n  all_goals\n    try cases rangeUpperEnd <;>\n      %s\n    try contradiction\n"
            simp simp simp simp simp simp simp simp simp simp simp simp simp
      in
      (* Signatory list spine when theorem uses SIGNED BY / TxSignedBy*.
         Bounded contains walks a concrete List PubKeyHash. *)
      let signatory_split =
        let signatory_facts =
          source_fact_names (fun hypothesis ->
              string_contains ~needle:"cabolTxSignedBy" hypothesis
              || string_contains ~needle:"txInfoSignatories" hypothesis)
          @ valid_fact_names (fun guard ->
                string_contains ~needle:"cabolValidSignatories" guard
                || string_contains ~needle:"txInfoSignatories" guard)
          |> List.sort_uniq String.compare
        in
        let source_uses_signed_by =
          List.exists
            (fun hypothesis ->
              string_contains ~needle:"cabolTxSignedBy" hypothesis)
            source_hypotheses
        in
        if (not source_uses_signed_by) || signatory_facts = [] then
          ""
        else
          let fact_names = String.concat " " signatory_facts in
          let split_count =
            match signatories_occurs_bound program with
            | Some n when n > 0 -> min n 2
            | _ -> 1
          in
          let rec list_split index list_name =
            if index >= split_count then
              Printf.sprintf
                "  all_goals\n    try cases %s <;>\n      try simp [cabolDataListContainsBounded, CardanoLedgerApi.V1.Contexts.txInfoSignatoriesToListData] at %s ⊢\n"
                list_name
                fact_names
            else
              let head_name = Printf.sprintf "sig%d" index in
              let rest_name = Printf.sprintf "sigRest%d" index in
              Printf.sprintf
                "  all_goals\n    try cases %s <;>\n      try simp [cabolDataListContainsBounded, CardanoLedgerApi.V1.Contexts.txInfoSignatoriesToListData] at %s ⊢\n    try contradiction\n    try rename_i %s %s\n%s"
                list_name
                fact_names
                head_name
                rest_name
                (list_split (index + 1) rest_name)
          in
          list_split 0 "txInfoSignatories"
      in
      (* Redeemer Constr-0 shape even when no redeemer field is named in
         source hyps (ctf-02 FILLER-only redeemer). *)
      let simple_redeemer_constr_split =
        let redeemer_constr_facts =
          valid_fact_names (fun guard ->
              string_contains ~needle:"ctx.scriptContextRedeemer" guard
              || string_contains ~needle:"cabolCurrentRedeemerPresent" guard)
          |> List.sort_uniq String.compare
        in
        if referenced_redeemer_fields <> [] || redeemer_constr_facts = []
        then
          ""
        else
          let fact_names = String.concat " " redeemer_constr_facts in
          Printf.sprintf
            "  all_goals\n    cases redeemer\n  all_goals\n    try simp at %s ⊢\n    try contradiction\n    try rename_i redeemerTag redeemerFields\n  all_goals\n    try cases redeemerFields <;>\n      try simp at %s ⊢\n    try contradiction\n"
            fact_names
            fact_names
      in
      let output_slot_fact_projection, output_slot_fact_clear =
        if
          ((has_input_bound_guard && input_facts <> [])
           || (has_output_bound_guard && output_facts <> []))
          && not (theorem_can_clear_projection_facts ~program theorem)
        then
          indexed_output_source_fact_projection_blocks
            ~max_output_projection_index:output_split_count theorem
        else
          ("", "")
      in
      let indexed_script_hash_rewrite_simp =
        let predicates =
          match theorem.conclusion with
          | BlasterAcceptsImplies predicates
          | BlasterPredicatesImplyAccepts predicates ->
              predicates
        in
        let indexed_script_projection_sources =
          let rec loop index hypotheses predicates =
            match hypotheses, predicates with
            | hypothesis :: rest_hypotheses, predicate :: rest_predicates ->
                let fact_name =
                  theorem_source_fact_name index hypothesis
                in
                let projection =
                  match predicate with
                  | BlasterInputAtScriptHashDatumFieldEquals _
                  | BlasterInputAtScriptHashLovelaceTotalQuantity _
                  | BlasterInputAtScriptHashAssetTotalQuantity _ ->
                      Some (`Input, fact_name ^ "IndexedScript")
                  | BlasterOutputAtScriptHashDatumFieldEquals
                      (output_index, _, _, _)
                  | BlasterOutputAtScriptHashLovelaceTotalQuantity
                      (output_index, _, _)
                  | BlasterOutputAtScriptHashAssetTotalQuantity
                      (output_index, _, _, _, _)
                    when output_index < output_split_count ->
                      Some (`Output, fact_name ^ "IndexedScript")
                  | _ -> None
                in
                (match projection with Some value -> [value] | None -> [])
                @ loop (index + 1) rest_hypotheses rest_predicates
            | _ -> []
          in
          loop 0 source_hypotheses predicates
          |> List.sort_uniq compare
        in
        let broad_script_hash_side = function
          | BlasterInputsAtScriptHashCount _
          | BlasterInputsAtScriptHashDatumFieldEqualsCount _
          | BlasterInputsAtScriptHashDatumFieldCompareCount _
          | BlasterInputsAtScriptHashDatumFieldConstrTagCount _
          | BlasterInputsAtScriptHashDatumFromCount _
          | BlasterInputsAtScriptHashDatumHashCount _
          | BlasterInputsAtScriptHashAssetCount _
          | BlasterInputsAtScriptHashAssetTotalQuantity _
          | BlasterInputsAtScriptHashLovelaceTotalQuantity _
          | BlasterInputsAtScriptHashLovelaceAtLeastCount _ ->
              Some `Input
          | BlasterOutputsAtScriptHashCount _
          | BlasterOutputsAtScriptHashDatumFieldEqualsCount _
          | BlasterOutputsAtScriptHashDatumFieldCompareCount _
          | BlasterOutputsAtScriptHashDatumFieldConstrTagCount _
          | BlasterOutputsAtScriptHashDatumFromCount _
          | BlasterOutputsAtScriptHashDatumHashCount _
          | BlasterOutputsAtScriptHashAssetCount _
          | BlasterOutputsAtScriptHashAssetTotalQuantity _
          | BlasterOutputsAtScriptHashLovelaceTotalQuantity _
          | BlasterOutputsAtScriptHashLovelaceAtLeastCount _ ->
              Some `Output
          | _ -> None
        in
        let broad_script_hash_source_facts side =
          let rec loop index hypotheses predicates =
            match hypotheses, predicates with
            | hypothesis :: rest_hypotheses, predicate :: rest_predicates ->
                let fact =
                  match broad_script_hash_side predicate with
                  | Some predicate_side when predicate_side = side ->
                      [theorem_source_fact_name index hypothesis]
                  | _ -> []
                in
                fact @ loop (index + 1) rest_hypotheses rest_predicates
            | _ -> []
          in
          loop 0 source_hypotheses predicates
          |> List.sort_uniq String.compare
        in
        let predicate_script_hash_operands = function
          | BlasterInputsAtScriptHashCount (script_hash, _)
          | BlasterReferenceInputsAtScriptHashCount (script_hash, _)
          | BlasterInputsAtScriptHashDatumFieldEqualsCount
              (script_hash, _, _, _)
          | BlasterReferenceInputsAtScriptHashDatumFieldEqualsCount
              (script_hash, _, _, _)
          | BlasterInputsAtScriptHashDatumFieldCompareCount
              (script_hash, _, _, _, _)
          | BlasterReferenceInputsAtScriptHashDatumFieldCompareCount
              (script_hash, _, _, _, _)
          | BlasterInputsAtScriptHashDatumFieldConstrTagCount
              (script_hash, _, _, _)
          | BlasterReferenceInputsAtScriptHashDatumFieldConstrTagCount
              (script_hash, _, _, _)
          | BlasterInputsAtScriptHashDatumFromCount
              (script_hash, _, _, _)
          | BlasterReferenceInputsAtScriptHashDatumFromCount
              (script_hash, _, _, _)
          | BlasterOutputsAtScriptHashCount (script_hash, _)
          | BlasterInputAtScriptHash (_, script_hash)
          | BlasterInputAtScriptHashDatumFieldEquals
              (_, script_hash, _, _)
          | BlasterInputAtScriptHashLovelaceTotalQuantity
              (_, script_hash, _)
          | BlasterInputAtScriptHashAssetTotalQuantity
              (_, script_hash, _, _, _)
          | BlasterOutputAtScriptHash (_, script_hash)
          | BlasterOutputAtScriptHashDatumFieldEquals
              (_, script_hash, _, _)
          | BlasterOutputAtScriptHashLovelaceTotalQuantity
              (_, script_hash, _)
          | BlasterOutputAtScriptHashAssetTotalQuantity
              (_, script_hash, _, _, _)
          | BlasterInputsAtScriptHashAssetCount
              (script_hash, _, _, _)
          | BlasterReferenceInputsAtScriptHashAssetCount
              (script_hash, _, _, _)
          | BlasterOutputsAtScriptHashAssetCount
              (script_hash, _, _, _)
          | BlasterInputsAtScriptHashAssetTotalQuantity
              (script_hash, _, _, _)
          | BlasterReferenceInputsAtScriptHashAssetTotalQuantity
              (script_hash, _, _, _)
          | BlasterOutputsAtScriptHashAssetTotalQuantity
              (script_hash, _, _, _)
          | BlasterInputsAtScriptHashLovelaceTotalQuantity
              (script_hash, _)
          | BlasterReferenceInputsAtScriptHashLovelaceTotalQuantity
              (script_hash, _)
          | BlasterOutputsAtScriptHashLovelaceTotalQuantity
              (script_hash, _)
          | BlasterInputsAtScriptHashLovelaceAtLeastCount
              (script_hash, _, _)
          | BlasterReferenceInputsAtScriptHashLovelaceAtLeastCount
              (script_hash, _, _)
          | BlasterOutputsAtScriptHashLovelaceAtLeastCount
              (script_hash, _, _)
          | BlasterOutputsAtScriptHashDatumFieldEqualsCount
              (script_hash, _, _, _)
          | BlasterOutputsAtScriptHashDatumFieldCompareCount
              (script_hash, _, _, _, _)
          | BlasterOutputsAtScriptHashDatumFieldConstrTagCount
              (script_hash, _, _, _)
          | BlasterOutputsAtScriptHashDatumFromCount
              (script_hash, _, _, _)
          | BlasterInputsAtScriptHashDatumHashCount
              (script_hash, _, _)
          | BlasterReferenceInputsAtScriptHashDatumHashCount
              (script_hash, _, _)
          | BlasterOutputsAtScriptHashDatumHashCount
              (script_hash, _, _) ->
              [script_hash]
          | _ -> []
        in
        if output_slot_fact_projection = "" then
          ""
        else
          match indexed_script_projection_sources with
          | [] -> ""
          | indexed_sources ->
            let input_targets =
              broad_script_hash_source_facts `Input
            in
            let output_targets =
              broad_script_hash_source_facts `Output
            in
            let rw_lines =
              indexed_sources
              |> List.filter_map (fun (side, projection_name) ->
                   let targets =
                     match side with
                     | `Input -> input_targets
                     | `Output -> output_targets
                   in
                   match targets with
                   | [] -> None
                   | names ->
                       Some
                         (Printf.sprintf
                            "    try rw [%s] at %s ⊢\n"
                            projection_name
                            (String.concat " " names)))
            in
            let selected_script_hash_defs =
              predicates
              |> List.concat_map predicate_script_hash_operands
              |> List.filter_map
                   (selected_script_hash_operand_name program)
              |> List.sort_uniq String.compare
            in
            let simp_facts =
              input_targets @ output_targets @ indexed_projection_names
              |> List.sort_uniq String.compare
            in
            let simp_line =
              match selected_script_hash_defs, simp_facts with
              | [], _ | _, [] -> ""
              | defs, facts ->
                  Printf.sprintf
                    "    try simp [%s] at %s ⊢\n"
                    (String.concat ", " defs)
                    (String.concat " " facts)
            in
            if rw_lines = [] && simp_line = "" then
              ""
            else
              "  all_goals\n" ^ String.concat "" rw_lines ^ simp_line
      in
      let indexed_asset_quantity_rewrite_simp =
        let predicates =
          match theorem.conclusion with
          | BlasterAcceptsImplies predicates
          | BlasterPredicatesImplyAccepts predicates ->
              predicates
        in
        let indexed_asset_projection_sources =
          let rec loop index hypotheses predicates =
            match hypotheses, predicates with
            | hypothesis :: rest_hypotheses, predicate :: rest_predicates ->
                let fact_name =
                  theorem_source_fact_name index hypothesis
                in
                let projection =
                  match predicate with
                  | BlasterInputAtScriptHashAssetTotalQuantity _ ->
                      Some (`Input, fact_name ^ "IndexedAsset")
                  | BlasterOutputAtScriptHashAssetTotalQuantity
                      (output_index, _, _, _, _)
                  | BlasterOutputAtAddressAssetTotalQuantity
                      (output_index, _, _, _, _)
                    when output_index < output_split_count ->
                      Some (`Output, fact_name ^ "IndexedAsset")
                  | _ -> None
                in
                (match projection with Some value -> [value] | None -> [])
                @ loop (index + 1) rest_hypotheses rest_predicates
            | _ -> []
          in
          loop 0 source_hypotheses predicates
          |> List.sort_uniq compare
        in
        let broad_asset_quantity_side = function
          | BlasterInputsAtScriptHashAssetTotalQuantity _ ->
              Some `Input
          | BlasterOutputsAtScriptHashAssetTotalQuantity _
          | BlasterOutputsAtAddressAssetTotalQuantity _ ->
              Some `Output
          | _ -> None
        in
        let broad_asset_quantity_source_facts side =
          let rec loop index hypotheses predicates =
            match hypotheses, predicates with
            | hypothesis :: rest_hypotheses, predicate :: rest_predicates ->
                let fact =
                  match broad_asset_quantity_side predicate with
                  | Some predicate_side when predicate_side = side ->
                      [theorem_source_fact_name index hypothesis]
                  | _ -> []
                in
                fact @ loop (index + 1) rest_hypotheses rest_predicates
            | _ -> []
          in
          loop 0 source_hypotheses predicates
          |> List.sort_uniq String.compare
        in
        if output_slot_fact_projection = "" then
          ""
        else
          match indexed_asset_projection_sources with
          | [] -> ""
          | indexed_sources ->
            let input_targets =
              broad_asset_quantity_source_facts `Input
            in
            let output_targets =
              broad_asset_quantity_source_facts `Output
            in
            let rw_lines =
              indexed_sources
              |> List.filter_map (fun (side, projection_name) ->
                   let targets =
                     match side with
                     | `Input -> input_targets
                     | `Output -> output_targets
                   in
                   match targets with
                   | [] -> None
                   | names ->
                       Some
                         (Printf.sprintf
                            "    try rw [%s] at %s ⊢\n"
                            projection_name
                            (String.concat " " names)))
            in
            let simp_facts =
              input_targets @ output_targets
              |> List.sort_uniq String.compare
            in
            let projection_names =
              indexed_sources
              |> List.map snd
              |> List.sort_uniq String.compare
            in
            let simp_line =
              match simp_facts with
              | [] -> ""
              | facts ->
                  Printf.sprintf
                    "    try simp at %s ⊢\n"
                    (String.concat " " facts)
            in
            let hypothesis_simp_line =
              match simp_facts, projection_names with
              | [], _ | _, [] -> ""
              | facts, projections ->
                  Printf.sprintf
                    "    try simp [%s] at %s ⊢\n"
                    (String.concat ", " projections)
                    (String.concat " " facts)
            in
            if rw_lines = [] && simp_line = "" && hypothesis_simp_line = ""
            then
              ""
            else
              "  all_goals\n" ^ String.concat "" rw_lines ^ simp_line
              ^ hypothesis_simp_line
      in
      let exact_output_count_collapse_simp =
        let predicates =
          match theorem.conclusion with
          | BlasterAcceptsImplies predicates
          | BlasterPredicatesImplyAccepts predicates ->
              predicates
        in
        let exact_one_output_count_facts =
          let rec loop index hypotheses predicates =
            match hypotheses, predicates with
            | hypothesis :: rest_hypotheses, predicate :: rest_predicates ->
                let facts =
                  match predicate with
                  | BlasterOutputsAtScriptHashCount
                      (script_hash, BlasterCountExactly (OpInteger 1)) ->
                      [ ( script_hash,
                          theorem_source_fact_name index hypothesis ) ]
                  | _ -> []
                in
                facts @ loop (index + 1) rest_hypotheses rest_predicates
            | _ -> []
          in
          loop 0 source_hypotheses predicates
        in
        let indexed_output_script_facts =
          let rec loop index hypotheses predicates =
            match hypotheses, predicates with
            | hypothesis :: rest_hypotheses, predicate :: rest_predicates ->
                let fact_name =
                  theorem_source_fact_name index hypothesis
                in
                let facts =
                  match predicate with
                  | BlasterOutputAtScriptHash (output_index, script_hash)
                  | BlasterOutputAtScriptHashDatumFieldEquals
                      (output_index, script_hash, _, _)
                  | BlasterOutputAtScriptHashLovelaceTotalQuantity
                      (output_index, script_hash, _)
                  | BlasterOutputAtScriptHashAssetTotalQuantity
                      (output_index, script_hash, _, _, _)
                    when output_index < output_split_count ->
                      [ (script_hash, fact_name ^ "IndexedScript") ]
                  | _ -> []
                in
                facts @ loop (index + 1) rest_hypotheses rest_predicates
            | _ -> []
          in
          loop 0 source_hypotheses predicates
        in
        let count_fact_names =
          exact_one_output_count_facts
          |> List.map snd
          |> List.sort_uniq String.compare
        in
        let projection_names =
          indexed_output_script_facts
          |> List.map snd
          |> List.sort_uniq String.compare
        in
        let selected_script_hash_defs =
          (List.map fst exact_one_output_count_facts
           @ List.map fst indexed_output_script_facts)
          |> List.filter_map (selected_script_hash_operand_name program)
          |> List.sort_uniq String.compare
        in
        match count_fact_names, projection_names with
        | [], _ -> ""
        | _, [] -> ""
        | facts, projections ->
            let simp_args =
              projections @ selected_script_hash_defs
              |> List.sort_uniq String.compare
              |> String.concat ", "
            in
            Printf.sprintf
              "  all_goals\n    try simp [%s] at %s\n    try contradiction\n"
              simp_args
              (String.concat " " facts)
      in
      let current_own_input_rewrite_simp =
        let projection_names =
          source_fact_names_with_projections (fun hypothesis ->
              string_contains ~needle:"txInInfoOutRef = ownTxOutRef"
                hypothesis)
          |> List.filter (fun name ->
               string_contains ~needle:"IndexedOwnInput" name)
          |> List.sort_uniq String.compare
        in
        let valid_targets =
          valid_fact_names (fun guard ->
              string_contains ~needle:"ownTxOutRef" guard)
          |> List.sort_uniq String.compare
        in
        match projection_names, valid_targets with
        | [], _ -> ""
        | _, [] -> ""
        | projections, targets ->
            "  all_goals\n"
            ^ (projections
               |> List.map (fun projection ->
                    Printf.sprintf
                      "    try rw [%s] at %s\n    try rw [← %s] at ⊢\n"
                      projection
                      (String.concat " " targets)
                      projection)
               |> String.concat "")
            ^ Printf.sprintf "    try simp at %s ⊢\n"
                (String.concat " " targets)
      in
      let redeemer_split =
        match referenced_redeemer_fields with
        | [] -> ""
        | fields ->
            let max_top_index =
              fields
              |> List.filter_map (fun field ->
                   match field.theorem_field_path with
                   | index :: _ -> Some index
                   | [] -> None)
              |> List.fold_left max (-1)
            in
            if max_top_index < 0 then
              ""
            else
              let fact_mentions_redeemer text =
                string_contains ~needle:"ctx.scriptContextRedeemer" text
                || string_contains ~needle:"cabolCurrentRedeemer" text
                || string_contains ~needle:"cabolRedeemer" text
                || List.exists
                     (fun lean_name ->
                       string_contains_lean_identifier ~needle:lean_name text)
                     referenced_redeemer_lean_names
              in
              let facts =
                valid_fact_names fact_mentions_redeemer
                @ source_fact_names_with_projections fact_mentions_redeemer
                |> List.sort_uniq String.compare
              in
              if facts = [] then
                ""
              else
                let fact_names = String.concat " " facts in
                let tag_facts =
                  let mentions_redeemer_tag text =
                    string_contains
                      ~needle:"cabolCurrentRedeemerConstrTagIs" text
                    || string_contains ~needle:"cabolDataConstrTagIs" text
                  in
                  let valid_redeemer_tag_guard text =
                    mentions_redeemer_tag text
                    || (string_contains
                          ~needle:"ctx.scriptContextRedeemer" text
                        && string_contains ~needle:"Data.Constr" text)
                  in
                  let helper_tag_facts =
                    valid_fact_names mentions_redeemer_tag
                    @ source_fact_names_with_projections
                        mentions_redeemer_tag
                    |> List.sort_uniq String.compare
                  in
                  let valid_tag_facts =
                    valid_fact_names valid_redeemer_tag_guard
                    |> List.sort_uniq String.compare
                  in
                  let source_tag_facts =
                    source_fact_names_with_projections mentions_redeemer_tag
                    |> List.sort_uniq String.compare
                  in
                  (helper_tag_facts, valid_tag_facts, source_tag_facts)
                in
                let tag_simp_line =
                  match tag_facts with
                  | [], _, _ -> ""
                  | facts, _, _ ->
                      Printf.sprintf
                        "    try simp [cabolCurrentRedeemerConstrTagIs, cabolDataConstrTagIs] at %s\n"
                        (String.concat " " facts)
                in
                let tag_conflict_lines =
                  match tag_facts with
                  | _, [], _ | _, _, [] -> ""
                  | _, valid_tag_facts, source_tag_facts ->
                      let rewrites =
                        valid_tag_facts
                        |> List.concat_map (fun valid_fact ->
                             source_tag_facts
                             |> List.map (fun source_fact ->
                                  Printf.sprintf
                                    "    try (\n      rw [%s] at %s\n      simp at %s\n    )\n"
                                    source_fact
                                    valid_fact
                                    valid_fact))
                        |> String.concat ""
                      in
                      "  all_goals\n" ^ rewrites
                in
                let simp_defs =
                  [ "cabolRedeemerPathField";
                    "cabolDataPathField";
                    "cabolRedeemerIntegerPathField";
                    "cabolRedeemerBytesPathField";
                    "cabolRedeemerTxOutRefPathField" ]
                  @ referenced_redeemer_lean_names
                  |> List.sort_uniq String.compare
                in
                let fields_for_top_index index =
                  fields
                  |> List.filter (fun field ->
                       match field.theorem_field_path with
                       | top :: _ -> top = index
                       | [] -> false)
                in
                let field_mentions_top_index index text =
                  let indexed_fields = fields_for_top_index index in
                  let field_lean_names =
                    indexed_fields
                    |> List.concat_map theorem_field_qualified_lean_names
                    |> List.sort_uniq String.compare
                  in
                  let path_needles =
                    (lean_nat_list [index]
                     :: List.map
                          (fun field ->
                            lean_nat_list field.theorem_field_path)
                          indexed_fields)
                    |> List.sort_uniq String.compare
                  in
                  let path_accessor_needles =
                    path_needles
                    |> List.concat_map (fun path ->
                         [ "cabolRedeemerPathField " ^ path;
                           "cabolRedeemerIntegerPathField " ^ path;
                           "cabolRedeemerBytesPathField " ^ path;
                           "cabolRedeemerTxOutRefPathField " ^ path ])
                  in
                  let data_field_needles =
                    let index = string_of_int index in
                    [ "cabolCurrentRedeemerDataFieldEquals " ^ index ^ " ";
                      "cabolCurrentRedeemerDataFieldIntegerCompare " ^ index
                      ^ " ";
                      "cabolCurrentRedeemerDataFieldConstrTagIs " ^ index
                      ^ " " ]
                  in
                  List.exists
                    (fun lean_name ->
                      string_contains_lean_identifier ~needle:lean_name
                        text)
                    field_lean_names
                  || List.exists
                       (fun needle -> string_contains ~needle text)
                       (path_accessor_needles @ data_field_needles)
                in
                let broad_redeemer_field_simp =
                  has_indexed_output_datum_field_predicate
                in
                let simp_defs_for_top_index index =
                  if broad_redeemer_field_simp then
                    simp_defs
                  else
                    let field_lean_names =
                      fields_for_top_index index
                      |> List.concat_map theorem_field_qualified_lean_names
                    in
                    [ "cabolRedeemerPathField";
                      "cabolDataPathField";
                      "cabolRedeemerIntegerPathField";
                      "cabolRedeemerBytesPathField";
                      "cabolRedeemerTxOutRefPathField" ]
                    @ field_lean_names
                    |> List.sort_uniq String.compare
                in
                let facts_for_top_index index =
                  if broad_redeemer_field_simp then
                    facts
                  else
                    valid_fact_names (field_mentions_top_index index)
                    @ source_fact_names_with_projections
                        (field_mentions_top_index index)
                    |> List.sort_uniq String.compare
                in
                let simp_line_for_top_index index =
                  match facts_for_top_index index with
                  | [] -> ""
                  | facts ->
                      Printf.sprintf
                        "      try simp [%s] at %s ⊢\n"
                        (String.concat ", "
                           (simp_defs_for_top_index index))
                        (String.concat " " facts)
                in
                let initial_simp_line =
                  Printf.sprintf
                    "    try simp [%s] at %s ⊢\n"
                    (String.concat ", " simp_defs)
                    fact_names
                in
                let rec field_list_split index list_name =
                  if index > max_top_index then
                    ""
                  else
                    let field_name =
                      Printf.sprintf "redeemerField_%d" index
                    in
                    let rest_name =
                      if index = 0 then
                        "redeemerFieldRest"
                      else
                        Printf.sprintf "redeemerFieldRest%d" index
                    in
                    Printf.sprintf
                      "  all_goals\n    try cases %s <;>\n%s    try contradiction\n    try rename_i %s %s\n%s"
                      list_name
                      (simp_line_for_top_index index)
                      field_name
                      rest_name
                      (field_list_split (index + 1) rest_name)
                in
                let top_level_type_splits =
                  fields
                  |> List.filter_map (fun field ->
                       match
                         field.theorem_field_path, field.theorem_field_kind
                       with
                       | [ index ], Some (LeanInteger | LeanBytes) ->
                           Some index
                       | _ -> None)
                  |> List.sort_uniq compare
                  |> List.map (fun index ->
                       Printf.sprintf
                         "  all_goals\n    try cases redeemerField_%d <;>\n%s    try contradiction\n"
                         index
                         (simp_line_for_top_index index))
                  |> String.concat ""
                in
                "  all_goals\n    cases redeemer\n  all_goals\n"
                ^ tag_simp_line
                ^ initial_simp_line
                ^ "    try contradiction\n    try rename_i redeemerTag redeemerFields\n"
                ^ field_list_split 0 "redeemerFields"
                ^ top_level_type_splits
                ^ tag_conflict_lines
      in
      Printf.sprintf
        "  cases ctx\n  rename_i txInfo redeemer scriptInfo\n  cases txInfo\n  rename_i txInfoInputs txInfoReferenceInputs txInfoOutputs txInfoFee txInfoMint txInfoTxCerts txInfoWdrl txInfoValidRange txInfoSignatories txInfoRedeemers txInfoData txInfoId txInfoVotes txInfoProposalProcedures txInfoCurrentTreasuryAmount txInfoTreasuryDonation\n%s%s%s"
        script_info_split
        input_split
        output_split
      ^ record_split
      ^ address_split
      ^ output_datum_split
      ^ output_datum_field_split
      ^ output_slot_fact_projection
      ^ datum_split
      ^ input_datum_field_split
      ^ input_datum_split
      ^ transparent_datum_contradiction
      ^ spending_datum_field_split
      ^ redeemer_split
      ^ simple_redeemer_constr_split
      ^ validity_range_split
      ^ signatory_split
      ^ output_slot_fact_clear
      ^ projected_data_equality_simp
      ^ indexed_script_hash_rewrite_simp
      ^ indexed_asset_quantity_rewrite_simp
      ^ exact_output_count_collapse_simp
      ^ current_own_input_rewrite_simp
  | Certifying | Rewarding | Voting | Proposing -> ""

let diagnostic_theorem_defs ~program theorem =
  let valid_context = valid_context_guards ~program theorem in
  let source_hypotheses, goal =
    match theorem.conclusion with
    | BlasterAcceptsImplies predicates ->
        ( ["scriptAccepts"],
          conclusion_expr ~program (BlasterAcceptsImplies predicates) )
    | BlasterPredicatesImplyAccepts predicates ->
        ( List.map (predicate_expr ~program) predicates,
          "scriptAccepts" )
  in
  let source_hypothesis_params =
    match theorem.conclusion with
    | BlasterAcceptsImplies _ -> "(scriptAccepts : Prop) "
    | BlasterPredicatesImplyAccepts _ -> ""
  in
  let source_hypothesis_call =
    source_hypotheses_call theorem
  in
  let valid_context_call =
    Printf.sprintf "%s ctx"
      (diagnostic_theorem_name theorem.theorem_name "valid_context")
  in
  let hypotheses = [valid_context_call; source_hypothesis_call] in
  let hypotheses_call =
    hypotheses_call theorem
  in
  let goal_params =
    match theorem.conclusion with
    | BlasterAcceptsImplies _ -> ""
    | BlasterPredicatesImplyAccepts _ -> "(scriptAccepts : Prop) "
  in
  let goal_call =
    match theorem.conclusion with
    | BlasterAcceptsImplies _ ->
        Printf.sprintf "%s ctx"
          (diagnostic_theorem_name theorem.theorem_name "goal")
    | BlasterPredicatesImplyAccepts _ ->
        Printf.sprintf "%s scriptAccepts ctx"
          (diagnostic_theorem_name theorem.theorem_name "goal")
  in
  let hypothesis_projections =
    diagnostic_hypothesis_projection_defs ~program theorem valid_context
  in
  Printf.sprintf
    {|/-- Valid ledger and script-context assumptions for CABOL theorem `%s`. -/
def %s (ctx : ScriptContext) : Prop :=
  %s

/-- Source-level antecedents for CABOL theorem `%s`. -/
def %s %s(ctx : ScriptContext) : Prop :=
  %s

/-- Combined hypotheses for CABOL theorem `%s`, lowered without invoking Blaster. -/
def %s %s(ctx : ScriptContext) : Prop :=
  %s

/-- Goal for CABOL theorem `%s`, lowered without invoking Blaster. -/
def %s %s(ctx : ScriptContext) : Prop :=
  %s

/-- Full CABOL theorem `%s`, lowered without invoking Blaster. -/
def %s (scriptAccepts : Prop) (ctx : ScriptContext) : Prop :=
  %s -> %s

%s
|}
    theorem.theorem_name
    (diagnostic_theorem_name theorem.theorem_name "valid_context")
    (diagnostic_definition_body (prop_conjunction valid_context))
    theorem.theorem_name
    (diagnostic_theorem_name theorem.theorem_name "source_hypotheses")
    source_hypothesis_params
    (diagnostic_definition_body (prop_conjunction source_hypotheses))
    theorem.theorem_name
    (diagnostic_theorem_name theorem.theorem_name "hypotheses")
    source_hypothesis_params
    (diagnostic_definition_body (prop_conjunction hypotheses))
    theorem.theorem_name
    (diagnostic_theorem_name theorem.theorem_name "goal")
    goal_params
    (diagnostic_definition_body (prop_conjunction [goal]))
    theorem.theorem_name
    (diagnostic_theorem_name theorem.theorem_name "obligation")
    hypotheses_call
    goal_call
    hypothesis_projections

let theorem_source ?(solver_timeout = 10) ~program applied_name theorem =
  let theorem_name = lower_lean_name theorem.theorem_name in
  let context_hypothesis = valid_context_hypothesis_lines ~program theorem in
  let hypotheses_name =
    diagnostic_theorem_name theorem.theorem_name "hypotheses"
  in
  let valid_context_name =
    diagnostic_theorem_name theorem.theorem_name "valid_context"
  in
  let source_hypotheses_name =
    diagnostic_theorem_name theorem.theorem_name "source_hypotheses"
  in
  let goal_name =
    diagnostic_theorem_name theorem.theorem_name "goal"
  in
  let obligation_name =
    diagnostic_theorem_name theorem.theorem_name "obligation"
  in
  let projection_facts =
    theorem_projection_fact_lines ~program ~applied_name theorem
  in
  (* Unconditional ACCEPT residual: projection clear drops source hyps that
     structural splits still simp. Residual is (lam _ unit) so isSuccessful is
     trivial after dsimp — skip OCCURS list splits entirely (measured 2026-07-31:
     pure ACCEPT + OCCURS splits after clear => Unknown identifier hSourceN).
     Does NOT authorize product-closing defect fixtures by gutting PROCEDURE. *)
  let structural_splits =
    if entry_paragraph_is_unconditional_accept program then
      ""
    else
      theorem_structural_split_lines ~program ~applied_name theorem
  in
  match theorem.conclusion with
  | BlasterAcceptsImplies _ ->
      Printf.sprintf
        {|/--
CABOL theorem `%s`.

Source-level statement:
  %s

Expanded lowered obligation:
  forall (ctx : ScriptContext),
%s    isSuccessful (%s.prop ctx) ->
    %s := by
-/
theorem %s :
  forall (ctx : ScriptContext),
    %s (isSuccessful (%s.prop ctx)) ctx := by
  intro ctx
  unfold %s
  intro hHypotheses
%s%s  -- Projection lemmas replace the older fully-expanded proof shape:
  -- unfold %s
  -- unfold %s
  -- unfold %s
  all_goals
    unfold %s
    dsimp
    blaster (timeout: %d)
|}
    theorem.theorem_name
    (show_conclusion theorem.conclusion)
    context_hypothesis
    applied_name
    (conclusion_expr ~program theorem.conclusion)
    theorem_name
    obligation_name
    applied_name
    obligation_name
    projection_facts
    structural_splits
    hypotheses_name
    valid_context_name
    source_hypotheses_name
    goal_name
    solver_timeout
  | BlasterPredicatesImplyAccepts predicates ->
      Printf.sprintf
        {|/--
CABOL theorem `%s`.

Source-level statement:
  %s

Expanded lowered obligation:
  forall (ctx : ScriptContext),
%s%s    isSuccessful (%s.prop ctx) := by
-/
theorem %s :
  forall (ctx : ScriptContext),
    %s (isSuccessful (%s.prop ctx)) ctx := by
  intro ctx
  unfold %s
  intro hHypotheses
%s%s  -- Projection lemmas replace the older fully-expanded proof shape:
  -- unfold %s
  -- unfold %s
  -- unfold %s
  all_goals
    unfold %s
    dsimp
    blaster (timeout: %d)
|}
        theorem.theorem_name
        (show_conclusion theorem.conclusion)
        context_hypothesis
        (hypothesis_lines ~program predicates)
        applied_name
        theorem_name
        obligation_name
        applied_name
        obligation_name
        projection_facts
        structural_splits
        hypotheses_name
        valid_context_name
        source_hypotheses_name
        goal_name
        solver_timeout

let lean_toolchain = "leanprover/lean4:v4.24.0"

let plutus_core_blaster_rev =
  "0cc9b4604afc33eb3df9c1d44faeeadf63044869"

let cardano_ledger_api_blaster_rev =
  "577e3eb03b5be09354cfdb1c0d0c12e9e16541a0"

let lean_blaster_rev =
  "402f6d22c1fc42e6e26255faac77e15b2450e4ab"

let lakefile =
  Printf.sprintf
    {|import Lake
open Lake DSL

package «cabol_blaster» where

require PlutusCore from git
  "https://github.com/input-output-hk/PlutusCoreBlaster" @ "%s"
require «CardanoLedgerApi» from git
  "https://github.com/input-output-hk/CardanoLedgerApiBlaster" @ "%s"
require Blaster from git
  "https://github.com/input-output-hk/Lean-blaster" @ "%s"

@[default_target]
lean_lib «CabolBlaster» where
|}
    plutus_core_blaster_rev
    cardano_ledger_api_blaster_rev
    lean_blaster_rev

let root_source =
  {|import CabolBlaster.Spec
import CabolBlaster.Prepared
import CabolBlaster.Obligations
import CabolBlaster.Theorems
import CabolBlaster.Diagnostics
import CabolBlaster.Optimize
|}

let prepared_source_with_prep_fuel_with_profile
      ~proof_profile
      ~prep_fuel
      ~program
      ~artifact_hex =
  validate_theorem_generation program;
  let contract_id = program.identification.node.contract_id in
  let contract_purpose = program.identification.node.script_purpose in
  let validator_name = lower_lean_name contract_id ^ "ObligationValidator" in
  let applied_name = "applied_" ^ lower_lean_name contract_id in
  let input_constructor = lean_input_constructor contract_purpose in
  let prep_profile_comment =
    if proof_profile.recursive_list_walker then
      "\n-- CABOL proof-preparation profile: this validator contains an inlined\n\
       -- recursive list walker. Source obligations can still be inspected via\n\
       -- CabolBlaster.Obligations, but full SCRIPT ACCEPTS proofs may spend\n\
       -- most of their Lake build time in this Prepared module while Blaster\n\
       -- symbolically prepares the recursive UPLC.\n"
    else if proof_profile.recursive_uplc then
      "\n-- CABOL proof-preparation profile: this validator contains inlined\n\
       -- recursion. If full SCRIPT ACCEPTS proofs are slow, isolate the\n\
       -- Prepared phase before tuning theorem obligations.\n"
    else
      ""
  in
  Printf.sprintf
    {|import Blaster
import PlutusCore.Data
import PlutusCore.UPLC
import PlutusCore.UPLC.Utils
import CardanoLedgerApi.V3
import CabolBlaster.Spec

open CardanoLedgerApi.V3
open PlutusCore.Data (Data)
open PlutusCore.UPLC.Utils

-- Large finite cap (not 0): deterministic elaboration failure beats unbounded
-- wall-clock hangs when outer `timeout` is missing (e.g. macOS without GNU coreutils).
set_option maxHeartbeats 40000000

#import_uplc %s PlutusV3 single_cbor_hex %S
%s

-- `#prep_uplc` fuel bounds the generated CEK evaluator. Too-low fuel can
-- make `SCRIPT ACCEPTS` obligations falsify by evaluator exhaustion even
-- when the script accepts under a larger budget. Prefer a fuel-sufficiency
-- witness in pattern/product proofs when expected outcome is Falsified.
#prep_uplc %s %s %s %d

def cabolBlasterPrepFuel : Nat := %d
|}
    validator_name
    artifact_hex
    prep_profile_comment
    applied_name
    validator_name
    input_constructor
    prep_fuel
    prep_fuel

let prepared_source_with_prep_fuel ~prep_fuel ~program ~artifact_hex =
  prepared_source_with_prep_fuel_with_profile
    ~proof_profile:nonrecursive_proof_preparation_profile
    ~prep_fuel ~program ~artifact_hex

let prepared_source ~program ~artifact_hex =
  prepared_source_with_prep_fuel ~prep_fuel:10000 ~program ~artifact_hex

(** Extract binder names from a Lean binder string for theorem LHS apps.

    Handles simple forms like
      "(a b : Integer) (base : ScriptContext)"
    → "a b base"
    and already-bare argument lists ("a b base" → unchanged).
    Not a full Lean parser — good enough for generator-emitted binders. *)
let strip_binder_types (binders : string) : string =
  let s = String.trim binders in
  if s = "" then ""
  else if not (String.contains s ':') then s
  else
    (* Split on ") (" group boundaries, strip types after ':' *)
    let groups =
      s
      |> String.split_on_char ')'
      |> List.filter_map (fun g ->
           let g = String.trim g in
           let g =
             if String.length g > 0 && g.[0] = '(' then
               String.sub g 1 (String.length g - 1)
             else g
           in
           let g = String.trim g in
           if g = "" then None else Some g)
    in
    let names =
      List.concat_map
        (fun g ->
          match String.split_on_char ':' g with
          | [] -> []
          | names_part :: _ ->
              names_part
              |> String.split_on_char ' '
              |> List.filter (fun n -> String.trim n <> ""))
        groups
    in
    String.concat " " names

(** Single-prep pin composition (Opus A4 prep-bridge).

    Emits a Lean module that defines a *composed* residual as the product
    residual applied at a pin context — **no second `#prep_uplc`**.

    Given product `#prep_uplc applied_X … spendingInputs fuel` and a pin
    context builder `pinCtx : α₁ → … → αₙ → ScriptContext` such that
    `pinInputs … = spendingInputs (pinCtx …)` (O5.2-style, usually `rfl`),
    the generated defs satisfy definitionally:

      composed.prop args = product.prop (pinCtx args)
      composed.exec args = product.exec (pinCtx args)

    so the product↔pin residual bridge is `rfl` without co-hosting a second
    specialized prep (which hangs on full residual / productize PreProcess).

    [deep_binders] is the full binder string, e.g.
      "(balBefore balAfter withdrawn : Integer) (base : ScriptContext)".
    [pin_ctx_app] is the full pin-context application, e.g.
      "bank09DeepPinnedCtx balBefore balAfter withdrawn base".
    [composed_name] defaults to ["applied_" ^ id ^ "_composed"] when None.
*)
let prepared_composed_source
      ?(composed_name : string option)
      ~program
      ~deep_binders
      ~pin_ctx_app
      ~prep_fuel
      () =
  validate_theorem_generation program;
  let contract_id = program.identification.node.contract_id in
  let product_applied = "applied_" ^ lower_lean_name contract_id in
  let composed =
    match composed_name with
    | Some n -> n
    | None -> product_applied ^ "_composed"
  in
  let arg_names = strip_binder_types deep_binders in
  Printf.sprintf
    {|import Blaster
import PlutusCore.Data
import PlutusCore.UPLC
import PlutusCore.UPLC.Utils
import CardanoLedgerApi.V3
import CabolBlaster.Prepared
import CabolBlaster.PinnedConversion

open CardanoLedgerApi.V3
open PlutusCore.Data (Data)
open PlutusCore.UPLC.Utils

/-!
# Single-prep pin composition (no second `#prep_uplc`)

Product residual is prepared once in `Prepared.lean` via
`#prep_uplc %s … spendingInputs %d`.

This module defines a *composed* deep residual as the product residual
evaluated at a structure-concrete pin context. Definitional equalities:

  %s.prop args = %s.prop (pinCtx args)
  %s.exec args = %s.exec (pinCtx args)

so the product↔pin residual bridge is `rfl` (see O5.2: pin Term list =
`spendingInputs` pin ctx). Does **not** re-run specialized CEK prep under
the pin conversion fun — that second prep co-hosts poorly with productize
PreProcess (measured exit 134 / hang on full residual).

Pattern residualization (structure collapse at prep time for PropSpecDeep)
still uses a separate second-prep `PreparedDeep` in isolation workdirs.
Composition is the product-side lift/bridge path.
-/

set_option maxHeartbeats 40000000

namespace %s

/-- Composed deep residual: product `.prop` at pin context. -/
noncomputable def prop %s :=
  %s.prop (%s)

/-- Composed deep exec: product `.exec` at pin context. -/
noncomputable def exec %s :=
  %s.exec (%s)

end %s

/-- Same fuel budget as product prep (composition does not re-prepare). -/
def cabolBlasterPrepFuelComposed : Nat := %d

/-- Definitional bridge: composed prop = product prop at pin.

    Use `delta` (not bare `rfl`) so Lean does not reduce the huge product
    residual/exec body while proving the composition identity. -/
theorem %s_prop_eq_product_at_pin %s :
    %s.prop %s =
      %s.prop (%s) := by
  delta %s.prop
  exact Eq.refl _

/-- Definitional bridge: composed exec = product exec at pin. -/
theorem %s_exec_eq_product_at_pin %s :
    %s.exec %s =
      %s.exec (%s) := by
  delta %s.exec
  exact Eq.refl _
|}
    product_applied
    prep_fuel
    composed
    product_applied
    composed
    product_applied
    composed
    deep_binders
    product_applied
    pin_ctx_app
    deep_binders
    product_applied
    pin_ctx_app
    composed
    prep_fuel
    composed
    deep_binders
    composed
    arg_names
    product_applied
    pin_ctx_app
    composed
    composed
    deep_binders
    composed
    arg_names
    product_applied
    pin_ctx_app
    composed

let obligations_source_with_prep_fuel ~prep_fuel:_ ~program ~artifact_hex:_ =
  validate_theorem_generation program;
  let theorem_diagnostics =
    program.verification.node.blaster_theorems
    |> List.map (fun theorem ->
         diagnostic_theorem_defs ~program theorem.node)
    |> String.concat "\n"
  in
  Printf.sprintf
    {|import PlutusCore.Data
import CardanoLedgerApi.V3
import CabolBlaster.Spec

open CardanoLedgerApi.V3
open PlutusCore.Data (Data)
open PlutusCore.Data (equalsData)
open PlutusCore.ByteString (equalsByteString lessThanByteString lessThanEqualsByteString)

-- This module owns the named source-level theorem obligations shared by
-- `Theorems.lean` and `Diagnostics.lean`. It deliberately does not run
-- `#prep_uplc`; expensive UPLC preparation lives in `Prepared.lean`.

%s
|}
    theorem_diagnostics

let obligations_source ~program ~artifact_hex =
  obligations_source_with_prep_fuel ~prep_fuel:10000 ~program
    ~artifact_hex

let lean_source_with_prep_fuel ~prep_fuel:_ ~solver_timeout ~program ~artifact_hex:_ =
  validate_theorem_generation program;
  let contract_id = program.identification.node.contract_id in
  let applied_name = "applied_" ^ lower_lean_name contract_id in
  let theorem_text =
    program.verification.node.blaster_theorems
    |> List.map (fun theorem ->
      theorem_source ~solver_timeout ~program applied_name theorem.node)
    |> String.concat "\n"
  in
  Printf.sprintf
    {|import Blaster
import PlutusCore.Data
import PlutusCore.Data.Lemmas
import PlutusCore.UPLC.Utils
import CardanoLedgerApi.V3
import CabolBlaster.Prepared
import CabolBlaster.Obligations

-- Large finite cap (not 0): bank-00-class residual elaborations can exceed
-- a fixed 2M heartbeats, but unlimited (0) hangs without a wall-clock watchdog.
set_option maxHeartbeats 40000000

open CardanoLedgerApi.V3
open PlutusCore.Data (Data)
open PlutusCore.Data (equalsData)
open PlutusCore.ByteString (equalsByteString lessThanByteString lessThanEqualsByteString)
open PlutusCore.UPLC.Utils

%s
|}
    theorem_text

let lean_source ~program ~artifact_hex =
  lean_source_with_prep_fuel ~prep_fuel:10000 ~solver_timeout:10
    ~program ~artifact_hex

let optimize_command_source ~program:_ applied_name theorem =
  let obligation_name =
    diagnostic_theorem_name theorem.theorem_name "obligation"
  in
  Printf.sprintf
    {|-- Optimized Blaster shape for CABOL theorem `%s`.
-- This command intentionally stops after Blaster's Lean optimization pass. It
-- is for inspecting the symbolic theorem shape when the full solver-backed
-- theorem does not close.
#blaster (only-optimize: 1)
  [ forall (ctx : ScriptContext),
      %s (isSuccessful (%s.prop ctx)) ctx ]
|}
    theorem.theorem_name
    obligation_name
    applied_name

let optimize_source_with_prep_fuel ~prep_fuel:_ ~program ~artifact_hex:_ =
  validate_theorem_generation program;
  let contract_id = program.identification.node.contract_id in
  let applied_name = "applied_" ^ lower_lean_name contract_id in
  let commands =
    program.verification.node.blaster_theorems
    |> List.map (fun theorem ->
         optimize_command_source ~program applied_name theorem.node)
    |> String.concat "\n"
  in
  Printf.sprintf
    {|import Lean
import Blaster
import PlutusCore.Data
import PlutusCore.UPLC.Utils
import CardanoLedgerApi.V3
import CabolBlaster.Prepared
import CabolBlaster.Obligations

open CardanoLedgerApi.V3
open PlutusCore.Data (Data)
open PlutusCore.Data (equalsData)
open PlutusCore.UPLC.Utils

-- Build this module when `CabolBlaster.Theorems` fails and the optimized
-- Blaster proof shape is needed without requiring solver success.

%s
|}
    commands

let optimize_source ~program ~artifact_hex =
  optimize_source_with_prep_fuel ~prep_fuel:10000 ~program
    ~artifact_hex

let diagnostics_source_with_prep_fuel ~prep_fuel:_ ~program ~artifact_hex:_ =
  validate_theorem_generation program;
  let contract_id = program.identification.node.contract_id in
  let applied_name = "applied_" ^ lower_lean_name contract_id in
  Printf.sprintf
    {|import PlutusCore.UPLC.Utils
import CardanoLedgerApi.V3
import CabolBlaster.Prepared
import CabolBlaster.Obligations

open CardanoLedgerApi.V3
open PlutusCore.UPLC.Utils

-- This module intentionally declares no theorems. Build it with
-- `lake build CabolBlaster.Diagnostics`, then import it from a scratch
-- Lean file and evaluate `reprStr (cabolBlasterDiagnosticExecState ctx)`
-- for a concrete context when theorem proof search reports a
-- counterexample or appears fuel-bound.
--
-- `#prep_uplc` fuel bounds the generated CEK evaluator. If this module
-- returns `State.Error` for a context accepted by `pluc`, increase
-- `cabol compile --blaster-prep-fuel`. Compare the executable `.exec`
-- helpers below with `cabolBlasterDiagnosticPropSuccessful`, which uses
-- the same symbolic `.prop` evaluator that generated theorems target.

abbrev cabolBlasterDiagnosticPrepFuel : Nat := cabolBlasterPrepFuel

def cabolBlasterDiagnosticExecState (ctx : ScriptContext) :=
  %s.exec ctx

def cabolBlasterDiagnosticExecSuccessful (ctx : ScriptContext) : Prop :=
  isSuccessful (%s.exec ctx)

def cabolBlasterDiagnosticPropSuccessful (ctx : ScriptContext) : Prop :=
  isSuccessful (%s.prop ctx)
|}
    applied_name
    applied_name
    applied_name

let diagnostics_source ~program ~artifact_hex =
  diagnostics_source_with_prep_fuel ~prep_fuel:10000 ~program
    ~artifact_hex

let manifest_json_with_prep_fuel_with_profile
      ~proof_profile
      ~prep_fuel
      ~solver_timeout
      ~program
      ~uplc_file
      ~flat_file
      ~cbor_file =
  validate_theorem_generation program;
  let source_filename = program_source_filename program in
  let theorem_names =
    program.verification.node.blaster_theorems
    |> List.map (fun t -> t.node.theorem_name)
  in
  let theorem_declarations =
    program.verification.node.blaster_theorems
    |> List.map (fun t ->
         let theorem_name = t.node.theorem_name in
         let lean_name = lower_lean_name theorem_name in
         Printf.sprintf
           {|{
      "theorem": %s,
      "sourceLocation": %s,
      "module": "CabolBlaster.Theorems",
      "name": %s,
      "leanName": %s
    }|}
           (json_string theorem_name)
           (source_location_json t.loc)
           (json_string lean_name)
           (json_string lean_name))
    |> String.concat ",\n    "
  in
  let parameter_json parameter =
    Printf.sprintf
      {|{
        "name": %s,
        "usage": %s,
        "leanName": %s,
        "leanType": %s
      }|}
      (json_string parameter.blaster_parameter_name)
      (json_string
         (show_blaster_parameter_kind
            parameter.blaster_parameter_kind))
      (json_string (external_parameter_placeholder_name parameter))
      (json_string
         (lean_type_of_blaster_parameter_kind
            parameter.blaster_parameter_kind))
  in
  let source_theorems =
    program.verification.node.blaster_theorems
    |> List.map (fun t ->
         let theorem = t.node in
         let predicates =
           theorem.conclusion
           |> conclusion_predicates
           |> List.map (fun predicate ->
                json_string (show_predicate predicate))
           |> String.concat ", "
         in
         let parameters =
           theorem.theorem_parameters
           |> List.map parameter_json
           |> String.concat ", "
         in
         let for_purpose =
           match theorem.theorem_purpose with
           | Some purpose -> show_script_purpose purpose
           | None ->
               show_script_purpose
                 program.identification.node.script_purpose
         in
         let purpose_source =
           match theorem.theorem_purpose with
           | Some _ -> "explicit"
           | None -> "contract-default"
         in
         Printf.sprintf
           {|{
      "theorem": %s,
      "leanName": %s,
      "leanTheorem": {
        "module": "CabolBlaster.Theorems",
        "name": %s
      },
      "diagnostics": {
        "module": "CabolBlaster.Obligations",
        "validContext": %s,
        "sourceHypotheses": %s,
        "hypotheses": %s,
        "goal": %s,
        "obligation": %s
      },
      "forPurpose": %s,
      "forPurposeSource": %s,
      "sourceLocation": %s,
      "assumeValidLedgerContext": %s,
      "assumptions": [%s],
      "parameters": [%s],
      "direction": %s,
      "conclusion": %s,
      "predicates": [%s]
    }|}
           (json_string theorem.theorem_name)
           (json_string (lower_lean_name theorem.theorem_name))
           (json_string (lower_lean_name theorem.theorem_name))
           (json_string
              (diagnostic_theorem_name theorem.theorem_name
                 "valid_context"))
           (json_string
              (diagnostic_theorem_name theorem.theorem_name
                 "source_hypotheses"))
           (json_string (diagnostic_theorem_name theorem.theorem_name "hypotheses"))
           (json_string (diagnostic_theorem_name theorem.theorem_name "goal"))
           (json_string (diagnostic_theorem_name theorem.theorem_name "obligation"))
           (json_string for_purpose)
           (json_string purpose_source)
           (source_location_json t.loc)
           (if theorem.assume_valid_context then "true" else "false")
           (if theorem.assume_valid_context then
              json_string "VALID LEDGER CONTEXT"
            else
              "")
           parameters
           (json_string (conclusion_direction theorem.conclusion))
           (json_string (show_conclusion theorem.conclusion))
           predicates)
    |> String.concat ",\n    "
  in
  let theorem_parameters =
    unique_blaster_theorem_parameters program
    |> List.map parameter_json
    |> String.concat ",\n    "
  in
  let theorem_diagnostics =
    program.verification.node.blaster_theorems
    |> List.map (fun t ->
         let theorem_name = t.node.theorem_name in
         Printf.sprintf
           {|{
      "theorem": %s,
      "sourceLocation": %s,
      "module": "CabolBlaster.Obligations",
      "validContext": %s,
      "sourceHypotheses": %s,
      "hypotheses": %s,
      "goal": %s,
      "obligation": %s
    }|}
           (json_string theorem_name)
           (source_location_json t.loc)
           (json_string (diagnostic_theorem_name theorem_name "valid_context"))
           (json_string
              (diagnostic_theorem_name theorem_name "source_hypotheses"))
           (json_string (diagnostic_theorem_name theorem_name "hypotheses"))
           (json_string (diagnostic_theorem_name theorem_name "goal"))
           (json_string (diagnostic_theorem_name theorem_name "obligation")))
    |> String.concat ",\n    "
  in
  let quoted xs =
    xs
    |> List.map json_string
    |> String.concat ", "
  in
  Printf.sprintf
    {|{
  "contract": %s,
  "purpose": %s,
  "source": %s,
  "artifacts": {
    "uplc": %s,
    "flat": %s,
    "singleCborHex": %s
  },
  "lean": {
    "toolchain": %s,
    "root": "CabolBlaster.lean",
    "rootTarget": "CabolBlaster",
    "spec": "CabolBlaster/Spec.lean",
    "prepared": "CabolBlaster/Prepared.lean",
    "obligations": "CabolBlaster/Obligations.lean",
    "theorems": "CabolBlaster/Theorems.lean",
    "diagnostics": "CabolBlaster/Diagnostics.lean",
    "optimize": "CabolBlaster/Optimize.lean",
    "buildTargets": [
      "CabolBlaster.Spec",
      "CabolBlaster.Prepared",
      "CabolBlaster.Obligations",
      "CabolBlaster.Theorems",
      "CabolBlaster.Diagnostics",
      "CabolBlaster.Optimize"
    ],
    "prepFuel": %d,
    "solverTimeoutSeconds": %d
  },
  "requirements": {
    "runner": "scripts/run_blaster_manifest.sh",
    "requiredCommands": ["lake", "git", "cvc5", "z3"],
    "nixFallback": "nix develop . --command lake",
    "wallClockTimeoutEnv": "BLASTER_LAKE_TIMEOUT_SECONDS"
  },
  "proofPreparation": {
    "recursiveUplc": %s,
    "recursiveListWalker": %s,
    "preparedPhase": %s,
    "uplcTextBytes": %d,
    "uplcTextLines": %d,
    "uplcBuiltinCount": %d
  },
  "blasterDependencies": {
    "PlutusCoreBlaster": {
      "url": "https://github.com/input-output-hk/PlutusCoreBlaster",
      "rev": %s
    },
    "CardanoLedgerApiBlaster": {
      "url": "https://github.com/input-output-hk/CardanoLedgerApiBlaster",
      "rev": %s
    },
    "Lean-blaster": {
      "url": "https://github.com/input-output-hk/Lean-blaster",
      "rev": %s
    }
  },
  "theorems": [%s],
  "theoremParameters": [%s],
  "sourceTheorems": [%s],
  "theoremDeclarations": [%s],
  "theoremDiagnostics": [%s]
}
|}
    (json_string program.identification.node.contract_id)
    (json_string (show_script_purpose program.identification.node.script_purpose))
    (source_file_json source_filename)
    (json_string uplc_file)
    (json_string flat_file)
    (json_string cbor_file)
    (json_string lean_toolchain)
    prep_fuel
    solver_timeout
    (if proof_profile.recursive_uplc then "true" else "false")
    (if proof_profile.recursive_list_walker then "true" else "false")
    (json_string
       (if proof_profile.recursive_list_walker then
          "recursive-list-walker"
        else if proof_profile.recursive_uplc then
          "recursive-uplc"
        else
          "nonrecursive"))
    proof_profile.uplc_text_bytes
    proof_profile.uplc_text_lines
    proof_profile.uplc_builtin_count
    (json_string plutus_core_blaster_rev)
    (json_string cardano_ledger_api_blaster_rev)
    (json_string lean_blaster_rev)
    (quoted theorem_names)
    theorem_parameters
    source_theorems
    theorem_declarations
    theorem_diagnostics

let manifest_json_with_prep_fuel ~prep_fuel ~solver_timeout ~program
      ~uplc_file ~flat_file ~cbor_file =
  manifest_json_with_prep_fuel_with_profile
    ~proof_profile:nonrecursive_proof_preparation_profile
    ~prep_fuel ~solver_timeout ~program ~uplc_file ~flat_file ~cbor_file

let manifest_json ~program ~uplc_file ~flat_file ~cbor_file =
  manifest_json_with_prep_fuel ~prep_fuel:10000 ~solver_timeout:10
    ~program ~uplc_file ~flat_file ~cbor_file

let readme_source_with_prep_fuel_with_profile
      ~proof_profile
      ~prep_fuel
      ~solver_timeout
      ~program
      ~uplc_file
      ~flat_file
      ~cbor_file =
  validate_theorem_generation program;
  let purpose = program.identification.node.script_purpose in
  let source_filename = program_source_filename program in
  let source_label =
    if source_filename = "" then "unknown source" else source_filename
  in
  let theorem_lines =
    program.verification.node.blaster_theorems
    |> List.map (fun theorem ->
         let source = theorem.node in
         let theorem_purpose =
           Option.value source.theorem_purpose ~default:purpose
         in
         let purpose_source =
           match source.theorem_purpose with
           | Some _ -> "explicit"
           | None -> "contract default"
         in
         Printf.sprintf
           "- `%s` -> `%s` (`FOR %s`, %s, at `%s`)"
           source.theorem_name
           (lower_lean_name source.theorem_name)
           (show_script_purpose theorem_purpose)
           purpose_source
           (show_source_location theorem.loc))
    |> String.concat "\n"
  in
  let parameter_lines =
    program.verification.node.blaster_theorems
    |> List.concat_map (fun theorem ->
         let source = theorem.node in
         source.theorem_parameters
         |> List.map (fun parameter ->
              Printf.sprintf
                "- `%s` parameter `%s` (`USAGE %s`, Lean `%s : %s`)"
                source.theorem_name
                parameter.blaster_parameter_name
                (show_blaster_parameter_kind
                   parameter.blaster_parameter_kind)
                (external_parameter_placeholder_name parameter)
                (lean_type_of_blaster_parameter_kind
                   parameter.blaster_parameter_kind)))
    |> String.concat "\n"
  in
  let preparation_note =
    if proof_profile.recursive_list_walker then
      "This validator contains recursive CABOL list-walker UPLC; `CabolBlaster/Prepared.lean` records the preparation warning."
    else if proof_profile.recursive_uplc then
      "This validator contains recursive UPLC; `CabolBlaster/Prepared.lean` records the preparation warning."
    else
      "The prepared validator is nonrecursive under the current CABOL proof-preparation profile."
  in
  Printf.sprintf
    {|# CABOL Blaster Project

Contract: `%s`
Purpose: `%s`
Source: `%s`

This directory was generated from in-source CABOL `VERIFICATION DIVISION`
/ `BLASTER SECTION` theorem annotations.

## Source Theorems

%s

## Theorem Parameters

%s

## Generated Artifacts

- `%s`
- `%s`
- `%s`
- `manifest.json`
- `CabolBlaster/Spec.lean`
- `CabolBlaster/Prepared.lean`
- `CabolBlaster/Obligations.lean`
- `CabolBlaster/Theorems.lean`
- `CabolBlaster/Diagnostics.lean`
- `CabolBlaster/Optimize.lean`

## Commands

Required tools for proof builds: `lake`, `git`, `cvc5`, and `z3`.
From the CABOL repository root, `scripts/run_blaster_manifest.sh` can
fall back to `nix develop . --command lake` when ambient `lake` is
unavailable. Set `BLASTER_LAKE_TIMEOUT_SECONDS` to adjust the
per-command wall-clock timeout.

From the CABOL repository root, prefer the manifest-driven runner:

```sh
scripts/run_blaster_manifest.sh path/to/blaster-project
```

The runner reads `lean.buildTargets` from `manifest.json`, applies the
configured Lake timeout, and can fall back to the CABOL flake dev shell
when ambient `lake` is unavailable.

Inside this generated project, the equivalent raw Lake commands are:

```sh
lake update
lake build CabolBlaster.Spec
lake build CabolBlaster.Obligations
lake build CabolBlaster.Theorems
lake build CabolBlaster.Diagnostics
lake build CabolBlaster.Optimize
```

To build the package root that imports every generated module:

```sh
lake build CabolBlaster
```

Default `#prep_uplc` fuel: `%d`
Default `blaster` solver timeout: `%d` seconds

%s
UPLC text profile: `%d` bytes, `%d` lines, `%d` builtin occurrences.
|}
    program.identification.node.contract_id
    (show_script_purpose purpose)
    source_label
    (if theorem_lines = "" then "- No source theorems." else theorem_lines)
    (if parameter_lines = "" then
       "- No explicit theorem parameters."
     else
       parameter_lines)
    uplc_file
    flat_file
    cbor_file
    prep_fuel
    solver_timeout
    preparation_note
    proof_profile.uplc_text_bytes
    proof_profile.uplc_text_lines
    proof_profile.uplc_builtin_count

let readme_source_with_prep_fuel ~prep_fuel ~solver_timeout ~program
      ~uplc_file ~flat_file ~cbor_file =
  readme_source_with_prep_fuel_with_profile
    ~proof_profile:nonrecursive_proof_preparation_profile
    ~prep_fuel ~solver_timeout ~program ~uplc_file ~flat_file ~cbor_file

let readme_source ~program ~uplc_file ~flat_file ~cbor_file =
  readme_source_with_prep_fuel ~prep_fuel:10000 ~solver_timeout:10
    ~program ~uplc_file ~flat_file ~cbor_file

let hex_of_bytes bytes =
  let hex = Buffer.create (Bytes.length bytes * 2) in
  Bytes.iter
    (fun c -> Buffer.add_string hex (Printf.sprintf "%02x" (Char.code c)))
    bytes;
  Buffer.contents hex

let single_cbor_wrap_hex flat_bytes =
  let inner = Buffer.create (Bytes.length flat_bytes + 8) in
  Cabol_common.Cip57.cbor_bs_header inner (Bytes.length flat_bytes);
  Buffer.add_bytes inner flat_bytes;
  Buffer.to_bytes inner |> hex_of_bytes

let generate_with_prep_fuel
      ~prep_fuel
      ~solver_timeout
      ~program
      ~uplc_text
      ~flat_bytes
      ~output_dir =
  if program.verification.node.blaster_theorems = [] then
    ()
  else begin
    validate_theorem_generation program;
    ensure_dir output_dir;
    let artifacts_dir = Filename.concat output_dir "artifacts" in
    let lean_dir = Filename.concat output_dir "CabolBlaster" in
    ensure_dir artifacts_dir;
    ensure_dir lean_dir;

    let base = lower_lean_name program.identification.node.contract_id in
    let uplc_name = base ^ ".uplc" in
    let flat_name = base ^ ".flat" in
    let cbor_name = base ^ ".single-cbor.hex" in
    let uplc_path = Filename.concat artifacts_dir uplc_name in
    let flat_path = Filename.concat artifacts_dir flat_name in
    let cbor_path = Filename.concat artifacts_dir cbor_name in
    let cbor_hex = single_cbor_wrap_hex flat_bytes in
    let proof_profile = proof_preparation_profile_of_uplc_text uplc_text in

    write_text_file (Filename.concat output_dir "lakefile.lean") lakefile;
    write_text_file (Filename.concat output_dir "lean-toolchain")
      (lean_toolchain ^ "\n");
    write_text_file (Filename.concat output_dir "CabolBlaster.lean")
      root_source;
    write_text_file uplc_path uplc_text;
    write_binary_file flat_path flat_bytes;
    write_text_file cbor_path (cbor_hex ^ "\n");
    write_text_file
      (Filename.concat lean_dir "Spec.lean")
      (spec_source ~program);
    write_text_file
      (Filename.concat lean_dir "Prepared.lean")
      (prepared_source_with_prep_fuel_with_profile ~program
         ~proof_profile
         ~artifact_hex:("artifacts/" ^ cbor_name) ~prep_fuel);
    write_text_file
      (Filename.concat lean_dir "Obligations.lean")
      (obligations_source_with_prep_fuel ~program
         ~artifact_hex:("artifacts/" ^ cbor_name) ~prep_fuel);
    write_text_file
      (Filename.concat lean_dir "Theorems.lean")
      (lean_source_with_prep_fuel ~program
         ~artifact_hex:("artifacts/" ^ cbor_name) ~prep_fuel
         ~solver_timeout);
    write_text_file
      (Filename.concat lean_dir "Diagnostics.lean")
      (diagnostics_source_with_prep_fuel ~program
         ~artifact_hex:("artifacts/" ^ cbor_name) ~prep_fuel);
    write_text_file
      (Filename.concat lean_dir "Optimize.lean")
      (optimize_source_with_prep_fuel ~program
         ~artifact_hex:("artifacts/" ^ cbor_name) ~prep_fuel);
    write_text_file
      (Filename.concat output_dir "manifest.json")
      (manifest_json_with_prep_fuel_with_profile ~program
         ~proof_profile
         ~uplc_file:("artifacts/" ^ uplc_name)
         ~flat_file:("artifacts/" ^ flat_name)
         ~cbor_file:("artifacts/" ^ cbor_name)
         ~prep_fuel
         ~solver_timeout);
    write_text_file
      (Filename.concat output_dir "README.md")
      (readme_source_with_prep_fuel_with_profile ~program
         ~proof_profile
         ~uplc_file:("artifacts/" ^ uplc_name)
         ~flat_file:("artifacts/" ^ flat_name)
         ~cbor_file:("artifacts/" ^ cbor_name)
         ~prep_fuel
         ~solver_timeout)
  end

let generate ~program ~uplc_text ~flat_bytes ~output_dir =
  generate_with_prep_fuel ~prep_fuel:10000 ~solver_timeout:10
    ~program ~uplc_text ~flat_bytes ~output_dir
