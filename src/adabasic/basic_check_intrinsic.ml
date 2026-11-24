open Syntax
open Syntax_ast

module Core = Basic_core

(* EP-ADABASIC M4: the intrinsic names live in the shipped PlutusV3
   module alone; the predicates below match its primitives. *)
module Plutus_v3 = Basic_plutus_v3

type error = Syntax.error

let ( let* ) = Result.bind

let signer_present_arity = "ABAS-E2231"
let signer_present_list_type = "ABAS-E2232"
let signer_present_signer_type = "ABAS-E2233"
let signer_present_function_collision = "ABAS-E2234"
let validity_starts_at_or_after_arity = "ABAS-E2237"
let validity_starts_at_or_after_lower_type = "ABAS-E2238"
let validity_starts_at_or_after_deadline_type = "ABAS-E2239"
let validity_starts_at_or_after_function_collision = "ABAS-E2240"
let output_paid_to_arity = "ABAS-A4G-E-INTRINSIC-ARITY"
let output_paid_to_output_type = "ABAS-A4G-E-OUTPUT-TYPE"
let output_paid_to_beneficiary_type = "ABAS-A4G-E-BENEFICIARY-TYPE"
let output_paid_to_minimum_range = "ABAS-A4G-E-MINIMUM-RANGE"
let transaction_signed_by_arity = "ABAS-A4G-E-SIGNER-ARITY"
let transaction_signed_by_type = "ABAS-A4G-E-SIGNER-TYPE"
let transaction_validity_arity = "ABAS-A4G-E-VALIDITY-ARITY"
let transaction_validity_deadline_type = "ABAS-A4G-E-DEADLINE-TYPE"
let output_paid_to_function_collision = "ABAS-A4G-E-FUNCTION-COLLISION"
let transaction_signed_by_function_collision =
  "ABAS-A4G-E-FUNCTION-COLLISION"
let transaction_validity_function_collision =
  "ABAS-A4G-E-FUNCTION-COLLISION"
let transaction_redeemer_message_arity = "ABAS-E2242"
let transaction_redeemer_message_type = "ABAS-E2243"
let transaction_authority_spent_arity = "ABAS-E2244"
let transaction_authority_spent_txid_type = "ABAS-E2245"
let transaction_authority_spent_index_type = "ABAS-E2246"
(* Lane 99 r18 (ADDENDUM 12(8), family-wide txid slot rule), narrowed
   lane 99 r20 per the r18 REVISE (controller ruling: docs, no mechanism
   change): every txid comparison accepts only a 64-hex literal (decoded
   to 32 bytes), a txid-typed declared constant, or a value read from
   the ledger context. A declared script parameter is NOT accepted:
   CONTEXT and PARAMETER are mutually exclusive (ABAS-E2101), so no
   PARAMETER AS TxId reaches a txid slot (recorded gap, lode/GAPS.md).
   ABAS-E2317 fires only for operands whose checked form resolves to
   compile-time-known bytes of disallowed origin (direct literals, names
   bound to known bytes, helper calls returning known bytes, known-byte
   call arguments into TxId parameters). Known bytes that reach the slot
   only through a pass-through helper parameter or a DIM assignment keep
   the nominal-TxId-type refusals (ABAS-E2206 / E2228 / E2245): a helper
   parameter is dynamic and Assign does not update the origin. Wording
   modelled on Karda's KARD-E2823. Shared with basic_check.ml, which
   gates the equality slot, TxId call arguments and TxId RETURNs. *)
let txid_slot_code = "ABAS-E2317"
let txid_slot_suffix =
  "a txid slot takes a 64-hex literal (32 bytes), a declared TxId \
   constant, or a value read from the ledger context"
let txid_slot_literal_message hex =
  if String.length hex <> 64 then
    Printf.sprintf
      "quoted TxId must be exactly 64 hexadecimal characters (32 bytes), \
       got %d characters"
      (String.length hex)
  else "quoted TxId must contain only hexadecimal characters"
let txid_slot_bytes_message name bytes =
  Printf.sprintf "%s holds %d known bytes, not a decoded 32-byte TxId; %s"
    name bytes txid_slot_suffix
let txid_slot_key_message name =
  Printf.sprintf
    "%s holds a 28-byte PaymentKeyHash, not a 32-byte TxId; %s" name
    txid_slot_suffix
let txid_slot_inline_key_message =
  Printf.sprintf
    "a PaymentKeyHash value is 28 bytes, not a 32-byte TxId; %s"
    txid_slot_suffix
let txid_slot_call_bytes_message bytes =
  Printf.sprintf
    "a helper returns %d known bytes, not a decoded 32-byte TxId; %s" bytes
    txid_slot_suffix
let txid_slot_anonymous_bytes_message bytes =
  Printf.sprintf
    "%d known bytes, not a decoded 32-byte TxId; %s" bytes txid_slot_suffix

(* Lane 99 r26 (ADDENDUM 12(1) dead checks on non-txid fixed-width ledger
   fields): a comparison or membership between a ledger field of fixed
   width and compile-time-known bytes of a different width can never
   match. On this surface the ByteString policy (currency-symbol, 28
   bytes) and token-name (at most 32 bytes) operands are the live class:
   every other fixed-width read is nominally typed (PaymentKeyHash and
   TxId reject wrong widths with FAM-2/E2315/E2316/E2317; Credential
   operands carry no literal spelling, ABAS-E2273; the SHA2 digest is a
   strict 64-hex literal, E2251) or has no surface read at all (datum
   hashes, pool ids, script hashes, stake-key bytes; no LENGTH
   intrinsic exists for integer views). Quoted literals keep the operand
   type codes (a literal carries no width-typed spelling); only a
   checked ByteString value that resolves to known bytes trips
   ABAS-E2318, reusing the r18 origin machinery (LET/CONST/COMPUTE
   aliases via Origin_known_bytes, helper RETURNs via return_origin;
   ledger reads, datum bindings, dispatch-arm binds, loop variables and
   helper parameters stay Origin_dynamic and are unchanged, as are
   right-width known bytes). *)
let width_slot_code = "ABAS-E2318"

type width_rule = Exactly of int | At_most of int

let width_rule_violated rule bytes =
  match rule with Exactly expected -> bytes <> expected | At_most max -> bytes > max

let width_rule_message field rule bytes =
  let expectation =
    match rule with
    | Exactly expected -> Printf.sprintf "%s is %d bytes" field expected
    | At_most max -> Printf.sprintf "%s is at most %d bytes" field max
  in
  Printf.sprintf
    "%s; this compile-time-known value is %d bytes, so the check can never \
     match" expectation bytes

(* Byte length of a checked ByteString operand when it is
   compile-time-known: a bound name aliases its source origin, a helper
   call resolves to the callee's recorded return origin, parentheses see
   through. Anything else (ledger and datum reads, dynamic bindings) is
   not known and stays [None]. *)
let known_bytes_length (checked : Core.expr) : int option =
  let rec loop (node : Core.expr_node) =
    match node with
    | Core.Name binding -> (
        match binding.Core.origin, binding.Core.typ with
        | Core.Origin_known_bytes bytes, Core.ByteString -> Some bytes
        | _ -> None)
    | Core.Call (signature, _) -> (
        match signature.Core.return_origin, signature.Core.return_type with
        | Core.Origin_known_bytes bytes, Core.ByteString -> Some bytes
        | _ -> None)
    | Core.Bytes_literal bytes -> Some (Bytes.length bytes)
    | Core.Parenthesized inner -> loop inner.Core.node
    | _ -> None
  in
  loop checked.Core.node

let transaction_mints_exactly_one_arity = "ABAS-E2247"
let sha2_256_eq_arity = "ABAS-E2249"
let sha2_256_eq_preimage_type = "ABAS-E2250"
let sha2_256_eq_digest_type = "ABAS-E2251"
(* Lane V-A typed value predicates. ABAS-E2253.. are the next free codes in
   the ABAS-E2xxx register (checked against src/adabasic before assignment). *)
let outputs_pay_asset_at_least_arity = "ABAS-E2253"
let outputs_pay_asset_at_least_beneficiary_type = "ABAS-E2254"
let outputs_pay_asset_at_least_policy_type = "ABAS-E2255"
let outputs_pay_asset_at_least_name_type = "ABAS-E2256"
let outputs_pay_asset_at_least_bound_type = "ABAS-E2257"
let inputs_pay_asset_at_least_arity = "ABAS-E2258"
let inputs_pay_asset_at_least_policy_type = "ABAS-E2255"
let inputs_pay_asset_at_least_name_type = "ABAS-E2256"
let inputs_pay_asset_at_least_bound_type = "ABAS-E2257"
let mints_asset_at_least_arity = "ABAS-E2259"
let mints_asset_at_least_policy_type = "ABAS-E2255"
let mints_asset_at_least_name_type = "ABAS-E2256"
let mints_asset_at_least_bound_type = "ABAS-E2257"

(* Residual-closure 2026-10-05 stage R4 lane R4MV: the spending-side
   exact-quantity mint read.  ABAS-E2404 is the next free code in the
   register (checked against src/adabasic before assignment; the highest
   prior row is the parameter wave's ABAS-E2403).  Operand-type codes
   reuse the register rows whose laws they mirror: the policy/name
   operands follow the lane V-A rows ABAS-E2255/E2256, the quantity
   operand the bound row ABAS-E2257 — WITHOUT the negative-literal
   rejection: an exact quantity of -1 is the burn census the at-least
   family cannot state. *)
let mints_asset_exactly_arity = "ABAS-E2404"
let mints_asset_exactly_policy_type = mints_asset_at_least_policy_type
let mints_asset_exactly_name_type = mints_asset_at_least_name_type
let mints_asset_exactly_quantity_type = mints_asset_at_least_bound_type
let output_paid_any_asset_arity = "ABAS-E2260"
let output_paid_any_asset_beneficiary_type = "ABAS-E2254"
let output_paid_any_asset_policy_type = "ABAS-E2255"
let output_paid_any_asset_name_type = "ABAS-E2256"
let value_bound_negative = "ABAS-E2261"
(* Gap-closure 2026-10-03 lane D-A: output-datum / continuation reads.
   ABAS-E2262.. are the next free codes in the register (checked against
   src/adabasic before assignment). *)
let continuation_datum_int_at_least_arity = "ABAS-E2262"
let continuation_datum_party_type = "ABAS-E2263"
let continuation_datum_tag_operand = "ABAS-E2264"
let continuation_datum_arity_operand = "ABAS-E2265"
let continuation_datum_field_operand = "ABAS-E2266"
let continuation_datum_field_range = "ABAS-E2267"
let continuation_datum_bound_type = "ABAS-E2268"
let continuation_datum_bound_negative = "ABAS-E2269"
let continuation_datum_bytes_equal_arity = "ABAS-E2270"
let continuation_datum_own_type = "ABAS-E2271"
(* Lane I-A own-script identity + credential equality. ABAS-E2262.. are the
   next free codes in the ABAS-E2xxx register (checked against src/adabasic
   before assignment); operand-type codes reuse the lane V-A register rows
   they mirror (policy ABAS-E2255, name ABAS-E2256, bound ABAS-E2257). *)
let own_script_credential_eq_arity = "ABAS-E2272"
let own_script_credential_eq_type = "ABAS-E2273"
let outputs_pay_asset_at_least_own_script_arity = "ABAS-E2274"
let output_paid_any_asset_own_script_arity = "ABAS-E2275"

(* Gap-closure 2026-10-03 lane T-A: validity-interval UPPER bound. Codes
   continue the ABAS-E2xxx register (next free after V-A's E2261). *)
let validity_end_fence_operator = "ABAS-E2276"
let validity_end_bound_type = "ABAS-E2277"

(* Lane l89 FAM-2: the key-hash literal discipline. ABAS-E2315.. are the
   next free codes in the register (checked against src/adabasic before
   assignment; E2313..E2314 are the M1 reservation). *)
let payment_keyhash_constructor = "ABAS-E2315"
let plain_string_key_slot = "ABAS-E2316"

(* Gap-closure 2026-10-03 lane X-R: the rewarding boundary. ABAS-E2281.. are
   the next free codes in the register (checked against src/adabasic before
   assignment; ABAS-E2280 was then the purpose-line rejection — the R3-XA
   fix round removed that unreachable parser branch and retired the code).
   Operand-type codes
   reuse the register rows whose laws they mirror: the Credential operand
   follows lane I-A's ABAS-E2273, the key operand the beneficiary row
   ABAS-E2254, the bound ABAS-E2257 (negative bounds ABAS-E2261). *)
let reward_credential_eq_arity = "ABAS-E2281"
let reward_pays_to_key_arity = "ABAS-E2282"
let reward_withdrawn_present_arity = "ABAS-E2283"
let reward_withdrawn_at_least_arity = "ABAS-E2284"
let reward_credential_eq_type = own_script_credential_eq_type
let reward_pays_to_key_type = outputs_pay_asset_at_least_beneficiary_type
let reward_withdrawn_bound_type = outputs_pay_asset_at_least_bound_type

(* Residual-closure 2026-10-05 stage R3 lane MA: the minting boundary.
   ABAS-E2290.. are the next free codes in the register (checked against
   src/adabasic before assignment; the highest prior row is the datum-module
   pass's ABAS-E2289). Operand-type codes reuse the register rows whose laws
   they mirror: the token-name operand follows the lane V-A name row
   ABAS-E2256, the bound and count operands the bound row ABAS-E2257
   (negative literals ABAS-E2261). *)
let mints_own_asset_at_least_arity = "ABAS-E2290"
let mints_own_asset_present_arity = "ABAS-E2291"
let mints_own_assets_exactly_arity = "ABAS-E2292"
let mints_own_name_type = outputs_pay_asset_at_least_name_type
let mints_own_bound_type = outputs_pay_asset_at_least_bound_type

(* Residual-closure 2026-10-05 stage R3 wave 2 lane XA: the governance
   boundaries. ABAS-E2293.. are the next free codes in the register
   (checked against src/adabasic before assignment; the highest prior row
   is the minting wave's ABAS-E2292). Operand-type codes reuse the
   register rows whose laws they mirror: the Credential operand follows
   lane I-A's ABAS-E2273, the index and deposit bounds the bound row
   ABAS-E2257 (negative literals ABAS-E2261), and an unknown
   PROPOSAL_ACTION_IS kind word has its own row ABAS-E2299. *)
let cert_at_index_arity = "ABAS-E2293"
let cert_credential_is_arity = "ABAS-E2294"
let voter_is_role_arity = "ABAS-E2295"
let voter_credential_is_arity = "ABAS-E2296"
let proposal_deposit_at_least_arity = "ABAS-E2297"
let proposal_action_is_arity = "ABAS-E2298"
let proposal_action_kind_type = "ABAS-E2299"
let governance_credential_type = own_script_credential_eq_type
let governance_bound_type = outputs_pay_asset_at_least_bound_type

let error_at span code message = Error { code; message; span }

(* EP-ADABASIC M4: each predicate matches one shipped primitive. *)
let is_primitive primitive (callee : identifier) =
  match Plutus_v3.find_intrinsic callee.spelling with
  | Some entry -> entry.Plutus_v3.primitive = Plutus_v3.Intrinsic primitive
  | None -> false

let is_signer_present = is_primitive Plutus_v3.Signer_present
let is_has_signer = is_primitive Plutus_v3.Has_signer

let is_validity_starts_at_or_after =
  is_primitive Plutus_v3.Validity_starts_at_or_after

let is_output_paid_to = is_primitive Plutus_v3.Output_paid_to

let is_transaction_signed_by =
  is_primitive Plutus_v3.Transaction_signed_by

let is_transaction_redeemer_message =
  is_primitive Plutus_v3.Transaction_redeemer_message

let is_transaction_authority_spent =
  is_primitive Plutus_v3.Transaction_authority_spent

let is_transaction_mints_exactly_one =
  is_primitive Plutus_v3.Transaction_mints_exactly_one

let is_transaction_validity_starts_at_or_after =
  is_primitive Plutus_v3.Transaction_validity_starts_at_or_after

let is_transaction_validity_starts_after =
  is_primitive Plutus_v3.Transaction_validity_starts_after

let is_value_paid_to_at_least =
  is_primitive Plutus_v3.Value_paid_to_at_least

let is_sha2_256_eq = is_primitive Plutus_v3.Sha2_256_eq

let is_outputs_pay_asset_at_least =
  is_primitive Plutus_v3.Outputs_pay_asset_at_least

let is_inputs_pay_asset_at_least =
  is_primitive Plutus_v3.Inputs_pay_asset_at_least

let is_mints_asset_at_least =
  is_primitive Plutus_v3.Mints_asset_at_least

(* Residual-closure 2026-10-05 stage R4 lane R4MV: the spending-side
   exact-quantity mint read, dispatched through the shipped PlutusV3
   module like every EP-ADABASIC M4 primitive. *)
let is_mints_asset_exactly = is_primitive Plutus_v3.Mints_asset_exactly

let is_output_paid_any_asset =
  is_primitive Plutus_v3.Output_paid_any_asset

let is_continuation_datum_int_at_least =
  is_primitive Plutus_v3.Continuation_datum_int_at_least

let is_continuation_datum_bytes_equal =
  is_primitive Plutus_v3.Continuation_datum_bytes_equal

let is_own_script_credential_eq =
  is_primitive Plutus_v3.Own_script_credential_eq

let is_outputs_pay_asset_at_least_own_script =
  is_primitive Plutus_v3.Outputs_pay_asset_at_least_own_script

let is_output_paid_any_asset_own_script =
  is_primitive Plutus_v3.Output_paid_any_asset_own_script

(* Gap-closure 2026-10-03 lane X-R: the rewarding boundary. *)
let is_reward_credential_eq =
  is_primitive Plutus_v3.Reward_credential_eq

let is_reward_pays_to_key = is_primitive Plutus_v3.Reward_pays_to_key

let is_reward_withdrawn_present =
  is_primitive Plutus_v3.Reward_withdrawn_present

let is_reward_withdrawn_at_least =
  is_primitive Plutus_v3.Reward_withdrawn_at_least

(* Residual-closure 2026-10-05 stage R3 lane MA: the minting boundary. *)
let is_mints_own_asset_at_least =
  is_primitive Plutus_v3.Mints_own_asset_at_least

let is_mints_own_asset_present =
  is_primitive Plutus_v3.Mints_own_asset_present

let is_mints_own_assets_exactly =
  is_primitive Plutus_v3.Mints_own_assets_exactly

(* Residual-closure 2026-10-05 stage R3 wave 2 lane XA: the governance
   boundaries. *)
let is_cert_at_index = is_primitive Plutus_v3.Cert_at_index

let is_cert_credential_is = is_primitive Plutus_v3.Cert_credential_is

let is_voter_is_committee = is_primitive Plutus_v3.Voter_is_committee
let is_voter_is_drep = is_primitive Plutus_v3.Voter_is_drep

let is_voter_is_stake_pool = is_primitive Plutus_v3.Voter_is_stake_pool

let is_voter_credential_is = is_primitive Plutus_v3.Voter_credential_is

let is_proposal_deposit_at_least =
  is_primitive Plutus_v3.Proposal_deposit_at_least

let is_proposal_action_is = is_primitive Plutus_v3.Proposal_action_is

let is_governance_boundary_intrinsic callee =
  is_cert_at_index callee || is_cert_credential_is callee
  || is_voter_is_committee callee || is_voter_is_drep callee
  || is_voter_is_stake_pool callee || is_voter_credential_is callee
  || is_proposal_deposit_at_least callee || is_proposal_action_is callee

let is_minting_boundary_intrinsic callee =
  is_mints_own_asset_at_least callee || is_mints_own_asset_present callee
  || is_mints_own_assets_exactly callee

let is_rewarding_boundary_intrinsic callee =
  is_reward_credential_eq callee || is_reward_pays_to_key callee
  || is_reward_withdrawn_present callee || is_reward_withdrawn_at_least callee

let is_intrinsic callee =
  is_signer_present callee || is_has_signer callee
  || is_validity_starts_at_or_after callee
  || is_output_paid_to callee || is_transaction_signed_by callee
  || is_transaction_redeemer_message callee
  || is_transaction_authority_spent callee
  || is_transaction_mints_exactly_one callee
  || is_transaction_validity_starts_at_or_after callee
  || is_transaction_validity_starts_after callee
  || is_value_paid_to_at_least callee || is_sha2_256_eq callee
  || is_outputs_pay_asset_at_least callee
  || is_inputs_pay_asset_at_least callee
  || is_mints_asset_at_least callee
  || is_mints_asset_exactly callee
  || is_output_paid_any_asset callee
  || is_continuation_datum_int_at_least callee
  || is_continuation_datum_bytes_equal callee
  || is_own_script_credential_eq callee
  || is_outputs_pay_asset_at_least_own_script callee
  || is_output_paid_any_asset_own_script callee
  || is_rewarding_boundary_intrinsic callee
  || is_minting_boundary_intrinsic callee
  || is_governance_boundary_intrinsic callee

let reserved_function_collision (name : identifier) =
  if is_signer_present name then
    Some
      (signer_present_function_collision,
       Printf.sprintf
         "FUNCTION name %S is reserved for the SIGNER_PRESENT intrinsic"
         name.spelling)
  else if is_has_signer name then
    Some
      (transaction_signed_by_function_collision,
       Printf.sprintf
         "FUNCTION name %S is reserved for the HAS_SIGNER intrinsic"
         name.spelling)
  else if is_validity_starts_at_or_after name then
    Some
      (validity_starts_at_or_after_function_collision,
       Printf.sprintf
       "FUNCTION name %S is reserved for the VALIDITY_STARTS_AT_OR_AFTER intrinsic"
         name.spelling)
  else if is_output_paid_to name then
    Some
      (output_paid_to_function_collision,
       Printf.sprintf "FUNCTION name %S is reserved for OUTPUT_PAID_TO"
         name.spelling)
  else if is_transaction_signed_by name then
    Some
      (transaction_signed_by_function_collision,
       Printf.sprintf "FUNCTION name %S is reserved for TRANSACTION_SIGNED_BY"
         name.spelling)
  else if is_transaction_redeemer_message name then
    Some
      (transaction_signed_by_function_collision,
       Printf.sprintf
         "FUNCTION name %S is reserved for TRANSACTION_REDEEMER_MESSAGE"
         name.spelling)
  else if is_transaction_authority_spent name then
    Some
      (transaction_signed_by_function_collision,
       Printf.sprintf
         "FUNCTION name %S is reserved for TRANSACTION_AUTHORITY_SPENT"
         name.spelling)
  else if is_transaction_mints_exactly_one name then
    Some
      (transaction_signed_by_function_collision,
       Printf.sprintf
         "FUNCTION name %S is reserved for TRANSACTION_MINTS_EXACTLY_ONE"
         name.spelling)
  else if is_transaction_validity_starts_at_or_after name then
    Some
      (transaction_validity_function_collision,
       Printf.sprintf
         "FUNCTION name %S is reserved for TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER"
         name.spelling)
  else if is_transaction_validity_starts_after name then
    Some
      (transaction_validity_function_collision,
       Printf.sprintf
         "FUNCTION name %S is reserved for TRANSACTION_VALIDITY_STARTS_AFTER"
         name.spelling)
  else if is_value_paid_to_at_least name then
    Some
      (output_paid_to_function_collision,
       Printf.sprintf "FUNCTION name %S is reserved for VALUE_PAID_TO_AT_LEAST"
         name.spelling)
  else if is_sha2_256_eq name then
    Some
      (output_paid_to_function_collision,
       Printf.sprintf "FUNCTION name %S is reserved for SHA2_256_EQ"
         name.spelling)
  else if is_outputs_pay_asset_at_least name then
    Some
      (output_paid_to_function_collision,
       Printf.sprintf
         "FUNCTION name %S is reserved for OUTPUTS_PAY_ASSET_AT_LEAST"
         name.spelling)
  else if is_inputs_pay_asset_at_least name then
    Some
      (output_paid_to_function_collision,
       Printf.sprintf
         "FUNCTION name %S is reserved for INPUTS_PAY_ASSET_AT_LEAST"
         name.spelling)
  else if is_mints_asset_at_least name then
    Some
      (output_paid_to_function_collision,
       Printf.sprintf "FUNCTION name %S is reserved for MINTS_ASSET_AT_LEAST"
         name.spelling)
  else if is_mints_asset_exactly name then
    Some
      (output_paid_to_function_collision,
       Printf.sprintf "FUNCTION name %S is reserved for MINTS_ASSET_EXACTLY"
         name.spelling)
  else if is_output_paid_any_asset name then
    Some
      (output_paid_to_function_collision,
       Printf.sprintf "FUNCTION name %S is reserved for OUTPUT_PAID_ANY_ASSET"
         name.spelling)
  else if is_continuation_datum_int_at_least name then
    Some
      (output_paid_to_function_collision,
       Printf.sprintf
         "FUNCTION name %S is reserved for CONTINUATION_DATUM_INT_AT_LEAST"
         name.spelling)
  else if is_continuation_datum_bytes_equal name then
    Some
      (output_paid_to_function_collision,
       Printf.sprintf
         "FUNCTION name %S is reserved for CONTINUATION_DATUM_BYTES_EQUAL"
         name.spelling)
  else if is_own_script_credential_eq name then
    Some
      (output_paid_to_function_collision,
       Printf.sprintf
         "FUNCTION name %S is reserved for OWN_SCRIPT_CREDENTIAL_EQ"
         name.spelling)
  else if is_outputs_pay_asset_at_least_own_script name then
    Some
      (output_paid_to_function_collision,
       Printf.sprintf
         "FUNCTION name %S is reserved for OUTPUTS_PAY_ASSET_AT_LEAST_TO_OWN_SCRIPT"
         name.spelling)
  else if is_output_paid_any_asset_own_script name then
    Some
      (output_paid_to_function_collision,
       Printf.sprintf
         "FUNCTION name %S is reserved for OUTPUT_PAID_ANY_ASSET_TO_OWN_SCRIPT"
         name.spelling)
  else if is_reward_credential_eq name then
    Some
      (output_paid_to_function_collision,
       Printf.sprintf
         "FUNCTION name %S is reserved for REWARD_CREDENTIAL_EQ"
         name.spelling)
  else if is_reward_pays_to_key name then
    Some
      (output_paid_to_function_collision,
       Printf.sprintf "FUNCTION name %S is reserved for REWARD_PAYS_TO_KEY"
         name.spelling)
  else if is_reward_withdrawn_present name then
    Some
      (output_paid_to_function_collision,
       Printf.sprintf
         "FUNCTION name %S is reserved for REWARD_WITHDRAWN_PRESENT"
         name.spelling)
  else if is_reward_withdrawn_at_least name then
    Some
      (output_paid_to_function_collision,
       Printf.sprintf
         "FUNCTION name %S is reserved for REWARD_WITHDRAWN_AT_LEAST"
         name.spelling)
  else if is_mints_own_asset_at_least name then
    Some
      (output_paid_to_function_collision,
       Printf.sprintf
         "FUNCTION name %S is reserved for MINTS_OWN_ASSET_AT_LEAST"
         name.spelling)
  else if is_mints_own_asset_present name then
    Some
      (output_paid_to_function_collision,
       Printf.sprintf
         "FUNCTION name %S is reserved for MINTS_OWN_ASSET_PRESENT"
         name.spelling)
  else if is_mints_own_assets_exactly name then
    Some
      (output_paid_to_function_collision,
       Printf.sprintf
         "FUNCTION name %S is reserved for MINTS_OWN_ASSETS_EXACTLY"
         name.spelling)
  else if is_cert_at_index name then
    Some
      (output_paid_to_function_collision,
       Printf.sprintf "FUNCTION name %S is reserved for CERT_AT_INDEX"
         name.spelling)
  else if is_cert_credential_is name then
    Some
      (output_paid_to_function_collision,
       Printf.sprintf "FUNCTION name %S is reserved for CERT_CREDENTIAL_IS"
         name.spelling)
  else if is_voter_is_committee name then
    Some
      (output_paid_to_function_collision,
       Printf.sprintf "FUNCTION name %S is reserved for VOTER_IS_COMMITTEE"
         name.spelling)
  else if is_voter_is_drep name then
    Some
      (output_paid_to_function_collision,
       Printf.sprintf "FUNCTION name %S is reserved for VOTER_IS_DREP"
         name.spelling)
  else if is_voter_is_stake_pool name then
    Some
      (output_paid_to_function_collision,
       Printf.sprintf "FUNCTION name %S is reserved for VOTER_IS_STAKE_POOL"
         name.spelling)
  else if is_voter_credential_is name then
    Some
      (output_paid_to_function_collision,
       Printf.sprintf "FUNCTION name %S is reserved for VOTER_CREDENTIAL_IS"
         name.spelling)
  else if is_proposal_deposit_at_least name then
    Some
      (output_paid_to_function_collision,
       Printf.sprintf
         "FUNCTION name %S is reserved for PROPOSAL_DEPOSIT_AT_LEAST"
         name.spelling)
  else if is_proposal_action_is name then
    Some
      (output_paid_to_function_collision,
       Printf.sprintf "FUNCTION name %S is reserved for PROPOSAL_ACTION_IS"
         name.spelling)
  else None

let is_signer_list_type = function
  | Core.List (_, Core.PaymentKeyHash, _) -> true
  | _ -> false

(* FAM-2 (lane 89): decode a 56-hex string literal into its 28
   PaymentKeyHash bytes. Constructor-only: the PaymentKeyHash("...")
   constructor is the one key-hash slot that takes a string, so only it
   calls this decoder (with the constructor code). Every other key-hash
   slot refuses a plain string first (see [refuse_plain_string_key]).
   Reuses the shared line-DSL decoder (same 56-hex rule as the CLI route). *)
let keyhash_literal ?(code = signer_present_signer_type)
    (source : Syntax_ast.expr) =
  match source.node with
  | String hex when String.length hex <> 56 ->
      Some
        (error_at source.span code
           (Printf.sprintf
              "PaymentKeyHash(\"...\") takes exactly 56 hexadecimal \
               characters (28 bytes); %d characters given"
              (String.length hex)))
  | String hex -> (
      match Cabol_backend.Residual_line_dsl.decode_hex hex with
      | Some bytes when Bytes.length bytes = 28 ->
          Some
            (Ok
               { Core.node = Core.Keyhash bytes; typ = Core.PaymentKeyHash;
                 span = source.span })
      | _ ->
          Some
            (error_at source.span code
               "PaymentKeyHash(\"...\") must contain only hexadecimal \
                characters"))
  | _ -> None

(* FAM-2 (lane 89): a plain string is not a key. Key-hash slots take
   PaymentKeyHash("...") or a declared key of type PaymentKeyHash; a
   quoted string in any other key-hash slot is a located refusal naming
   both spellings. Any non-string falls through to the normal check path
   (declared keys of type PaymentKeyHash still validate). *)
let refuse_plain_string_key ~intrinsic (source : Syntax_ast.expr) =
  match source.node with
  | String _ ->
      Some
        { code = plain_string_key_slot;
          message =
            Printf.sprintf
              "%s expects a key hash: write PaymentKeyHash(\"<56 hex>\") \
               with 56 hexadecimal characters (28 bytes), or name a \
               declared key of type PaymentKeyHash — a plain string is \
               not a key" intrinsic;
          span = source.span }
  | _ -> None

(* Quoted ByteString payload: the characters themselves, not hex. Used for
   SHA2_256_EQ's preimage (the expected redeemer secret). *)
let bytestring_literal (source : Syntax_ast.expr) =
  match source.node with
  | String value ->
      Some
        (Ok
           { Core.node = Core.Bytes_literal (Bytes.of_string value);
             typ = Core.ByteString; span = source.span })
  | _ -> None

(* SHA2_256_EQ digest: a quoted 64-hex string of the 32-byte sha256 digest.
   Odd length, wrong length, and non-hex fail-close here so a structural
   hashlock cannot fall through as a raw ASCII ByteString. *)
let sha2_digest_literal (source : Syntax_ast.expr) =
  match source.node with
  | String hex when String.length hex mod 2 <> 0 ->
      Some
        (error_at source.span sha2_256_eq_digest_type
           (Printf.sprintf
              "SHA2_256_EQ digest hex has odd length (%d characters); a sha256 \
               digest is 64 hexadecimal characters (32 bytes)"
              (String.length hex)))
  | String hex when String.length hex <> 64 ->
      Some
        (error_at source.span sha2_256_eq_digest_type
           (Printf.sprintf
              "SHA2_256_EQ digest must be a quoted string of exactly 64 \
               hexadecimal characters (32 bytes); %d characters given"
              (String.length hex)))
  | String hex -> (
      match Cabol_backend.Residual_line_dsl.decode_hex hex with
      | Some bytes when Bytes.length bytes = 32 ->
          Some
            (Ok
               { Core.node = Core.Bytes_literal bytes;
                 typ = Core.ByteString; span = source.span })
      | _ ->
          Some
            (error_at source.span sha2_256_eq_digest_type
               "SHA2_256_EQ digest must contain only hexadecimal characters"))
  | _ -> None

(* A PosixTime deadline stated as an integer literal (posix-ms). *)
let time_literal (source : Syntax_ast.expr) =
  match source.node with
  | Integer ms ->
      Some
        (Ok
           { Core.node = Core.Time ms; typ = Core.PosixTime; span = source.span })
  | _ -> None

type check_expr = Syntax_ast.expr -> (Core.expr, error) result

let check_signer_present (check : check_expr) (source : Syntax_ast.expr)
    (arguments : Syntax_ast.expr list) =
  match arguments with
  | [ signers_source; signer_source ] ->
      (match check signers_source with
       | Error error -> Error error
       | Ok (signers : Core.expr) when not (is_signer_list_type signers.Core.typ) ->
           error_at signers_source.span signer_present_list_type
             "SIGNER_PRESENT first argument must be a declared LIST OF PaymentKeyHash"
       | Ok signers ->
           (match refuse_plain_string_key ~intrinsic:"SIGNER_PRESENT" signer_source with
            | Some error -> Error error
            | None -> (
                match check signer_source with
                | Error error -> Error error
                | Ok (signer : Core.expr) when signer.Core.typ <> Core.PaymentKeyHash ->
                    error_at signer_source.span signer_present_signer_type
                      "SIGNER_PRESENT second argument must be PaymentKeyHash"
                | Ok signer ->
                    Ok
                      ({ Core.node = Core.Signer_present { signers; signer };
                         typ = Core.Boolean; span = source.span } : Core.expr))))
  | _ ->
      error_at source.span signer_present_arity
        (Printf.sprintf "SIGNER_PRESENT expects exactly 2 arguments, got %d"
           (List.length arguments))

let check_validity_starts_at_or_after (check : check_expr)
    (source : Syntax_ast.expr) (arguments : Syntax_ast.expr list) =
  match arguments with
  | [ lower_source; deadline_source ] ->
      (match check lower_source with
       | Error error -> Error error
       | Ok (lower : Core.expr) when lower.Core.typ <> Core.PosixTime ->
           error_at lower_source.span validity_starts_at_or_after_lower_type
             "VALIDITY_STARTS_AT_OR_AFTER first argument must be PosixTime"
       | Ok lower -> (
           match time_literal deadline_source with
           | Some (Ok deadline) ->
               Ok
                 { Core.node =
                     Core.Validity_starts_at_or_after { validity_lower = lower;
                                                        deadline };
                   typ = Core.Boolean; span = source.span }
           | Some (Error error) -> Error error
           | None -> (
               match check deadline_source with
               | Error error -> Error error
               | Ok (deadline : Core.expr)
                 when deadline.Core.typ <> Core.PosixTime ->
                   error_at deadline_source.span
                     validity_starts_at_or_after_deadline_type
                     "VALIDITY_STARTS_AT_OR_AFTER second argument must be PosixTime"
               | Ok deadline ->
                   Ok
                     ({ Core.node =
                          Core.Validity_starts_at_or_after
                            { validity_lower = lower; deadline };
                        typ = Core.Boolean; span = source.span } : Core.expr))))
  | _ ->
      error_at source.span validity_starts_at_or_after_arity
        (Printf.sprintf
           "VALIDITY_STARTS_AT_OR_AFTER expects exactly 2 arguments, got %d"
           (List.length arguments))

(* Lane V-A typed value predicates. Operand law (WO-VA constraint 3):
   arguments are datum-field reads, sanctioned Ctx projections, or integer
   literals. Today's sanctioned Ctx projections expose no value surface, and
   house law (ABA-16/FAM-2) leaves constant-literal spellings open, so
   policy/name must be ByteString datum-field reads — no literal spelling is
   invented here. Beneficiary follows the SIGNER_PRESENT precedent (a
   PaymentKeyHash("56-hex") constructor decodes at the PaymentKeyHash
   position); bounds follow the
   VALIDITY deadline precedent (an integer literal is a PosixTime/Integer at
   its operand position). Wrong types reject with located diagnostics. *)

let check_beneficiary_operand check ~intrinsic ~(type_code : string)
    (source : Syntax_ast.expr) =
  match refuse_plain_string_key ~intrinsic source with
  | Some error -> Error error
  | None -> (
      match check source with
      | Error error -> Error error
      | Ok checked when checked.Core.typ <> Core.PaymentKeyHash ->
          error_at source.span type_code
            (Printf.sprintf "%s beneficiary must be PaymentKeyHash" intrinsic)
      | Ok checked -> Ok checked)

let check_bytestring_operand check ~intrinsic ~(type_code : string)
    ~width_rule:(field, rule) (source : Syntax_ast.expr) =
  let refuse () =
    error_at source.span type_code
      (Printf.sprintf
         "%s argument must be a ByteString datum field (policy and token \
          names carry no literal spelling on this surface)" intrinsic)
  in
  match source.node with
  | String _ -> refuse ()
  | _ -> (
      match check source with
      | Error error -> Error error
      | Ok checked when checked.Core.typ <> Core.ByteString -> refuse ()
      | Ok checked -> (
          (* Lane 99 r26 (ADDENDUM 12(1)): a policy or token-name operand
             that resolves to compile-time-known bytes of a width the
             ledger field can never have is a dead check. Ledger reads
             resolve to [None] and pass through unchanged. *)
          match known_bytes_length checked with
          | Some bytes when width_rule_violated rule bytes ->
              error_at source.span width_slot_code
                (width_rule_message field rule bytes)
          | _ -> Ok checked))

let check_integer_bound_operand check ~intrinsic ~(type_code : string)
    (source : Syntax_ast.expr) =
  (* A negative literal bound would make a `>=` predicate trivially true on
     the absent-asset zero (fail-open); reject it the way the enrolled paid
     leg rejects a negative minimum. A bound read from a datum field cannot
     be judged statically; the lowering installs the same non-negative
     runtime guard the enrolled leg uses. *)
  match source.node with
  | Integer value when Z.sign value < 0 ->
      error_at source.span value_bound_negative
        (Printf.sprintf
           "%s bound must be a non-negative integer; negative bounds are \
            trivially true and rejected" intrinsic)
  | Integer _ ->
      check source (* an Integer literal checks to Core.Integer already *)
  | _ -> (
      match check source with
      | Error error -> Error error
      | Ok checked when checked.Core.typ <> Core.Integer ->
          error_at source.span type_code
            (Printf.sprintf "%s bound must be Integer" intrinsic)
      | Ok checked -> Ok checked)

let check_outputs_pay_asset_at_least (check : check_expr)
    (source : Syntax_ast.expr) (arguments : Syntax_ast.expr list) =
  let intrinsic = "OUTPUTS_PAY_ASSET_AT_LEAST" in
  match arguments with
  | [ beneficiary_source; policy_source; name_source; bound_source ] ->
      let* beneficiary =
        check_beneficiary_operand check ~intrinsic
          ~type_code:outputs_pay_asset_at_least_beneficiary_type
          beneficiary_source
      in
      let* policy =
        check_bytestring_operand check ~intrinsic
          ~width_rule:("policy", Exactly 28)
          ~type_code:outputs_pay_asset_at_least_policy_type
          policy_source
      in
      let* name =
        check_bytestring_operand check ~intrinsic
          ~width_rule:("token name", At_most 32)
          ~type_code:outputs_pay_asset_at_least_name_type name_source
      in
      let* bound =
        check_integer_bound_operand check ~intrinsic
          ~type_code:outputs_pay_asset_at_least_bound_type bound_source
      in
      Ok
        ({ Core.node =
             Core.Outputs_pay_asset_at_least { beneficiary; policy; name; bound };
           typ = Core.Boolean; span = source.span }
        : Core.expr)
  | _ ->
      error_at source.span outputs_pay_asset_at_least_arity
        (Printf.sprintf
           "%s expects exactly 4 arguments (beneficiary, policy, name, \
            bound), got %d" intrinsic (List.length arguments))

let check_inputs_pay_asset_at_least (check : check_expr)
    (source : Syntax_ast.expr) (arguments : Syntax_ast.expr list) =
  let intrinsic = "INPUTS_PAY_ASSET_AT_LEAST" in
  match arguments with
  | [ policy_source; name_source; bound_source ] ->
      let* policy =
        check_bytestring_operand check ~intrinsic
          ~width_rule:("policy", Exactly 28)
          ~type_code:inputs_pay_asset_at_least_policy_type policy_source
      in
      let* name =
        check_bytestring_operand check ~intrinsic
          ~width_rule:("token name", At_most 32)
          ~type_code:inputs_pay_asset_at_least_name_type name_source
      in
      let* bound =
        check_integer_bound_operand check ~intrinsic
          ~type_code:inputs_pay_asset_at_least_bound_type bound_source
      in
      Ok
        ({ Core.node = Core.Inputs_pay_asset_at_least { policy; name; bound };
           typ = Core.Boolean; span = source.span }
        : Core.expr)
  | _ ->
      error_at source.span inputs_pay_asset_at_least_arity
        (Printf.sprintf
           "%s expects exactly 3 arguments (policy, name, bound), got %d"
           intrinsic (List.length arguments))

(* The exact-quantity operand: an integer literal or an Integer datum
   field, ANY sign — an exact -1 is the burn census (R4MV); the
   at-least family's negative-bound rejection (trivially-true guard)
   does not apply to an equality target. *)
let check_integer_quantity_operand check ~intrinsic ~(type_code : string)
    (source : Syntax_ast.expr) =
  match source.node with
  | Integer _ -> check source
  | _ -> (
      match check source with
      | Error error -> Error error
      | Ok checked when checked.Core.typ <> Core.Integer ->
          error_at source.span type_code
            (Printf.sprintf "%s quantity must be Integer" intrinsic)
      | Ok checked -> Ok checked)

let check_mints_asset_exactly (check : check_expr) (source : Syntax_ast.expr)
    (arguments : Syntax_ast.expr list) =
  let intrinsic = "MINTS_ASSET_EXACTLY" in
  match arguments with
  | [ policy_source; name_source; quantity_source ] ->
      let* policy =
        check_bytestring_operand check ~intrinsic
          ~width_rule:("policy", Exactly 28)
          ~type_code:mints_asset_exactly_policy_type policy_source
      in
      let* name =
        check_bytestring_operand check ~intrinsic
          ~width_rule:("token name", At_most 32)
          ~type_code:mints_asset_exactly_name_type name_source
      in
      let* quantity =
        check_integer_quantity_operand check ~intrinsic
          ~type_code:mints_asset_exactly_quantity_type quantity_source
      in
      Ok
        ({ Core.node = Core.Mints_asset_exactly { policy; name; quantity };
           typ = Core.Boolean; span = source.span }
        : Core.expr)
  | _ ->
      error_at source.span mints_asset_exactly_arity
        (Printf.sprintf
           "%s expects exactly 3 arguments (policy, name, quantity), got %d"
           intrinsic (List.length arguments))

let check_mints_asset_at_least (check : check_expr) (source : Syntax_ast.expr)
    (arguments : Syntax_ast.expr list) =
  let intrinsic = "MINTS_ASSET_AT_LEAST" in
  match arguments with
  | [ policy_source; name_source; bound_source ] ->
      let* policy =
        check_bytestring_operand check ~intrinsic
          ~width_rule:("policy", Exactly 28)
          ~type_code:mints_asset_at_least_policy_type policy_source
      in
      let* name =
        check_bytestring_operand check ~intrinsic
          ~width_rule:("token name", At_most 32)
          ~type_code:mints_asset_at_least_name_type name_source
      in
      let* bound =
        check_integer_bound_operand check ~intrinsic
          ~type_code:mints_asset_at_least_bound_type bound_source
      in
      Ok
        ({ Core.node = Core.Mints_asset_at_least { policy; name; bound };
           typ = Core.Boolean; span = source.span }
        : Core.expr)
  | _ ->
      error_at source.span mints_asset_at_least_arity
        (Printf.sprintf
           "%s expects exactly 3 arguments (policy, name, bound), got %d"
           intrinsic (List.length arguments))

let check_output_paid_any_asset (check : check_expr)
    (source : Syntax_ast.expr) (arguments : Syntax_ast.expr list) =
  let intrinsic = "OUTPUT_PAID_ANY_ASSET" in
  match arguments with
  | [ beneficiary_source; policy_source; name_source ] ->
      let* beneficiary =
        check_beneficiary_operand check ~intrinsic
          ~type_code:output_paid_any_asset_beneficiary_type beneficiary_source
      in
      let* policy =
        check_bytestring_operand check ~intrinsic
          ~width_rule:("policy", Exactly 28)
          ~type_code:output_paid_any_asset_policy_type policy_source
      in
      let* name =
        check_bytestring_operand check ~intrinsic
          ~width_rule:("token name", At_most 32)
          ~type_code:output_paid_any_asset_name_type name_source
      in
      Ok
        ({ Core.node = Core.Output_paid_any_asset { beneficiary; policy; name };
           typ = Core.Boolean; span = source.span }
        : Core.expr)
  | _ ->
      error_at source.span output_paid_any_asset_arity
        (Printf.sprintf
           "%s expects exactly 3 arguments (beneficiary, policy, name), got %d"
           intrinsic (List.length arguments))

(* Gap-closure 2026-10-03 lane D-A: output-datum / continuation reads.
   Typed predicate builtins in REQUIRE position over the transaction outputs'
   inline datums (WO-D-A constraint 2, the escrow-ladder vesting pattern).
   The continuation datum's shape is declared inline — (Tag, Arity) Constr
   shape and a positional Field index — because the shared datum-module
   library (src/family_datums/, lane D-S) has not landed at dispatch; the
   field type is declared by the builtin variant (int-at-least reads an
   Integer field; bytes-equal reads a byte-typed field).
   Operand law, following the lane V-A precedent:
   - Party follows the beneficiary precedent (a PaymentKeyHash("56-hex")
     constructor decodes at the PaymentKeyHash position; otherwise a
     PaymentKeyHash expression — on this surface, a decoded own-datum
     field read).
   - Tag/Arity/Field are non-negative integer literals (Field < Arity is
     enforced here — a statically-out-of-range field read is a located
     compile error, never a runtime surprise).
   - Bound follows the value-predicate bound precedent (a non-negative
     integer literal, or an Integer/PosixTime live own-datum field read; a
     negative literal is trivially true and rejected).
   - The bytes-equal expected operand carries no literal spelling (ABA-16 /
     FAM-2): it must be a byte-typed live own-datum field read. *)

let nonnegative_shape_operand ~intrinsic ~(code : string)
    (source : Syntax_ast.expr) =
  match source.node with
  | Integer value when not (Z.fits_int value) ->
      error_at source.span code
        (Printf.sprintf
           "%s shape operand is outside the supported integer range" intrinsic)
  | Integer value when Z.sign value < 0 ->
      error_at source.span code
        (Printf.sprintf "%s shape operand must be non-negative" intrinsic)
  | Integer value -> Ok (Z.to_int value)
  | _ ->
      error_at source.span code
        (Printf.sprintf
           "%s shape operand must be a non-negative integer literal"
           intrinsic)

let check_continuation_shape ~intrinsic (tag_source : Syntax_ast.expr)
    (arity_source : Syntax_ast.expr) (field_source : Syntax_ast.expr) =
  (* The tag stays a Z.t for the checked node (the backend narrows it with
     the same fits_int rule at lowering); arity/field narrow here so the
     static field-range check is exact. *)
  let* tag = nonnegative_shape_operand ~intrinsic
      ~code:continuation_datum_tag_operand tag_source in
  let* arity = nonnegative_shape_operand ~intrinsic
      ~code:continuation_datum_arity_operand arity_source in
  let* field = nonnegative_shape_operand ~intrinsic
      ~code:continuation_datum_field_operand field_source in
  if field >= arity then
    error_at field_source.span continuation_datum_field_range
      (Printf.sprintf
         "%s field index %d is outside the declared datum arity %d"
         intrinsic field arity)
  else Ok (Z.of_int tag, arity, field)

let check_continuation_bound_operand check ~intrinsic
    (source : Syntax_ast.expr) =
  match source.node with
  | Integer value when Z.sign value < 0 ->
      error_at source.span continuation_datum_bound_negative
        (Printf.sprintf
           "%s bound must be a non-negative integer; negative bounds are \
            trivially true and rejected" intrinsic)
  | Integer _ -> check source
  | _ -> (
      match check source with
      | Error error -> Error error
      | Ok checked
        when checked.Core.typ = Core.Integer || checked.Core.typ = Core.PosixTime
        -> Ok checked
      | Ok _ ->
          error_at source.span continuation_datum_bound_type
            (Printf.sprintf "%s bound must be Integer or PosixTime" intrinsic))

let check_continuation_own_operand check ~intrinsic (source : Syntax_ast.expr) =
  let refuse () =
    error_at source.span continuation_datum_own_type
      (Printf.sprintf
         "%s expected operand must be a byte-typed datum field read \
          (PaymentKeyHash, TxId, or ByteString); byte literals carry no \
          spelling on this surface" intrinsic)
  in
  match source.node with
  | String _ -> refuse ()
  | _ -> (
      match check source with
      | Error error -> Error error
      | Ok checked
        when checked.Core.typ = Core.PaymentKeyHash
             || checked.Core.typ = Core.TxId
             || checked.Core.typ = Core.ByteString -> Ok checked
      | Ok _ -> refuse ())

let check_continuation_datum_int_at_least (check : check_expr)
    (source : Syntax_ast.expr) (arguments : Syntax_ast.expr list) =
  let intrinsic = "CONTINUATION_DATUM_INT_AT_LEAST" in
  match arguments with
  | [ party_source; tag_source; arity_source; field_source; bound_source ] ->
      let* party =
        check_beneficiary_operand check ~intrinsic
          ~type_code:continuation_datum_party_type party_source
      in
      let* tag, arity, field =
        check_continuation_shape ~intrinsic tag_source arity_source
          field_source
      in
      let* bound =
        check_continuation_bound_operand check ~intrinsic bound_source
      in
      Ok
        ({ Core.node =
             Core.Continuation_datum_int_at_least
               { party; tag; arity; field; bound };
           typ = Core.Boolean; span = source.span }
        : Core.expr)
  | _ ->
      error_at source.span continuation_datum_int_at_least_arity
        (Printf.sprintf
           "%s expects exactly 5 arguments (party, tag, arity, field, bound), \
            got %d" intrinsic (List.length arguments))

let check_continuation_datum_bytes_equal (check : check_expr)
    (source : Syntax_ast.expr) (arguments : Syntax_ast.expr list) =
  let intrinsic = "CONTINUATION_DATUM_BYTES_EQUAL" in
  match arguments with
  | [ party_source; tag_source; arity_source; field_source; own_source ] ->
      let* party =
        check_beneficiary_operand check ~intrinsic
          ~type_code:continuation_datum_party_type party_source
      in
      let* tag, arity, field =
        check_continuation_shape ~intrinsic tag_source arity_source
          field_source
      in
      let* own = check_continuation_own_operand check ~intrinsic own_source in
      Ok
        ({ Core.node =
             Core.Continuation_datum_bytes_equal
               { party; tag; arity; field; own };
           typ = Core.Boolean; span = source.span }
        : Core.expr)
  | _ ->
      error_at source.span continuation_datum_bytes_equal_arity
        (Printf.sprintf
           "%s expects exactly 5 arguments (party, tag, arity, field, \
            expected), got %d" intrinsic (List.length arguments))

(* Lane I-A own-script identity + credential equality. Own identity comes
   from the transaction context only — never a literal, never a label hash
   (FAM-2 family law) — so the surface has no credential-literal spelling and
   the equality operand must be a Credential-typed datum field read
   (ABA-09). The own-script value probes take the same policy/name/bound
   operands as their lane V-A pubkey-keyed twins; only the beneficiary
   position differs (fixed to the running script's own script credential). *)

let check_credential_operand check ~intrinsic ~(type_code : string)
    (source : Syntax_ast.expr) =
  let refuse () =
    error_at source.span type_code
      (Printf.sprintf
         "%s argument must be a Credential datum field (credentials carry no \
          literal spelling on this surface; identity comes from the \
          transaction context only)"
         intrinsic)
  in
  match source.node with
  | String _ -> refuse ()
  | _ -> (
      match check source with
      | Error error -> Error error
      | Ok checked when checked.Core.typ <> Core.Credential -> refuse ()
      | Ok checked -> Ok checked)

let check_own_script_credential_eq (check : check_expr)
    (source : Syntax_ast.expr) (arguments : Syntax_ast.expr list) =
  let intrinsic = "OWN_SCRIPT_CREDENTIAL_EQ" in
  match arguments with
  | [ credential_source ] ->
      let* credential =
        check_credential_operand check ~intrinsic
          ~type_code:own_script_credential_eq_type credential_source
      in
      Ok
        ({ Core.node = Core.Own_script_credential_eq { credential };
           typ = Core.Boolean; span = source.span }
        : Core.expr)
  | _ ->
      error_at source.span own_script_credential_eq_arity
        (Printf.sprintf
           "%s expects exactly 1 argument (a Credential datum field), got %d"
           intrinsic (List.length arguments))

let check_outputs_pay_asset_at_least_own_script (check : check_expr)
    (source : Syntax_ast.expr) (arguments : Syntax_ast.expr list) =
  let intrinsic = "OUTPUTS_PAY_ASSET_AT_LEAST_TO_OWN_SCRIPT" in
  match arguments with
  | [ policy_source; name_source; bound_source ] ->
      let* policy =
        check_bytestring_operand check ~intrinsic
          ~width_rule:("policy", Exactly 28)
          ~type_code:outputs_pay_asset_at_least_policy_type policy_source
      in
      let* name =
        check_bytestring_operand check ~intrinsic
          ~width_rule:("token name", At_most 32)
          ~type_code:outputs_pay_asset_at_least_name_type name_source
      in
      let* bound =
        check_integer_bound_operand check ~intrinsic
          ~type_code:outputs_pay_asset_at_least_bound_type bound_source
      in
      Ok
        ({ Core.node =
             Core.Outputs_pay_asset_at_least_own_script { policy; name; bound };
           typ = Core.Boolean; span = source.span }
        : Core.expr)
  | _ ->
      error_at source.span outputs_pay_asset_at_least_own_script_arity
        (Printf.sprintf
           "%s expects exactly 3 arguments (policy, name, bound), got %d"
           intrinsic (List.length arguments))

let check_output_paid_any_asset_own_script (check : check_expr)
    (source : Syntax_ast.expr) (arguments : Syntax_ast.expr list) =
  let intrinsic = "OUTPUT_PAID_ANY_ASSET_TO_OWN_SCRIPT" in
  match arguments with
  | [ policy_source; name_source ] ->
      let* policy =
        check_bytestring_operand check ~intrinsic
          ~width_rule:("policy", Exactly 28)
          ~type_code:output_paid_any_asset_policy_type policy_source
      in
      let* name =
        check_bytestring_operand check ~intrinsic
          ~width_rule:("token name", At_most 32)
          ~type_code:output_paid_any_asset_name_type name_source
      in
      Ok
        ({ Core.node = Core.Output_paid_any_asset_own_script { policy; name };
           typ = Core.Boolean; span = source.span }
        : Core.expr)
  | _ ->
      error_at source.span output_paid_any_asset_own_script_arity
        (Printf.sprintf
           "%s expects exactly 2 arguments (policy, name), got %d" intrinsic
           (List.length arguments))

(* Gap-closure 2026-10-03 lane X-R: the rewarding boundary (WO-XR-adabasic).
   The policy view is the credential being rewarded — ScriptInfo's Rewarding
   payload, read from the transaction context only (FAM-2). The equality and
   key-probe operands are typed datum field reads: a Credential datum field
   for REWARD_CREDENTIAL_EQ (lane I-A's credential law), a PaymentKeyHash
   datum field or PaymentKeyHash("56-hex") constructor for REWARD_PAYS_TO_KEY
   (the V-A beneficiary law). The withdrawals probes carry the value predicates' bound law
   (non-negative literal, Integer datum field with the runtime guard). The
   forms are purpose-agnostic at check (typed correctly they check); they
   lower only in the rewarding route, and any other route refuses them with
   its own located diagnostic — the same posture as the lane V-A/I-A forms
   outside their route. *)

let check_reward_credential_eq (check : check_expr)
    (source : Syntax_ast.expr) (arguments : Syntax_ast.expr list) =
  let intrinsic = "REWARD_CREDENTIAL_EQ" in
  match arguments with
  | [ credential_source ] ->
      let* credential =
        check_credential_operand check ~intrinsic
          ~type_code:reward_credential_eq_type credential_source
      in
      Ok
        ({ Core.node = Core.Reward_credential_eq { credential };
           typ = Core.Boolean; span = source.span }
        : Core.expr)
  | _ ->
      error_at source.span reward_credential_eq_arity
        (Printf.sprintf
           "%s expects exactly 1 argument (a Credential datum field), got %d"
           intrinsic (List.length arguments))

let check_reward_pays_to_key (check : check_expr)
    (source : Syntax_ast.expr) (arguments : Syntax_ast.expr list) =
  let intrinsic = "REWARD_PAYS_TO_KEY" in
  match arguments with
  | [ key_source ] ->
      let* key =
        check_beneficiary_operand check ~intrinsic
          ~type_code:reward_pays_to_key_type key_source
      in
      Ok
        ({ Core.node = Core.Reward_pays_to_key { key };
           typ = Core.Boolean; span = source.span }
        : Core.expr)
  | _ ->
      error_at source.span reward_pays_to_key_arity
        (Printf.sprintf
           "%s expects exactly 1 argument (a PaymentKeyHash datum field or a \
            PaymentKeyHash(\"56-hex\") constructor), got %d"
           intrinsic (List.length arguments))

let check_reward_withdrawn_present (_check : check_expr)
    (source : Syntax_ast.expr) (arguments : Syntax_ast.expr list) =
  let intrinsic = "REWARD_WITHDRAWN_PRESENT" in
  match arguments with
  | [] ->
      Ok
        ({ Core.node = Core.Reward_withdrawn_present; typ = Core.Boolean;
           span = source.span }
        : Core.expr)
  | _ ->
      error_at source.span reward_withdrawn_present_arity
        (Printf.sprintf "%s expects no arguments, got %d" intrinsic
           (List.length arguments))

let check_reward_withdrawn_at_least (check : check_expr)
    (source : Syntax_ast.expr) (arguments : Syntax_ast.expr list) =
  let intrinsic = "REWARD_WITHDRAWN_AT_LEAST" in
  match arguments with
  | [ bound_source ] ->
      let* bound =
        check_integer_bound_operand check ~intrinsic
          ~type_code:reward_withdrawn_bound_type bound_source
      in
      Ok
        ({ Core.node = Core.Reward_withdrawn_at_least { bound };
           typ = Core.Boolean; span = source.span }
        : Core.expr)
  | _ ->
      error_at source.span reward_withdrawn_at_least_arity
        (Printf.sprintf "%s expects exactly 1 argument (a bound), got %d"
           intrinsic (List.length arguments))

(* Residual-closure 2026-10-05 stage R3 lane MA: the minting boundary. The
   policy view is the minted value (TxInfo.mint); the running policy's own
   identity is ScriptInfo's Minting payload (Constr 0 [CurrencySymbol]),
   read from the transaction context only (FAM-2) — so the legs carry no
   policy operand at all. The token-name operand is a ByteString payload
   field (the lane V-A name law: token names carry no literal spelling);
   the bound/count operands follow the value predicates' bound law
   (non-negative integer literal or an Integer payload field; a negative
   literal is ABAS-E2261). The forms are purpose-agnostic at check (typed
   correctly they check); they lower only in the minting route, and any
   other route refuses them with its own located diagnostic — the same
   posture as the lane V-A/I-A/X-R forms outside their routes. *)

let check_mints_own_asset_at_least (check : check_expr)
    (source : Syntax_ast.expr) (arguments : Syntax_ast.expr list) =
  let intrinsic = "MINTS_OWN_ASSET_AT_LEAST" in
  match arguments with
  | [ name_source; bound_source ] ->
      let* name =
        check_bytestring_operand check ~intrinsic ~type_code:mints_own_name_type
          ~width_rule:("token name", At_most 32)
          name_source
      in
      let* bound =
        check_integer_bound_operand check ~intrinsic
          ~type_code:mints_own_bound_type bound_source
      in
      Ok
        ({ Core.node = Core.Mints_own_asset_at_least { name; bound };
           typ = Core.Boolean; span = source.span }
        : Core.expr)
  | _ ->
      error_at source.span mints_own_asset_at_least_arity
        (Printf.sprintf
           "%s expects exactly 2 arguments (token name, bound), got %d"
           intrinsic (List.length arguments))

let check_mints_own_asset_present (check : check_expr)
    (source : Syntax_ast.expr) (arguments : Syntax_ast.expr list) =
  let intrinsic = "MINTS_OWN_ASSET_PRESENT" in
  match arguments with
  | [ name_source ] ->
      let* name =
        check_bytestring_operand check ~intrinsic ~type_code:mints_own_name_type
          ~width_rule:("token name", At_most 32)
          name_source
      in
      Ok
        ({ Core.node = Core.Mints_own_asset_present { name };
           typ = Core.Boolean; span = source.span }
        : Core.expr)
  | _ ->
      error_at source.span mints_own_asset_present_arity
        (Printf.sprintf "%s expects exactly 1 argument (a token name), got %d"
           intrinsic (List.length arguments))

let check_mints_own_assets_exactly (check : check_expr)
    (source : Syntax_ast.expr) (arguments : Syntax_ast.expr list) =
  let intrinsic = "MINTS_OWN_ASSETS_EXACTLY" in
  match arguments with
  | [ count_source ] ->
      let* count =
        check_integer_bound_operand check ~intrinsic
          ~type_code:mints_own_bound_type count_source
      in
      Ok
        ({ Core.node = Core.Mints_own_assets_exactly { count };
           typ = Core.Boolean; span = source.span }
        : Core.expr)
  | _ ->
      error_at source.span mints_own_assets_exactly_arity
        (Printf.sprintf "%s expects exactly 1 argument (a count), got %d"
           intrinsic (List.length arguments))

(* Residual-closure 2026-10-05 stage R3 wave 2 lane XA: the governance
   boundaries (certifying / voting / proposing). Each purpose's policy view
   is its ScriptInfo payload, read from the transaction context only (FAM-2)
   — no identity operand exists on any leg. The Credential operands follow
   lane I-A/X-R's ABAS-E2273 law, the index/deposit operands the bound law
   ABAS-E2257 (negative literals ABAS-E2261), and the PROPOSAL_ACTION_IS
   keyword one of the seven sanctioned Conway kind words (unknown words
   ABAS-E2299). The forms are purpose-agnostic at check (typed correctly
   they check); they lower only in the governance routes, and any other
   route refuses them with its own located diagnostic — the same posture as
   the lane V-A/I-A/X-R/MA forms outside their routes. *)

let check_cert_at_index (check : check_expr) (source : Syntax_ast.expr)
    (arguments : Syntax_ast.expr list) =
  let intrinsic = "CERT_AT_INDEX" in
  match arguments with
  | [ index_source ] ->
      let* index =
        check_integer_bound_operand check ~intrinsic
          ~type_code:governance_bound_type index_source
      in
      Ok
        ({ Core.node = Core.Cert_at_index { index }; typ = Core.Boolean;
           span = source.span }
        : Core.expr)
  | _ ->
      error_at source.span cert_at_index_arity
        (Printf.sprintf
           "%s expects exactly 1 argument (the certificate index), got %d"
           intrinsic (List.length arguments))

let check_cert_credential_is (check : check_expr) (source : Syntax_ast.expr)
    (arguments : Syntax_ast.expr list) =
  let intrinsic = "CERT_CREDENTIAL_IS" in
  match arguments with
  | [ credential_source ] ->
      let* credential =
        check_credential_operand check ~intrinsic
          ~type_code:governance_credential_type credential_source
      in
      Ok
        ({ Core.node = Core.Cert_credential_is { credential };
           typ = Core.Boolean; span = source.span }
        : Core.expr)
  | _ ->
      error_at source.span cert_credential_is_arity
        (Printf.sprintf
           "%s expects exactly 1 argument (a Credential datum field), got %d"
           intrinsic (List.length arguments))

let check_voter_role no_operand_name (source : Syntax_ast.expr)
    (arguments : Syntax_ast.expr list) make =
  match arguments with
  | [] ->
      Ok ({ Core.node = make (); typ = Core.Boolean; span = source.span }
          : Core.expr)
  | _ ->
      error_at source.span voter_is_role_arity
        (Printf.sprintf "%s expects no arguments, got %d" no_operand_name
           (List.length arguments))

let check_voter_credential_is (check : check_expr) (source : Syntax_ast.expr)
    (arguments : Syntax_ast.expr list) =
  let intrinsic = "VOTER_CREDENTIAL_IS" in
  match arguments with
  | [ credential_source ] ->
      let* credential =
        check_credential_operand check ~intrinsic
          ~type_code:governance_credential_type credential_source
      in
      Ok
        ({ Core.node = Core.Voter_credential_is { credential };
           typ = Core.Boolean; span = source.span }
        : Core.expr)
  | _ ->
      error_at source.span voter_credential_is_arity
        (Printf.sprintf
           "%s expects exactly 1 argument (a Credential datum field), got %d"
           intrinsic (List.length arguments))

let check_proposal_deposit_at_least (check : check_expr)
    (source : Syntax_ast.expr) (arguments : Syntax_ast.expr list) =
  let intrinsic = "PROPOSAL_DEPOSIT_AT_LEAST" in
  match arguments with
  | [ bound_source ] ->
      let* bound =
        check_integer_bound_operand check ~intrinsic
          ~type_code:governance_bound_type bound_source
      in
      Ok
        ({ Core.node = Core.Proposal_deposit_at_least { bound };
           typ = Core.Boolean; span = source.span }
        : Core.expr)
  | _ ->
      error_at source.span proposal_deposit_at_least_arity
        (Printf.sprintf
           "%s expects exactly 1 argument (a bound), got %d" intrinsic
           (List.length arguments))

let check_proposal_action_is (_check : check_expr) (source : Syntax_ast.expr)
    (arguments : Syntax_ast.expr list) =
  let intrinsic = "PROPOSAL_ACTION_IS" in
  let sanctioned =
    [ ("parameter_change", Core.Parameter_change);
      ("hard_fork_initiation", Core.Hard_fork_initiation);
      ("treasury_withdrawals", Core.Treasury_withdrawals);
      ("no_confidence", Core.No_confidence);
      ("update_committee", Core.Update_committee);
      ("new_constitution", Core.New_constitution);
      ("info", Core.Info_action) ]
  in
  let kind_word (argument : Syntax_ast.expr) =
    match argument.node with
    | Syntax_ast.Identifier word -> (
        let name = String.lowercase_ascii word.Syntax_ast.spelling in
        match List.assoc_opt name sanctioned with
        | Some kind -> Ok kind
        | None ->
            error_at argument.span proposal_action_kind_type
              (Printf.sprintf
                 "%s expects one of PARAMETER_CHANGE, HARD_FORK_INITIATION, \
                  TREASURY_WITHDRAWALS, NO_CONFIDENCE, UPDATE_COMMITTEE, \
                  NEW_CONSTITUTION, INFO; %S is not a sanctioned governance \
                  action kind" intrinsic word.Syntax_ast.spelling))
    | _ ->
        error_at argument.span proposal_action_kind_type
          (Printf.sprintf
             "%s expects a governance action kind word (PARAMETER_CHANGE, \
              HARD_FORK_INITIATION, TREASURY_WITHDRAWALS, NO_CONFIDENCE, \
              UPDATE_COMMITTEE, NEW_CONSTITUTION, INFO)" intrinsic)
  in
  match arguments with
  | [ kind_source ] ->
      let* kind = kind_word kind_source in
      Ok
        ({ Core.node = Core.Proposal_action_is { kind }; typ = Core.Boolean;
           span = source.span }
        : Core.expr)
  | _ ->
      error_at source.span proposal_action_is_arity
        (Printf.sprintf
           "%s expects exactly 1 argument (a governance action kind), got %d"
           intrinsic (List.length arguments))

(* Gap-closure 2026-10-03 lane T-A: the validity-end fence shape. The caller
   (Basic_check's ordering-comparison branch) has already checked both
   operands and found the LEFT one to be the Ctx.ValidityEnd projection; this
   pins the bound side. The bound is a PosixTime-typed operand, or an integer
   literal at the PosixTime position (the VALIDITY deadline precedent —
   posix-ms). Anything else is a located ABAS-E2277. Strictness is fixed by
   the source operator: < is strict, <= is non-strict. *)
let validity_end_fence (source : Syntax_ast.expr)
    ~(checked_right : Core.expr) ~strict =
  let fence bound =
    Ok
      ({ Core.node =
           (if strict then Core.Validity_ends_before { bound }
            else Core.Validity_ends_at_or_before { bound });
         typ = Core.Boolean; span = source.span }
        : Core.expr)
  in
  if checked_right.Core.typ = Core.PosixTime then fence checked_right
  else
    match checked_right.Core.node with
    | Core.Int ms ->
        fence
          { Core.node = Core.Time ms; typ = Core.PosixTime;
            span = checked_right.Core.span }
    | _ ->
        error_at checked_right.Core.span validity_end_bound_type
          (Printf.sprintf
             "the validity-end fence bound must be PosixTime (a datum field \
              read or a posix-ms integer literal), got %s"
             (Core.typ_name checked_right.Core.typ))

(* The mirrored spellings — [REQUIRE bound > Ctx.ValidityEnd] and its
   non-strict twin — are rejected with the sanctioned shape named, so the
   helper-pinned strictness (ABA-21) is visible at the error site. *)
let validity_end_mirrored (source : Syntax_ast.expr) =
  error_at source.span validity_end_fence_operator
    "the validity-end fence must read `REQUIRE Ctx.ValidityEnd < bound` (strict) or `REQUIRE Ctx.ValidityEnd <= bound` (valid through); the projection takes the left operand"

let check_call (check : check_expr) (source : Syntax_ast.expr)
    (callee : Syntax_ast.identifier) (arguments : Syntax_ast.expr list) =
  if is_signer_present callee then check_signer_present check source arguments
  else if is_has_signer callee then
    (* HAS_SIGNER(pkh) is the ScriptContext membership expression; REQUIRE
       HAS_SIGNER name remains scanner sugar for the same walk. *)
    match arguments with
    | [ signer_source ] ->
        (match refuse_plain_string_key ~intrinsic:"HAS_SIGNER" signer_source with
         | Some error -> Error error
         | None -> (
             match check signer_source with
             | Error error -> Error error
             | Ok signer when signer.Core.typ <> Core.PaymentKeyHash ->
                 error_at signer_source.span transaction_signed_by_type
                   "HAS_SIGNER expects a PaymentKeyHash"
             | Ok signer ->
                 Ok
                   ({ Core.node = Core.Transaction_signed_by { signer };
                      typ = Core.Boolean; span = source.span } : Core.expr)))
    | _ ->
        error_at source.span transaction_signed_by_arity
          "HAS_SIGNER expects exactly 1 argument"
  else if is_validity_starts_at_or_after callee then
    check_validity_starts_at_or_after check source arguments
  else if is_output_paid_to callee then
    match arguments with
    | [ output_source; beneficiary_source ] ->
        (match check output_source, check beneficiary_source with
         | Error error, _ | _, Error error -> Error error
         | Ok output, Ok beneficiary ->
             if output.Core.typ <> Core.TxOutput then
               error_at output_source.span output_paid_to_output_type
                 "OUTPUT_PAID_TO first argument must be TxOutput"
             else if beneficiary.Core.typ <> Core.PaymentKeyHash then
               error_at beneficiary_source.span output_paid_to_beneficiary_type
                 "OUTPUT_PAID_TO second argument must be PaymentKeyHash"
             else
               Ok
                 ({ Core.node = Core.Output_paid_to { output; beneficiary };
                    typ = Core.Boolean; span = source.span } : Core.expr))
    | _ ->
        error_at source.span output_paid_to_arity
          "OUTPUT_PAID_TO expects exactly 2 arguments"
  else if is_transaction_signed_by callee then
    match arguments with
    | [ signer_source ] ->
        (match refuse_plain_string_key ~intrinsic:"TRANSACTION_SIGNED_BY" signer_source with
         | Some error -> Error error
         | None -> (
             match check signer_source with
             | Error error -> Error error
             | Ok signer when signer.Core.typ <> Core.PaymentKeyHash ->
                 error_at signer_source.span transaction_signed_by_type
                   "TRANSACTION_SIGNED_BY expects a PaymentKeyHash"
             | Ok signer ->
                 Ok
                   ({ Core.node = Core.Transaction_signed_by { signer };
                      typ = Core.Boolean; span = source.span } : Core.expr)))
    | _ ->
        error_at source.span transaction_signed_by_arity
          "TRANSACTION_SIGNED_BY expects exactly 1 argument"
  else if is_transaction_redeemer_message callee then
    match arguments with
    | [ ({ Syntax_ast.node = String value; _ } as message_source) ] ->
        Ok
          ({ Core.node =
               Core.Transaction_redeemer_message
                 { message =
                     { Core.node = Core.Bytes_literal (Bytes.of_string value);
                       typ = Core.ByteString; span = message_source.span } };
             typ = Core.Boolean; span = source.span } : Core.expr)
    | [ message_source ] ->
        (match check message_source with
         | Error error -> Error error
         | Ok message when message.Core.typ <> Core.ByteString ->
             error_at message_source.span transaction_redeemer_message_type
               "TRANSACTION_REDEEMER_MESSAGE expects a ByteString"
         | Ok message ->
             Ok
               ({ Core.node = Core.Transaction_redeemer_message { message };
                  typ = Core.Boolean; span = source.span } : Core.expr))
    | _ ->
        error_at source.span transaction_redeemer_message_arity
          "TRANSACTION_REDEEMER_MESSAGE expects exactly 1 argument"
  else if is_transaction_authority_spent callee then
    match arguments with
    | [ tx_id_source; index_source ] -> (
        (* Lane 99 r18 (ADDENDUM 12(8)): a quoted literal in the
           authority/spent-ref txid slot. A 64-hex literal decodes to the
           32-byte TxId (origin (i)); any other quoted literal is the
           located ABAS-E2317 refusal. Non-literal sources keep the
           existing path below. *)
        let rec unwrap_string (source : Syntax_ast.expr) =
          match source.node with
          | String hex -> Some hex
          | Parenthesized inner -> unwrap_string inner
          | _ -> None
        in
        match unwrap_string tx_id_source with
        | Some hex -> (
            match check index_source with
            | Error error -> Error error
            | Ok index when index.Core.typ <> Core.Integer ->
                error_at index_source.span transaction_authority_spent_index_type
                  "TRANSACTION_AUTHORITY_SPENT second argument must be Integer"
            | Ok index -> (
                match Cabol_backend.Residual_line_dsl.decode_hex hex with
                | Some bytes when Bytes.length bytes = 32 ->
                    let tx_id =
                      { Core.node = Core.Bytes_literal bytes; typ = Core.TxId;
                        span = tx_id_source.span }
                    in
                    Ok
                      ({ Core.node =
                           Core.Transaction_authority_spent { tx_id; index };
                         typ = Core.Boolean; span = source.span } : Core.expr)
                | _ ->
                    error_at tx_id_source.span txid_slot_code
                      (txid_slot_literal_message hex)))
        | None -> (
            match check tx_id_source, check index_source with
            | Error error, _ | _, Error error -> Error error
            | Ok tx_id, Ok _index when tx_id.Core.typ <> Core.TxId ->
                error_at tx_id_source.span transaction_authority_spent_txid_type
                  "TRANSACTION_AUTHORITY_SPENT first argument must be TxId"
            | Ok _tx_id, Ok index when index.Core.typ <> Core.Integer ->
                error_at index_source.span
                  transaction_authority_spent_index_type
                  "TRANSACTION_AUTHORITY_SPENT second argument must be Integer"
            | Ok tx_id, Ok index ->
                Ok
                  ({ Core.node =
                       Core.Transaction_authority_spent { tx_id; index };
                     typ = Core.Boolean; span = source.span } : Core.expr)))
    | _ ->
        error_at source.span transaction_authority_spent_arity
          "TRANSACTION_AUTHORITY_SPENT expects exactly 2 arguments"
  else if is_transaction_mints_exactly_one callee then
    match arguments with
    | [] ->
        Ok
          ({ Core.node = Core.Transaction_mints_exactly_one;
             typ = Core.Boolean; span = source.span } : Core.expr)
    | _ ->
        error_at source.span transaction_mints_exactly_one_arity
          "TRANSACTION_MINTS_EXACTLY_ONE expects no arguments"
  else if is_value_paid_to_at_least callee then
    (* CONTEXT residual paid leg: bounded_value_paid_to_at_least_bound reads
       beneficiary and minimum from datum-bound variables — not OUTPUT_PAID_TO
       loops or Paid >= Minimum binary compares. *)
    match arguments with
    | [ beneficiary_source; minimum_source ] ->
        (match check beneficiary_source, check minimum_source with
         | Error error, _ | _, Error error -> Error error
         | Ok beneficiary, Ok minimum ->
             if beneficiary.Core.typ <> Core.PaymentKeyHash then
               error_at beneficiary_source.span output_paid_to_beneficiary_type
                 "VALUE_PAID_TO_AT_LEAST beneficiary must be PaymentKeyHash"
             else if
               minimum.Core.typ <> Core.Lovelace
               && minimum.Core.typ <> Core.Integer
             then
               error_at minimum_source.span output_paid_to_arity
                 "VALUE_PAID_TO_AT_LEAST minimum must be Lovelace or Integer"
             else (
               let literal =
                 match minimum.Core.node with
                 | Core.Int value -> Some value
                 | Core.Unary
                     (Core.Negate, { Core.node = Core.Int value; _ }) ->
                     Some (Z.neg value)
                 | Core.Unary
                     (Core.Positive, { Core.node = Core.Int value; _ }) ->
                     Some value
                 | _ -> None
               in
               match literal with
               | Some value
                 when Z.sign value < 0 || not (Z.fits_int value) ->
                   (* A negative literal minimum is trivially true and a
                      literal outside the host integer range cannot lower:
                      refuse both here so check never passes a program
                      compile refuses (R3-N3). Non-literal minimums keep
                      the runtime non-negative guard. *)
                   error_at minimum_source.span output_paid_to_minimum_range
                     "VALUE_PAID_TO_AT_LEAST minimum literal must be \
                      non-negative and fit the host integer range"
               | _ ->
                   Ok
                     ({ Core.node =
                          Core.Value_paid_to_at_least
                            { beneficiary; minimum };
                        typ = Core.Boolean; span = source.span } : Core.expr)))
    | _ ->
        error_at source.span output_paid_to_arity
          "VALUE_PAID_TO_AT_LEAST expects exactly 2 arguments"
  else if is_sha2_256_eq callee then
    match arguments with
    | [ preimage_source; digest_source ] ->
        let preimage =
          match bytestring_literal preimage_source with
          | Some result -> result
          | None -> check preimage_source
        in
        let digest =
          match sha2_digest_literal digest_source with
          | Some result -> result
          | None -> check digest_source
        in
        (match preimage, digest with
         | Error error, _ | _, Error error -> Error error
         | Ok preimage, Ok digest ->
             if preimage.Core.typ <> Core.ByteString then
               error_at preimage_source.span sha2_256_eq_preimage_type
                 "SHA2_256_EQ preimage must be ByteString"
             else if digest.Core.typ <> Core.ByteString then
               error_at digest_source.span sha2_256_eq_digest_type
                 "SHA2_256_EQ digest must be ByteString"
             else
               Ok
                 ({ Core.node = Core.Sha2_256_equals { preimage; digest };
                    typ = Core.Boolean; span = source.span } : Core.expr))
    | _ ->
        error_at source.span sha2_256_eq_arity
          "SHA2_256_EQ expects exactly 2 arguments"
  else if is_transaction_validity_starts_at_or_after callee then
    match arguments with
    | [ deadline_source ] -> (
        match time_literal deadline_source with
        | Some (Ok deadline) ->
            Ok
              ({ Core.node =
                   Core.Transaction_validity_starts_at_or_after { deadline };
                 typ = Core.Boolean; span = source.span } : Core.expr)
        | Some (Error error) -> Error error
        | None -> (
            match check deadline_source with
            | Error error -> Error error
            | Ok deadline when deadline.Core.typ <> Core.PosixTime ->
                error_at deadline_source.span transaction_validity_deadline_type
                  "TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER expects PosixTime"
            | Ok deadline ->
                Ok
                  ({ Core.node =
                       Core.Transaction_validity_starts_at_or_after { deadline };
                     typ = Core.Boolean; span = source.span } : Core.expr)))
    | _ ->
        error_at source.span transaction_validity_arity
          "TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER expects exactly 1 argument"
  else if is_transaction_validity_starts_after callee then
    match arguments with
    | [ deadline_source ] -> (
        match time_literal deadline_source with
        | Some (Ok deadline) ->
            Ok
              ({ Core.node = Core.Transaction_validity_starts_after { deadline };
                 typ = Core.Boolean; span = source.span } : Core.expr)
        | Some (Error error) -> Error error
        | None -> (
            match check deadline_source with
            | Error error -> Error error
            | Ok deadline when deadline.Core.typ <> Core.PosixTime ->
                error_at deadline_source.span transaction_validity_deadline_type
                  "TRANSACTION_VALIDITY_STARTS_AFTER expects PosixTime"
            | Ok deadline ->
                Ok
                  ({ Core.node =
                       Core.Transaction_validity_starts_after { deadline };
                     typ = Core.Boolean; span = source.span } : Core.expr)))
    | _ ->
        error_at source.span transaction_validity_arity
          "TRANSACTION_VALIDITY_STARTS_AFTER expects exactly 1 argument"
  else if is_outputs_pay_asset_at_least callee then
    check_outputs_pay_asset_at_least check source arguments
  else if is_inputs_pay_asset_at_least callee then
    check_inputs_pay_asset_at_least check source arguments
  else if is_mints_asset_at_least callee then
    check_mints_asset_at_least check source arguments
  else if is_mints_asset_exactly callee then
    check_mints_asset_exactly check source arguments
  else if is_output_paid_any_asset callee then
    check_output_paid_any_asset check source arguments
  else if is_continuation_datum_int_at_least callee then
    check_continuation_datum_int_at_least check source arguments
  else if is_continuation_datum_bytes_equal callee then
    check_continuation_datum_bytes_equal check source arguments
  else if is_own_script_credential_eq callee then
    check_own_script_credential_eq check source arguments
  else if is_outputs_pay_asset_at_least_own_script callee then
    check_outputs_pay_asset_at_least_own_script check source arguments
  else if is_output_paid_any_asset_own_script callee then
    check_output_paid_any_asset_own_script check source arguments
  else if is_reward_credential_eq callee then
    check_reward_credential_eq check source arguments
  else if is_reward_pays_to_key callee then
    check_reward_pays_to_key check source arguments
  else if is_reward_withdrawn_present callee then
    check_reward_withdrawn_present check source arguments
  else if is_reward_withdrawn_at_least callee then
    check_reward_withdrawn_at_least check source arguments
  else if is_mints_own_asset_at_least callee then
    check_mints_own_asset_at_least check source arguments
  else if is_mints_own_asset_present callee then
    check_mints_own_asset_present check source arguments
  else if is_mints_own_assets_exactly callee then
    check_mints_own_assets_exactly check source arguments
  else if is_cert_at_index callee then
    check_cert_at_index check source arguments
  else if is_cert_credential_is callee then
    check_cert_credential_is check source arguments
  else if is_voter_is_committee callee then
    check_voter_role "VOTER_IS_COMMITTEE" source arguments (fun () ->
        Core.Voter_is_committee)
  else if is_voter_is_drep callee then
    check_voter_role "VOTER_IS_DREP" source arguments (fun () ->
        Core.Voter_is_drep)
  else if is_voter_is_stake_pool callee then
    check_voter_role "VOTER_IS_STAKE_POOL" source arguments (fun () ->
        Core.Voter_is_stake_pool)
  else if is_voter_credential_is callee then
    check_voter_credential_is check source arguments
  else if is_proposal_deposit_at_least callee then
    check_proposal_deposit_at_least check source arguments
  else if is_proposal_action_is callee then
    check_proposal_action_is check source arguments
  else
    error_at source.span output_paid_to_arity
      (Printf.sprintf "unknown AdaBasic intrinsic %S" callee.spelling)
