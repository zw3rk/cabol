module String_map = Map.Make (String)
module String_set = Set.Make (String)

type call_edge = {
  callee : string;
  span : Syntax.span;
}

let key name = String.lowercase_ascii name

let rec function_calls (expression : Basic_core.expr) =
  match expression.node with
  | Basic_core.Call (signature, arguments) ->
      { callee = key signature.name; span = expression.span }
      :: List.concat_map function_calls arguments
  | Basic_core.Signer_present { signers; signer } ->
      function_calls signers @ function_calls signer
  | Basic_core.Validity_starts_at_or_after { validity_lower; deadline } ->
      function_calls validity_lower @ function_calls deadline
  (* Gap-closure 2026-10-03 lane T-A: a fence bound may name a FUNCTION
     (unfolded before lowering); walk it for the call graph. *)
  | Basic_core.Validity_ends_at_or_before { bound }
  | Basic_core.Validity_ends_before { bound } ->
      function_calls bound
  | Basic_core.Context_validity_end
  | Basic_core.Context_signers
  | Basic_core.Context_validity_start
  | Basic_core.Redeemer_constr_tag
  (* Lane 89 r2: the redeemer/script-field value views are leaves. *)
  | Basic_core.Redeemer_int
  | Basic_core.Redeemer_time
  | Basic_core.Redeemer_key
  | Basic_core.Script_ref
  | Basic_core.Script_ref_id
  | Basic_core.Script_policy -> []
  | Basic_core.Output_paid_to { output; beneficiary } ->
      function_calls output @ function_calls beneficiary
  | Basic_core.Transaction_signed_by { signer } -> function_calls signer
  | Basic_core.Transaction_redeemer_message { message } ->
      function_calls message
  | Basic_core.Transaction_authority_spent { tx_id; index } ->
      function_calls tx_id @ function_calls index
  | Basic_core.Transaction_mints_exactly_one -> []
  | Basic_core.Transaction_validity_starts_at_or_after { deadline } ->
      function_calls deadline
  | Basic_core.Transaction_validity_starts_after { deadline } ->
      function_calls deadline
  | Basic_core.Value_paid_to_at_least { beneficiary; minimum } ->
      function_calls beneficiary @ function_calls minimum
  | Basic_core.Sha2_256_equals { preimage; digest } ->
      function_calls preimage @ function_calls digest
  | Basic_core.Outputs_pay_asset_at_least { beneficiary; policy; name; bound }
    ->
      function_calls beneficiary @ function_calls policy
      @ function_calls name @ function_calls bound
  | Basic_core.Inputs_pay_asset_at_least { policy; name; bound } ->
      function_calls policy @ function_calls name @ function_calls bound
  | Basic_core.Mints_asset_at_least { policy; name; bound } ->
      function_calls policy @ function_calls name @ function_calls bound
  | Basic_core.Mints_asset_exactly { policy; name; quantity } ->
      function_calls policy @ function_calls name @ function_calls quantity
  | Basic_core.Output_paid_any_asset { beneficiary; policy; name } ->
      function_calls beneficiary @ function_calls policy @ function_calls name
  | Basic_core.Continuation_datum_int_at_least { party; bound; _ } ->
      function_calls party @ function_calls bound
  | Basic_core.Continuation_datum_bytes_equal { party; own; _ } ->
      function_calls party @ function_calls own
  | Basic_core.Own_script_credential_eq { credential } ->
      function_calls credential
  | Basic_core.Outputs_pay_asset_at_least_own_script { policy; name; bound }
    ->
      function_calls policy @ function_calls name @ function_calls bound
  | Basic_core.Output_paid_any_asset_own_script { policy; name } ->
      function_calls policy @ function_calls name
  | Basic_core.Reward_credential_eq { credential } ->
      function_calls credential
  | Basic_core.Reward_pays_to_key { key } -> function_calls key
  | Basic_core.Reward_withdrawn_present -> []
  | Basic_core.Reward_withdrawn_at_least { bound } -> function_calls bound
  | Basic_core.Mints_own_asset_at_least { name; bound } ->
      function_calls name @ function_calls bound
  | Basic_core.Mints_own_asset_present { name } -> function_calls name
  | Basic_core.Mints_own_assets_exactly { count } -> function_calls count
  | Basic_core.Cert_at_index { index } -> function_calls index
  | Basic_core.Cert_credential_is { credential } ->
      function_calls credential
  | Basic_core.Voter_is_committee | Basic_core.Voter_is_drep
  | Basic_core.Voter_is_stake_pool -> []
  | Basic_core.Voter_credential_is { credential } ->
      function_calls credential
  | Basic_core.Proposal_deposit_at_least { bound } -> function_calls bound
  | Basic_core.Proposal_action_is _ -> []
  | Basic_core.Transaction_outputs _ -> []
  | Basic_core.Field_projection (receiver, _) ->
      function_calls receiver
  | Basic_core.Parenthesized inner | Basic_core.Unary (_, inner) ->
      function_calls inner
  | Basic_core.Binary (_, left, right) ->
      function_calls left @ function_calls right
  | Basic_core.Int _ | Basic_core.Bool _ | Basic_core.Bytes_literal _
  | Basic_core.Name _
  | Basic_core.Enum_constructor _ | Basic_core.Time _
  | Basic_core.Keyhash _ -> []

let first_recursive_edge definitions =
  let edge_map =
    List.fold_left
      (fun edges (definition : Basic_core.function_definition) ->
        String_map.add (key definition.signature.name)
          (function_calls definition.body)
          edges)
      String_map.empty definitions
  in
  let rec visit visited stack name =
    if String_set.mem name visited then Ok visited
    else
      let stack = String_set.add name stack in
      let edges =
        match String_map.find_opt name edge_map with
        | None -> []
        | Some edges -> edges
      in
      let rec walk visited = function
        | [] -> Ok (String_set.add name visited)
        | edge :: rest ->
            if String_set.mem edge.callee stack then Error edge
            else
              (match visit visited stack edge.callee with
               | Error edge -> Error edge
               | Ok visited -> walk visited rest)
      in
      walk visited edges
  in
  let rec roots visited = function
    | [] -> Ok ()
    | (definition : Basic_core.function_definition) :: rest ->
        (match visit visited String_set.empty (key definition.signature.name) with
         | Error edge -> Error edge
         | Ok visited -> roots visited rest)
  in
  match roots String_set.empty definitions with
  | Ok () -> None
  | Error edge -> Some edge
