include Blaster_predicate_internal
open Cabol_common.Ast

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
  match theorem.theorem_purpose with
  | Some purpose -> purpose
  | None -> named_contract_purpose program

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

(* Match the compiler's physical table domain even without a request for
   additional ledger validity assumptions. Keep the small spine visible to
   structural projection tactics. Large tables use a compact length guard. *)
let theorem_context_bound_guards program =
  let guard (t : Cabol_common.Linkage_role.ledger_table) =
    let prefix, field = match t.field with
      | 0 -> "input", "Inputs" | 1 -> "referenceInput", "ReferenceInputs"
      | 2 -> "output", "Outputs" | 4 -> "mint", "Mint"
      | 5 -> "cert", "TxCerts" | 6 -> "withdrawal", "Wdrl"
      | 8 -> "signer", "Signatories" | 9 -> "redeemer", "Redeemers"
      | 10 -> "datum", "Data" | 12 -> "voter", "Votes"
      | 13 -> "proposal", "ProposalProcedures"
      | _ -> invalid_arg "non-collection TxInfo field" in
    let xs = "ctx.scriptContextTxInfo.txInfo" ^ field in
    let rec loop n expr =
      if n = t.maximum then
        Printf.sprintf "(match %s with | [] => True | _ :: _ => False)" expr
      else
        let tail = Printf.sprintf "%sBoundRest%d" prefix (t.maximum - n) in
        Printf.sprintf "(match %s with | [] => %s | _ :: %s => %s)"
          expr (if n >= t.minimum then "True" else "False") tail (loop (n+1) tail)
    in
    if t.maximum <= 32 then loop 0 xs
    else Printf.sprintf "(%d ≤ %s.length ∧ %s.length ≤ %d)"
      t.minimum xs xs t.maximum
  in
  List.map guard (Cabol_common.Linkage_role.ledger_tables program)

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

let theorem_constructor_guard_expr ~program source path =
  let record role value pattern =
    let fields, guard =
      match linkage_record_arity ~path program role with
      | None -> "_", "True"
      | Some width -> "fields", Printf.sprintf "fields.length = %d" width
    in
    Some (Printf.sprintf "(match %s with | %s => %s | _ => False)"
            value (Printf.sprintf pattern fields) guard)
  in
  match source, path with
  | SourceDatum, [] ->
      record `Datum "cabolSpendingDatum ctx" "some (Data.Constr 0 %s)"
  | SourceRedeemer, [] ->
      record `Redeemer "ctx.scriptContextRedeemer" "Data.Constr 0 %s"
  | (SourceDatum | SourceRedeemer), _ ->
      let role = if source = SourceDatum then `Datum else `Redeemer in
      record role
        (Printf.sprintf "%s %s ctx" (lean_data_path_accessor source) (lean_nat_list path))
        "some (Data.Constr 0 %s)"
  | (SourceCurrentCertificate
    | SourceReferenceInput _
    | SourceCurrentProposalAction
    | SourceCurrentProposal
    | SourceCurrentStakeCredential
    | SourceCurrentVoter), _ ->
      None

let theorem_constructor_guard_exprs ~program field =
  proper_prefixes field.theorem_field_path
  |> List.filter_map
       (theorem_constructor_guard_expr ~program field.theorem_field_source)

let theorem_linkage_root_guard_exprs program =
  theorem_fields program
  |> List.filter_map (fun field ->
       match field.theorem_field_source with
       | SourceDatum | SourceRedeemer ->
           theorem_constructor_guard_expr ~program field.theorem_field_source []
       | SourceCurrentCertificate
       | SourceReferenceInput _
       | SourceCurrentProposalAction
       | SourceCurrentProposal
       | SourceCurrentStakeCredential
       | SourceCurrentVoter ->
           None)
  |> List.sort_uniq String.compare

(* WO-D2b step 2 (validated-precondition hypotheses): the audited partial
   ops are Option-totalled, and the typed Integer/CurrencySymbol/Data
   operand positions carry an explicit some/none channel whose none arm is
   the historical typed guard. For every theorem whose boolean
   integer-FUNCTION hypotheses read a datum field through a
   DATA-CONSTR-TAG over DATA-CONSTR-FIELD-DATA chain (ctf-08's borrower
   and skipped-borrower address reads), add the explicit
   validated-precondition hypothesis: the datum field read via the
   defaulting op has Constr shape (Muse G3 P2-2: the guard asserts
   Constr-shape only — `Data.Constr _ _` — never a tag value; the tag
   VALUE comes from the theorem's own predicates, which already pin it,
   so no CEK-success context is excluded beyond the CEK-failure ones).
   This makes the typed
   guard arms unreachable in that theorem — the CEK fails on those
   contexts instead, so the model matches the reference. THEOREM-DOMAIN
   CHANGE: flagged in the WO-D2b worker report for supervisor + Muse G3
   review. Other audited chains (bare tags, list heads/tails, unI/unB) are
   exercised by no product row today and stay un-preconditioned. *)
let theorem_partial_op_precondition_guards ~program:_ theorem =
  let predicates =
    match theorem.conclusion with
    | BlasterAcceptsImplies predicates
    | BlasterPredicatesImplyAccepts predicates ->
        predicates
  in
  let rec operand_constr_field_chains operand acc =
    match operand with
    | OpFunctionCall (name, [inner])
      when is_data_constr_tag_function_name name ->
        (match inner with
         | OpFunctionCall (inner_name, [field_arg; OpInteger index])
           when is_data_constr_field_data_function_name inner_name
                && index >= 0 ->
             operand_constr_field_chains field_arg ((field_arg, index) :: acc)
         | other -> operand_constr_field_chains other acc)
    | OpFunctionCall (_, args) ->
        List.fold_left
          (fun acc arg -> operand_constr_field_chains arg acc)
          acc args
    | _ -> acc
  in
  predicates
  |> List.concat_map (fun predicate ->
         match predicate with
         | BlasterFunctionBoolIs (OpFunctionCall (name, args), _)
           when lean_bool_integer_function_name name <> None ->
             List.concat_map
               (fun arg -> operand_constr_field_chains arg [])
               args
         | _ -> [])
  |> List.map (fun (field_arg, index) ->
         Printf.sprintf
           "(match cabolDataConstrFieldData (%s) %d with\n   | some (Data.Constr _ _) => True\n   | _ => False)"
           (lean_data_operand field_arg)
           index)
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
    (purpose_guards
     @ theorem_context_bound_guards program
     @ theorem_partial_op_precondition_guards ~program theorem)
    |> List.sort_uniq String.compare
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
            theorem_constructor_guard_exprs ~program field
            @ [theorem_field_guard_expr field]))
      @ transparent_singleton_txout_value_validity_guards ~program purpose
    in
    (guards @ theorem_partial_op_precondition_guards ~program theorem)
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
  | BlasterAcceptsImplies _ -> ""
  | BlasterPredicatesImplyAccepts predicates ->
      let output_projection_lines predicate lines =
        match indexed_output_predicate_index predicate with
        | Some output_index
          when output_index >= max_output_projection_index ->
            []
        | _ -> lines
      in
      let projection_lines =
        predicates
        |> List.mapi (fun index predicate ->
             let fact_name = Printf.sprintf "hSource%d" (index + 1) in
             match predicate with
             | BlasterInputAtScriptHash _ ->
                 Some
                   [ Printf.sprintf
                         "    try have %sIndexedInput := %s\n"
                         fact_name
                         fact_name ]
             | BlasterInputAtScriptHashDatumFieldEquals _ ->
                 Some
                   [ Printf.sprintf
                         "    try have %sIndexedScript := %s.left\n"
                         fact_name
                         fact_name;
                       Printf.sprintf
                         "    try have %sIndexedDatumField := %s.right\n"
                         fact_name
                         fact_name ]
             | BlasterInputAtScriptHashLovelaceTotalQuantity _ ->
                 Some
                   [ Printf.sprintf
                         "    try have %sIndexedScript := %s.left\n"
                         fact_name
                         fact_name;
                       Printf.sprintf
                         "    try have %sIndexedLovelace := %s.right\n"
                         fact_name
                         fact_name ]
             | BlasterInputAtScriptHashAssetTotalQuantity _ ->
                 Some
                   [ Printf.sprintf
                         "    try have %sIndexedScript := %s.left\n"
                         fact_name
                         fact_name;
                       Printf.sprintf
                         "    try have %sIndexedAsset := %s.right\n"
                         fact_name
                         fact_name ]
             | BlasterCurrentSpendingUtxoIsInput input_index ->
                 let input_ref_name =
                   input_out_ref_record_name input_index
                 in
                 Some
                   [ Printf.sprintf
                         "    try have %sIndexedOwnInput : %s = ownTxOutRef := by simpa using %s\n"
                         fact_name
                         input_ref_name
                         fact_name ]
             | BlasterOutputAtScriptHash _ ->
                 Some
                   (output_projection_lines predicate
                      [ Printf.sprintf
                          "    try have %sIndexedOutput := %s\n"
                          fact_name
                          fact_name ])
             | BlasterOutputAtScriptHashDatumFieldEquals _ ->
                 Some
                   (output_projection_lines predicate
                      [ Printf.sprintf
                          "    try have %sIndexedScript := %s.left\n"
                          fact_name
                          fact_name;
                        Printf.sprintf
                          "    try have %sIndexedDatumField := %s.right\n"
                          fact_name
                          fact_name ])
             | BlasterOutputAtScriptHashLovelaceTotalQuantity _ ->
                 Some
                   (output_projection_lines predicate
                      [ Printf.sprintf
                          "    try have %sIndexedScript := %s.left\n"
                          fact_name
                          fact_name;
                        Printf.sprintf
                          "    try have %sIndexedLovelace := %s.right\n"
                          fact_name
                          fact_name ])
             | BlasterOutputAtScriptHashAssetTotalQuantity _ ->
                 Some
                   (output_projection_lines predicate
                      [ Printf.sprintf
                          "    try have %sIndexedScript := %s.left\n"
                          fact_name
                          fact_name;
                        Printf.sprintf
                          "    try have %sIndexedAsset := %s.right\n"
                          fact_name
                          fact_name ])
             | BlasterOutputAtAddress _
             | BlasterOutputAtAddressLovelaceAtLeast _ ->
                 Some
                   (output_projection_lines predicate
                      [ Printf.sprintf
                          "    try have %sIndexedOutput := %s\n"
                          fact_name
                          fact_name ])
             | BlasterOutputAtAddressAssetTotalQuantity _ ->
                 Some
                   (output_projection_lines predicate
                      [ Printf.sprintf
                          "    try have %sIndexedAddress := %s.left\n"
                          fact_name
                          fact_name;
                        Printf.sprintf
                          "    try have %sIndexedAsset := %s.right\n"
                          fact_name
                          fact_name ])
             | _ -> None)
        |> List.filter_map (fun projection -> projection)
        |> List.concat
      in
      (* No per-predicate `try clear hSourceN` lines are generated: the
         obligation validator enforces the source hypotheses, and clearing
         them lets the closing tactic falsify with a vacuous context (see
         the note in theorem_projection_fact_lines). The projected Indexed
         facts are added; the originals stay with them. *)
      if projection_lines = [] then
        ""
      else
        "  all_goals\n" ^ String.concat "" projection_lines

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

let theorem_skips_indexed_projection_blocks ~program theorem =
  match theorem.conclusion with
  | BlasterPredicatesImplyAccepts _ ->
      entry_paragraph_is_unconditional_accept program
  | BlasterAcceptsImplies _ -> false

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
               "  have %s :=\n    cabolIntegerEquals_eq _ _ %s\n"
               (theorem_source_fact_name index hypothesis)
               source_name
         else
           base)
  in
  (* The obligation validator enforces every valid-context and source
     hypothesis: Obligations.lean `<name>_obligation` is the full
     hypotheses -> goal implication, and the compiled program checks the
     enforced ones at runtime. Clearing any derived fact lets the closing
     tactic falsify the goal with a context that violates the cleared
     hypothesis — a vacuous counterexample that refutes nothing about the
     stated theorem. So no derived fact is cleared here: the kept set is
     exactly the obligation's antecedent set (all hValidContext* and all
     hSource*, plus their Indexed projections). Only the subsumed
     conjunctions are dropped, and that clear is lossless (every conjunct
     is projected into its own hypothesis above). *)
  base_facts @ valid_facts @ source_facts
  |> String.concat ""
  |> fun facts ->
  facts ^ "  clear hHypotheses hValidContext hSourceHypotheses\n"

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

(* At indexed inputs, projections from different records share redeemer
   fields. Eliminate the exact LINKAGE spine once, before branching on any
   transaction data. Keep the shape proof local to the generated theorem. *)
let exact_redeemer_shape width =
  let fields = List.init width (Printf.sprintf "redeemerField_%d") in
  let names = String.concat ", " fields in
  let pattern =
    List.fold_right
      (fun field tail -> Printf.sprintf "_ | ⟨%s, %s⟩" field tail)
      fields "rest"
  in
  Printf.sprintf
    "  have hRecord : ∀ d : Data, (match d with | Data.Constr 0 fs => fs.length = %d | _ => False) →\n      ∃ %s : Data, d = Data.Constr 0 [%s] := by\n    intro d h\n    split at h <;> try contradiction\n    rename_i fields\n    rcases fields with %s <;> simp at h\n    subst rest\n    exact ⟨%srfl⟩\n"
    width (String.concat " " fields) names pattern
    (String.concat "" (List.map (fun _ -> "_, ") fields))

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
        "  cases ctx\n  rename_i txInfo redeemer scriptInfo\n  cases txInfo\n  rename_i txInfoInputs txInfoReferenceInputs txInfoOutputs txInfoFee txInfoMint txInfoTxCerts txInfoWdrl txInfoValidRange txInfoSignatories txInfoRedeemers txInfoData txInfoId txInfoVotes txInfoProposalProcedures txInfoCurrentTreasuryAmount txInfoTreasuryDonation\n  cases scriptInfo <;>\n    simp at %s\n  rename_i ownTxOutRef ownDatum\n  all_goals\n    cases ownDatum <;>\n      try simp at %s\n    try contradiction\n  all_goals\n    try rename_i spendingDatum\n    try cases spendingDatum with\n    | Constr spendingDatumTag spendingDatumFields =>\n      try simp at %s\n      try contradiction\n    | Map spendingDatumMap =>\n      try simp at %s\n      try contradiction\n    | List spendingDatumList =>\n      try simp at %s\n      try contradiction\n    | I spendingDatumInteger =>\n      try simp at %s\n      try contradiction\n    | B spendingDatumBytes =>\n      try simp at %s\n      try contradiction\n  all_goals\n    try cases spendingDatumFields with\n    | nil =>\n      try simp at %s\n      try contradiction\n    | cons spendingDatumField_0 spendingDatumFieldRest =>\n      try simp at %s\n      try contradiction\n  all_goals\n    try cases spendingDatumFieldRest with\n    | nil =>\n      try simp at %s\n      try contradiction\n    | cons spendingDatumField_1 spendingDatumFieldRest1 =>\n      try simp at %s\n      try contradiction\n  all_goals\n    cases redeemer\n  all_goals\n    try simp at %s\n    try contradiction\n    try rename_i redeemerTag redeemerFields\n  all_goals\n    try cases redeemerFields <;>\n      try simp at %s\n    try contradiction\n  all_goals\n    try cases txInfoInputs <;>\n      try simp at %s\n    try contradiction\n    try rename_i inputData1 inputRest\n  all_goals\n    try cases inputRest <;>\n      try simp at %s\n    try contradiction\n  all_goals\n    try (rcases inputData1 with ⟨inputOutRef, inputResolved⟩)\n    try (rcases inputResolved with ⟨inputAddress, inputValue, inputDatum, inputRefScript⟩)\n    try simp at %s\n"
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
                "  all_goals\n    try cases %s with\n    | nil =>\n      try simp at %s ⊢\n      try contradiction\n    | cons %s %s =>\n      try simp at %s ⊢\n      try contradiction\n%s"
                list_name
                fact_names
                field_name
                rest_name
                fact_names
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
            "  all_goals\n    try rename_i spendingDatum\n    try cases spendingDatum with\n    | Constr spendingDatumTag spendingDatumFields =>\n      try simp at %s ⊢\n      try contradiction\n    | Map spendingDatumMap =>\n      try simp at %s ⊢\n      try contradiction\n    | List spendingDatumList =>\n      try simp at %s ⊢\n      try contradiction\n    | I spendingDatumInteger =>\n      try simp at %s ⊢\n      try contradiction\n    | B spendingDatumBytes =>\n      try simp at %s ⊢\n      try contradiction\n"
            fact_names
            fact_names
            fact_names
            fact_names
            fact_names
          ^ field_list_split 0 "spendingDatumFields"
          ^ type_splits
      in
      (* Split the range decoders in the projected source facts. Splitting
         every Data constructor first also expands all impossible shapes. *)
      let validity_range_split =
        let range_source_facts =
          source_fact_names (fun hypothesis ->
              string_contains ~needle:"cabolValidityRange" hypothesis
              || string_contains ~needle:"txInfoValidRange" hypothesis)
          |> List.sort_uniq String.compare
        in
        let source_uses_range =
          List.exists
            (fun hypothesis ->
              string_contains ~needle:"cabolValidityRange" hypothesis)
            source_hypotheses
        in
        if (not source_uses_range) || range_source_facts = [] then
          ""
        else
          let fact_names = String.concat " " range_source_facts in
          let source_mentions needle =
            List.exists
              (fun hypothesis -> string_contains ~needle hypothesis)
              source_hypotheses
          in
          let simp_defs =
            [ ("cabolValidityRangeStartBefore", "cabolValidityRangeStartBefore");
              ("cabolValidityRangeStartAfter", "cabolValidityRangeStartAfter");
              ("cabolValidityRangeEndBefore", "cabolValidityRangeEndBefore");
              ("cabolValidityRangeEndAfter", "cabolValidityRangeEndAfter") ]
            |> List.filter_map (fun (needle, definition) ->
                 if source_mentions needle then Some definition else None)
            |> fun definitions ->
            definitions
            @ (if source_mentions "cabolValidityRangeStart" then
                 [ "cabolFiniteLowerBoundStartFromData" ]
               else [])
            @ (if source_mentions "cabolValidityRangeEnd" then
                 [ "cabolFiniteUpperBoundEndFromData" ]
               else [])
            |> String.concat ", "
          in
          Printf.sprintf "  all_goals\n    try simp [%s] at %s\n" simp_defs fact_names
          ^ String.concat ""
              (List.map
                 (Printf.sprintf
                    "  all_goals\n    try split at %s <;> try contradiction\n")
                 range_source_facts)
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
          let source_signatory_facts =
            source_fact_names (fun hypothesis ->
                string_contains ~needle:"cabolTxSignedBy" hypothesis
                || string_contains ~needle:"txInfoSignatories" hypothesis)
            |> List.sort_uniq String.compare
          in
          let fact_names = String.concat " " source_signatory_facts in
          let split_count =
            match signatories_occurs_bound program with
            | Some n when n > 0 -> min n 2
            | _ -> 1
          in
          let simp indent =
            Printf.sprintf
              "%stry simp [cabolTxSignedByBounded, cabolDataListContainsBounded, cabolBoolHolds, CardanoLedgerApi.V1.Contexts.txInfoSignatoriesToListData] at %s\n"
              indent
              fact_names
          in
          let rec list_split index list_name =
            if index >= split_count then
              Printf.sprintf
                "  all_goals\n    try rcases %s with _ | ⟨_, _⟩\n"
                list_name
            else
              let head_name = Printf.sprintf "sig%d" index in
              let rest_name = Printf.sprintf "sigRest%d" index in
              Printf.sprintf
                "  all_goals\n    try rcases %s with _ | ⟨%s, %s⟩\n%s"
                list_name
                head_name
                rest_name
                (list_split (index + 1) rest_name)
          in
          list_split 0 "txInfoSignatories"
          ^ "  all_goals\n"
          ^ simp "    "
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
      let output_slot_fact_projection =
        if
          ((has_input_bound_guard && input_facts <> [])
           || (has_output_bound_guard && output_facts <> []))
          && not (theorem_skips_indexed_projection_blocks ~program theorem)
        then
          indexed_output_source_fact_projection_blocks
            ~max_output_projection_index:output_split_count theorem
        else
          ""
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
      let projected_record =
        match linkage_record_arity program `Redeemer,
              theorem_constructor_guard_expr ~program SourceRedeemer [] with
        | Some width, Some guard
          when width > 0 && referenced_redeemer_fields <> []
               && indexed_input_datum_field_source_facts theorem <> [] ->
            (match valid_fact_names (String.equal guard) with
             | [ fact ] -> Some (width, fact)
             | _ -> None)
        | _ -> None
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
                match projected_record with
                | Some (width, guard) ->
                    let names =
                      List.init width (Printf.sprintf "redeemerField_%d")
                    in
                    let projections =
                      List.filter
                        (fun fact ->
                          string_contains ~needle:"Indexed" fact
                          && not (string_contains ~needle:"IndexedScript" fact))
                        facts
                    in
                    let project =
                      match projections with
                      | [] -> ""
                      | _ ->
                          Printf.sprintf "    try simp only [%s] at %s\n"
                            (String.concat ", " simp_defs)
                            (String.concat " " projections)
                    in
                    (* Use only the typed field's own shape guard to discard
                       impossible constructors. Simplify the joint facts once. *)
                    let split field =
                      match field.theorem_field_path, field.theorem_field_kind with
                      | [ index ], Some (LeanInteger | LeanBytes) ->
                          let typed = theorem_field_guard_expr field in
                          (match valid_fact_names (String.equal typed) with
                           | [ fact ] ->
                               Printf.sprintf
                                 "  all_goals\n    cases redeemerField_%d <;> simp [cabolRedeemerIntegerPathField, cabolRedeemerBytesPathField, cabolRedeemerPathField, cabolDataPathField] at %s\n"
                                 index fact
                           | _ -> "")
                      | _ -> ""
                    in
                    "  all_goals\n" ^ project
                    ^ Printf.sprintf
                        "    obtain ⟨%s, rfl⟩ := hRecord redeemer %s\n    clear hRecord\n"
                        (String.concat ", " names) guard
                    ^ (fields |> List.map split |> List.sort_uniq String.compare
                       |> String.concat "")
                    ^ "  all_goals\n" ^ tag_simp_line
                    ^ Printf.sprintf "    try simp [%s] at %s\n"
                        (String.concat ", " simp_defs) fact_names
                    ^ tag_conflict_lines
                | None ->
                    "  all_goals\n    cases redeemer\n  all_goals\n"
                    ^ tag_simp_line
                    ^ initial_simp_line
                    ^ "    try contradiction\n    try rename_i redeemerTag redeemerFields\n"
                    ^ field_list_split 0 "redeemerFields"
                    ^ top_level_type_splits
                    ^ tag_conflict_lines
      in
      (match projected_record with
       | Some (width, _) -> exact_redeemer_shape width
       | None -> "")
      ^ Printf.sprintf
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

(* Select a proof tactic from typed projections, never from fixture or
   contract names. Only a complete Lean proof can bypass the fallback. *)
let signed_scan_attempt ~program theorem =
  let open Option in
  let ( let* ) = bind in
  let find_indexed prefix f xs =
    xs |> List.mapi (fun i x -> Printf.sprintf "%s%d" prefix (i+1), x)
       |> List.find_map (fun (name, x) -> map (fun v -> name, v) (f x))
  in
  let* predicates = match theorem.conclusion with
    | BlasterPredicatesImplyAccepts ps -> Some ps
    | BlasterAcceptsImplies _ -> None
  in
  let* limit = signatories_occurs_bound program in
  if limit < 1 || limit > 32 || linkage_record_arity program `Datum <> Some 2
     || theorem_purpose program theorem <> Spending then None else
  let* membership, signer = find_indexed "hSource" (function
    | BlasterTransactionSignedBy op -> Some (placeholder_pubkey_operand_name op)
    | _ -> None) predicates in
  let* upper, deadline = find_indexed "hSource" (function
    | BlasterValidityRangeEndAfter (OpIdentifier _ as op) ->
        Some (placeholder_integer_operand_name op)
    | _ -> None) predicates in
  let guards = valid_context_guards ~program theorem in
  let fact pred =
    find_indexed "hValidContext" (fun g -> if pred g then Some () else None)
      guards |> map fst
  in
  let field name path kind =
    let* f = theorem_field_for_lean_name program name in
    if f.theorem_field_source = SourceDatum && f.theorem_field_path = [path]
       && f.theorem_field_kind = Some kind
    then fact (String.equal (theorem_field_guard_expr f)) else None
  in
  let root source =
    let* guard = theorem_constructor_guard_expr ~program source [] in
    fact (String.equal guard)
  in
  let* integer = field deadline 0 LeanInteger in
  let* bytes = field signer 1 LeanBytes in
  let* datum = root SourceDatum in
  let* redeemer = root SourceRedeemer in
  let* input = fact (fun g ->
    List.mem g (transparent_singleton_spending_input_guard ~program Spending)) in
  let* bound = fact (String.starts_with ~prefix:"(match ctx.scriptContextTxInfo.txInfoSignatories with") in
  let goal = diagnostic_theorem_name theorem.theorem_name "goal" in
  Some (Blaster_signed_scan_internal.attempt ~goal ~limit ~signer ~deadline
    ~membership ~upper ~bytes ~integer ~datum ~redeemer ~input ~bound)

(* The field locations select the applicable projection lemmas. No
   assumptions are added. A different CEK residual falls back to Blaster. *)
let output_projection_attempt ~program theorem =
  let ( let* ) = Option.bind in
  let indexed prefix pred xs =
    List.mapi (fun i x -> Printf.sprintf "%s%d" prefix (i+1), x) xs
    |> List.find_map (fun (name,x) -> Option.map (fun v -> name,v) (pred x))
  in
  let* predicates = match theorem.conclusion with
    | BlasterPredicatesImplyAccepts ps -> Some ps
    | BlasterAcceptsImplies _ -> None
  in
  if outputs_occurs_bound program <> Some 1 || theorem_purpose program theorem <> Spending
     || linkage_record_arity program `Datum <> Some 2 then None else
  let* source, (addr, amount) = indexed "hSource" (function
    | BlasterOutputsAtAddressLovelaceAtLeastCount
        (addr, amount, (BlasterCountExactly (OpInteger 1) | BlasterCountAtLeast (OpInteger 1))) ->
        Some (addr, amount)
    | _ -> None) predicates in
  let guards = valid_context_guards ~program theorem in
  let fact pred =
    indexed "hValidContext" (fun g -> if pred g then Some () else None) guards
    |> Option.map fst
  in
  let root role =
    let* guard = theorem_constructor_guard_expr ~program role [] in
    fact (String.equal guard)
  in
  let field op index =
    let* f = theorem_field_for_operand program op in
    if f.theorem_field_source = SourceDatum && f.theorem_field_path = [index]
    then Some f else None
  in
  let* _ = field addr 0 in
  let* price = field amount 1 in
  let* integer = fact (String.equal (theorem_field_guard_expr price)) in
  let* datum = root SourceDatum in
  let* redeemer = root SourceRedeemer in
  let output g = String.starts_with ~prefix:"(match ctx.scriptContextTxInfo.txInfoOutputs with" g in
  let* bound = fact (fun g -> output g && List.mem g (theorem_context_bound_guards program)) in
  let* valid = fact (fun g -> output g && List.mem g
    (transparent_singleton_txout_value_validity_guards ~program Spending)) in
  let goal = diagnostic_theorem_name theorem.theorem_name "goal" in
  Some (Blaster_output_proof_internal.attempt ~goal ~integer ~datum ~redeemer
    ~bound ~valid ~source ~address:(placeholder_data_operand_name addr)
    ~minimum:(placeholder_integer_operand_name amount))

(* Indexed credentials determine the shape of a two-entry scan. Only use
   already projected facts. The proof must discharge both CEK decisions and
   the final state definitionally, or the normal structural proof runs. *)
(* Select a kernel proof by projected facts, never by a program or theorem
   name. The final CEK decisions still have to agree definitionally with
   the proposed continuation, including the value delta. *)
let continuation_attempt ~program theorem =
  let ( let* ) = Option.bind in
  if inputs_occurs_bound program <> Some 1 || outputs_occurs_bound program <> Some 1
     || theorem_purpose program theorem <> Spending
     || linkage_record_arity program `Datum <> Some 2
     || linkage_record_arity program `Redeemer <> Some 2 then None else
  let* predicates = match theorem.conclusion with
    | BlasterPredicatesImplyAccepts ps -> Some ps
    | BlasterAcceptsImplies _ -> None in
  let source pred =
    List.mapi (fun i p -> i,p) predicates
    |> List.find_map (fun (i,p) -> Option.map (fun v ->
        theorem_source_fact_name i (predicate_expr ~program p),v) (pred p)) in
  let* in_addr, sh = source (function
    | BlasterInputsAtScriptHashCount (sh, BlasterCountExactly (OpInteger 1)) -> Some sh
    | _ -> None) in
  let* out_addr, () = source (function
    | BlasterOutputsAtScriptHashCount (s, BlasterCountExactly (OpInteger 1)) when s = sh -> Some ()
    | _ -> None) in
  let* in_coin, diff = source (function
    | BlasterInputsAtScriptHashAssetTotalQuantity (s, OpLiteral "", OpLiteral "", op)
    | BlasterInputsAtScriptHashLovelaceTotalQuantity (s, op) when s = sh -> Some op
    | _ -> None) in
  let* out_coin, amount = source (function
    | BlasterOutputsAtScriptHashAssetTotalQuantity (s, OpLiteral "", OpLiteral "", op)
    | BlasterOutputsAtScriptHashLovelaceTotalQuantity (s, op) when s = sh -> Some op
    | _ -> None) in
  let* delta = match diff with
    | OpFunctionCall (("SUBTRACT-INTEGER" | "SUBTRACT_INTEGER"), [a; OpInteger n])
      when a = amount && n >= 0 -> Some n
    | _ -> None in
  let* inline, next_data = source (function
    | BlasterOutputsAtScriptHashDatumFromCount (s, _, [r], BlasterCountExactly (OpInteger 1))
      when s = sh -> Some (placeholder_data_operand_name r.replace_value)
    | _ -> None) in
  let valid pred =
    valid_context_guards ~program theorem
    |> List.mapi (fun i g -> Printf.sprintf "hValidContext%d" (i+1),g)
    |> List.find_map (fun (name,g) -> if pred g then Some name else None) in
  let root role =
    let* g = theorem_constructor_guard_expr ~program role [] in
    valid (String.equal g) in
  let* datum = root SourceDatum in
  let* redeemer = root SourceRedeemer in
  let field accessor idx = valid (String.equal (Printf.sprintf
    "(match %s [%d] ctx with | some _ => True | none => False)" accessor idx)) in
  let* bytes = field "cabolDatumBytesPathField" 0 in
  let* integer = field "cabolRedeemerIntegerPathField" 1 in
  let table name guards = valid (fun g -> List.mem g guards &&
    String.starts_with ~prefix:("(match ctx.scriptContextTxInfo." ^ name ^ " with") g) in
  let values = transparent_singleton_txout_value_validity_guards ~program Spending in
  let* valid_i = table "txInfoInputs" values in
  let* valid_o = table "txInfoOutputs" values in
  let* bound = table "txInfoOutputs" (theorem_context_bound_guards program) in
  let goal = diagnostic_theorem_name theorem.theorem_name "goal" in
  Some (Blaster_output_proof_internal.continuation ~goal ~datum ~redeemer ~integer
    ~bytes ~valid_i ~valid_o ~bound ~in_addr ~out_addr ~in_coin ~out_coin ~inline
    ~total:(placeholder_integer_operand_name amount) ~difference:(placeholder_integer_operand_name diff)
    ~next_data ~delta)

let field_update_attempt ~program theorem =
  let ( let* ) = Option.bind in
  if inputs_occurs_bound program <> Some 1 || outputs_occurs_bound program <> Some 1
     || theorem_purpose program theorem <> Spending
     || linkage_record_arity program `Datum <> Some 2 then None else
  let* predicates = match theorem.conclusion with
    | BlasterPredicatesImplyAccepts ps -> Some ps
    | BlasterAcceptsImplies _ -> None in
  let source pred =
    List.mapi (fun i p -> i,p) predicates
    |> List.find_map (fun (i,p) -> Option.map (fun v ->
        theorem_source_fact_name i (predicate_expr ~program p),v) (pred p)) in
  let* inp, sh = source (function
    | BlasterInputsAtScriptHashCount (s, BlasterCountExactly (OpInteger 1)) -> Some s
    | _ -> None) in
  let* out, () = source (function
    | BlasterOutputsAtScriptHashCount (s, BlasterCountExactly (OpInteger 1)) when s = sh -> Some ()
    | _ -> None) in
  let field i = source (function
    | BlasterOutputsAtScriptHashDatumFieldEqualsCount (s,j,v,BlasterCountExactly (OpInteger 1))
      when s = sh && i = j -> Some v
    | _ -> None) in
  let* first, _ = field 0 in
  let* second, key = field 1 in
  let* greater, amount = source (function
    | BlasterOutputsAtScriptHashDatumFieldCompareCount
        (s,0,GreaterThan,v,BlasterCountExactly (OpInteger 1)) when s = sh -> Some v
    | _ -> None) in
  let valid pred =
    valid_context_guards ~program theorem
    |> List.mapi (fun i g -> Printf.sprintf "hValidContext%d" (i+1),g)
    |> List.find_map (fun (name,g) -> if pred g then Some name else None) in
  let* root = theorem_constructor_guard_expr ~program SourceDatum [] in
  let* datum = valid (String.equal root) in
  let guard op idx =
    let* f = theorem_field_for_operand program op in
    if f.theorem_field_source <> SourceDatum || f.theorem_field_path <> [idx] then None
    else valid (String.equal (theorem_field_guard_expr f)) in
  let* integer = guard amount 0 in
  let* bytes = guard key 1 in
  let* own = valid (fun g -> List.mem g
    (transparent_singleton_spending_datum_guard ~program theorem Spending)) in
  let bound name = valid (fun g -> List.mem g (theorem_context_bound_guards program) &&
    String.starts_with ~prefix:("(match ctx.scriptContextTxInfo." ^ name ^ " with") g) in
  let* ibound = bound "txInfoInputs" in
  let* obound = bound "txInfoOutputs" in
  Some (Blaster_indexed_scan_internal.field_update
    ~goal:(diagnostic_theorem_name theorem.theorem_name "goal")
    ~datum ~integer ~bytes ~own ~ibound ~obound ~inp ~out ~first ~second ~greater
    ~amount:(placeholder_integer_operand_name amount) ~key:(placeholder_data_operand_name key))

(* A unique matching input lets us project every corresponding field
   from the same output, in either order. Never assume its position. *)
let companion_attempt ~program theorem =
  let ( let* ) = Option.bind in
  if inputs_occurs_bound program <> Some 2 || outputs_occurs_bound program <> Some 1 ||
     theorem_purpose program theorem <> Spending ||
     linkage_record_arity program `Datum <> Some 2 then None else
  if linkage_record_arity program `Redeemer <> Some 2 then None else
  let* predicates = match theorem.conclusion with
    | BlasterPredicatesImplyAccepts ps -> Some ps
    | BlasterAcceptsImplies _ -> None in
  let source pred =
    List.mapi (fun i p -> i,p) predicates
    |> List.find_map (fun (i,p) -> Option.map (fun v ->
        theorem_source_fact_name i (predicate_expr ~program p),v) (pred p)) in
  let* count, sh = source (function
    | BlasterInputsAtScriptHashCount (s,BlasterCountExactly (OpInteger 1)) -> Some s
    | _ -> None) in
  let* hash = selected_script_hash_operand_name program sh in
  let* payment, (address,amount) = source (function
    | BlasterOutputsAtAddressLovelaceAtLeastCount (a,n,BlasterCountExactly (OpInteger 1)) ->
        Some (a,n)
    | _ -> None) in
  let field idx = source (function
    | BlasterInputsAtScriptHashDatumFieldEqualsCount
        (s,i,v,BlasterCountExactly (OpInteger 1)) when i = idx && s = sh -> Some v
    | _ -> None) in
  let* first, paid = field 0 in
  let* second, destination = field 1 in
  let* fourth, payload = field 3 in
  if paid <> amount || destination <> address then None else
  let valid pred =
    valid_context_guards ~program theorem
    |> List.mapi (fun i g -> Printf.sprintf "hValidContext%d" (i+1),g)
    |> List.find_map (fun (name,g) -> if pred g then Some name else None) in
  let root source =
    let* guard = theorem_constructor_guard_expr ~program source [] in
    valid (String.equal guard) in
  let* datum = root SourceDatum in
  let* redeemer = root SourceRedeemer in
  let at op role index =
    let* f = theorem_field_for_operand program op in
    if f.theorem_field_source = role && f.theorem_field_path = [index]
    then Some f else None in
  let* value = at amount SourceRedeemer 0 in
  let* _ = at address SourceRedeemer 1 in
  let* _ = at payload SourceDatum 1 in
  let* integer = valid (String.equal (theorem_field_guard_expr value)) in
  let table name guards = valid (fun g -> List.mem g guards &&
    String.starts_with ~prefix:("(match ctx.scriptContextTxInfo." ^ name ^ " with") g) in
  let* inputs = table "txInfoInputs" (theorem_context_bound_guards program) in
  let* outputs = table "txInfoOutputs" (theorem_context_bound_guards program) in
  let* valid_o = table "txInfoOutputs"
      (transparent_singleton_txout_value_validity_guards ~program Spending) in
  Some (Blaster_output_proof_internal.companion
    ~goal:(diagnostic_theorem_name theorem.theorem_name "goal")
    ~count ~first ~second ~fourth ~payment ~hash ~datum ~redeemer ~integer
    ~inputs ~outputs ~valid_o ~paid:(placeholder_data_operand_name paid)
    ~amount:(placeholder_integer_operand_name amount)
    ~address:(placeholder_data_operand_name address)
    ~payload:(placeholder_data_operand_name payload))

(* Project the two field equalities by index. Source order, script hashes
   and operand names are immaterial. If the evaluator does not expose this
   sequence of comparisons, solve rolls back to the ordinary proof. *)
let repeated_fields_attempt ~program theorem =
  let ( let* ) = Option.bind in
  if inputs_occurs_bound program <> Some 1 || outputs_occurs_bound program <> Some 3 ||
     theorem_purpose program theorem <> Spending ||
     linkage_record_arity program `Datum <> Some 2 then None else
  let* width = linkage_record_arity program `Redeemer in
  let* predicates = match theorem.conclusion with
    | BlasterPredicatesImplyAccepts ps -> Some ps
    | BlasterAcceptsImplies _ -> None in
  let source pred =
    List.mapi (fun i p -> i,p) predicates
    |> List.find_map (fun (i,p) -> Option.map (fun v ->
        theorem_source_fact_name i (predicate_expr ~program p),v) (pred p)) in
  let* tag, () = source (function
    | BlasterCurrentRedeemerConstrTagIs (OpInteger 0) -> Some ()
    | _ -> None) in
  let* inp, () = source (function
    | BlasterInputsAtScriptHashCount (_,BlasterCountExactly (OpInteger 1)) -> Some ()
    | _ -> None) in
  let* out, sh = source (function
    | BlasterOutputAtScriptHash (0,s) -> Some s | _ -> None) in
  let field idx = source (function
    | BlasterOutputAtScriptHashDatumFieldEquals (0,s,j,v)
      when sh = s && j = idx -> Some v
    | _ -> None) in
  let* first, amount = field 0 in
  let* second, key = field 1 in
  let* middle, () = source (function
    | BlasterOutputAtScriptHashLovelaceTotalQuantity (1,_,_) -> Some ()
    | _ -> None) in
  let* last, () = source (function
    | BlasterOutputAtAddressLovelaceAtLeast (2,_,_) -> Some ()
    | _ -> None) in
  let valid pred =
    valid_context_guards ~program theorem
    |> List.mapi (fun i g -> Printf.sprintf "hValidContext%d" (i+1),g)
    |> List.find_map (fun (name,g) -> if pred g then Some name else None) in
  let root source =
    let* guard = theorem_constructor_guard_expr ~program source [] in
    valid (String.equal guard) in
  let* datum = root SourceDatum in
  let* redeemer = root SourceRedeemer in
  let guard op source kind =
    let* f = theorem_field_for_operand program op in
    match f.theorem_field_path with
    | [idx] when f.theorem_field_source = source && f.theorem_field_kind = Some kind ->
        let* fact = valid (String.equal (theorem_field_guard_expr f)) in
        Some (idx,fact)
    | _ -> None in
  let* index, integer = guard amount SourceRedeemer LeanInteger in
  let* owner, bytes = guard key SourceDatum LeanBytes in
  if owner <> 1 || index < 0 || index >= width then None else
  let* ibound = valid (fun g -> List.mem g (theorem_context_bound_guards program) &&
    String.starts_with ~prefix:"(match ctx.scriptContextTxInfo.txInfoInputs with" g) in
  let* obound = valid (fun g -> List.mem g (theorem_context_bound_guards program) &&
    String.starts_with ~prefix:"(match ctx.scriptContextTxInfo.txInfoOutputs with" g) in
  Some (Blaster_indexed_scan_internal.repeated_fields
    ~goal:(diagnostic_theorem_name theorem.theorem_name "goal")
    ~datum ~redeemer ~bytes ~integer ~tag ~out ~first ~second ~middle ~last
    ~inp ~ibound ~obound ~width ~index ~amount:(placeholder_data_operand_name amount)
    ~key:(placeholder_data_operand_name key))

let indexed_scan_attempt ~program theorem =
  let ( let* ) = Option.bind in
  let* predicates = match theorem.conclusion with
    | BlasterPredicatesImplyAccepts ps -> Some ps
    | BlasterAcceptsImplies _ -> None
  in
  let* width = linkage_record_arity program `Redeemer in
  let* nout = outputs_occurs_bound program in
  if (nout <> 2 && nout <> 3)
     || theorem_purpose program theorem <> Spending || width < 1 then None else
  let first name xs pred =
    List.mapi (fun i x -> name i x, x) xs
    |> List.find_map (fun (n,x) -> if pred x then Some n else None)
  in
  let source = first (fun i _ -> Printf.sprintf "hSource%d" (i+1)) predicates in
  let input i = source (function
    | BlasterInputAtScriptHashDatumFieldEquals (j,_,_,_)
    | BlasterInputAtScriptHashLovelaceTotalQuantity (j,_,_) -> i = j
    | _ -> false) in
  let output i = source (function
    | BlasterOutputAtScriptHashDatumFieldEquals (j,_,_,_)
    | BlasterOutputAtScriptHashLovelaceTotalQuantity (j,_,_) -> i = j
    | _ -> false) in
  let* i0 = input 0 in
  let* o0 = output 0 in
  let* shape = match inputs_occurs_bound program with
    | Some 2 when nout = 2 ->
        let* i1 = input 1 in
        let* o1 = output 1 in
        Some (`Indexed (i1,o1))
    | Some 3 ->
        let* hd = List.find_map (function
          | BlasterInputAtScriptHashLovelaceTotalQuantity (0,h,_) -> Some h
          | _ -> None) predicates in
        let* tl = List.find_map (function
          | BlasterInputsAtScriptHashCount (h, BlasterCountExactly (OpInteger 2))
            when hd <> h -> Some h
          | _ -> None) predicates in
        let* head = selected_script_hash_operand_name program hd in
        let* rest = selected_script_hash_operand_name program tl in
        let* ic = source (function
          | BlasterInputsAtScriptHashCount (h, BlasterCountExactly (OpInteger 2)) -> h = tl
          | _ -> false) in
        let* oc = source (function
          | BlasterOutputsAtScriptHashCount (h, BlasterCountExactly (OpInteger n)) -> h = tl && n = nout - 1
          | _ -> false) in
        Some (`Counted (head,rest,ic,oc))
    | _ -> None in
  (* Prefer an arithmetic equality over a cardinality equality. The CEK
     may compare with the zero constant on the opposite side. *)
  let facts = List.mapi (fun i p ->
    let expr = predicate_expr ~program p in theorem_source_fact_name i expr,expr) predicates in
  let eq = List.find_map (fun (name,expr) ->
    if String.starts_with ~prefix:"cabolIntegerEquals (0) " expr then Some (name ^ ".symm")
    else if String.starts_with ~prefix:"cabolIntegerEquals (cabolInteger_" expr then Some name
    else None) facts in
  let le = List.filter_map (fun (name,expr) ->
    if String.starts_with ~prefix:"cabolBoolHolds (PlutusCore.Integer.lessThanEqualsInteger " expr
    then Some name else None) facts in
  let valid = first (fun i _ -> Printf.sprintf "hValidContext%d" (i+1))
      (valid_context_guards ~program theorem) in
  let root source =
    let* expr = theorem_constructor_guard_expr ~program source [] in
    valid (String.equal expr)
  in
  let* datum = root SourceDatum in
  let* redeemer = root SourceRedeemer in
  let bound name = valid (fun g -> List.mem g (theorem_context_bound_guards program) &&
    String.starts_with ~prefix:("(match ctx.scriptContextTxInfo." ^ name ^ " with") g) in
  let* inputs = bound "txInfoInputs" in
  let* outputs = bound "txInfoOutputs" in
  let reference = bound "txInfoReferenceInputs" in
  let fields = List.init width (fun i ->
    let guard = Printf.sprintf "(match cabolRedeemerIntegerPathField [%d] ctx with | some _ => True | none => False)" i in
    match valid (String.equal guard) with
    | Some n -> Some ("Integer",n)
    | None ->
        let bytes = Printf.sprintf "(match cabolRedeemerBytesPathField [%d] ctx with | some _ => True | none => False)" i in
        Option.map (fun n -> "Bytes",n) (valid (String.equal bytes))) in
  let* finish =
    if nout = 2 then Option.map (fun fact -> `Equality (fact,le)) eq
    else
      let* signed = bound "txInfoSignatories" in
      let* field,number = List.find_map (function
        | BlasterOutputAtScriptHashDatumFieldEquals (1,_,0,((OpIdentifier _ | OpQualified _ | OpQualifiedMulti _) as v)) ->
            Some (placeholder_data_operand_name v, placeholder_integer_operand_name v)
        | _ -> None) predicates in
      let* datum_fact = source (function
        | BlasterOutputAtScriptHashDatumFieldEquals (1,_,0,_) -> true
        | _ -> false) in
      let* lt = List.find_map (fun (name,expr) ->
        if String.starts_with ~prefix:"cabolBoolHolds (PlutusCore.Integer.lessThanInteger " expr
        then Some name else None) facts in
      Some (`NegativeField (signed,field,number,datum_fact,lt)) in
  let goal = diagnostic_theorem_name theorem.theorem_name "goal" in
  Some (Blaster_indexed_scan_internal.attempt ~goal ~i0 ~o0 ~shape ~finish
    ~datum ~redeemer ~inputs ~outputs ~reference ~fields ~record:(exact_redeemer_shape width))

let theorem_source ?(solver_timeout = 10) ~program applied_name theorem =
  (* WO-D3: declaration names go through the lean_decl_name boundary.
     Keyword collisions are rejected upstream by validate_theorem_names
     (the manifest cannot record the escaped form), so this equals
     lower_lean_name for every theorem that reaches emission; it stays
     the single name-emission boundary should that gate ever be relaxed. *)
  let theorem_name = lean_decl_name theorem.theorem_name in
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
  (* Unconditional ACCEPT residual: the entry paragraph is a bare ACCEPT, so
     there is no context structure for the structural splits to analyze —
     skip them entirely. (The keeps-fix retains every obligation
     hypothesis, so no clear-based justification remains; the skip stands
     on the trivial residual alone: isSuccessful is trivial after dsimp.)
     Does NOT authorize product-closing defect fixtures by gutting PROCEDURE. *)
  let structural_splits =
    if entry_paragraph_is_unconditional_accept program then
      ""
    else
      theorem_structural_split_lines ~program ~applied_name theorem
  in
  let structural_splits =
    let attempt =
      List.find_map (fun attempt -> attempt ~program theorem)
        [signed_scan_attempt; output_projection_attempt; continuation_attempt;
         field_update_attempt; companion_attempt; repeated_fields_attempt; indexed_scan_attempt]
    in
    match attempt with
    | None -> structural_splits
    | Some proof ->
        let fallback = String.split_on_char '\n' structural_splits
          |> List.map (function "" -> "" | line -> "  " ^ line)
          |> String.concat "\n"
        in
        proof ^ "  all_goals\n" ^ fallback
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
  -- dsimp must tolerate already-simple goals and blaster must not run with no
  -- goals after dsimp closes one: split the closers so a closed goal succeeds
  -- vacuously while blaster failures still propagate.
  all_goals
    unfold %s
    try dsimp
  all_goals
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
  -- dsimp must tolerate already-simple goals and blaster must not run with no
  -- goals after dsimp closes one: split the closers so a closed goal succeeds
  -- vacuously while blaster failures still propagate.
  all_goals
    unfold %s
    try dsimp
  all_goals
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
