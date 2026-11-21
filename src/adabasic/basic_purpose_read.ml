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
module Plutus_v3 = Basic_plutus_v3

(* EP-ADABASIC M4: the requirement lives with the shipped primitive
   surface; aliased here so every existing [Named]/gate use stands. *)
type requirement =
  Basic_plutus_v3.requirement =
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

(* EP-ADABASIC M4: the names and their requirements come from the
   shipped PlutusV3 module alone. SIGNER_PRESENT and
   VALIDITY_STARTS_AT_OR_AFTER take their operands explicitly and are
   pure functions of them; SHA2_256_EQ is pure; the own-script family
   reads the running script's own credential; [Script] is the
   unnarrowed script-info root that travels with the context decode
   (R2 allows it) while WITH narrowing enforces the named purpose. *)
let of_intrinsic (name : string) : requirement option =
  match Plutus_v3.find_intrinsic name with
  | None -> None
  | Some entry -> Some entry.Plutus_v3.requirement

let of_context_field (name : string) : requirement option =
  match Plutus_v3.find_field name with
  | None -> None
  | Some entry -> Some entry.Plutus_v3.requirement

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
  | Mints_asset_exactly _
  | Output_paid_any_asset _ | Continuation_datum_int_at_least _
  | Continuation_datum_bytes_equal _ | Context_validity_end
  | Context_signers | Context_validity_start | Validity_ends_at_or_before _
  | Validity_ends_before _ | Transaction_outputs _ ->
      Some Transaction
  | Transaction_redeemer_message _ | Redeemer_constr_tag -> Some Redeemer
  (* Lane 89 r2: the redeemer value views read the redeemer; the script
     field views read the named purpose's ScriptInfo. *)
  | Redeemer_int | Redeemer_time | Redeemer_key -> Some Redeemer
  | Script_ref | Script_ref_id -> Some (Named Spending)
  | Script_policy -> Some (Named Minting)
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
    (* R4MV: the exact-quantity mint read walks the same three operands. *)
    | Core.Mints_asset_exactly { policy; name; quantity } ->
        List.iter walk_expr [ policy; name; quantity ]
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
    | Core.Redeemer_int | Core.Redeemer_time | Core.Redeemer_key
    | Core.Script_ref | Core.Script_ref_id | Core.Script_policy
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
    (* R4MV: the exact-quantity mint read walks the same three operands. *)
    | Core.Mints_asset_exactly { policy; name; quantity } ->
        List.iter walk_expr [ policy; name; quantity ]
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
    | Core.Redeemer_int | Core.Redeemer_time | Core.Redeemer_key
    | Core.Script_ref | Core.Script_ref_id | Core.Script_policy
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

(* EP-ADABASIC M2, LD-A2 (lane 89): check/compile parity. A checked body no
   lowering route owns is refused here, at the construct's span, with
   ABAS-E2401 — the compile-time validator-span refusal never fires for
   these shapes. Applies only to parameter-free validators: parameterized
   validators belong to the contract route (the factory command hint and
   the MA-arithmetic plan own them). FUNCTION callees are walked
   transitively (recursion is rejected before this runs); a callee's
   unlowerable construct is refused at the construct's own span and names
   the FUNCTION it comes through. Lowering keeps its defensive raises for
   internal callers. *)
let unlowered_code = "ABAS-E2401"

(* Lane 89 r3 (R2-B3): the single shared home of the lane-50 factory
   predicate. A validator's NAME never enters [refuse_unlowered]: the
   only name-sensitive compile behaviour is the factory-hint substitution
   in [Adabasic_canonical_cli], and that substitution is itself a refusal.
   The LD-A2 arms below therefore exempt exactly the hint predicate —
   parameterized, no CONTEXT, catalog name, envelope admits — and nothing
   else. The FC01/FC03/FC05 envelope predicates live here (moved down
   from [Basic_fc01_residual], [Basic_fc03_residual] and
   [Basic_fc05_residual], which alias them) because those modules call
   back into [Basic_check]: keeping the predicates there would cycle
   (check → here → fc → check). The FC01/FC03/FC05 diagnostics survive
   through that predicate (the hint and the overlays' own envelope
   errors), never through a name list. If the catalog grows, change the
   list here once; every user follows. *)
let ( let* ) = Result.bind

let envelope_error_at span code message = Error { Syntax.code; message; span }

(* FC01 canonical envelope. *)
let fc01_canonical_envelope = "ABAS-A4H-FC01-ENVELOPE"

let fc01_unsupported_validator = "ABAS-A4H-FC01-VALIDATOR"

let fc01_bound_error = "ABAS-A4H-FC01-BOUND"

let fc01_author_max_int span max_size =
  if Z.sign max_size < 0 then
    envelope_error_at span fc01_bound_error
      "FC01 Signers list bound must be non-negative"
  else if not (Z.fits_int max_size) then
    envelope_error_at span fc01_bound_error
      "FC01 Signers list bound is outside the supported integer range"
  else Ok (Z.to_int max_size)

let fc01_exact_type_declaration (contract : Core.contract) =
  match contract.Core.type_declarations with
  | [ Core.List_declaration declaration ]
    when String.equal (key declaration.Core.list_name) "signers"
         && declaration.Core.element_type = Core.PaymentKeyHash ->
      let* max_signatories =
        fc01_author_max_int declaration.Core.span declaration.Core.max_size
      in
      Ok (declaration.Core.list_name, max_signatories)
  | [ Core.List_declaration declaration ] ->
      envelope_error_at declaration.Core.span fc01_canonical_envelope
        "FC01 admits only TYPE Signers AS LIST OF PaymentKeyHash MAX n"
  | _ ->
      envelope_error_at contract.Core.span fc01_canonical_envelope
        "FC01 admits exactly one canonical Signers list type"

let fc01_exact_envelope (contract : Core.contract) =
  (* GEN-1: contract.name is not a compiler gate. Fc01Vesting remains the
     example spelling; OtherContract with the same Claim body must compile. *)
  if contract.Core.functions <> [] then
    envelope_error_at
      (List.hd contract.Core.functions).Core.span fc01_canonical_envelope
      "FC01 canonical envelope admits no FUNCTION declarations"
  else
    let* list_type_name, max_signatories =
      fc01_exact_type_declaration contract
    in
    match contract.Core.validators with
    | [ validator ] when String.equal (key validator.Core.name) "claim" ->
        if validator.Core.purpose <> Some Core.Spending then
          envelope_error_at validator.Core.span fc01_unsupported_validator
            "FC01 Claim validator must have SPENDING purpose"
        else Ok (list_type_name, max_signatories, validator)
    | [ validator ] ->
        envelope_error_at validator.Core.span fc01_canonical_envelope
          "FC01 validator must be exactly Claim"
    | _ ->
        envelope_error_at contract.Core.span fc01_canonical_envelope
          "FC01 canonical envelope requires exactly one Claim validator"

(* FC03 canonical validator. *)
let fc03_canonical_envelope = "ABAS-A4G-FC03-ENVELOPE"

let fc03_unsupported_validator = "ABAS-A4G-FC03-VALIDATOR"

let fc03_exact_validator (contract : Core.contract) =
  (* GEN-1: contract.name is not a compiler gate. MultisigThreshold remains
     the example spelling; OtherContract with the same Authorize body must
     compile. *)
  if contract.type_declarations <> [] || contract.functions <> [] then
    envelope_error_at contract.span fc03_canonical_envelope
      "FC03 canonical envelope admits no TYPE or FUNCTION declarations"
  else
    match contract.validators with
    | [ validator ]
      when String.equal (key validator.name) "authorize" ->
        if validator.purpose <> Some Core.Spending then
          envelope_error_at validator.span fc03_unsupported_validator
            "FC03 Authorize validator must have SPENDING purpose"
        else Ok validator
    | [ validator ] ->
        envelope_error_at validator.span fc03_canonical_envelope
          "FC03 validator must be exactly Authorize"
    | _ ->
        envelope_error_at contract.span fc03_canonical_envelope
          "FC03 canonical envelope requires exactly one validator"

(* FC05 canonical envelope. *)
let fc05_unsupported_validator = "ABAS-A4G-FC05-VALIDATOR"

let fc05_canonical_envelope = "ABAS-A4G-FC05-ENVELOPE"

let fc05_canonical_name expected actual =
  String.equal (key expected) (key actual)

let fc05_check_canonical_envelope (contract : Core.contract) =
  let reject_functions () =
    envelope_error_at contract.span fc05_canonical_envelope
      "FC05 canonical envelope does not admit FUNCTION declarations"
  in
  (* Family ports (2026-08-28 FC05+FC06 work order) carry one action per
     file — claim.abas holds only Claim, cancel.abas only Cancel — so the
     frozen single-action envelopes are accepted beside the canonical
     two-validator RecoveryVault. The per-validator body laws are unchanged:
     the same claim_shape / cancel_shape checks run either way. *)
  match key contract.name with
  | "familyvaultclaim" | "familyvaultcancel" -> (
      if contract.functions <> [] then reject_functions ()
      else
        let expected =
          match key contract.name with
          | "familyvaultclaim" -> "Claim"
          | _ -> "Cancel"
        in
        match contract.validators with
        | [ only ] when fc05_canonical_name expected only.name -> (
            if only.purpose <> Some Core.Spending then
              envelope_error_at only.span fc05_unsupported_validator
                "FC05 validators must have SPENDING purpose"
            else Ok ())
        | _ ->
            envelope_error_at contract.span fc05_canonical_envelope
              (Printf.sprintf
                 "FC05 %s family envelope requires exactly one %s validator"
                 contract.name expected))
  | _ ->
      (* GEN-1: contract.name is not a compiler gate. RecoveryVault remains
         the two-validator example spelling; a rename with Claim then Cancel
         must still compile. FamilyVaultClaim/Cancel keep the single-action
         envelope above. *)
      if contract.functions <> [] then reject_functions ()
      else
        match contract.validators with
        | [ claim; cancel ]
          when fc05_canonical_name "Claim" claim.name
               && fc05_canonical_name "Cancel" cancel.name
               && claim.purpose = Some Core.Spending
               && cancel.purpose = Some Core.Spending ->
            Ok ()
        | claim :: _ when not (fc05_canonical_name "Claim" claim.name) ->
            envelope_error_at claim.span fc05_canonical_envelope
              "FC05 validators must be ordered Claim then Cancel"
        | _ :: cancel :: _ when not (fc05_canonical_name "Cancel" cancel.name)
          ->
            envelope_error_at cancel.span fc05_canonical_envelope
              "FC05 validators must be ordered Claim then Cancel"
        | [ claim; _ ] when claim.purpose <> Some Core.Spending ->
            envelope_error_at claim.span fc05_unsupported_validator
              "FC05 validators must have SPENDING purpose"
        | [ _; cancel ] when cancel.purpose <> Some Core.Spending ->
            envelope_error_at cancel.span fc05_unsupported_validator
              "FC05 validators must have SPENDING purpose"
        | _ ->
            envelope_error_at contract.span fc05_canonical_envelope
              "FC05 canonical envelope requires exactly Claim then Cancel"

let is_catalog_validator name =
  match String.lowercase_ascii name with
  | "claim" | "cancel" | "authorize" | "vesting" -> true
  | _ -> false

(* Lane 50 (r2 R2): the named overlay's envelope check, run against the
   checked contract before any hint is emitted: a lone [Cancel] never
   satisfies the FC05 Claim-then-Cancel envelope, and a lone validator
   named [Vesting] never satisfies the FC01 exactly-Claim envelope — so
   those shapes keep the old body refusal instead of a command that fails
   fast on its own envelope. Parameters and bodies are the contract
   route's own located errors, not the hint's business. *)
let overlay_envelope_admits ~contract_name validator_name
    (contract : Core.contract) =
  let frozen_factory =
    String.equal (String.lowercase_ascii contract_name) "familyvaultclaim"
  in
  match String.lowercase_ascii validator_name with
  | "claim" when frozen_factory ->
      Result.is_ok (fc05_check_canonical_envelope contract)
  | "claim" -> Result.is_ok (fc01_exact_envelope contract)
  | "cancel" -> Result.is_ok (fc05_check_canonical_envelope contract)
  | "authorize" -> Result.is_ok (fc03_exact_validator contract)
  | "vesting" ->
      (* The [--validator Vesting] overlay is the FC01 envelope, which admits
         exactly one validator named Claim: a lone validator literally named
         Vesting can never satisfy it. *)
      Result.is_ok (fc01_exact_envelope contract)
  | _ -> false

(* Lane 96 (R3-N3 option (a)): the contract-route command builders, moved
   down from [Adabasic_canonical_cli] so bare check can emit the same
   multi-validator message the lowering chain emits. [Adabasic_canonical_cli]
   aliases them; the text below is the single source of truth — change it
   here once and both routes follow. *)
let catalog_policy_flags = function
  | "claim" -> " --beneficiary-hex <56-hex> --deadline <n> --minimum <n>"
  | "cancel" -> " --custodian-hex <56-hex>"
  | "authorize" ->
      " --signer-a-hex <56-hex> --signer-b-hex <56-hex> --signer-c-hex <56-hex>"
  | "vesting" -> " --beneficiary-hex <56-hex> --deadline <n>"
  | _ -> ""

let contract_command ~filename ~contract_name ~single validator_name =
  let key = String.lowercase_ascii validator_name in
  let single_claim_vesting =
    single && String.equal key "claim"
    && not
         (String.equal (String.lowercase_ascii contract_name)
            "familyvaultclaim")
  in
  let selector, flags =
    if single_claim_vesting then ("Vesting", catalog_policy_flags "vesting")
    else (validator_name, catalog_policy_flags key)
  in
  if String.equal flags "" && not single_claim_vesting then None
  else
    Some
      (Printf.sprintf "adabasic contract compile --validator %s %s -o %s%s"
         selector (Filename.quote filename)
         (Filename.quote (selector ^ ".uplc"))
         flags)

(* Lane 96: the multi-validator admission predicate. A name is routed only
   when its overlay envelope admits the whole contract AND a command exists
   for it (catalog names carry flag sets; [contract_command] with
   [~single:false] never selects Vesting). *)
let multi_envelope_admits (contract : Core.contract) name =
  match String.lowercase_ascii name with
  | "claim" | "cancel" ->
      Result.is_ok (fc05_check_canonical_envelope contract)
  | "authorize" -> Result.is_ok (fc03_exact_validator contract)
  | "vesting" -> Result.is_ok (fc01_exact_envelope contract)
  | _ -> false

let multi_validator_names (contract : Core.contract) =
  List.map
    (fun (validator : Core.validator) -> validator.Core.name)
    contract.Core.validators

(* Lane 96: the multi-validator hint message, shared home. The lowering
   chain answers every multi-validator file with this outcome, so bare
   check refuses multi parameterized files with this same message at the
   same span; [Adabasic_canonical_cli.multi_validator_outcome] delegates
   here so both routes emit byte-identical text by construction. *)
let multi_hint_message ~contract_name (contract : Core.contract) =
  let names = multi_validator_names contract in
  let routed, unrouted =
    List.partition
      (fun name ->
        multi_envelope_admits contract name && is_catalog_validator name)
      names
  in
  match routed, unrouted with
  | _, [] ->
      Printf.sprintf
        "plain `compile` compiles one validator; contract `%s` declares %d \
         validators (%s): compile one with the contract route"
        contract_name (List.length names) (String.concat ", " names)
  | [], _ ->
      Printf.sprintf
        "plain `compile` compiles one validator; contract `%s` declares %d \
         validators (%s): there is no contract route for these validators"
        contract_name (List.length names) (String.concat ", " names)
  | _, _ ->
      Printf.sprintf
        "plain `compile` compiles one validator; contract `%s` declares %d \
         validators (%s): compile %s with the contract route; there is no \
         contract route for %s"
        contract_name (List.length names) (String.concat ", " names)
        (String.concat ", " routed)
        (String.concat ", " unrouted)

(* Lane 96: the multi-validator command notes, shared home. The filename is
   the checked file's (taken from the primary span at the call site); the
   hinted [-o] names [<Validator>.uplc] in the working directory. *)
let multi_hint_notes ~filename ~contract_name (contract : Core.contract) =
  List.filter_map
    (fun name ->
      if multi_envelope_admits contract name then
        contract_command ~filename ~contract_name ~single:false name
      else None)
    (multi_validator_names contract)

(* Lane 89 r2 B3 (moved up in lane 96): strip source parentheses the way
   the structural route's [time_literal] does, so the check finds the same
   literal compile does. *)
let rec strip_parens (expression : Core.expr) =
  match expression.Core.node with
  | Core.Parenthesized inner -> strip_parens inner
  | _ -> expression

(* Lane 96 (R3-N3 option (a)): the single shared home of the lane-50
   factory-plan matchers. [Adabasic_canonical_cli] aliases the plan
   matchers below, so check and the compile chain decide plan ownership
   with the same functions. Moved, not duplicated. *)
let same_binding (left : Core.binding) (right : Core.binding) =
  left.kind = right.kind && left.typ = right.typ
  && String.equal left.declared_name right.declared_name
  && left.span = right.span

let rec names_binding (expression : Core.expr) (binding : Core.binding) =
  match expression.node with
  | Core.Name actual -> same_binding actual binding
  | Core.Parenthesized inner -> names_binding inner binding
  | _ -> false

let is_parameter typ (binding : Core.binding) =
  binding.kind = Core.Parameter && binding.typ = typ

let is_lovelace_projection (expression : Core.expr)
    (output : Core.binding) =
  match expression.node with
  | Core.Field_projection (receiver, field) ->
      String.equal (String.lowercase_ascii field.field_name) "lovelace"
      && field.typ = Core.Lovelace && names_binding receiver output
  | _ -> false

type parameterized_structural_plan =
  | Parameterized_claim of {
      beneficiary_var : string;
      deadline_var : string;
      minimum_var : string;
      max_outputs : Z.t option;
      loop_span : Syntax.span;
      projection_span : Syntax.span;
      filter_span : Syntax.span;
      sum_span : Syntax.span;
      threshold_span : Syntax.span;
      overflow_span : Syntax.span;
      signer_span : Syntax.span;
      validity_span : Syntax.span;
      accept_span : Syntax.span;
    }
  | Parameterized_cancel of {
      custodian_var : string;
      signer_span : Syntax.span;
      accept_span : Syntax.span;
    }
  | Parameterized_refund of {
      seller_var : string;
      deadline_var : string;
      validity_span : Syntax.span;
      signer_span : Syntax.span;
      accept_span : Syntax.span;
    }

let parameter_var index = Printf.sprintf "adabasic_parameter_%d" index

let parameterized_structural_plan (validator : Core.validator) =
  match validator.parameters, validator.body with
  | [ beneficiary; deadline; minimum ],
    [ { Core.node = Core.Declare paid; _ };
      { Core.node = Core.Reduce_transaction_outputs reduction; _ };
      { Core.node = Core.Require signer; _ };
      { Core.node = Core.Require validity; _ };
      { Core.node = Core.Require threshold; _ };
      { Core.node = Core.Accept; span = accept_span; _ } ]
    when is_parameter Core.PaymentKeyHash beneficiary
         && is_parameter Core.PosixTime deadline
         && is_parameter Core.Lovelace minimum
         && paid.kind = Core.Dim && paid.typ = Core.Lovelace
         && same_binding paid reduction.accumulator
         && is_lovelace_projection reduction.contribution reduction.output
         && (match reduction.max_outputs with
             | None -> true
             | Some bound -> Z.sign bound >= 0) -> (
      match
        reduction.predicate.node, signer.node, validity.node, threshold.node
      with
      | Core.Output_paid_to { output; beneficiary = paid_beneficiary },
        Core.Transaction_signed_by { signer = actual_signer },
        Core.Transaction_validity_starts_at_or_after
          { deadline = actual_deadline },
        Core.Binary (Core.Greater_equal, actual_paid, actual_minimum)
        when names_binding output reduction.output
             && names_binding paid_beneficiary beneficiary
             && names_binding actual_signer beneficiary
             && names_binding actual_deadline deadline
             && names_binding actual_paid paid
             && names_binding actual_minimum minimum ->
          Some
            (Parameterized_claim
               {
                 beneficiary_var = parameter_var 0;
                 deadline_var = parameter_var 1;
                 minimum_var = parameter_var 2;
                 max_outputs = reduction.max_outputs;
                 loop_span = reduction.loop_span;
                 projection_span = reduction.contribution.span;
                 filter_span = paid_beneficiary.span;
                 sum_span = reduction.sum_span;
                 threshold_span = actual_minimum.span;
                 overflow_span = reduction.bound_span;
                 signer_span = actual_signer.span;
                 validity_span = actual_deadline.span;
                 accept_span;
               })
      | _ -> None)
  | [ custodian ],
    [ { Core.node = Core.Require signer; _ };
      { Core.node = Core.Accept; span = accept_span; _ } ]
    when is_parameter Core.PaymentKeyHash custodian -> (
      match signer.node with
      | Core.Transaction_signed_by { signer = actual }
        when names_binding actual custodian ->
          Some
            (Parameterized_cancel
               { custodian_var = parameter_var 0; signer_span = actual.span; accept_span })
      | _ -> None)
  | [ seller; deadline ],
    [ { Core.node = Core.Require validity; _ };
      { Core.node = Core.Require signer; _ };
      { Core.node = Core.Accept; span = accept_span; _ } ]
    when is_parameter Core.PaymentKeyHash seller
         && is_parameter Core.PosixTime deadline -> (
      match validity.node, signer.node with
      | Core.Transaction_validity_starts_at_or_after
          { deadline = actual_deadline },
        Core.Transaction_signed_by { signer = actual_signer }
        when names_binding actual_deadline deadline
             && names_binding actual_signer seller ->
          Some
            (Parameterized_refund
               {
                 seller_var = parameter_var 0;
                 deadline_var = parameter_var 1;
                 validity_span = actual_deadline.span;
                 signer_span = actual_signer.span;
                 accept_span;
               })
      | _ -> None)
  | _ -> None

let rec keyhash_literal (expression : Core.expr) =
  match expression.Core.node with
  | Core.Keyhash bytes -> Some bytes
  | Core.Parenthesized inner -> keyhash_literal inner
  | _ -> None

let rec time_literal (expression : Core.expr) =
  match expression.Core.node with
  | Core.Time value -> Some (value, expression.span)
  | Core.Parenthesized inner -> time_literal inner
  | _ -> None

let terminal_accept (validator : Core.validator) =
  match List.rev validator.body with
  | { Core.node = Core.Accept; span; _ } :: _ -> Ok span
  | _ -> Error "validator must terminate with ACCEPT"

let require_intrinsic (statement : Core.statement) =
  match statement.Core.node with
  | Core.Require expression -> (
      match expression.Core.node with
      | Core.Transaction_signed_by { signer } -> Ok (`Signer_key signer)
      (* SIGNER_PRESENT(TxSigners, "56-hex") is the literal-capable spelling
         of the same ctx-membership check: the grammar admits a quoted
         PaymentKeyHash only here, so the teaching route accepts this form
         (and F1 lowers it identically). The checked list MAX owns the
         live signatory walk bound. *)
      | Core.Signer_present { signers; signer } ->
          Ok (`Signer_present (signers, signer))
      | Core.Transaction_validity_starts_at_or_after { deadline } ->
          Ok (`Validity deadline)
      (* VALIDITY_STARTS_AT_OR_AFTER(TxValidityLower, 1000): integer deadline
         literals type only in this two-argument spelling. *)
      | Core.Validity_starts_at_or_after { deadline; _ } ->
          Ok (`Validity deadline)
      | _ -> Error "unsupported REQUIRE for teaching residual compile")
  | _ -> Error "expected REQUIRE before ACCEPT"

(** Checked [LIST OF PaymentKeyHash MAX N] bound for teaching SIGNER_PRESENT. *)
let checked_signer_list_max (expression : Core.expr) =
  match expression.Core.typ with
  | Core.List (_, Core.PaymentKeyHash, max_size)
    when Z.fits_int max_size && Z.sign max_size >= 0 ->
      Some (Z.to_int max_size)
  | _ -> None

let rec is_arith_expression (expression : Core.expr) =
  match (strip_parens expression).node with
  | Core.Int _ | Core.Name _ -> true
  | Core.Unary ((Core.Negate | Core.Positive), inner) ->
      is_arith_expression inner
  | Core.Binary
      ((Multiply | Divide | Mod | Add | Subtract), left, right) ->
      is_arith_expression left && is_arith_expression right
  | _ -> false

let is_arith_comparison operator =
  match operator with
  | Core.Less | Core.Less_equal | Core.Greater | Core.Greater_equal
  | Core.Equal | Core.Not_equal ->
      true
  | Multiply | Divide | Mod | Add | Subtract | And | Or ->
      false

(* Recognize the lane-M-A parameterized arithmetic shape: parameters all
   Integer (at least one), body = AT LEAST ONE COMPUTE bind plus comparison
   REQUIRE legs in any order, terminal ACCEPT, no CONTEXT. Anything else is
   [None] and falls through to the existing routes unchanged. The >=1-bind
   requirement is the additive-only guard: a zero-bind walk would also
   capture pre-existing programs that use no new form — an accept-only body
   would lose the legacy route's purpose guard, and a comparison-only body
   would stop being the ABAS-E2401 it always was. Round-2 review N1: the
   bind kind required here is [Compute] — set only by the COMPUTE
   elaboration arm — NOT the generic [Let], which a legacy [LET x = expr]
   statement also elaborates to (a pure-LET arithmetic body must keep its
   ABAS-E2401, pinned by the P3 test). *)
let parameterized_arithmetic_plan (validator : Core.validator) :
    Core.binding list option =
  match validator.parameters with
  | [] -> None
  | parameters when List.for_all (is_parameter Core.Integer) parameters -> (
      let rec walk saw_compute = function
        | [] -> false
        | [ { Core.node = Core.Accept; _ } ] -> saw_compute
        | { Core.node = Core.Bind (binding, value); _ } :: rest
          when binding.Core.kind = Core.Compute
               && binding.Core.typ = Core.Integer
               && is_arith_expression value ->
            walk true rest
        | { Core.node = Core.Require { Core.node = Core.Binary (op, l, r); _ }; _ }
          :: rest
          when is_arith_comparison op
               && is_arith_expression l
               && is_arith_expression r ->
            walk saw_compute rest
        | _ -> false
      in
      if walk false validator.body then Some parameters else None)
  | _ -> None

(* Lane 96: the factory-hint text the check emits where compile substitutes
   the hint (option (a)): the compile diagnostic's inner words verbatim,
   at the validator span. The contract command stays a compile-side note:
   check errors carry no notes. *)
(* DEBT-ABAS-LD-A2-RESIDUAL row 5 shape matchers: the only
   unowned single-validator parameterized no-CONTEXT SPENDING bodies
   check newly refuses (besides the factory hint above). Row 5a is a lone
   REJECT terminal; row 5b is a TRANSACTION_SIGNED_BY REQUIRE followed by
   an integer-literal equality guard and ACCEPT. Spans are the checked
   statement spans, which survive normalization and inlining exactly
   where the lowering chain would point. *)
let is_signed_by_requirement (statement : Core.statement) =
  match statement.Core.node with
  | Core.Require { Core.node = Core.Transaction_signed_by _; _ } -> true
  | _ -> false

(* Lane 98 (Fable r3 N3) + lane 99 r8 (class (iii)): legs-shaped bodies.
   A body made only of REQUIRE legs before a terminal ACCEPT refuses in
   check exactly where bare compile refuses it
   ([Adabasic_canonical_cli] structural [unsupported_at]: the first body
   statement, ABAS-E2401) — under every validator name, not just the
   catalog names the factory hint matches. Lane 99 r8 closes the lane-98
   residual exclusions: legs over live evaluation-only spellings (a bare
   policy input, the constant TRUE, a comparison against a Boolean
   literal, a function call in the SOURCE legs, a parameter-keyed
   single-leg IN-membership), bodies with Bind/IF/FOR_EACH/WITH/MATCH,
   and REQUIRE-only bodies with a non-ACCEPT terminal now refuse below
   with the same triple — their
   evaluation coverage moved to the evaluation-semantics entry
   ([Basic_check.typecheck_for_eval]), which runs no route admission.
   Compiling shapes keep passing: literal-keyed single-leg
   IN-membership and single literal-keyed signer legs (the enrolled and
   structural routes own them), and every plan/enrolled/boolean/IF
   body. *)
(* Total over [Core.expr_node] on purpose: the compiler rejects a
   non-exhaustive match, so a new expression form forces this predicate
   to classify it instead of silently falling through. *)
let rec expression_has_call (expression : Core.expr) =
  let both left right = expression_has_call left || expression_has_call right in
  match expression.Core.node with
  | Core.Call _ -> true
  | Core.Parenthesized inner -> expression_has_call inner
  | Core.Unary (_, inner) -> expression_has_call inner
  | Core.Binary (_, left, right) -> both left right
  | Core.Field_projection (inner, _) -> expression_has_call inner
  | Core.Signer_present { signers; signer } -> both signers signer
  | Core.Validity_starts_at_or_after { validity_lower; deadline } ->
      both validity_lower deadline
  | Core.Output_paid_to { output; beneficiary } -> both output beneficiary
  | Core.Transaction_signed_by { signer } -> expression_has_call signer
  | Core.Transaction_redeemer_message { message } ->
      expression_has_call message
  | Core.Transaction_authority_spent { tx_id; index } -> both tx_id index
  | Core.Transaction_validity_starts_at_or_after { deadline }
  | Core.Transaction_validity_starts_after { deadline } ->
      expression_has_call deadline
  | Core.Validity_ends_at_or_before { bound }
  | Core.Validity_ends_before { bound }
  | Core.Reward_withdrawn_at_least { bound }
  | Core.Proposal_deposit_at_least { bound } ->
      expression_has_call bound
  | Core.Cert_at_index { index } -> expression_has_call index
  | Core.Cert_credential_is { credential }
  | Core.Voter_credential_is { credential }
  | Core.Reward_credential_eq { credential }
  | Core.Own_script_credential_eq { credential } ->
      expression_has_call credential
  | Core.Reward_pays_to_key { key } -> expression_has_call key
  | Core.Value_paid_to_at_least { beneficiary; minimum } ->
      both beneficiary minimum
  | Core.Sha2_256_equals { preimage; digest } -> both preimage digest
  | Core.Outputs_pay_asset_at_least { beneficiary; policy; name; bound } ->
      expression_has_call beneficiary || expression_has_call policy
      || expression_has_call name || expression_has_call bound
  | Core.Output_paid_any_asset { beneficiary; policy; name } ->
      expression_has_call beneficiary || expression_has_call policy
      || expression_has_call name
  | Core.Inputs_pay_asset_at_least { policy; name; bound }
  | Core.Mints_asset_at_least { policy; name; bound }
  | Core.Outputs_pay_asset_at_least_own_script { policy; name; bound } ->
      expression_has_call policy || expression_has_call name
      || expression_has_call bound
  | Core.Mints_asset_exactly { policy; name; quantity } ->
      expression_has_call policy || expression_has_call name
      || expression_has_call quantity
  | Core.Output_paid_any_asset_own_script { policy; name } ->
      both policy name
  | Core.Mints_own_asset_at_least { name; bound } -> both name bound
  | Core.Mints_own_asset_present { name } -> expression_has_call name
  | Core.Mints_own_assets_exactly { count } -> expression_has_call count
  | Core.Continuation_datum_int_at_least { party; bound; _ } ->
      both party bound
  | Core.Continuation_datum_bytes_equal { party; own; _ } -> both party own
  | Core.Int _ | Core.Bool _ | Core.Bytes_literal _ | Core.Name _
  | Core.Enum_constructor _ | Core.Time _ | Core.Keyhash _
  | Core.Transaction_mints_exactly_one | Core.Context_validity_end
  | Core.Context_signers | Core.Context_validity_start
  | Core.Redeemer_constr_tag | Core.Redeemer_int | Core.Redeemer_time
  | Core.Redeemer_key | Core.Script_ref | Core.Script_ref_id
  | Core.Script_policy | Core.Reward_withdrawn_present
  | Core.Voter_is_committee | Core.Voter_is_drep | Core.Voter_is_stake_pool
  | Core.Proposal_action_is _ | Core.Transaction_outputs _ ->
      false

let is_comparison_operator (operator : Core.binary_operator) =
  match operator with
  | Core.Equal | Core.Not_equal | Core.Less | Core.Less_equal | Core.Greater
  | Core.Greater_equal ->
      true
  | Core.Multiply | Core.Divide | Core.Mod | Core.Add | Core.Subtract | Core.And
  | Core.Or ->
      false

let is_bool_literal (expression : Core.expr) =
  match (strip_parens expression).Core.node with
  | Core.Bool _ -> true
  | _ -> false

let is_eval_only_leg (expression : Core.expr) =
  match (strip_parens expression).Core.node with
  | Core.Name _ | Core.Bool _ -> true
  | Core.Binary (operator, left, right)
    when is_comparison_operator operator
         && (is_bool_literal left || is_bool_literal right) ->
      (* Lane 98 N3: [REQUIRE Ready = TRUE] is the Boolean-input spelling
         (ox_f07 display-free policy pin), not a factory check. *)
      true
  | _ -> expression_has_call expression

(* Function calls are inlined away before this check runs (and before
   the compile chain sees the body), so a legs-shaped INLINED body can
   come from call-bearing source legs. A call anywhere in the ORIGINAL
   top-level REQUIREs keeps the residual split: the source spelling
   leans on function evaluation (the pinned enum-call and forward-call
   coverage). Inlining preserves the statement spine, so consulting the
   original body here is aligned with the inlined shape above. *)
let original_body_has_call (body : Core.statement list) =
  List.exists
    (fun (statement : Core.statement) ->
      match statement.Core.node with
      | Core.Require expression -> expression_has_call expression
      | _ -> false)
    body

let legs_shaped_refusal (body : Core.statement list) =
  match List.rev body with
  | { Core.node = Core.Accept; _ } :: requires ->
      let legs =
        List.filter_map
          (fun (statement : Core.statement) ->
            match statement.Core.node with
            | Core.Require expression -> Some expression
            | _ -> None)
          requires
      in
      List.length legs = List.length requires && legs <> []
      && List.for_all
           (fun expression -> not (is_eval_only_leg expression))
           legs
      && (List.length legs >= 2
          || not
               (match (strip_parens (List.hd legs)).Core.node with
               | Core.Signer_present _ -> true
               | _ -> false))
  | _ -> false

let is_literal_int_equality_guard (statement : Core.statement) =
  match statement.Core.node with
  | Core.Require
      { Core.node = Core.Binary (Core.Equal, left, right); _ } -> (
      match (left.Core.node, right.Core.node) with
      | Core.Int _, Core.Int _ -> true
      | _ -> false)
  | _ -> false

let factory_hint_message ~validator_name =
  Printf.sprintf
    "plain `compile` binds no validator policy; validator `%s` carries \
     PARAMETER bindings for the contract route"
    validator_name

(* Lane 89 r2 B3: the check mirrors two more compile-chain codes. The
   message strings repeat [Adabasic_canonical_cli]'s [e2401_body_message],
   [e2402_outcome] and [e2403_outcome] texts verbatim so a check refusal
   carries the same words compile wraps in ABAS-LOWER; the LD-A2 matrix
   pins all three. *)
let unlowered_purpose_code = "ABAS-E2402"
let unlowered_clash_code = "ABAS-E2405"
let unlowered_literal_code = "ABAS-E2403"
let unlowered_body_message =
  "checked validator body has no supported AdaBasic lowering"
let unlowered_purpose_message =
  "checked validator purpose has no supported AdaBasic lowering"
let unlowered_literal_message = "integer literal outside the finite backend range"

(* Lane 99 item 3 (DEBT-ABAS-LD-A2-RESIDUAL row 4): the redeemer clash.
   ABAS-E2405 is the next free E24xx code. *)
let unlowered_clash_message =
  "Ctx.Redeemer is read both as a PaymentKeyHash (bytes) and as an \
   Integer or PosixTime in require positions of one validator (for \
   example Ctx.Redeemer IN Ctx.Signers together with Ctx.ValidityStart \
   >= Ctx.Redeemer); the two Data unwraps cannot both succeed, so the \
   validator always faults at runtime"

(* Lane 89 r2 B3: the structural route's out-of-range literal law. Only
   the single-REQUIRE-before-ACCEPT shape reaches the literal-range site:
   [require_intrinsic] classifies any other REQUIRE as unsupported, and
   the Claim/Cancel/Refund/arithmetic plans never carry a [Time]
   literal. Mirror that shape exactly so the refusal fires only where
   compile emits ABAS-E2403. *)
let oor_validity_literal_span (statement : Core.statement) =
  match statement.Core.node with
  | Core.Require expression -> (
      match (strip_parens expression).Core.node with
      | Core.Transaction_validity_starts_at_or_after { deadline }
      | Core.Validity_starts_at_or_after { deadline; _ } -> (
          match (strip_parens deadline).Core.node with
          | Core.Time value when not (Z.fits_int value) ->
              Some (strip_parens deadline).Core.span
          | _ -> None)
      | _ -> None)
  | _ -> None

let e2403_exact_shape (body : Core.statement list) =
  match body with
  | [ require; { Core.node = Core.Accept; _ } ] ->
      oor_validity_literal_span require
  | _ -> None

(* Lane 96 (R3-N3 option (a)): the multi-validator refusal carries the
   contract-route command notes alongside the error. The notes ride a
   separate channel — the second tuple element, [Some] only for the
   multi-hint refusal — so the shared [Syntax.error] type, and every other
   check caller, is untouched. *)
let refuse_unlowered ?(skip_single_validator_rule = false)
    ~(contract_name : string) ~(contract : Core.contract)
    ~(validator : Core.validator)
    ~(functions_bodies : Core.function_definition list) ()
    : (error * string list option) option =
  let purpose = validator.Core.purpose in
  let has_context = Option.is_some validator.Core.context in
  let has_parameters = validator.Core.parameters <> [] in
  (* Lane 89 r3 (R2-B3): exactly the lane-50 factory-hint predicate
     ([Adabasic_canonical_cli] substitutes its command hint on precisely
     this shape, and that substitution is itself a refusal). The generic
     LD-A2 arms below yield to it — and to nothing else. In particular a
     catalog name with no parameters, with CONTEXT, with a non-SPENDING
     purpose the hint never fires on, or outside its overlay envelope
     takes the generic arm like every other name. *)
  let factory_hint =
    has_parameters && not has_context
    && is_catalog_validator validator.Core.name
    && overlay_envelope_admits ~contract_name validator.Core.name contract
  in
  (* Lane 89 r2 B3: no blanket parameter exemption. Each arm below
     states its own parameter discipline, mirroring the compile-chain arm
     that owns the shape: parameterized validators reach the same routes
     as parameter-free ones except for the parameter-aware CONTEXT route
     (mutually exclusive with CONTEXT at the parser, ABAS-E2101), the
     general route (which declines parameters), and the structural
     Claim/Cancel/Refund/arithmetic plans plus the factory hint (which
     own their shapes and never produce the codes below). *)
  begin
    (* See the lowering exactly what it sees: CONST binds are folded by
       normalization and FUNCTION calls are unfolded by inlining (both run
       before every route). Spans survive both, so refusals stay located
       — including constructs that come from an inlined FUNCTION body. *)
    let normalized = Basic_core_residual.normalize_validator validator in
    let inlined =
      Basic_core_residual.inline_validator functions_bodies normalized
    in
    let body = inlined.Core.body in
    let failure = ref None in
    let fail span message =
      if Option.is_none !failure then
        failure :=
          Some ({ Syntax.code = unlowered_code; span; message }, None)
    in
    let fail_as code span message =
      if Option.is_none !failure then
        failure := Some ({ Syntax.code = code; span; message }, None)
    in
    (* Lane 99 item 3 + r2 B1: a check refusal mirroring a lowering-chain
       refusal carries the chain envelope itself — code ABAS-LOWER with the
       "[<route-code>] <route-message>" text at the same span — so the
       compile echo (exact) reproduces byte-identically what the chain
       wraps. Mirrors Adabasic_canonical_cli.context_lowering_outcome. *)
    let fail_lowered_as inner_code span inner_message =
      fail_as "ABAS-LOWER" span
        (Printf.sprintf "[%s] %s" inner_code inner_message)
    in
    let fail_multi span message notes =
      if Option.is_none !failure then
        failure :=
          Some ({ Syntax.code = unlowered_code; span; message }, Some notes)
    in
    let r1_sha2 span =
      fail span
        "SHA2_256_EQ has no supported lowering for a purposeless \
         validator; name a SPENDING purpose with CONTEXT"
    in
    let r2_node node span =
      let name, hint =
        match node with
        | Core.Transaction_signed_by _ ->
            ( "TRANSACTION_SIGNED_BY",
              "read Ctx.Signers (REQUIRE key IN Ctx.Signers) or name a \
               SPENDING CONTEXT" )
        | Core.Transaction_validity_starts_after _ ->
            ( "TRANSACTION_VALIDITY_STARTS_AFTER",
              "compare Ctx.ValidityStart or fence Ctx.ValidityEnd, or name a \
               SPENDING CONTEXT" )
        | Core.Transaction_validity_starts_at_or_after _ ->
            ( "TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER",
              "compare Ctx.ValidityStart or fence Ctx.ValidityEnd, or name a \
               SPENDING CONTEXT" )
        | Core.Transaction_redeemer_message _ ->
            ("TRANSACTION_REDEEMER_MESSAGE", "name a SPENDING CONTEXT")
        | Core.Sha2_256_equals _ -> ("SHA2_256_EQ", "name a SPENDING CONTEXT")
        | Core.Output_paid_to _ -> ("OUTPUT_PAID_TO", "name a SPENDING CONTEXT")
        | Core.Transaction_authority_spent _ ->
            ("TRANSACTION_AUTHORITY_SPENT", "name a SPENDING CONTEXT")
        | Core.Transaction_mints_exactly_one ->
            ("TRANSACTION_MINTS_EXACTLY_ONE", "name a SPENDING CONTEXT")
        | Core.Transaction_outputs _ ->
            ("TRANSACTION_OUTPUTS", "name a SPENDING CONTEXT")
        | Core.Field_projection (_, field) ->
            ("Ctx." ^ field.Core.field_name, "name a SPENDING CONTEXT")
        | _ -> ("", "")
      in
      if not (String.equal name "") then
        fail span
          (Printf.sprintf "%s has no supported lowering under ANY CONTEXT; \
                           %s"
             name hint)
    in
    let spn_body first_span =
      fail first_span
        "this body has no supported lowering for a SPENDING validator \
         without CONTEXT (only ACCEPT, single or enrolled multi-leg \
         signer/validity REQUIREs before ACCEPT, and their boolean \
         combinations lower here); add a CONTEXT line"
    in
    let structural_ok body =
      match body with
      | [ { Core.node = Core.Accept; _ } ] -> true
      | [ require; { Core.node = Core.Accept; _ } ] -> (
          match require.Core.node with
          | Core.Require expr -> (
              match expr.Core.node with
              | Core.Transaction_signed_by _
              | Core.Signer_present _
              | Core.Transaction_validity_starts_at_or_after _
              | Core.Validity_starts_at_or_after _ ->
                  true
              | _ -> false)
          | _ -> false)
      | _ -> false
    in
    (* Lane 99 r8 (class (iii)): what the structural route itself lowers
       for a single-validator parameterized no-CONTEXT SPENDING body, on
       the validator the routes see (normalized, then inlined). Mirrors
       [Adabasic_canonical_cli.compile_structural_validator]'s
       single-shape admission exactly: bare ACCEPT; a single signer
       REQUIRE before ACCEPT with a literal key (and a literal-keyed
       SIGNER_PRESENT over a checked list); a single validity REQUIRE
       before ACCEPT with a literal deadline. A parameter (or call)
       operand is not a literal, so the route's [unsupported_at] fires
       at the first statement — and check must refuse the same triple.
       Parameter-named single-signer shapes the factory plans own
       ([parameterized_structural_plan]) stay owned through [owned]
       below; this predicate only narrows the operand-blind
       [structural_ok] arm. *)
    let structural_route_owned statements =
      match statements with
      | [ { Core.node = Core.Accept; _ } ] -> true
      | [ require; { Core.node = Core.Accept; _ } ] -> (
          match require_intrinsic require with
          | Ok (`Signer_key signer) ->
              Option.is_some (keyhash_literal signer)
          | Ok (`Signer_present (signers, signer)) -> (
              match
                (checked_signer_list_max signers, keyhash_literal signer)
              with
              | Some _, Some _ -> true
              | _ -> false)
          | Ok (`Validity deadline) ->
              Option.is_some (time_literal deadline)
          | Error _ -> false)
      | _ -> false
    in
    (* The core residual owns enrolled multi-leg bodies (GEN-5/GEN-6/GEN-11:
       signer, redeemer, authority, mint and hashlock legs, no CONTEXT, no
       parameters), boolean signer combinations (2-of-3 threshold
       OR-of-ANDs) and single enrolled-leg IFs. Ask the routes' own
       predicates on the validator the routes see — normalized, then
       inlined (the residual inlines before routing, GEN-11 unfolds
       there) — instead of mirroring their tables: anything they own
       compiles. *)
    let routed_validator = inlined in
    let enrolled_ok =
      Option.is_some
        (Basic_core_residual.enrolled_requirement_body routed_validator)
    in
    let boolean_ok =
      Option.is_some (Basic_core_residual.boolean_body routed_validator)
    in
    let if_ok =
      match Basic_core_residual.if_body routed_validator with
      | Some (_, condition, then_body, else_body) -> (
          match
            ( Basic_core_residual.enrolled_leg condition,
              Basic_core_residual.accept_arm then_body,
              Basic_core_residual.reject_only else_body )
          with
          | Some _, Some _, Some _ -> true
          | _ -> false)
      | None -> false
    in
    let rec walk_e report (expr : Core.expr) =
      let node = expr.Core.node in
      report node expr.Core.span;
      match node with
      | Core.Signer_present { signers; signer } ->
          walk_e report signers;
          walk_e report signer
      | Core.Validity_starts_at_or_after { validity_lower; deadline } ->
          walk_e report validity_lower;
          walk_e report deadline
      | Core.Output_paid_to { output; beneficiary } ->
          walk_e report output;
          walk_e report beneficiary
      | Core.Transaction_signed_by { signer } -> walk_e report signer
      | Core.Transaction_redeemer_message { message } -> walk_e report message
      | Core.Transaction_authority_spent { tx_id; index } ->
          walk_e report tx_id;
          walk_e report index
      | Core.Transaction_validity_starts_at_or_after { deadline }
      | Core.Transaction_validity_starts_after { deadline } ->
          walk_e report deadline
      | Core.Validity_ends_at_or_before { bound }
      | Core.Validity_ends_before { bound }
      | Core.Reward_withdrawn_at_least { bound } ->
          walk_e report bound
      | Core.Value_paid_to_at_least { beneficiary; minimum } ->
          walk_e report beneficiary;
          walk_e report minimum
      | Core.Sha2_256_equals { preimage; digest } ->
          walk_e report preimage;
          walk_e report digest
      | Core.Outputs_pay_asset_at_least { beneficiary; policy; name; bound }
        ->
          List.iter (walk_e report) [ beneficiary; policy; name; bound ]
      | Core.Inputs_pay_asset_at_least { policy; name; bound }
      | Core.Mints_asset_at_least { policy; name; bound } ->
          List.iter (walk_e report) [ policy; name; bound ]
      | Core.Mints_asset_exactly { policy; name; quantity } ->
          List.iter (walk_e report) [ policy; name; quantity ]
      | Core.Output_paid_any_asset { beneficiary; policy; name } ->
          List.iter (walk_e report) [ beneficiary; policy; name ]
      | Core.Continuation_datum_int_at_least { party; bound; _ } ->
          walk_e report party;
          walk_e report bound
      | Core.Continuation_datum_bytes_equal { party; own; _ } ->
          walk_e report party;
          walk_e report own
      | Core.Own_script_credential_eq { credential }
      | Core.Cert_credential_is { credential }
      | Core.Voter_credential_is { credential } ->
          walk_e report credential
      | Core.Outputs_pay_asset_at_least_own_script { policy; name; bound } ->
          List.iter (walk_e report) [ policy; name; bound ]
      | Core.Output_paid_any_asset_own_script { policy; name } ->
          walk_e report policy;
          walk_e report name
      | Core.Reward_credential_eq { credential } -> walk_e report credential
      | Core.Reward_pays_to_key { key } -> walk_e report key
      | Core.Mints_own_asset_at_least { name; bound } ->
          walk_e report name;
          walk_e report bound
      | Core.Mints_own_asset_present { name } -> walk_e report name
      | Core.Mints_own_assets_exactly { count } -> walk_e report count
      | Core.Cert_at_index { index } -> walk_e report index
      | Core.Proposal_deposit_at_least { bound } -> walk_e report bound
      | Core.Field_projection (receiver, _) -> walk_e report receiver
      | Core.Parenthesized inner | Core.Unary (_, inner) ->
          walk_e report inner
      | Core.Binary (_, left, right) ->
          walk_e report left;
          walk_e report right
      | Core.Call (_, arguments) -> List.iter (walk_e report) arguments
      | Core.Int _ | Core.Bool _ | Core.Bytes_literal _ | Core.Name _
      | Core.Enum_constructor _ | Core.Time _ | Core.Keyhash _
      | Core.Transaction_mints_exactly_one | Core.Context_validity_end
      | Core.Context_signers | Core.Context_validity_start
      | Core.Redeemer_constr_tag
      | Core.Transaction_outputs _ | Core.Reward_withdrawn_present
      | Core.Voter_is_committee | Core.Voter_is_drep
      | Core.Voter_is_stake_pool | Core.Proposal_action_is _
      | Core.Redeemer_int | Core.Redeemer_time | Core.Redeemer_key
      | Core.Script_ref | Core.Script_ref_id | Core.Script_policy ->
          ()
    in
    let rec walk_s stmt_report expr_report statements =
      List.iter
        (fun (statement : Core.statement) ->
          match statement.Core.node with
          | Core.Match_as _ | Core.With_as _ ->
              stmt_report statement.Core.span
          | Core.Declare _ | Core.Accept | Core.Reject _ -> ()
          | Core.Require expr
          | Core.Assign (_, expr)
          | Core.Bind (_, expr) ->
              walk_e expr_report expr
          | Core.If (condition, then_arm, else_arm) ->
              walk_e expr_report condition;
              walk_s stmt_report expr_report then_arm;
              walk_s stmt_report expr_report else_arm
          | Core.Select (scrutinee, cases, otherwise) ->
              walk_e expr_report scrutinee;
              List.iter
                (fun (arm : Core.case) ->
                  walk_e expr_report arm.Core.pattern;
                  walk_s stmt_report expr_report arm.Core.body)
                cases;
              Option.iter (walk_s stmt_report expr_report) otherwise
          | Core.For_each (_, iterable, loop_body) ->
              walk_e expr_report iterable;
              walk_s stmt_report expr_report loop_body
          | Core.Reduce_transaction_outputs { predicate; contribution; _ } ->
              walk_e expr_report predicate;
              walk_e expr_report contribution)
        statements
    in
    let ignore_stmt _ = () in
    (* Lane 99 item 3 (DEBT-ABAS-LD-A2-RESIDUAL rows 1-3): the context
       route's admission, mirrored so check refuses exactly what compile
       refuses (code, text and span). [parse_nest] is the route's own
       admission function, so refusing its error triple is identical by
       construction; the guards below reproduce the chain order around
       it (parameter-aware dispatch first, then the purpose gate, then
       the flat paid path, then the nest; the value/datum/validity-end
       routes need a WITH nest and the general route raises Unlowered on
       every gap leg below). Paid legs are excluded throughout: literal
       flat paid lowers, and non-literal paid fails with its own
       triple. *)
    let ctx_admission =
      Basic_context_residual.parse_nest ~allow_direct_datum:has_parameters
        contract body
    in
    let single_validator =
      List.length contract.Core.validators = 1
      && not skip_single_validator_rule
    in
    (* Transaction-read legs no CONTEXT route lowers outside an admitted
       nest or the flat paid path. The minting set adds the legs the
       core enrolled arm rejects under MINTING (redeemer, hashlock);
       under SPENDING those two lower, so they stay out. *)
    let is_ctx_gap_node ~for_minting node =
      match node with
      | Core.Transaction_signed_by _
      | Core.Transaction_validity_starts_after _
      | Core.Transaction_validity_starts_at_or_after _
      | Core.Transaction_authority_spent _
      | Core.Transaction_mints_exactly_one -> true
      | Core.Transaction_redeemer_message _ | Core.Sha2_256_equals _ ->
          for_minting
      | _ -> false
    in
    (* Require positions on the accept path: top-level REQUIRE, Bind
       and Assign expressions, including IF arms, SELECT cases and FOR
       EACH bodies. IF conditions, SELECT scrutinees and FOR EACH
       iterables are excluded (the core IF arm and the general readers
       own them); WITH and MATCH bodies are excluded (nest territory —
       the admitted ones pass on [ctx_admission] and the rest fail
       closed in their own routes). *)
    let rec gap_in_stmts ~for_minting found statements =
      let scan_expr expression =
        walk_e
          (fun node _ ->
            if is_ctx_gap_node ~for_minting node then found := true)
          expression
      in
      List.iter
        (fun (statement : Core.statement) ->
          match statement.Core.node with
          | Core.Require expression
          | Core.Assign (_, expression)
          | Core.Bind (_, expression) ->
              scan_expr expression
          | Core.If (condition, then_branch, else_branch) ->
              (* Under MINTING the core IF arm declines, so a gap leg in
                 the condition faults the same way (row 2, f4 cell); under
                 SPENDING the core IF arm owns the shape, so conditions
                 stay out. *)
              (if for_minting then scan_expr condition);
              gap_in_stmts ~for_minting found then_branch;
              gap_in_stmts ~for_minting found else_branch
          | Core.Select (_, cases, otherwise) ->
              List.iter
                (fun (arm : Core.case) ->
                  gap_in_stmts ~for_minting found arm.Core.body)
                cases;
              Option.iter (gap_in_stmts ~for_minting found) otherwise
          | Core.For_each (_, _, loop_body) ->
              gap_in_stmts ~for_minting found loop_body
          | Core.Reduce_transaction_outputs { predicate; contribution; _ }
            ->
              scan_expr predicate;
              scan_expr contribution
          | Core.Match_as (_, arms, _) ->
              (* Under SPENDING the context route is final, so gaps
                 inside admitted-shape nests still fall to its triple
                 (row 3, b5-2 cell); under MINTING the minting route
                 owns WITH-first bodies, so they stay out. *)
              if not for_minting then
                List.iter
                  (fun (arm : Core.match_arm) ->
                    gap_in_stmts ~for_minting found arm.Core.body)
                  arms
          | Core.With_as (_, _, with_body) ->
              if not for_minting then
                gap_in_stmts ~for_minting found with_body
          | Core.Declare _ | Core.Accept | Core.Reject _ -> ())
        statements
    in
    let has_top_match =
      List.exists
        (fun (statement : Core.statement) ->
          match statement.Core.node with
          | Core.Match_as _ -> true
          | _ -> false)
        body
    in
    let has_top_with =
      List.exists
        (fun (statement : Core.statement) ->
          match statement.Core.node with
          | Core.With_as _ -> true
          | _ -> false)
        body
    in
    (* Lane 99 item 3 row 4 (the redeemer clash): Ctx.Redeemer read both
       as bytes (the PaymentKeyHash view) and as an integer (the
       Integer/PosixTime view) in require positions of one validator
       can never satisfy both unwraps. The scan stays in the top-level
       require positions of the DEBT shape; conditional branches keep
       today's behavior. *)
    let redeemer_clash_span () =
      let key = ref None and int = ref None in
      List.iter
        (fun (statement : Core.statement) ->
          match statement.Core.node with
          | Core.Require expression
          | Core.Assign (_, expression)
          | Core.Bind (_, expression) ->
              walk_e
                (fun node span ->
                  match node with
                  | Core.Redeemer_key ->
                      if Option.is_none !key then key := Some span
                  | Core.Redeemer_int | Core.Redeemer_time ->
                      if Option.is_none !int then int := Some span
                  | _ -> ())
                expression
          | _ -> ())
        body;
      match !key, !int with
      | Some key_span, Some int_span ->
          let key_start = key_span.Syntax.start
          and int_start = int_span.Syntax.start in
          let (key_line, key_column) =
            (key_start.Syntax.line, key_start.Syntax.column)
          and (int_line, int_column) =
            (int_start.Syntax.line, int_start.Syntax.column)
          in
          (* The clash completes at the later construct. *)
          let later =
            int_line > key_line
            || (int_line = key_line && int_column >= key_column)
          in
          Some (if later then int_span else key_span)
      | _ -> None
    in
    (* Lane 99 r2 item 3 (q2 multi): plain `compile` refuses every
       multi-validator contract at the contract level — the lowering
       chain answers with the multi-validator outcome before any route
       runs — so bare check refuses with that same triple at the same
       (first-validator) span, with the same command notes. Contract-route
       and factory callers pass [~skip_single_validator_rule] and decide
       multi files downstream, exactly as the single-validator rule. *)
    (if
       List.length contract.Core.validators > 1
       && not skip_single_validator_rule
     then
       let primary =
         match contract.Core.validators with
         | first :: _ -> first.Core.span
         | [] -> validator.Core.span
       in
       fail_multi primary
         (multi_hint_message ~contract_name contract)
         (multi_hint_notes
            ~filename:primary.Syntax.start.filename ~contract_name contract));
    (match purpose with
     | None ->
         walk_s ignore_stmt
           (fun node span ->
             match node with
             | Core.Sha2_256_equals _ when not factory_hint ->
                 r1_sha2 span
             | _ -> ())
           body
     | Some Core.Any ->
         (if not factory_hint then
            walk_s
              (fun span ->
                fail span
                  "MATCH and WITH have no supported lowering under ANY \
                   CONTEXT; name a SPENDING CONTEXT")
              (fun node span -> r2_node node span)
              body);
         (* Lane 89 r2 B3: without CONTEXT the compile chain's
            purpose-match arm refuses every ANY validator at the
            validator span, and with parameters the general route
            declines while the context route only supports SPENDING —
            so every remaining parameterized ANY shape fails compile.
            Neither shape compiles, so refusing here changes no
            compiling program. The walk above keeps construct-span
            precision for the listed reads; [fail] is first-wins. Only
            the factory-hint shape is exempt (the hint refusal owns it). *)
         (if ((not has_context) || has_parameters) && not factory_hint then
            fail validator.span unlowered_body_message);
         (* Lane 99 item 3 row 4: the redeemer clash faults at runtime
            under ANY CONTEXT too; refuse it here naming the clash. *)
         if has_context && single_validator then
           (match redeemer_clash_span () with
            | Some span -> fail_as unlowered_clash_code span unlowered_clash_message
            | None -> ())
     | Some Core.Spending when not has_context -> (
         (* Lane 89 r4 (R3-B1): the out-of-range literal law fires on the
            exact structural shape with or without parameters (the
            structural match never looks at parameters) and without
            yielding to the factory-hint predicate: the compile-side hint
            only replaces the E2401 body refusal, never E2403, so check
            must emit E2403 at the literal span like every other name. *)
         match e2403_exact_shape body with
         | Some literal_span ->
             fail_as unlowered_literal_code literal_span
               unlowered_literal_message
         | _ -> (
             (* Lane 89 r2 B3: a parameterized single-SHA2 REQUIRE that
                no route owns (non-literal operands never enroll as
                GEN-6) reaches the structural route's unsupported arm at
                the REQUIRE's span. *)
             match body with
             | [ { Core.node =
                     Core.Require
                       { Core.node = Core.Sha2_256_equals _; _ };
                   span = require_span;
                   _ };
                 { Core.node = Core.Accept; _ } ]
               when has_parameters && not factory_hint && not enrolled_ok
                    && not boolean_ok && not if_ok ->
                 fail_as unlowered_code require_span unlowered_body_message
             | _ ->
                 (* Lane 96: the restored lane-89 LD-A2 arm (dropped by the
                    lane-96 narrowing, which regressed parameter-free
                    bodies to lowering-time refusals): a parameter-free
                    no-CONTEXT SPENDING body no route owns is refused here
                    at the construct's span with ABAS-E2401. The
                    single-hint and row-5 arms below cover parameterized
                    shapes only; structural, enrolled, boolean and IF
                    combinations still route, so compiling programs observe
                    no change. *)
                 if
                   (not has_parameters)
                   && (not (structural_ok body))
                   && not enrolled_ok && not boolean_ok && not if_ok
                 then
                   (match body with
                    | first :: _ -> spn_body first.Core.span
                    | [] -> ())
                 else if has_parameters then
                   if skip_single_validator_rule then
                     (* Factories and the contract route bind the policy
                        through flags or decide downstream: the envelope
                        check — not this routing refusal — decides those
                        files. *)
                     ()
                   else if List.length contract.Core.validators = 1 then
                     (* Lane 96 r3 (Fable review r1 B1): the hint and row-5
                        refusals fire ONLY where no plan or route owns the
                        body — exactly where the compile chain has already
                        refused with the E2401 body message (the chain's
                        factory-hint substitution in
                        [Adabasic_canonical_cli] only fires on that exact
                        refusal). Never select lowering or refusal by
                        validator NAME: a body owned by
                        [parameterized_structural_plan],
                        [parameterized_arithmetic_plan],
                        [structural_route_owned], [enrolled_ok],
                        [boolean_ok] or [if_ok] compiles through that
                        route on every name, so check passes it on every
                        name. Lane 99 r8 (class (iii)): the
                        operand-blind [structural_ok] exception is closed
                        — [structural_route_owned] mirrors the
                        structural route's literal-operand admission, so
                        single validity (and signer) legs with parameter
                        operands refuse here like compile. Every other
                        unowned parameterized shape refuses below with
                        the compile triple; multi-validator files keep
                        today's check. *)
                     let owned =
                       Option.is_some (parameterized_structural_plan inlined)
                       || Option.is_some (parameterized_arithmetic_plan inlined)
                       || structural_route_owned inlined.Core.body
                       || enrolled_ok || boolean_ok || if_ok
                     in
                     if owned then ()
                     else if factory_hint then
                       fail validator.Core.span
                         (factory_hint_message
                            ~validator_name:validator.Core.name)
                     else
                       match inlined.Core.body with
                       | [ ({ Core.node = Core.Reject _; _ } as reject) ] ->
                           fail reject.Core.span unlowered_body_message
                       | [ require;
                           guard;
                           { Core.node = Core.Accept; _ } ]
                         when is_signed_by_requirement require
                              && is_literal_int_equality_guard guard ->
                           fail require.Core.span unlowered_body_message
                       | first :: _
                         when legs_shaped_refusal inlined.Core.body
                              && not
                                   (original_body_has_call
                                      validator.Core.body) ->
                           (* Lane 98 (Fable r3 N3): unowned legs-shaped
                              bodies refuse under every name (the catalog
                              hint above already owns its names); the span
                              is the first leg, where bare compile refuses
                              them too, so check == compile holds. Bodies
                              whose source legs call functions keep passing:
                              inlining erases the calls, but the spelling
                              leans on live evaluation. *)
                           fail first.Core.span unlowered_body_message
                       | [ first; second ] -> (
                           (* Lane 99 r8 (class (iii)): every remaining
                              unowned shape refuses here with the compile
                              triple. Mirror
                              [Adabasic_canonical_cli.compile_structural_validator]'s
                              span rule exactly: a supported REQUIRE prefix
                              is consumed and the fault points at the
                              tail (e.g. an intrinsic signer/validity leg
                              before a REJECT), while a non-intrinsic
                              first leg — and the intrinsic single-leg
                              shapes the single-shape arms decline —
                              point at the first statement. The CLI wraps
                              this bare code exactly as compile wraps the
                              chain refusal ([item3_lowering_validator]),
                              so check == compile holds triple-for-triple
                              at default and -O1. *)
                           match
                             (require_intrinsic first, second.Core.node)
                           with
                           | Ok _, Core.Accept ->
                               fail first.Core.span unlowered_body_message
                           | Ok _, _ ->
                               fail second.Core.span unlowered_body_message
                           | Error _, _ ->
                               fail first.Core.span unlowered_body_message)
                       | first :: _ ->
                           fail first.Core.span unlowered_body_message
                       | [] -> ()
                 else if
                   (not (structural_ok body))
                   && not enrolled_ok && not boolean_ok && not if_ok
                 then
                   (* Lane 96 (R3-N3 option (a)): a plain [compile] never
                      compiles a multi-validator contract — the lowering
                      chain answers every multi file with the
                      multi-validator outcome (same span, same message, same
                      notes). Bare check refuses with that same message at
                      that same span — the first validator's, which is the
                      lowering's primary — and the compile echo reproduces
                      the outcome from the attached command notes, so
                      check == compile holds for multi files exactly as for
                      the single-hint class. *)
                   (let primary =
                      match contract.Core.validators with
                      | first :: _ -> first.Core.span
                      | [] -> validator.Core.span
                    in
                    fail_multi primary
                      (multi_hint_message ~contract_name contract)
                      (multi_hint_notes
                         ~filename:primary.Syntax.start.filename
                         ~contract_name contract))))
     | Some
         ( Core.Minting | Core.Certifying | Core.Rewarding | Core.Voting
         | Core.Proposing )
       when not has_context ->
         (* Lane 89 r2 B3: without CONTEXT the only claimants for a
            named non-SPENDING purpose are the core enrolled legs
            (GEN-5 mint-only, GEN-7 empty ACCEPT on the four purposes,
            GEN-11 inlines into the same legs; GEN-6 is Spending-only
            and GEN-10 needs CONTEXT); the value/datum/validity-end
            routes are Spending-gated, the CONTEXT-needing routes
            decline, and the chain's purpose-match arm emits ABAS-E2402
            at the validator span. Parameters change nothing in that
            dispatch, so the arm runs with or without them. Only the
            factory-hint shape is exempt (the hint refusal owns it). *)
         if
           (not factory_hint) && (not enrolled_ok) && not boolean_ok
           && not if_ok
         then
           fail_as unlowered_purpose_code validator.span
             unlowered_purpose_message
     | _ when has_context ->
         (* Lane 89 r2 (FAM-1 parity): the redeemer and script-field value
            views lower only on the general route, which declines WITH and
            MATCH blocks (the whole validator then falls to the context
            route, which has no reader for them); a bare [Ctx.Script.Ref]
            is a namespace with no value reading on any route. Refuse those
            shapes here so check refuses exactly what compile refuses. *)
         let has_block = ref false in
         let views = ref [] in
         walk_s
           (fun _ -> has_block := true)
           (fun node span ->
             match node with
             | Core.Script_ref ->
                 fail span
                   "Ctx.Script.Ref is a namespace, not a value: read \
                    Ctx.Script.Ref.Id"
             | Core.Redeemer_int | Core.Redeemer_time | Core.Redeemer_key
             | Core.Script_ref_id | Core.Script_policy ->
                 views := span :: !views
             | _ -> ())
           body;
         (match !has_block, !views with
          | true, span :: _ ->
              fail span
                "the redeemer and script-field value views have no lowering \
                 inside WITH or MATCH blocks; hoist the read to a plain \
                 REQUIRE"
          | _ -> ());
         (* Lane 99 item 3 (DEBT-ABAS-LD-A2-RESIDUAL rows 1-3): check ==
            compile on every CONTEXT shape no route owns. [ctx_admission]
            is the context route's own admission verdict; on rejection
            the guards below reproduce the chain order around it, so the
            refusal below carries exactly the triple compile gives. *)
         if single_validator then
           (match purpose with
            | Some
                ( Core.Minting | Core.Certifying | Core.Rewarding
                | Core.Voting | Core.Proposing )
              when has_parameters ->
                (* Row 1 (other purposes): the route checks its purpose
                   gate before admission — for any body — so the gate
                   triple wins over an admission Ok. *)
                fail_lowered_as Basic_context_residual.malformed_core
                  validator.span
                  Basic_context_residual.purpose_gate_message
            | _ -> (
                (* Lane 99 r2 item 3 (q2 b4-4, b5-1,
                   b5-CERTIFYING/VOTING/PROPOSING): the purpose-boundary
                   admission. A boundary route that would refuse the
                   validator owns the triple (it claims before the context
                   route in the chain); admitted shapes fall through to
                   the existing logic below. *)
                let boundary_error =
                  match purpose with
                  | Some Core.Rewarding
                    when has_context && not has_parameters -> (
                      match
                        Basic_rewarding_residual.admission_for_check contract
                          routed_validator
                      with
                      | Ok () -> None
                      | Error error -> Some error)
                  | Some Core.Minting
                    when has_context && not has_parameters -> (
                      match
                        Basic_minting_residual.admission_for_check contract
                          routed_validator
                      with
                      | Ok () -> None
                      | Error error -> Some error)
                  | Some (Core.Certifying | Core.Voting | Core.Proposing)
                    when has_context && not has_parameters -> (
                      match
                        Basic_governance_residual.admission_for_check contract
                          routed_validator
                      with
                      | Ok () -> None
                      | Error error -> Some error)
                  | _ -> None
                in
                match boundary_error with
                | Some error ->
                    fail_lowered_as error.Syntax.code error.Syntax.span
                      error.Syntax.message
                | None -> (
                    match ctx_admission with
                    | Ok nest -> (
                        (* Lane 99 r2 item 3 (q2 d1): parameterized CONTEXT
                           validators dispatch to the context route before
                           the chain, so the route's nest paid-leg rule
                           decides alone — refuse its triple. Non-parameterized
                           nests belong to the value/datum routes (their
                           operand laws differ), so check stays out. *)
                        match purpose with
                        | Some Core.Spending
                          when has_context && has_parameters -> (
                            match
                              Basic_context_residual.nest_paid_legs_admitted
                                routed_validator nest
                            with
                            | Ok () -> ()
                            | Error error ->
                                fail_lowered_as error.Syntax.code
                                  error.Syntax.span error.Syntax.message)
                        | _ -> ())
                    | Error ctx_error -> (
                    match purpose with
                    | Some Core.Spending when has_parameters ->
                        (* Row 1: parameterized CONTEXT validators dispatch
                           to the context route before the chain, so the
                           route decides alone — refuse its triple. *)
                        fail_lowered_as ctx_error.Syntax.code
                          ctx_error.Syntax.span ctx_error.Syntax.message
                    | Some Core.Spending -> (
                        (* Row 3: the flat paid path decides first (its
                           legs lower); any other unadmitted body with a
                           gap leg the core enrolled arm also declines —
                           or a bare top-level MATCH, which no route
                           owns — falls to the context route's triple. *)
                        match
                          Basic_context_residual.flat_legs_body body
                        with
                        | Some _ -> ()
                        | None ->
                            let gap = ref false in
                            gap_in_stmts ~for_minting:false gap body;
                            (* Lane 99 r2 item 3 (q2 f2): a paid leg outside
                               the flat paid path and outside any datum
                               nest no route lowers (the value/datum routes
                               need a WITH DATUM nest, the general route has
                               no paid reader): the validator falls to the
                               context route's nest-shape triple, exactly as
                               compile reports it. *)
                            let has_top_paid =
                              List.exists
                                (fun (statement : Core.statement) ->
                                  match statement.Core.node with
                                  | Core.Require expression -> (
                                      match expression.Core.node with
                                      | Core.Value_paid_to_at_least _ -> true
                                      | _ -> false)
                                  | _ -> false)
                                body
                            in
                            let has_datum_with =
                              List.exists
                                (fun (statement : Core.statement) ->
                                  match statement.Core.node with
                                  | Core.With_as (_, Core.Record _, _) -> true
                                  | _ -> false)
                                body
                            in
                            (* The validity-end route owns WITH-narrowed
                               bodies carrying a fence leg (its riders may
                               be gap nodes), so check defers to its own
                               admission: narrow + legs with a fence + a
                               known datum record. Anything it declines
                               stays with this rule. *)
                            let validity_owns =
                              match
                                Basic_validity_end_residual
                                .datum_narrow_body routed_validator
                              with
                              | None -> false
                              | Some (reference, inner) -> (
                                  match
                                    Basic_validity_end_residual.validity_legs
                                      [] inner
                                  with
                                  | Some (legs, _)
                                    when legs <> []
                                         && List.exists
                                              Basic_validity_end_residual
                                              .is_fence_expression legs -> (
                                      match
                                        Basic_validity_end_residual
                                        .find_record contract reference
                                      with
                                      | Some _ -> true
                                      | None -> false)
                                  | _ -> false)
                            in
                            if
                              ((!gap && not enrolled_ok && not validity_owns)
                              || has_top_match
                              || (has_top_paid && has_context
                                  && not has_datum_with && not enrolled_ok
                                  && not validity_owns))
                            then
                              fail_lowered_as ctx_error.Syntax.code
                                ctx_error.Syntax.span ctx_error.Syntax.message
                        )
                    | Some Core.Minting when has_top_with ->
                        (* WITH-first MINTING bodies belong to the minting
                           route (its MA-CORE refusal or its lowering);
                           the purpose-match E2402 below must not shadow
                           it. *)
                        ()
                    | Some Core.Minting
                      when has_top_match
                           ||
                           (let gap = ref false in
                            gap_in_stmts ~for_minting:true gap body;
                            !gap && not enrolled_ok) ->
                        (* Row 2: the minting route declines non-WITH
                           shapes, and the core enrolled arm rejects
                           signer/redeemer/hashlock legs under MINTING —
                           the chain falls to the purpose-match E2402. *)
                        fail_lowered_as unlowered_purpose_code validator.span
                          unlowered_purpose_message
                    | _ -> ()))));
         (* Lane 99 item 3 row 4: the redeemer clash — refuse after the
            routing refusals above (compile fails at routing first, so
            the clash names only bodies that would otherwise lower). *)
         if single_validator then
           (match redeemer_clash_span () with
            | Some span ->
                fail_as unlowered_clash_code span unlowered_clash_message
            | None -> ())
     | _ -> ());
    (* Inlining preserves source spans, so a construct that reached the
       validator through a FUNCTION call still carries the span it had in
       the FUNCTION body — a line far from the validator. Name that
       FUNCTION so the diagnostic shows the indirection. FUNCTION ranges
       never overlap, so at most one contains the span; the fold keeps
       the innermost on general principle. *)
    let attribute (failure : error) =
      let leq a b =
        a.Syntax.line < b.Syntax.line
        || (a.Syntax.line = b.Syntax.line && a.Syntax.column <= b.Syntax.column)
      in
      let within outer inner =
        String.equal outer.Syntax.start.filename inner.Syntax.start.filename
        && leq outer.Syntax.start inner.Syntax.start
        && leq inner.Syntax.stop outer.Syntax.stop
      in
      let through =
        List.fold_left
          (fun acc (definition : Core.function_definition) ->
            if within definition.Core.span failure.span then
              match acc with
              | None -> Some definition
              | Some best ->
                  if within best.Core.span definition.Core.span then
                    Some definition
                  else Some best
            else acc)
          None functions_bodies
      in
      match through with
      | None -> failure
      | Some definition ->
          {
            failure with
            Syntax.message =
              Printf.sprintf "%s (through FUNCTION %s)" failure.Syntax.message
                definition.Core.signature.Core.name;
          }
    in
    Option.map (fun (failure, notes) -> (attribute failure, notes)) !failure
  end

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
    (* R4MV: the exact-quantity mint read walks the same three operands. *)
    | Core.Mints_asset_exactly { policy; name; quantity } ->
        List.iter walk_expr [ policy; name; quantity ]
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
    | Core.Redeemer_int | Core.Redeemer_time | Core.Redeemer_key
    | Core.Script_ref | Core.Script_ref_id | Core.Script_policy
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
