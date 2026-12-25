include Blaster_spec_internal
open Cabol_common.Ast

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

(* Forward ledger-map order (R1-1 ruling 1A): both scans below match
   the wire [MapData] list head-to-tail — the first [policy_limit]
   policies and, under a matched policy, the first [token_limit]
   tokens, first match wins. This mirrors the runtime [EMapFold]
   left fold over the same list, so predicate and runtime agree on
   bounded scans (e.g. a lovelace-headed [Value]). *)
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
