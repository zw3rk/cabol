(** EP-ADABASIC M1: one table classes every context read.

    Each read is one of: needs no context, reads the transaction, reads
    the redeemer, or needs one named purpose. The checker uses this
    module and nothing else for R1, R2 and the named purposes:

    - R1 (no purpose): only [No_context] reads.
    - R2 ([Any]): [No_context], [Transaction] and [Redeemer] reads. A
      [Named] read is refused; narrowing under R2 is refused by the
      caller (role branching is out of scope).
    - A named purpose: everything except a [Named] read for another
      purpose.

    New codes (ABAS-E2310..ABAS-E2312); ABAS-E2313..ABAS-E2314 are
    reserved for M2/M3. *)

module Core = Basic_core
module Intrinsic = Basic_check_intrinsic

type requirement =
  | No_context
  | Transaction
  | Redeemer
  | Named of Core.purpose

type error = Syntax.error

(* FUNCTION bodies are checked leniently — they carry no purpose — and
   enforced at their call sites ([check_calls]). *)
type gate =
  | Lenient
  | Validator of Core.purpose option

let r1_refusal = "ABAS-E2310"
let r2_refusal = "ABAS-E2311"
let wrong_purpose = "ABAS-E2312"

let key = String.lowercase_ascii

(* The 36 intrinsic names (28 pre-governance plus the 8 governance
   boundary names). SIGNER_PRESENT and VALIDITY_STARTS_AT_OR_AFTER take
   their operands explicitly and are pure functions of them; SHA2_256_EQ
   is pure; the own-script family reads the running script's own
   credential, which the I-A lowering resolves on the spending leg. *)
let of_intrinsic (name : string) : requirement option =
  let name = key name in
  let ( = ) = String.equal in
  if name = Intrinsic.signer_present_name then Some No_context
  else if name = Intrinsic.validity_starts_at_or_after_name then
    Some No_context
  else if name = Intrinsic.sha2_256_eq_name then Some No_context
  else if name = Intrinsic.has_signer_name then Some Transaction
  else if name = Intrinsic.output_paid_to_name then Some Transaction
  else if name = Intrinsic.transaction_signed_by_name then Some Transaction
  else if name = Intrinsic.transaction_authority_spent_name then
    Some Transaction
  else if name = Intrinsic.transaction_mints_exactly_one_name then
    Some Transaction
  else if name = Intrinsic.transaction_validity_starts_at_or_after_name then
    Some Transaction
  else if name = Intrinsic.transaction_validity_starts_after_name then
    Some Transaction
  else if name = Intrinsic.value_paid_to_at_least_name then Some Transaction
  else if name = Intrinsic.outputs_pay_asset_at_least_name then
    Some Transaction
  else if name = Intrinsic.inputs_pay_asset_at_least_name then
    Some Transaction
  else if name = Intrinsic.mints_asset_at_least_name then Some Transaction
  else if name = Intrinsic.output_paid_any_asset_name then Some Transaction
  else if name = Intrinsic.continuation_datum_int_at_least_name then
    Some Transaction
  else if name = Intrinsic.continuation_datum_bytes_equal_name then
    Some Transaction
  else if name = Intrinsic.transaction_redeemer_message_name then
    Some Redeemer
  else if name = Intrinsic.own_script_credential_eq_name then
    Some (Named Core.Spending)
  else if name = Intrinsic.outputs_pay_asset_at_least_own_script_name then
    Some (Named Core.Spending)
  else if name = Intrinsic.output_paid_any_asset_own_script_name then
    Some (Named Core.Spending)
  else if
    name = Intrinsic.reward_credential_eq_name
    || name = Intrinsic.reward_pays_to_key_name
    || name = Intrinsic.reward_withdrawn_present_name
    || name = Intrinsic.reward_withdrawn_at_least_name
  then Some (Named Core.Rewarding)
  else if
    name = Intrinsic.mints_own_asset_at_least_name
    || name = Intrinsic.mints_own_asset_present_name
    || name = Intrinsic.mints_own_assets_exactly_name
  then Some (Named Core.Minting)
  else if
    name = Intrinsic.cert_at_index_name
    || name = Intrinsic.cert_credential_is_name
  then Some (Named Core.Certifying)
  else if
    name = Intrinsic.voter_is_committee_name
    || name = Intrinsic.voter_is_drep_name
    || name = Intrinsic.voter_is_stake_pool_name
    || name = Intrinsic.voter_credential_is_name
  then Some (Named Core.Voting)
  else if
    name = Intrinsic.proposal_deposit_at_least_name
    || name = Intrinsic.proposal_action_is_name
  then Some (Named Core.Proposing)
  else None

(* The context fields. [Script] is the unnarrowed script-info root: it
   travels with the context decode (so R2 allows it) and the WITH
   narrowing enforces the named purpose. [Signers] and [ValidityStart]
   land in the checker in M2; the table already classes them. *)
let of_context_field (name : string) : requirement option =
  match key name with
  | "script" -> Some Transaction
  | "redeemer" -> Some Redeemer
  | "validityend" -> Some Transaction
  | "signers" -> Some Transaction
  | "validitystart" -> Some Transaction
  | "datum" -> Some (Named Core.Spending)
  | _ -> None

let requirement_name = function
  | No_context -> "no context"
  | Transaction -> "the transaction"
  | Redeemer -> "the redeemer"
  | Named purpose -> "the " ^ Core.purpose_name purpose ^ " purpose"

let allow (validator_purpose : Core.purpose option) requirement =
  match validator_purpose, requirement with
  | None, No_context -> true
  | None, (Transaction | Redeemer | Named _) -> false
  | Some Core.Any, (No_context | Transaction | Redeemer) -> true
  | Some Core.Any, Named _ -> false
  | Some purpose, No_context
  | Some purpose, Transaction
  | Some purpose, Redeemer ->
      (* Named purposes read the transaction and the redeemer freely;
         [purpose] only matters for [Named] below. *)
      let _ = purpose in
      true
  | Some purpose, Named needed -> needed = purpose

let refuse span ~validator_purpose ~read requirement : error =
  let code =
    match validator_purpose with
    | None -> r1_refusal
    | Some Core.Any -> r2_refusal
    | Some _ -> wrong_purpose
  in
  let message =
    match validator_purpose, requirement with
    | None, Named purpose ->
        Printf.sprintf
          "%s needs the %s purpose, which a purpose-free validator cannot use \
           (R1: no purpose, no context)"
          read
          (Core.purpose_name purpose)
    | None, requirement ->
        Printf.sprintf "%s reads %s, which a purpose-free validator cannot \
                        read (R1: no purpose, no context)"
          read
          (requirement_name requirement)
    | Some Core.Any, Named purpose ->
        Printf.sprintf
          "%s needs the %s purpose, which an ANY CONTEXT validator cannot \
           narrow to (R2: the transaction and the redeemer only)"
          read
          (Core.purpose_name purpose)
    | Some Core.Any, requirement ->
        Printf.sprintf "%s reads %s, which an ANY CONTEXT validator cannot \
                        read (R2: the transaction and the redeemer only)"
          read
          (requirement_name requirement)
    | Some purpose, Named needed ->
        Printf.sprintf "%s needs the %s purpose, but this validator is %s"
          read
          (Core.purpose_name needed)
          (Core.purpose_name purpose)
    | Some _, requirement ->
        Printf.sprintf "%s reads %s, which this validator cannot read" read
          (requirement_name requirement)
  in
  { Syntax.code; span; message }

(* A WITH path in an R1 validator: every path reads context. *)
let refuse_r1_context span ~read : error =
  {
    Syntax.code = r1_refusal;
    span;
    message =
      Printf.sprintf
        "%s reads the ledger context, which a purpose-free validator cannot \
         read (R1: no purpose, no context)"
        read;
  }

(* Narrowing under R2: role branching is out of scope, so no WITH path
   that narrows the script info is available. *)
let refuse_r2_narrowing span ~read : error =
  {
    Syntax.code = r2_refusal;
    span;
    message =
      Printf.sprintf
        "%s narrows the script info, which an ANY CONTEXT validator cannot do \
         (role branching under ANY CONTEXT is not built; ANY CONTEXT reads \
         the transaction and the redeemer only)"
        read;
  }

let require ~validator_purpose ~span ~read requirement =
  if allow validator_purpose requirement then Ok ()
  else Error (refuse span ~validator_purpose ~read requirement)

let require_gate gate ~span ~read requirement =
  match gate with
  | Lenient -> Ok ()
  | Validator purpose -> require ~validator_purpose:purpose ~span ~read requirement

(* The same table over checked Core nodes, for FUNCTION bodies (which
   are checked leniently — they carry no purpose — and enforced at
   their call sites). [None] is pure or structural (operands walked).
   [Call] is resolved transitively by [function_reads]. *)
let of_core_node (node : Core.expr_node) : requirement option =
  let open Core in
  match node with
  | Transaction_signed_by _ | Transaction_authority_spent _
  | Transaction_mints_exactly_one | Transaction_validity_starts_at_or_after _
  | Transaction_validity_starts_after _ | Output_paid_to _
  | Value_paid_to_at_least _ | Outputs_pay_asset_at_least _
  | Inputs_pay_asset_at_least _ | Mints_asset_at_least _
  | Output_paid_any_asset _ | Continuation_datum_int_at_least _
  | Continuation_datum_bytes_equal _ | Context_validity_end
  | Context_signers | Context_validity_start | Validity_ends_at_or_before _
  | Validity_ends_before _ | Transaction_outputs _ ->
      Some Transaction
  | Transaction_redeemer_message _ | Redeemer_constr_tag -> Some Redeemer
  | Own_script_credential_eq _ | Outputs_pay_asset_at_least_own_script _
  | Output_paid_any_asset_own_script _ ->
      Some (Named Spending)
  | Reward_credential_eq _ | Reward_pays_to_key _
  | Reward_withdrawn_present | Reward_withdrawn_at_least _ ->
      Some (Named Rewarding)
  | Mints_own_asset_at_least _ | Mints_own_asset_present _
  | Mints_own_assets_exactly _ ->
      Some (Named Minting)
  | Cert_at_index _ | Cert_credential_is _ -> Some (Named Certifying)
  | Voter_is_committee | Voter_is_drep | Voter_is_stake_pool
  | Voter_credential_is _ ->
      Some (Named Voting)
  | Proposal_deposit_at_least _ | Proposal_action_is _ ->
      Some (Named Proposing)
  | Field_projection (receiver, field)
    when receiver.typ = ScriptContext -> (
      match of_context_field field.field_name with
      | Some _ as requirement -> requirement
      | None -> None)
  | Int _ | Bool _ | Bytes_literal _ | Name _ | Enum_constructor _ | Time _
  | Keyhash _ | Signer_present _ | Validity_starts_at_or_after _
  | Sha2_256_equals _ | Call _ | Field_projection _ | Parenthesized _
  | Unary _ | Binary _ ->
      None

module String_map = Map.Make (String)

(* Every read one FUNCTION performs, directly or through calls: the
   requirement with the span that performs it. *)
type reads = (requirement * Syntax.span) list

let direct_reads (body : Core.expr) : reads * string list =
  let found = ref [] in
  let calles = ref [] in
  let rec walk_expr (expression : Core.expr) =
    (match of_core_node expression.Core.node with
    | Some requirement ->
        found := (requirement, expression.Core.span) :: !found
    | None -> ());
    (match expression.Core.node with
    | Core.Call (signature, arguments) ->
        calles := key signature.Core.name :: !calles;
        List.iter walk_expr arguments
    | Core.Signer_present { signers; signer } ->
        walk_expr signers;
        walk_expr signer
    | Core.Validity_starts_at_or_after { validity_lower; deadline } ->
        walk_expr validity_lower;
        walk_expr deadline
    | Core.Output_paid_to { output; beneficiary } ->
        walk_expr output;
        walk_expr beneficiary
    | Core.Transaction_signed_by { signer } -> walk_expr signer
    | Core.Transaction_redeemer_message { message } -> walk_expr message
    | Core.Transaction_authority_spent { tx_id; index } ->
        walk_expr tx_id;
        walk_expr index
    | Core.Transaction_validity_starts_at_or_after { deadline }
    | Core.Transaction_validity_starts_after { deadline } ->
        walk_expr deadline
    | Core.Validity_ends_at_or_before { bound }
    | Core.Validity_ends_before { bound }
    | Core.Reward_withdrawn_at_least { bound } ->
        walk_expr bound
    | Core.Value_paid_to_at_least { beneficiary; minimum } ->
        walk_expr beneficiary;
        walk_expr minimum
    | Core.Sha2_256_equals { preimage; digest } ->
        walk_expr preimage;
        walk_expr digest
    | Core.Outputs_pay_asset_at_least { beneficiary; policy; name; bound } ->
        List.iter walk_expr [ beneficiary; policy; name; bound ]
    | Core.Inputs_pay_asset_at_least { policy; name; bound }
    | Core.Mints_asset_at_least { policy; name; bound } ->
        List.iter walk_expr [ policy; name; bound ]
    | Core.Output_paid_any_asset { beneficiary; policy; name } ->
        List.iter walk_expr [ beneficiary; policy; name ]
    | Core.Continuation_datum_int_at_least { party; bound; _ } ->
        walk_expr party;
        walk_expr bound
    | Core.Continuation_datum_bytes_equal { party; own; _ } ->
        walk_expr party;
        walk_expr own
    | Core.Own_script_credential_eq { credential }
    | Core.Cert_credential_is { credential }
    | Core.Voter_credential_is { credential } ->
        walk_expr credential
    | Core.Outputs_pay_asset_at_least_own_script { policy; name; bound } ->
        List.iter walk_expr [ policy; name; bound ]
    | Core.Output_paid_any_asset_own_script { policy; name } ->
        walk_expr policy;
        walk_expr name
    | Core.Reward_credential_eq { credential } -> walk_expr credential
    | Core.Reward_pays_to_key { key = key_expr } -> walk_expr key_expr
    | Core.Mints_own_asset_at_least { name; bound } ->
        walk_expr name;
        walk_expr bound
    | Core.Mints_own_asset_present { name } -> walk_expr name
    | Core.Mints_own_assets_exactly { count } -> walk_expr count
    | Core.Cert_at_index { index } -> walk_expr index
    | Core.Proposal_deposit_at_least { bound } -> walk_expr bound
    | Core.Field_projection (receiver, _) -> walk_expr receiver
    | Core.Parenthesized inner | Core.Unary (_, inner) -> walk_expr inner
    | Core.Binary (_, left, right) ->
        walk_expr left;
        walk_expr right
    | Core.Int _ | Core.Bool _ | Core.Bytes_literal _ | Core.Name _
    | Core.Enum_constructor _ | Core.Time _ | Core.Keyhash _
    | Core.Transaction_mints_exactly_one | Core.Context_validity_end
    | Core.Context_signers | Core.Context_validity_start
    | Core.Redeemer_constr_tag
    | Core.Transaction_outputs _ | Core.Reward_withdrawn_present
    | Core.Voter_is_committee | Core.Voter_is_drep
    | Core.Voter_is_stake_pool | Core.Proposal_action_is _ ->
        ());
  in
  walk_expr body;
  (List.rev !found, !calles)

let function_reads (definitions : Core.function_definition list) :
    reads String_map.t =
  let direct =
    List.fold_left
      (fun map (definition : Core.function_definition) ->
        String_map.add
          (key definition.Core.signature.Core.name)
          (direct_reads definition.Core.body)
          map)
      String_map.empty definitions
  in
  (* Transitive closure by fixpoint (FUNCTIONs are acyclic — the
     recursion check runs before this — so [n + 1] rounds suffice). *)
  let rounds = List.length definitions + 1 in
  let rec close map round =
    if round >= rounds then
      String_map.map (fun (reads, _) -> reads) map
    else
      let map =
        String_map.map
          (fun (reads, calles) ->
            let inherited =
              List.concat_map
                (fun callee ->
                  match String_map.find_opt callee map with
                  | Some (callee_reads, _) -> callee_reads
                  | None -> [])
                calles
            in
            (reads @ inherited, calles))
          map
      in
      close map (round + 1)
  in
  close direct 0

(* EP-ADABASIC M2, LD-A2: a construct with no lowering is refused by the
   checker at its span. The fenced Ctx.ValidityEnd reads are converted to
   fence nodes during checking, so any surviving Context_validity_end node
   is a bare read with no lowering. *)
let refuse_bare_validity_end (body : Core.statement list) : error option =
  let failure = ref None in
  let rec walk_expr (expression : Core.expr) =
    if Option.is_some !failure then ()
    else
      (match expression.Core.node with
      | Core.Context_validity_end ->
          failure :=
            Some
              {
                Syntax.code = "ABAS-E2401";
                span = expression.Core.span;
                message =
                  "Ctx.ValidityEnd has no supported lowering outside a fence \
                   comparison (write Ctx.ValidityEnd < bound or \
                   Ctx.ValidityEnd <= bound)";
              }
      | _ -> walk_operands expression.Core.node)
  and walk_operands = function
    | Core.Call (_, arguments) -> List.iter walk_expr arguments
    | Core.Signer_present { signers; signer } ->
        walk_expr signers;
        walk_expr signer
    | Core.Validity_starts_at_or_after { validity_lower; deadline } ->
        walk_expr validity_lower;
        walk_expr deadline
    | Core.Output_paid_to { output; beneficiary } ->
        walk_expr output;
        walk_expr beneficiary
    | Core.Transaction_signed_by { signer } -> walk_expr signer
    | Core.Transaction_redeemer_message { message } -> walk_expr message
    | Core.Transaction_authority_spent { tx_id; index } ->
        walk_expr tx_id;
        walk_expr index
    | Core.Transaction_validity_starts_at_or_after { deadline }
    | Core.Transaction_validity_starts_after { deadline } ->
        walk_expr deadline
    | Core.Validity_ends_at_or_before { bound }
    | Core.Validity_ends_before { bound }
    | Core.Reward_withdrawn_at_least { bound } ->
        walk_expr bound
    | Core.Value_paid_to_at_least { beneficiary; minimum } ->
        walk_expr beneficiary;
        walk_expr minimum
    | Core.Sha2_256_equals { preimage; digest } ->
        walk_expr preimage;
        walk_expr digest
    | Core.Outputs_pay_asset_at_least { beneficiary; policy; name; bound } ->
        List.iter walk_expr [ beneficiary; policy; name; bound ]
    | Core.Inputs_pay_asset_at_least { policy; name; bound }
    | Core.Mints_asset_at_least { policy; name; bound } ->
        List.iter walk_expr [ policy; name; bound ]
    | Core.Output_paid_any_asset { beneficiary; policy; name } ->
        List.iter walk_expr [ beneficiary; policy; name ]
    | Core.Continuation_datum_int_at_least { party; bound; _ } ->
        walk_expr party;
        walk_expr bound
    | Core.Continuation_datum_bytes_equal { party; own; _ } ->
        walk_expr party;
        walk_expr own
    | Core.Own_script_credential_eq { credential }
    | Core.Cert_credential_is { credential }
    | Core.Voter_credential_is { credential } ->
        walk_expr credential
    | Core.Outputs_pay_asset_at_least_own_script { policy; name; bound } ->
        List.iter walk_expr [ policy; name; bound ]
    | Core.Output_paid_any_asset_own_script { policy; name } ->
        walk_expr policy;
        walk_expr name
    | Core.Reward_credential_eq { credential } -> walk_expr credential
    | Core.Reward_pays_to_key { key = key_expr } -> walk_expr key_expr
    | Core.Mints_own_asset_at_least { name; bound } ->
        walk_expr name;
        walk_expr bound
    | Core.Mints_own_asset_present { name } -> walk_expr name
    | Core.Mints_own_assets_exactly { count } -> walk_expr count
    | Core.Cert_at_index { index } -> walk_expr index
    | Core.Proposal_deposit_at_least { bound } -> walk_expr bound
    | Core.Field_projection (receiver, _) -> walk_expr receiver
    | Core.Parenthesized inner | Core.Unary (_, inner) -> walk_expr inner
    | Core.Binary (_, left, right) ->
        walk_expr left;
        walk_expr right
    | Core.Int _ | Core.Bool _ | Core.Bytes_literal _ | Core.Name _
    | Core.Enum_constructor _ | Core.Time _ | Core.Keyhash _
    | Core.Transaction_mints_exactly_one | Core.Context_validity_end
    | Core.Context_signers | Core.Context_validity_start
    | Core.Redeemer_constr_tag
    | Core.Transaction_outputs _ | Core.Reward_withdrawn_present
    | Core.Voter_is_committee | Core.Voter_is_drep
    | Core.Voter_is_stake_pool | Core.Proposal_action_is _ ->
        ()
  and walk_stmts = function
    | [] -> ()
    | (statement : Core.statement) :: rest ->
        if Option.is_some !failure then ()
        else (
          (match statement.Core.node with
          | Core.Declare _ | Core.Accept | Core.Reject _ -> ()
          | Core.Assign (_, expression)
          | Core.Bind (_, expression) ->
              walk_expr expression
          | Core.If (condition, then_body, else_body) ->
              walk_expr condition;
              walk_stmts then_body;
              walk_stmts else_body
          | Core.Select (scrutinee, cases, otherwise) ->
              walk_expr scrutinee;
              List.iter
                (fun (case : Core.case) ->
                  walk_expr case.Core.pattern;
                  walk_stmts case.Core.body)
                cases;
              Option.iter walk_stmts otherwise
          | Core.For_each (_, iterable, loop_body) ->
              walk_expr iterable;
              walk_stmts loop_body
          | Core.Reduce_transaction_outputs { predicate; contribution; _ } ->
              walk_expr predicate;
              walk_expr contribution
          | Core.Require condition -> walk_expr condition
          | Core.With_as (path, _, with_body) ->
              walk_expr path;
              walk_stmts with_body
          | Core.Match_as (path, arms, default_body) ->
              walk_expr path;
              List.iter
                (fun (arm : Core.match_arm) -> walk_stmts arm.Core.body)
                arms;
              walk_stmts default_body);
          walk_stmts rest)
  in
  walk_stmts body;
  !failure

(* Enforce the table at every FUNCTION call in a checked validator body.
   Direct reads are enforced during checking; calls are enforced here so
   FUNCTION bodies can stay purpose-free templates. *)
let check_calls ~validator_purpose ~reads (body : Core.statement list) :
    error option =
  let failure = ref None in
  let fail span read requirement =
    if Option.is_none !failure then
      failure := Some (refuse span ~validator_purpose ~read requirement)
  in
  let rec walk_expr (expression : Core.expr) =
    if Option.is_some !failure then ()
    else
      (match expression.Core.node with
      | Core.Call (signature, arguments) -> (
          (match
             String_map.find_opt (key signature.Core.name) reads
           with
          | None -> ()
          | Some performed ->
              List.iter
                (fun (requirement, _) ->
                  if not (allow validator_purpose requirement) then
                    fail expression.Core.span
                      (Printf.sprintf "FUNCTION %S" signature.Core.name)
                      requirement)
                performed);
          List.iter walk_expr arguments)
      | _ -> walk_operands expression.Core.node)
  and walk_operands = function
    | Core.Call (_, _) -> assert false
    | Core.Signer_present { signers; signer } ->
        walk_expr signers;
        walk_expr signer
    | Core.Validity_starts_at_or_after { validity_lower; deadline } ->
        walk_expr validity_lower;
        walk_expr deadline
    | Core.Output_paid_to { output; beneficiary } ->
        walk_expr output;
        walk_expr beneficiary
    | Core.Transaction_signed_by { signer } -> walk_expr signer
    | Core.Transaction_redeemer_message { message } -> walk_expr message
    | Core.Transaction_authority_spent { tx_id; index } ->
        walk_expr tx_id;
        walk_expr index
    | Core.Transaction_validity_starts_at_or_after { deadline }
    | Core.Transaction_validity_starts_after { deadline } ->
        walk_expr deadline
    | Core.Validity_ends_at_or_before { bound }
    | Core.Validity_ends_before { bound }
    | Core.Reward_withdrawn_at_least { bound } ->
        walk_expr bound
    | Core.Value_paid_to_at_least { beneficiary; minimum } ->
        walk_expr beneficiary;
        walk_expr minimum
    | Core.Sha2_256_equals { preimage; digest } ->
        walk_expr preimage;
        walk_expr digest
    | Core.Outputs_pay_asset_at_least { beneficiary; policy; name; bound } ->
        List.iter walk_expr [ beneficiary; policy; name; bound ]
    | Core.Inputs_pay_asset_at_least { policy; name; bound }
    | Core.Mints_asset_at_least { policy; name; bound } ->
        List.iter walk_expr [ policy; name; bound ]
    | Core.Output_paid_any_asset { beneficiary; policy; name } ->
        List.iter walk_expr [ beneficiary; policy; name ]
    | Core.Continuation_datum_int_at_least { party; bound; _ } ->
        walk_expr party;
        walk_expr bound
    | Core.Continuation_datum_bytes_equal { party; own; _ } ->
        walk_expr party;
        walk_expr own
    | Core.Own_script_credential_eq { credential }
    | Core.Cert_credential_is { credential }
    | Core.Voter_credential_is { credential } ->
        walk_expr credential
    | Core.Outputs_pay_asset_at_least_own_script { policy; name; bound } ->
        List.iter walk_expr [ policy; name; bound ]
    | Core.Output_paid_any_asset_own_script { policy; name } ->
        walk_expr policy;
        walk_expr name
    | Core.Reward_credential_eq { credential } -> walk_expr credential
    | Core.Reward_pays_to_key { key = key_expr } -> walk_expr key_expr
    | Core.Mints_own_asset_at_least { name; bound } ->
        walk_expr name;
        walk_expr bound
    | Core.Mints_own_asset_present { name } -> walk_expr name
    | Core.Mints_own_assets_exactly { count } -> walk_expr count
    | Core.Cert_at_index { index } -> walk_expr index
    | Core.Proposal_deposit_at_least { bound } -> walk_expr bound
    | Core.Field_projection (receiver, _) -> walk_expr receiver
    | Core.Parenthesized inner | Core.Unary (_, inner) -> walk_expr inner
    | Core.Binary (_, left, right) ->
        walk_expr left;
        walk_expr right
    | Core.Int _ | Core.Bool _ | Core.Bytes_literal _ | Core.Name _
    | Core.Enum_constructor _ | Core.Time _ | Core.Keyhash _
    | Core.Transaction_mints_exactly_one | Core.Context_validity_end
    | Core.Context_signers | Core.Context_validity_start
    | Core.Redeemer_constr_tag
    | Core.Transaction_outputs _ | Core.Reward_withdrawn_present
    | Core.Voter_is_committee | Core.Voter_is_drep
    | Core.Voter_is_stake_pool | Core.Proposal_action_is _ ->
        ()
  and walk_stmts = function
    | [] -> ()
    | (statement : Core.statement) :: rest ->
        if Option.is_some !failure then ()
        else (
          (match statement.Core.node with
          | Core.Declare _ | Core.Accept | Core.Reject _ -> ()
          | Core.Assign (_, expression)
          | Core.Bind (_, expression) ->
              walk_expr expression
          | Core.If (condition, then_body, else_body) ->
              walk_expr condition;
              walk_stmts then_body;
              walk_stmts else_body
          | Core.Select (scrutinee, cases, otherwise) ->
              walk_expr scrutinee;
              List.iter
                (fun (case : Core.case) ->
                  walk_expr case.Core.pattern;
                  walk_stmts case.Core.body)
                cases;
              Option.iter walk_stmts otherwise
          | Core.For_each (_, iterable, loop_body) ->
              walk_expr iterable;
              walk_stmts loop_body
          | Core.Reduce_transaction_outputs { predicate; contribution; _ } ->
              walk_expr predicate;
              walk_expr contribution
          | Core.Require condition -> walk_expr condition
          | Core.With_as (path, _, with_body) ->
              walk_expr path;
              walk_stmts with_body
          | Core.Match_as (path, arms, default_body) ->
              walk_expr path;
              List.iter
                (fun (arm : Core.match_arm) -> walk_stmts arm.Core.body)
                arms;
              walk_stmts default_body);
          walk_stmts rest)
  in
  walk_stmts body;
  !failure
