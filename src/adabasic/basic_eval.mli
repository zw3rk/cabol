(** Pure reference semantics for checked {!Basic_core} contracts.

    This module is deliberately not part of the compiler or lowering route.
    Values supplied to {!evaluate_validator} are normalized against the
    contract declarations before the validator is run. *)

(* M33: this interface now lives in the test-support library; open the
   shipped package for the sibling types it still describes. *)
open Cabol_adabasic

type decision = Accepted | Rejected of string

(** [ByteString], [PaymentKeyHash], and [Credential] strings are opaque OCaml
    byte sequences. Their distinct constructors provide nominal noncollision;
    BasicCore does not carry cryptographic length metadata. *)
type tx_output = { payment_credential : string; lovelace : Z.t }

type value =
  | Integer of Z.t
  | Boolean of bool
  | ByteString of string
  | PaymentKeyHash of string
  | TxId of string
  | Credential of string
  | PosixTime of Z.t
  | Lovelace of Z.t
  | TxOutput of tx_output
  | Enum of {
      type_name : string;
      constructor : string;
    }
  | Record of {
      type_name : string;
      fields : (string * value) list;
    }
  | List of {
      type_name : string;
      elements : value list;
      max_size : Z.t;
    }

type trace_event =
  | Statement of {
      id : int;
      span : Syntax.span;
      label : string;
    }
  | Function_enter of {
      name : string;
      span : Syntax.span;
      depth : int;
    }
  | Function_return of {
      name : string;
      span : Syntax.span;
      depth : int;
    }

type error = {
  code : string;
  span : Syntax.span;
  message : string;
  trace : trace_event list;
}

type execution = {
  decision : decision;
  trace : trace_event list;
}

type transaction_context = {
  signer_bytes : string list;
  validity_lower : Z.t;
  outputs : tx_output list;
}

val invalid_max_call_depth : string
val unknown_validator : string
val validator_arity_mismatch : string
val invalid_injected_value : string
val malformed_core : string
val unassigned_dim : string
val second_assignment : string
val immutable_assignment : string
(* Division uses exactly Zarith [Z.fdiv] (floor) semantics, matching Plutus
   divideInteger (not [Z.div], which zarith >=1.13 truncates toward zero);
   MOD (lane M-A) is the paired Haskell [mod] — remainder with the sign of
   the divisor, matching Plutus modInteger. Division or modulo by zero
   remains an explicit evaluator error. *)
val divide_by_zero : string
val call_depth_exceeded : string
val missing_terminal : string
(* BasicCore carries no source message for REQUIRE, so this is intentionally
   a stable generic rejection text. *)
val require_failed_message : string

val error_to_string : error -> string
val trace_event_to_string : trace_event -> string

val evaluate_validator :
  ?max_call_depth:int ->
  Basic_core.contract ->
  validator:string ->
  value list ->
  (execution, error) result

val evaluate_validator_with_context :
  ?max_call_depth:int ->
  Basic_core.contract ->
  validator:string ->
  transaction_context ->
  value list ->
  (execution, error) result
