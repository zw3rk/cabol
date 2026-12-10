(** CPS transformation for CABOL AST

    This module transforms the direct-style CABOL AST into continuation-passing
    style, making all control flow explicit for compilation to UPLC.

    Expression and condition transforms are in {!Transform_expr}.
    VALIDATE/ASSERT/INSPECT transforms are in {!Transform_validate}.
    Context types and helpers are in {!Transform_context}. *)

open Cabol_common.Ast
open Cps_ast
open Transform_context

module Error = Transform_error
module Utils = Transform_utils
module ListUpdate = Transform_utils.ListUpdate
module H = Transform_v3_helpers

(* Import commonly used functions *)
let fresh_var = Utils.fresh_var
let fresh_cont = Utils.fresh_cont
let mk_var = Utils.mk_var
let mk_value = Utils.mk_value

(** Bind a primop result to a variable via a fresh continuation.
    Generates: letcont k(result_var) = body in primop(args) -> k *)
(* L11: shared implementation; the prefix preserves this module's historical fresh-name hints. *)
let bind_primop op args result_var body =
  Transform_v3_helpers.bind_primop ~prefix:"v3" op args result_var body

let same_ident a b =
  String.uppercase_ascii a = String.uppercase_ascii b

let int_of_literal_opt s =
  try Some (int_of_string s) with Failure _ -> None

let is_empty_literal_operand = function
  | OpLiteral "" -> true
  | _ -> false

(** Lane 37 (user decision 2026-10-27): runtime shape of a STRING
    source / delimiter operand. [SBytes] keeps today's lowering
    byte-identically (literals, PIC X scalars, anything already
    bytes). *)
type string_operand_shape =
  | SBytes
  | SBytesElem  (** OCCURS PIC X/A element: PUnBData-unwrap first *)
  | SIntLit of string  (** integer literal: static decimal digits *)
  | SIntWidth of int * string  (** WS unsigned PIC 9 scalar: width, name *)
  | SIntElemWidth of int * string  (** OCCURS unsigned PIC 9 element: width, array *)
  | SSigned of string * string  (** signed source: name, pic (CBL-69) *)
  | SBinaryInt of string * string * string
      (** WS USAGE BINARY/DATA numeric source holding an integer:
          name, usage, pic (CBL-79) *)

let rec operand_mentions id = function
  | OpIdentifier name -> same_ident id name
  | OpQualified (field, record) ->
      same_ident id field || same_ident id record
  | OpQualifiedMulti (field, records) ->
      same_ident id field || List.exists (same_ident id) records
  | OpLiteral _ | OpInteger _ | OpBool _ | OpDecimal _ -> false
  | OpArrayAccess (arr, indices) ->
      same_ident id arr || List.exists (operand_mentions id) indices
  | OpQualifiedArray (field, record, indices) ->
      same_ident id field || same_ident id record
      || List.exists (operand_mentions id) indices
  | OpFunctionCall (name, args) ->
      same_ident id name || List.exists (operand_mentions id) args

let rec list_equal eq xs ys =
  match xs, ys with
  | [], [] -> true
  | x :: xs, y :: ys -> eq x y && list_equal eq xs ys
  | _ -> false

let rec operand_equal left right =
  match left, right with
  | OpIdentifier a, OpIdentifier b -> same_ident a b
  | OpQualified (field_a, record_a), OpQualified (field_b, record_b) ->
      same_ident field_a field_b && same_ident record_a record_b
  | OpQualifiedMulti (field_a, records_a),
    OpQualifiedMulti (field_b, records_b) ->
      same_ident field_a field_b && list_equal same_ident records_a records_b
  | OpLiteral a, OpLiteral b -> String.equal a b
  | OpInteger a, OpInteger b -> Int.equal a b
  | OpBool a, OpBool b -> Bool.equal a b
  | OpArrayAccess (arr_a, indices_a), OpArrayAccess (arr_b, indices_b) ->
      same_ident arr_a arr_b && list_equal operand_equal indices_a indices_b
  | OpQualifiedArray (field_a, record_a, indices_a),
    OpQualifiedArray (field_b, record_b, indices_b) ->
      same_ident field_a field_b
      && same_ident record_a record_b
      && list_equal operand_equal indices_a indices_b
  | OpFunctionCall (name_a, args_a), OpFunctionCall (name_b, args_b) ->
      same_ident name_a name_b && list_equal operand_equal args_a args_b
  | _ -> false

let rec arith_mentions id expr =
  match expr.node with
  | AEOperand op -> operand_mentions id op
  | AEBinary (left, _, right) ->
      arith_mentions id left || arith_mentions id right
  | AELengthOf name -> same_ident id name

let rec condition_mentions id cond =
  match cond.node with
  | CondCompare (left, _, right) ->
      arith_mentions id left || arith_mentions id right
  | CondIdentifier (cond_name, var_name) ->
      same_ident id cond_name || same_ident id var_name
  | CondQualified (cond_name, field, record) ->
      same_ident id cond_name || same_ident id field || same_ident id record
  | CondContains (list_id, item_id) ->
      same_ident id list_id || same_ident id item_id
  | CondContainsOp (list_id, op) ->
      same_ident id list_id || operand_mentions id op
  | CondIn (op, list_id) ->
      operand_mentions id op || same_ident id list_id
  | CondNot inner -> condition_mentions id inner
  | CondAnd (left, right) | CondOr (left, right) ->
      condition_mentions id left || condition_mentions id right
  | CondTrue | CondFalse -> false

let value_or_condition_mentions id voc =
  match voc.node with
  | ValueCond op -> operand_mentions id op
  | Condition cond -> condition_mentions id cond
  | RangeCond (low, high) ->
      operand_mentions id low || operand_mentions id high

let string_delimiter_mentions id = function
  | DelimitedSize -> false
  | DelimitedBy op -> operand_mentions id op

let inspect_for_mentions id = function
  | InspectIdentifier name | InspectAnyAsset name | InspectAll name ->
      same_ident id name

let validate_mentions id = function
  | ValidateSignature name
  | ValidateTimeAfter name
  | ValidateTimeBefore name
  | ValidateRangeEndAfter name ->
      same_ident id name
  | ValidateSignatureThreshold threshold ->
      List.exists (same_ident id) threshold.threshold_signers
      || Option.fold
           ~none:false
           ~some:(List.exists (same_ident id))
           threshold.threshold_present_flags
      || operand_mentions id threshold.threshold_at_least

let datum_replacement_mentions id repl =
  same_ident id repl.replace_field || operand_mentions id repl.replace_value

let continuing_clause_mentions id = function
  | ContinuingCount op -> operand_mentions id op
  | ContinuingDatumConstr (_, ops) -> List.exists (operand_mentions id) ops
  | ContinuingDatumFrom (datum_id, replacements) ->
      same_ident id datum_id
      || List.exists (datum_replacement_mentions id) replacements
  | ContinuingValue (policy, name, amount) ->
      operand_mentions id policy
      || operand_mentions id name
      || operand_mentions id amount

let rec assert_mentions id = function
  | AssertWithReason (inner, _) -> assert_mentions id inner
  | AssertOutputHasValue (_, name)
  | AssertOutputAtScriptHash (_, name)
  | AssertOutputHasDatum (_, name)
  | AssertOutputMatches (_, name)
  | AssertMintedValue name
  | AssertTxInputAtScriptHash name ->
      same_ident id name
  | AssertOutputDatumConstr (_, _, ops) ->
      List.exists (operand_mentions id) ops
  | AssertOutputDatumFrom (_, datum_id, replacements) ->
      same_ident id datum_id
      || List.exists (datum_replacement_mentions id) replacements
  | AssertContinuingOutput (_, script_hash, clauses) ->
      same_ident id script_hash
      || List.exists (continuing_clause_mentions id) clauses

let rec perform_mentions id = function
  | PerformParagraph _ | PerformThru _ -> false
  | PerformVarying { varying; from; by; until; body } ->
      same_ident id varying
      || operand_mentions id from.node
      || operand_mentions id by.node
      || condition_mentions id until
      || stmts_mention id body
  | PerformUntil { until; body } ->
      condition_mentions id until || stmts_mention id body
  | PerformVaryingMap { key_var; value_var; map_name; body } ->
      same_ident id key_var || same_ident id value_var
      || same_ident id map_name || stmts_mention id body
  | PerformTimes { count; body } ->
      (* Lane 44 r7 (G1): the count is a read; the internal
         counter binds no source name. *)
      operand_mentions id count.node || stmts_mention id body
  | PerformTestAfter inner -> (
      (* Lane 44 r7 (G1): the wrapper is transparent. *)
      match inner with
      | PerformVarying { varying; from; by; until; body } ->
          same_ident id varying
          || operand_mentions id from.node
          || operand_mentions id by.node
          || condition_mentions id until
          || stmts_mention id body
      | PerformUntil { until; body } ->
          condition_mentions id until || stmts_mention id body
      | PerformVaryingMap { key_var; value_var; map_name; body } ->
          same_ident id key_var || same_ident id value_var
          || same_ident id map_name || stmts_mention id body
      | PerformTimes { count; body } ->
          operand_mentions id count.node || stmts_mention id body
      | PerformTestAfter _ | PerformParagraph _ | PerformThru _ -> false)

and stmt_mentions id stmt =
  match stmt.node with
  | IfStmt { condition; then_stmts; else_stmts } ->
      condition_mentions id condition
      || stmts_mention id then_stmts
      || Option.fold ~none:false ~some:(stmts_mention id) else_stmts
  | EvaluateStmt { expr; when_clauses; when_other } ->
      same_ident id expr
      || List.exists
           (fun (voc, stmts) ->
             value_or_condition_mentions id voc || stmts_mention id stmts)
           when_clauses
      || Option.fold ~none:false ~some:(stmts_mention id) when_other
  | EvaluateMatchingStmt { scrutinee; arms; when_other } ->
      same_ident id scrutinee
      || List.exists
           (fun arm ->
             List.exists (same_ident id) arm.arm_binds
             || stmts_mention id arm.arm_stmts)
           arms
      || Option.fold ~none:false ~some:(stmts_mention id) when_other
  | PerformStmt perform -> perform_mentions id perform
  | MoveStmt (src, dest) | MoveDisclosureStmt (src, dest) ->
      operand_mentions id src.node || operand_mentions id dest
  | MoveCorresponding (src, dest, _) ->
      same_ident id src || same_ident id dest
  | AddStmt { source; dest; on_size_error; not_on_size_error; _ }
  | SubtractStmt { source; dest; on_size_error; not_on_size_error; _ } ->
      operand_mentions id source.node || operand_mentions id dest
      || Option.fold ~none:false ~some:(stmts_mention id) on_size_error
      || Option.fold ~none:false ~some:(stmts_mention id) not_on_size_error
  | ComputeStmt { dest; extra_dests; expr; on_size_error;
                  not_on_size_error; _ } ->
      same_ident id dest || List.exists (same_ident id) extra_dests
      || arith_mentions id expr
      || Option.fold ~none:false ~some:(stmts_mention id) on_size_error
      || Option.fold ~none:false ~some:(stmts_mention id) not_on_size_error
  | InspectStmt { target; tallying; for_what } ->
      same_ident id target || same_ident id tallying
      || inspect_for_mentions id for_what
  | InspectReplacingStmt { target; search; replacement; _ } ->
      same_ident id target || operand_mentions id search
      || operand_mentions id replacement
  | ValidateStmt v -> validate_mentions id v
  | AssertStmt a -> assert_mentions id a
  | RejectStmt _ | RejectTransactionStmt _ | AcceptStmt | ExitCircuitStmt
  | ExitPerformStmt | ExitPerformCycleStmt | ContinueStmt ->
      false
  | GobackStmt op -> Option.fold ~none:false ~some:(operand_mentions id) op
  | DisplayStmt op -> operand_mentions id op
  | StringStmt s ->
      List.exists
        (fun (op, delim) ->
          operand_mentions id op
          || Option.fold ~none:false ~some:(string_delimiter_mentions id) delim)
        s.sources
      || same_ident id s.target
      || Option.fold ~none:false ~some:(same_ident id) s.string_pointer
  | UnstringStmt u ->
      operand_mentions id u.source
      || List.exists (operand_mentions id) u.delimiters
      || List.exists (same_ident id) u.targets
      || Option.fold ~none:false ~some:(same_ident id) u.unstring_pointer
      || Option.fold ~none:false ~some:(same_ident id) u.tallying
  | SetStmt (SetIndex (name, op)) ->
      same_ident id name || operand_mentions id op
  | SetStmt (SetCondition (name, _)) ->
      same_ident id name
  | SearchStmt (SearchBasic { table_name; varying; at_end; when_clauses }) ->
      same_ident id table_name
      || Option.fold ~none:false ~some:(same_ident id) varying
      || stmts_mention id at_end
      || List.exists
           (fun (cond, stmts) ->
             condition_mentions id cond || stmts_mention id stmts)
           when_clauses
  | SearchStmt (SearchAll { table_name; at_end; when_clause }) ->
      let cond, stmts = when_clause in
      same_ident id table_name || stmts_mention id at_end
      || condition_mentions id cond || stmts_mention id stmts
  | CallStmt call ->
      (match call.call_target with
       | CallLiteral _ -> false
       | CallIdentifier name -> same_ident id name)
      || List.exists (operand_mentions id) call.using_params
      || Option.fold ~none:false ~some:(same_ident id) call.returning

and stmts_mention id stmts =
  List.exists (stmt_mentions id) stmts

let rec condition_immediate_mentions id cond =
  match cond.node with
  | CondCompare (left, _, right) ->
      arith_mentions id left || arith_mentions id right
  | CondIdentifier (cond_name, var_name) ->
      same_ident id cond_name || same_ident id var_name
  | CondQualified (cond_name, field, record) ->
      same_ident id cond_name || same_ident id field || same_ident id record
  | CondContains (list_id, item_id) ->
      same_ident id list_id || same_ident id item_id
  | CondContainsOp (list_id, op) ->
      same_ident id list_id || operand_mentions id op
  | CondIn (op, list_id) ->
      operand_mentions id op || same_ident id list_id
  | CondNot inner -> condition_immediate_mentions id inner
  | CondAnd _ | CondOr _ | CondTrue | CondFalse -> false

let stmt_immediate_mentions id stmt =
  match stmt.node with
  | IfStmt { condition; _ } -> condition_immediate_mentions id condition
  | EvaluateStmt { expr; when_clauses; _ } ->
      same_ident id expr
      || List.exists
           (fun (voc, _) -> value_or_condition_mentions id voc)
           when_clauses
  | EvaluateMatchingStmt { scrutinee; arms; _ } ->
      same_ident id scrutinee
      || List.exists
           (fun arm -> List.exists (same_ident id) arm.arm_binds)
           arms
  | PerformStmt (PerformVarying { varying; from; by; until; _ }) ->
      same_ident id varying
      || operand_mentions id from.node
      || operand_mentions id by.node
      || condition_immediate_mentions id until
  | PerformStmt (PerformUntil { until; _ }) ->
      condition_immediate_mentions id until
  | PerformStmt (PerformVaryingMap { key_var; value_var; map_name; _ }) ->
      same_ident id key_var || same_ident id value_var
      || same_ident id map_name
  | PerformStmt (PerformTimes { count; _ }) ->
      (* Lane 44 r7 (G1): the count is a read. *)
      operand_mentions id count.node
  | PerformStmt (PerformTestAfter inner) -> (
      (* Lane 44 r7 (G1): the wrapper is transparent. *)
      match inner with
      | PerformVarying { varying; from; by; until; _ } ->
          same_ident id varying
          || operand_mentions id from.node
          || operand_mentions id by.node
          || condition_immediate_mentions id until
      | PerformUntil { until; _ } -> condition_immediate_mentions id until
      | PerformVaryingMap { key_var; value_var; map_name; _ } ->
          same_ident id key_var || same_ident id value_var
          || same_ident id map_name
      | PerformTimes { count; _ } -> operand_mentions id count.node
      | PerformTestAfter _ | PerformParagraph _ | PerformThru _ -> false)
  | PerformStmt (PerformParagraph _ | PerformThru _) -> false
  | MoveStmt (src, dest) | MoveDisclosureStmt (src, dest) ->
      operand_mentions id src.node || operand_mentions id dest
  | MoveCorresponding (src, dest, _) ->
      same_ident id src || same_ident id dest
  | AddStmt { source; dest; _ }
  | SubtractStmt { source; dest; _ } ->
      operand_mentions id source.node || operand_mentions id dest
  | ComputeStmt { dest; extra_dests; expr; _ } ->
      same_ident id dest || List.exists (same_ident id) extra_dests
      || arith_mentions id expr
  | InspectStmt { target; tallying; for_what } ->
      same_ident id target || same_ident id tallying
      || inspect_for_mentions id for_what
  | InspectReplacingStmt { target; search; replacement; _ } ->
      same_ident id target || operand_mentions id search
      || operand_mentions id replacement
  | ValidateStmt v -> validate_mentions id v
  | AssertStmt a -> assert_mentions id a
  | GobackStmt op -> Option.fold ~none:false ~some:(operand_mentions id) op
  | DisplayStmt op -> operand_mentions id op
  | StringStmt s ->
      List.exists
        (fun (op, delim) ->
          operand_mentions id op
          || Option.fold ~none:false ~some:(string_delimiter_mentions id) delim)
        s.sources
      || same_ident id s.target
      || Option.fold ~none:false ~some:(same_ident id) s.string_pointer
  | UnstringStmt u ->
      operand_mentions id u.source
      || List.exists (operand_mentions id) u.delimiters
      || List.exists (same_ident id) u.targets
      || Option.fold ~none:false ~some:(same_ident id) u.unstring_pointer
      || Option.fold ~none:false ~some:(same_ident id) u.tallying
  | SetStmt (SetIndex (name, op)) ->
      same_ident id name || operand_mentions id op
  | SetStmt (SetCondition (name, _)) -> same_ident id name
  | SearchStmt (SearchBasic { table_name; varying; when_clauses; _ }) ->
      same_ident id table_name
      || Option.fold ~none:false ~some:(same_ident id) varying
      || List.exists
           (fun (cond, _) -> condition_immediate_mentions id cond)
           when_clauses
  | SearchStmt (SearchAll { table_name; when_clause; _ }) ->
      let cond, _ = when_clause in
      same_ident id table_name || condition_immediate_mentions id cond
  | CallStmt call ->
      (match call.call_target with
       | CallLiteral _ -> false
       | CallIdentifier name -> same_ident id name)
      || List.exists (operand_mentions id) call.using_params
      || Option.fold ~none:false ~some:(same_ident id) call.returning
  | RejectStmt _ | RejectTransactionStmt _ | AcceptStmt | ExitCircuitStmt
  | ExitPerformStmt | ExitPerformCycleStmt | ContinueStmt ->
      false

let arith_is_identifier id expr =
  match expr.node with
  | AEOperand (OpIdentifier name) -> same_ident id name
  | _ -> false

let arith_int_literal expr =
  match expr.node with
  | AEOperand (OpInteger n) -> Some n
  | AEOperand (OpLiteral lit) -> int_of_literal_opt lit
  | _ -> None

let exact_count_reject_value result cond =
  match cond.node with
  | CondCompare (left, NotEqual, right) ->
      if arith_is_identifier result left then arith_int_literal right
      else if arith_is_identifier result right then arith_int_literal left
      else None
  | _ -> None

let rejects_when_count_below_one result cond =
  match cond.node with
  | CondCompare (left, LessThan, right) ->
      arith_is_identifier result left
      && Option.equal Int.equal (arith_int_literal right) (Some 1)
  | CondCompare (left, GreaterThan, right) ->
      Option.equal Int.equal (arith_int_literal left) (Some 1)
      && arith_is_identifier result right
  | _ -> false

let reject_message = function
  | Some msg -> msg
  | None -> "Transaction rejected"

let reject_guard_success_condition condition =
  match condition.node with
  | CondCompare (left, NotEqual, right) ->
      Some { condition with node = CondCompare (left, Equal, right) }
  | CondCompare (left, NotLessThan, right) ->
      Some { condition with node = CondCompare (left, LessThan, right) }
  | CondCompare (left, NotGreaterThan, right) ->
      Some { condition with node = CondCompare (left, GreaterThan, right) }
  | _ -> None

let literal_call_name call =
  match call.call_target with
  | CallLiteral name -> Some (String.lowercase_ascii name)
  | CallIdentifier _ -> None

let reject_if_payload stmt =
  match stmt.node with
  | IfStmt { condition; then_stmts = [reject_stmt]; else_stmts = None } ->
      (match reject_stmt.node with
       | RejectStmt reason -> Some (condition, reason)
       | _ -> None)
  | _ -> None

let minimum_operand_term ctx minimum_op =
  let minimum_raw = Transform_expr.transform_operand ctx minimum_op in
  let minimum_expr =
    Cabol_common.Ast.{ loc = dummy_loc; node = AEOperand minimum_op }
  in
  let minimum_needs_unwrap =
    Transform_expr.is_linkage_field_expr ctx minimum_expr
  in
  let minimum_raw_var = fresh_var "coal_min_raw" in
  TLet (minimum_raw_var, minimum_raw,
    Transform_expr.maybe_unwrap_int minimum_needs_unwrap
      minimum_raw_var
      (fun minimum_ref -> TVar minimum_ref))

let integer_equals_literal_term actual expected =
  let k_eq = fresh_cont "guard_eqk" in
  let is_equal = fresh_var "guard_eq" in
  TLetCont
    ( k_eq,
      [ is_equal ],
      TVar is_equal,
      TPrimApp (PEq, [ actual; mk_value (VInt expected) ], k_eq) )

let indexed_asset_value_lookup ctx txinfo_idx n policy_op name_op =
  (* CBL-88 (ADDENDUM 12(1)): the currency symbol is 28 bytes, the
     token name at most 32; both empty is the Ada lovelace leg. *)
  Transform_expr.check_cbl88_policy_name_operands ctx
    ~what:"asset value lookup" policy_op name_op;
  let lovelace_lookup =
    is_empty_literal_operand policy_op && is_empty_literal_operand name_op
  in
  match txinfo_idx with
  | idx when idx = Cabol_common.Plutus_v3.TxInfo.inputs ->
      if lovelace_lookup then
        Transform_v3_helpers.input_lovelace_value_at_index_lookup ctx n
      else
        let policy_data_term =
          Transform_expr.lift_operand_to_data ctx policy_op
        in
        let name_data_term = Transform_expr.lift_operand_to_data ctx name_op in
        Transform_v3_helpers.input_asset_value_at_index_lookup ctx n
          ~policy_data_term ~name_data_term
  | idx when idx = Cabol_common.Plutus_v3.TxInfo.outputs ->
      if lovelace_lookup then
        Transform_v3_helpers.output_lovelace_value_at_index_lookup ctx n
      else
        let policy_data_term =
          Transform_expr.lift_operand_to_data ctx policy_op
        in
        let name_data_term = Transform_expr.lift_operand_to_data ctx name_op in
        Transform_v3_helpers.output_asset_value_at_index_lookup ctx n
          ~policy_data_term ~name_data_term
  | _ ->
      Error.raise (UnsupportedPattern "unsupported indexed asset value source")

let indexed_value_source_of_name name =
  match String.lowercase_ascii name with
  | "value-of-input-asset" | "value_of_input_asset" ->
      Some Cabol_common.Plutus_v3.TxInfo.inputs
  | "value-of-output-asset" | "value_of_output_asset" ->
      Some Cabol_common.Plutus_v3.TxInfo.outputs
  | _ -> None

let indexed_value_bounds_for_source ctx txinfo_idx =
  if txinfo_idx = Cabol_common.Plutus_v3.TxInfo.inputs then
    Transform_v3_helpers.input_value_map_bounds ctx.linkage_records
  else if txinfo_idx = Cabol_common.Plutus_v3.TxInfo.outputs then
    Transform_v3_helpers.output_value_map_bounds ctx.linkage_records
  else
    None

let string_has_prefix prefix value =
  let prefix_len = String.length prefix in
  String.length value >= prefix_len
  && String.sub value 0 prefix_len = prefix

let operand_data_var ctx = function
  | OpIdentifier id -> (
      match List.assoc_opt id ctx.local_overrides with
      | Some (var, _) when string_has_prefix "link_cached_" var -> Some var
      | Some _ -> None
      | None when List.mem id ctx.select_script_names -> Some id
      | _ -> None)
  | _ -> None

let bounded_asset_lookup_call_spec ctx = function
  | CallStmt
      {
        call_target = CallLiteral name;
        using_params = [ OpInteger _n; policy_op; name_op ];
        returning = Some _;
      }
    when not (is_empty_literal_operand policy_op
              && is_empty_literal_operand name_op) -> (
      match indexed_value_source_of_name name with
      | None -> None
      | Some txinfo_idx -> (
          (* CBL-88 (ADDENDUM 12(1)): the cached path bypasses the
             CALL builder (hence the central CALL gate), so it
             carries its own funnel gate. Only identifiers reach
             here ([operand_data_var] below); SELECT names resolve
             to their literal widths, everything else stays
             silent. *)
          Transform_expr.check_cbl88_policy_name_operands ctx
            ~what:("CALL \"" ^ name ^ "\"") policy_op name_op;
          match
            ( indexed_value_bounds_for_source ctx txinfo_idx,
              operand_data_var ctx policy_op,
              operand_data_var ctx name_op )
          with
          | Some (policy_limit, token_limit), Some policy_var, Some name_var ->
              Some (policy_var, name_var, policy_limit, token_limit)
          | _ -> None))
  | MoveStmt
      ( { node =
            OpFunctionCall (name, [ OpInteger _n; policy_op; name_op ]);
          _ },
        _dest )
    when not (is_empty_literal_operand policy_op
              && is_empty_literal_operand name_op) -> (
      match indexed_value_source_of_name name with
      | None -> None
      | Some txinfo_idx -> (
          (* CBL-88: same funnel gate as the CallStmt arm above, for
             the COMPUTE/FUNCTION spelling of the cached lookup. *)
          Transform_expr.check_cbl88_policy_name_operands ctx
            ~what:("FUNCTION " ^ name) policy_op name_op;
          match
            ( indexed_value_bounds_for_source ctx txinfo_idx,
              operand_data_var ctx policy_op,
              operand_data_var ctx name_op )
          with
          | Some (policy_limit, token_limit), Some policy_var, Some name_var ->
              Some (policy_var, name_var, policy_limit, token_limit)
          | _ -> None))
  | _ -> None

let indexed_value_call_cache_spec = function
  | CallStmt
      {
        call_target = CallLiteral name;
        using_params = [ OpInteger n; _policy_op; _name_op ];
        returning = Some _;
      } ->
      Option.map
        (fun txinfo_idx -> (txinfo_idx, n))
        (indexed_value_source_of_name name)
  | _ -> None

let rec stmt_contains_indexed_value_call txinfo_idx n stmt =
  match stmt.node with
  | CallStmt _ -> (
      match indexed_value_call_cache_spec stmt.node with
      | Some (idx, pos) -> idx = txinfo_idx && pos = n
      | None -> false)
  | IfStmt { then_stmts; else_stmts; _ } ->
      stmts_contain_indexed_value_call txinfo_idx n then_stmts
      || Option.fold ~none:false
           ~some:(stmts_contain_indexed_value_call txinfo_idx n)
           else_stmts
  | EvaluateStmt { when_clauses; when_other; _ } ->
      List.exists
        (fun (_voc, stmts) ->
           stmts_contain_indexed_value_call txinfo_idx n stmts)
        when_clauses
      || Option.fold ~none:false
           ~some:(stmts_contain_indexed_value_call txinfo_idx n)
           when_other
  | EvaluateMatchingStmt { arms; when_other; _ } ->
      List.exists
        (fun arm ->
           stmts_contain_indexed_value_call txinfo_idx n arm.arm_stmts)
        arms
      || Option.fold ~none:false
           ~some:(stmts_contain_indexed_value_call txinfo_idx n)
           when_other
  | PerformStmt (PerformVarying { body; _ })
  | PerformStmt (PerformUntil { body; _ })
  | PerformStmt (PerformVaryingMap { body; _ })
  | PerformStmt (PerformTimes { body; _ }) ->
      stmts_contain_indexed_value_call txinfo_idx n body
  | PerformStmt (PerformTestAfter inner) -> (
      (* Lane 44 r7 (G1): the wrapper is transparent. *)
      match inner with
      | PerformVarying { body; _ } | PerformUntil { body; _ }
      | PerformVaryingMap { body; _ } | PerformTimes { body; _ } ->
          stmts_contain_indexed_value_call txinfo_idx n body
      | PerformTestAfter _ | PerformParagraph _ | PerformThru _ -> false)
  | PerformStmt (PerformParagraph _ | PerformThru _) -> false
  | SearchStmt (SearchBasic { at_end; when_clauses; _ }) ->
      stmts_contain_indexed_value_call txinfo_idx n at_end
      || List.exists
           (fun (_cond, stmts) ->
              stmts_contain_indexed_value_call txinfo_idx n stmts)
           when_clauses
  | SearchStmt (SearchAll { at_end; when_clause; _ }) ->
      let _cond, stmts = when_clause in
      stmts_contain_indexed_value_call txinfo_idx n at_end
      || stmts_contain_indexed_value_call txinfo_idx n stmts
  | _ -> false

and stmts_contain_indexed_value_call txinfo_idx n stmts =
  List.exists (stmt_contains_indexed_value_call txinfo_idx n) stmts

let bounded_asset_lookup_cache_already_bound ctx
    (policy_var, name_var, policy_limit, token_limit) =
  List.exists
    (fun cache ->
       cache.bounded_asset_policy_var = policy_var
       && cache.bounded_asset_name_var = name_var
       && cache.bounded_asset_policy_limit = policy_limit
       && cache.bounded_asset_token_limit = token_limit)
    ctx.bounded_asset_lookup_fn_caches

let rec stmt_contains_bounded_asset_lookup ctx key stmt =
  let here =
    match bounded_asset_lookup_call_spec ctx stmt.node with
    | Some candidate -> candidate = key
    | None -> false
  in
  here
  || match stmt.node with
     | IfStmt { then_stmts; else_stmts; _ } ->
         stmts_contain_bounded_asset_lookup ctx key then_stmts
         || Option.fold ~none:false
              ~some:(stmts_contain_bounded_asset_lookup ctx key)
              else_stmts
     | EvaluateStmt { when_clauses; when_other; _ } ->
         List.exists
           (fun (_voc, stmts) ->
              stmts_contain_bounded_asset_lookup ctx key stmts)
           when_clauses
         || Option.fold ~none:false
              ~some:(stmts_contain_bounded_asset_lookup ctx key)
              when_other
     | EvaluateMatchingStmt { arms; when_other; _ } ->
         List.exists
           (fun arm ->
              stmts_contain_bounded_asset_lookup ctx key arm.arm_stmts)
           arms
         || Option.fold ~none:false
              ~some:(stmts_contain_bounded_asset_lookup ctx key)
              when_other
     | PerformStmt (PerformVarying { body; _ })
     | PerformStmt (PerformUntil { body; _ })
     | PerformStmt (PerformVaryingMap { body; _ }) ->
         stmts_contain_bounded_asset_lookup ctx key body
     | PerformStmt (PerformParagraph _ | PerformThru _) -> false
     | SearchStmt (SearchBasic { at_end; when_clauses; _ }) ->
         stmts_contain_bounded_asset_lookup ctx key at_end
         || List.exists
              (fun (_cond, stmts) ->
                 stmts_contain_bounded_asset_lookup ctx key stmts)
              when_clauses
     | SearchStmt (SearchAll { at_end; when_clause; _ }) ->
         let _cond, stmts = when_clause in
         stmts_contain_bounded_asset_lookup ctx key at_end
         || stmts_contain_bounded_asset_lookup ctx key stmts
     | _ -> false

and stmts_contain_bounded_asset_lookup ctx key stmts =
  List.exists (stmt_contains_bounded_asset_lookup ctx key) stmts

let indexed_value_pair_cache_prefix txinfo_idx =
  if txinfo_idx = Cabol_common.Plutus_v3.TxInfo.inputs then
    "via_cached_outer"
  else
    "voa_cached_outer"

let rec indexed_txout_assert_cache_spec = function
  | AssertWithReason (inner, _) -> indexed_txout_assert_cache_spec inner
  | AssertOutputHasValue (n, _)
  | AssertOutputAtScriptHash (n, _)
  | AssertOutputHasDatum (n, _)
  | AssertOutputDatumConstr (n, _, _)
  | AssertOutputDatumFrom (n, _, _)
  | AssertContinuingOutput (n, _, _) ->
      Some (Cabol_common.Plutus_v3.TxInfo.outputs, n)
  | AssertOutputMatches _
  | AssertMintedValue _ | AssertTxInputAtScriptHash _ -> None

let indexed_txout_field_stmt_cache_spec = function
  | CallStmt _ as stmt -> indexed_value_call_cache_spec stmt
  | MoveStmt ({ node = OpFunctionCall (name, args); _ }, _dest) -> (
      match String.uppercase_ascii name, args with
      | ("VALUE-OF-INPUT-ASSET" | "VALUE_OF_INPUT_ASSET"),
        OpInteger n :: _policy :: _asset :: [] ->
          Some (Cabol_common.Plutus_v3.TxInfo.inputs, n)
      | ("VALUE-OF-OUTPUT-ASSET" | "VALUE_OF_OUTPUT_ASSET"),
        OpInteger n :: _policy :: _asset :: [] ->
          Some (Cabol_common.Plutus_v3.TxInfo.outputs, n)
      | _ -> None)
  | AssertStmt atype -> indexed_txout_assert_cache_spec atype
  | _ -> None

let indexed_txout_field_non_value_stmt_cache_spec = function
  | AssertStmt atype -> indexed_txout_assert_cache_spec atype
  | _ -> None

let rec stmt_contains_non_value_indexed_txout_fields txinfo_idx n stmt =
  let here =
    match indexed_txout_field_non_value_stmt_cache_spec stmt.node with
    | Some (idx, pos) -> idx = txinfo_idx && pos = n
    | None -> false
  in
  here
  || match stmt.node with
     | IfStmt { then_stmts; else_stmts; _ } ->
         stmts_contain_non_value_indexed_txout_fields txinfo_idx n then_stmts
         || Option.fold ~none:false
              ~some:(stmts_contain_non_value_indexed_txout_fields txinfo_idx n)
              else_stmts
     | EvaluateStmt { when_clauses; when_other; _ } ->
         List.exists
           (fun (_voc, stmts) ->
              stmts_contain_non_value_indexed_txout_fields txinfo_idx n stmts)
           when_clauses
         || Option.fold ~none:false
              ~some:(stmts_contain_non_value_indexed_txout_fields txinfo_idx n)
              when_other
     | EvaluateMatchingStmt { arms; when_other; _ } ->
         List.exists
           (fun arm ->
              stmts_contain_non_value_indexed_txout_fields
                txinfo_idx n arm.arm_stmts)
           arms
         || Option.fold ~none:false
              ~some:(stmts_contain_non_value_indexed_txout_fields txinfo_idx n)
              when_other
     | PerformStmt (PerformVarying { body; _ })
     | PerformStmt (PerformUntil { body; _ })
     | PerformStmt (PerformVaryingMap { body; _ }) ->
         stmts_contain_non_value_indexed_txout_fields txinfo_idx n body
     | PerformStmt (PerformParagraph _ | PerformThru _) -> false
     | SearchStmt (SearchBasic { at_end; when_clauses; _ }) ->
         stmts_contain_non_value_indexed_txout_fields txinfo_idx n at_end
         || List.exists
              (fun (_cond, stmts) ->
                 stmts_contain_non_value_indexed_txout_fields
                   txinfo_idx n stmts)
              when_clauses
     | SearchStmt (SearchAll { at_end; when_clause; _ }) ->
         let _cond, stmts = when_clause in
         stmts_contain_non_value_indexed_txout_fields txinfo_idx n at_end
         || stmts_contain_non_value_indexed_txout_fields txinfo_idx n stmts
     | _ -> false

and stmts_contain_non_value_indexed_txout_fields txinfo_idx n stmts =
  List.exists (stmt_contains_non_value_indexed_txout_fields txinfo_idx n) stmts

let indexed_txout_fields_cache_prefix txinfo_idx =
  if txinfo_idx = Cabol_common.Plutus_v3.TxInfo.inputs then
    "via_cached_toflds"
  else
    "voa_cached_toflds"

let linkage_leaf_cache_prefix id =
  let normalized =
    String.map
      (function
        | '-' -> '_'
        | c -> Char.lowercase_ascii c)
      id
  in
  "link_cached_" ^ normalized

let linkage_record_fields_cache_prefix param_name =
  let normalized =
    String.map
      (function
        | '-' -> '_'
        | c -> Char.lowercase_ascii c)
      param_name
  in
  "link_fields_cached_" ^ normalized

let linkage_leaf_cache_candidate ctx id =
  if List.exists (fun (name, _) -> same_ident name id) ctx.local_overrides then
    None
  else
    match
      ( Transform_expr.find_pic ctx id,
        Field_resolver.find_field_hierarchical
          ctx.linkage_records ctx.linkage_param_names id )
    with
    | Some _, Some result -> Some result
    | _ -> None

let linkage_field_cache_candidate ctx id =
  if List.exists (fun (name, _) -> same_ident name id) ctx.local_overrides then
    None
  else
    match
      Field_resolver.find_field_hierarchical
        ctx.linkage_records ctx.linkage_param_names id
    with
    | Some result when result.field_path <> [] -> Some (id, result)
    | Some _ | None -> None

let linkage_field_cache_candidates ctx =
  Field_resolver.flatten_linkage_fields ctx.linkage_records
  |> List.concat_map (fun (_record_name, fields) ->
       List.map (fun (field_name, _pos) -> field_name) fields)
  |> List.fold_left
       (fun acc id ->
          if List.exists (same_ident id) acc then acc else id :: acc)
       []
  |> List.filter_map (linkage_field_cache_candidate ctx)

let linkage_record_cache_already_bound ctx param_name =
  List.exists
    (fun cache -> same_ident cache.linkage_record_param_name param_name)
    ctx.linkage_record_fields_caches

(** First-use field-list term for a LINKAGE record parameter. Always
    decodes here, at the first read; when the parameter is the TxInfo
    root and the preamble's binder is provably still in scope,
    [resolve_txinfo_sharing] (run on the preamble in
    [transform_program_unlocked]) promotes this decode to project
    from the preamble's field list instead. Same value, and the
    dominating preamble decode already faulted-or-reconstructed it
    identically, so no path gains or loses a fault. *)
let linkage_record_fields_term _ctx param_name =
  let pair_var = fresh_var "link_record_pair" in
  let fields_var = fresh_var "link_record_fields" in
  bind_primop PUnConstrData [TVar param_name] pair_var
    (bind_primop PSndPair [TVar pair_var] fields_var (TVar fields_var))

let dedup_linkage_record_params candidates =
  let rec go seen acc = function
    | [] -> List.rev acc
    | (result : Field_resolver.resolution_result) :: rest ->
        if List.exists (same_ident result.param_name) seen then
          go seen acc rest
        else
          go (result.param_name :: seen) (result :: acc) rest
  in
  go [] [] candidates

let linkage_record_cache_stmt_candidates ctx stmt rest =
  let candidates = linkage_field_cache_candidates ctx in
  candidates
  |> List.filter (fun (id, (result : Field_resolver.resolution_result)) ->
       stmt_immediate_mentions id stmt
       && not (linkage_record_cache_already_bound ctx result.param_name)
       && List.exists
            (fun (later_id,
                  (later_result : Field_resolver.resolution_result)) ->
               same_ident result.param_name later_result.param_name
               && stmts_mention later_id rest)
            candidates)
  |> List.map snd
  |> dedup_linkage_record_params

let rec operand_bare_mentions id = function
  | OpIdentifier name -> same_ident id name
  | OpArrayAccess (_arr, indices) ->
      List.exists (operand_bare_mentions id) indices
  | OpQualifiedArray (_field, _record, indices) ->
      List.exists (operand_bare_mentions id) indices
  | OpFunctionCall (_name, args) ->
      List.exists (operand_bare_mentions id) args
  | OpQualified _ | OpQualifiedMulti _
  | OpLiteral _ | OpInteger _ | OpBool _ | OpDecimal _ -> false

let rec arith_bare_mentions id expr =
  match expr.node with
  | AEOperand op -> operand_bare_mentions id op
  | AEBinary (left, _, right) ->
      arith_bare_mentions id left || arith_bare_mentions id right
  | AELengthOf name -> same_ident id name

let rec condition_bare_mentions id cond =
  match cond.node with
  | CondCompare (left, _, right) ->
      arith_bare_mentions id left || arith_bare_mentions id right
  | CondContainsOp (_list_id, op)
  | CondIn (op, _list_id) ->
      operand_bare_mentions id op
  | CondNot inner -> condition_bare_mentions id inner
  | CondAnd (left, right) | CondOr (left, right) ->
      condition_bare_mentions id left || condition_bare_mentions id right
  | CondIdentifier _ | CondQualified _ | CondContains _
  | CondTrue | CondFalse -> false

let value_or_condition_bare_mentions id voc =
  match voc.node with
  | ValueCond op -> operand_bare_mentions id op
  | Condition cond -> condition_bare_mentions id cond
  | RangeCond (low, high) ->
      operand_bare_mentions id low || operand_bare_mentions id high

let datum_replacement_bare_mentions id repl =
  operand_bare_mentions id repl.replace_value

let continuing_clause_bare_mentions id = function
  | ContinuingCount op -> operand_bare_mentions id op
  | ContinuingDatumConstr (_, ops) ->
      List.exists (operand_bare_mentions id) ops
  | ContinuingDatumFrom (_datum_id, replacements) ->
      List.exists (datum_replacement_bare_mentions id) replacements
  | ContinuingValue (policy, name, amount) ->
      operand_bare_mentions id policy
      || operand_bare_mentions id name
      || operand_bare_mentions id amount

let rec assert_bare_mentions id = function
  | AssertWithReason (inner, _) -> assert_bare_mentions id inner
  | AssertOutputDatumConstr (_, _, ops) ->
      List.exists (operand_bare_mentions id) ops
  | AssertOutputDatumFrom (_, _datum_id, replacements) ->
      List.exists (datum_replacement_bare_mentions id) replacements
  | AssertContinuingOutput (_, _script_hash, clauses) ->
      List.exists (continuing_clause_bare_mentions id) clauses
  | AssertOutputHasValue _ | AssertOutputAtScriptHash _
  | AssertOutputHasDatum _ | AssertOutputMatches _
  | AssertMintedValue _ | AssertTxInputAtScriptHash _ -> false

let validate_bare_mentions id = function
  | ValidateSignatureThreshold threshold ->
      operand_bare_mentions id threshold.threshold_at_least
  | ValidateSignature _ | ValidateTimeAfter _
  | ValidateTimeBefore _ | ValidateRangeEndAfter _ -> false

let inspect_delimiter_bare_mentions id = function
  | DelimitedSize -> false
  | DelimitedBy op -> operand_bare_mentions id op

let rec perform_bare_mentions id = function
  | PerformVarying { from; by; until; body; _ } ->
      operand_bare_mentions id from.node
      || operand_bare_mentions id by.node
      || condition_bare_mentions id until
      || stmts_bare_mention id body
  | PerformUntil { until; body } ->
      condition_bare_mentions id until || stmts_bare_mention id body
  | PerformVaryingMap { body; _ } -> stmts_bare_mention id body
  | PerformTimes { count; body } ->
      (* Lane 44 r7 (G1): the count is a read. *)
      operand_bare_mentions id count.node || stmts_bare_mention id body
  | PerformTestAfter inner -> (
      (* Lane 44 r7 (G1): the wrapper is transparent. *)
      match inner with
      | PerformVarying { from; by; until; body; _ } ->
          operand_bare_mentions id from.node
          || operand_bare_mentions id by.node
          || condition_bare_mentions id until
          || stmts_bare_mention id body
      | PerformUntil { until; body } ->
          condition_bare_mentions id until || stmts_bare_mention id body
      | PerformVaryingMap { body; _ } | PerformTimes { body; _ } ->
          stmts_bare_mention id body
      | PerformTestAfter _ | PerformParagraph _ | PerformThru _ -> false)
  | PerformParagraph _ | PerformThru _ -> false

and stmt_bare_mentions id stmt =
  match stmt.node with
  | IfStmt { condition; then_stmts; else_stmts } ->
      condition_bare_mentions id condition
      || stmts_bare_mention id then_stmts
      || Option.fold ~none:false ~some:(stmts_bare_mention id) else_stmts
  | EvaluateStmt { when_clauses; when_other; _ } ->
      List.exists
        (fun (voc, stmts) ->
           value_or_condition_bare_mentions id voc
           || stmts_bare_mention id stmts)
        when_clauses
      || Option.fold ~none:false ~some:(stmts_bare_mention id) when_other
  | EvaluateMatchingStmt { arms; when_other; _ } ->
      List.exists (fun arm -> stmts_bare_mention id arm.arm_stmts) arms
      || Option.fold ~none:false ~some:(stmts_bare_mention id) when_other
  | PerformStmt perform -> perform_bare_mentions id perform
  | MoveStmt (src, dest) | MoveDisclosureStmt (src, dest) ->
      operand_bare_mentions id src.node || operand_bare_mentions id dest
  | AddStmt { source; dest; on_size_error; not_on_size_error; _ }
  | SubtractStmt { source; dest; on_size_error; not_on_size_error; _ } ->
      operand_bare_mentions id source.node
      || operand_bare_mentions id dest
      || Option.fold ~none:false ~some:(stmts_bare_mention id) on_size_error
      || Option.fold ~none:false ~some:(stmts_bare_mention id) not_on_size_error
  | ComputeStmt { expr; on_size_error; not_on_size_error; _ } ->
      arith_bare_mentions id expr
      || Option.fold ~none:false ~some:(stmts_bare_mention id) on_size_error
      || Option.fold ~none:false ~some:(stmts_bare_mention id) not_on_size_error
  | ValidateStmt v -> validate_bare_mentions id v
  | AssertStmt a -> assert_bare_mentions id a
  | GobackStmt op ->
      Option.fold ~none:false ~some:(operand_bare_mentions id) op
  | DisplayStmt op -> operand_bare_mentions id op
  | StringStmt s ->
      List.exists
        (fun (op, delim) ->
           operand_bare_mentions id op
           || Option.fold
                ~none:false
                ~some:(inspect_delimiter_bare_mentions id)
                delim)
        s.sources
  | UnstringStmt u ->
      operand_bare_mentions id u.source
      || List.exists (operand_bare_mentions id) u.delimiters
  | SetStmt (SetIndex (_name, op)) -> operand_bare_mentions id op
  | CallStmt call ->
      List.exists (operand_bare_mentions id) call.using_params
  | InspectStmt _ | InspectReplacingStmt _ | MoveCorresponding _
  | RejectStmt _ | RejectTransactionStmt _ | AcceptStmt | ExitCircuitStmt
  | ExitPerformStmt | ExitPerformCycleStmt | ContinueStmt
  | SetStmt (SetCondition _)
  | SearchStmt _ -> false

and stmts_bare_mention id stmts =
  List.exists (stmt_bare_mentions id) stmts

let rec operand_linkage_leaf_cache_candidates ctx = function
  | OpIdentifier id -> (
      match linkage_leaf_cache_candidate ctx id with
      | Some result -> [ (id, result) ]
      | None -> [])
  | OpArrayAccess (_arr, indices) ->
      List.concat_map (operand_linkage_leaf_cache_candidates ctx) indices
  | OpQualifiedArray (_field, _record, indices) ->
      List.concat_map (operand_linkage_leaf_cache_candidates ctx) indices
  | OpFunctionCall (_name, args) ->
      List.concat_map (operand_linkage_leaf_cache_candidates ctx) args
  | OpQualified _ | OpQualifiedMulti _
  | OpLiteral _ | OpInteger _ | OpBool _ | OpDecimal _ -> []

let value_lookup_function_name = function
  | "VALUE-OF-INPUT-ASSET" | "VALUE_OF_INPUT_ASSET"
  | "VALUE-OF-OUTPUT-ASSET" | "VALUE_OF_OUTPUT_ASSET"
  | "VALUE-OF-MINT-ASSET" | "VALUE_OF_MINT_ASSET" -> true
  | _ -> false

let bounded_value_sum_function_name = function
  | "SUM-INPUT-VALUE-AT-SCRIPT" | "SUM_INPUT_VALUE_AT_SCRIPT"
  | "SUM-OUTPUT-VALUE-AT-SCRIPT" | "SUM_OUTPUT_VALUE_AT_SCRIPT"
  | "SUM-OUTPUT-VALUE-AT-ADDRESS" | "SUM_OUTPUT_VALUE_AT_ADDRESS"
  | "SUM-INPUT-VALUE-AT-ADDRESS" | "SUM_INPUT_VALUE_AT_ADDRESS" ->
      true
  | _ -> false

let linkage_leaf_cache_stmt_candidates ctx = function
  | CallStmt
      { call_target = CallLiteral name; using_params; returning = Some _ }
      when value_lookup_function_name (String.uppercase_ascii name)
           || bounded_value_sum_function_name (String.uppercase_ascii name) ->
      List.concat_map (operand_linkage_leaf_cache_candidates ctx) using_params
  | MoveStmt ({ node = OpFunctionCall (name, args); _ }, _dest)
      when value_lookup_function_name (String.uppercase_ascii name) ->
      List.concat_map (operand_linkage_leaf_cache_candidates ctx) args
  | _ -> []

let dedup_linkage_leaf_candidates candidates =
  let rec go seen acc = function
    | [] -> List.rev acc
    | (id, result) :: rest ->
        if List.exists (same_ident id) seen then
          go seen acc rest
        else
          go (id :: seen) ((id, result) :: acc) rest
  in
  go [] [] candidates

let mint_asset_value_lookup ctx policy_op name_op =
  (* CBL-88 (ADDENDUM 12(1)): the currency symbol is 28 bytes, the
     token name at most 32; both empty is the Ada lovelace leg. *)
  Transform_expr.check_cbl88_policy_name_operands ctx
    ~what:"mint asset value lookup" policy_op name_op;
  let policy_data_term = Transform_expr.lift_operand_to_data ctx policy_op in
  let name_data_term = Transform_expr.lift_operand_to_data ctx name_op in
  Transform_v3_helpers.mint_asset_value_lookup ctx
    ~policy_data_term ~name_data_term

let condition_with_computed_expr result expr condition =
  match condition.node with
  | CondCompare (left, op, right) when arith_is_identifier result left ->
      Some { condition with node = CondCompare (expr, op, right) }
  | CondCompare (left, op, right) when arith_is_identifier result right ->
      Some { condition with node = CondCompare (left, op, expr) }
  | _ -> None

let not_equal_reject_other_expr result cond =
  match cond.node with
  | CondCompare (left, NotEqual, right) when arith_is_identifier result left ->
      Some right
  | CondCompare (left, NotEqual, right) when arith_is_identifier result right ->
      Some left
  | _ -> None

let integer_expr_term ctx expr =
  let raw = fresh_var "guard_expected_raw" in
  TLet
    ( raw,
      Transform_expr.transform_arith_expr ctx expr,
      Transform_expr.maybe_unwrap_int
        (Transform_expr.is_linkage_field_expr ctx expr)
        raw
        (fun unwrapped -> TVar unwrapped) )

let context_with_proven_output_script_hash ctx ~index ~script_hash =
  if
    List.exists
      (fun fact ->
         fact.proven_output_index = index
         && same_ident fact.proven_output_script_hash script_hash)
      ctx.proven_output_script_hashes
  then ctx
  else
    {
      ctx with
      proven_output_script_hashes =
        {
          proven_output_index = index;
          proven_output_script_hash = script_hash;
        }
        :: ctx.proven_output_script_hashes;
    }

let context_with_proven_output_script_count_one ctx ~script_hash =
  if
    List.exists
      (fun fact -> same_ident fact.proven_count_one_script_hash script_hash)
      ctx.proven_output_script_count_ones
  then ctx
  else
    {
      ctx with
      proven_output_script_count_ones =
        { proven_count_one_script_hash = script_hash }
        :: ctx.proven_output_script_count_ones;
    }

let selected_script_hash_operand ctx = function
  | OpIdentifier script_hash
      when List.exists (same_ident script_hash) ctx.select_script_names ->
      Some script_hash
  | _ -> None

let output_script_count_one_proven ctx hash_op =
  match hash_op with
  | OpIdentifier script_hash ->
      List.exists
        (fun fact -> same_ident fact.proven_count_one_script_hash script_hash)
        ctx.proven_output_script_count_ones
  | _ -> false

let rec stmt_requires_indexed_txout_fields txinfo_idx n stmt =
  let here =
    match indexed_txout_field_stmt_cache_spec stmt.node with
    | Some (idx, pos) -> idx = txinfo_idx && pos = n
    | None -> false
  in
  here
  || match stmt.node with
     | IfStmt { then_stmts; else_stmts; _ } ->
         stmts_require_indexed_txout_fields txinfo_idx n then_stmts
         || Option.fold ~none:false
              ~some:(stmts_require_indexed_txout_fields txinfo_idx n)
              else_stmts
     | EvaluateStmt { when_clauses; when_other; _ } ->
         List.exists
           (fun (_voc, stmts) ->
              stmts_require_indexed_txout_fields txinfo_idx n stmts)
           when_clauses
         || Option.fold ~none:false
              ~some:(stmts_require_indexed_txout_fields txinfo_idx n)
              when_other
     | EvaluateMatchingStmt { arms; when_other; _ } ->
         List.exists
           (fun arm ->
              stmts_require_indexed_txout_fields txinfo_idx n arm.arm_stmts)
           arms
         || Option.fold ~none:false
              ~some:(stmts_require_indexed_txout_fields txinfo_idx n)
              when_other
     | PerformStmt
         (PerformVarying { body; _ } | PerformUntil { body; _ }
         | PerformVaryingMap { body; _ }) ->
         stmts_require_indexed_txout_fields txinfo_idx n body
     | PerformStmt (PerformParagraph _ | PerformThru _) -> false
     | SearchStmt (SearchBasic { at_end; when_clauses; _ }) ->
         stmts_require_indexed_txout_fields txinfo_idx n at_end
         || List.exists
              (fun (_cond, stmts) ->
                 stmts_require_indexed_txout_fields txinfo_idx n stmts)
              when_clauses
     | SearchStmt (SearchAll { at_end; when_clause = _, stmts; _ }) ->
         stmts_require_indexed_txout_fields txinfo_idx n at_end
         || stmts_require_indexed_txout_fields txinfo_idx n stmts
     | _ -> false

and stmts_require_indexed_txout_fields txinfo_idx n stmts =
  List.exists (stmt_requires_indexed_txout_fields txinfo_idx n) stmts

let continuing_clause_requires_output_fields = function
  | ContinuingCount _ -> false
  | ContinuingDatumConstr _ | ContinuingDatumFrom _ | ContinuingValue _ -> true

let proven_script_hash_matches id = function
  | Some proven -> same_ident id proven
  | None -> false

let rec assert_requires_output_fields_after_count_proof n proven_script_hash =
  function
  | AssertWithReason (inner, _) ->
      assert_requires_output_fields_after_count_proof n proven_script_hash inner
  | AssertOutputAtScriptHash (pos, id) ->
      pos = n
      && not (proven_script_hash_matches id proven_script_hash)
  | AssertContinuingOutput (pos, id, clauses) ->
      pos = n
      && (not
            (proven_script_hash_matches id proven_script_hash)
          || List.exists continuing_clause_requires_output_fields clauses)
  | AssertOutputHasValue (pos, _)
  | AssertOutputHasDatum (pos, _)
  | AssertOutputDatumConstr (pos, _, _)
  | AssertOutputDatumFrom (pos, _, _) ->
      pos = n
  | AssertOutputMatches _
  | AssertMintedValue _
  | AssertTxInputAtScriptHash _ ->
      false

let rec stmt_requires_output_fields_after_count_proof n proven_script_hash stmt =
  let here =
    match stmt.node with
    | AssertStmt atype ->
        assert_requires_output_fields_after_count_proof
          n proven_script_hash atype
    | CallStmt _ | MoveStmt _ -> (
        match indexed_txout_field_stmt_cache_spec stmt.node with
        | Some (idx, pos) ->
            idx = Cabol_common.Plutus_v3.TxInfo.outputs && pos = n
        | None -> false)
    | _ -> false
  in
  here
  || match stmt.node with
     | IfStmt { then_stmts; else_stmts; _ } ->
         stmts_require_output_fields_after_count_proof
           n proven_script_hash then_stmts
         || Option.fold ~none:false
              ~some:
                (stmts_require_output_fields_after_count_proof
                   n proven_script_hash)
              else_stmts
     | EvaluateStmt { when_clauses; when_other; _ } ->
         List.exists
           (fun (_voc, stmts) ->
              stmts_require_output_fields_after_count_proof
                n proven_script_hash stmts)
           when_clauses
         || Option.fold ~none:false
              ~some:
                (stmts_require_output_fields_after_count_proof
                   n proven_script_hash)
              when_other
     | EvaluateMatchingStmt { arms; when_other; _ } ->
         List.exists
           (fun arm ->
              stmts_require_output_fields_after_count_proof
                n proven_script_hash arm.arm_stmts)
           arms
         || Option.fold ~none:false
              ~some:
                (stmts_require_output_fields_after_count_proof
                   n proven_script_hash)
              when_other
     | PerformStmt
         (PerformVarying { body; _ } | PerformUntil { body; _ }
         | PerformVaryingMap { body; _ }) ->
         stmts_require_output_fields_after_count_proof
           n proven_script_hash body
     | PerformStmt (PerformParagraph _ | PerformThru _) -> false
     | SearchStmt (SearchBasic { at_end; when_clauses; _ }) ->
         stmts_require_output_fields_after_count_proof
           n proven_script_hash at_end
         || List.exists
              (fun (_cond, stmts) ->
                 stmts_require_output_fields_after_count_proof
                   n proven_script_hash stmts)
              when_clauses
     | SearchStmt (SearchAll { at_end; when_clause = _, stmts; _ }) ->
         stmts_require_output_fields_after_count_proof
           n proven_script_hash at_end
         || stmts_require_output_fields_after_count_proof
              n proven_script_hash stmts
     | _ -> false

and stmts_require_output_fields_after_count_proof n proven_script_hash stmts =
  List.exists
    (stmt_requires_output_fields_after_count_proof n proven_script_hash)
    stmts

let try_reject_guard_fusion ctx producer_stmt if_stmt rest_after rest_thunk =
  match producer_stmt.node, if_stmt.node with
  | CallStmt call,
    IfStmt { condition; then_stmts = [reject_stmt]; else_stmts = None } ->
      (match call.returning, reject_stmt.node with
       | Some result, RejectStmt reason
            when not (stmts_mention result rest_after) ->
           let mk_guard check_term =
             let rest_term = rest_thunk ctx in
             Some (TIf (check_term, rest_term, TError (reject_message reason)))
           in
           let mk_guard_with_ctx check_term next_ctx =
             let rest_term = rest_thunk next_ctx in
             Some (TIf (check_term, rest_term, TError (reject_message reason)))
           in
           let bounded_exact txinfo_idx expected build =
             match
               Transform_v3_helpers.txinfo_occurs_bound
                 ctx.linkage_records txinfo_idx
             with
             | Some limit when expected >= 0 && expected <= limit ->
                 Some (build limit expected)
             | _ -> None
           in
           let bounded_sum_guard txinfo_idx build_sum =
             match exact_count_reject_value result condition with
             | Some expected ->
                 (match
                    Transform_v3_helpers.txinfo_occurs_bound
                      ctx.linkage_records txinfo_idx
                  with
                  | Some limit ->
                      let check =
                        Utils.with_stmt_loc producer_stmt.loc (fun () ->
                          build_sum limit
                          |> fun sum_term ->
                          integer_equals_literal_term sum_term expected)
                      in
                      mk_guard check
                  | None -> None)
             | None -> None
           in
           let bounded_script_sum_guard txinfo_idx hash_op policy_op name_op
               build_lovelace build_asset =
             (* CBL-88 (ADDENDUM 12(1)): the script hash is 28 bytes;
                the currency symbol is 28 bytes, the token name at
                most 32; both empty is the Ada lovelace leg. *)
             Transform_expr.check_cbl88_hash_operand ctx
               ~slot:(Transform_expr.Cbl88_fixed 28)
               ~what:"value sum at script (28-byte script hash)"
               hash_op;
             Transform_expr.check_cbl88_policy_name_operands ctx
               ~what:"value sum at script" policy_op name_op;
             bounded_sum_guard txinfo_idx (fun limit ->
               let hash_data_term =
                 Transform_expr.lift_operand_to_data ctx hash_op
               in
               let policy_data_term =
                 Transform_expr.lift_operand_to_data ctx policy_op
               in
               let name_data_term =
                 Transform_expr.lift_operand_to_data ctx name_op
               in
               if is_empty_literal_operand policy_op
                  && is_empty_literal_operand name_op then
                 build_lovelace ~hash_data_term limit
               else
                 build_asset
                   ~hash_data_term ~policy_data_term ~name_data_term limit)
           in
           let call_name =
             match call.call_target with
             | CallLiteral name -> Some (String.lowercase_ascii name)
             | CallIdentifier _ -> None
           in
           (match call_name, call.using_params with
            | Some "count-tx-inputs-at-script", [hash_op] ->
                (match exact_count_reject_value result condition with
                 | Some expected ->
                    bounded_exact
                      Cabol_common.Plutus_v3.TxInfo.inputs
                      expected
                      (fun limit expected ->
                        let check =
                          Utils.with_stmt_loc producer_stmt.loc (fun () ->
                            (* CBL-88 (ADDENDUM 12(1)): the script hash
                               is 28 bytes. *)
                            Transform_expr.check_cbl88_hash_operand ctx
                              ~slot:(Transform_expr.Cbl88_fixed 28)
                              ~what:
                                "COUNT-TX-INPUTS-AT-SCRIPT (28-byte script \
                                 hash)"
                              hash_op;
                            let hash_data_term =
                              Transform_expr.lift_operand_to_data ctx hash_op
                            in
                            Transform_v3_helpers
                              .bounded_inputs_at_script_count_equals_lookup
                              ctx ~hash_data_term ~expected limit)
                        in
                        let should_cache_input_fields =
                          expected = 1
                          && limit = 1
                          && Transform_v3_helpers.cached_indexed_txout_fields
                               ctx Cabol_common.Plutus_v3.TxInfo.inputs 0
                             = None
                          && stmts_require_indexed_txout_fields
                               Cabol_common.Plutus_v3.TxInfo.inputs 0
                               rest_after
                        in
                        if should_cache_input_fields then
                          let cache_var =
                            fresh_var
                              (indexed_txout_fields_cache_prefix
                                 Cabol_common.Plutus_v3.TxInfo.inputs)
                          in
                          let cache = {
                            txout_fields_txinfo_field_index =
                              Cabol_common.Plutus_v3.TxInfo.inputs;
                            txout_fields_position = 0;
                            txout_fields_var = cache_var;
                          } in
                          let cached_ctx = {
                            ctx with
                            indexed_txout_fields_caches =
                              cache :: ctx.indexed_txout_fields_caches;
                          } in
                          let rest_term = rest_thunk cached_ctx in
                          Some
                            (Utils.with_stmt_loc producer_stmt.loc (fun () ->
                               let hash_data_term =
                                 Transform_expr.lift_operand_to_data
                                   ctx hash_op
                               in
                               Transform_v3_helpers
                                 .input_zero_at_script_exact_one_guard_with_fields
                                 ctx ~hash_data_term ~fields_var:cache_var
                                 ~success_term:rest_term
                                 ~failure_term:
                                   (TError (reject_message reason))))
                        else
                          mk_guard check)
                     |> Option.join
                 | None -> None)
            | Some "count-tx-outputs-at-script", [hash_op] ->
                (match exact_count_reject_value result condition with
                 | Some expected ->
                    bounded_exact
                      Cabol_common.Plutus_v3.TxInfo.outputs
                      expected
                      (fun limit expected ->
                        let check =
                          Utils.with_stmt_loc producer_stmt.loc (fun () ->
                            (* CBL-88 (ADDENDUM 12(1)): the script hash
                               is 28 bytes. *)
                            Transform_expr.check_cbl88_hash_operand ctx
                              ~slot:(Transform_expr.Cbl88_fixed 28)
                              ~what:
                                "COUNT-TX-OUTPUTS-AT-SCRIPT (28-byte script \
                                 hash)"
                              hash_op;
                            let hash_data_term =
                              Transform_expr.lift_operand_to_data ctx hash_op
                            in
                            Transform_v3_helpers
                              .bounded_outputs_at_script_count_equals_lookup
                              ctx ~hash_data_term ~expected limit)
                        in
                        let selected_script_hash =
                          selected_script_hash_operand ctx hash_op
                        in
                        let proven_script_hash =
                          match selected_script_hash with
                          | Some script_hash
                              when expected = 1 && limit = 1 ->
                              Some script_hash
                          | _ -> None
                        in
                        let next_ctx =
                          let count_ctx =
                            match selected_script_hash with
                            | Some script_hash when expected = 1 ->
                                context_with_proven_output_script_count_one
                                  ctx ~script_hash
                            | _ -> ctx
                          in
                          match proven_script_hash with
                          | Some script_hash ->
                              context_with_proven_output_script_hash count_ctx
                                ~index:0 ~script_hash
                          | None -> count_ctx
                        in
                        let should_cache_output_fields =
                          expected = 1
                          && limit = 1
                          && Transform_v3_helpers.cached_indexed_txout_fields
                               ctx Cabol_common.Plutus_v3.TxInfo.outputs 0
                             = None
                          && stmts_require_output_fields_after_count_proof
                               0 proven_script_hash rest_after
                        in
                        if should_cache_output_fields then
                          let cache_var =
                            fresh_var
                              (indexed_txout_fields_cache_prefix
                                 Cabol_common.Plutus_v3.TxInfo.outputs)
                          in
                          let cache = {
                            txout_fields_txinfo_field_index =
                              Cabol_common.Plutus_v3.TxInfo.outputs;
                            txout_fields_position = 0;
                            txout_fields_var = cache_var;
                          } in
                          let cached_ctx = {
                            next_ctx with
                            indexed_txout_fields_caches =
                              cache :: next_ctx.indexed_txout_fields_caches;
                          } in
                          let rest_term = rest_thunk cached_ctx in
                          Some
                            (Utils.with_stmt_loc producer_stmt.loc (fun () ->
                               let hash_data_term =
                                 Transform_expr.lift_operand_to_data
                                   ctx hash_op
                               in
                               Transform_v3_helpers
                                 .output_zero_at_script_exact_one_guard_with_fields
                                 ctx ~hash_data_term ~fields_var:cache_var
                                 ~success_term:rest_term
                                 ~failure_term:
                                   (TError (reject_message reason))))
                        else
                          mk_guard_with_ctx check next_ctx)
                     |> Option.join
                 | None -> None)
            | Some "count-tx-outputs-at-address-with-lovelace-at-least",
              [address_op; minimum_op]
                when rejects_when_count_below_one result condition ->
                (match
                   Transform_v3_helpers.txinfo_occurs_bound
                     ctx.linkage_records
                     Cabol_common.Plutus_v3.TxInfo.outputs
                 with
                 | Some limit ->
                     let check =
                       Utils.with_stmt_loc producer_stmt.loc (fun () ->
                         let address_data_term =
                           Transform_expr.lift_operand_to_data ctx address_op
                         in
                         let minimum_term =
                           minimum_operand_term ctx minimum_op
                         in
                         Transform_v3_helpers
                           .bounded_outputs_at_address_lovelace_at_least_exists_lookup
                           ctx ~address_data_term ~minimum_term limit)
                     in
                     mk_guard check
                 | None -> None)
            | Some "sum-input-value-at-script",
              [hash_op; policy_op; name_op] ->
                bounded_script_sum_guard
                  Cabol_common.Plutus_v3.TxInfo.inputs
                  hash_op policy_op name_op
                  (Transform_v3_helpers
                   .bounded_sum_input_lovelace_at_script_lookup ctx)
                  (Transform_v3_helpers
                   .bounded_sum_input_value_at_script_lookup ctx)
            | Some "sum-output-value-at-script",
              [hash_op; policy_op; name_op]
                when is_empty_literal_operand policy_op
                     && is_empty_literal_operand name_op
                     && output_script_count_one_proven ctx hash_op -> (
                match
                  ( not_equal_reject_other_expr result condition,
                    Transform_v3_helpers.txinfo_occurs_bound
                      ctx.linkage_records Cabol_common.Plutus_v3.TxInfo.outputs )
                with
                | Some expected_expr, Some limit ->
                    let check =
                      Utils.with_stmt_loc producer_stmt.loc (fun () ->
                        let hash_data_term =
                          Transform_expr.lift_operand_to_data ctx hash_op
                        in
                        let expected_term = integer_expr_term ctx expected_expr in
                        Transform_v3_helpers
                          .bounded_single_output_lovelace_at_script_equals_lookup
                          ctx ~hash_data_term ~expected_term limit)
                    in
                    mk_guard check
                | _ -> None)
            | Some "sum-output-value-at-script",
              [hash_op; policy_op; name_op] ->
                bounded_script_sum_guard
                  Cabol_common.Plutus_v3.TxInfo.outputs
                  hash_op policy_op name_op
                  (Transform_v3_helpers
                   .bounded_sum_output_lovelace_at_script_lookup ctx)
                  (Transform_v3_helpers
                   .bounded_sum_output_value_at_script_lookup ctx)
            | Some "sum-output-value-at-address",
              [address_op; policy_op; name_op] ->
                bounded_sum_guard
                  Cabol_common.Plutus_v3.TxInfo.outputs
                  (fun limit ->
                    let address_data_term =
                      Transform_expr.lift_operand_to_data ctx address_op
                    in
                    if is_empty_literal_operand policy_op
                       && is_empty_literal_operand name_op then
                      Transform_v3_helpers
                        .bounded_sum_output_lovelace_at_address_lookup
                        ctx ~address_data_term limit
                    else
                      let policy_data_term =
                        Transform_expr.lift_operand_to_data ctx policy_op
                      in
                      let name_data_term =
                        Transform_expr.lift_operand_to_data ctx name_op
                      in
                      Transform_v3_helpers
                        .bounded_sum_output_value_at_address_lookup
                        ctx ~address_data_term ~policy_data_term
                        ~name_data_term limit)
            | _ -> None)
       | _ -> None)
  | MoveStmt
      ( { node = OpFunctionCall (function_name, function_args); _ },
        OpIdentifier result ),
    IfStmt { condition; then_stmts = [reject_stmt]; else_stmts = None } ->
      (match reject_stmt.node with
       | RejectStmt reason when not (stmts_mention result rest_after) ->
           let mk_guard asset_term expected =
             let check =
               Utils.with_stmt_loc producer_stmt.loc (fun () ->
                 integer_equals_literal_term asset_term expected)
             in
             let rest_term = rest_thunk ctx in
             Some (TIf (check, rest_term, TError (reject_message reason)))
           in
           let guard_asset_value asset_term =
             match exact_count_reject_value result condition with
             | Some expected -> mk_guard asset_term expected
             | None -> None
           in
           let function_name = String.uppercase_ascii function_name in
           (match function_name, function_args with
            | ("VALUE-OF-INPUT-ASSET" | "VALUE_OF_INPUT_ASSET"),
              [OpInteger n; policy_op; name_op] ->
                guard_asset_value
                  (indexed_asset_value_lookup ctx
                     Cabol_common.Plutus_v3.TxInfo.inputs n policy_op name_op)
            | ("VALUE-OF-OUTPUT-ASSET" | "VALUE_OF_OUTPUT_ASSET"),
              [OpInteger n; policy_op; name_op] ->
                guard_asset_value
                  (indexed_asset_value_lookup ctx
                     Cabol_common.Plutus_v3.TxInfo.outputs n policy_op name_op)
            | ("VALUE-OF-MINT-ASSET" | "VALUE_OF_MINT_ASSET"),
              [policy_op; name_op] ->
                guard_asset_value
                  (mint_asset_value_lookup ctx policy_op name_op)
            | _ -> None)
       | _ -> None)
  | ComputeStmt
      { dest; dest_rounded = false; extra_dests = []; extra_rounded = []; expr;
        on_size_error = None; not_on_size_error = None },
    IfStmt { condition; then_stmts = [reject_stmt]; else_stmts = None } ->
      (match reject_stmt.node with
       | RejectStmt reason when not (stmts_mention dest rest_after) ->
           (match condition_with_computed_expr dest expr condition with
            | Some fused_condition ->
                let check =
                  Utils.with_stmt_loc producer_stmt.loc (fun () ->
                    Transform_expr.transform_condition ~position:"IF" ctx
                      fused_condition)
                in
                let rest_term = rest_thunk ctx in
                Some (TIf (check, TError (reject_message reason), rest_term))
            | None -> None)
       | _ -> None)
  | _ -> None

let try_output_script_count_one_value_guard_fusion ctx
    count_stmt count_if_stmt sum_stmt sum_if_stmt rest_after rest_thunk =
  match count_stmt.node, sum_stmt.node with
  | CallStmt count_call, CallStmt sum_call -> (
      match
        ( literal_call_name count_call,
          literal_call_name sum_call,
          count_call.returning,
          sum_call.returning,
          count_call.using_params,
          sum_call.using_params,
          reject_if_payload count_if_stmt,
          reject_if_payload sum_if_stmt )
      with
      | ( Some "count-tx-outputs-at-script",
          Some "sum-output-value-at-script",
          Some count_result,
          Some sum_result,
          [count_hash_op],
          [sum_hash_op; policy_op; name_op],
          Some (count_condition, count_reason),
          Some (sum_condition, sum_reason) )
        when operand_equal count_hash_op sum_hash_op
             && not (is_empty_literal_operand policy_op)
             && not (is_empty_literal_operand name_op)
             && Option.is_some
                  (Transform_v3_helpers.output_value_map_bounds
                     ctx.linkage_records)
             && not (stmts_mention count_result
                       (sum_stmt :: sum_if_stmt :: rest_after))
             && not (stmts_mention sum_result rest_after) -> (
          (* CBL-88 (ADDENDUM 12(1)): the script hash is 28 bytes;
             the currency symbol is 28 bytes, the token name at most
             32. Runs under the count statement span. *)
          Utils.with_stmt_loc count_stmt.loc (fun () ->
              Transform_expr.check_cbl88_hash_operand ctx
                ~slot:(Transform_expr.Cbl88_fixed 28)
                ~what:
                  "CALL \"count-tx-outputs-at-script\" script hash (28 \
                   bytes)"
                count_hash_op;
              Transform_expr.check_cbl88_policy_name_operands ctx
                ~what:"CALL \"sum-output-value-at-script\"" policy_op
                name_op);
          match
            ( exact_count_reject_value count_result count_condition,
              exact_count_reject_value sum_result sum_condition,
              Transform_v3_helpers.txinfo_occurs_bound
                ctx.linkage_records Cabol_common.Plutus_v3.TxInfo.outputs )
          with
          | Some 1, Some expected, Some limit
              when expected >= 0 && expected <= max_int ->
              let status =
                Utils.with_stmt_loc count_stmt.loc (fun () ->
                  let hash_data_term =
                    Transform_expr.lift_operand_to_data ctx count_hash_op
                  in
                  let policy_data_term =
                    Transform_expr.lift_operand_to_data ctx policy_op
                  in
                  let name_data_term =
                    Transform_expr.lift_operand_to_data ctx name_op
                  in
                  Transform_v3_helpers
                    .bounded_outputs_at_script_count_one_value_status_lookup
                    ctx ~hash_data_term ~policy_data_term ~name_data_term
                    ~expected limit)
              in
              let status_var =
                fresh_var "sov_count_value_status"
              in
              let is_success =
                fresh_var "sov_count_value_success"
              in
              let is_count_failure =
                fresh_var "sov_count_value_count_failure"
              in
              let k_success = fresh_cont "sov_count_value_success" in
              let k_count = fresh_cont "sov_count_value_count" in
              let rest_term = rest_thunk () in
              Some
                (TLet (status_var, status,
                  TLetCont (k_success, [is_success],
                    TIf (TVar is_success,
                      rest_term,
                      TLetCont (k_count, [is_count_failure],
                        TIf (TVar is_count_failure,
                          TError (reject_message count_reason),
                          TError (reject_message sum_reason)),
                        TPrimApp (PEq,
                          [TVar status_var; mk_value (VInt 1)],
                          k_count))),
                    TPrimApp (PEq,
                      [TVar status_var; mk_value (VInt 0)],
                      k_success))))
          | _ -> None)
      | _ -> None)
  | _ -> None

let try_input_script_two_count_one_guard_fusion ctx
    first_stmt first_if_stmt second_stmt second_if_stmt rest_after rest_thunk =
  match first_stmt.node, second_stmt.node with
  | CallStmt first_call, CallStmt second_call -> (
      match
        ( literal_call_name first_call,
          literal_call_name second_call,
          first_call.returning,
          second_call.returning,
          first_call.using_params,
          second_call.using_params,
          reject_if_payload first_if_stmt,
          reject_if_payload second_if_stmt )
      with
      | ( Some "count-tx-inputs-at-script",
          Some "count-tx-inputs-at-script",
          Some first_result,
          Some second_result,
          [first_hash_op],
          [second_hash_op],
          Some (first_condition, first_reason),
          Some (second_condition, second_reason) )
        when not (stmts_mention first_result
                    (second_stmt :: second_if_stmt :: rest_after))
             && not (stmts_mention second_result rest_after) -> (
          match
            ( exact_count_reject_value first_result first_condition,
              exact_count_reject_value second_result second_condition,
              Transform_v3_helpers.txinfo_occurs_bound
                ctx.linkage_records Cabol_common.Plutus_v3.TxInfo.inputs )
          with
          | Some 1, Some 1, Some 2 ->
              (* CBL-88 (ADDENDUM 12(1)): each script hash is 28
                 bytes. Runs under the first statement span. *)
              Utils.with_stmt_loc first_stmt.loc (fun () ->
                  Transform_expr.check_cbl88_hash_operand ctx
                    ~slot:(Transform_expr.Cbl88_fixed 28)
                    ~what:
                      "CALL \"count-tx-inputs-at-script\" script hash \
                       (28 bytes)"
                    first_hash_op;
                  Transform_expr.check_cbl88_hash_operand ctx
                    ~slot:(Transform_expr.Cbl88_fixed 28)
                    ~what:
                      "CALL \"count-tx-inputs-at-script\" script hash \
                       (28 bytes)"
                    second_hash_op);
              let status =
                Utils.with_stmt_loc first_stmt.loc (fun () ->
                  let first_hash_data_term =
                    Transform_expr.lift_operand_to_data ctx first_hash_op
                  in
                  let second_hash_data_term =
                    Transform_expr.lift_operand_to_data ctx second_hash_op
                  in
                  Transform_v3_helpers
                    .bounded_two_inputs_at_script_count_one_status_lookup
                    ctx ~first_hash_data_term ~second_hash_data_term)
              in
              let status_var =
                fresh_var "cti_two_count_status"
              in
              let is_success =
                fresh_var "cti_two_count_success"
              in
              let is_first_failure =
                fresh_var "cti_two_count_first_failure"
              in
              let k_success = fresh_cont "cti_two_count_success" in
              let k_first = fresh_cont "cti_two_count_first" in
              let rest_term = rest_thunk () in
              Some
                (TLet (status_var, status,
                  TLetCont (k_success, [is_success],
                    TIf (TVar is_success,
                      rest_term,
                      TLetCont (k_first, [is_first_failure],
                        TIf (TVar is_first_failure,
                          TError (reject_message first_reason),
                          TError (reject_message second_reason)),
                        TPrimApp (PEq,
                          [TVar status_var; mk_value (VInt 1)],
                          k_first))),
                    TPrimApp (PEq,
                      [TVar status_var; mk_value (VInt 0)],
                      k_success))))
          | _ -> None)
      | _ -> None)
  | _ -> None

let try_input_script_two_count_output_value_guard_fusion ctx
    first_stmt first_if_stmt second_stmt second_if_stmt output_stmt
    output_if_stmt value_stmt value_if_stmt rest_after rest_thunk =
  match first_stmt.node, second_stmt.node, output_stmt.node, value_stmt.node with
  | CallStmt first_call, CallStmt second_call, CallStmt output_call,
    CallStmt value_call -> (
      match
        ( literal_call_name first_call,
          literal_call_name second_call,
          literal_call_name output_call,
          literal_call_name value_call,
          first_call.returning,
          second_call.returning,
          output_call.returning,
          value_call.returning,
          first_call.using_params,
          second_call.using_params,
          output_call.using_params,
          value_call.using_params,
          reject_if_payload first_if_stmt,
          reject_if_payload second_if_stmt,
          reject_if_payload output_if_stmt,
          reject_if_payload value_if_stmt )
      with
      | ( Some "count-tx-inputs-at-script",
          Some "count-tx-inputs-at-script",
          Some "count-tx-outputs-at-script",
          Some "sum-input-value-at-script",
          Some first_result,
          Some second_result,
          Some output_result,
          Some value_result,
          [first_hash_op],
          [second_hash_op],
          [output_hash_op],
          [value_hash_op; policy_op; name_op],
          Some (first_condition, first_reason),
          Some (second_condition, second_reason),
          Some (output_condition, output_reason),
          Some (value_condition, value_reason) ) ->
          let value_for_first =
            if operand_equal value_hash_op first_hash_op then
              Some true
            else if operand_equal value_hash_op second_hash_op then
              Some false
            else
              None
          in
          let first_rest =
            second_stmt :: second_if_stmt :: output_stmt :: output_if_stmt ::
            value_stmt :: value_if_stmt :: rest_after
          in
          let second_rest =
            output_stmt :: output_if_stmt :: value_stmt :: value_if_stmt ::
            rest_after
          in
          let output_rest = value_stmt :: value_if_stmt :: rest_after in
          if Option.is_none value_for_first
             || is_empty_literal_operand policy_op
             || is_empty_literal_operand name_op
             || Option.is_none
                  (Transform_v3_helpers.input_value_map_bounds
                     ctx.linkage_records)
             || stmts_mention first_result first_rest
             || stmts_mention second_result second_rest
             || stmts_mention output_result output_rest
             || stmts_mention value_result rest_after
          then None
          else (
            match
              ( exact_count_reject_value first_result first_condition,
                exact_count_reject_value second_result second_condition,
                exact_count_reject_value output_result output_condition,
                exact_count_reject_value value_result value_condition,
                Transform_v3_helpers.txinfo_occurs_bound
                  ctx.linkage_records Cabol_common.Plutus_v3.TxInfo.inputs,
                Transform_v3_helpers.txinfo_occurs_bound
                  ctx.linkage_records Cabol_common.Plutus_v3.TxInfo.outputs )
            with
            | Some 1, Some 1, Some 0, Some expected, Some 2,
              Some output_limit
                when expected >= 0 && output_limit >= 0 ->
                let value_for_first =
                  match value_for_first with Some v -> v | None -> false
                in
                (* CBL-88 (ADDENDUM 12(1)): each script hash is 28
                   bytes; the currency symbol is 28 bytes, the token
                   name at most 32. Runs under the first statement
                   span. *)
                Utils.with_stmt_loc first_stmt.loc (fun () ->
                    Transform_expr.check_cbl88_hash_operand ctx
                      ~slot:(Transform_expr.Cbl88_fixed 28)
                      ~what:
                        "CALL \"count-tx-inputs-at-script\" script hash \
                         (28 bytes)"
                      first_hash_op;
                    Transform_expr.check_cbl88_hash_operand ctx
                      ~slot:(Transform_expr.Cbl88_fixed 28)
                      ~what:
                        "CALL \"count-tx-inputs-at-script\" script hash \
                         (28 bytes)"
                      second_hash_op;
                    Transform_expr.check_cbl88_policy_name_operands ctx
                      ~what:"CALL \"sum-input-value-at-script\"" policy_op
                      name_op);
                Utils.with_stmt_loc output_stmt.loc (fun () ->
                    Transform_expr.check_cbl88_hash_operand ctx
                      ~slot:(Transform_expr.Cbl88_fixed 28)
                      ~what:
                        "CALL \"count-tx-outputs-at-script\" script hash \
                         (28 bytes)"
                      output_hash_op);
                let status =
                  Utils.with_stmt_loc first_stmt.loc (fun () ->
                    let first_hash_data_term =
                      Transform_expr.lift_operand_to_data ctx first_hash_op
                    in
                    let second_hash_data_term =
                      Transform_expr.lift_operand_to_data ctx second_hash_op
                    in
                    let policy_data_term =
                      Transform_expr.lift_operand_to_data ctx policy_op
                    in
                    let name_data_term =
                      Transform_expr.lift_operand_to_data ctx name_op
                    in
                    Transform_v3_helpers
                      .bounded_two_inputs_at_script_count_one_value_status_lookup
                      ctx ~first_hash_data_term ~second_hash_data_term
                      ~value_for_first ~policy_data_term ~name_data_term
                      ~expected)
                in
                let output_check =
                  Utils.with_stmt_loc output_stmt.loc (fun () ->
                    let output_hash_data_term =
                      Transform_expr.lift_operand_to_data ctx output_hash_op
                    in
                    Transform_v3_helpers
                      .bounded_outputs_at_script_count_equals_lookup
                      ctx ~hash_data_term:output_hash_data_term
                      ~expected:0 output_limit)
                in
                let status_var = fresh_var "cti_two_value_status" in
                let is_first_failure =
                  fresh_var "cti_two_value_first_failure"
                in
                let is_second_failure =
                  fresh_var "cti_two_value_second_failure"
                in
                let is_value_failure =
                  fresh_var "cti_two_value_value_failure"
                in
                let k_first = fresh_cont "cti_two_value_first" in
                let k_second = fresh_cont "cti_two_value_second" in
                let k_value = fresh_cont "cti_two_value_value" in
                let rest_term = rest_thunk () in
                let after_input_counts =
                  TIf (output_check,
                    TLetCont (k_value, [is_value_failure],
                      TIf (TVar is_value_failure,
                        TError (reject_message value_reason),
                        rest_term),
                      TPrimApp (PEq,
                        [TVar status_var; mk_value (VInt 3)],
                        k_value)),
                    TError (reject_message output_reason))
                in
                Some
                  (TLet (status_var, status,
                    TLetCont (k_first, [is_first_failure],
                      TIf (TVar is_first_failure,
                        TError (reject_message first_reason),
                        TLetCont (k_second, [is_second_failure],
                          TIf (TVar is_second_failure,
                            TError (reject_message second_reason),
                            after_input_counts),
                          TPrimApp (PEq,
                            [TVar status_var; mk_value (VInt 2)],
                            k_second))),
                      TPrimApp (PEq,
                        [TVar status_var; mk_value (VInt 1)],
                        k_first))))
            | _ -> None)
      | _ -> None)
  | _ -> None

(* {1 Loop accumulator helpers and PERFORM transforms}

   Moved to {!Transform_perform}. The functions there take a
   [transform_stmts] callback so they can live outside the mutual
   recursion group. *)

(* {1 Statement transforms}

   The mutual recursion group: all functions that directly or indirectly
   call [transform_stmts] are connected via [let rec ... and ...]. *)

(** Lane 86 (user decision 2026-11-13: ON SIZE ERROR follows COBOL).

    An arithmetic statement carrying ON SIZE ERROR and/or NOT ON SIZE
    ERROR checks its computed result against each receiving field's
    PIC: when the result fits, it is stored and the NOT ON SIZE ERROR
    body runs; when it does not fit, the receiving field keeps its old
    value and the ON SIZE ERROR body runs. Statements without the
    clause keep today's unbounded behaviour byte-for-byte.

    The check (see [size_bound_of_dest], [bind_overflow_bool]):
    - applies only to receivers with a resolvable numeric PIC
      (a 9-digit picture, signed iff it carries S). USAGE DATA
      receivers are not PIC-bounded, so they never size-error; any
      other unresolvable receiver keeps the historical lowering
      (fail-open to today's behaviour);
    - compares the integer result against 10^digits - 1, where digits
      counts the 9/Z/* positions before V plus trailing-P scaling
      (decimal positions never fire: every CABOL value is an integer;
      division truncates toward zero via quotientInteger);
    - treats a negative result into an unsigned picture as a size
      error; a signed picture accepts -(10^digits - 1)..(10^digits - 1);
    - treats a zero divisor in a COMPUTE expression as a size error
      (each [Divide] divisor is hoisted by [size_divisors] into a
      zero check guarding the core: on zero the ON body runs and no
      receiver stores); without the clause division by zero keeps
      today's fault.
    For multi-receiver COMPUTE the expression is evaluated once; each
    receiver is stored iff it fits, and the ON body runs iff any
    receiver overflows (else the NOT body runs). The ON body copy on
    the overflow arm is lowered against the post-store representation
    state (a zero divisor routes to the entry-state copy instead);
    when the arm-end states disagree the following statements are
    lowered once per reaching state (see [lane86_pending_checked]). *)
(* Lane 44 r7 (P6): ADD/SUBTRACT integer builtins need raw integers,
   but an OCCURS element reads as a Data value (every element is stored
   Data-wrapped). A numeric element is UnIData-unwrapped before the
   arithmetic via the shared [array_elem_unwrap_primop]; any other
   operand keeps its term unchanged. Alphanumeric (PIC X/A) elements
   never reach here: the type checker refuses them in either operand
   position first ([TYPE001] via [require_type_safe], before lowering). *)
let with_unwrapped_element_operand ctx op raw_term build =
  match Transform_expr.array_elem_unwrap_primop ctx op with
  | Some PUnIData ->
      let unw = fresh_var "elem_int" in
      let k = fresh_cont "unwrap_elem" in
      TLetCont (k, [unw], build (TVar unw), TPrimApp (PUnIData, [raw_term], k))
  | _ -> build raw_term

(** Lane 86 r3 (review r2 F7): a scalar PIC cell currently holding a
    Data value is unwrapped before checked integer arithmetic exactly
    as array elements are above. The reaching representation (not the
    declaration) decides: [Data] unwraps via [PUnIData] (unIData
    faults fail-safe on non-integers); anything else — including
    [Unknown] — keeps its term byte-for-byte, so bare statements and
    no-clause programs are untouched. [repr] is the reaching
    representation captured BEFORE the arm installs its own
    optimistic integer-store record (which would otherwise shadow the
    incoming value's representation); applied inside the checked
    arm's combiner closure only (never on the historical path), so a
    stashed rest rebuilds the unwrap with its arm. *)
let with_unwrapped_scalar_operand _ctx op ~repr raw_term build =
  let scalar_op =
    match op with
    | Cabol_common.Ast.OpIdentifier _
    | Cabol_common.Ast.OpQualified _
    | Cabol_common.Ast.OpQualifiedMulti _ ->
        true
    | _ -> false
  in
  if scalar_op && repr = Transform_context.Lane76_data then
    let unw = fresh_var "scalar_int" in
    let k = fresh_cont "unwrap_scalar" in
    TLetCont (k, [unw], build (TVar unw), TPrimApp (PUnIData, [raw_term], k))
  else build raw_term

(** Lane 86 r3 (review r2 F7): capture the reaching representations
    of an ADD/SUBTRACT destination and source before the arm installs
    its optimistic integer-store record (see
    [with_unwrapped_scalar_operand]). Reads do not record, so
    capturing right after the operand terms are lowered observes the
    incoming values. *)
let lane86_capture_operand_repr ctx dest src_node =
  ( Transform_expr.lane76_reaching_repr ctx dest,
    Transform_expr.lane76_reaching_repr ctx src_node )

(** Lane 86: PIC capacity of one receiving field. [None] means no
    check applies (unresolvable picture, non-numeric picture, or a
    USAGE DATA receiver): the statement keeps the historical
    lowering. *)
type size_bound = {
  size_digits : int;  (** integer digit positions *)
  size_signed : bool;  (** picture accepts negatives *)
  size_tp : int;
      (** trailing-P count (assumed zeros after the last digit, e.g. 2
          for [9PP]): stored values are multiples of 10^tp, and only
          the leading [size_digits - size_tp] digit positions receive
          digits. Zero for pictures without trailing P. *)
}

(** Lane 86: integer digit positions of a numeric picture: the 9/Z/*
    positions before V, plus trailing-P scaling ([9(3)PPP] holds
    thousands up to 999000. A parenthesised repeat describes
    the immediately preceding symbol only ([99(3)] is four positions,
    like [9(4)]; [9(2)9(3)] is five): unlike
    [Redefines_utils.pic_length] (kept byte-identical for the
    no-clause lowering) the run is NOT multiplied. An interior P is
    one implied zero; a P repeat before the first digit scales below
    1 and contributes nothing.
    Lane 86 r3 (review r2 F4): without an explicit V, a P before the
    first digit puts the assumed decimal point before everything
    (COBOL PICTURE scaling: [PP9] and [P(2)9] hold values below 1),
    so the whole intpart is fractional and contributes zero integer
    positions. With V the point is explicit and the positional count
    below stands.
    Lane 86 r24 (review r22 B1): the caller expands repeats and
    splits the picture at V (or at the editing decimal point [.]);
    floating insertion runs contribute via [Transform_perf.pic_float_digits]. *)
let size_int_digits ~has_v intpart =
  let intpart = Transform_perf.pic_expand_repeats intpart in
  let n = String.length intpart in
  let is_digit = function '9' | 'Z' | '*' -> true | _ -> false in
  let first_dig = ref n in
  let last_dig = ref (-1) in
  for i = 0 to n - 1 do
    if is_digit intpart.[i] then begin
      if i < !first_dig then first_dig := i;
      last_dig := i
    end
  done;
  (* Lane 86 r3 (review r2 F4): a P anywhere before the first digit
     (a leading P block, possibly repeated) puts the assumed decimal
     point before everything when no V is present, so every position
     is fractional: zero integer digits. *)
  let leading_p =
    (not has_v) && !first_dig < n
    && (let rec any i =
          i < !first_dig && (intpart.[i] = 'P' || any (i + 1))
        in
        any 0)
  in
  if leading_p then 0
  else
  let rec scan i acc =
    if i >= n then acc
    else
      let c = intpart.[i] in
      if c = '(' then begin
        let close =
          match String.index_from_opt intpart (i + 1) ')' with
          | Some j -> j
          | None -> n
        in
        let reps =
          match int_of_string_opt (String.sub intpart (i + 1) (close - i - 1)) with
          | Some k when k > 0 -> k
          | _ -> 1
        in
        (* Lane 86 r2 (review r1 B4): the repeat counts its preceding
           symbol only. A digit repeat extends that digit to [reps]
           total; an interior P repeat contributes its [reps] implied
           zeros; a leading P repeat (before the first digit) scales
           below 1; a trailing repeat is counted by [count_p]
           below. *)
        let prev = if i > 0 then intpart.[i - 1] else '(' in
        let add =
          if is_digit prev then reps - 1
          else if prev = 'P' && i - 1 <= !last_dig
            && i - 1 >= !first_dig then reps
          else 0
        in
        scan (min n (close + 1)) (acc + add)
      end
      else if is_digit c then scan (i + 1) (acc + 1)
      else if c = 'P' && i + 1 < n && intpart.[i + 1] = '(' then
        (* The repeat handles this P (see above); it is not also
           counted here. *)
        scan (i + 1) acc
      else if c = 'P' && !first_dig <= i && i <= !last_dig then
        (* Interior implied zero (leading P blocks scale below 1 and
           trailing ones are counted by [count_p]). *)
        scan (i + 1) (acc + 1)
      else scan (i + 1) acc
  in
  let digits = scan 0 0 in
  (* Lane 86 r24 (review r22 B1): floating insertion runs stand in
     for digits alongside the 9/Z/* and P positions. *)
  let digits = digits + Transform_perf.pic_float_digits intpart in
  if !last_dig < 0 then digits
  else
    let rec count_p i pacc =
      if i >= n then pacc
      else if i <= !last_dig then count_p (i + 1) pacc
      else if intpart.[i] = 'P' then
        let reps, next =
          if i + 1 < n && intpart.[i + 1] = '(' then
            let close =
              match String.index_from_opt intpart (i + 2) ')' with
              | Some j -> j
              | None -> n
            in
            let k =
              match int_of_string_opt (String.sub intpart (i + 2) (close - i - 2)) with
              | Some k when k > 0 -> k
              | _ -> 1
            in
            (k, min n (close + 1))
          else (1, i + 1)
        in
        count_p next (pacc + reps)
      else count_p (i + 1) pacc
    in
    digits + count_p 0 0

(* Lane 86 r29: [size_trailing_p] moved to [Transform_perf.pic_trailing_p]. *)

(* Lane 86: exact-power-of-10 by integer arithmetic (a float [10.0 **]
    would round above 2^53; [n] is at most 18 here). *)
(** Lane 86 r29: [int_pow10] now lives in [Transform_utils] (shared
    with the exact engine in [Transform_expr]). *)
let int_pow10 = Utils.int_pow10

(** Lane 86 r24 (review r22 B1/B2): the integer capacity of a
    numeric picture string, from the full COBOL picture-editing
    rules (user decision 2026-11-13): [Some bound] for pictures
    without X/A that carry at least one digit position, [None]
    otherwise. Digit positions are the [9]/[Z]/[*] positions plus
    the floating insertion strings ([$$$], [---], [+++], each
    counting its positions minus one); [B], [0], [/] and [,] are
    insertion characters, not digits. The integer part ends at [V],
    or — for numeric-edited pictures — at the editing decimal point
    [.], so [ZZ9.99] has three integer digits. A picture is signed
    when it carries [S], a [-]/[+] sign symbol, or the [CR]/[DB]
    debit symbols (all of which make a negative result fit, as in
    COBOL); anything else is unsigned, so a negative result is a
    size error per the 2026-11-13 decision. Shared by the receiver
    check ([size_bound_of_dest]) and the with-clause group
    conversion (member pictures). *)
let size_has_sub sub s =
  let ls = String.length s and ln = String.length sub in
  let rec go i =
    if i + ln > ls then false
    else if String.sub s i ln = sub then true
    else go (i + 1)
  in
  ln > 0 && go 0

let size_bound_of_pic pic =
  let upper = String.uppercase_ascii pic in
  let has c = String.contains upper c in
  if has 'X' || has 'A' then None
  else if not (Transform_perf.pic_has_digit_positions upper) then
    (* A picture with no digit position at all carries no numeric
       capacity: no bound (a checked statement into it is refused by
       the B2 rule). The test runs on the whole picture, so a
       fraction-only picture ([.99]) still gets its zero-digit
       bound: 0 fits and every nonzero value is a size error. *)
    None
  else
    let v_at = String.index_opt upper 'V' in
    let has_v = Option.is_some v_at in
    let intpart =
      match v_at with
      | Some i -> String.sub upper 0 i
      | None -> (
          match String.index_opt upper '.' with
          | Some i -> String.sub upper 0 i
          | None -> upper)
    in
    let intpart = Transform_perf.pic_expand_repeats intpart in
    Some
      {
        size_digits = size_int_digits ~has_v intpart;
        size_signed = has 'S' || has '-' || has '+' || size_has_sub "CR" upper
          || size_has_sub "DB" upper;
        size_tp = Transform_perf.pic_trailing_p intpart;
      }

(** Lane 86: numeric-PIC bound of the data item named [name] (working
    storage first, then linkage — the same scope as
    [Transform_expr.find_pic]). [None] when the name carries no
    resolvable numeric picture (group, alphanumeric, unknown) or is a
    USAGE DATA receiver (not PIC-bounded: never a size error); the
    picture case delegates to [size_bound_of_pic]. *)
let size_bound_of_dest ctx name =
  let same n = String.uppercase_ascii n = String.uppercase_ascii name in
  let rec scan entries =
    match entries with
    | [] -> None
    | entry :: rest -> (
        match entry.node with
        | DataDescription d when same d.name -> Some d
        | DataDescription d -> (
            match scan d.subordinates with Some _ as found -> found | None -> scan rest)
        | ConditionName _ -> scan rest)
  in
  let found =
    match scan ctx.working_storage_entries with
    | Some _ as f -> f
    | None ->
        List.find_map
          (fun (_, _, entries) -> scan entries)
          ctx.linkage_records
  in
  match found with
  | None -> None
  | Some d -> (
      match d.usage with
      | Some Data -> None
      | _ -> (
          match d.picture with
          | None -> None
          | Some pic -> size_bound_of_pic pic))

(** Lane 86: bind [max_var] to 10^digits - 1. At most an 18-digit
    literal; wider capacities multiply <= 18-digit literal chunks
    (one PMul per extra chunk), so S9(36)/S9(72) receivers — present
    in the corpus — stay exact without 63-bit overflow. *)
let bind_size_max digits max_var body =
  if digits <= 18 then
    TLet (max_var, mk_value (VInt (int_pow10 digits - 1)), body)
  else
    let rec chunks n = if n <= 18 then [ n ] else 18 :: chunks (n - 18) in
    let rec chain acc_var = function
      | [] -> bind_primop PSub [ mk_var acc_var; mk_value (VInt 1) ] max_var body
      | c :: rest ->
          let p_var = fresh_var "sizep10" in
          TLet (p_var, mk_value (VInt (int_pow10 c)),
            bind_primop PMul [ mk_var acc_var; mk_var p_var ] acc_var (chain acc_var rest))
    in
    match chunks digits with
    | [] -> TLet (max_var, mk_value (VInt 0), body)
    | c :: rest ->
        let acc_var = fresh_var "sizeacc" in
        TLet (acc_var, mk_value (VInt (int_pow10 c)), chain acc_var rest)

(** Lane 86 r3 (review r2 F2): bind [m_var] to 10^digits (the
    truncation modulus). Same chunking as [bind_size_max] above, but
    without the final minus one; kept separate so that helper's
    byte-identical output is untouched. *)
let bind_size_modulus digits m_var body =
  if digits <= 18 then
    TLet (m_var, mk_value (VInt (int_pow10 digits)), body)
  else
    let rec chunks n = if n <= 18 then [ n ] else 18 :: chunks (n - 18) in
    let rec chain acc_var = function
      | [] -> TLet (m_var, mk_var acc_var, body)
      | c :: rest ->
          let p_var = fresh_var "sizep10" in
          TLet (p_var, mk_value (VInt (int_pow10 c)),
            bind_primop PMul [ mk_var acc_var; mk_var p_var ] acc_var (chain acc_var rest))
    in
    match chunks digits with
    | [] -> TLet (m_var, mk_value (VInt 1), body)
    | c :: rest ->
        let acc_var = fresh_var "sizeacc" in
        TLet (acc_var, mk_value (VInt (int_pow10 c)), chain acc_var rest)

(** Lane 86 r6 (review r5 B2): bind the COBOL truncated value of
    [TVar result_var] for [bound] and pass its variable to [body]: the
    low-order digits that fit. Arithmetic results store per the COBOL
    MOVE rules (ISO/IEC 1989: results are stored "according to the
    rules of the MOVE statement"; when the receiving item is unsigned
    "the absolute value of the sending operand is moved"), so a
    negative result into an unsigned picture stores the low-order
    digits of its absolute value ([PMod] of the absolute value, so
    SUBTRACT 1 FROM 0 into PIC 9 stores 1); a signed picture keeps
    the sign of the low-order digits ([PRemainder]). [digits] 0 (a
    below-1 P picture, review r2 F4) truncates everything to 0.
    Lane 86 r8 (review r6 N3): a trailing-P picture stores scaled
    digits: only the leading [size_digits - size_tp] positions
    receive digits and the value is a multiple of 10^size_tp, so the
    truncation is ((|x| / 10^tp) mod 10^d) * 10^tp (7 into 9PP
    stores 0, 700 stores 700). Without trailing P the historical
    terms are built byte-identically. *)
let bind_size_trunc bound result_var body =
  let m_var = fresh_var "sizemod" in
  let t_var = fresh_var "sizetrunc" in
  if bound.size_tp = 0 then
    bind_size_modulus bound.size_digits m_var
      (if bound.size_signed then
         bind_primop PRemainder [ mk_var result_var; mk_var m_var ] t_var
           (body t_var)
       else
         let neg_var = fresh_var "sizetruncneg" in
         let negval_var = fresh_var "sizetruncnegv" in
         let abs_var = fresh_var "sizetruncabs" in
         bind_primop PLt [ mk_var result_var; mk_value (VInt 0) ] neg_var
           (bind_primop PSub [ mk_value (VInt 0); mk_var result_var ]
              negval_var
              (TLet
                 ( abs_var,
                   TIf
                     (mk_var neg_var, mk_var negval_var, mk_var result_var),
                   bind_primop PMod [ mk_var abs_var; mk_var m_var ] t_var
                     (body t_var)))))
  else
    let d = bound.size_digits - bound.size_tp in
    let s_var = fresh_var "sizescale" in
    let q_var = fresh_var "sizescaleq" in
    let u_var = fresh_var "sizetruncu" in
    let abs_of x_var k =
      let neg_var = fresh_var "sizetruncneg" in
      let negval_var = fresh_var "sizetruncnegv" in
      let abs_var = fresh_var "sizetruncabs" in
      bind_primop PLt [ mk_var x_var; mk_value (VInt 0) ] neg_var
        (bind_primop PSub [ mk_value (VInt 0); mk_var x_var ] negval_var
           (TLet
              ( abs_var,
                TIf (mk_var neg_var, mk_var negval_var, mk_var x_var),
                k abs_var)))
    in
    bind_size_modulus d m_var
      (bind_size_modulus bound.size_tp s_var
         (abs_of result_var (fun abs_var ->
              bind_primop PQuotient [ mk_var abs_var; mk_var s_var ] q_var
                (bind_primop PMod [ mk_var q_var; mk_var m_var ] u_var
                   (bind_primop PMul [ mk_var u_var; mk_var s_var ] t_var
                      (if bound.size_signed then
                         let neg_var = fresh_var "sizetruncneg" in
                         let negt_var = fresh_var "sizetruncnegt" in
                         let res_var = fresh_var "sizetruncres" in
                         bind_primop PLt
                           [ mk_var result_var; mk_value (VInt 0) ]
                           neg_var
                           (bind_primop PSub
                              [ mk_value (VInt 0); mk_var t_var ]
                              negt_var
                              (TLet
                                 ( res_var,
                                   TIf
                                     ( mk_var neg_var,
                                       mk_var negt_var,
                                       mk_var t_var ),
                                   body res_var)))
                       else body t_var))))))

(** Lane 86: bind [ovf_var] to the overflow boolean for [TVar result_var]
    against [bound]: result > max OR result < min, where min is
    0 - max for a signed picture and 0 for an unsigned one (a negative
    result into an unsigned picture is a size error, as in COBOL).
    Lane 86 r9 (review r8 B3): a trailing-P picture holds
    10^size_digits - 1 at most. COBOL decimal-point alignment drops
    the low-order digits into the P positions without a size error —
    a size error is high-order loss only (|v| >= 10^(d+tp), where
    size_digits already counts the P positions) — so 949 into
    PIC 9PP fits (stores 900) while 1000 overflows. Without
    trailing P the historical terms are built byte-identically. *)
let bind_overflow_bool bound result_var ovf_var body =
  let max_var = fresh_var "sizemax" in
  let gt_var = fresh_var "sizegt" in
  let lt_var = fresh_var "sizelt" in
  let check max_name min_term =
    bind_primop PLt [ mk_var max_name; mk_var result_var ] gt_var
      (bind_primop PLt [ mk_var result_var; min_term ] lt_var
         (TLet (ovf_var,
            TIf (mk_var gt_var, mk_value (VBool true), mk_var lt_var),
            body)))
  in
  let finish max_name =
    (if bound.size_signed then
       let min_var = fresh_var "sizemin" in
       bind_primop PSub [ mk_value (VInt 0); mk_var max_name ] min_var (check max_name (mk_var min_var))
     else check max_name (mk_value (VInt 0)))
  in
  bind_size_max bound.size_digits max_var (finish max_var)

(** Lane 86 r9 (review r8 B3): whether stores into [bound]
    scale: trailing-P pictures always, and leading-P (below-1)
    pictures (zero integer digits: every non-zero integer is a size
    error and every store truncates to 0 — [bind_size_trunc] already
    computes this via the mod-1 path). Plain pictures keep the
    historical raw store. *)
let lane86_scales bound = bound.size_tp <> 0 || bound.size_digits = 0

(** Lane 86 r9 (review r8 B3): the COBOL fit store of [TVar v]
    for [bound]: without P scaling [fit v] is built verbatim (a
    fitting value needs no truncation, so every plain site keeps
    its historical term byte-for-byte); with P scaling only the
    leading [size_digits - size_tp] positions receive digits and the
    stored value is a multiple of 10^tp, on every path (fit,
    truncation, NOT-only overflow, bare). *)
let lane86_fit_store bound fit v =
  if lane86_scales bound then bind_size_trunc bound v fit else fit v

(** Lane 86 r25 fix (session 4): the ROUNDED fit store of [TVar rval]
    for [bound] with [slots] receiver fraction slots. A below-1
    (leading-P) picture holds a rounded rep of up to [10^slots] - 1,
    so the historical mod-1 truncation (which zeroes every below-1
    store) would destroy a fitting rounded value (1 / 2000 into PP9
    rounds to 1, i.e. 0.001); truncate to the rep width
    [size_digits + slots] instead, like the NOT-only overflow store.
    Trailing-P pictures keep the classic scaled store (rounding at a
    trailing-P receiver already lands on a multiple of 10^tp);
    [slots = 0] keeps the historical store verbatim. *)
let lane86_rounded_fit_store bound slots rval fit =
  if bound.size_tp = 0 && slots > 0 then
    bind_size_trunc
      { bound with size_digits = bound.size_digits + slots }
      rval fit
  else lane86_fit_store bound fit rval

(** Lane 86 r25 (ADDENDUM 14(1)): fraction-digit scale of one numeric
    picture: digit positions after the V (or, for numeric-edited
    pictures, after the editing decimal point [.]), under the r24
    picture rules — repeats expanded, [9]/[Z]/[*] positions, floating
    insertion runs ([pic_float_digits]), and [P]/[0]/[B]/[/] slots
    (each occupies a digit position, like the trailing-P count).
    [V], [S], sign symbols and [,] carry no scale. Pictures without
    an explicit point contribute no fraction — except a leading-P
    picture without V (review r2 F4: the assumed point sits before
    everything, so every slot is fractional). Non-numeric pictures
    ([X]/[A]) contribute zero. *)
(** Lane 86 r29: [lane86_frac_slots], [lane86_frac_part] and [lane86_pic_slots] moved to [Transform_perf] ([pic_frac_slots], [pic_frac_part], [pic_decimal_slots]). *)

(** Lane 86 r29: the decimal-scale engine (receiver rounding, operand scales, exact intermediate, round binder) moved to [Transform_expr]; the ADD/SUBTRACT chain below calls it there. *)

(** Lane 86 r25 (ADDENDUM 14(1)): the ROUNDED value chain for one
    ADD/SUBTRACT receiver: the exact dest+src sum (no division can
    occur — both sides are single operands — so no zero guard is
    needed), rounded at ([slots], [tens]), then [tIf]. [scales] are
    the operand fraction slots; [rnd] carries the pre-minted
    (num, den, rounded, trunc-opt) variable names.
    Lane 86 r29 (ADDENDUM 17(1)): [~mode] selects the store
    discipline — [`Round] keeps the r25 ROUNDED binder, [`Trunc]
    binds truncation toward zero at the same receiver unit (with
    [~abs] for unsigned receivers, COBOL MOVE rules). All downstream
    size checks and stores are shared: the scale-aware capacity
    verdict and the truncation-preserving stores already operate on
    the aligned value. *)
let lane86_addsub_round_chain ~mode ~abs is_add current_val scale_d src_val
    scale_s slots tens (numv, denv, rval) tIf =
  let op = if is_add then Add else Subtract in
  (* A zero-scale side has denominator 1: no pow10 bind, and the
     combiner skips that side's denominator multiply (same static-one
     rule as [lane86_exact]). *)
  let d1v = fresh_var "exd1" and d2v = fresh_var "exd2" in
  let den1, one1 =
    if scale_d = 0 then (mk_value (VInt 1), true) else (TVar d1v, false)
  in
  let den2, one2 =
    if scale_s = 0 then (mk_value (VInt 1), true) else (TVar d2v, false)
  in
  let store numv_t denv_t =
    match mode with
    | `Round ->
        Transform_expr.lane86_bind_round numv_t denv_t slots tens rval
          tIf
    | `Trunc ->
        Transform_expr.lane86_bind_trunc ~abs numv_t denv_t slots tens
          rval tIf
  in
  let body =
    Transform_expr.lane86_exact_combine op current_val den1 one1 src_val den2 one2
      (fun num den _one ->
        TLet (numv, num,
        TLet (denv, den,
        store (TVar numv) (TVar denv))))
  in
  let with_d2 = if scale_s = 0 then body else Transform_expr.lane86_bind_pow10 scale_s d2v body in
  if scale_d = 0 then with_d2 else Transform_expr.lane86_bind_pow10 scale_d d1v with_d2

(** Lane 86 r25 (ADDENDUM 14(1)): bind [ovf_var] to the overflow
    boolean for the ROUNDED value [result_var] against [bound] with
    [extra_digits] capacity positions past the integer digits (the
    receiver's fraction slots, or its trailing-P count): overflow iff
    [|result| >= 10^(digits + extra)] (plus the picture sign rule).
    With [extra_digits = 0] this is the classic capacity check, so
    integer receivers keep the classic verdict on the rounded value —
    and the size clause keeps using the ROUNDED value. *)
let bind_rounded_overflow_bool bound extra_digits result_var ovf_var body =
  let max_var = fresh_var "sizemax" in
  let gt_var = fresh_var "sizegt" in
  let lt_var = fresh_var "sizelt" in
  let check max_name min_term =
    bind_primop PLt [ mk_var max_name; mk_var result_var ] gt_var
      (bind_primop PLt [ mk_var result_var; min_term ] lt_var
         (TLet (ovf_var,
            TIf (TVar gt_var, mk_value (VBool true), TVar lt_var),
            body)))
  in
  let finish max_name =
    (if bound.size_signed then
       let min_var = fresh_var "sizemin" in
       bind_primop PSub [ mk_value (VInt 0); mk_var max_name ] min_var (check max_name (mk_var min_var))
     else check max_name (mk_value (VInt 0)))
  in
  bind_size_max (bound.size_digits + extra_digits) max_var (finish max_var)

(** Lane 86 r2 (review r1 B2): bind the loop arm flag when a loop is
    lowering a single-statement body. [is_ovf] selects the literal:
    overflow arms bind [true], fit arms [false]. Outside such a
    body ([lane86_loop_single] false, all straight-line code) the
    prefix is unchanged and no fresh variable is minted. Inside, the
    flag variable is minted on first use and shared by all arms, so
    no-clause programs (which never reach checked lowering) keep
    byte-identical output. *)
let lane86_flag_wrap ctx is_ovf prefix =
  (* Lane 86 r3 (review r2 F6): also mint inside any loop body or
     paragraph lowering (the arm sink stack is non-empty): a
     statement-level take there records the arm split for the
     enclosing loop exit. Straight-line code keeps the historical
     shape. *)
  if not (!(ctx.lane86_loop_single) || !(ctx.lane86_arm_sinks) <> [])
  then prefix
  else (
    (* Lane 86 r11 (review r9 B3): mark the deepest take lowering in
       this loop-body lowering (see [lane86_take_below]): [flag_wrap]
       fires on every split-producing take lowering, so a custom
       splice above a deep unselected take can refuse instead of
       silently threading stale accumulators. *)
    if !(ctx.lane86_arm_sinks) <> [] then
      ctx.lane86_take_below :=
        max !(ctx.lane86_take_below) !(ctx.lane86_loop_depth);
    let flag =
      match !(ctx.lane86_loop_flag) with
      | Some flag -> flag
      | None ->
          let flag = fresh_var "lane86arm" in
          ctx.lane86_loop_flag := Some flag;
          flag
    in
    TLet (flag, mk_value (VBool is_ovf), prefix))

(** Lane 86: [TIf] selecting [on_body] on overflow of [TVar result_var]
    against [bound], else [fit_body]. The decision variable carries the
    [lane86ck] mark so [splice_kernel] descends two-self checked joins
    (review r1 B3) while leaving no-clause joins alone.
    Lane 86 r3 (review r2 F2): [ovf_store] wraps the overflow arm
    (identity by default). A NOT-only statement passes a truncation
    store: on overflow the receiver gets the truncated value and the
    NOT body is skipped (COBOL: without ON the receiver is not
    preserved). *)
let size_branch ctx bound result_var ?(ovf_store = Fun.id) on_body fit_body =
  let on_body = lane86_flag_wrap ctx true (ovf_store on_body) in
  let fit_body = lane86_flag_wrap ctx false fit_body in
  let ovf = fresh_var "lane86ck" in
  bind_overflow_bool bound result_var ovf (TIf (mk_var ovf, on_body, fit_body))

(** Lane 86 r25 (ADDENDUM 14(1)): the checked overflow branch for a
    ROUNDED ADD/SUBTRACT/COMPUTE receiver: the size check uses the
    ROUNDED value with the scale-aware capacity [|r| >=
    10^(digits + extra_digits)] ([extra_digits] is the receiver's
    fraction slots; 0 for integer and trailing-P receivers, where it
    is the classic capacity). Otherwise the [size_branch] shape (arm
    flags, optional NOT-only store). *)
let size_branch_rounded ctx bound extra_digits result_var ?(ovf_store = Fun.id) on_body fit_body =
  let on_body = lane86_flag_wrap ctx true (ovf_store on_body) in
  let fit_body = lane86_flag_wrap ctx false fit_body in
  let ovf = fresh_var "lane86ck" in
  bind_rounded_overflow_bool bound extra_digits result_var ovf
    (TIf (mk_var ovf, on_body, fit_body))

(** Lane 86 r25 (ADDENDUM 14(1)): the checked overflow branch for one
    ADD/SUBTRACT receiver, classic ([None]) or ROUNDED ([Some _],
    checked with the scale-aware capacity at [slots] fraction digits
    — 0 for integer and trailing-P receivers). [None] keeps every
    historical binding (and artifact) byte-for-byte. *)
let lane86_addsub_check ctx bound rnd slots v ~ovf_store on_body tail =
  match rnd with
  | None -> size_branch ctx bound v ~ovf_store on_body tail
  | Some _ -> size_branch_rounded ctx bound slots v ~ovf_store on_body tail

(** Lane 86: the receiving name whose PIC bounds an ADD/SUBTRACT
    destination ([None] keeps the historical lowering). *)
let size_dest_name = function
  | OpIdentifier id -> Some id
  | OpArrayAccess (arr, _) -> Some arr
  | _ -> None

(** Lane 86 r2: per-arm rest helpers shared with the loop lowerings
    live in [Transform_context] (module-cycle freedom):
    [lane86_norm_state], [lane86_states_agree],
    [take_lane86_pending]. *)

(** Lane 86 r2: statement/rest sequencing shared with the loop
    lowerings lives in [Transform_perform.sequence_stmt_rest]
    (module-cycle freedom). *)

(** Lane 86 r2 (review r1 B2): an ADD/SUBTRACT stash is only sound
    when the stashed combiner closes over its own bindings. The
    array-element unwrap ([with_unwrapped_element_operand]) binds its
    result outside the callback that builds the arm prefixes, but the
    stashed combiner runs later (in the sequencer, outside that
    binder): stashing an arm that reads through an unwrap leaves the
    unwrap variable free (BE-CPS-WF failure, e.g. [elem_int]). Scalar
    destinations with scalar sources never unwrap, so they stash;
    anything array-involved keeps the historical single lowering
    (sound; the suite's array case passes on it). *)
let lane86_addsub_can_stash dest src_node =
  (match dest with
   | OpIdentifier _ -> true
   | OpArrayAccess _ -> false
   | OpQualified _ -> false
   | OpQualifiedMulti _ -> false
   | _ -> false)
  &&
  (match src_node with
   | OpArrayAccess _ -> false
   | _ -> true)

(** Lane 86 r2 (CBL85 r10 loop rests): true iff [op] is a
    WORKING-STORAGE PIC-declared scalar (not linkage, not an array
    access, not a declared USAGE DATA item which carries no PIC).
    Such a source holding a Data value converts (via unwrap) for
    group destinations instead of tripping CBL-85; every other
    Data-valued source still refuses. *)
let lane86_ws_pic_data_source ctx op =
  match op with
  | OpIdentifier id ->
      Field_resolver.find_field_hierarchical ctx.linkage_records
        ctx.linkage_param_names id
      = None
      && Transform_expr.cbl77_dispatch_pic ctx op <> None
  | _ -> false

(** Lane 86 r3 (review r2 F1): with-clause numeric-to-group
    conversion. When the program carries a SIZE ERROR clause
    ([ctx.lane86_has_size_clause]) and a WORKING-STORAGE PIC numeric
    scalar currently holding Data is moved into a group whose leaves
    are all plain numeric scalars, unwrap to native and store the
    truncated value into each leaf member (COBOL numeric move),
    returning [Some term]. Any other shape — clause-free programs
    (which keep the CBL-85 refusal byte-for-byte), non-numeric
    sources or members, OCCURS/REDEFINES/USAGE members, nested
    tables — returns [None]: the caller keeps the refusal. [grp_desc]
    is the destination group description, [src_unwrap] its unwrap
    primop (PUnIData for numeric sources). *)
let lane86_group_data_conversion ctx grp_id grp_desc src_op src_term
    src_unwrap =
  let src_is_numeric =
    match Transform_expr.cbl77_dispatch_pic ctx src_op with
    | Some pic -> size_bound_of_pic pic <> None
    | None -> false
  in
  if not ctx.lane86_has_size_clause then None
  else if not (lane86_ws_pic_data_source ctx src_op) then None
  else if not src_is_numeric then None
  else if
    Transform_expr.lane76_reaching_repr ctx src_op
    <> Transform_context.Lane76_data
  then None
  else
    let rec leaves acc = function
      | [] -> Some (List.rev acc)
      | entry :: rest -> (
          match entry.node with
          | ConditionName _ -> leaves acc rest
          | DataDescription d -> (
              if d.level = Level88 then leaves acc rest
              else if d.occurs <> None || d.occurs_dynamic then None
              else
                match d.usage with
                | Some Display | None -> (
                    if
                      List.exists
                        (fun (alias, (base, _)) ->
                          alias = d.name || base = d.name)
                        ctx.redefines
                    then None
                    else
                      match d.picture with
                      | Some pic -> (
                          match size_bound_of_pic pic with
                          | Some bound -> leaves ((d.name, bound) :: acc) rest
                          | None -> None)
                      | None ->
                          if Transform_expr.has_data_children d then
                            match leaves [] d.subordinates with
                            | None -> None
                            | Some sub ->
                                leaves (List.rev_append sub acc) rest
                          else None)
                | _ -> None))
    in
    match leaves [] grp_desc.subordinates with
    | None | Some [] -> None
    | Some members ->
        let uw = fresh_var "grpconv" in
        let k = fresh_cont "grpconv" in
        let rec store_all = function
          | [] -> mk_value VUnit
          | (leaf, bound) :: rest ->
              let keys =
                let qual =
                  Transform_perf.qualified_field_name grp_id leaf
                in
                if Transform_expr.is_cbl62_exempt ctx leaf then [ qual ]
                else [ leaf; qual ]
              in
              List.iter
                (fun key ->
                  Transform_context.lane76_record_repr ctx key
                    Transform_context.Lane76_int)
                keys;
              bind_size_trunc bound uw (fun t ->
                  List.fold_right
                    (fun key tail -> TLet (key, TVar t, tail))
                    keys (store_all rest))
        in
        Some
          (TLetCont (k, [ uw ], store_all members,
             TPrimApp (src_unwrap, [ src_term ], k)))

(** Lane 86 r3 (review r2 F2): the overflow-arm reaching state for a
    NOT-only ADD/SUBTRACT: the entry state with the destination forced
    to the stored integer representation (the arm stores the truncated
    native). Plain destinations bind [id]; REDEFINES destinations
    splice into the base, and both splice shapes record the base as
    [Int] (see [lane76_record_splice_write]). Non-scalar destinations
    never stash, so they keep the entry state. *)
let lane86_notonly_ovf_state ctx entry dest =
  match dest with
  | OpIdentifier id ->
      let key =
        match List.assoc_opt id ctx.redefines with
        | Some (base_field, _) -> base_field
        | None -> id
      in
      (key, Transform_context.Lane76_int) :: entry
  | _ -> entry

(** Lane 86 r2 (review r1 B2): after a single-receiver checked
    ADD/SUBTRACT body is built, stash per-arm rest data when the
    size-join is ambiguous. [outer] rebuilds the statement skeleton
    around a replacement overflow/fit decision; [fit_prefix] is the
    fit arm without its rest (store plus NOT body). The overflow arm
    needs no separate copy here: with one receiver nothing stores
    before the overflow decision, so the entry-lowered ON body is
    exact — except for a NOT-only statement, whose truncation store
    ([ovf_store]) runs on the overflow arm against [s_ovf] (see
    [lane86_notonly_ovf_state]). Single top-level [let] (no
    [transform_stmts] dependency): the shape arms call it with their
    pieces. *)
let lane86_stash_addsub ctx stmt bound v on_body fit_prefix outer s_ovf
    s_not ~ovf_store ~rnd ~slots ~entry =
  let s_fit = s_not @ Transform_context.lane76_snapshot_repr ctx in
  if lane86_states_agree [ s_ovf; s_fit ] then ()
  else
    (* Lane 86 r3: the pending end states feed the take assembler,
       which lowers the rest under them verbatim. A name the taken
       arm does not write (e.g. a data-holding cell the arithmetic
       leaves alone) is [Unknown] here when a loop invalidated it,
       and the rest lowering then optimistically wraps it as native
       — faulting when it actually holds Data. Refine such
       [Unknown] entries with the pre-statement entry (history is
       preserved through invalidation, so the newest non-[Unknown]
       fact is the pre-arm value), exactly as the loop-exit
       selections do. Names the arm writes stay precise. *)
    (* Lane 86 r3 (review r2 F6, para stale facts): a paragraph
       lowers in stage 1, before any caller runs, so filling
       [Unknown] ends from its entry bakes definition-site stale
       facts (preamble integers for cells the caller will hold as
       Data) into the paragraph table, where the use-site
       loop-entry refinement cannot override precise entries. Leave
       paragraph takes unfilled ([Unknown] survives for the use-site
       loop entry to fill); inline takes keep the fill (their entry
       is caller-fresh). *)
    let in_para =
      match !(ctx.lane86_arm_sinks) with
      | ParaSink _ :: _ -> true
      | _ -> false
    in
    let refine =
      if in_para then Fun.id
      else Transform_perform.lane86_refine_ends_with_entry entry
    in
    let s_ovf, s_fit =
      if s_ovf == s_fit then
        let e = refine s_ovf in
        (e, e)
      else (refine s_ovf, refine s_fit)
    in
    ctx.lane86_pending_checked :=
      Some
        {
          pending_stmt = stmt;
          pending_div0 = None;
          pending_ovf = s_ovf;
          pending_fit = s_fit;
          pending_combine =
            (fun seq _rest_div0 rest_ovf rest_fit ->
              outer
                (lane86_addsub_check ctx bound rnd slots v ~ovf_store
                   (seq on_body rest_ovf)
                   (seq fit_prefix rest_fit)));
          pending_ovf_tree = None;
        }

(** Lane 86 r2 (review r1 B2): assemble a stashed checked statement
    with per-arm rest lowerings. Lowers [rest] once per distinct arm
    state (zero-divisor, overflow, fit), shares structurally identical
    rest terms (the common state-insensitive tails), and calls the
    stashed combiner. The ambient representation record is saved and
    restored (the join the statement lowering installed); each arm
    lowering starts from its own arm state with a clean
    [string_digits_use]. *)
let lane86_assemble_pending ctx go_stmts rest p ~append_site ~exit_site
    ~join_site exit_conts =
  let saved_repr = !(ctx.lane76_value_repr) in
  let saved_digits = !(ctx.string_digits_use) in
  (* Lane 86 r3 (review r2 F5): a per-receiver overflow tree lowers
     the rest once per distinct pattern end state and assembles with
     the tree combiner (pattern selection over the overflow flags). *)
  (match p.pending_ovf_tree with
  | Some t ->
      (* Lane 86 r3 (review r2 F6): a per-receiver tree needs more
         than one boolean flag — mark the sink complex so a loop
         exit with exactly one boolean record still declines. *)
      (match !(ctx.lane86_arm_sinks) with
      | _ :: _ -> ctx.lane86_arm_complex := true
      | [] -> ());
      let leaf_states = List.map snd t.tree_leaf_ends in
      let arms =
        match p.pending_div0 with
        | None -> leaf_states @ [ p.pending_fit ]
        | Some d -> d :: leaf_states @ [ p.pending_fit ]
      in
      let distinct =
        List.fold_left
          (fun acc st ->
            if
              List.exists
                (fun s -> lane86_norm_state s = lane86_norm_state st)
                acc
            then acc
            else acc @ [ st ])
          [] arms
      in
      let lowered =
        List.map
          (fun st ->
            ignore (Transform_perform.lane86_install_ends_aliased ctx st);
            ctx.string_digits_use := saved_digits;
            go_stmts ctx rest)
          distinct
      in
      ctx.lane76_value_repr := saved_repr;
      ctx.string_digits_use := saved_digits;
      let rest_of state =
        let rec find j = function
          | [] -> List.hd lowered
          | s :: _ when lane86_norm_state s = lane86_norm_state state ->
              List.nth lowered j
          | _ :: ss -> find (j + 1) ss
        in
        find 0 distinct
      in
      let rest_of_leaf mask =
        if mask = 0 && not (List.mem_assoc mask t.tree_leaf_ends) then
          rest_of p.pending_fit
        else
          rest_of (List.assoc mask t.tree_leaf_ends)
      in
      let rest_fit = rest_of p.pending_fit in
      let rest_div0 =
        match p.pending_div0 with
        | None -> mk_value VUnit
        | Some d -> rest_of d
      in
      let seq prefix tail =
        Transform_perform.sequence_stmt_rest ~append_site ~exit_site
          ~join_site exit_conts prefix tail
      in
      t.tree_combine seq rest_div0 rest_of_leaf rest_fit
  | None -> (
      let arms =
        match p.pending_div0 with
        | None -> [ p.pending_ovf; p.pending_fit ]
        | Some d -> [ d; p.pending_ovf; p.pending_fit ]
      in
  let distinct =
    List.fold_left
      (fun acc st ->
        if
          List.exists
            (fun s -> lane86_norm_state s = lane86_norm_state st)
            acc
        then acc
        else acc @ [ st ])
      [] arms
  in
  let lowered =
    List.map
      (fun st ->
        ignore (Transform_perform.lane86_install_ends_aliased ctx st);
        ctx.string_digits_use := saved_digits;
        let t = go_stmts ctx rest in
        (* Lane 86 r3 (review r2 F6): the representation end state
           after this arm's tail, for a possible enclosing loop-exit
           record (snapshotted here so no second lowering is
           needed). *)
        let end_st = Transform_context.lane76_snapshot_repr ctx in
        (t, end_st))
      distinct
  in
  ctx.lane76_value_repr := saved_repr;
  ctx.string_digits_use := saved_digits;
  let term_of state =
    let rec find j = function
      | [] -> fst (List.hd lowered)
      | s :: _ when lane86_norm_state s = lane86_norm_state state ->
          fst (List.nth lowered j)
      | _ :: ss -> find (j + 1) ss
    in
    find 0 distinct
  in
  let end_of state =
    let rec find j = function
      | [] -> snd (List.hd lowered)
      | s :: _ when lane86_norm_state s = lane86_norm_state state ->
          snd (List.nth lowered j)
      | _ :: ss -> find (j + 1) ss
    in
    find 0 distinct
  in
  let rest_ovf = term_of p.pending_ovf
  and rest_fit = term_of p.pending_fit in
  let rest_div0 =
    match p.pending_div0 with
    | None -> mk_value VUnit
    | Some d -> term_of d
  in
  (* Share structurally identical rest lowerings: a state-insensitive
     tail compiles the same under every arm, so no code is
     duplicated for it. *)
  let rest_ovf = if rest_ovf = rest_fit then rest_fit else rest_ovf in
  let rest_div0 =
    if rest_div0 = rest_ovf then rest_ovf
    else if rest_div0 = rest_fit then rest_fit
    else rest_div0
  in
  let seq prefix tail =
    Transform_perform.sequence_stmt_rest ~append_site ~exit_site
      ~join_site exit_conts prefix tail
  in
  (* Lane 86 r3 (review r2 F6): a two-way split taken inside a loop
     body or paragraph lowering records its arm flag and post-tail
     end states on the top sink, and extends the flag's scope over
     the whole arm (so a loop exit distributed into the arms reads a
     bound flag). Loop takes keep the historical value (their exit
     selection reads the flag variable in scope); paragraph takes
     additionally rebind the flag as the assembly's value (a
     paragraph has no exit machinery — the flag must escape as the
     pasted term's value for an enclosing single-PERFORM loop exit
     to bind it). Straight-line takes, divisor takes and
     per-receiver trees keep the historical value and record
     nothing. *)
  (match p.pending_div0 with
  | Some _ ->
      (match !(ctx.lane86_arm_sinks) with
      | _ :: _ -> ctx.lane86_arm_complex := true
      | [] -> ());
      p.pending_combine seq rest_div0 rest_ovf rest_fit
  | None -> (
      match !(ctx.lane86_loop_flag), !(ctx.lane86_arm_sinks) with
      | Some flag, LoopSink cell :: _ ->
          cell :=
            {
              arm_flag = flag;
              arm_ovf_end = end_of p.pending_ovf;
              arm_fit_end = end_of p.pending_fit;
              arm_stmt = p.pending_stmt;
              arm_exports = [];
              arm_nesting =
                Transform_context.lane86_enclosing_loop_count ctx;
              arm_gap_up = Transform_perform.lane86_gap_up ctx;
            }
            :: !cell;
          ctx.lane86_loop_flag := None;
          let scope lit tail = TLet (flag, mk_value (VBool lit), tail) in
          p.pending_combine seq rest_div0 (scope true rest_ovf)
            (scope false rest_fit)
      | Some flag, ParaSink (_nm, cell) :: _ ->
          (* Lane 86 r3 (F6): a paragraph take assembles exactly like a
             loop take — [TLet (flag, lit, tail)] around the rest of
             the paragraph, one literal per arm. Rebinding the value
             to the bool flag orphaned the branch's stores under dead
             scopes (the loop recurse splices under the branch's
             shadows and could no longer see them), hanging
             TEST-BEFORE loops with trailing writes. The flag stays
             bound around the rest, so the custom single-PERFORM
             selection reads the recorded flag in scope; no
             value-level flag escape is needed here. *)
          cell :=
            {
              arm_flag = flag;
              arm_ovf_end = end_of p.pending_ovf;
              arm_fit_end = end_of p.pending_fit;
              arm_stmt = p.pending_stmt;
              arm_exports = [];
              arm_nesting =
                Transform_context.lane86_enclosing_loop_count ctx;
              arm_gap_up = Transform_perform.lane86_gap_up ctx;
            }
            :: !cell;
          ctx.lane86_loop_flag := None;
          let scope lit tail = TLet (flag, mk_value (VBool lit), tail) in
          p.pending_combine seq rest_div0 (scope true rest_ovf)
            (scope false rest_fit)
      | _ -> p.pending_combine seq rest_div0 rest_ovf rest_fit))))

(** Lane 86: divisor subexpressions of every [Divide] node in an
    arithmetic expression, innermost first: each divisor is only
    evaluated after the checks for the divides nested inside it, so
    every zero check runs on a fault-free value. *)
let rec size_divisors acc expr =
  match expr.node with
  | AEBinary (l, Divide, r) -> size_divisors (size_divisors (r :: acc) l) r
  | AEBinary (l, _, r) -> size_divisors (size_divisors acc l) r
  | _ -> acc

(** Lane 86: a `divisor = 0` test term for one hoisted divisor check,
    located at the divisor (so diagnostics point at the source). *)
let size_zero_test ctx divisor_node =
  let zero_node = { node = AEOperand (OpInteger 0); loc = divisor_node.loc } in
  let cond_node =
    { node = CondCompare (divisor_node, Equal, zero_node); loc = divisor_node.loc }
  in
  Transform_expr.transform_condition ~position:"COMPUTE" ctx cond_node

(* Lane 86 r8 (review r6 B1, division takes): guard one hoisted
   divisor check. Inside a loop or paragraph lowering the zero-test
   [TIf] is a two-self join once the inner loop's own recurse is
   spliced into both arms, and an unmarked one stops an enclosing
   loop's continuation splice exactly like the conditional-store
   guard (same three failure modes). Bind the test boolean to a
   marked decision first so the splice descends; straight-line takes
   keep the direct [TIf] (no enclosing splice can pass). Value- and
   evaluation-order-identical: the test still runs once, first. *)
let lane86_guarded_zero_test ctx ztest on_zero rest =
  if !(ctx.lane86_arm_sinks) <> [] then
    let ck = fresh_var "lane86ck" in
    TLet (ck, ztest, TIf (mk_var ck, on_zero, rest))
  else TIf (ztest, on_zero, rest)

(** Lane 86 r24 (review r22 B2): describe the declared shape of a
    receiving name for the unresolvable-bound refusal: its PIC, its
    USAGE DATA kind, its group membership, or the lack of a
    declaration — the same scope ([working_storage], then linkage)
    as [size_bound_of_dest], so the description and the bound agree
    on what the name denotes. *)
let size_describe_dest ctx name =
  let same n = String.uppercase_ascii n = String.uppercase_ascii name in
  let rec scan entries =
    match entries with
    | [] -> None
    | entry :: rest -> (
        match entry.node with
        | DataDescription d when same d.name -> Some d
        | DataDescription d -> (
            match scan d.subordinates with
            | Some _ as found -> found
            | None -> scan rest)
        | ConditionName _ -> scan rest)
  in
  let found =
    match scan ctx.working_storage_entries with
    | Some _ as f -> f
    | None ->
        List.find_map
          (fun (_, _, entries) -> scan entries)
          ctx.linkage_records
  in
  match found with
  | None -> Printf.sprintf "undeclared name %s" name
  | Some d -> (
      match d.usage with
      | Some Data -> Printf.sprintf "USAGE DATA item %s" d.name
      | _ -> (
          match d.picture with
          | None -> Printf.sprintf "group item %s (no PIC)" d.name
          | Some pic -> Printf.sprintf "%s (declared PIC %s)" d.name pic))

(** Lane 86 r24 (review r22 B2): refuse a checked statement whose
    receiver has no derivable numeric bound. Silently dropping the
    ON body is release-blocking (ADDENDUM 12(1)), so when no bound
    can be derived the statement is refused with a located error
    naming the receiver and its declared shape — never lowered
    through the historical path. *)
let lane86_refuse_unbounded_receiver ctx statement name =
  Error.raise_located !Utils.current_stmt_loc
    (Printf.sprintf
       "error: [CBL-86] %s with ON SIZE ERROR has no numeric bound for \
        receiver %s; the ON SIZE ERROR body must never be silently \
        dropped, so the statement is refused. Give the receiver a \
        numeric PIC or remove the SIZE ERROR clause."
       statement (size_describe_dest ctx name))

let rec wrap_size_error_handlers ctx body not_on_size_error on_size_error =
  (* Lane 86 r24 (review r22 B2): the historical lowering never runs
     an ON body. Every checked statement with an unresolvable bound
     is refused in the size plan instead, so reaching this wrapper
     with an ON body present would silently drop the clause — fail
     loudly rather than miscompile. *)
  (match on_size_error with
  | Some _ ->
      Error.raise_located !Utils.current_stmt_loc
        "error: [CBL-86] internal error: ON SIZE ERROR body reached the \
         historical lowering; the checked statement should have been \
         refused instead."
  | None -> ());
  match not_on_size_error with
  | Some stmts ->
      (* Sequence: execute main body, then NOT ON SIZE ERROR handler *)
      let handler_body = transform_stmts ctx stmts in
      Utils.CpsPatterns.sequence [body; handler_body]
  | None -> body

(** Lane 86: join the representation state after a checked statement.
    The ON body is lowered in isolation ([s_on]); the core and the NOT
    body lower on the entry state ([s_not] snapshots the NOT body so
    the fit state is NOT over CORE, matching the historical
    core-then-handler recording order). The join is the IF-arm meet:
    a no-op when only one arm writes. Returns the fit-end state (the
    core state, which already includes the NOT body's installs) for
    the lane-86 r2 ambiguity check. *)
and size_finish_checked ctx entry s_on s_not =
  let s_core = Transform_context.lane76_snapshot_repr ctx in
  Transform_context.lane76_restore_repr ctx entry;
  Transform_context.lane76_join_branches ctx entry s_on (s_not @ s_core);
  s_core

(** Lane 86: size plan for one receiving name: [None] keeps the
    historical lowering byte-for-byte (no clause, or the receiver is
    not PIC-bounded); otherwise the bound, both lowered bodies, and
    the representation snapshots for the post-statement join. Handler
    bodies lower before the arithmetic core in the checked path (the
    COMPUTE divisor guards need the ON body during expression
    lowering); core diagnostics keep firing from the same lowering —
    only multi-error precedence can differ, which no tracked test
    pins. *)
and single_size_plan ctx ~statement name on_size_error not_on_size_error =
  match on_size_error, not_on_size_error with
  | None, None -> None
  | _ -> (
      (* Lane 86 r24 (review r22 B2): a checked statement whose
         receiver has no derivable bound is refused — falling back
         to the historical lowering would silently drop the ON
         body. *)
      match size_bound_of_dest ctx name with
      | None -> lane86_refuse_unbounded_receiver ctx statement name
      | Some bound ->
          let entry = Transform_context.lane76_snapshot_repr ctx in
          let on_body =
            match on_size_error with
            | Some stmts -> transform_stmts ctx stmts
            | None -> mk_value VUnit
          in
          let s_on = Transform_context.lane76_snapshot_repr ctx in
          Transform_context.lane76_restore_repr ctx entry;
          let not_body =
            match not_on_size_error with
            | Some stmts -> transform_stmts ctx stmts
            | None -> mk_value VUnit
          in
          let s_not = Transform_context.lane76_snapshot_repr ctx in
          Transform_context.lane76_restore_repr ctx entry;
          Some (bound, on_body, not_body, entry, s_on, s_not))

(** Transform statement.

    Wrapped with [Utils.with_stmt_loc] so every fresh variable /
    continuation minted while transforming [stmt] is tagged with
    [stmt.loc] in [Utils.fresh_var_locs]. The sourcemap layer reads
    that side table to give structural CPS terms (the lambdas and
    fix combinators we synthesise for loops, INSPECT, SEARCH, etc.)
    the source position of the statement that produced them. *)
and transform_stmt ctx stmt =
  (* R1 (lane 38 R6): no statement boundary. Lane-38 checks record
     during the lowering; the recorded refusal with the smallest
     source position is raised once, as the final phase of the whole
     lowering ([lane38_raise_recorded] at the end of
     [transform_program_unlocked]). A lowering error propagates and
     discards the record. Check-only (no fresh variables). *)
  Utils.with_stmt_node stmt (fun () ->
      TLocated (stmt.loc, transform_stmt_body ctx stmt))

and transform_stmt_body ctx stmt =
  match stmt.node with
  | IfStmt {
      condition;
      then_stmts = [{ node = RejectStmt reason; _ }];
      else_stmts = None;
    } -> (
      match reject_guard_success_condition condition with
      | Some success_condition ->
          let test =
            Transform_expr.transform_condition ~position:"IF" ctx
              success_condition
          in
          TIf (test, mk_value VUnit, TError (reject_message reason))
      | None ->
          let test =
            Transform_expr.transform_condition ~position:"IF" ctx condition
          in
          TIf (test, TError (reject_message reason), mk_value VUnit))
  | IfStmt { condition; then_stmts; else_stmts } ->
      let test = Transform_expr.transform_condition ~position:"IF" ctx condition in
      (* Lane 76 r7: each arm lowers under the entry record; the
         code after the IF observes the join of the two arm-end
         states (any disagreement is Unknown). Inert until the r7
         consumers read the cell. *)
      let lane76_entry = Transform_context.lane76_snapshot_repr ctx in
      let then_branch = transform_stmts ctx then_stmts in
      let lane76_then = Transform_context.lane76_snapshot_repr ctx in
      Transform_context.lane76_restore_repr ctx lane76_entry;
      let else_branch =
        match else_stmts with
        | Some stmts -> transform_stmts ctx stmts
        | None -> mk_value VUnit
      in
      let lane76_else = Transform_context.lane76_snapshot_repr ctx in
      Transform_context.lane76_restore_repr ctx lane76_entry;
      Transform_context.lane76_join_branches ctx lane76_entry lane76_then
        lane76_else;
      TIf (test, then_branch, else_branch)
  | MoveDisclosureStmt _ ->
      Error.raise (UnsupportedPattern
        "MOVE ... WITH DISCLOSURE is only supported by MIDNIGHT-ZKIR-V1")
  | MoveStmt (src, dest) ->
      (* CBL-57: refuse before lowering (the validator used to run
         first, so the refusal keeps precedence over lowering errors).
         write_spans order: [dest]. A qualified destination resolving
         to LINKAGE storage refuses here; other qualified destinations
         keep the transform's own UnsupportedPattern below. *)
      (match dest with
       | OpIdentifier id ->
           Transform_expr.check_plain_write_target ctx ~target:0 id
       | OpArrayAccess (arr, _) ->
           Transform_expr.check_plain_write_target ctx ~target:0 arr
       | OpQualified (field, record) ->
           Transform_expr.check_qualified_write_target ctx ~target:0 field
             [ record ]
       | OpQualifiedMulti (field, records) ->
           Transform_expr.check_qualified_write_target ctx ~target:0 field
             records
       | _ -> ());
      (* M2 (lane 36 R7): CBL-68 runs per destination arm, after
         that destination's higher-precedence refusals — CBL-77
         (reference pre-pass, before lowering), CBL-61
         (program-level clash check, before lowering), CBL-57 (above),
         then the CBL-62 binding-kind and group checks in the
         unsubscripted arm — so a table destination reports CBL-62,
         never CBL-68. A literal source never triggers the source
         checks, so no source/destination order changes. *)
      (* CBL-62: the source operand carries its own span, so an
         unsubscripted table field there is located at the reference. *)
      let src_term = Transform_expr.transform_operand ~loc:src.loc ctx src.node in
      (* If the source is a Plutus Data integer / bytestring (array
         element / LINKAGE field) and the destination is an ordinary
         WS scalar, unwrap via [unIData] / [unBData] so the
         destination holds a native value. Choice of primop is
         driven by the source's PIC clause — X/A → bytestring, 9/S/V
         → integer. Otherwise subsequent operations on the WS scalar
         would have to introduce the unwrap dynamically. *)
      let src_needs_unwrap =
        match src.node with
        | OpArrayAccess _ -> true
        | OpQualifiedArray _ -> true
            (* Lane 70 (Q1): a qualified subscripted read yields the
               same Data element the unqualified read yields, so a MOVE
               into a WS scalar unwraps it exactly like the
               unqualified form. *)
        | OpIdentifier id ->
            Field_resolver.find_field_hierarchical
              ctx.linkage_records ctx.linkage_param_names id <> None
        | OpQualified (field, record) ->
            Field_resolver.resolve_qualified_field
              ctx.linkage_records ctx.linkage_param_names field [record] <> None
        | OpQualifiedMulti (field, records) ->
            (* G3.5: multi-level LINKAGE sources unwrap like the
               single-qualifier forms (shared resolution). *)
            Field_resolver.resolve_qualified_field
              ctx.linkage_records ctx.linkage_param_names field records
            <> None
        | _ -> false
      in
      let src_unwrap_primop =
        let pic_is_alphanumeric pic =
          String.contains pic 'X' || String.contains pic 'A'
        in
        (* E2: route every MOVE source PIC dispatch through the shared
           resolution ([cbl77_dispatch_pic]), so a qualified source
           unwraps by its own declaration (e.g. N OF G by G.N S9, not
           bare N which finds H.N X(3)). Bare single-decl names answer
           exactly [find_pic]; ambiguous names never reach here. *)
        let dispatch_pic op =
          Transform_expr.cbl77_dispatch_pic ctx op
        in
        match src.node with
        | OpIdentifier _ as op ->
            (match dispatch_pic op with
             | Some pic when pic_is_alphanumeric pic -> PUnBData
             | _ -> PUnIData)
        | OpQualified _ as op ->
            (match dispatch_pic op with
             | Some pic when pic_is_alphanumeric pic -> PUnBData
             | _ -> PUnIData)
        | OpQualifiedMulti _ as op ->
            (match dispatch_pic op with
             | Some pic when pic_is_alphanumeric pic -> PUnBData
             | _ -> PUnIData)
        (* DEBT-CBL-DATA-ARRAY-REMAINDER G2: an OCCURS element is raw
           Data ([List Data] at either origin), so unwrap with the
           element PIC's primop — the same shared decision the typed
           builtins use — instead of the integer fallthrough. A PIC
           X/A element unwraps with [PUnBData]; a missing PIC keeps
           the integer fallback. G2 single-binding rule (R8 F1
           audit): this site is NEW, so a multiply-bound array name
           takes the BASE code of this site, verbatim — the integer
           fallthrough (base [src_unwrap_primop]'s [| _ -> PUnIData])
           — while a single-binding name takes the new PIC rule. *)
        | (OpArrayAccess _ | OpQualifiedArray _) as arr_op -> (
            let exempt =
              match arr_op with
              | OpArrayAccess (arr, _) ->
                  Transform_expr.is_cbl62_exempt ctx arr
              | OpQualifiedArray _ ->
                  (* Lane 70: the qualifier selects the declaration, so
                     the element unwraps by its own PIC (the same rule
                     every other consumer uses); the multiply-bound
                     integer fallthrough is for bare names only. A
                     qualified read that compiled before either refused
                     (CBL-77/CBL-82/BE-CODEGEN) or faulted — no working
                     base behavior is preserved or broken here. *)
                  false
              | _ -> false
            in
            if exempt then PUnIData
            else
              match Transform_expr.array_elem_unwrap_primop ctx arr_op with
              | Some p -> p
              | None -> PUnIData)
        | _ -> PUnIData
      in
      let bind_scalar stored_repr id value =
        (* DEF-B-03: a REDEFINES destination must splice into its base
           field's digits — rebinding the shadow name is invisible to
           the extraction reads. *)
        match Transform_expr.redefines_splice_write ctx id value with
        | Some splice ->
            (* Lane 76 r7: the splice writes the REDEFINES base. *)
            Transform_expr.lane76_record_splice_write ctx id
              stored_repr;
            splice
        | None ->
            (* Lane 76 r7: record the representation this write
               stores, so later reads observe the reaching write
               (inert until the r7 consumers read the cell). *)
            Transform_context.lane76_record_repr ctx id stored_repr;
            let t = TLet (id, value, mk_value VUnit) in
            (* Lane 69 r10 (R9-B3): the MOVE destination binds under
               its own installation. *)
            Transform_expr.tag_plain_write_binder ctx ~target:0 id t;
            t
      in
      let has_data_children (desc : data_description) =
        List.exists (fun (entry : data_entry node) ->
          match entry.node with
          | DataDescription d -> d.level <> Level88
          | ConditionName _ -> false)
          desc.subordinates
      in
      let src_raw_data_desc =
        (* Lane 40 P4: group-vs-scalar comes from the referenced
           declaration through the shared resolution — a qualified
           source (N OF H) decides by its own declaration, never the
           first same-named one. Bare sources keep the historical
           bare-name lookup verbatim (an ambiguous bare name never
           reaches lowering: the reference pre-pass refuses it). *)
        let referenced_desc op =
          match Transform_expr.resolve_operand_decl ctx op with
          | Transform_expr.D_linkage_qual result ->
              Transform_expr.lane37_linkage_leaf_of_decl ctx op
                (Transform_expr.D_linkage_qual result)
          | Transform_expr.D_ws_qual chain -> (
              match List.rev chain with
              | last :: _ -> Some last
              | [] -> None)
          | Transform_expr.D_bare _
          | Transform_expr.D_fault_field_not_found _
          | Transform_expr.D_fault_unresolved _ ->
              None
        in
        let bare_desc name =
          match
            Transform_expr.find_datum_description ctx.linkage_records
              name
          with
          | Some desc
            when desc.usage = Some Data || has_data_children desc ->
              Some desc
          | _ -> None
        in
        (* Lane 72: a USAGE DATA table leaf is raw Data, like a USAGE
           DATA scalar leaf — the subscript selects one element of the
           same Data list. Only true table leaves take this arm: a
           group (or a non-table name) keeps the historical path
           below, and a multiply-bound array name keeps the BASE
           integer fallthrough (G2 single-binding rule). *)
        let is_data_leaf_array (desc : data_description) =
          desc.usage = Some Data
          && not (has_data_children desc)
          && (desc.occurs <> None || desc.occurs_dynamic)
        in
        (* LINKAGE-first, like [bare_desc]; WORKING-STORAGE tables
           are not LINKAGE leaves, so fall back to the WS-first
           lookup the read itself uses. *)
        let data_leaf_desc name =
          match bare_desc name with
          | Some desc when is_data_leaf_array desc -> Some desc
          | _ -> (
              match Transform_expr.find_data_desc ctx name with
              | Some desc when is_data_leaf_array desc -> Some desc
              | _ -> None)
        in
        (* The DATA DIVISION description of [name] with no shape
           filter: the nested-descent check below decides. *)
        let leaf_desc name =
          match bare_desc name with
          | Some _ as found -> found
          | None -> Transform_expr.find_data_desc ctx name
        in
        (* Lane 72 r2 (N3): a USAGE DATA leaf under a static OCCURS
           group (the OCCURS sits on an ancestor, not on the leaf) is
           raw Data, like an own-OCCURS table leaf — the subscript
           selects one element of the ancestor's list. The chain is
           the read's own (lane 64's nested descent / lane 70's
           qualified resolution via [lane37_element_chain]), so only a
           static OCCURS at or above takes this arm; a DYNAMIC
           ancestor, or no OCCURS at all, keeps the historical path
           below. *)
        let nested_data_leaf_desc name leaf =
          if leaf.usage = Some Data && not (has_data_children leaf) then
            match Transform_expr.lane37_element_chain ctx src.node name with
            | Some chain -> (
                match Transform_expr.classify_chain chain with
                | Some (_, Some _) -> Some leaf
                | _ -> None)
            | None -> None
          else None
        in
        let desc_of = function
          | OpIdentifier src_id -> (
              match bare_desc src_id with
              | Some _ as found -> found
              | None -> (
                  (* Bare WORKING-STORAGE DATA leaves are raw Data too
                     (CBL-85): the scalar M2 arm above is LINKAGE-only,
                     so a bare WS DATA scalar never reached it. The
                     fallback is DATA-leaf-only — a WS group source
                     keeps the historical path below (group-to-group
                     MOVE is out of scope, and a group-to-scalar MOVE
                     keeps its own refusal). *)
                  match Transform_expr.find_data_desc ctx src_id with
                  | Some desc
                    when desc.usage = Some Data
                         && not (has_data_children desc) ->
                      Some desc
                  | _ -> None))
          | OpQualified (field, _) | OpQualifiedMulti (field, _) -> (
              match referenced_desc src.node with
              | Some desc ->
                  (* Owned by the resolution: the referenced
                     declaration decides alone — a scalar there must
                     never fall back to another declaration's shape. *)
                  if desc.usage = Some Data || has_data_children desc
                  then Some desc
                  else None
              | None -> bare_desc field)
          | OpArrayAccess (arr, _) ->
              (* A bare subscripted name reaching the lowering is
                 singly-declared (CBL-61/CBL-77 refuse the ambiguous
                 ones) or multiply-bound (kept on the BASE path
                 above). LINKAGE-first, like the scalar M2 arm above;
                 WORKING-STORAGE tables are not LINKAGE leaves. *)
              if Transform_expr.is_cbl62_exempt ctx arr then None
              else (
                match data_leaf_desc arr with
                | Some _ as found -> found
                | None -> (
                    match leaf_desc arr with
                    | Some leaf -> nested_data_leaf_desc arr leaf
                    | None -> None))
          | OpQualifiedArray (field, record, _) -> (
              (* The qualifier selects the declaration: resolve the
                 element through the same shared resolution the
                 qualified scalar arm uses, so the element unwraps by
                 its own declaration. *)
              match referenced_desc (OpQualified (field, record)) with
              | Some desc when is_data_leaf_array desc -> Some desc
              | Some desc -> (
                  (* N3 qualified twin: the selected declaration is a
                     DATA leaf under a static OCCURS group. The chain
                     must end at the selected declaration, so a
                     fallback chain for another declaration can never
                     take this arm. *)
                  match
                    Transform_expr.lane37_element_chain ctx src.node field
                  with
                  | Some chain -> (
                      match List.rev chain with
                      | last :: _
                        when last.usage = Some Data
                             && not (has_data_children last)
                             && Transform_expr.same_ident last.name
                                  desc.name -> (
                          match Transform_expr.classify_chain chain with
                          | Some (_, Some _) -> Some desc
                          | _ -> None)
                      | _ -> None)
                  | None -> None)
              | None -> data_leaf_desc field)
          | _ -> None
        in
        desc_of src.node
      in

      (* Lane 86 r29 (ADDENDUM 17(1)): decimal alignment for
         numeric-scalar MOVEs — [with_aligned_value id value_term k]
         passes [value_term] (a raw integer at the source scale) to
         [k], converted to the destination picture scale when the
         move needs alignment: source scale vs destination (slots,
         tens), truncation toward zero, absolute value for unsigned
         receivers (COBOL MOVE rules). USAGE DATA destinations and
         sources, non-numeric or undeclared destinations, and
         scale-free moves with no sign action keep the historical
         verbatim bind (the DATA route is unaffected; integer moves
         stay byte-for-byte). *)
      let with_aligned_value id value_term k =
        let s = Transform_expr.lane86_operand_scale ctx src.node in
        match Transform_expr.find_data_desc ctx id with
        | Some d when d.usage <> Some Data -> (
            match d.picture with
            | Some pic -> (
                match Transform_perf.pic_decimal_slots pic with
                | None -> k value_term
                | Some (slots, tens) ->
                    let src_declared_data =
                      match src_raw_data_desc with
                      | Some sd -> sd.usage = Some Data
                      | None -> false
                    in
                    if src_declared_data then k value_term
                    else
                      let abs_unsigned =
                        match size_bound_of_dest ctx id with
                        | Some b -> not b.size_signed
                        | None -> false
                      in
                      let src_nonneg =
                        if src_needs_unwrap then false
                        else
                          match src.node with
                          | OpInteger n -> n >= 0
                          | OpDecimal (v, _) -> v >= 0
                          | OpIdentifier sid -> (
                              match size_bound_of_dest ctx sid with
                              | Some b -> not b.size_signed
                              | None -> false)
                          | _ -> false
                      in
                      if s = 0 && slots = 0 && tens = 0 then k value_term
                      else if
                        s = slots && tens = 0
                        && ((not abs_unsigned) || src_nonneg)
                      then k value_term
                      else
                        let vvar = fresh_var "mval" in
                        Transform_expr.lane86_convert_scale ~abs:abs_unsigned
                          value_term s slots tens vvar
                          (fun vc -> k (TVar vc)))
            | None -> k value_term)
        | _ -> k value_term
      in

      let unwrap_with primop id =
        let unwrapped = Utils.fresh_var (id ^ "_uw") in
        let k = Utils.fresh_cont (id ^ "_unwrap") in
        (* Lane 76 r7: the unwrap binds a native of the primop's
           kind (PUnIData an integer, PUnBData a bytestring). *)
        let stored_repr =
          match primop with
          | PUnBData -> Transform_context.Lane76_bytes
          | PUnIData -> Transform_context.Lane76_int
          | _ -> Transform_context.Lane76_unknown
        in
        TLetCont (k, [unwrapped],
          (with_aligned_value id (TVar unwrapped) (fun v ->
               bind_scalar stored_repr id v)),
          TPrimApp (primop, [src_term], k))
      in
      (* M2: a linkage group (a Constr) or a USAGE DATA leaf holds raw
         Data, so the default integer unwrap is wrong for it. Bind raw
         when the destination keeps Data; unwrap by the destination's
         PIC when a raw leaf flows into a scalar; refuse a group into
         a scalar. PIC-leaf sources keep the source-PIC unwrap. *)
      (* Lane 76 (ITEM A: CBL-85 for every Data value; ITEM B: the
         DATA-table-element write wrap below): whether this MOVE's
         source denotes a Data value at this MOVE. Since lane 76 r6
         (controller ruling, review r5 B1/B2/B3) this is the
         representation of the value the lowering actually produces
         for the source operand
         ([Transform_expr.lane76_reaching_repr], the lowering's own
         program-order record — one entry per binding the lowering
         itself made). Everything else keeps BASE's
         behaviour byte-for-byte — including any name written by a
         CALL RETURNING (declared PIC or undeclared: a CALL is a
         statement, not a MOVE source; recorded leniency,
         DEBT-CBL85-MARK-FLOW-LENIENCY).
         CURRENT-POLICY-ID answers Bytes (never Data), so it keeps
         the alphanumeric-to-group behaviour. Groups, tables and
         MAP-OF items never count (CBL-62 refuses a bare table
         source before this runs; group-to-group MOVE and
         group-into-DATA are out of scope). Term-free. *)
      (* Lane 76 r6 (controller ruling, review r5 B1/B2/B3): the
         separate declaration/binder/kind models are REMOVED
         ([decl_is_active_binding], the rule-(a)/(b)/(c) disjunction).
         Data-ness for both consumers (the CBL-85 group refusal in
         [bind_src] and [raw_store] below) is the representation of
         the value the lowering actually produces for the source
         operand at this MOVE
         ([Transform_expr.lane76_reaching_repr], the lowering's own
         program-order record of what each binding holds).
         An accumulator override holding a
         DATA item's storage is Data (B1 keeps the BASE refusal); a
         VARYING counter is a native integer (B2 stores BASE's
         wrapper); a MAP binder has its map's value kind and a
         qualified fallback takes what the fallback reads (B3 stores
         BASE's wrapper); an array Data read is raw Data (N1 stores
         raw). [ReprUnknown] is BASE behaviour byte-for-byte. *)
      (* Lane 76 r7: the reaching representation of the value that
         actually reaches this MOVE — the lowering's own
         program-order record, not the declaration's or binder's
         initial role (reviews r6 B1/B2). *)
      let src_reaching = Transform_expr.lane76_reaching_repr ctx src.node in
      (* Lane 76 r7: the stored-term record classifies the source
         operand's reaching representation (B1/B2 sources record
         correctly here). *)
      let stored_of_src_repr = src_reaching in
      (* Lane 76 r7: raw Data reaching this MOVE (ITEM A). Every
         BASE refusal stays: the CBL-85 check in [bind_src] below
         additionally keeps main's declaration rule for group
         destinations, even when the reaching value is provably
         native (conservative; any such case is a controller
         decision). *)
      let src_is_data = src_reaching = Transform_context.Lane76_data in
      let src_is_data_value = src_is_data in
      let bind_src id =
        let dest_desc = Transform_expr.find_data_desc ctx id in
        let dest_is_group =
          match dest_desc with
          | Some d -> has_data_children d
          | None -> false
        in
        (* CBL-85 (user decision 2026-11-11, lane 76 ITEM A): a Data
           value into a group is a located compile error — before,
           the members kept their VALUE defaults (scalar silent
           no-op) or the transaction faulted (element). Lane 76 r7:
           the refusal fires for a reaching Data value, or when
           main's declaration rule fires (a DATA-declared source
           into a group). Lane 86 r3 (review r2 F1): the conversion
           arm applies only when the program carries a SIZE ERROR
           clause somewhere (see [lane86_has_size_clause]): a
           WORKING-STORAGE PIC numeric scalar holding a Data value
           (e.g. I-DATA into PIC 9) unwraps and stores the truncated
           value into each numeric member (COBOL numeric move;
           unIData faults fail-safe on non-integers). Clause-free
           programs keep the refusal byte-for-byte (BASE behaviour);
           linkage, SELECT, MAP, array, declared-DATA and
           non-all-numeric shapes still refuse. *)
        if src_raw_data_desc <> None && dest_is_group then
          Error.raise_located !Utils.current_stmt_loc
            (Printf.sprintf
               "error: [CBL-85] cannot MOVE a USAGE DATA value into \
                the group %s; MOVE it into a USAGE DATA item or a PIC \
                field."
               id)
        else if
          src_is_data_value && dest_is_group
          && lane86_ws_pic_data_source ctx src.node
        then
          (* Lane 86 r3 (review r2 F1): a with-clause program
             converts a WS PIC numeric holding Data into an
             all-numeric group (member-correct stores); anything else
             — clause-free programs included — keeps the CBL-85
             refusal. *)
          match
            Option.bind dest_desc (fun grp ->
                lane86_group_data_conversion ctx id grp src.node
                  src_term src_unwrap_primop)
          with
          | Some convert -> convert
          | None ->
              Error.raise_located !Utils.current_stmt_loc
                (Printf.sprintf
                   "error: [CBL-85] cannot MOVE a USAGE DATA value into \
                    the group %s; MOVE it into a USAGE DATA item or a PIC \
                    field."
                   id)
        else if src_is_data_value && dest_is_group then
          Error.raise_located !Utils.current_stmt_loc
            (Printf.sprintf
               "error: [CBL-85] cannot MOVE a USAGE DATA value into \
                the group %s; MOVE it into a USAGE DATA item or a PIC \
                field."
               id)
        else
          match src_raw_data_desc with
          | None ->
              if src_needs_unwrap then unwrap_with src_unwrap_primop id
              else
                with_aligned_value id src_term (fun v ->
                    bind_scalar stored_of_src_repr id v)
          | Some src_desc -> (
              let dest_keeps_data =
                match dest_desc with
                | Some d -> d.usage = Some Data || has_data_children d
                | None -> false
              in
              if dest_keeps_data then bind_scalar stored_of_src_repr id src_term
              else if has_data_children src_desc then
              Error.raise_located !Utils.current_stmt_loc
                (Printf.sprintf
                   "Cannot MOVE group item %s to scalar %s: a group holds a \
                    Data constructor, not an integer or bytestring. MOVE a \
                    leaf field instead, or move the group into a USAGE DATA \
                    item."
                   src_desc.name id)
            else
              let dest_pic_is_alphanumeric =
                match dest_desc with
                | Some d -> (
                    match d.picture with
                    | Some pic ->
                        String.contains pic 'X' || String.contains pic 'A'
                    | None -> false)
                | None -> false
              in
              (* A bare WORKING-STORAGE DATA scalar never unwrapped
                 (no unwrap site: [src_needs_unwrap] is false for it) —
                 the CBL-85 arm above is the only diversion, so every
                 other destination keeps the historical raw bind. A
                 qualified WS scalar keeps its own unwrap below. *)
              (match src.node with
              | OpIdentifier _ when not src_needs_unwrap ->
                  with_aligned_value id src_term (fun v ->
                      bind_scalar stored_of_src_repr id v)
              | _ ->
                  unwrap_with
                    (if dest_pic_is_alphanumeric then PUnBData else PUnIData)
                    id))
      in
      (* CBL-62: a group source that contains table fields (but is not
         itself one — a bare table-field source already refused in
         [Transform_expr.transform_operand] above) moves table fields
         without subscripts, located at the source operand. *)
      (match src.node with
       | OpIdentifier src_id ->
           Transform_expr.refuse_group_operand ctx ~loc:src.loc src_id
       | _ -> ());
      (* Handle different destination types *)
      (match dest with
       | OpIdentifier id ->
           (* CBL-62: a bare table field as MOVE destination writes one
              element without a subscript; a group destination that is
              or contains a table field moves table fields without
              subscripts. Both are located compile errors at the
              written operand (write_spans order: [dest]). *)
           (* CBL-62 decided from the term-free kind over the same
              resolution (no term-producing call at this
              destination site; [binding_kind_of] shares every leaf
              with the seam). *)
           Transform_expr.refuse_returned_kind ctx
             ~loc:(Transform_expr.write_operand_loc ctx ~target:0)
             id
             (Transform_expr.binding_kind_of ctx id);
           Transform_expr.refuse_group_operand ctx
             ~loc:(Transform_expr.write_operand_loc ctx ~target:0)
             id;
           (* CBL-68 (user decision 2026-10-27, enforced lane 36 R2,
              lane 36 R7 M2; Q1 lane 36 R10, reviewer r5 blocker): the
              LAST step of this MOVE's lowering. [bind_src] lowers the
              destination's own write (via [bind_scalar] into
              [redefines_splice_write], which lowers the REDEFINES base
              through [transform_identifier] and can raise), so the
              check runs after the arm's complete term is built. *)
           (* Lane 41 L3: a group-to-group MOVE with a byte-copy shape
              binds the destination group (as before) and then copies
              the sending bytes leaf by leaf; a WS-group pair with no
              byte form is a located error. *)
           let t =
             match src.node with
             | OpIdentifier src_id -> (
                 match Transform_expr.group_move_decide ctx src_id id with
                 | Transform_expr.GmHistorical -> bind_src id
                 | Transform_expr.GmBytes shape ->
                     Utils.CpsPatterns.sequence
                       [ bind_src id; transform_group_move_bytes ctx shape ]
                 | Transform_expr.GmRefuse reason ->
                     Error.raise_located !Utils.current_stmt_loc
                       (Printf.sprintf "Cannot MOVE group %s to group %s: %s"
                          src_id id reason))
             | _ -> bind_src id
           in
           Transform_expr.check_move_literal_width ctx src dest;
           t
       | OpArrayAccess (arr, indices) ->
           (* CBL-68 (M3): the written element's declaration, after
              the CBL-57 destination check above (a LINKAGE table
              still reports CBL-57 first). *)
           (* P1 (lane 36 R9, reviewer r4 blocker): no mirror of the
              lowering's subscript checks. CBL-68 runs after the
              destination's own lowering has actually lowered the
              array and subscript terms in the [idx] branch below, so
              every error that lowering raises for this destination
              comes first by construction (CBL-62 on an unsubscripted
              table index, the FUNCTION-argument checks on a call
              index, the 1-based literal refusal, the SCRIPT-PURPOSE
              gate on an index operand - all raised by
              [transform_operand] through the same classifications it
              consumes). A LINKAGE scalar index passes through to the
              width check (read position, no CBL-57 there). The
              multi-dimensional branch keeps L37F's UnsupportedPattern
              with no CBL-68 before it. Qualified subscripted
              destinations keep the write arm's order (the write stays
              unimplemented without lowering any subscript).
              Q1 (lane 36 R10, reviewer r5 blocker): in the [idx]
              branch the check is now the LAST step — after the arm's
              complete ListUpdate term is built. *)
           (* DEBT-CBL-DATA-ARRAY-REMAINDER G3: the stored element keeps
              the destination array's kind — a bytestring scalar moved
              into a PIC X/A array wraps with [bData], not [iData]
              (the [ListUpdate] default, kept for integer arrays). The
              wrap primop is the wrap-side sibling of the shared
              element decision, so reads and writes cannot drift
              apart. Term-free ([array_elem_wrap_primop] never raises),
              so computing it before the lowering does not affect
              precedence. *)
           (* Lane 76 ITEM B: a PIC-less USAGE DATA table element takes
              its writes' kind (USAGE.md CBL-85/CBL-67: a written DATA
              item takes the kind of its writes) — a bytes literal is
              stored with [bData], an integer with [iData], and a value
              that is already Data is stored raw (like the scalar
              DATA-item write, which copies raw). Before, every value
              wrapped with the destination fallback ([iData]), so a
              bytestring write faulted [Expected integer] at run time.
              Term-free like the G3 decision above. *)
           let dest_is_data_table =
             match Transform_expr.find_data_desc ctx arr with
             | Some d ->
                 d.usage = Some Data && d.picture = None && d.map_of = None
                 && not (has_data_children d)
             | None -> false
           in
           (* Lane 76 r6 (controller ruling, review r5 N1): the
              wrapper matches the term actually passed to the store —
              [bData] only for a native bytestring term ([ReprBytes]),
              [iData] only for a native integer ([ReprInt]), raw only
              for a Data term ([ReprData], via [raw_store] below: an
              array Data read is raw Data). [ReprUnknown] keeps the
              historical selection byte-for-byte (the literal,
              FUNCTION and proven-bytes PIC arms, else BASE's
              [PIData]): the [PUnBData]-keyed array arm is REMOVED —
              the stored term is the raw array Data read, never a
              proven-bytestring term. *)
           let raw_store = dest_is_data_table && src_is_data_value in
           let data_table_wrap =
             match src.node with
             | OpLiteral _ -> PBData
               | OpInteger _ | OpBool _ -> PIData
               | OpFunctionCall (fname, _) -> (
                   match
                     Cabol_validation.Type_checker.function_result_kind
                       (Cabol_validation.Type_checker.normalise_function_name
                          fname)
                   with
                   | Cabol_validation.Type_checker.RBytes -> PBData
                   | _ -> PIData)
               | _ ->
                   (* Lane 76 r7: an unproven name keeps main's
                      destination-driven wrap (a DATA table with no
                      proven element type wraps integers). The old
                      bytes-proof helper is subsumed: a proven
                      bytestring reaching value answers Bytes above. *)
                   PIData
           in
           let wrap_data =
             if dest_is_data_table && not raw_store then
               (* Lane 76 r7: a proven native reaching value wraps as
                  itself (ITEM B); anything unproven keeps main's
                  destination-driven wrap byte-for-byte. *)
               (match src_reaching with
               | Transform_context.Lane76_bytes -> PBData
               | Transform_context.Lane76_int -> PIData
               | Transform_context.Lane76_data
               | Transform_context.Lane76_unknown -> data_table_wrap)
             else
               (* Multiply-bound arrays keep the base [iData] default via
                  the shared helper's single-binding rule. *)
               (match Transform_expr.array_elem_wrap_primop ctx dest with
               | Some p -> p
               | None -> PIData)
           in
           (match indices with
            | [idx] ->
                let arr_term =
                  fst (Transform_expr.transform_identifier ctx arr)
                in
                let idx_term = Transform_expr.transform_operand ctx idx in
                (* Q1 (lane 36 R10): CBL-68 is the LAST step — after the
                   arm's complete ListUpdate term is built.
                   Lane 86 r33 (ADDENDUM 17(1)): the stored value
                   aligns to the element picture (see
                   [with_aligned_value] over the array name) and a
                   V-scaled dynamic subscript converts to the integer
                   domain; decimal-literal subscripts keep the located
                   refusal, integer stores keep the historical terms. *)
                let store_aligned src_value =
                  with_aligned_value arr src_value (fun aligned_src ->
                    Transform_expr.lane86_align_subscript ctx idx idx_term
                      (fun aligned_idx ->
                        (match idx with
                         | OpInteger n ->
                             ListUpdate.update_at_index ~wrap_data
                               ~bind_tag:(Transform_expr.tag_plain_write_binder ctx ~target:0)
                               ~raw:raw_store
                               arr_term n
                               aligned_src arr (mk_value VUnit)
                         | _ ->
                             ListUpdate.update_at_dynamic_index ~wrap_data
                               ~bind_tag:(Transform_expr.tag_plain_write_binder ctx ~target:0)
                               ~raw:raw_store
                               arr_term
                               aligned_idx aligned_src arr (mk_value VUnit))))
                in
                (* Lane 86 r34 (review r33 B3): a Data-wrapped source
                   (table element, LINKAGE field) must unwrap to its
                   native value before scale alignment — the conversion
                   multiplies native integers, so raw Data faults
                   (table-to-table MOVE across V scales). The scalar
                   destination path already unwraps ([unwrap_with]);
                   the table path did not. USAGE DATA destinations keep
                   the historical raw store (no conversion runs there);
                   every other source keeps its historical term. *)
                let t =
                  if src_needs_unwrap && not dest_is_data_table then
                    let unwrapped = Utils.fresh_var "muw" in
                    let k = Utils.fresh_cont "muw" in
                    TLetCont (k, [unwrapped],
                      store_aligned (TVar unwrapped),
                      TPrimApp (src_unwrap_primop, [src_term], k))
                  else store_aligned src_term
                in
                (* Lane 80: record the stored element's
                   representation for the typed-FUNCTION-argument
                   read. A literal index records the stored kind (the
                   wrap constructor determines the held value: [bData]
                   holds bytes, [iData] an integer); a verbatim Data
                   store chains a proven source-element kind, else the
                   held value is Data of unproven inner kind. A dynamic
                   index may write any element, so it invalidates the
                   whole array. *)
                (match idx with
                 | OpInteger n ->
                     let stored_elem_repr =
                       if raw_store then
                         (match src.node with
                          | OpArrayAccess (arr2, [OpInteger m]) -> (
                              match
                                Transform_context.lane76_lookup_elem_repr
                                  ctx arr2 m
                              with
                              | Transform_context.Lane76_bytes
                              | Transform_context.Lane76_int as r -> r
                              | _ -> Transform_context.Lane76_data)
                          | _ -> Transform_context.Lane76_data)
                       else if wrap_data = PBData then
                         Transform_context.Lane76_bytes
                       else Transform_context.Lane76_int
                     in
                     Transform_context.lane76_record_elem_repr ctx arr n
                       stored_elem_repr
                 | _ ->
                     Transform_context.lane76_invalidate_array_elems ctx
                       arr);
                Transform_expr.check_move_literal_width ctx src dest;
                t
            | _ ->
                Error.raise (UnsupportedPattern "Multi-dimensional array assignment not yet implemented"))
       | OpQualified (field, record) ->
           (* CBL-68 consults the qualified read resolution first, as
              before (R7 M2/M3: unchanged — the write itself stays
              unimplemented). *)
           Transform_expr.check_move_literal_width ctx src dest;
           if String.contains record '(' then
             Error.raise (UnsupportedPattern
               (Printf.sprintf "Field access on array elements (like %s OF %s) is not yet supported. Consider using a temporary variable." field record))
           else
             Error.raise (UnsupportedPattern "Qualified field assignment in MOVE not yet implemented")
       | OpQualifiedArray (_field, _arr, _indices) ->
           (* CBL-68 consults the qualified read resolution first, as
              before (R7 M2/M3: unchanged — the write itself stays
              unimplemented and still refuses). *)
           Transform_expr.check_move_literal_width ctx src dest;
           Error.raise (UnsupportedPattern "Qualified array field assignment in MOVE not yet implemented")
       | _ ->
           Error.raise (UnsupportedPattern "Invalid destination in MOVE statement"))
  | MoveCorresponding (_src_record, _dest_record, true) ->
      Error.raise (UnsupportedPattern
        "MOVE CORRESPONDING ... WITH DISCLOSURE is only supported by MIDNIGHT-ZKIR-V1")
  | MoveCorresponding (src_record, dest_record, false) ->
      transform_move_corresponding ctx src_record dest_record
  | AddStmt { source = src; dest; on_size_error; not_on_size_error; rounded; _ } ->
      (* CBL-57: refuse before lowering. write_spans order: [dest].
         REDEFINES destinations follow the chain in the check, exactly
         as the splice path below does. A qualified destination
         resolving to LINKAGE storage refuses here; other qualified
         destinations keep the "Complex destination" Unsupported below. *)
      (match dest with
       | OpIdentifier id ->
           Transform_expr.check_plain_write_target ctx ~target:0 id
       | OpArrayAccess (arr, _) ->
           Transform_expr.check_plain_write_target ctx ~target:0 arr
       | OpQualified (field, record) ->
           Transform_expr.check_qualified_write_target ctx ~target:0 field
             [ record ]
       | OpQualifiedMulti (field, records) ->
           Transform_expr.check_qualified_write_target ctx ~target:0 field
             records
       | _ -> ());
      (* Lane 86: size plan for the single receiving field ([None] keeps
         the historical lowering byte-for-byte). *)
      let size_plan =
        match size_dest_name dest with
        | None -> None
        | Some name -> single_size_plan ctx ~statement:"ADD" name on_size_error not_on_size_error
      in
      (* Lane 86 r29 (ADDENDUM 17(1)): unsigned PIC-bounded receivers
         take the absolute value of a truncated sum (COBOL MOVE
         rules); the flag feeds the trunc-mode chain below (the
         ROUNDED binder ignores it). *)
      let abs_unsigned =
        match size_dest_name dest with
        | Some name -> (
            match size_bound_of_dest ctx name with
            | Some b -> not b.size_signed
            | None -> false)
        | None -> false
      in
      (* Lane 86 r3 (review r2 F7): incoming operand representations
         for the checked scalar unwrap, captured before the arm body
         installs its own optimistic integer-store record. *)
      let lane86_dest_repr, lane86_src_repr =
        lane86_capture_operand_repr ctx dest src.node
      in
      let add_body =
        (* CBL-62: arithmetic into an unsubscripted table field reads and
           writes one element without a subscript (write_spans order:
           [dest]). *)
        (match dest with
         | OpIdentifier id ->
             (* CBL-62 decided from the term-free kind over the same
                resolution (destination site; [binding_kind_of]
                shares every leaf with the seam). *)
             Transform_expr.refuse_returned_kind ctx
               ~loc:(Transform_expr.write_operand_loc ctx ~target:0)
               id
               (Transform_expr.binding_kind_of ctx id)
         | _ -> ());
        match dest with
        | OpIdentifier id when Transform_expr.is_redefines_field ctx id ->
            (* DEF-B-03: ADD into a REDEFINES field splices the sum into
               the base field's digits. *)
            let current =
              fst (Transform_expr.transform_identifier ctx id)
            in
            let src_raw = Transform_expr.transform_operand ~loc:src.loc ctx src.node in
            let k = fresh_cont "add" in
            let sum = fresh_var "add_result" in
            with_unwrapped_element_operand ctx src.node src_raw
              (fun src_val ->
                (* Lane 86: the historical store, as a function of the
                   result variable, so the size branch can sequence it
                   after the fit check. *)
                let store_hist res_var =
                  match Transform_expr.redefines_splice_write ctx id (TVar res_var) with
                  | Some splice ->
                      (* Lane 76 r7: the splice stores a native sum
                         into the base. *)
                      Transform_expr.lane76_record_splice_write ctx id
                        Transform_context.Lane76_int;
                      splice
                  | None ->
                      Transform_context.lane76_record_repr ctx id
                        Transform_context.Lane76_int;
                      TLet (id, TVar res_var, mk_value VUnit)
                in
                (* Lane 86 r25 (ADDENDUM 14(1)): rounded-statement
                   value plumbing (see the ADD scalar arm). *)
                let scale_d = Transform_expr.lane86_operand_scale ctx dest
                and scale_s = Transform_expr.lane86_operand_scale ctx src.node in
                let slots, tens =
                  match Transform_expr.lane86_receiver_rounding ctx id with
                  | None -> (0, 0)
                  | Some (s, u) -> (s, u)
                in
                (* Lane 86 r29 (ADDENDUM 17(1)): route through the exact
                   chain whenever any scale is involved (literals and
                   operands align on the decimal point); pure-integer
                   statements keep the historical raw lowering. *)
                let needs_align =
                  scale_d <> 0 || scale_s <> 0 || slots <> 0 || tens <> 0
                in
                let rnd =
                  if not (rounded || needs_align) then None
                  else
                    let numv = fresh_var "exnum"
                    and denv = fresh_var "exden" in
                    let rval = fresh_var "rnd_result" in
                    Some (numv, denv, rval)
                in
                (* Lane 86 r25: the bare ROUNDED store over the
                   redefines splice (or plain store). *)
                let store_rounded rval =
                  match Transform_expr.redefines_splice_write ctx id (TVar rval) with
                  | Some splice -> (
                      match size_bound_of_dest ctx id with
                      | Some b when lane86_scales b ->
                          Transform_expr.lane76_record_splice_write ctx id
                            Transform_context.Lane76_int;
                          lane86_rounded_fit_store b slots rval
                            (fun t ->
                              match Transform_expr.redefines_splice_write ctx id (TVar t) with
                              | Some s -> s
                              | None -> TLet (id, TVar t, mk_value VUnit))
                      | _ ->
                          Transform_expr.lane76_record_splice_write ctx id
                            Transform_context.Lane76_int;
                          splice)
                  | None -> (
                      match size_bound_of_dest ctx id with
                      | Some b when lane86_scales b ->
                          Transform_context.lane76_record_repr ctx id
                            Transform_context.Lane76_int;
                          lane86_rounded_fit_store b slots rval
                            (fun t -> TLet (id, TVar t, mk_value VUnit))
                      | _ ->
                          Transform_context.lane76_record_repr ctx id
                            Transform_context.Lane76_int;
                          let t = TLet (id, TVar rval, mk_value VUnit) in
                          Transform_expr.tag_plain_write_binder ctx
                            ~target:0 id t;
                          t)
                in
                match size_plan with
                | None -> (
                    match rnd with
                    | Some (numv, denv, rval) ->
                        lane86_addsub_round_chain ~mode:(if rounded then `Round else `Trunc) ~abs:abs_unsigned true current scale_d
                          src_val scale_s slots tens
                          (numv, denv, rval)
                          (store_rounded rval)
                    | None -> (
                    match Transform_expr.redefines_splice_write ctx id (TVar sum) with
                    | Some splice -> (
                        match size_bound_of_dest ctx id with
                        | Some b when lane86_scales b ->
                            (* Lane 86 r9 (review r8 B3): a trailing-P
                               store scales (see [lane86_fit_store]);
                               the splice is rebuilt for the truncated
                               variable. *)
                            Transform_expr.lane76_record_splice_write ctx id
                              Transform_context.Lane76_int;
                            TLetCont (k, [sum],
                              lane86_fit_store b
                                (fun t ->
                                  match Transform_expr.redefines_splice_write ctx id (TVar t) with
                                  | Some s -> s
                                  | None -> TLet (id, TVar t, mk_value VUnit))
                                sum,
                              TPrimApp (PAdd, [current; src_val], k))
                        | _ ->
                            Transform_expr.lane76_record_splice_write ctx id
                              Transform_context.Lane76_int;
                            TLetCont (k, [sum], splice, TPrimApp (PAdd, [current; src_val], k)))
                    | None -> (
                        match size_bound_of_dest ctx id with
                        | Some b when lane86_scales b ->
                            (* Lane 86 r9 (review r8 B3): see above. *)
                            Transform_context.lane76_record_repr ctx id
                              Transform_context.Lane76_int;
                            let k = fresh_cont "add" in
                            let sum = fresh_var "add_result" in
                            TLetCont (k, [sum],
                              lane86_fit_store b
                                (fun t -> TLet (id, TVar t, mk_value VUnit))
                                sum,
                              TPrimApp (PAdd, [current; src_val], k))
                        | _ ->
                            Transform_context.lane76_record_repr ctx id
                              Transform_context.Lane76_int;
                            Utils.CpsPatterns.binary_op_assign
                              ~bind_tag:(Transform_expr.tag_plain_write_binder ctx ~target:0)
                              PAdd current src_val id "add")))
                | Some (bound, on_body, not_body, entry, s_on, s_not) ->
                    (* Lane 86 r3 (review r2 F2): a NOT-only statement
                       stores the truncated value on overflow (COBOL:
                       without ON the receiver is not preserved). *)
                    let not_only =
                      Option.is_none on_size_error
                      && Option.is_some not_on_size_error
                    in
                    let sum_var =
                      match rnd with
                      | None -> sum
                      | Some (_, _, rval) -> rval
                    in
                    let ovf_store =
                      if not not_only then Fun.id
                      else fun tail ->
                        match rnd with
                        | Some (_, _, rval) ->
                            bind_size_trunc { bound with size_digits = bound.size_digits + slots } rval
                              (fun t ->
                                Utils.CpsPatterns.sequence
                                  [ store_hist t; tail ])
                        | _ ->
                            bind_size_trunc bound sum (fun t ->
                                Utils.CpsPatterns.sequence
                                  [ store_hist t; tail ])
                    in
                    let s_ovf =
                      if not not_only then s_on
                      else lane86_notonly_ovf_state ctx s_on dest
                    in
                    let fit_prefix =
                      match rnd with
                      | Some (_, _, rval) ->
                          lane86_rounded_fit_store bound slots rval
                            (fun v ->
                              Utils.CpsPatterns.sequence
                                [ store_hist v; not_body ])
                      | None ->
                          lane86_fit_store bound
                            (fun v ->
                              Utils.CpsPatterns.sequence
                                [ store_hist v; not_body ])
                            sum_var
                    in
                    let outer tIf =
                      (* Lane 86 r3 (review r2 F7): scalar Data
                         operands unwrap inside the combiner closure,
                         so stashed rest rebuilds keep the unwrap. *)
                      with_unwrapped_scalar_operand ctx dest
                        ~repr:lane86_dest_repr current
                        (fun current_val ->
                          with_unwrapped_scalar_operand ctx src.node
                            ~repr:lane86_src_repr src_val
                            (fun src_val' ->
                              match rnd with
                              | None ->
                                  TLetCont
                                    (k, [sum], tIf,
                                     TPrimApp
                                       (PAdd, [current_val; src_val'], k))
                              | Some rvars ->
                                  lane86_addsub_round_chain ~mode:(if rounded then `Round else `Trunc) ~abs:false true
                                    current_val scale_d src_val'
                                    scale_s slots tens rvars tIf))
                    in
                    if lane86_addsub_can_stash dest src.node then
                      lane86_stash_addsub ctx stmt bound sum_var on_body
                        fit_prefix outer s_ovf s_not ~ovf_store ~rnd ~slots ~entry;
                    outer
                      (lane86_addsub_check ctx bound rnd slots sum_var ~ovf_store on_body
                         fit_prefix))
        | OpIdentifier id ->
            let current =
              fst (Transform_expr.transform_identifier ctx id)
            in
            let src_raw = Transform_expr.transform_operand ~loc:src.loc ctx src.node in
            with_unwrapped_element_operand ctx src.node src_raw
              (fun src_val ->
                (* Lane 76 r7: arithmetic stores a native integer. *)
                Transform_context.lane76_record_repr ctx id
                  Transform_context.Lane76_int;
                (* Lane 86 r25 (ADDENDUM 14(1)): rounded-statement
                   value plumbing. [None] keeps every historical
                   binding (and artifact) byte-for-byte; [Some]
                   carries the pre-minted exact/round variables, bound
                   by the value chain in each branch below. *)
                let scale_d = Transform_expr.lane86_operand_scale ctx dest
                and scale_s = Transform_expr.lane86_operand_scale ctx src.node in
                let slots, tens =
                  match Transform_expr.lane86_receiver_rounding ctx id with
                  | None -> (0, 0)
                  | Some (s, u) -> (s, u)
                in
                (* Lane 86 r29 (ADDENDUM 17(1)): route through the exact
                   chain whenever any scale is involved (literals and
                   operands align on the decimal point); pure-integer
                   statements keep the historical raw lowering. *)
                let needs_align =
                  scale_d <> 0 || scale_s <> 0 || slots <> 0 || tens <> 0
                in
                let rnd =
                  if not (rounded || needs_align) then None
                  else
                    let numv = fresh_var "exnum"
                    and denv = fresh_var "exden" in
                    let rval = fresh_var "rnd_result" in
                    Some (numv, denv, rval)
                in
                match size_plan with
                | None -> (
                    match rnd with
                    | Some (numv, denv, rval) ->
                        (* Lane 86 r25: bare ROUNDED store — the exact
                           sum rounded at the receiver, then the
                           historical store shape. *)
                        lane86_addsub_round_chain ~mode:(if rounded then `Round else `Trunc) ~abs:abs_unsigned true current scale_d
                          src_val scale_s slots tens
                          (numv, denv, rval)
                          (match size_bound_of_dest ctx id with
                          | Some b when lane86_scales b ->
                              lane86_rounded_fit_store b slots rval
                                (fun t -> TLet (id, TVar t, mk_value VUnit))
                          | _ ->
                              let t =
                                TLet (id, TVar rval, mk_value VUnit)
                              in
                              Transform_expr.tag_plain_write_binder ctx
                                ~target:0 id t;
                              t)
                    | None -> (
                        match size_bound_of_dest ctx id with
                        | Some b when lane86_scales b ->
                            (* Lane 86 r9 (review r8 B3): a trailing-P
                               store scales (see [lane86_fit_store]). *)
                            let k = fresh_cont "add" in
                            let sum = fresh_var "add_result" in
                            TLetCont (k, [sum],
                              lane86_fit_store b
                                (fun t -> TLet (id, TVar t, mk_value VUnit))
                                sum,
                              TPrimApp (PAdd, [current; src_val], k))
                        | _ ->
                            Utils.CpsPatterns.binary_op_assign
                              ~bind_tag:(Transform_expr.tag_plain_write_binder ctx ~target:0)
                              PAdd current src_val
                              id "add"))
                | Some (bound, on_body, not_body, entry, s_on, s_not) ->
                    (* Lane 86: bind the sum, check it, and store only on fit. *)
                    let k = fresh_cont "add" in
                    let sum = fresh_var "add_result" in
                    let sum_var =
                      match rnd with
                      | None -> sum
                      | Some (_, _, rval) -> rval
                    in
                    (* Lane 86 r3 (review r2 F2): a NOT-only statement
                       stores the truncated value on overflow (COBOL:
                       without ON the receiver is not preserved). *)
                    let not_only =
                      Option.is_none on_size_error
                      && Option.is_some not_on_size_error
                    in
                    let ovf_store =
                      if not not_only then Fun.id
                      else fun tail ->
                        match rnd with
                        | Some (_, _, rval) ->
                            bind_size_trunc { bound with size_digits = bound.size_digits + slots } rval
                              (fun t -> TLet (id, TVar t, tail))
                        | _ ->
                            bind_size_trunc bound sum (fun t ->
                                TLet (id, TVar t, tail))
                    in
                    let s_ovf =
                      if not not_only then s_on
                      else lane86_notonly_ovf_state ctx s_on dest
                    in
                    let fit_prefix =
                      match rnd with
                      | Some (_, _, rval) ->
                          lane86_rounded_fit_store bound slots rval
                            (fun v -> TLet (id, TVar v, not_body))
                      | None ->
                          lane86_fit_store bound
                            (fun v -> TLet (id, TVar v, not_body))
                            sum_var
                    in
                    let outer tIf =
                      (* Lane 86 r3 (review r2 F7): scalar Data
                         operands unwrap inside the combiner closure. *)
                      with_unwrapped_scalar_operand ctx dest
                        ~repr:lane86_dest_repr current
                        (fun current_val ->
                          with_unwrapped_scalar_operand ctx src.node
                            ~repr:lane86_src_repr src_val
                            (fun src_val' ->
                              match rnd with
                              | None ->
                                  TLetCont
                                    (k, [sum], tIf,
                                     TPrimApp
                                       (PAdd, [current_val; src_val'], k))
                              | Some rvars ->
                                  lane86_addsub_round_chain ~mode:(if rounded then `Round else `Trunc) ~abs:false true
                                    current_val scale_d src_val'
                                    scale_s slots tens rvars tIf))
                    in
                    if lane86_addsub_can_stash dest src.node then
                      lane86_stash_addsub ctx stmt bound sum_var on_body
                        fit_prefix outer s_ovf s_not ~ovf_store ~rnd ~slots ~entry;
                    outer
                      (lane86_addsub_check ctx bound rnd slots sum_var ~ovf_store on_body
                         fit_prefix))
        | OpArrayAccess (arr, indices) ->
            (match indices with
             | [idx] ->
                 let arr_term =
                   fst (Transform_expr.transform_identifier ctx arr)
                 in
                 let current_raw = Transform_expr.transform_operand ctx (OpArrayAccess (arr, indices)) in
                 let k_add = fresh_cont "add_arr" in
                 let sum = fresh_var "sum" in
                 let src_raw = Transform_expr.transform_operand ~loc:src.loc ctx src.node in
                 (* Lane 86: the historical element store, as a function
                    of the result variable. *)
                 let store_hist res_var =
                   let idx_term = Transform_expr.transform_operand ctx idx in
                   (* Lane 80: arithmetic stores [iData] of the native
                      sum, so a literal index records Int; a dynamic
                      index may write any element, so it invalidates the
                      whole array. *)
                   (match idx with
                    | OpInteger n ->
                        Transform_context.lane76_record_elem_repr ctx arr
                          n Transform_context.Lane76_int
                    | _ ->
                        Transform_context.lane76_invalidate_array_elems
                          ctx arr);
                   match idx with
                   | OpInteger n ->
                       ListUpdate.update_at_index
                         ~bind_tag:(Transform_expr.tag_plain_write_binder ctx ~target:0)
                         arr_term n (TVar res_var) arr
                         (mk_value VUnit)
                   | _ ->
                       (* Lane 86 r33 (ADDENDUM 17(1)): a V-scaled
                          dynamic subscript converts to the integer
                          domain; the value side already aligns
                          through the exact chain above. *)
                       Transform_expr.lane86_align_subscript ctx idx
                         idx_term (fun aligned_idx ->
                         ListUpdate.update_at_dynamic_index
                           ~bind_tag:(Transform_expr.tag_plain_write_binder ctx ~target:0)
                           arr_term aligned_idx (TVar res_var) arr
                           (mk_value VUnit))
                 in
                 with_unwrapped_element_operand ctx                    (OpArrayAccess (arr, indices)) current_raw
                   (fun current_val ->
                     with_unwrapped_element_operand ctx                        src.node src_raw (fun src_val ->
                       (* Lane 86 r25 (ADDENDUM 14(1)): rounded-statement
                          value plumbing (see the ADD scalar arm). *)
                       let scale_d = Transform_expr.lane86_operand_scale ctx dest
                       and scale_s = Transform_expr.lane86_operand_scale ctx src.node in
                       let slots, tens =
                         match Transform_expr.lane86_receiver_rounding ctx arr with
                         | None -> (0, 0)
                         | Some (s, u) -> (s, u)
                       in
                       (* Lane 86 r29 (ADDENDUM 17(1)): route through the exact
                          chain whenever any scale is involved (literals and
                          operands align on the decimal point); pure-integer
                          statements keep the historical raw lowering. *)
                       let needs_align =
                         scale_d <> 0 || scale_s <> 0 || slots <> 0 || tens <> 0
                       in
                       let rnd =
                         if not (rounded || needs_align) then None
                         else
                           let numv = fresh_var "exnum"
                           and denv = fresh_var "exden" in
                           let rval = fresh_var "rnd_result" in
                           Some (numv, denv, rval)
                       in
                       match size_plan with
                       | None -> (
                           match rnd with
                           | Some (numv, denv, rval) ->
                               lane86_addsub_round_chain ~mode:(if rounded then `Round else `Trunc) ~abs:abs_unsigned true
                                 current_val scale_d src_val scale_s
                                 slots tens (numv, denv, rval)
                                 (store_hist rval)
                           | None ->
                               TLetCont (k_add, [sum], store_hist sum,
                                 TPrimApp (PAdd, [current_val; src_val], k_add)))
                       | Some (bound, on_body, not_body, entry, s_on, s_not) ->
                           (* Lane 86 r3 (review r2 F2): a NOT-only
                              statement stores the truncated value on
                              overflow (COBOL: without ON the receiver
                              is not preserved). *)
                           let not_only =
                             Option.is_none on_size_error
                             && Option.is_some not_on_size_error
                           in
                           let sum_var0 =
                             match rnd with
                             | None -> sum
                             | Some (_, _, rval) -> rval
                           in
                           let ovf_store =
                             if not not_only then Fun.id
                             else fun tail ->
                               match rnd with
                               | Some (_, _, rval) ->
                                   bind_size_trunc { bound with size_digits = bound.size_digits + slots } rval
                                     (fun t ->
                                       Utils.CpsPatterns.sequence
                                         [ store_hist t; tail ])
                               | _ ->
                                   bind_size_trunc bound sum (fun t ->
                                       Utils.CpsPatterns.sequence
                                         [ store_hist t; tail ])
                           in
                           let s_ovf =
                             if not not_only then s_on
                             else lane86_notonly_ovf_state ctx s_on dest
                           in
                           let fit_prefix =
                             match rnd with
                             | Some (_, _, rval) ->
                                 lane86_rounded_fit_store bound slots rval
                                   (fun v ->
                                     Utils.CpsPatterns.sequence
                                       [ store_hist v; not_body ])
                             | None ->
                                 lane86_fit_store bound
                                   (fun v ->
                                     Utils.CpsPatterns.sequence
                                       [ store_hist v; not_body ])
                                   sum_var0
                           in
                           let outer tIf =
                             (* Lane 86 r3 (review r2 F7): a scalar
                                source holding Data unwraps here (array
                                operands already unwrapped above). *)
                             with_unwrapped_scalar_operand ctx dest
                               ~repr:lane86_dest_repr current_val
                               (fun current_val' ->
                               with_unwrapped_scalar_operand ctx
                                 src.node ~repr:lane86_src_repr src_val
                                 (fun src_val' ->
                                 match rnd with
                                 | None ->
                                     TLetCont
                                       (k_add, [sum], tIf,
                                        TPrimApp
                                          ( PAdd,
                                            [ current_val'; src_val' ],
                                            k_add ))
                                 | Some rvars ->
                                     lane86_addsub_round_chain ~mode:(if rounded then `Round else `Trunc) ~abs:false true
                                       current_val' scale_d src_val'
                                       scale_s slots tens rvars tIf))
                           in
                           if lane86_addsub_can_stash dest src.node then
                             lane86_stash_addsub ctx stmt bound sum_var0 on_body
                               fit_prefix outer s_ovf s_not ~ovf_store ~rnd ~slots ~entry;
                           outer
                             (lane86_addsub_check ctx bound rnd slots sum_var0 ~ovf_store on_body fit_prefix)))
             | _ ->
                 Error.raise (UnsupportedPattern "Multi-dimensional array arithmetic not yet implemented"))
        | _ ->
            Error.raise (UnsupportedPattern "Complex destination in ADD not yet implemented")
      in
      (* CBL-75 (lane 38, R7): the ADD source is an arithmetic
         operand. The statement body above lowers the destination
         (CBL-57, CBL-62, purpose gates) and the source term, so every
         error the lowering raises for them fires before this check.
         The source reads through [transform_operand], which sees the
         written value, so the check classifies at [`Other]. *)
      Transform_expr.check_cbl75_arith_operand ctx ~statement:"ADD"
        ~site:`Other ~loc:src.loc src.node;
      (* Lane 86: the checked body already sequences both handlers;
         only the historical body needs the wrapper. The join settles
         the post-statement representation state. *)
      (match size_plan with
      | None -> wrap_size_error_handlers ctx add_body not_on_size_error on_size_error
      | Some (_, _, _, entry, s_on, s_not) ->
          let _s_fit_end = size_finish_checked ctx entry s_on s_not in
          add_body)
  | SubtractStmt { source = src; dest; on_size_error; not_on_size_error; rounded; _ } ->
      (* CBL-57: refuse before lowering (write_spans order: [dest]). A
         qualified destination resolving to LINKAGE storage refuses
         here; other qualified destinations keep the "Complex
         destination" Unsupported below. *)
      (match dest with
       | OpIdentifier id ->
           Transform_expr.check_plain_write_target ctx ~target:0 id
       | OpArrayAccess (arr, _) ->
           Transform_expr.check_plain_write_target ctx ~target:0 arr
       | OpQualified (field, record) ->
           Transform_expr.check_qualified_write_target ctx ~target:0 field
             [ record ]
       | OpQualifiedMulti (field, records) ->
           Transform_expr.check_qualified_write_target ctx ~target:0 field
             records
       | _ -> ());
      (* Lane 86: size plan for the single receiving field ([None] keeps
         the historical lowering byte-for-byte). *)
      let size_plan =
        match size_dest_name dest with
        | None -> None
        | Some name -> single_size_plan ctx ~statement:"SUBTRACT" name on_size_error not_on_size_error
      in
      (* Lane 86 r29 (ADDENDUM 17(1)): unsigned PIC-bounded receivers
         take the absolute value of a truncated sum (COBOL MOVE
         rules); the flag feeds the trunc-mode chain below (the
         ROUNDED binder ignores it). *)
      let abs_unsigned =
        match size_dest_name dest with
        | Some name -> (
            match size_bound_of_dest ctx name with
            | Some b -> not b.size_signed
            | None -> false)
        | None -> false
      in
      (* Lane 86 r3 (review r2 F7): incoming operand representations
         for the checked scalar unwrap, captured before the arm body
         installs its own optimistic integer-store record. *)
      let lane86_dest_repr, lane86_src_repr =
        lane86_capture_operand_repr ctx dest src.node
      in
      let sub_body =
        (* CBL-62: arithmetic into an unsubscripted table field reads and
           writes one element without a subscript (write_spans order:
           [dest]). *)
        (match dest with
         | OpIdentifier id ->
             (* CBL-62 decided from the term-free kind over the same
                resolution (destination site; [binding_kind_of]
                shares every leaf with the seam). *)
             Transform_expr.refuse_returned_kind ctx
               ~loc:(Transform_expr.write_operand_loc ctx ~target:0)
               id
               (Transform_expr.binding_kind_of ctx id)
         | _ -> ());
        match dest with
        | OpIdentifier id when Transform_expr.is_redefines_field ctx id ->
            (* DEF-B-03: SUBTRACT from a REDEFINES field splices the
               difference into the base field's digits. *)
            let current =
              fst (Transform_expr.transform_identifier ctx id)
            in
            let src_raw = Transform_expr.transform_operand ~loc:src.loc ctx src.node in
            let k = fresh_cont "sub" in
            let diff = fresh_var "sub_result" in
            with_unwrapped_element_operand ctx src.node src_raw
              (fun src_val ->
                (* Lane 86: the historical store, as a function of the
                   result variable. *)
                let store_hist res_var =
                  match Transform_expr.redefines_splice_write ctx id (TVar res_var) with
                  | Some splice ->
                      (* Lane 76 r7: the splice stores a native
                         difference into the base. *)
                      Transform_expr.lane76_record_splice_write ctx id
                        Transform_context.Lane76_int;
                      splice
                  | None ->
                      Transform_context.lane76_record_repr ctx id
                        Transform_context.Lane76_int;
                      TLet (id, TVar res_var, mk_value VUnit)
                in
                (* Lane 86 r25 (ADDENDUM 14(1)): rounded-statement
                   value plumbing (see the ADD scalar arm). *)
                let scale_d = Transform_expr.lane86_operand_scale ctx dest
                and scale_s = Transform_expr.lane86_operand_scale ctx src.node in
                let slots, tens =
                  match Transform_expr.lane86_receiver_rounding ctx id with
                  | None -> (0, 0)
                  | Some (s, u) -> (s, u)
                in
                (* Lane 86 r29 (ADDENDUM 17(1)): route through the exact
                   chain whenever any scale is involved (literals and
                   operands align on the decimal point); pure-integer
                   statements keep the historical raw lowering. *)
                let needs_align =
                  scale_d <> 0 || scale_s <> 0 || slots <> 0 || tens <> 0
                in
                let rnd =
                  if not (rounded || needs_align) then None
                  else
                    let numv = fresh_var "exnum"
                    and denv = fresh_var "exden" in
                    let rval = fresh_var "rnd_result" in
                    Some (numv, denv, rval)
                in
                (* Lane 86 r25: the bare ROUNDED store over the
                   redefines splice (or plain store). *)
                let store_rounded rval =
                  match Transform_expr.redefines_splice_write ctx id (TVar rval) with
                  | Some splice -> (
                      match size_bound_of_dest ctx id with
                      | Some b when lane86_scales b ->
                          Transform_expr.lane76_record_splice_write ctx id
                            Transform_context.Lane76_int;
                          lane86_rounded_fit_store b slots rval
                            (fun t ->
                              match Transform_expr.redefines_splice_write ctx id (TVar t) with
                              | Some s -> s
                              | None -> TLet (id, TVar t, mk_value VUnit))
                      | _ ->
                          Transform_expr.lane76_record_splice_write ctx id
                            Transform_context.Lane76_int;
                          splice)
                  | None -> (
                      match size_bound_of_dest ctx id with
                      | Some b when lane86_scales b ->
                          Transform_context.lane76_record_repr ctx id
                            Transform_context.Lane76_int;
                          lane86_rounded_fit_store b slots rval
                            (fun t -> TLet (id, TVar t, mk_value VUnit))
                      | _ ->
                          Transform_context.lane76_record_repr ctx id
                            Transform_context.Lane76_int;
                          let t = TLet (id, TVar rval, mk_value VUnit) in
                          Transform_expr.tag_plain_write_binder ctx
                            ~target:0 id t;
                          t)
                in
                match size_plan with
                | None -> (
                    match rnd with
                    | Some (numv, denv, rval) ->
                        lane86_addsub_round_chain ~mode:(if rounded then `Round else `Trunc) ~abs:abs_unsigned false current scale_d
                          src_val scale_s slots tens
                          (numv, denv, rval)
                          (store_rounded rval)
                    | None -> (
                        match Transform_expr.redefines_splice_write ctx id (TVar diff) with
                        | Some splice -> (
                            match size_bound_of_dest ctx id with
                            | Some b when lane86_scales b ->
                                (* Lane 86 r9 (review r8 B3): a trailing-P
                                   store scales (see [lane86_fit_store]);
                                   the splice is rebuilt for the truncated
                                   variable. *)
                                Transform_expr.lane76_record_splice_write ctx id
                                  Transform_context.Lane76_int;
                                TLetCont (k, [diff],
                                  lane86_fit_store b
                                    (fun t ->
                                      match Transform_expr.redefines_splice_write ctx id (TVar t) with
                                      | Some s -> s
                                      | None -> TLet (id, TVar t, mk_value VUnit))
                                    diff,
                                  TPrimApp (PSub, [current; src_val], k))
                            | _ ->
                                Transform_expr.lane76_record_splice_write ctx id
                                  Transform_context.Lane76_int;
                                TLetCont (k, [diff], splice, TPrimApp (PSub, [current; src_val], k)))
                        | None -> (
                            match size_bound_of_dest ctx id with
                            | Some b when lane86_scales b ->
                                (* Lane 86 r9 (review r8 B3): see above. *)
                                Transform_context.lane76_record_repr ctx id
                                  Transform_context.Lane76_int;
                                let k = fresh_cont "sub" in
                                let diff = fresh_var "sub_result" in
                                TLetCont (k, [diff],
                                  lane86_fit_store b
                                    (fun t -> TLet (id, TVar t, mk_value VUnit))
                                    diff,
                                  TPrimApp (PSub, [current; src_val], k))
                            | _ ->
                                Transform_context.lane76_record_repr ctx id
                                  Transform_context.Lane76_int;
                                Utils.CpsPatterns.binary_op_assign
                                  ~bind_tag:(Transform_expr.tag_plain_write_binder ctx ~target:0)
                                  PSub current src_val id "sub")))
                | Some (bound, on_body, not_body, entry, s_on, s_not) ->
                    (* Lane 86 r3 (review r2 F2): a NOT-only statement
                       stores the truncated value on overflow (COBOL:
                       without ON the receiver is not preserved). *)
                    let not_only =
                      Option.is_none on_size_error
                      && Option.is_some not_on_size_error
                    in
                    let diff_var =
                      match rnd with
                      | None -> diff
                      | Some (_, _, rval) -> rval
                    in
                    let ovf_store =
                      if not not_only then Fun.id
                      else fun tail ->
                        match rnd with
                        | Some (_, _, rval) ->
                            bind_size_trunc { bound with size_digits = bound.size_digits + slots } rval
                              (fun t ->
                                Utils.CpsPatterns.sequence
                                  [ store_hist t; tail ])
                        | _ ->
                            bind_size_trunc bound diff (fun t ->
                                Utils.CpsPatterns.sequence
                                  [ store_hist t; tail ])
                    in
                    let s_ovf =
                      if not not_only then s_on
                      else lane86_notonly_ovf_state ctx s_on dest
                    in
                    let fit_prefix =
                      match rnd with
                      | Some (_, _, rval) ->
                          lane86_rounded_fit_store bound slots rval
                            (fun v ->
                              Utils.CpsPatterns.sequence
                                [ store_hist v; not_body ])
                      | None ->
                          lane86_fit_store bound
                            (fun v ->
                              Utils.CpsPatterns.sequence
                                [ store_hist v; not_body ])
                            diff_var
                    in
                    let outer tIf =
                      (* Lane 86 r3 (review r2 F7): scalar Data
                         operands unwrap inside the combiner closure. *)
                      with_unwrapped_scalar_operand ctx dest
                        ~repr:lane86_dest_repr current
                        (fun current_val ->
                          with_unwrapped_scalar_operand ctx src.node
                            ~repr:lane86_src_repr src_val
                            (fun src_val' ->
                              match rnd with
                              | None ->
                                  TLetCont
                                    (k, [diff], tIf,
                                     TPrimApp
                                       (PSub, [current_val; src_val'], k))
                              | Some rvars ->
                                  lane86_addsub_round_chain ~mode:(if rounded then `Round else `Trunc) ~abs:false false
                                    current_val scale_d src_val'
                                    scale_s slots tens rvars tIf))
                    in
                    if lane86_addsub_can_stash dest src.node then
                      lane86_stash_addsub ctx stmt bound diff_var on_body
                        fit_prefix outer s_ovf s_not ~ovf_store ~rnd ~slots ~entry;
                    outer
                      (lane86_addsub_check ctx bound rnd slots diff_var ~ovf_store on_body
                         fit_prefix))
        | OpIdentifier id ->
            let current =
              fst (Transform_expr.transform_identifier ctx id)
            in
            let src_raw = Transform_expr.transform_operand ~loc:src.loc ctx src.node in
            with_unwrapped_element_operand ctx src.node src_raw
              (fun src_val ->
                (* Lane 76 r7: arithmetic stores a native integer. *)
                Transform_context.lane76_record_repr ctx id
                  Transform_context.Lane76_int;
                (* Lane 86 r25 (ADDENDUM 14(1)): rounded-statement
                   value plumbing (see the ADD scalar arm). *)
                let scale_d = Transform_expr.lane86_operand_scale ctx dest
                and scale_s = Transform_expr.lane86_operand_scale ctx src.node in
                let slots, tens =
                  match Transform_expr.lane86_receiver_rounding ctx id with
                  | None -> (0, 0)
                  | Some (s, u) -> (s, u)
                in
                (* Lane 86 r29 (ADDENDUM 17(1)): route through the exact
                   chain whenever any scale is involved (literals and
                   operands align on the decimal point); pure-integer
                   statements keep the historical raw lowering. *)
                let needs_align =
                  scale_d <> 0 || scale_s <> 0 || slots <> 0 || tens <> 0
                in
                let rnd =
                  if not (rounded || needs_align) then None
                  else
                    let numv = fresh_var "exnum"
                    and denv = fresh_var "exden" in
                    let rval = fresh_var "rnd_result" in
                    Some (numv, denv, rval)
                in
                match size_plan with
                | None -> (
                    match rnd with
                    | Some (numv, denv, rval) ->
                        (* Lane 86 r25: bare ROUNDED store — the exact
                           difference rounded at the receiver, then
                           the historical store shape. *)
                        lane86_addsub_round_chain ~mode:(if rounded then `Round else `Trunc) ~abs:abs_unsigned false current scale_d
                          src_val scale_s slots tens
                          (numv, denv, rval)
                          (match size_bound_of_dest ctx id with
                          | Some b when lane86_scales b ->
                              lane86_rounded_fit_store b slots rval
                                (fun t -> TLet (id, TVar t, mk_value VUnit))
                          | _ ->
                              let t =
                                TLet (id, TVar rval, mk_value VUnit)
                              in
                              Transform_expr.tag_plain_write_binder ctx
                                ~target:0 id t;
                              t)
                    | None -> (
                        match size_bound_of_dest ctx id with
                        | Some b when lane86_scales b ->
                            (* Lane 86 r9 (review r8 B3): a trailing-P
                               store scales (see [lane86_fit_store]). *)
                            let k = fresh_cont "sub" in
                            let diff = fresh_var "sub_result" in
                            TLetCont (k, [diff],
                              lane86_fit_store b
                                (fun t -> TLet (id, TVar t, mk_value VUnit))
                                diff,
                              TPrimApp (PSub, [current; src_val], k))
                        | _ ->
                            Utils.CpsPatterns.binary_op_assign
                              ~bind_tag:(Transform_expr.tag_plain_write_binder ctx ~target:0)
                              PSub current src_val
                              id "sub"))
                | Some (bound, on_body, not_body, entry, s_on, s_not) ->
                    (* Lane 86: bind the difference, check it, store only on fit. *)
                    let k = fresh_cont "sub" in
                    let diff = fresh_var "sub_result" in
                    let diff_var =
                      match rnd with
                      | None -> diff
                      | Some (_, _, rval) -> rval
                    in
                    (* Lane 86 r3 (review r2 F2): a NOT-only statement
                       stores the truncated value on overflow (COBOL:
                       without ON the receiver is not preserved). *)
                    let not_only =
                      Option.is_none on_size_error
                      && Option.is_some not_on_size_error
                    in
                    let ovf_store =
                      if not not_only then Fun.id
                      else fun tail ->
                        match rnd with
                        | Some (_, _, rval) ->
                            bind_size_trunc { bound with size_digits = bound.size_digits + slots } rval
                              (fun t -> TLet (id, TVar t, tail))
                        | _ ->
                            bind_size_trunc bound diff (fun t ->
                                TLet (id, TVar t, tail))
                    in
                    let s_ovf =
                      if not not_only then s_on
                      else lane86_notonly_ovf_state ctx s_on dest
                    in
                    let fit_prefix =
                      match rnd with
                      | Some (_, _, rval) ->
                          lane86_rounded_fit_store bound slots rval
                            (fun v -> TLet (id, TVar v, not_body))
                      | None ->
                          lane86_fit_store bound
                            (fun v -> TLet (id, TVar v, not_body))
                            diff_var
                    in
                    let outer tIf =
                      (* Lane 86 r3 (review r2 F7): scalar Data
                         operands unwrap inside the combiner closure. *)
                      with_unwrapped_scalar_operand ctx dest
                        ~repr:lane86_dest_repr current
                        (fun current_val ->
                          with_unwrapped_scalar_operand ctx src.node
                            ~repr:lane86_src_repr src_val
                            (fun src_val' ->
                              match rnd with
                              | None ->
                                  TLetCont
                                    (k, [diff], tIf,
                                     TPrimApp
                                       (PSub, [current_val; src_val'], k))
                              | Some rvars ->
                                  lane86_addsub_round_chain ~mode:(if rounded then `Round else `Trunc) ~abs:false false
                                    current_val scale_d src_val'
                                    scale_s slots tens rvars tIf))
                    in
                    if lane86_addsub_can_stash dest src.node then
                      lane86_stash_addsub ctx stmt bound diff_var on_body
                        fit_prefix outer s_ovf s_not ~ovf_store ~rnd ~slots ~entry;
                    outer
                      (lane86_addsub_check ctx bound rnd slots diff_var ~ovf_store on_body
                         fit_prefix))
        | OpArrayAccess (arr, indices) ->
            (match indices with
             | [idx] ->
                 let arr_term =
                   fst (Transform_expr.transform_identifier ctx arr)
                 in
                 let current_raw = Transform_expr.transform_operand ctx (OpArrayAccess (arr, indices)) in
                 let k_sub = fresh_cont "sub_arr" in
                 let diff = fresh_var "diff" in
                 let src_raw = Transform_expr.transform_operand ~loc:src.loc ctx src.node in
                 (* Lane 86: the historical element store, as a function
                    of the result variable. *)
                 let store_hist res_var =
                   let idx_term = Transform_expr.transform_operand ctx idx in
                   (* Lane 80: arithmetic stores [iData] of the native
                      difference, so a literal index records Int; a
                      dynamic index may write any element, so it
                      invalidates the whole array. *)
                   (match idx with
                    | OpInteger n ->
                        Transform_context.lane76_record_elem_repr ctx arr
                          n Transform_context.Lane76_int
                    | _ ->
                        Transform_context.lane76_invalidate_array_elems
                          ctx arr);
                   match idx with
                   | OpInteger n ->
                       ListUpdate.update_at_index
                         ~bind_tag:(Transform_expr.tag_plain_write_binder ctx ~target:0)
                         arr_term n (TVar res_var) arr
                         (mk_value VUnit)
                   | _ ->
                       (* Lane 86 r33 (ADDENDUM 17(1)): a V-scaled
                          dynamic subscript converts to the integer
                          domain; the value side already aligns
                          through the exact chain above. *)
                       Transform_expr.lane86_align_subscript ctx idx
                         idx_term (fun aligned_idx ->
                         ListUpdate.update_at_dynamic_index
                           ~bind_tag:(Transform_expr.tag_plain_write_binder ctx ~target:0)
                           arr_term aligned_idx (TVar res_var) arr
                           (mk_value VUnit))
                 in
                 with_unwrapped_element_operand ctx                    (OpArrayAccess (arr, indices)) current_raw
                   (fun current_val ->
                     with_unwrapped_element_operand ctx                        src.node src_raw (fun src_val ->
                       (* Lane 86 r25 (ADDENDUM 14(1)): rounded-statement
                          value plumbing (see the ADD scalar arm). *)
                       let scale_d = Transform_expr.lane86_operand_scale ctx dest
                       and scale_s = Transform_expr.lane86_operand_scale ctx src.node in
                       let slots, tens =
                         match Transform_expr.lane86_receiver_rounding ctx arr with
                         | None -> (0, 0)
                         | Some (s, u) -> (s, u)
                       in
                       (* Lane 86 r29 (ADDENDUM 17(1)): route through the exact
                          chain whenever any scale is involved (literals and
                          operands align on the decimal point); pure-integer
                          statements keep the historical raw lowering. *)
                       let needs_align =
                         scale_d <> 0 || scale_s <> 0 || slots <> 0 || tens <> 0
                       in
                       let rnd =
                         if not (rounded || needs_align) then None
                         else
                           let numv = fresh_var "exnum"
                           and denv = fresh_var "exden" in
                           let rval = fresh_var "rnd_result" in
                           Some (numv, denv, rval)
                       in
                       match size_plan with
                       | None -> (
                           match rnd with
                           | Some (numv, denv, rval) ->
                               lane86_addsub_round_chain ~mode:(if rounded then `Round else `Trunc) ~abs:abs_unsigned false
                                 current_val scale_d src_val scale_s
                                 slots tens (numv, denv, rval)
                                 (store_hist rval)
                           | None ->
                               TLetCont (k_sub, [diff], store_hist diff,
                                 TPrimApp (PSub, [current_val; src_val], k_sub)))
                       | Some (bound, on_body, not_body, entry, s_on, s_not) ->
                           (* Lane 86 r3 (review r2 F2): a NOT-only
                              statement stores the truncated value on
                              overflow (COBOL: without ON the receiver
                              is not preserved). *)
                           let not_only =
                             Option.is_none on_size_error
                             && Option.is_some not_on_size_error
                           in
                           let diff_var =
                             match rnd with
                             | None -> diff
                             | Some (_, _, rval) -> rval
                           in
                           let ovf_store =
                             if not not_only then Fun.id
                             else fun tail ->
                               match rnd with
                               | Some (_, _, rval) ->
                                   bind_size_trunc { bound with size_digits = bound.size_digits + slots } rval
                                     (fun t ->
                                       Utils.CpsPatterns.sequence
                                         [ store_hist t; tail ])
                               | _ ->
                                   bind_size_trunc bound diff (fun t ->
                                       Utils.CpsPatterns.sequence
                                         [ store_hist t; tail ])
                           in
                           let s_ovf =
                             if not not_only then s_on
                             else lane86_notonly_ovf_state ctx s_on dest
                           in
                           let fit_prefix =
                             match rnd with
                             | Some (_, _, rval) ->
                                 lane86_rounded_fit_store bound slots rval
                                   (fun v ->
                                     Utils.CpsPatterns.sequence
                                       [ store_hist v; not_body ])
                             | None ->
                                 lane86_fit_store bound
                                   (fun v ->
                                     Utils.CpsPatterns.sequence
                                       [ store_hist v; not_body ])
                                   diff_var
                           in
                           let outer tIf =
                             (* Lane 86 r3 (review r2 F7): a scalar
                                source holding Data unwraps here (array
                                operands already unwrapped above). *)
                             with_unwrapped_scalar_operand ctx dest
                               ~repr:lane86_dest_repr current_val
                               (fun current_val' ->
                               with_unwrapped_scalar_operand ctx
                                 src.node ~repr:lane86_src_repr src_val
                                 (fun src_val' ->
                                 match rnd with
                                 | None ->
                                     TLetCont
                                       (k_sub, [diff], tIf,
                                        TPrimApp
                                          ( PSub,
                                            [ current_val'; src_val' ],
                                            k_sub ))
                                 | Some rvars ->
                                     lane86_addsub_round_chain ~mode:(if rounded then `Round else `Trunc) ~abs:false false
                                       current_val' scale_d src_val'
                                       scale_s slots tens rvars tIf))
                           in
                           if lane86_addsub_can_stash dest src.node then
                             lane86_stash_addsub ctx stmt bound diff_var on_body
                               fit_prefix outer s_ovf s_not ~ovf_store ~rnd ~slots ~entry;
                           outer
                             (lane86_addsub_check ctx bound rnd slots diff_var ~ovf_store on_body fit_prefix)))
             | _ ->
                 Error.raise (UnsupportedPattern "Multi-dimensional array arithmetic not yet implemented"))
        | _ ->
            Error.raise (UnsupportedPattern "Complex destination in SUBTRACT not yet implemented")
      in
      (* CBL-75 (lane 38, R7): the SUBTRACT source is an arithmetic
         operand. The statement body above lowers the destination
         (CBL-57, CBL-62, purpose gates) and the source term, so every
         error the lowering raises for them fires before this check.
         The source reads through [transform_operand], which sees the
         written value, so the check classifies at [`Other]. *)
      Transform_expr.check_cbl75_arith_operand ctx ~statement:"SUBTRACT"
        ~site:`Other ~loc:src.loc src.node;
      (* Lane 86: the checked body already sequences both handlers;
         only the historical body needs the wrapper. The join settles
         the post-statement representation state. *)
      (match size_plan with
      | None -> wrap_size_error_handlers ctx sub_body not_on_size_error on_size_error
      | Some (_, _, _, entry, s_on, s_not) ->
          let _s_fit_end = size_finish_checked ctx entry s_on s_not in
          sub_body)
  | ComputeStmt { dest; dest_rounded; extra_dests; extra_rounded; expr; on_size_error; not_on_size_error } ->
      (* CBL-57: refuse every target before lowering (write_spans
         order: [dest; extra_dests...]). *)
      Transform_expr.check_plain_write_target ctx ~target:0 dest;
      List.iteri
        (fun i extra ->
          Transform_expr.check_plain_write_target ctx ~target:(i + 1) extra)
        extra_dests;
      (* Multi-target (#152): bind the expression once at [dest],
         then chain a TLet shadow for each extra target that
         reads the freshly-bound [dest] value. The chain ordering
         doesn't matter semantically (each extra reads the same
         primary value); shadowing keeps them all in scope for
         the rest of the procedure body. *)
      (* CBL-62: COMPUTE into an unsubscripted table field writes one
         element without a subscript (write_spans order:
         [dest; extra_dests...]). *)
      Transform_expr.refuse_returned_kind ctx
        ~loc:(Transform_expr.write_operand_loc ctx ~target:0)
        dest
        (Transform_expr.binding_kind_of ctx dest);
      List.iteri
        (fun i extra ->
          Transform_expr.refuse_returned_kind ctx
            ~loc:(Transform_expr.write_operand_loc ctx ~target:(i + 1))
            extra
            (Transform_expr.binding_kind_of ctx extra))
        extra_dests;
      (* Lane 86: size plan over every receiving field. [None] keeps
         the historical lowering byte-for-byte (no clause, or no
         receiver is PIC-bounded). The ON body lowers before the
         expression: divisor guards jump straight to it. *)
      let size_plan =
        match on_size_error, not_on_size_error with
        | None, None -> None
        | _ ->
            let bounds = List.map (size_bound_of_dest ctx) (dest :: extra_dests) in
            if List.for_all Option.is_none bounds
               && size_divisors [] expr = [] then
              (* Lane 86 r24 (review r22 B2): no derivable bound on
                 any receiver and no divisor guard to run — the
                 historical lowering would silently drop the ON body,
                 so the checked statement is refused instead. A
                 zero divisor keeps the guards-only plan (the ON
                 body runs on divide-by-zero). *)
              lane86_refuse_unbounded_receiver ctx "COMPUTE" dest
            else
              (* Lane 86 r2 (review r1 B5): no PIC-bounded receiver
                 exempts the capacity comparison, but a zero divisor
                 is still a size error when the clause is present, so
                 a divide with only USAGE DATA receivers keeps a
                 guards-only plan (unconditional stores, no overflow
                 check). A divide-free statement keeps the historical
                 lowering byte-for-byte. *)
              let entry = Transform_context.lane76_snapshot_repr ctx in
              let on_zero =
                match on_size_error with
                | Some stmts -> transform_stmts ctx stmts
                | None -> mk_value VUnit
              in
              (* Lane 86 r8 (review r6 B1/B2): bind the arm flag on
                 the divisor-zero arm too (it runs the ON body, so it
                 is an overflow arm). A nested exit selecting per-arm
                 packs on the flag then serves the zero arm with the
                 overflow pack — sound when the zero and overflow
                 ends agree on every exported shadow (checked by the
                 takeless two-way path); unwrapped, the flag read on
                 the zero arm would be unbound. Straight-line takes
                 keep a dead binding (value-identical). *)
              let on_zero = lane86_flag_wrap ctx true on_zero in
              let s_on = Transform_context.lane76_snapshot_repr ctx in
              Transform_context.lane76_restore_repr ctx entry;
              Some (bounds, entry, s_on, on_zero)
      in
      (* Lane 86 r3 (review r2 F2): a NOT-only statement stores the
         truncated value into each overflowing receiver on overflow
         (COBOL: without ON the receiver is not preserved) and skips
         the NOT body. *)
      let not_only =
        Option.is_none on_size_error
        && Option.is_some not_on_size_error
      in
      let raw_term =
        Transform_expr.transform_arith_expr ~statement:"COMPUTE" ctx expr
      in
      (* When the COMPUTE expression is a single-leaf AEOperand
         that resolves to a Data value (LINKAGE field), the
         expression transform returns the raw Data without
         applying UnIData / UnBData — AEBinary and CondCompare
         handle the unwrap on bound operands via maybe_unwrap_int,
         but a bare AEOperand short-circuits past that. Detect
         this here and wrap so the destination ends up holding a
         raw integer / bytestring rather than Data Integer /
         Data Bytestring. Without this, contracts had to write
         the `COMPUTE WS = 0 + LINKAGE-INT` workaround that
         surfaced in QW3 (crowdsale_pool) and QW4
         (multisig_rotation). *)
      let expr_is_bytes = Transform_expr.is_bytestring_expr ctx expr in
      let expr_term, expr_is_unwrapped_linkage =
        match expr.node with
        | AEOperand _
          when Transform_expr.is_linkage_field_expr ctx expr ->
            let bound = fresh_var "compute_raw" in
            let unwrap_op =
              if expr_is_bytes then PUnBData else PUnIData
            in
            let unwrapped = fresh_var "compute_unwrap" in
            (TLet (bound, raw_term,
               bind_primop unwrap_op [TVar bound] unwrapped
                 (TVar unwrapped)),
             true)
        | _ -> (raw_term, false)
      in
      (* Lane 76 r7: the destination stores the expression's value —
         the linkage-operand case stores the unwrap's native kind,
         anything else stores the built term's representation.
         Inert until the r7 consumers read the cell.
         Lane 86 r8 (review r6 B2): a binary arithmetic expression
         evaluates to a native integer (linkage operands are
         unwrapped above; a Data-holding WS operand faults the
         primop before any store), so the fit and truncation stores
         hold [Int] — not the [Unknown] the lowered continuation
         term reports. Recording [Unknown] lets a later nested-loop
         export-pack refinement inherit the pre-loop Data
         representation on an arm that actually stored a native
         ([mkCons] element mismatch at run time). *)
      let stored =
        if expr_is_unwrapped_linkage then
          if expr_is_bytes then Transform_context.Lane76_bytes
          else Transform_context.Lane76_int
        else
          match expr.node with
          | AEBinary _ -> Transform_context.Lane76_int
          | _ -> Transform_expr.lane76_repr_of_term ctx expr_term
      in
      (* U1 (lane 38, R8, review R5 blocker): no bare-COMPUTE
         refusal. A program-wide "written somewhere" flag cannot
         justify refusing `COMPUTE WS-M = CURRENT-POLICY-ID.` — BASE
         compiles it whatever the write (after the read, a false
         conditional, an unused paragraph) and evaluates the policy
         bytes. The bare COMPUTE operand keeps BASE's outcome in
         every case (proven-only rule: the read's kind depends on
         flow, so it is not proven). *)
      let chain =
        List.fold_right
          (fun (i, extra) acc ->
            let t = TLet (extra, TVar dest, acc) in
            (* Lane 69 r10 (R9-B3): each extra destination binds the
               freshly-bound primary under its own installation. *)
            Transform_expr.tag_plain_write_binder ctx ~target:(i + 1)
              extra t;
            t)
          (List.mapi (fun i extra -> (i, extra)) extra_dests)
          (mk_value VUnit)
      in
      (* Lane 86 r25 (ADDENDUM 14(1)): per-receiver ROUNDED flags,
         aligned with [dest :: extra_dests]. [has_rounded] selects the
         rounded lowering below; [need_classic] keeps the classic
         value for unrounded co-receivers (which keep today's
         truncation exactly, e.g. 7/2*2 stores 6 while a rounded
         co-receiver stores 7). *)
      let recv_flags = dest_rounded :: extra_rounded in
      let has_rounded = List.exists Fun.id recv_flags in
      let recv_dests = dest :: extra_dests in
      (* Lane 86 r29 (ADDENDUM 17(1)): per-receiver decimal scales
         and the expression's maximum leaf scale. [need_exact] routes
         a statement through the exact intermediate whenever any scale
         is involved — a ROUNDED receiver, a V/.-edited receiver, a
         V/.-edited or decimal operand; pure-integer statements keep
         the classic lowering byte-for-byte.
         Lane 86 r33 (ADDENDUM 18): a division anywhere in the
         expression also routes through the exact intermediate, even
         over all-integer receivers — per-operation truncation can
         only change the stored value across a division, so the whole
         expression evaluates exactly and truncates (or rounds) once
         at the store. Addition/subtraction/multiplication-only
         integer statements keep the classic lowering
         byte-for-byte. *)
      let expr_scale = Transform_expr.lane86_expr_max_scale ctx expr in
      let expr_has_divide = Transform_expr.lane86_expr_has_divide expr in
      (* Lane 86 r36 (B6): a handler-less all-integer COMPUTE whose
         expression is a single top-level division with division-free
         operands keeps the classic lowering byte-for-byte. The exact
         intermediate is value-identical here (both lower to on-chain
         truncating quotient: [PDiv]/[PQuotient] both print
         [quotientInteger]; the sign normalization is a no-op over a
         truncating quotient), and both fault paths are the same
         builtin division-by-zero error (the None size plan carries no
         ON SIZE ERROR body, and [fault] below is a deliberate
         [PDiv (1, 0)] error). Multi-operation division expressions
         stay exact (per-operation truncation can differ across a
         division — r33 ADDENDUM 18), as do scaled, rounded,
         unsigned-receiver (B3' absolute-value store), or
         handler-carrying statements. Plain-integer receivers report
         [Some (0, 0)] rounding (see [pic_decimal_slots]), so the
         receiver test accepts [None] and [(0, 0)] alike. *)
      let expr_single_int_divide =
        Option.is_none size_plan && expr_scale = 0 && not has_rounded
        && (match expr.node with
            | AEBinary (l, Divide, r) ->
                (not (Transform_expr.lane86_expr_has_divide l))
                && not (Transform_expr.lane86_expr_has_divide r)
            | _ -> false)
        && List.for_all
             (fun d ->
               match Transform_expr.lane86_receiver_rounding ctx d with
               | None -> true
               | Some (s, u) -> s = 0 && u = 0)
             recv_dests
        && List.for_all
             (fun d ->
               match size_bound_of_dest ctx d with
               | None -> true
               | Some b -> b.size_signed)
             recv_dests
      in
      let need_exact =
        (has_rounded || expr_scale > 0 || expr_has_divide
        || List.exists
             (fun d ->
               match Transform_expr.lane86_receiver_rounding ctx d with
               | None -> false
               | Some (s, u) -> s <> 0 || u <> 0)
             recv_dests)
        && not expr_single_int_divide
      in
      (* Lane 86 r25 (ADDENDUM 14(1)): [Some (rval, slots, tens, mode)]
         per exact-needing receiver — the value at its own scale,
         bound from the shared exact intermediate. [`Round] is the
         round-half-away-from-zero value for ROUNDED receivers;
         [`Trunc abs] truncates toward zero for plain numeric
         receivers ([abs] for unsigned receivers, COBOL MOVE rules).
         [None] keeps the classic value (non-numeric receivers, and
         integer receivers over an all-integer expression). *)
      let recv_rvals =
        List.map2
          (fun d is_r ->
            let slots, tens =
              match Transform_expr.lane86_receiver_rounding ctx d with
              | None -> (0, 0)
              | Some (s, u) -> (s, u)
            in
            if is_r then
              Some (fresh_var "rnd_result", slots, tens, `Round)
            else
              match Transform_expr.lane86_receiver_rounding ctx d with
              | None -> None
              | Some _ ->
                  (* Lane 86 r33 (ADDENDUM 18): integer receivers over a
                     division-containing expression truncate the exact
                     intermediate once at the store (no per-operation
                     truncation). Division-free all-integer statements
                     keep the classic value byte-for-byte. *)
                  if slots = 0 && tens = 0 && expr_scale = 0 && not expr_has_divide then None
                  else
                    let abs_unsigned =
                      match size_bound_of_dest ctx d with
                      | Some b -> not b.size_signed
                      | None -> false
                    in
                    Some
                      ( fresh_var "rnd_result",
                        slots,
                        tens,
                        `Trunc abs_unsigned ))
          recv_dests recv_flags
      in
      (* [need_classic] keeps the classic value for classic-eligible
         co-receivers (see above). *)
      let need_classic = List.exists Option.is_none recv_rvals in
      let compute_body =
        match size_plan with
        | None when not need_exact ->
            (* DEF-B-03: a REDEFINES destination splices the result into the
               base field's digits. Multi-target COMPUTE keeps the legacy
               shadow chain — the extras read [dest] directly, which the
               splice path does not bind. *)
            (match extra_dests, Transform_expr.redefines_splice_write ctx dest expr_term with
            | [], Some splice -> (
                match size_bound_of_dest ctx dest with
                | Some b when lane86_scales b ->
                    (* Lane 86 r9 (review r8 B3): a trailing-P store
                       scales (see [lane86_fit_store]); the splice is
                       rebuilt for the truncated variable. *)
                    Transform_expr.lane76_record_splice_write ctx dest stored;
                    let tmp = fresh_var "compute_bare" in
                    TLet (tmp, expr_term,
                      lane86_fit_store b
                        (fun t ->
                          match Transform_expr.redefines_splice_write ctx dest (TVar t) with
                          | Some s -> s
                          | None -> TLet (dest, TVar t, mk_value VUnit))
                        tmp)
                | _ ->
                    Transform_expr.lane76_record_splice_write ctx dest stored;
                    splice)
            | _ -> (
                let bounds =
                  List.map (size_bound_of_dest ctx) (dest :: extra_dests)
                in
                let has_p =
                  List.exists
                    (function
                      | Some b -> lane86_scales b
                      | None -> false)
                    bounds
                in
                if not has_p then (
                  Transform_context.lane76_record_repr ctx dest stored;
                  List.iter
                    (fun extra ->
                      Transform_context.lane76_record_repr ctx extra stored)
                    extra_dests;
                  let t = TLet (dest, expr_term, chain) in
                  (* Lane 69 r10 (R9-B3): the primary destination binds
                     under its own installation (see
                     [Transform_expr.tag_plain_write_binder]). *)
                  Transform_expr.tag_plain_write_binder ctx ~target:0 dest t;
                  t)
                else (
                  (* Lane 86 r9 (review r8 B3): evaluate once; every
                     receiver stores per its own picture (see
                     [lane86_fit_store]). *)
                  Transform_context.lane76_record_repr ctx dest stored;
                  List.iter
                    (fun extra ->
                      Transform_context.lane76_record_repr ctx extra stored)
                    extra_dests;
                  let tmp = fresh_var "compute_bare" in
                  let rec stores = function
                    | [] -> mk_value VUnit
                    | (d, b) :: rest -> (
                        match b with
                        | Some b when lane86_scales b ->
                            lane86_fit_store b
                              (fun t -> TLet (d, TVar t, stores rest))
                              tmp
                        | _ -> TLet (d, TVar tmp, stores rest))
                  in
                  TLet
                    (tmp, expr_term,
                     stores (List.combine (dest :: extra_dests) bounds)))))
        | None ->
            (* Lane 86 r25 (ADDENDUM 14(1)): bare ROUNDED COMPUTE — the
               full exact intermediate, rounded once per receiver at
               its own scale; unrounded co-receivers store the classic
               value. The exact path faults on an exact-zero divisor,
               like a classic division by zero. *)
            let tmp = fresh_var "compute_result" in
            let fault =
              let k = fresh_cont "r25div0" in
              let dead = fresh_var "r25dead" in
              TLetCont (k, [dead], mk_value VUnit,
                TPrimApp (PDiv, [mk_value (VInt 1); mk_value (VInt 0)], k))
            in
            let store_bare i d rest =
              let vval =
                match List.nth recv_rvals i with
                | Some (rv, _, _, _) -> rv
                | None -> tmp
              in
              let vrepr =
                match List.nth recv_rvals i with
                | Some _ -> Transform_context.Lane76_int
                | None -> stored
              in
              let rslots_opt =
                match List.nth recv_rvals i with
                | Some (_, slots, _, _) -> Some slots
                | None -> None
              in
              let plain () =
                match size_bound_of_dest ctx d with
                | Some b when lane86_scales b ->
                    Transform_context.lane76_record_repr ctx d vrepr;
                    (match rslots_opt with
                     | Some slots ->
                         lane86_rounded_fit_store b slots vval
                           (fun t -> TLet (d, TVar t, rest))
                     | None ->
                         lane86_fit_store b
                           (fun t -> TLet (d, TVar t, rest))
                           vval)
                | _ ->
                    Transform_context.lane76_record_repr ctx d vrepr;
                    let t = TLet (d, TVar vval, rest) in
                    Transform_expr.tag_plain_write_binder ctx ~target:i d t;
                    t
              in
              if i = 0 && extra_dests = [] then
                match Transform_expr.redefines_splice_write ctx d (TVar vval) with
                | Some splice -> (
                    match size_bound_of_dest ctx d with
                    | Some b when lane86_scales b ->
                        Transform_expr.lane76_record_splice_write ctx d vrepr;
                        (match rslots_opt with
                         | Some slots ->
                             lane86_rounded_fit_store b slots vval
                               (fun t ->
                                 match Transform_expr.redefines_splice_write ctx d (TVar t) with
                                 | Some s -> s
                                 | None -> TLet (d, TVar t, rest))
                         | None ->
                             lane86_fit_store b
                               (fun t ->
                                 match Transform_expr.redefines_splice_write ctx d (TVar t) with
                                 | Some s -> s
                                 | None -> TLet (d, TVar t, rest))
                               vval)
                    | _ ->
                        Transform_expr.lane76_record_splice_write ctx d vrepr;
                        splice)
                | None -> plain ()
              else plain ()
            in
            let rec seq i =
              if i >= List.length recv_dests then mk_value VUnit
              else store_bare i (List.nth recv_dests i) (seq (i + 1))
            in
            let rounded_bare =
              Transform_expr.lane86_exact ctx ~statement:"COMPUTE" ~zero:fault expr
                (fun num den _one ->
                  let numv = fresh_var "exnum"
                  and denv = fresh_var "exden" in
                  TLet (numv, num,
                  TLet (denv, den,
                    List.fold_right
                      (fun rval_opt acc ->
                        match rval_opt with
                        | None -> acc
                        | Some (rv, slots, tens, `Round) ->
                            Transform_expr.lane86_bind_round (TVar numv) (TVar denv)
                              slots tens rv acc
                        | Some (rv, slots, tens, `Trunc abs) ->
                            Transform_expr.lane86_bind_trunc ~abs (TVar numv)
                              (TVar denv) slots tens rv acc)
                      recv_rvals (seq 0))))
            in
            if need_classic then TLet (tmp, expr_term, rounded_bare)
            else rounded_bare
        | Some (bounds, entry, s_on, on_zero) ->
            (* Lane 86: evaluate once into [tmp]; each receiver is stored
               iff it fits its PIC. A zero divisor already ran [on_zero]
               inside the expression (divisor guards), skipping every
               store. The ON body runs iff any receiver overflows, else
               the stores run and then the NOT body. Unbounded receivers
               store unconditionally and never overflow. *)
            let tmp = fresh_var "compute_result" in
            let dests = dest :: extra_dests in
            (* Lane 86 r8 (review r6 B1): the per-receiver overflow
               flag doubles as the conditional-store guard
               ([TIf (ovf, ...)] below). Inside a loop or paragraph
               lowering (the arm-sink stack is non-empty) mint it
               with the checked-decision mark so an enclosing loop's
               continuation splice descends through the store guard:
               the guard is a two-self join once the inner loop's
               own recurse is spliced in, and an unmarked one stops
               the splice, stranding the nested exit outside the arm
               scopes (lost writes, stale-counter spins and free
               [lane86arm] reads). Straight-line takes keep the
               historical name (no enclosing splice can pass). The
               mark is inert everywhere else: the flag is only read
               by no-self joins (the overflow decision) and the
               store guard itself. *)
            let nested_take = !(ctx.lane86_arm_sinks) <> [] in
            let per =
              List.map2
                (fun d b ->
                  match b with
                  | None -> (d, None)
                  | Some bound ->
                      ( d,
                        Some
                          ( bound,
                            fresh_var
                              (if nested_take then "lane86ck"
                               else "sizeovf") ) ))
                dests bounds
            in
            (* Lane 86 r25 (ADDENDUM 14(1)): the representation each
               receiver holds: a rounded receiver always holds a
               native integer built by the rounding chain; an
               unrounded receiver keeps the classic [stored]
               representation. Aligned with [dest :: extra_dests]. *)
            let recv_reprs =
              List.map2
                (fun _ is_r ->
                  if is_r then Transform_context.Lane76_int else stored)
                recv_dests recv_flags
            in
            let repr_assoc = List.combine recv_dests recv_reprs in
            let repr_of d =
              try List.assoc d repr_assoc with Not_found -> stored
            in
            let primary_store_of v =
              match extra_dests, Transform_expr.redefines_splice_write ctx dest (TVar v) with
              | [], Some splice ->
                  Transform_expr.lane76_record_splice_write ctx dest (repr_of dest);
                  splice
              | _ ->
                  Transform_context.lane76_record_repr ctx dest (repr_of dest);
                  List.iter
                    (fun extra ->
                      Transform_context.lane76_record_repr ctx extra (repr_of extra))
                    extra_dests;
                  TLet (dest, TVar v, mk_value VUnit)
            in
            let stores =
              List.mapi
                (fun i (d, ovf_opt) ->
                  let rval_opt = List.nth recv_rvals i in
                  let vval =
                    match rval_opt with
                    | Some (rv, _, _, _) -> rv
                    | None -> tmp
                  in
                  let vrepr =
                    match rval_opt with
                    | Some _ -> Transform_context.Lane76_int
                    | None -> stored
                  in
                  let store_of =
                    if i = 0 then primary_store_of
                    else (fun v ->
                      Transform_context.lane76_record_repr ctx d vrepr;
                      TLet (d, TVar v, mk_value VUnit))
                  in
                  match ovf_opt with
                  | None -> store_of vval
                  | Some (bound, ovf) when not_only -> (
                      match rval_opt with
                      | None ->
                          (* Lane 86 r3 (review r2 F2): NOT-only
                             overflow stores the truncated value (a
                             native integer, like the fit store). *)
                          TIf (mk_var ovf,
                            bind_size_trunc bound tmp store_of,
                            lane86_fit_store bound store_of tmp)
                      | Some (rv, slots, _, _) ->
                          (* Lane 86 r25 (ADDENDUM 14(1)): a rounded
                             NOT-only overflow stores the ROUNDED
                             value truncated to the receiver width
                             (the low-order digits that fit, like the
                             classic rule): the capacity is
                             scale-aware, so the fraction survives. *)
                          TIf (mk_var ovf,
                            bind_size_trunc
                              { bound with size_digits = bound.size_digits + slots }
                              rv store_of,
                            lane86_rounded_fit_store bound slots vval
                              store_of))
                  | Some (bound, ovf) ->
                      (match rval_opt with
                       | Some (_, slots, _, _) ->
                           TIf (mk_var ovf, mk_value VUnit,
                             lane86_rounded_fit_store bound slots vval
                               store_of)
                       | None ->
                           TIf (mk_var ovf, mk_value VUnit,
                             lane86_fit_store bound store_of vval)))
                per
            in
            (* Lane 86 r2 (review r1 B1): the overflow arm runs after
               the fitting receivers stored, so its ON body is lowered
               against the post-store state — not the entry state (a
               zero divisor still routes to the entry-lowered
               [on_zero], where nothing stored). With a single
               receiver the overflow arm stores nothing, so the entry
               copy is exact and reused — except for a NOT-only
               statement (review r2 F2), whose overflow arm stores the
               truncated value into every receiver, making the
               post-store state exact on every arm. *)
            let post_store = Transform_context.lane76_snapshot_repr ctx in
            let on_overflow, s_ovf_end =
              match extra_dests with
              | [] when not not_only -> (on_zero, s_on)
              | _
                when (not not_only)
                     && lane86_norm_state post_store
                        = lane86_norm_state entry ->
                  (* The fitting stores prove the entry
                     representations, so the entry-lowered copy is
                     exact (and byte-identical to the historical
                     single lowering). *)
                  (on_zero, s_on)
              | _ -> (
                  let on_overflow =
                    match on_size_error with
                    | Some stmts -> transform_stmts ctx stmts
                    | None -> mk_value VUnit
                  in
                  let s_ovf_end =
                    Transform_context.lane76_snapshot_repr ctx
                  in
                  Transform_context.lane76_restore_repr ctx post_store;
                  (on_overflow, s_ovf_end))
            in
            let not_body =
              match not_on_size_error with
              | Some stmts -> transform_stmts ctx stmts
              | None -> mk_value VUnit
            in
            (* Lane 86 r2 (review r1 B2): bind the loop arm flag (see
               [lane86_flag_wrap]) so a cooperating loop can select
               per-arm post-loop code. Shared with the per-arm
               combiner below (dead bindings when no loop reads the
               flag). *)
            let on_overflow = lane86_flag_wrap ctx true on_overflow in
            let not_body = lane86_flag_wrap ctx false not_body in
            let s_fit_end = Transform_context.lane76_snapshot_repr ctx in
            let ovf_vars =
              List.filter_map (fun (_, ovf_opt) -> Option.map snd ovf_opt) per
            in
            let or_chain =
              List.fold_right
                (fun ovf acc -> TIf (mk_var ovf, mk_value (VBool true), acc))
                ovf_vars
                (mk_value (VBool false))
            in
            (* Lane 86 r2 (review r1 B3): bind the overflow decision to a
               marked variable so [splice_kernel] descends two-self
               checked joins while leaving no-clause joins alone (see
               [size_branch]). With-clause only; no-clause programs
               never build this. *)
            let mark_decide on_arm off_arm =
              let ck = fresh_var "lane86ck" in
              TLet (ck, or_chain, TIf (mk_var ck, on_arm, off_arm))
            in
            (* Lane 86 r3 (review r2 F5): per-receiver overflow split.
               On the overflow arm each bounded receiver either stored
               (fits: its post-store representation) or preserved (its
               entry representation). A single aggregate overflow state
               cannot distinguish the two, so when two or more bounded
               receivers exist and some disagrees with its stored
               representation, lower the ON body once per non-empty
               overflow pattern over the ambiguous receivers (plus the
               all-fit pattern when an unambiguous bounded receiver can
               overflow alone) and select at runtime over the overflow
               flags. Unambiguous receivers and NOT-only statements
               keep the single post-store path above (their states are
               exact). *)
            let snap_lookup st k =
              match List.assoc_opt k st with
              | Some r -> r
              | None -> Transform_context.Lane76_unknown
            in
            let recv_keys =
              List.map
                (fun (d, ovf_opt) ->
                  let key =
                    match List.assoc_opt d ctx.redefines with
                    | Some (base_field, _) -> base_field
                    | None -> d
                  in
                  (d, key, ovf_opt))
                per
            in
            let num_bounded =
              List.length
                (List.filter (fun (_, _, o) -> o <> None) recv_keys)
            in
            let ambiguous =
              List.filter_map
                (fun (d, key, ovf_opt) ->
                  match ovf_opt with
                  | None -> None
                  | Some (_, ovf) ->
                      if snap_lookup entry key <> snap_lookup post_store key
                      then Some (d, key, ovf)
                      else None)
                recv_keys
            in
            let use_tree =
              Option.is_some on_size_error && num_bounded >= 2
              && ambiguous <> []
            in
            let amb_index =
              List.mapi (fun i (d, _, _) -> (d, i)) ambiguous
            in
            let amb_ovf i =
              let (_, _, ovf) = List.nth ambiguous i in
              ovf
            in
            let rec all_masks i =
              if i = List.length ambiguous then [ 0 ]
              else
                let rest = all_masks (i + 1) in
                rest @ List.map (fun m -> m lor (1 lsl i)) rest
            in
            let tree_masks =
              if not use_tree then []
              else all_masks 0
            in
            (* Mask 0 (all ambiguous fit) reuses the post-store
               lowering; it is dead when every bounded receiver is
               ambiguous (overflow then implies some ambiguous flag),
               but keeping it makes the selection total. *)
            (* Lower the ON body under one pattern's start state:
               ambiguous receivers in [mask] keep their entry
               (preserved) representation, every other receiver takes
               its post-store (stored) representation; unbounded
               receivers always store. Mask 0 (all ambiguous fit)
               reuses the post-store lowering above. *)
            let lower_tree_leaf mask =
              if mask = 0 then (mask, on_overflow, s_ovf_end)
              else
              let stored_keys =
                List.filter_map
                  (fun (d, key, ovf_opt) ->
                    match ovf_opt with
                    | None -> Some key
                    | Some _ -> (
                        match List.assoc_opt d amb_index with
                        | None -> Some key
                        | Some bit ->
                            if mask land (1 lsl bit) = 0 then Some key
                            else None))
                  recv_keys
              in
              let start =
                List.fold_left
                  (fun st key ->
                    match List.assoc_opt key post_store with
                    | Some r -> (key, r) :: st
                    | None -> st)
                  entry stored_keys
              in
              let saved = Transform_context.lane76_snapshot_repr ctx in
              Transform_context.lane76_restore_repr ctx start;
              let on_S =
                match on_size_error with
                | Some stmts -> transform_stmts ctx stmts
                | None -> mk_value VUnit
              in
              let on_S = lane86_flag_wrap ctx true on_S in
              let end_S = Transform_context.lane76_snapshot_repr ctx in
              Transform_context.lane76_restore_repr ctx saved;
              (mask, on_S, end_S)
            in
            let tree_leaves =
              List.map lower_tree_leaf tree_masks
            in
            let tree_leaf_on =
              List.map (fun (m, on_S, _) -> (m, on_S)) tree_leaves
            in
            let tree_leaf_ends =
              List.map (fun (m, _, e) -> (m, e)) tree_leaves
            in
            let bind_checks body =
              List.fold_right
                (fun (i, (_, ovf_opt)) acc ->
                  match ovf_opt with
                  | None -> acc
                  | Some (bound, ovf) -> (
                      match List.nth recv_rvals i with
                      | None -> bind_overflow_bool bound tmp ovf acc
                      | Some (rv, slots, _, _) ->
                          (* Lane 86 r25 (ADDENDUM 14(1)): the size
                             check uses the ROUNDED value with the
                             scale-aware capacity. *)
                          bind_rounded_overflow_bool bound slots rv ovf acc))
                (List.mapi (fun i x -> (i, x)) per)
                body
            in
            (* Lane 86 r25 (ADDENDUM 14(1)): the statement skeleton
               over one overflow/handler tail: the exact intermediate
               is evaluated once (exact-zero divisors route to
               [zero]), each rounded receiver binds its value at its
               own scale, and unrounded co-receivers keep the classic
               value. *)
            let core_of zero tail =
              if not need_exact then TLet (tmp, expr_term, bind_checks tail)
              else
                let checked = bind_checks tail in
                let exacted =
                  Transform_expr.lane86_exact ctx ~statement:"COMPUTE" ~zero expr
                    (fun num den _one ->
                      let numv = fresh_var "exnum"
                      and denv = fresh_var "exden" in
                      TLet (numv, num,
                      TLet (denv, den,
                        List.fold_right
                          (fun rval_opt acc ->
                            match rval_opt with
                            | None -> acc
                            | Some (rv, slots, tens, `Round) ->
                                Transform_expr.lane86_bind_round (TVar numv) (TVar denv)
                                  slots tens rv acc
                            | Some (rv, slots, tens, `Trunc _) ->
                                (* Lane 86 r29: the checked stores
                                   below take the absolute value for
                                   unsigned receivers
                                   ([lane86_rounded_fit_store] /
                                   NOT-only truncation), while the
                                   capacity check above needs the
                                   signed value — so the trunc binder
                                   here never abses. *)
                                Transform_expr.lane86_bind_trunc ~abs:false
                                  (TVar numv) (TVar denv) slots tens rv
                                  acc)
                          recv_rvals checked)))
                in
                if need_classic then TLet (tmp, expr_term, exacted)
                else exacted
            in
            (* Lane 86: every receiver stores iff it fits (unbounded
               receivers always store); the handler runs last. With
               no bounded receiver there is no overflow check, so the
               NOT body runs unconditionally (a guards-only plan still
               routes zero divisors to the ON body above). *)
            let fit_prefix =
              Utils.CpsPatterns.sequence (stores @ [ not_body ])
            in
            let tail =
              match ovf_vars with
              | [] -> fit_prefix
              | _ ->
                  Utils.CpsPatterns.sequence
                    (stores @ [ mark_decide on_overflow not_body ])
            in
            let core = core_of on_zero tail in
            (* Lane 86: hoisted divisor-zero checks, innermost divisor
               outermost: each runs before any division that could fault
               on it, and each routes straight to the ON body (already
               in a continuation position, so the statement sequencer
               threads the rest after every copy). A divide-free
               expression keeps [core] unchanged. Lowered here (same
               point as the historical guard build) and shared with the
               lane-86 r2 per-arm assembly below.
               Lane 86 r25 (ADDENDUM 14(1)): a fully-rounded statement
               needs no classic guards — the exact chain routes an
               exact-zero divisor to the ON body itself. A statement
               keeping an unrounded receiver keeps the classic guards
               for the classic value. *)
            (* Lane 86 r6 (review r5 B1): a divisor that is a
               non-zero integer literal can never be zero, so its
               zero check is statically false and needs no arm (a
               constant non-zero divisor never qualifies for the
               nested-loop refusal below). A literal zero keeps its
               check: division by zero is a size error. *)
            let divisors =
              List.filter
                (fun d ->
                  match arith_int_literal d with
                  | Some n -> n = 0
                  | None -> true)
                (size_divisors [] expr)
            in
            let ztests = List.map (size_zero_test ctx) divisors in
            let guarded =
              if need_classic then
                List.fold_right
                  (fun ztest rest ->
                    lane86_guarded_zero_test ctx ztest on_zero rest)
                  ztests core
              else core
            in
            let _s_fit_end =
              size_finish_checked ctx entry s_ovf_end []
            in
            (* Lane 86 r2 (review r1 B2): when the arm-end states
               disagree, one lowering of the following statements
               cannot serve every arm (each arm presents different
               representations). Stash the arm states and a combiner;
               the enclosing sequencer lowers the rest once per
               distinct state and assembles (B1's handler copies above
               make each arm prefix read the state that reaches it). *)
            let div0_state =
              match divisors with [] -> None | _ -> Some s_on
            in
            (* Lane 86 r6 (review r5 B1): a divisor take lowers inside
               nested loops exactly as at depth 0/1: the take records
               its arm states (or its per-receiver tree) in the stash
               below and the enclosing sequencer lowers the rest once
               per distinct arm state; a single-statement loop body
               threads the self-contained three-way guarded term
               below.
               Lane 86 r8 (review r6 B2): the r6 refusal for divisor
               takes whose arms disagreed through a Data (or
               bytestring) representation is gone. Its cause — arm
               ends recorded [Unknown] for a receiver the arm stored
               natively, so the export pack inherited the pre-loop
               Data fact — is fixed at the store ([stored] is [Int]
               for binary arithmetic): every arm end holds the
               representation its arm actually holds, and the pack
               serves each arm precisely. Verified: ON-only, BOTH
               and NOT-only takes with literal, constant and runtime
               divisors at depth 1/2/3 (default/-O1/-O0, zero PERFORM
               budget), including live zero divisors (the ON body runs
               and the receivers keep their values, as at depth 0/1)
               and a two-receiver per-receiver tree over a live zero
               divisor; Data-holding receivers keep COBOL values. *)
            let arm_states =
              match div0_state with
              | None -> [ s_ovf_end; s_fit_end ]
              | Some d -> [ d; s_ovf_end; s_fit_end ]
            in
            (* Lane 86 r3 (review r2 F5): the tree combiner builds the
               shared skeleton (stores, divisor guards) with full
               pattern selection over the ambiguous overflow flags;
               each leaf sequences its own handler prefix with its
               pattern rest. *)
            let tree_combine seq rest_div0 rest_of_leaf rest_fit =
              let arm mask =
                seq (List.assoc mask tree_leaf_on) (rest_of_leaf mask)
              in
              let rec subtree i mask =
                if i = List.length ambiguous then arm mask
                else
                  TIf
                    ( mk_var (amb_ovf i),
                      subtree (i + 1) (mask lor (1 lsl i)),
                      subtree (i + 1) mask )
              in
              let select = subtree 0 0 in
              let arm_fit = seq not_body rest_fit in
              let decide =
                match ovf_vars with
                | [] -> arm_fit
                | _ -> mark_decide select arm_fit
              in
              let tail = Utils.CpsPatterns.sequence (stores @ [ decide ]) in
              let core = core_of (seq on_zero rest_div0) tail in
              if need_classic then
                List.fold_right
                  (fun ztest rest ->
                    lane86_guarded_zero_test ctx ztest
                      (seq on_zero rest_div0)
                      rest)
                  ztests core
              else core
            in
            (if use_tree then
               (* Lane 86 r3 (review r2 F5): the overflow arm splits
                  by pattern; always stash (patterns disagree by
                  construction). The inline [guarded] below is
                  superseded by the take's tree assembly. *)
               let pick =
                 match
                   List.find_opt (fun (m, _, _) -> m = 0) tree_leaves
                 with
                 | Some (_, on_S, end_S) -> (on_S, end_S)
                 | None -> (
                     match tree_leaves with
                     | (_, on_S, end_S) :: _ -> (on_S, end_S)
                     | [] -> (on_overflow, s_ovf_end))
               in
               let _, s_ovf_first = pick in
               ctx.lane86_pending_checked :=
                 Some
                   {
                     pending_stmt = stmt;
                     pending_div0 = div0_state;
                     pending_ovf = s_ovf_first;
                     pending_fit = s_fit_end;
                     pending_combine =
                       (fun _ _ _ _ -> mk_value VUnit);
                     pending_ovf_tree =
                       Some
                         {
                           Transform_context.tree_leaf_ends =
                             tree_leaf_ends;
                           Transform_context.tree_combine = tree_combine;
                         };
                   }
             else if not (lane86_states_agree arm_states) then
               (* The fitting stores stay before the handler
                  decision (flat multi-receiver values: every fitting
                  receiver stores even when another overflows), while
                  each handler arm carries its own rest. *)
               let combine seq rest_div0 rest_ovf rest_fit =
                 let arm_ovf = seq on_overflow rest_ovf in
                 let arm_fit = seq not_body rest_fit in
                 let decide =
                   match ovf_vars with
                   | [] -> arm_fit
                   | _ -> mark_decide arm_ovf arm_fit
                 in
                 let tail =
                   Utils.CpsPatterns.sequence (stores @ [ decide ])
                 in
                 let core = core_of (seq on_zero rest_div0) tail in
                 if need_classic then
                   List.fold_right
                     (fun ztest rest ->
                    lane86_guarded_zero_test ctx ztest
                      (seq on_zero rest_div0)
                      rest)
                     ztests core
                 else core
               in
               ctx.lane86_pending_checked :=
                 Some
                   {
                     pending_stmt = stmt;
                     pending_div0 = div0_state;
                     pending_ovf = s_ovf_end;
                     pending_fit = s_fit_end;
                     pending_combine = combine;
                     pending_ovf_tree = None;
                   });
            guarded
      in
      (match size_plan with
      | None -> wrap_size_error_handlers ctx compute_body not_on_size_error on_size_error
      | Some _ -> compute_body)
  | ValidateStmt vtype -> Transform_validate.transform_validate ctx vtype
  | AssertStmt atype -> Transform_validate.transform_assert ctx atype
  | RejectStmt reason ->
      let msg =
        match reason with Some r -> r | None -> "Transaction rejected"
      in
      TError msg
  | RejectTransactionStmt { reject_code; _ } ->
      TError ("Transaction rejected: " ^ reject_code)
  | EvaluateStmt { expr; when_clauses; when_other } ->
      transform_evaluate ctx expr when_clauses when_other
  | EvaluateMatchingStmt { scrutinee; arms; when_other } ->
      transform_evaluate_matching ctx scrutinee arms when_other
  | PerformStmt perform ->
      transform_perform_stmt ~site:stmt.loc ctx perform
  | InspectStmt { target; tallying; for_what } ->
      Transform_validate.transform_inspect ctx target tallying for_what
  | InspectReplacingStmt { target; replacing; search; replacement } ->
      Transform_validate.transform_inspect_replacing ctx target replacing search replacement
  | GobackStmt ret -> (
      match ret with
      | Some op -> THalt (Transform_expr.transform_operand ctx op)
      | None -> THalt (mk_value VUnit))
  | AcceptStmt ->
      THalt (mk_value VUnit)
  | ExitCircuitStmt ->
      THalt (mk_value VUnit)
  | DisplayStmt op ->
      (* CBL-62: DISPLAY traces one UPLC value. A name denoting an
         OCCURS item itself traces the whole list (legal, as at base),
         so the trace stays a whole-value read; an unsubscripted
         subordinate table-field reference reads one element and is
         refused. *)
      Transform_expr.refuse_display_operand ctx op;
      let value =
        Transform_expr.transform_operand
          ~whole:(Some Transform_expr.Display_occurs)
          ctx op
      in
      let k = fresh_cont "display" in
      let result = fresh_var "trace_result" in
      TLetCont
        ( k,
          [ result ],
          mk_value VUnit,
          TPrimApp (PTrace, [ value ], k) )
  | StringStmt s ->
      transform_string_stmt ctx s
  | UnstringStmt u ->
      transform_unstring_stmt ctx u
  | SetStmt s ->
      transform_set_stmt ctx s
  | SearchStmt s ->
      transform_search_stmt ctx s
  | CallStmt c ->
      (* Lane 76 r7: a CALL RETURNING write is unproven (the
         CALL-name proof stays deleted, controller ruling) — a
         name it writes no longer proves its old representation
         for later reads. Invalidated after lowering so the
         USING reads (lowered inside) still see the pre-call
         state. Inert until the r7 consumers read the cell. *)
      let t = transform_call_stmt ctx c in
      (match c with
       | { Cabol_common.Ast.returning = Some result; _ } ->
           Transform_context.lane76_invalidate_repr ctx result
       | _ -> ());
      t
  | ExitPerformStmt ->
      (* Lane 44: transfer to the enclosing loop's exit join
         continuation at once (installed by
         transform_perform_varying / _until / _varying_map when the
         body contains EXIT PERFORM). The application carries the
         kernel-state parameters read from the current bindings, so
         the loop completes with the writes made before EXIT PERFORM
         and no later statement of the iteration runs. Nested loops
         install their own entry (innermost wins), so this escapes
         only the closest enclosing inline loop. EXIT PERFORM
         outside any loop is a programming error since the parser
         allows it only inside PERFORM bodies logically (the parser
         doesn't enforce, so we error here). *)
      (match ctx.current_loop_exits with
       | (exit_cont, exit_params) :: _ ->
           TContApp (exit_cont, List.map mk_var exit_params)
       | [] ->
           Error.raise (UnsupportedPattern
             "EXIT PERFORM is only supported directly inside an \
              inline PERFORM ... END-PERFORM loop body: an \
              out-of-line PERFORM paragraph body cannot exit its \
              caller's loop — restructure with IF or EXIT PERFORM \
              in the inline loop"))
  | ExitPerformCycleStmt ->
      (* Lane 44 r7 (G1): transfer to the enclosing loop's continue
         join at once (installed by transform_perform_varying /
         _until / _times when the body contains EXIT PERFORM
         CYCLE). The application carries the kernel-state parameters
         read from the current bindings, so the loop continues with
         the next iteration (the UNTIL test on the current counter,
         then the VARYING step — lane 44 r9, review R5 B1) and
         no later statement of the iteration runs. Nested loops
         install their own entry (innermost wins), so this cycles
         only the closest enclosing inline loop. Outside any inline
         loop — including a MAP loop, inside a performed paragraph,
         or at top level — it is a located refusal (lane 44 r9,
         review R5 B4: the statement location rides in the error so
         the diagnostic names file:line:col). *)
      (match ctx.current_loop_cycles with
       | (cycle_cont, cycle_params) :: _ ->
           TContApp (cycle_cont, List.map mk_var cycle_params)
       | [] ->
           Error.raise_located !Utils.current_stmt_loc
             "EXIT PERFORM CYCLE is only supported directly inside \
              an inline PERFORM ... END-PERFORM loop body (PERFORM \
              VARYING / UNTIL / TIMES): an out-of-line PERFORM \
              paragraph body or a PERFORM VARYING ... IN ... (MAP) \
              loop body cannot cycle its caller's loop — restructure \
              with IF")
  | ContinueStmt ->
      (* COBOL no-op: produces no UPLC, returns VUnit so the
         sequence combinator threads correctly. *)
      mk_value VUnit

(** Lane 31 (user decision 2026-10-26): COBOL STRING and UNSTRING.

    Representation: a PIC X(n) VALUE literal is stored verbatim as
    bytes (a non-empty literal whose byte length differs from the PIC
    width is a strict compile error in [check_pic_value_mismatch]),
    and MOVE to an X(n) scalar is a verbatim rebind with no padding or
    truncation. STRING/UNSTRING results are verbatim bytestrings in
    that same representation, so later comparisons and MOVEs behave as
    they do for a MOVE. [n] is always the DECLARED PIC width
    ([Redefines_utils.pic_length]); a PIC-less elementary item (the M1
    alphanumeric default, which CBL-63 lets through) uses its current
    runtime length as its extent instead.

    Compile-time rules (Cardano target only — no-ops when CBL-57 is
    inactive, so the Midnight target is unchanged):
    - CBL-63: a STRING target / UNSTRING receiver must be an
      elementary alphanumeric (PIC X) byte slot — a group, OCCURS
      table, REDEFINES alias, MAP-OF, OPTIONAL, or USAGE DATA / encoded
      item, or a non-alphanumeric PIC, is a located error, never a
      silent wrong value.
    - CBL-64: a WITH POINTER item must be an integer item large enough
      to hold [size + 1] (STRING: declared target width + 1; UNSTRING:
      declared source width — the literal byte length for literals —
      + 1). A PIC-less item is only an integer item when the compiler
      binds it to an integer ([VALUE] integer literal with a
      non-[BINARY] usage); anything else binds bytes and is refused.
    - CBL-65: a TALLYING IN item must be an integer item (no size
      rule: it counts receivers acted upon), with the same PIC-less
      known-integer rule.
    CBL-77 (reference pre-pass), CBL-57 (LINKAGE) and CBL-61
    (clash) checks run first and are unchanged.

    Runtime rejections use the script's own error term, like the other
    runtime rejections (an out-of-range subscript faults; REJECT
    carries its message): [TError] at the statement location, whose
    spans stay in uplc.map with the rest of the statement.

    STRING: sources transfer left to right starting at position [p]
    (WITH POINTER, else 1). A source DELIMITED BY SIZE transfers all
    its bytes; DELIMITED BY [d] transfers the bytes before the first
    occurrence of [d] (all of them when [d] does not occur). A source
    without its own DELIMITED BY takes the delimiter of the next
    source that has one; a trailing group with none is SIZE. Target
    positions not written keep their old bytes; when the current value
    is shorter than the start position the gap counts as spaces. A
    start [p < 1] or [p > n], or a byte that must go to position
    [n + 1], rejects. After a normal end the pointer holds
    [start + transferred].

    UNSTRING: scanning starts at position [p] (WITH POINTER, else 1);
    [p < 1] or [p > source length] rejects, where the source length is
    the source value's runtime byte length (MOVE stores values
    verbatim, so the declared PIC width can differ in either
    direction). Each receiver
    takes the bytes from the scan position up to the earliest match of
    any listed delimiter (the first listed wins ties), assigned
    exactly as MOVE assigns (a verbatim rebind); the scan continues
    past the matched delimiter, or ends with the rest of the source
    when nothing matches. Receivers after the end of the data are NOT
    changed; leftover data after the last receiver is fine. TALLYING
    counts receivers acted upon (added to the old tally). After the
    statement the pointer holds [start + examined] (fields plus
    matched delimiters).

    Shape note: per-receiver and per-check branches select VALUES
    (value-position [TIf]s), never continuations, so the lowering is
    linear in receivers and delimiters — the shared tail is built
    once. The always-evaluated finder calls are guarded to in-bounds
    scans, and every possibly-empty slice is guarded by its length, so
    no evaluated term ever slices out of bounds. *)

(** True iff [pic] denotes an alphanumeric slot (PIC X/A,
    case-insensitive) — the same rule the semantic check's
    [classify_pic] uses. *)
and string_pic_is_alpha pic =
  String.contains pic 'X' || String.contains pic 'x'
  || String.contains pic 'A' || String.contains pic 'a'

(** Decimal digits of a non-negative capacity: the PIC 9 width needed
    to hold it. *)
and string_digits_needed bound =
  String.length (string_of_int bound)

(** Integer-part display width of a picture: [pic_length] of the part
    before any [V] (fractional positions hold no integer range; [S]
    is skipped by [pic_length] like the sign). *)
and string_int_capacity pic =
  let upper = String.uppercase_ascii pic in
  let intpart =
    match String.index_opt upper 'V' with
    | None -> upper
    | Some i -> String.sub upper 0 i
  in
  Redefines_utils.pic_length intpart

(** CBL-63: [name] (written at operand position [target]) must be an
    elementary alphanumeric byte slot — the shapes MOVE can assign a
    byte string to. [role] is ["STRING INTO target"] or
    ["UNSTRING receiver"]. Undeclared names keep the existing
    leniency for unknown names. *)
and check_string_target ctx ~target name role =
  if ctx.cbl57_active then
    (* H1: this pre-existing (lane-31) check keeps main's
       first-match judgement, exactly as MAIN judges it — only so
       its outcomes (refusal vs success, code, message) reproduce
       MAIN's. Where the first match names a different item than
       the lowering binds (duplicate/ambiguous names), that
       disagreement is backlog; the check never adds a new
       refusal. *)
    match Transform_expr.find_data_desc ctx name with
    | None -> ()
    | Some d ->
        let reason =
          if d.subordinates <> [] then Some "it is a group item"
          else if d.occurs <> None then Some "it is an OCCURS table"
          else if d.occurs_dynamic then Some "it is an OCCURS DYNAMIC list"
          else if d.redefines <> None then Some "it is a REDEFINES alias"
          else if d.map_of <> None then Some "it is a MAP-OF item"
          else if d.optional_item then Some "it is an OPTIONAL item"
          else (
            match d.usage with
            | Some Data ->
                Some "it holds raw Data (USAGE DATA), not bytes"
            | Some (Comp5 | Binary | Blockchain _ | OctetVector | ComputationalX) ->
                Some "it is not a display-alphanumeric item"
            | Some Display | None -> (
                match d.picture with
                | None -> None
                | Some pic ->
                    if string_pic_is_alpha pic then None
                    else Some ("it is declared as PIC " ^ pic)))
        in
        (match reason with
         | None -> ()
         | Some why ->
             Error.raise
               (Error.StringRule
                  ( Transform_expr.write_operand_loc ctx ~target,
                    "CBL-63",
                    Printf.sprintf
                      "%s %s must be an elementary alphanumeric \
                       (PIC X) item: %s." role name why)))

(** [None] when the item is known to hold an integer, [Some why]
    when the compiler binds it to bytes instead: the same decision
    [Transform_perf.scalar_default] makes when it initializes the
    binding — a present VALUE binds by kind (integer/boolean literals
    bind integers; alphanumeric and LOW-VALUE(S) bind bytes), with no
    VALUE [USAGE BINARY]/[DATA] binds empty bytes and only a
    numeric-storage picture binds integer zero. Lane 31 R2 finding 2:
    a pointer/tally item that is not known integer gets the located
    CBL-64/65 refusal instead of compiling to a [PAdd] type fault. *)
and string_integer_binding_error d =
  match d.value with
  | Some (OpInteger _) | Some (OpBool _) -> None
  | Some (OpLiteral s) ->
      Some
        (Printf.sprintf
           "its VALUE %S binds bytes, not an integer" s)
  | Some (OpIdentifier id) ->
      Some (Printf.sprintf "its VALUE %s binds bytes, not an integer" id)
  | Some _ -> Some "its VALUE binds bytes, not an integer"
  | None -> (
      match d.picture with
      | Some pic when Transform_perf.pic_is_numeric_storage pic -> None
      | _ ->
          Some
            "it has no VALUE clause and no numeric PIC, so it holds an \
             empty bytestring, not an integer")

(** Classify [name] as an integer slot for CBL-64/65: [Ok pic] ([pic]
    is [None] for a PIC-less item with an integer VALUE, whose size
    cannot be checked statically) or [Error why]. Undeclared names
    are [Ok None] (existing leniency). *)
and string_integer_slot ctx name =
  (* H1: this pre-existing (lane-31) check keeps main's
     first-match judgement, exactly as MAIN judges it — only so
     its outcomes (refusal vs success, code) reproduce MAIN's.
     Where the first match names a different item than the
     lowering binds (duplicate/ambiguous names), that disagreement
     is backlog; the check never adds a new refusal. Undeclared
     names and non-item holdings keep the existing leniency. *)
  match Transform_expr.find_data_desc ctx name with
  | None -> Ok None
  | Some d ->
      if d.subordinates <> [] then Error "it is a group item"
      else if d.occurs <> None then Error "it is an OCCURS table"
      else if d.occurs_dynamic then Error "it is an OCCURS DYNAMIC list"
      else if d.redefines <> None then Error "it is a REDEFINES alias"
      else if d.map_of <> None then Error "it is a MAP-OF item"
      else if d.optional_item then Error "it is an OPTIONAL item"
      else (
        match d.picture with
        | Some pic when string_pic_is_alpha pic ->
            (* An alphanumeric picture is never an integer slot,
               whatever the VALUE binds (unchanged). *)
            Error ("it is declared as PIC " ^ pic)
        | _ -> (
            match d.value with
            | Some _ when Transform_expr.ws_desc_binds_integer d ->
                (* Lane 45 G1: an integer/boolean VALUE holds an
                   integer whatever the usage (D2 honors it instead of
                   dropping it), so the item is an integer slot, sized
                   by its PIC — the old USAGE-first arms refused (and
                   misdescribed) exactly these items. *)
                Ok d.picture
            | Some (OpLiteral s) ->
                Error
                  (Printf.sprintf
                     "its VALUE %S binds bytes, not an integer" s)
            | Some (OpIdentifier id) ->
                Error
                  (Printf.sprintf
                     "its VALUE %s binds bytes, not an integer" id)
            | Some _ -> Error "its VALUE binds bytes, not an integer"
            | None -> (
                match d.usage with
                | Some Data -> Error "it holds raw Data (USAGE DATA)"
                | Some Binary ->
                    Error
                      "it is declared USAGE BINARY, which the compiler \
                       initializes to an empty bytestring, not an \
                       integer"
                | _ -> (
                    match string_integer_binding_error d with
                    | None -> Ok d.picture
                    | Some why -> Error why))))

(** CBL-64: [name] (written at operand position [target]) must be an
    integer item large enough to hold [need] ([size_name] size [n] +
    1); [need] is [None] when no static size is known (a PIC-less
    target/source extent), skipping only the size half. *)
and check_string_pointer ctx ~target name ~need ~size_name ~n what =
  if ctx.cbl57_active then
    match string_integer_slot ctx name with
    | Error why ->
        let hold =
          match need with
          | None -> "large enough to hold the size + 1"
          | Some bound ->
              Printf.sprintf "large enough to hold %d (%s size %d + 1)" bound
                size_name n
        in
        Error.raise
          (Error.StringRule
             ( Transform_expr.write_operand_loc ctx ~target,
               "CBL-64",
               Printf.sprintf "%s pointer %s must be an integer item %s: %s."
                 what name hold why))
    | Ok pic -> (
        match pic, need with
        | Some p, Some bound ->
            let cap = string_int_capacity p in
            let digits = string_digits_needed bound in
            if cap < digits then
              Error.raise
                (Error.StringRule
                   ( Transform_expr.write_operand_loc ctx ~target,
                     "CBL-64",
                     Printf.sprintf
                       "%s pointer %s (PIC %s) holds at most %s but must \
                        hold %d (%s size %d + 1): use PIC 9(%d) or \
                        larger." what name p (String.make cap '9')
                       bound size_name n digits))
        | _ -> ())

(** CBL-65: [name] (written at operand position [target]) must be an
    integer item. No size rule: it counts receivers acted upon. *)
and check_string_tally ctx ~target name =
  if ctx.cbl57_active then
    match string_integer_slot ctx name with
    | Ok _ -> ()
    | Error why ->
        Error.raise
          (Error.StringRule
             ( Transform_expr.write_operand_loc ctx ~target,
               "CBL-65",
               Printf.sprintf
                 "UNSTRING TALLYING IN counter %s must be an integer \
                  item: %s." name why))

(** Lane 37 (user decision 2026-10-27): COBOL digits for numeric
    STRING sources (S1), the signed-source refusal (S1, CBL-69) and
    the numeric-delimiter refusal (S2, CBL-70).

    Representation: an unsigned WS PIC 9 item holds a UPLC integer
    ([Transform_perf.scalar_default]: an integer VALUE, or no VALUE
    with a numeric PIC, binds [VInt]; an alphanumeric VALUE binds
    bytes). A WS OCCURS element read yields a Plutus Data value
    ([build_data_list_init] stores every array as List Data), so a
    PIC X/A element needs [PUnBData] and a PIC 9 element [PUnIData]
    before use — the PIC X case is the existing COBOL decision (an
    OCCURS element behaves like any alphanumeric item), fixed here.
    Operands that already hold bytes keep today's path
    byte-identically, as do linkage descriptions (linkage reads
    arrive as Plutus Data) and PIC-less integer items (S1's n-digit
    rule needs a declared width). *)

(** True iff [pic] carries a sign (S9): COBOL sign-overpunch
    territory, which lane 37 refuses (CBL-69) instead of inventing. *)
and string_pic_is_signed pic =
  String.contains (String.uppercase_ascii pic) 'S'

(** Display spelling of a bare/qualified operand for diagnostics —
    the authored spelling, not the resolution. *)
and ws_operand_display_name op =
  match op with
  | OpIdentifier id -> id
  | OpQualified (field, record) -> field ^ " OF " ^ record
  | OpQualifiedMulti (field, records) ->
      field ^ " OF " ^ String.concat " OF " records
  | _ -> ""

(** Static decimal digits of an integer literal (the sign is dropped,
    like an unsigned PIC 9). A literal source's value is static, so
    no run-time formatter is needed for it. *)
and string_digits_of_int n = string_of_int (abs n)

(** Round 7 (controller decision 1): no PIC-based Int/Bytes
    decision remains on the lane-37 paths besides the single
    [Transform_expr.operand_runtime_kind] answer. The
    alias-following, taint-checking [ws_read_binds_integer] and
    [alias_is_byte_backed] are deleted; element shapes below stay
    declared-pic (they describe post-unwrap Data-list elements,
    and the API answers [Unknown] for element reads). *)

(** Classify a WS declaration as a STRING source operand: groups,
    whole tables and non-DISPLAY usages keep today's path, as do
    PIC-less items (S1's n-digit rule needs a declared width) and
    pictures with no numeric positions. [d] is the declaration that
    built the read binding (the binding's own for bare/qualified
    reads; the alias's own for windows, whose usage clause the
    extraction ignores); the integer-vs-bytes representation is the
    single kind answer (round 7: an unproven alias or item keeps
    today's path, a proven integer binding follows the numeric
    rules with the declaration's own width). *)
and ws_string_desc_shape ctx name is_alias d op =
  if Transform_expr.has_data_children d || d.occurs <> None
     || d.occurs_dynamic || d.map_of <> None || d.optional_item then
    SBytes
  else
    let kind_is_int = Transform_expr.operand_runtime_kind ctx op = `Int in
    let usage_ok =
      if is_alias then true
      else
        match d.usage with
        | Some (Binary | Data) ->
            (* Lane 45 G1: a BINARY/DATA item whose VALUE binds an
               integer holds an integer (D2 honors it), so it takes
               the numeric-source rules below like any integer item;
               any other BINARY/DATA binding keeps today's bytes
               path. *)
            Transform_expr.ws_desc_binds_integer d
        | _ -> true
    in
    if not usage_ok then SBytes
    else (
      match d.picture with
      | Some pic when string_pic_is_alpha pic -> SBytes
      | Some pic when string_pic_is_signed pic -> SSigned (name, pic)
      | Some pic when String.contains pic '9' ->
          if kind_is_int then
            match d.usage with
            | Some Binary when not is_alias -> SBinaryInt (name, "BINARY", pic)
            | Some Data when not is_alias -> SBinaryInt (name, "DATA", pic)
            | _ -> SIntWidth (Redefines_utils.pic_length pic, name)
          else SBytes
      | _ -> SBytes)

(** Classify a WS OCCURS element read as a STRING operand by the
    element declaration the read binds (round 11, controller
    decision B3): the chain's own picture (the same picture
    [Transform_expr.array_elem_unwrap_primop] unwraps by), gated by
    the single kind answer — the numeric rules apply only to a
    proven [Int] element and the unwrap only to a proven [Bytes]
    one; anything else keeps today's path (base behavior). A missing
    picture keeps today's path: with no width S1's rule does not
    apply. *)
and array_elem_string_shape ctx op arr =
  let kind = Transform_expr.operand_runtime_kind ctx op in
  (* F3: the picture of the element declaration the read binds (or
     [None] when the read binds no declared element) — never a
     first-match scan. *)
  let pic =
    match Transform_expr.lane37_element_desc ctx op arr with
    | Some d -> d.picture
    | None -> None
  in
  match pic with
  | Some pic when string_pic_is_alpha pic ->
      if kind = `Bytes then SBytesElem else SBytes
  | Some pic when string_pic_is_signed pic ->
      if kind = `Int then SSigned (arr, pic) else SBytes
  | Some pic when String.contains pic '9' ->
      if kind = `Int then
        SIntElemWidth (Redefines_utils.pic_length pic, arr)
      else SBytes
  | _ -> SBytes

(** Classify a STRING source operand (round 5: the operand takes
    the ONE shared WS resolution, and the shape rules apply to the
    declaration that built the read binding; round 9: the shared
    [resolve_operand_decl] with the one override rule). Pure (never
    raises): the CBL-69 refusal is raised by the statement checks. *)
and classify_string_source ctx op =
  (* CBL-62 first (round 9, controller decision 3): an unsubscripted
     single-binding table read refuses CBL-62 here — lane 29's order
     CBL-77 > CBL-61 > CBL-57 > CBL-62 comes before lane 37's
     CBL-69..73 for
     the same operand. Check-only (no term, no fresh variables). *)
  Transform_expr.refuse_operand_element ctx op;
  match op with
  | OpInteger n -> SIntLit (string_digits_of_int n)
  | OpIdentifier _ | OpQualified _ | OpQualifiedMulti _ -> (
      let decl = Transform_expr.resolve_operand_decl ctx op in
      let name = ws_operand_display_name op in
      match Transform_expr.lowered_desc_of_decl ctx op decl with
      | Some d ->
          ws_string_desc_shape ctx name
            (Transform_expr.decl_is_redefines_alias ctx op decl)
            d op
      | None -> (
          (* J3: emit the hook even when the descriptor is Unknown, so
             the check and the hook cannot disagree — the use-site line
             is present for the invariant (Unknown => HEAD == MAIN). *)
          let _hook_kind = Transform_expr.operand_runtime_kind ctx op in
          match decl with
          | Transform_expr.D_bare (Transform_expr.R_linkage _)
          | Transform_expr.D_linkage_qual _ -> (
              (* Round 7 (controller decision 5): a linkage-denoting
                 leaf read with a proven [Int] LINKAGE description
                 formats digits (the DATA term is unwrapped at bind
                 time); anything else keeps today's path. Round 11
                 (controller decision B3): a signed linkage leaf
                 (PIC S9) is CBL-69 like its WS counterpart, through
                 the same shared resolution — bare and qualified.
                 B4: the picture comes from the declaration the read
                 binds (the resolved linkage chain); the historical
                 bare-name scan remains only when the chain no longer
                 walks. *)
              (* F3: the picture comes from the declaration the read
                 binds (the resolved linkage chain). When the chain
                 no longer walks the lowering raises its own
                 diagnostic, so there is no picture — never a
                 bare-name scan. *)
              let pic =
                match Transform_expr.lane37_linkage_leaf_of_decl ctx op decl with
                | Some { picture = Some pic; _ } -> Some pic
                | _ -> None
              in
              match pic with
              | Some pic when string_pic_is_signed pic ->
                  SSigned (name, pic)
              | Some pic
                when (not (string_pic_is_alpha pic))
                     && String.contains pic '9'
                     && Transform_expr.operand_runtime_kind ctx op = `Int ->
                  SIntWidth (Redefines_utils.pic_length pic, name)
              | _ -> SBytes)
          | Transform_expr.D_bare (Transform_expr.R_override _) -> (
              (* F3: an override-held read judges the holding — the
                 linkage datum's own resolved leaf for a datum
                 holding (never a bare-name scan); anything else
                 keeps today's path (SBytes). *)
              let pic =
                match op with
                | OpIdentifier id
                | OpQualified (id, _)
                | OpQualifiedMulti (id, _) ->
                    Transform_expr.lane37_holding_linkage_pic ctx id
                | _ -> None
              in
              match pic with
              | Some pic when string_pic_is_signed pic ->
                  SSigned (name, pic)
              | Some pic
                when (not (string_pic_is_alpha pic))
                     && String.contains pic '9'
                     && Transform_expr.operand_runtime_kind ctx op = `Int ->
                  SIntWidth (Redefines_utils.pic_length pic, name)
              | _ -> SBytes)
          | _ -> SBytes))
  | OpArrayAccess (arr, _) -> array_elem_string_shape ctx op arr
  | OpQualifiedArray (field, _, _) ->
      array_elem_string_shape ctx op field
  | _ -> SBytes

(** [Some detail] iff [op] is a numeric delimiter (S2): an integer
    literal, or an identifier/element whose declared picture is
    numeric (signed counts: it is not alphanumeric either). [None]
    keeps today's binding (plus the OCCURS-element unwrap fix). *)
and string_delim_numeric_detail ctx op =
  (* CBL-62 first (round 9, controller decision 3): see
     [classify_string_source]. *)
  Transform_expr.refuse_operand_element ctx op;
  let pic_detail name pic =
    Some (Printf.sprintf "%s is declared as PIC %s" name pic)
  in
  (* Round 7: the picture comes from the declaration that built
     the read binding; the integer-vs-bytes representation is the
     single kind answer. A numeric picture with an unproven binding
     (a window over byte storage, a write-unproven item — the R4 F1
     class) is not a numeric delimiter. A PIC-less item whose
     storage fixpoint proves integer writes keeps the decided
     "holds an integer value" detail (tier-2: the CBL-70 error is
     about the missing PIC, while the representation claim still
     comes from the fixpoint). *)
  let ws_detail name op decl d =
    match d.picture with
    | Some pic when string_pic_is_alpha pic -> None
    | Some pic when String.contains pic '9' ->
        if Transform_expr.operand_runtime_kind ctx op = `Int then
          pic_detail name pic
        else None
    | _ ->
        if
          d.picture = None
          && (Transform_expr.lane37_storage_holds_int ctx op decl
             (* Lane 45 G1: a BINARY/DATA item whose VALUE binds an
                integer holds one even though it never joins the
                integer fixpoint (non-DISPLAY usages are not
                candidates) — same refusal, from the actual bound
                kind. REDEFINES windows are unaffected: their
                synthetic description carries no VALUE, so the
                bound-kind answer is false there. *)
             || Transform_expr.ws_desc_binds_integer d)
        then
          Some
            (Printf.sprintf "%s holds an integer value, not bytes" name)
        else None
  in
  let ws_resolved_detail name op =
    (* J1: the picture comes from the lowering's own descriptor
       ([lowered_desc_of_decl]) — never a name scan. A WS-resolved
       operand that is not numeric is final ([None]); anything else
       falls back to the historical linkage rule at the call site. *)
    let decl = Transform_expr.resolve_operand_decl ctx op in
    match Transform_expr.lowered_desc_of_decl ctx op decl with
    | Some d -> (ws_detail name op decl d, true)
    | None -> (None, false)
  in
  (* B4: the picture the fallback reports comes from the
     declaration the read binds — the resolved linkage leaf where
     there is one (the historical bare-name scan remains only when
     the chain no longer walks), the bound element declaration for
     subscripted reads. *)
  let decl = Transform_expr.resolve_operand_decl ctx op in
  (* J1: the picture of the declaration the read binds — the
     resolved linkage leaf, the lowering's own WS descriptor
     ([lowered_desc_of_decl]), or the bound element declaration
     ([None] when the read binds no declared element) — never a
     first-match scan. *)
  let bound_pic () =
    match Transform_expr.lane37_linkage_leaf_of_decl ctx op decl with
    | Some { picture = Some pic; _ } -> Some pic
    | _ -> (
        match Transform_expr.lowered_desc_of_decl ctx op decl with
        | Some { picture = Some pic; _ } -> Some pic
        | _ -> (
            match op with
            | OpArrayAccess (arr, _) | OpQualifiedArray (arr, _, _) -> (
                match Transform_expr.lane37_element_desc ctx op arr with
                | Some d -> d.picture
                | None -> None)
            | _ -> None))
  in
  let linkage_fallback id =
    (* Linkage, undeclared, or a linkage alias (no WS
       declaration): the historical linkage fallback,
       gated by the single kind answer — a LINKAGE PIC 9
       scalar leaf proves [Int] (read-only datum). *)
    if Transform_expr.operand_runtime_kind ctx op <> `Int then None
    else
      match bound_pic () with
      | Some pic
        when (not (string_pic_is_alpha pic)) && String.contains pic '9' ->
          pic_detail id pic
      | _ -> None
  in
  match op with
  | OpInteger n ->
      Some (Printf.sprintf "it is the numeric literal %d" n)
  | OpIdentifier id -> (
      match ws_resolved_detail (ws_operand_display_name op) op with
      | Some _ as detail, _ -> detail
      | None, true ->
          (* WS-resolved and not numeric: the WS answer is final. *)
          None
      | None, false -> linkage_fallback id)
  | OpQualified (f, _) | OpQualifiedMulti (f, _) -> (
      (* Round 11 (controller decision B3): a qualified operand the
         WS resolution does not own falls back to the same linkage
         rule as the bare forms. *)
      match ws_resolved_detail (ws_operand_display_name op) op with
      | Some _ as detail, _ -> detail
      | None, true ->
          (* WS-resolved and not numeric: the WS answer is final. *)
          None
      | None, false -> linkage_fallback f)
  | OpArrayAccess (arr, _) | OpQualifiedArray (arr, _, _) -> (
      (* B3: subscripted delimiters refuse through the shared
         resolution — the numeric rule needs a proven [Int]
         element, like every other identifier-like form. *)
      if Transform_expr.operand_runtime_kind ctx op <> `Int then None
      else
        match bound_pic () with
        | Some pic
          when (not (string_pic_is_alpha pic)) && String.contains pic '9' ->
            pic_detail arr pic
        | _ -> None)
  | _ -> None

(** The innermost statement's location, for the CBL-69/70 refusals:
    source/delimiter operands carry no spans (the parser records
    spans for written operands only, and lane 37 adds no parser
    edits), so the statement is the anchor. *)
and string_stmt_loc () =
  match !Utils.current_stmt_loc with Some l -> l | None -> dummy_loc

and raise_string_signed_source name pic =
  Error.raise
    (Error.StringRule
       ( string_stmt_loc (),
         "CBL-69",
         Printf.sprintf
           "STRING source %s is signed (PIC %s); use an unsigned PIC 9 \
            or alphanumeric item." name pic))

and raise_string_binary_source name usage pic =
  Error.raise
    (Error.StringRule
       ( string_stmt_loc (),
         "CBL-79",
         Printf.sprintf
           "STRING source %s is a USAGE %s integer (PIC %s); it holds \
            an integer, not character data; use a DISPLAY item."
           name usage pic))

and raise_string_delimiter what detail =
  Error.raise
    (Error.StringRule
       ( string_stmt_loc (),
         "CBL-70",
         Printf.sprintf "%s delimiter must be alphanumeric: %s." what
           detail))

and raise_unstring_numeric_source name pic =
  Error.raise
    (Error.StringRule
       ( string_stmt_loc (),
         "CBL-72",
         Printf.sprintf
           "UNSTRING source %s is numeric (PIC %s); use an alphanumeric \
            item." name pic))

and raise_string_no_pic_source name =
  Error.raise
    (Error.StringRule
       ( string_stmt_loc (),
         "CBL-73",
         Printf.sprintf
           "STRING source %s has no PIC; declare PIC 9(n) to give its \
            digit width." name))

(** [Some (name, pic)] iff [op] is a numeric UNSTRING source (Q3,
    CBL-72): an identifier/element whose declared picture is numeric
    (signed counts). PIC-less items keep today's behavior (Q3 names a
    PIC); literals are bytes. *)
and unstring_source_numeric_detail ctx op =
  (* CBL-62 first (round 9, controller decision 3): see
     [classify_string_source]. *)
  Transform_expr.refuse_operand_element ctx op;
  let is_numeric_pic pic =
    (not (string_pic_is_alpha pic)) && String.contains pic '9'
  in
  (* Round 7: the picture comes from the declaration that built
     the read binding; the integer-vs-bytes representation is the
     single kind answer. A numeric picture with an unproven binding
     (a window over byte storage, a write-unproven item — the R4 F1
     class) is not a numeric source. Non-WS resolutions take the
     historical linkage fallback, gated by the kind answer — round
     11 (controller decision B3): every identifier-like form shares
     it, bare and qualified. *)
  let ws_source_detail name op d =
    match d.picture with
    | Some pic when is_numeric_pic pic ->
        if Transform_expr.operand_runtime_kind ctx op = `Int then
          Some (name, pic)
        else None
    | _ -> None
  in
  (* B4: the picture the fallback reports comes from the
     declaration the read binds — the resolved linkage leaf where
     there is one (the historical bare-name scan remains only when
     the chain no longer walks), the bound element declaration for
     subscripted reads. *)
  let decl = Transform_expr.resolve_operand_decl ctx op in
  (* J1: the picture of the declaration the read binds — the
     resolved linkage leaf, the lowering's own WS descriptor
     ([lowered_desc_of_decl]), or the bound element declaration
     ([None] when the read binds no declared element) — never a
     first-match scan. *)
  let bound_pic () =
    match Transform_expr.lane37_linkage_leaf_of_decl ctx op decl with
    | Some { picture = Some pic; _ } -> Some pic
    | _ -> (
        match Transform_expr.lowered_desc_of_decl ctx op decl with
        | Some { picture = Some pic; _ } -> Some pic
        | _ -> (
            match op with
            | OpArrayAccess (arr, _) | OpQualifiedArray (arr, _, _) -> (
                match Transform_expr.lane37_element_desc ctx op arr with
                | Some d -> d.picture
                | None -> None)
            | _ -> None))
  in
  let linkage_fallback () =
    if Transform_expr.operand_runtime_kind ctx op <> `Int then None
    else
      match bound_pic () with
      | Some pic when is_numeric_pic pic ->
          Some (ws_operand_display_name op, pic)
      | _ -> None
  in
  match op with
  | OpIdentifier _ | OpQualified _ | OpQualifiedMulti _ -> (
      match Transform_expr.lowered_desc_of_decl ctx op decl with
      | Some d -> ws_source_detail (ws_operand_display_name op) op d
      | None -> linkage_fallback ())
  | OpArrayAccess (arr, _) | OpQualifiedArray (arr, _, _) -> (
      (* B3: subscripted sources refuse through the shared
         resolution — the numeric rule needs a proven [Int]
         element, like every other identifier-like form. *)
      if Transform_expr.operand_runtime_kind ctx op <> `Int then None
      else
        match bound_pic () with
        | Some pic when is_numeric_pic pic -> Some (arr, pic)
        | _ -> None)
  | _ -> None

(** [Some name] iff [op] is a PIC-less integer-proven WS scalar
    used as a STRING source (Q4, CBL-73): `01 N VALUE 42` holds an
    integer but declares no digit width, so S1's n-digit rule cannot
    apply. Literals keep the static-digits path. Round 7 (tier-2):
    the shape checks (groups, tables, non-DISPLAY usages) are
    subsumed by storage candidacy — a non-scalar never joins the
    integer fixpoint — so the rule is the missing picture plus the
    single fixpoint answer, or (lane 45 G1) the item's actual bound
    integer kind; linkage names keep today's path. *)
and string_source_no_pic_detail ctx op =
  (* CBL-62 first (round 9, controller decision 3): see
     [classify_string_source]. A table never reaches the rule (its
     storage never proves Int), but the order holds uniformly. *)
  Transform_expr.refuse_operand_element ctx op;
  match op with
  | OpIdentifier _ | OpQualified _ | OpQualifiedMulti _ -> (
      let decl = Transform_expr.resolve_operand_decl ctx op in
      match Transform_expr.lowered_desc_of_decl ctx op decl with
      | Some d
        when d.picture = None
             && (Transform_expr.lane37_storage_holds_int ctx op decl
                (* Lane 45 G1: as in the CBL-70 tier-2 rule — a
                   BINARY/DATA item whose VALUE binds an integer holds
                   one without joining the integer fixpoint. *)
                || Transform_expr.ws_desc_binds_integer d) ->
          Some (ws_operand_display_name op)
      | _ -> None)
  | _ -> None

(** First-use record for the shared digits formatter: mint the name
    on first use (inside the using statement's scope, so its
    source-map span is that STRING statement) and reuse it after.
    The program-level binding is emitted by
    [transform_program_unlocked] only when this is set. *)
and note_string_digits_use ctx =
  match !(ctx.string_digits_use) with
  | Some (name, _) -> name
  | None ->
      let name = fresh_var "str_digits_fmt" in
      ctx.string_digits_use := Some (name, string_stmt_loc ());
      name

(** Bind a STRING source's bytes to [src_var]: numeric shapes go
    through the shared formatter ([SIntLit] is static), OCCURS PIC
    X/A elements are [PUnBData]-unwrapped (the lane-37 fix), and
    everything else keeps today's term. [SSigned] and [SBinaryInt]
    are unreachable here (the statement checks refuse them first)
    and fall back to today's term defensively. *)
and bind_string_source ctx op src_var shape rest =
  match shape with
  | SBytes | SSigned _ | SBinaryInt _ ->
      TLet (src_var, Transform_expr.transform_operand ctx op, rest)
  | SIntLit digits ->
      TLet
        (src_var, mk_value (VByteString (Bytes.of_string digits)), rest)
  | SIntWidth (width, _) ->
      let raw = fresh_var "str_numraw" in
      let fmt = note_string_digits_use ctx in
      if Transform_expr.lane37_source_needs_unwrap ctx op then
        (* Round 7 (controller decision 5): a linkage-denoting
           integer read arrives as Data — unwrap it exactly like an
           OCCURS element before formatting. *)
        let unwrapped = fresh_var "str_linknative" in
        TLet
          ( raw,
            Transform_expr.transform_operand ctx op,
            bind_primop PUnIData [ TVar raw ] unwrapped
              (TLet
                 ( src_var,
                   TApp
                     (TVar fmt, [ TVar unwrapped; mk_value (VInt width) ]),
                   rest )) )
      else
        TLet
          ( raw,
            Transform_expr.transform_operand ctx op,
            TLet
              ( src_var,
                TApp (TVar fmt, [ TVar raw; mk_value (VInt width) ]),
                rest ) )
  | SIntElemWidth (width, _) ->
      let raw = fresh_var "str_numraw" in
      let unwrapped = fresh_var "str_numnative" in
      let fmt = note_string_digits_use ctx in
      TLet
        ( raw,
          Transform_expr.transform_operand ctx op,
          bind_primop PUnIData [ TVar raw ] unwrapped
            (TLet
               ( src_var,
                 TApp (TVar fmt, [ TVar unwrapped; mk_value (VInt width) ]),
                 rest )) )
  | SBytesElem ->
      let raw = fresh_var "str_arraw" in
      TLet
        ( raw,
          Transform_expr.transform_operand ctx op,
          bind_primop PUnBData [ TVar raw ] src_var rest )

(** Bind a STRING delimiter's bytes to [delim_var]: the OCCURS PIC
    X/A unwrap fix; numeric shapes are unreachable (refused first)
    and keep today's term defensively. *)
and bind_string_delim ctx d delim_var shape rest =
  match shape with
  | SBytesElem ->
      let raw = fresh_var "str_delimraw" in
      TLet
        ( raw,
          Transform_expr.transform_operand ctx d,
          bind_primop PUnBData [ TVar raw ] delim_var rest )
  | _ -> TLet (delim_var, Transform_expr.transform_operand ctx d, rest)

(** fmt v w: the shared COBOL-digits formatter — the n-digit
    zero-padded decimal rendering of |v| (low-order n digits when
    |v| needs more), built once per program and applied at every
    numeric STRING source site. The loop counts [w] down while
    prepending (48 + v mod 10): after [w] steps the accumulator
    holds exactly the low-order [w] digits with leading zeros. All
    names are minted by the caller inside the first using STRING
    statement's location scope. *)
and build_string_digits_fmt () =
  let v = fresh_var "str_fmt_v" in
  let w = fresh_var "str_fmt_w" in
  let mag = fresh_var "str_fmt_mag" in
  let neg = fresh_var "str_fmt_negv" in
  let loop = fresh_var "str_fmt_loop" in
  let self = fresh_var "str_fmt_self" in
  let rem = fresh_var "str_fmt_rem" in
  let cnt = fresh_var "str_fmt_cnt" in
  let acc = fresh_var "str_fmt_acc" in
  let cneg = fresh_var "str_fmt_cneg" in
  let kneg = fresh_cont "str_fmt_neg" in
  let knegv = fresh_cont "str_fmt_negv" in
  let cdone = fresh_var "str_fmt_cdone" in
  let kdone = fresh_cont "str_fmt_done" in
  let digit = fresh_var "str_fmt_digit" in
  let kdigit = fresh_cont "str_fmt_digit" in
  let rem' = fresh_var "str_fmt_rem" in
  let kquot = fresh_cont "str_fmt_quot" in
  let cnt' = fresh_var "str_fmt_cnt" in
  let kcnt = fresh_cont "str_fmt_cnt" in
  let byte = fresh_var "str_fmt_byte" in
  let kbyte = fresh_cont "str_fmt_byte" in
  let acc' = fresh_var "str_fmt_acc" in
  let kacc = fresh_cont "str_fmt_acc" in
  let loop_body =
    TLetCont (kdone, [ cdone ],
      TIf (TVar cdone, TVar acc,
        TLetCont (kdigit, [ digit ],
          TLetCont (kquot, [ rem' ],
            TLetCont (kcnt, [ cnt' ],
              TLetCont (kbyte, [ byte ],
                TLetCont (kacc, [ acc' ],
                  TApp (TVar self, [ TVar rem'; TVar cnt'; TVar acc' ]),
                  TPrimApp
                    (PConsByteString, [ TVar byte; TVar acc ], kacc)),
                TPrimApp (PAdd, [ TVar digit; mk_value (VInt 48) ], kbyte)),
              TPrimApp (PSub, [ TVar cnt; mk_value (VInt 1) ], kcnt)),
            TPrimApp (PQuotient, [ TVar rem; mk_value (VInt 10) ], kquot)),
          TPrimApp (PMod, [ TVar rem; mk_value (VInt 10) ], kdigit))),
      TPrimApp (PEq, [ TVar cnt; mk_value (VInt 0) ], kdone))
  in
  let loop_defn =
    TApp (mk_value (VBuiltin "fix"), [
      TApp (mk_value (VBuiltin "lambda"), [ mk_var self;
        TApp (mk_value (VBuiltin "lambda"), [ mk_var rem;
          TApp (mk_value (VBuiltin "lambda"), [ mk_var cnt;
            TApp (mk_value (VBuiltin "lambda"), [ mk_var acc;
              loop_body ]) ]) ])])])
  in
  TApp (mk_value (VBuiltin "lambda"), [ mk_var v;
    TApp (mk_value (VBuiltin "lambda"), [ mk_var w;
      TLetCont (kneg, [ cneg ],
        TLetCont (knegv, [ neg ],
          TLet (mag, TIf (TVar cneg, TVar neg, TVar v),
            TLet (loop, loop_defn,
              TApp (TVar loop,
                [ TVar mag; TVar w;
                  mk_value (VByteString Bytes.empty) ]))),
          TPrimApp (PSub, [ mk_value (VInt 0); TVar v ], knegv)),
        TPrimApp (PLt, [ TVar v; mk_value (VInt 0) ], kneg)) ])])

(** Declared byte width of a STRING target: the PIC width, or [None]
    for a PIC-less elementary item (CBL-63 lets those through; the
    runtime length is the only extent known). *)
and string_target_size ctx name =
  match Transform_expr.find_data_desc ctx name with
  | Some { picture = Some pic; _ } -> Some (Redefines_utils.pic_length pic)
  | _ -> None

(** Declared byte width of an UNSTRING source operand: the PIC width
    for identifiers, the literal byte length for literals, [None]
    when only the runtime length is known. *)
and unstring_source_size ctx = function
  | OpIdentifier id -> (
      match Transform_expr.find_data_desc ctx id with
      | Some { picture = Some pic; _ } ->
          Some (Redefines_utils.pic_length pic)
      | _ -> None)
  | OpLiteral s -> Some (String.length s)
  | _ -> None

(** [bind_find_delim ~src_var ~delim_var ~take_all find_var body]:
    bind [find_var] to the first-delimiter scanner — [find pos slen
    dlen] is the first position [p >= pos] where the [dlen]-byte
    [delim_var] matches [src_var], or -1 ([slen] when [take_all]: a
    STRING source then transfers its whole tail without a second use
    of the length let). Lengths are loop PARAMETERS, not free
    variables of the fix body: O2/O3 [beta_reduce] inlines single-use
    (and small total multi-use) lets into the loop body, which would
    re-evaluate the lengths on every scan step; as parameters they
    are evaluated once per call (strict UPLC evaluates call arguments
    once). Callers only apply it to in-bounds scans; the loop itself
    checks the end position before every slice, so no evaluated slice
    leaves the source. *)
and bind_find_delim ~src_var ~delim_var ~take_all find_var body =
  (* DEF-B-09: the fix-combinator self binder is freshened. *)
  let self_name = fresh_var "find_self" in
  let pos_param = fresh_var "find_pos" in
  let slen_param = fresh_var "find_srclen" in
  let dlen_param = fresh_var "find_dellen" in
  let end_pos = fresh_var "find_end" in
  let k_add = fresh_cont "find_add" in
  let past_end = fresh_var "find_past" in
  let k_gt = fresh_cont "find_gt" in
  let substr = fresh_var "find_sub" in
  let k_slice = fresh_cont "find_slice" in
  let matches = fresh_var "find_match" in
  let k_eq = fresh_cont "find_eq" in
  let next_pos = fresh_var "find_next" in
  let k_inc = fresh_cont "find_inc" in
  let find_body =
    TLetCont (k_add, [end_pos],
      TLetCont (k_gt, [past_end],
        TIf (TVar past_end,
          (if take_all then TVar slen_param else mk_value (VInt (-1))),
          TLetCont (k_slice, [substr],
            TLetCont (k_eq, [matches],
              TIf (TVar matches,
                TVar pos_param,
                TLetCont (k_inc, [next_pos],
                  TApp (TVar self_name,
                    [TVar next_pos; TVar slen_param; TVar dlen_param]),
                  TPrimApp (PAdd, [TVar pos_param; mk_value (VInt 1)], k_inc))),
              TPrimApp (PEqualsByteString, [TVar substr; TVar delim_var], k_eq)),
            TPrimApp (PSliceByteString,
              [TVar pos_param; TVar dlen_param; TVar src_var], k_slice))),
        TPrimApp (PLt, [TVar slen_param; TVar end_pos], k_gt)),
      TPrimApp (PAdd, [TVar pos_param; TVar dlen_param], k_add))
  in
  let find_defn =
    TApp (mk_value (VBuiltin "fix"), [
      TApp (mk_value (VBuiltin "lambda"), [mk_var self_name;
        TApp (mk_value (VBuiltin "lambda"), [mk_var pos_param;
          TApp (mk_value (VBuiltin "lambda"), [mk_var slen_param;
            TApp (mk_value (VBuiltin "lambda"), [mk_var dlen_param;
              find_body])])])])])
  in
  TLet (find_var, find_defn, body)

(** Transform STRING statement — COBOL concatenation with DELIMITED
    BY, WITH POINTER and overflow rejection. *)
and transform_string_stmt ctx s =
  (* Rule order per operand: CBL-77 (reference pre-pass) > CBL-61
     (program-level clash) > CBL-57
     (a LINKAGE write is CBL-57 even when the operand is also an
     unsubscripted table field) > CBL-62 (the target and the pointer
     each hold one value) > CBL-63/64 (static shape rules judge the
     target and pointer as lane 31 does). write_spans order:
     [target; pointer?]. Sources and DELIMITED BY operands resolve
     through [transform_operand] and refuse there. *)
  Transform_expr.check_plain_write_target ctx ~target:0 s.target;
  Transform_expr.refuse_returned_kind ctx
    ~loc:(Transform_expr.write_operand_loc ctx ~target:0)
    s.target
    (Transform_expr.binding_kind_of ctx s.target);
  (match s.string_pointer with
   | None -> ()
   | Some pointer ->
       Transform_expr.check_plain_write_target ctx ~target:1 pointer;
       Transform_expr.refuse_returned_kind ctx
         ~loc:(Transform_expr.write_operand_loc ctx ~target:1)
         pointer
         (Transform_expr.binding_kind_of ctx pointer));
  (* Lane 31 (CBL-63/64): static shape rules, after CBL-57/CBL-62 so a
     LINKAGE item still reports CBL-57 and an unsubscripted table field
     still reports CBL-62. No-ops on Midnight. *)
  check_string_target ctx ~target:0 s.target "STRING INTO target";
  let target_size = string_target_size ctx s.target in
  let pointer_need =
    match target_size with Some n -> Some (n + 1) | None -> None
  in
  let target_n = Option.value ~default:0 target_size in
  (match s.string_pointer with
   | None -> ()
   | Some pointer ->
       check_string_pointer ctx ~target:1 pointer ~need:pointer_need
         ~size_name:"target" ~n:target_n "STRING");
  (* COBOL grouping: a source without its own DELIMITED BY takes the
     delimiter of the next source that has one; a trailing group with
     none at all is SIZE. *)
  let resolved =
    let _, acc =
      List.fold_right
        (fun (op, delim) (carry, acc) ->
          match delim with
          | Some _ as d -> (d, (op, d) :: acc)
          | None -> (carry, (op, carry) :: acc))
        s.sources (None, [])
    in
    List.map (fun (op, d) -> (op, Option.value ~default:DelimitedSize d)) acc
  in
  (* Lane 37 (S1/S2, CBL-69/70; round 3 Q4, CBL-73): classify
     sources and delimiters (after CBL-57/63/64 so those keep
     precedence), refuse signed sources, PIC-less integer sources
     and numeric delimiters, then bind. No-ops on Midnight: every
     shape stays [SBytes] and no detail is computed there. *)
  let classified =
    List.map
      (fun (op, delim) ->
        let src_var = fresh_var "str_src" in
        let src_shape =
          if ctx.cbl57_active then classify_string_source ctx op else SBytes
        in
        let delim_info =
          match delim with
          | DelimitedSize -> None
          | DelimitedBy d ->
              let delim_var = fresh_var "str_delim" in
              let delim_shape =
                if ctx.cbl57_active then classify_string_source ctx d
                else SBytes
              in
              let numeric_detail =
                if ctx.cbl57_active then string_delim_numeric_detail ctx d
                else None
              in
              Some (d, delim_var, delim_shape, numeric_detail)
        in
        (op, src_var, src_shape, delim_info))
      resolved
  in
  List.iter
    (fun (op, _, src_shape, delim_info) ->
      (match src_shape with
       | SSigned (name, pic) -> raise_string_signed_source name pic
       | SBinaryInt (name, usage, pic) ->
           raise_string_binary_source name usage pic
       | _ -> ());
      (match src_shape with
       | SSigned _ | SBinaryInt _ -> ()
       | _ ->
           if ctx.cbl57_active then
             (match string_source_no_pic_detail ctx op with
              | Some name -> raise_string_no_pic_source name
              | None -> ()));
      (match delim_info with
       | Some (_, _, _, Some detail) ->
           raise_string_delimiter "STRING" detail
       | _ -> ()))
    classified;
  (* Bind every source and delimiter operand once. *)
  let bind_operands body =
    List.fold_right
      (fun (op, src_var, src_shape, delim_info) rest ->
        let inner =
          match delim_info with
          | None -> rest
          | Some (d, delim_var, delim_shape, _) ->
              bind_string_delim ctx d delim_var delim_shape rest
        in
        bind_string_source ctx op src_var src_shape inner)
      classified body
  in
  bind_operands
    (let rec build_transfers parts acc_lens acc_bytes =
       match parts with
       | [] -> assemble_string (List.rev acc_lens) (List.rev acc_bytes)
       | (_, src_var, _, delim_info) :: rest ->
           let src_len = fresh_var "str_srclen" in
           bind_primop PLengthOfByteString [ mk_var src_var ] src_len
             (match delim_info with
              | None ->
                  (* DELIMITED BY SIZE: the whole source. *)
                  build_transfers rest (src_len :: acc_lens)
                    (mk_var src_var :: acc_bytes)
              | Some (_, delim_var, _, _) ->
                  let delim_len = fresh_var "str_dellen" in
                  let find_var = fresh_var "str_find" in
                  bind_primop PLengthOfByteString [ mk_var delim_var ]
                    delim_len
                    (bind_find_delim ~src_var ~delim_var
                       ~take_all:true find_var
                       (let take_len = fresh_var "str_takelen" in
                        let take_bytes = fresh_var "str_takebytes" in
                        let k_takebytes = fresh_cont "str_takebytes" in
                        TLet (take_len,
                          TApp (TVar find_var,
                            [ mk_value (VInt 0); TVar src_len;
                              TVar delim_len ]),
                          TLetCont (k_takebytes, [take_bytes],
                            build_transfers rest
                              (take_len :: acc_lens)
                              (TVar take_bytes :: acc_bytes),
                            TPrimApp (PSliceByteString,
                              [ mk_value (VInt 0); TVar take_len;
                                mk_var src_var ], k_takebytes))))))
     and assemble_string lens byte_terms =
       (* total transferred bytes *)
       let total = fresh_var "str_total" in
       let bind_total body =
         let rec go acc = function
           | [] -> TLet (total, acc, body)
           | l :: ls ->
               let s = fresh_var "str_sum" in
               let k = fresh_cont "str_sum" in
               TLetCont (k, [s], go (TVar s) ls,
                 TPrimApp (PAdd, [acc; TVar l], k))
         in
         go (mk_value (VInt 0)) lens
       in
       bind_total
         (let old_term =
            fst (Transform_expr.transform_identifier ctx s.target)
          in
          let old_len = fresh_var "str_oldlen" in
          bind_primop PLengthOfByteString [ old_term ] old_len
            (let p_term =
               match s.string_pointer with
               | None -> mk_value (VInt 1)
               | Some ptr ->
                   Transform_expr.transform_operand ctx (OpIdentifier ptr)
             in
             let p0 = fresh_var "str_p0" in
             TLet (p0, p_term,
               let n_term =
                 match target_size with
                 | Some n -> mk_value (VInt n)
                 | None -> TVar old_len
               in
               let err = TError "Transaction rejected: STRING overflow" in
               let c1 = fresh_var "str_c1" in
               let k1 = fresh_cont "str_c1" in
               let c2 = fresh_var "str_c2" in
               let k2 = fresh_cont "str_c2" in
               let end_pos = fresh_var "str_endpos" in
               let kend = fresh_cont "str_endpos" in
               let limit = fresh_var "str_limit" in
               let klimit = fresh_cont "str_limit" in
               let c3 = fresh_var "str_c3" in
               let k3 = fresh_cont "str_c3" in
               TLetCont (k1, [c1],
                 TIf (TVar c1, err,
                   TLetCont (k2, [c2],
                     TIf (TVar c2, err,
                       TLetCont (kend, [end_pos],
                         TLetCont (klimit, [limit],
                           TLetCont (k3, [c3],
                             TIf (TVar c3, err,
                               build_result old_term old_len p0 total
                                 byte_terms),
                             TPrimApp
                               (PLt, [TVar limit; TVar end_pos], k3)),
                           TPrimApp
                             (PAdd, [n_term; mk_value (VInt 1)], klimit)),
                         TPrimApp
                           (PAdd, [TVar p0; TVar total], kend))),
                     TPrimApp (PLt, [n_term; TVar p0], k2))),
                 TPrimApp (PLt, [TVar p0; mk_value (VInt 1)], k1)))))
     and bind_gap_spaces gap spaces kspaces body =
       (* Lane 31 R2 finding 3: the gap fill must not exceed the
          [replicateByte] count limit (8192). For a declared width [<=
          8192] the gap provably fits ([1 <= p0 <= n] from the range
          check, so [gap <= prefix_len <= n - 1]) and for a PIC-less
          target the gap is provably 0 ([p0 <= old length] forces
          [have = prefix_len]) — both keep the single call, so their
          UPLC is unchanged. Above 8192 a fix-combinator loop (shaped
          like the delimiter finder) emits chunks of at most 8192: [g
          <= 8192] emits one call, else one 8192 chunk plus the loop
          on [g - 8192]. Counts are small constants — never a large
          literal — and every evaluated [replicateByte] has its count
          in [0..8192] with byte 32 in [0..255]; depth is
          [ceil (gap / 8192)]. *)
       match target_size with
       | Some n when n > 8192 ->
           let self_name = fresh_var "str_gapself" in
           let g = fresh_var "str_gapg" in
           let c = fresh_var "str_gapc" in
           let kc = fresh_cont "str_gapc" in
           let big = fresh_var "str_gapbig" in
           let kbig = fresh_cont "str_gapbig" in
           let rest_g = fresh_var "str_gaprestg" in
           let krestg = fresh_cont "str_gaprestg" in
           let rest = fresh_var "str_gaprest" in
           let cat = fresh_var "str_gapcat" in
           let kcat = fresh_cont "str_gapcat" in
           let single = fresh_var "str_gapsingle" in
           let ksingle = fresh_cont "str_gapsingle" in
           let rep = fresh_var "str_gaprep" in
           let loop_body =
             TLetCont (kc, [c],
               TIf (TVar c,
                 TLetCont (kbig, [big],
                   TLetCont (krestg, [rest_g],
                     TLet (rest,
                       TApp (TVar self_name, [TVar rest_g]),
                       TLetCont (kcat, [cat],
                         TVar cat,
                         TPrimApp
                           (PConcat, [TVar big; TVar rest], kcat))),
                     TPrimApp
                       (PSub, [TVar g; mk_value (VInt 8192)], krestg)),
                   TPrimApp
                     (PReplicateByte,
                      [mk_value (VInt 8192); mk_value (VInt 32)], kbig)),
                 TLetCont (ksingle, [single],
                   TVar single,
                   TPrimApp
                     (PReplicateByte, [TVar g; mk_value (VInt 32)], ksingle))),
               TPrimApp (PLt, [mk_value (VInt 8192); TVar g], kc))
           in
           let loop_defn =
             TApp (mk_value (VBuiltin "fix"), [
               TApp (mk_value (VBuiltin "lambda"), [mk_var self_name;
                 TApp (mk_value (VBuiltin "lambda"), [mk_var g;
                   loop_body])])])
           in
           TLet (rep, loop_defn,
             TLet (spaces, TApp (TVar rep, [TVar gap]), body))
       | _ ->
           TLetCont (kspaces, [spaces],
             body,
             TPrimApp (PReplicateByte, [TVar gap; mk_value (VInt 32)], kspaces))
     and build_result old_term old_len p0 total byte_terms =
       (* prefix_len = p0 - 1; have = min(old_len, prefix_len);
          prefix = slice(old, 0, have) + replicateByte(gap, 32). *)
       let prefix_len = fresh_var "str_prefixlen" in
       let k_prefix = fresh_cont "str_prefixlen" in
       TLetCont (k_prefix, [prefix_len],
         (let cmin = fresh_var "str_cmin" in
          let kmin = fresh_cont "str_cmin" in
          let have = fresh_var "str_have" in
          let gap = fresh_var "str_gap" in
          let kgap = fresh_cont "str_gap" in
          let spaces = fresh_var "str_spaces" in
          let kspaces = fresh_cont "str_spaces" in
          let head_prefix = fresh_var "str_headprefix" in
          let khead = fresh_cont "str_headprefix" in
          let prefix = fresh_var "str_prefix" in
          let kprefix = fresh_cont "str_prefix" in
          TLetCont (kmin, [cmin],
            TLet (have,
              TIf (TVar cmin, TVar old_len, TVar prefix_len),
              TLetCont (kgap, [gap],
                bind_gap_spaces gap spaces kspaces
                  (TLetCont (khead, [head_prefix],
                    TLetCont (kprefix, [prefix],
                      build_tail old_term old_len p0 total prefix byte_terms,
                      TPrimApp
                        (PConcat, [TVar head_prefix; TVar spaces], kprefix)),
                    TPrimApp (PSliceByteString,
                      [mk_value (VInt 0); TVar have; old_term], khead))),
                TPrimApp (PSub, [TVar prefix_len; TVar have], kgap))),
            TPrimApp (PLt, [TVar old_len; TVar prefix_len], kmin))),
         TPrimApp (PSub, [TVar p0; mk_value (VInt 1)], k_prefix))
     and build_tail old_term old_len p0 total prefix byte_terms =
       (* tail_start = p0 + total - 1; tail_len = max(0, old_len -
          tail_start); tail = slice(old, tail_start, tail_len). *)
       let t1 = fresh_var "str_t1" in
       let kt1 = fresh_cont "str_t1" in
       let tail_start = fresh_var "str_tailstart" in
       let kts = fresh_cont "str_tailstart" in
       let tail_raw = fresh_var "str_tailraw" in
       let ktr = fresh_cont "str_tailraw" in
       let ctail = fresh_var "str_ctail" in
       let kct = fresh_cont "str_ctail" in
       let tail_len = fresh_var "str_taillen" in
       let tail = fresh_var "str_tail" in
       let ktail = fresh_cont "str_tail" in
       TLetCont (kt1, [t1],
         TLetCont (kts, [tail_start],
           TLetCont (ktr, [tail_raw],
             TLetCont (kct, [ctail],
               TLet (tail_len,
                 TIf (TVar ctail, mk_value (VInt 0), TVar tail_raw),
                 TLetCont (ktail, [tail],
                   finish_string p0 total prefix byte_terms tail,
                   TPrimApp (PSliceByteString,
                     [TVar tail_start; TVar tail_len; old_term], ktail))),
               TPrimApp (PLt, [TVar tail_raw; mk_value (VInt 0)], kct)),
             TPrimApp (PSub, [TVar old_len; TVar tail_start], ktr)),
           TPrimApp (PSub, [TVar t1; mk_value (VInt 1)], kts)),
         TPrimApp (PAdd, [TVar p0; TVar total], kt1))
     and finish_string p0 total prefix byte_terms tail =
       let rec concat_terms terms body =
         match terms with
         | [] -> body (mk_value (VByteString Bytes.empty))
         | [t] -> body t
         | t :: ts ->
             concat_terms ts (fun rest_term ->
               let v = fresh_var "str_cat" in
               let k = fresh_cont "str_cat" in
               TLetCont (k, [v], body (TVar v),
                 TPrimApp (PConcat, [t; rest_term], k)))
       in
       concat_terms (TVar prefix :: byte_terms @ [TVar tail])
         (fun new_bytes ->
           let p_end = fresh_var "str_pend" in
           let kpend = fresh_cont "str_pend" in
           (* Lane 76 r7: STRING stores concatenated bytes in the
              target and the native end position in the pointer. *)
           Transform_context.lane76_record_repr ctx s.target
             Transform_context.Lane76_bytes;
           (match s.string_pointer with
            | None -> ()
            | Some ptr ->
                Transform_context.lane76_record_repr ctx ptr
                  Transform_context.Lane76_int);
           (let t = TLet (s.target, new_bytes,
             match s.string_pointer with
             | None -> mk_value VUnit
             | Some ptr ->
                 TLetCont (kpend, [p_end],
                   (let pt = TLet (ptr, TVar p_end, mk_value VUnit) in
                    (* Lane 69 r10 (R9-B3): the STRING pointer binds
                       under its own installation. *)
                    Transform_expr.tag_plain_write_binder ctx ~target:1
                      ptr pt;
                    pt),
                   TPrimApp (PAdd, [TVar p0; TVar total], kpend))) in
            (* Lane 69 r10 (R9-B3): the STRING destination binds under
               its own installation. *)
            Transform_expr.tag_plain_write_binder ctx ~target:0 s.target
              t;
            t))
     in
     build_transfers classified [] [])


(** Transform UNSTRING statement — COBOL delimited split with WITH
    POINTER, first-listed-wins multi-delimiter choice, TALLYING IN and
    end-of-data rules (the D1-D3 semantics in the lane-31 block
    above). *)
and transform_unstring_stmt ctx u =
  (* Rule order per operand: CBL-77 (reference pre-pass) > CBL-61
     (program-level clash) > CBL-57
     > CBL-62 (every UNSTRING target, and the pointer and tallying
     counter, each hold one value) > CBL-63/64/65 (static shape rules
     judge receivers, pointer and tally as lane 31 does).
     write_spans order: [targets...; pointer?; tallying?]. Source and
     delimiters resolve through [transform_operand] and refuse there. *)
  List.iteri
    (fun i target ->
      Transform_expr.check_plain_write_target ctx ~target:i target;
      Transform_expr.refuse_returned_kind ctx
        ~loc:(Transform_expr.write_operand_loc ctx ~target:i)
        target
        (Transform_expr.binding_kind_of ctx target))
    u.targets;
  let after_targets = List.length u.targets in
  let after_pointer =
    match u.unstring_pointer with
    | None -> after_targets
    | Some pointer ->
        Transform_expr.check_plain_write_target ctx ~target:after_targets pointer;
        Transform_expr.refuse_returned_kind ctx
          ~loc:(Transform_expr.write_operand_loc ctx ~target:after_targets)
          pointer
          (Transform_expr.binding_kind_of ctx pointer);
        after_targets + 1
  in
  (match u.tallying with
   | None -> ()
   | Some tally ->
       Transform_expr.check_plain_write_target ctx ~target:after_pointer tally;
       Transform_expr.refuse_returned_kind ctx
         ~loc:(Transform_expr.write_operand_loc ctx ~target:after_pointer)
         tally
         (Transform_expr.binding_kind_of ctx tally));
  (* Lane 31 (CBL-63/64/65): static shape rules, after CBL-57/CBL-62 so a
     LINKAGE item still reports CBL-57 and an unsubscripted table field
     still reports CBL-62. No-ops on Midnight. *)
  List.iteri
    (fun i target ->
      check_string_target ctx ~target:i target "UNSTRING receiver")
    u.targets;
  (* Lane 76 r7: UNSTRING stores split pieces (receiver-kind
     dependent) and native end positions/counts. Receivers are
     unproven for the reaching record; the pointer and tallying
     counter store native integers. Inert until the r7 consumers
     read the cell. *)
  List.iter
    (fun target -> Transform_context.lane76_invalidate_repr ctx target)
    u.targets;
  (match u.unstring_pointer with
   | None -> ()
   | Some ptr ->
       Transform_context.lane76_record_repr ctx ptr
         Transform_context.Lane76_int);
  (match u.tallying with
   | None -> ()
   | Some tally ->
       Transform_context.lane76_record_repr ctx tally
         Transform_context.Lane76_int);
  let src_size = unstring_source_size ctx u.source in
  let pointer_need =
    match src_size with Some n -> Some (n + 1) | None -> None
  in
  let src_n = Option.value ~default:0 src_size in
  (match u.unstring_pointer with
   | None -> ()
   | Some pointer ->
       check_string_pointer ctx ~target:after_targets pointer
         ~need:pointer_need ~size_name:"source" ~n:src_n "UNSTRING");
  (match u.tallying with
   | None -> ()
   | Some tally -> check_string_tally ctx ~target:after_pointer tally);
  (* Lane 37 (S2, CBL-70; round 3 Q3, CBL-72): a numeric
     delimiter and a numeric UNSTRING source are located compile
     errors (after CBL-57/63/64/65 so those keep precedence).
     No-ops on Midnight. *)
  if ctx.cbl57_active then (
    (match unstring_source_numeric_detail ctx u.source with
     | None -> ()
     | Some (name, pic) -> raise_unstring_numeric_source name pic);
    List.iter
      (fun d ->
        match string_delim_numeric_detail ctx d with
        | None -> ()
        | Some detail -> raise_string_delimiter "UNSTRING" detail)
      u.delimiters);
  match u.targets with
  | [] -> mk_value VUnit
  | _ ->
      (* Bind the source and every delimiter operand once. *)
      let src_var = fresh_var "unstr_src" in
      let src_term = Transform_expr.transform_operand ctx u.source in
      let delim_bound =
        List.map
          (fun d ->
            let delim_var = fresh_var "unstr_delim" in
            let bind rest =
              if not ctx.cbl57_active then
                TLet
                  (delim_var, Transform_expr.transform_operand ctx d, rest)
              else (
                match classify_string_source ctx d with
                | SBytesElem ->
                    let raw = fresh_var "unstr_delimraw" in
                    TLet
                      ( raw,
                        Transform_expr.transform_operand ctx d,
                        bind_primop PUnBData [ TVar raw ] delim_var rest )
                | _ ->
                    TLet
                      (delim_var, Transform_expr.transform_operand ctx d,
                       rest))
            in
            (delim_var, bind))
          u.delimiters
      in
      TLet (src_var, src_term,
        (let src_len = fresh_var "unstr_srclen" in
         bind_primop PLengthOfByteString [ mk_var src_var ] src_len
           (let rec bind_delims bound acc body =
              match bound with
              | [] -> body (List.rev acc)
              | (delim_var, bind) :: rest ->
                  bind
                    (let delim_len = fresh_var "unstr_dellen" in
                     let find_var = fresh_var "unstr_find" in
                     bind_primop PLengthOfByteString [ mk_var delim_var ]
                       delim_len
                       (bind_find_delim ~src_var ~delim_var
                          ~take_all:false find_var
                          (bind_delims rest
                             ((delim_var, delim_len, find_var) :: acc)
                             body)))
            and start_scan finders =
              let p_term =
                match u.unstring_pointer with
                | None -> mk_value (VInt 1)
                | Some ptr ->
                    Transform_expr.transform_operand ctx (OpIdentifier ptr)
              in
              let p0 = fresh_var "unstr_p0" in
              TLet (p0, p_term,
                (* Lane 31 R2 finding 1: the range check uses the
                   source value's runtime byte length ([src_len]),
                   never the declared width — MOVE stores PIC X
                   values verbatim, so the declared width can differ
                   from the runtime length in either direction. *)
                let size_term = TVar src_len in
                let err =
                  TError "Transaction rejected: UNSTRING pointer out of range"
                in
                let c1 = fresh_var "unstr_c1" in
                let k1 = fresh_cont "unstr_c1" in
                let c2 = fresh_var "unstr_c2" in
                let k2 = fresh_cont "unstr_c2" in
                TLetCont (k1, [c1],
                  TIf (TVar c1, err,
                    TLetCont (k2, [c2],
                      TIf (TVar c2, err, init_scan finders p0),
                      TPrimApp (PLt, [size_term; TVar p0], k2))),
                  TPrimApp (PLt, [TVar p0; mk_value (VInt 1)], k1)))
            and init_scan finders p0 =
              let scan = fresh_var "unstr_scan" in
              let kscan = fresh_cont "unstr_scan" in
              let examined = fresh_var "unstr_examined" in
              let acted = fresh_var "unstr_acted" in
              let cend = fresh_var "unstr_cend" in
              let kcend = fresh_cont "unstr_cend" in
              let ended = fresh_var "unstr_ended" in
              TLetCont (kscan, [scan],
                TLet (examined, mk_value (VInt 0),
                  TLet (acted, mk_value (VInt 0),
                    TLetCont (kcend, [cend],
                      TLet (ended,
                        TIf (TVar cend,
                          mk_value (VBool false),
                          mk_value (VBool true)),
                        chain_receivers finders p0 u.targets scan examined
                          acted ended),
                      TPrimApp (PLt, [TVar scan; TVar src_len], kcend)))),
                TPrimApp (PSub, [TVar p0; mk_value (VInt 1)], kscan))
            and chain_receivers finders p0 targets scan_v examined_v acted_v
                ended_v =
              match targets with
              | [] -> finish_unstring p0 examined_v acted_v
              | target :: rest ->
                  (* Lane 69 r10 (R9-B3): this receiver's
                     written-operand index (write_spans order:
                     [targets...]). *)
                  let target_idx =
                    List.length u.targets - List.length targets
                  in
                  let sl = fresh_var "unstr_sl" in
                  let ksl = fresh_cont "unstr_sl" in
                  TLetCont (ksl, [sl],
                    (let rec bind_ms bound acc =
                       match bound with
                       | [] -> pick_best (List.rev acc)
                       | (_delim_var, delim_len, find_var) :: fs ->
                           let m = fresh_var "unstr_m" in
                           TLet (m,
                             TIf (TVar sl,
                               TApp (TVar find_var,
                                 [ TVar scan_v; TVar src_len;
                                   TVar delim_len ]),
                               mk_value (VInt (-1))),
                             bind_ms fs ((m, delim_len) :: acc))
                     and pick_best = function
                       | [] ->
                           (* Unreachable: the grammar needs at least
                              one delimiter; behave as never-match. *)
                           split_best (mk_value (VInt (-1)))
                             (mk_value (VInt 0))
                       | (m1, dl1) :: more ->
                           let rec pick best_v bestlen_v = function
                             | [] ->
                                 split_best (TVar best_v) (TVar bestlen_v)
                             | (m, dl) :: ms ->
                                 let c1 = fresh_var "unstr_c1" in
                                 let kc1 = fresh_cont "unstr_c1" in
                                 let c2 = fresh_var "unstr_c2" in
                                 let kc2 = fresh_cont "unstr_c2" in
                                 let c3 = fresh_var "unstr_c3" in
                                 let kc3 = fresh_cont "unstr_c3" in
                                 let take = fresh_var "unstr_take" in
                                 let best' = fresh_var "unstr_best" in
                                 let bestlen' = fresh_var "unstr_bestlen" in
                                 TLetCont (kc1, [c1],
                                   TLetCont (kc2, [c2],
                                     TLetCont (kc3, [c3],
                                       TLet (take,
                                         TIf (TVar c1,
                                           mk_value (VBool false),
                                           TIf (TVar c2,
                                             mk_value (VBool true),
                                             TVar c3)),
                                         TLet (best',
                                           TIf (TVar take, TVar m,
                                             TVar best_v),
                                           TLet (bestlen',
                                             TIf (TVar take, TVar dl,
                                               TVar bestlen_v),
                                             pick best' bestlen' ms))),
                                       TPrimApp
                                         (PLt, [TVar m; TVar best_v], kc3)),
                                     TPrimApp
                                       (PLt,
                                         [TVar best_v; mk_value (VInt 0)],
                                         kc2)),
                                   TPrimApp
                                     (PLt, [TVar m; mk_value (VInt 0)], kc1))
                           in
                           pick m1 dl1 more
                     and split_best best_term bestlen_term =
                       let cneg = fresh_var "unstr_cneg" in
                       let kcneg = fresh_cont "unstr_cneg" in
                       let is_match = fresh_var "unstr_ismatch" in
                       TLetCont (kcneg, [cneg],
                         TLet (is_match,
                           TIf (TVar cneg,
                             mk_value (VBool false),
                             mk_value (VBool true)),
                           (let nm_len = fresh_var "unstr_nmlen" in
                            let knm = fresh_cont "unstr_nmlen" in
                            let fm_len = fresh_var "unstr_fmlen" in
                            let kfm = fresh_cont "unstr_fmlen" in
                            let match_scan = fresh_var "unstr_mscan" in
                            let kms = fresh_cont "unstr_mscan" in
                            let nm_ex = fresh_var "unstr_nmex" in
                            let knmex = fresh_cont "unstr_nmex" in
                            let fm_ex1 = fresh_var "unstr_fmex1" in
                            let kfmex1 = fresh_cont "unstr_fmex1" in
                            let fm_ex = fresh_var "unstr_fmex" in
                            let kfmex = fresh_cont "unstr_fmex" in
                            let act1 = fresh_var "unstr_act1" in
                            let kact1 = fresh_cont "unstr_act1" in
                            let cendm = fresh_var "unstr_cendm" in
                            let kcendm = fresh_cont "unstr_cendm" in
                            TLetCont (knm, [nm_len],
                              TLetCont (kfm, [fm_len],
                                TLetCont (kms, [match_scan],
                                  TLetCont (knmex, [nm_ex],
                                    TLetCont (kfmex1, [fm_ex1],
                                      TLetCont (kfmex, [fm_ex],
                                        TLetCont (kact1, [act1],
                                          TLetCont (kcendm, [cendm],
                                            split_select target rest
                                              target_idx finders p0
                                              scan_v examined_v acted_v
                                              ended_v is_match nm_len
                                              fm_len match_scan nm_ex
                                              fm_ex act1 cendm,
                                            TPrimApp
                                              (PLt,
                                                [TVar match_scan; TVar src_len],
                                                kcendm)),
                                          TPrimApp
                                            (PAdd,
                                              [TVar acted_v; mk_value (VInt 1)],
                                              kact1)),
                                        TPrimApp
                                          (PAdd,
                                            [TVar fm_ex1; bestlen_term],
                                            kfmex)),
                                      TPrimApp
                                        (PAdd,
                                          [TVar examined_v; TVar fm_len],
                                          kfmex1)),
                                    TPrimApp
                                      (PAdd,
                                        [TVar examined_v; TVar nm_len],
                                        knmex)),
                                  TPrimApp
                                    (PAdd, [best_term; bestlen_term], kms)),
                                TPrimApp
                                  (PSub, [best_term; TVar scan_v], kfm)),
                              TPrimApp
                                (PSub, [TVar src_len; TVar scan_v], knm)))),
                         TPrimApp
                           (PLt, [best_term; mk_value (VInt 0)], kcneg))
                     in
                     bind_ms finders []),
                    TPrimApp (PLt, [TVar scan_v; TVar src_len], ksl))
            and split_select target rest target_idx finders p0 scan_v
                examined_v acted_v ended_v is_match nm_len fm_len
                match_scan nm_ex fm_ex act1 cendm =
              (* Clamp the evaluated slices: scan_eff = min(scan,
                 src_len); lens are max(0, raw). Unconditional slices
                 then stay in the total slice shapes (clamp at end,
                 past-end start is empty). *)
              let cse = fresh_var "unstr_cse" in
              let kcse = fresh_cont "unstr_cse" in
              let scan_eff = fresh_var "unstr_scaneff" in
              let cnm = fresh_var "unstr_cnm" in
              let knm2 = fresh_cont "unstr_cnm" in
              let nm_len_ok = fresh_var "unstr_nmlenok" in
              let cfm = fresh_var "unstr_cfm" in
              let kfm2 = fresh_cont "unstr_cfm" in
              let fm_len_ok = fresh_var "unstr_fmlenok" in
              TLetCont (kcse, [cse],
                TLet (scan_eff,
                  TIf (TVar cse, TVar src_len, TVar scan_v),
                  TLetCont (knm2, [cnm],
                    TLet (nm_len_ok,
                      TIf (TVar cnm, mk_value (VInt 0), TVar nm_len),
                      TLetCont (kfm2, [cfm],
                        TLet (fm_len_ok,
                          TIf (TVar cfm, mk_value (VInt 0), TVar fm_len),
                          (let fmatch = fresh_var "unstr_fmatch" in
                           let kfm3 = fresh_cont "unstr_fmatch" in
                           let fnomatch = fresh_var "unstr_fnomatch" in
                           let knm3 = fresh_cont "unstr_fnomatch" in
                           let new_val = fresh_var "unstr_newval" in
                           let new_scan = fresh_var "unstr_newscan" in
                           let new_examined = fresh_var "unstr_newexamined" in
                           let new_acted = fresh_var "unstr_newacted" in
                           let new_ended = fresh_var "unstr_newended" in
                           TLetCont (kfm3, [fmatch],
                             TLetCont (knm3, [fnomatch],
                               TLet (new_val,
                                 TIf (TVar ended_v, mk_var target,
                                   TIf (TVar is_match, TVar fmatch,
                                     TVar fnomatch)),
                                 TLet (new_scan,
                                   TIf (TVar ended_v, TVar scan_v,
                                     TIf (TVar is_match, TVar match_scan,
                                       TVar src_len)),
                                   TLet (new_examined,
                                     TIf (TVar ended_v, TVar examined_v,
                                       TIf (TVar is_match, TVar fm_ex,
                                         TVar nm_ex)),
                                     TLet (new_acted,
                                       TIf (TVar ended_v, TVar acted_v,
                                         TVar act1),
                                       TLet (new_ended,
                                         TIf (TVar ended_v,
                                           mk_value (VBool true),
                                           TIf (TVar is_match,
                                             TIf (TVar cendm,
                                               mk_value (VBool false),
                                               mk_value (VBool true)),
                                             mk_value (VBool true))),
                                         (let bind_target rest =
                                            (* Lane 69 r10 (R9-B3): the
                                               UNSTRING receiver binds
                                               under its own
                                               installation. *)
                                            let t =
                                              TLet (target, TVar new_val,
                                                rest)
                                            in
                                            Transform_expr.tag_plain_write_binder
                                              ctx ~target:target_idx target
                                              t;
                                            t
                                          in
                                          bind_target
                                            (TLet (scan_v, TVar new_scan,
                                             TLet (examined_v,
                                               TVar new_examined,
                                               TLet (acted_v, TVar new_acted,
                                                 TLet (ended_v, TVar new_ended,
                                                   chain_receivers finders p0
                                                     rest scan_v examined_v
                                                     acted_v
                                                     ended_v))))))))))),
                               TPrimApp (PSliceByteString,
                                 [TVar scan_eff; TVar nm_len_ok;
                                  TVar src_var], knm3)),
                             TPrimApp (PSliceByteString,
                               [TVar scan_eff; TVar fm_len_ok; TVar src_var],
                               kfm3)))),
                        TPrimApp
                          (PLt, [TVar fm_len; mk_value (VInt 0)], kfm2))),
                    TPrimApp (PLt, [TVar nm_len; mk_value (VInt 0)], knm2))),
                TPrimApp (PLt, [TVar src_len; TVar scan_v], kcse))
            and finish_unstring p0_v examined_v acted_v =
              let p_end = fresh_var "unstr_pend" in
              let kpend = fresh_cont "unstr_pend" in
              let t_new = fresh_var "unstr_tnew" in
              let knew = fresh_cont "unstr_tnew" in
              let tally_term =
                match u.tallying with
                | None -> mk_value VUnit
                | Some tally ->
                    let tally_old =
                      fst (Transform_expr.transform_identifier ctx tally)
                    in
                    TLetCont (knew, [t_new],
                      (let t =
                         TLet (tally, TVar t_new, mk_value VUnit)
                       in
                       (* Lane 69 r10 (R9-B3): the UNSTRING tallying
                          counter binds under its own installation. *)
                       Transform_expr.tag_plain_write_binder ctx
                         ~target:after_pointer tally t;
                       t),
                      TPrimApp
                        (PAdd, [tally_old; TVar acted_v], knew))
              in
              (match u.unstring_pointer with
               | None -> tally_term
               | Some ptr ->
                   TLetCont (kpend, [p_end],
                     (let t = TLet (ptr, TVar p_end, tally_term) in
                      (* Lane 69 r10 (R9-B3): the UNSTRING pointer
                         binds under its own installation. *)
                      Transform_expr.tag_plain_write_binder ctx
                        ~target:after_targets ptr t;
                      t),
                     TPrimApp (PAdd, [TVar p0_v; TVar examined_v], kpend)))
            in
            bind_delims delim_bound [] start_scan)))

(** Transform SET statement *)
and transform_set_stmt ctx = function
  | SetIndex (id, value) ->
      (* CBL-57: refuse before lowering (write_spans order: [id]).
         CBL-62 second: SET into an unsubscripted table field writes
         one element without a subscript, at the written operand. *)
      Transform_expr.check_plain_write_target ctx ~target:0 id;
      Transform_expr.refuse_returned_kind ctx
        ~loc:(Transform_expr.write_operand_loc ctx ~target:0)
        id
        (Transform_expr.binding_kind_of ctx id);
      let value_term = Transform_expr.transform_operand ctx value in
      (* Lane 76 r7: a SET index stores its value operand's
         representation (usually a native integer literal). *)
      Transform_context.lane76_record_repr ctx id
        (Transform_expr.lane76_repr_of_term ctx value_term);
      let t = TLet (id, value_term, mk_value VUnit) in
      (* Lane 69 r11 (review r10 B2): a SET destination is an
         installation and a write like any other value write — tag it
         with its occurrence identity so later case-only references
         resolve through the scope the walk traverses. A destination
         stepping a table index is still a write of that index
         binding. The idx_search_varying / lk_search_idx false
         refusals are fixed by correct identity (a VARYING stepping
         the searched table's own declared index is
         declaration-bound, never a flow-scope candidate — see
         [refuse_undeclared_search_varying]), not by untagging: an
         untagged SET binder hides a real installation behind a
         case-only use. Refusals for bad SET shapes still fire before
         lowering ([check_plain_write_target] /
         [refuse_returned_kind] above), never through the walk. *)
      Transform_expr.tag_plain_write_binder ctx ~target:0 id t;
      t
  | SetCondition (id, bool_val) ->
      let rec find_condition = function
        | [] -> None
        | (var_name, conditions) :: rest ->
            match List.assoc_opt id conditions with
            | Some true_val -> Some (var_name, true_val)
            | None -> find_condition rest
      in
      match find_condition ctx.condition_values with
      | Some (var_name, true_val) ->
          (* CBL-57: an 88 writes its parent flag. CBL-62 second: an 88
             under a table field writes one element without a subscript.
             C2: the write targets the 88 OWN WS parent by identity via
             its top binding, never a bare lookup that would trigger
             CBL-77 for homonym parents or write the last one. When no
             WS parent contains it, keep the historical bare write.
             D1: singly-declared parents keep the historical merge-key
             write below. *)
          Transform_expr.check_set_parent_write ctx ~target:0 id var_name;
          let rec find_parent_chain ancestors entries =
            List.find_map
              (fun (entry : data_entry node) ->
                match entry.node with
                | DataDescription desc ->
                    let chain_here = ancestors @ [ desc ] in
                    if
                      List.exists
                        (fun sub ->
                          match sub.node with
                          | ConditionName cn -> cn.cn_name = id
                          | DataDescription _ -> false)
                        desc.subordinates
                    then Some chain_here
                    else find_parent_chain chain_here desc.subordinates
                | ConditionName _ -> None)
              entries
          in
          let parent_chain =
            find_parent_chain [] ctx.working_storage_entries
          in
          (* H3: refuse the CBL-62 kind from the 88's OWN WS parent
             (by identity) when its name is declared more than once —
             a bare-name lookup would classify another declaration's
             parent. Singly-declared parents keep the historical
             merge-key kind byte-identically. *)
          let parent_kind =
            match parent_chain with
            | Some ((_ :: _) as chain) -> (
                match List.rev chain with
                | last :: _
                  when not
                         (Transform_expr.cbl77_single_data_declaration ctx
                            last.name) ->
                    Transform_expr.set_condition_parent_kind ctx chain
                | _ -> Transform_expr.binding_kind_of ctx var_name)
            | _ -> Transform_expr.binding_kind_of ctx var_name
          in
          Transform_expr.refuse_returned_kind ctx
            ~loc:(Transform_expr.write_operand_loc ctx ~target:0)
            var_name parent_kind;
          let value_term =
            if bool_val then
              try mk_value (VInt (int_of_string true_val))
              with Failure _ ->
                mk_value (VByteString (Bytes.of_string true_val))
            else
              try
                ignore (int_of_string true_val);
                mk_value (VInt 0)
              with Failure _ -> mk_value (VByteString (Bytes.of_string ""))
          in
          (* Lane 86 r33 (ADDENDUM 17(1)): the parent's fraction-digit
             scale. SET <88> TO TRUE stores the condition VALUE as the
             parent's COBOL value, so at a V-scaled parent the integer
             scales up by 10^slots at run time (P-scaled parents store
             raw, like the 88 comparison). SET TO FALSE stores 0 and
             bytestring values and scale-free parents keep the
             historical store byte-for-byte. *)
          let parent_slots =
            let slots_of_pic = function
              | None -> 0
              | Some pic -> (
                  match Transform_perf.pic_decimal_slots pic with
                  | None -> 0
                  | Some (s, _) -> s)
            in
            match parent_chain with
            | Some chain -> (
                match List.rev chain with
                | last :: _ -> slots_of_pic last.picture
                | [] -> 0)
            | None -> (
                match Transform_expr.find_data_desc ctx var_name with
                | Some d -> slots_of_pic d.picture
                | None -> 0)
          in
          let write_name =
            match parent_chain with
            | None -> var_name
            | Some chain -> (
                match (chain, List.rev chain) with
                | top :: _, last :: _ ->
                    (* D1: a singly-declared parent keeps the
                       historical merge-key write, byte-identically —
                       the identity write applies only where the
                       parent name is declared more than once. *)
                    if
                      Transform_expr.cbl77_single_data_declaration ctx
                        last.name
                    then var_name
                    else
                      Transform_perf.qualified_field_name top.name
                        last.name
                | _ -> var_name)
          in
          (* Lane 76 r7: an 88 write merges into its parent flag —
             unproven for the reaching record. *)
          Transform_context.lane76_invalidate_repr ctx write_name;
          let t =
            match value_term with
            | TValue (VInt n) when bool_val && parent_slots > 0 ->
                let d = fresh_var "set88_scale" in
                let scaled = fresh_var "set88_scaled" in
                Transform_expr.lane86_bind_pow10 parent_slots d
                  (Transform_expr.lane86_binop PMul (mk_value (VInt n))
                     (TVar d) scaled
                     (TLet (write_name, TVar scaled, mk_value VUnit)))
            | _ -> TLet (write_name, value_term, mk_value VUnit)
          in
          (* Lane 69 r10 (R9-B3): the 88 write binds under the 88
             occurrence's installation (the binder tag matches only
             same-spelled binders; otherwise this is today's silent
             bind). *)
          Transform_expr.tag_plain_write_binder ctx ~target:0 id t;
          t
      | None ->
          let bool_term = if bool_val then mk_value (VBool true) else mk_value (VBool false) in
          (* Lane 76 r7: a bare 88 write stores a boolean — outside
             the Data/Int/Bytes record. *)
          Transform_context.lane76_invalidate_repr ctx id;
          let t = TLet (id, bool_term, mk_value VUnit) in
          Transform_expr.tag_plain_write_binder ctx ~target:0 id t;
          t

(** Transform SEARCH statement *)
and transform_search_stmt ctx = function
  | SearchBasic { table_name; varying; at_end; when_clauses } ->
      transform_search_unrolled ctx table_name varying when_clauses at_end
  | SearchAll { table_name; at_end; when_clause } ->
      (* Linear scan — the CABOL grammar carries no sort key so binary
         search isn't safe. Treat as a single-WHEN SearchBasic, but
         COBOL ignores the entry index (lane 65 r2 B1): the ALL path
         always starts at 1. *)
      transform_search_unrolled ~ignore_entry:true ctx table_name None
        [when_clause] at_end

(** SEARCH compiles into an unrolled TIf chain over the static OCCURS
    count of [table_name]. At each index position the WHEN conditions
    are tested in order with the stepped index variables bound to the
    current integer literal via [local_overrides]. A match runs its
    stmts and short-circuits (subsequent positions aren't tested); a
    full scan with no match falls through to [at_end].

    Lane 65 (ITEM A): on a table WITH INDEXED BY the stepped set
    comes from [Transform_expr.search_stepped_indices] — the first
    INDEXED BY index is primary (a VARYING name takes the primary
    slot and the table index steps in parallel, per COBOL), and the
    historical implicit [<table>_IDX] steps alongside as a CABOL
    compatibility alias. The scan starts from the table index's
    entry value (each position below it is skipped), so the program
    SETs the index first, as in COBOL; a match leaves every stepped
    index holding the found position (the surrounding sequence
    splices the rest inside the position TLets), and an exhausted
    scan leaves them at [occurs + 1]. Tables without INDEXED BY
    step exactly today's single index with no guard, so that path
    is byte-identical.

    Lane 65 r2 (B1): SEARCH ALL ignores the entry index (ISO 2002
    14.8.33.3 format 2; IBM LRM: "the initial setting of the
    index-name ... is ignored") — the ALL path ([ignore_entry])
    always scans from 1; a hit still lands the found position in
    the table index, and an exhausted scan pins [occurs + 1]
    (COBOL leaves the index unpredictable there; CABOL pins the
    serial value deterministically).

    Lane 65 r2 (B2): when VARYING names an index of another table
    or a data item, COBOL increments it by the same amount and at
    the same time as the searched table's index (ISO 2002 14.8.33.3
    format 1; IBM LRM VARYING rules) — it is never assigned the
    position. The entry captures the base offset
    [voff = VARYING_entry - INDEX_entry] once, and each position
    binds [VARYING = position + voff]. Only when the VARYING name
    reads as an integer in the pre-SEARCH context (see
    [Transform_expr.search_varying_reads_as_integer]) — anything
    else, and tables without INDEXED BY, keep the legacy
    position-literal binding byte-for-byte.

    Unrolling keeps SEARCH a pure sequence of statements — mutations
    (MOVE / ADD / etc.) flow forward through the surrounding sequence
    combinator's terminal-VUnit threading without needing fix-
    combinator accumulator plumbing. *)
and transform_search_unrolled ?(ignore_entry = false) ctx table_name
    varying when_clauses at_end =
  (* Lane 65 r3 (N1): VARYING an undeclared name on an INDEXED BY
     table silently kept the legacy literal with a MAIN value change;
     COBOL rejects it. Located CBL-83 refusal (no-op on tables
     without INDEXED BY, for groups/alphanumeric items, for declared
     and bound names, and off the Cardano target). *)
  (* Lane 69 r11 (review r10 B1): the recorded searchref sequence
     for this SEARCH's VARYING occurrence ([None] when the VARYING
     is declaration-bound or unrecorded). The built term's top node
     is tagged below so the post-splice walk evaluates exactly this
     record at its anchor — never by anchor-span matching. *)
  let search_anchor_seq =
    match varying with
    | Some v ->
        Transform_expr.refuse_undeclared_search_varying ctx table_name v
    | None -> None
  in
  let stepped =
    Transform_expr.search_stepped_indices ctx table_name varying
  in
  (* Lane 69 r7: record the stepped-name installations for the
     post-splice scope check (no CPS effect). The definition site is
     the VARYING operand for the VARYING name and the SEARCH
     statement otherwise — exactly the rendering the reference
     checks use. Lane 69 r9, rule 1: keep each stepped name's
     installation identity to tag the unrolled binder nodes below. *)
  let stepped_seqs =
    match !Utils.current_stmt_loc with
    | Some stmt_loc ->
        List.filter_map
          (fun v ->
            let def_loc =
              match varying with
              | Some w when w = v ->
                  Transform_expr.write_operand_loc ctx ~target:0
              | _ -> stmt_loc
            in
            Some
              ( v,
                Utils.cbl84_record_install
                  ~occ:(Utils.occ_id_of ctx.occ_identities v)
                  v def_loc stmt_loc ))
          stepped
    | None -> []
  in
  let tag_stepped t v =
    match List.assoc_opt v stepped_seqs with
    | Some q -> Utils.cbl84_tag_binder t [ (v, q) ]
    | None -> ()
  in
  let occurs_count = find_occurs_count ctx table_name in
  (* Lane 65 (ITEM A): [Some] exactly when the table declares
     INDEXED BY — the only path that captures the entry index and
     guards positions. *)
  let indexed_by =
    Transform_expr.first_indexed_by_name ctx table_name
  in
  (* Lane 65 r2 (B2): [Some v] exactly when the COBOL offset rule
     applies — INDEXED BY table, VARYING names something other than
     the table's own index, and the name reads as an integer at
     entry. [None] keeps the legacy position-literal binding for
     every stepped name. *)
  let offset_varying =
    match indexed_by, varying with
    | Some first_idx, Some v
      when not (Transform_expr.same_ident v first_idx) ->
        if Transform_expr.search_varying_reads_as_integer ctx v then
          Some v
        else None
    | _ -> None
  in
  (* Lane 69 r9 FIX-3: a VARYING name denoting a declaration only by
     case steps a flow-local, which has no entry value — the offset
     rule's entry read would be an unbound variable. Fall back to the
     legacy position-literal binding for every stepped name, exactly
     as for names the offset rule never applied to. *)
  let offset_varying =
    match offset_varying with
    | Some v when Transform_expr.introduction_shadows_decl ctx v -> None
    | _ -> offset_varying
  in
  (* Lane 65 r3 (B5, controller ruling): SEARCH VARYING writes its
     VARYING item, and LINKAGE items are read-only in CABOL (CBL-57)
     — the pasted path otherwise dies with the unlocated
     [BE-CPS-WF] free-variable crash below. Refuse a LINKAGE-denoting
     VARYING name exactly where the offset rule would otherwise read
     its entry value from storage (the [with_entry] unwrap below):
     before the stepped-index binders install (which would shadow
     it), at the VARYING operand (write_spans target 0, recorded by
     the parser). Both the pasted and the shared path lower through
     here, at every budget, and SEARCH ALL passes [None] so it never
     refuses. Where the offset rule does not apply the VARYING name
     binds locally like the implicit index (the pinned
     [search_local] shape: a LINKAGE VARYING name over a table
     without INDEXED BY keeps compiling). WS-first, like the PERFORM
     VARYING counter: a WS item of that name is a WS write (allowed,
     including the WS/LINKAGE shadow); otherwise a LINKAGE-denoting
     name is refused, unless it is a genuine iteration binder
     shadowing consistently within the body. *)
  (* Lane 69 r21 (controller correction): the offset VARYING is a
     VARYING introduction too — a case-only spelling over a declared
     WS item refuses here. Unreachable for such spellings today (the
     shadow rule above folds the offset away first), so SEARCH pins
     are unaffected. *)
  (match offset_varying with
  | Some v ->
      Transform_expr.check_write_target ctx ~introduction:true
        ~varying_intro:true ~target:0 v
  | None -> ());
  (* Base offset [voff_var = VARYING_entry - INDEX_entry], bound once
     at SEARCH entry whenever the offset rule applies. Minted lazily:
     minting unconditionally would renumber downstream binders on
     every other path, breaking their byte identity. *)
  let voff_var =
    match offset_varying with
    | Some _ -> fresh_var "search_voffbase"
    | None -> ""
  in
  let inner_ctx =
    { ctx with
      (* The SEARCH index is a genuine iteration binder: the unrolled
         TLets hold scalar integers (R5 round-5 ONE DERIVATION). *)
      local_overrides =
        List.map (fun v -> (v, (v, K_element))) stepped
        @ ctx.local_overrides;
      iteration_binders = stepped @ ctx.iteration_binders;
      (* Lane 34 round 9: record the SEARCH install on the binder
         stack — the index shadows any outer MAP binder of the same
         spelling (the lowering reads the index TLet, so the MAP fact
         must end here). *)
      lane34_binder_stack =
        List.map (fun v -> (v, B_search)) stepped
        @ ctx.lane34_binder_stack }
  in
  (* Lane 76 r7: every stepped index binds a native position at
     each unrolled position (and the found position after) — the
     offset VARYING binds native arithmetic. WHEN bodies are
     alternatives (only one runs); the code after the SEARCH
     observes the join of at_end and every WHEN-body end state.
     Inert until the r7 consumers read the cell. *)
  let lane76_entry_search = Transform_context.lane76_snapshot_repr ctx in
  let install_stepped () =
    List.iter
      (fun v ->
        Transform_context.lane76_record_repr ctx v
          Transform_context.Lane76_int)
      stepped
  in
  install_stepped ();
  let lane76_search_snaps = ref [] in
  let not_found_branch = transform_stmts inner_ctx at_end in
  let lane76_search_def = Transform_context.lane76_snapshot_repr ctx in
  Transform_context.lane76_restore_repr ctx lane76_entry_search;
  (* Lane 65 (ITEM A): [guard_le var bound yes no] runs [yes] iff
     [var] holds a value [<= bound]. The start binder is minted
     lazily below: minting it unconditionally would renumber
     downstream binders on the no-INDEXED BY path, breaking that
     path's byte identity. *)
  let guard_le var bound yes no =
    let k = fresh_cont "search_guard" in
    let holds = fresh_var "search_guard" in
    TLetCont
      ( k,
        [ holds ],
        TIf (TVar holds, yes, no),
        TPrimApp (PLte, [ TVar var; mk_value (VInt bound) ], k) )
  in
  (* [bind_at value body] binds every stepped index for a position
     holding [value]: the offset VARYING name (if any) binds
     [value + voff], every other stepped name binds the literal.
     With no offset rule this is exactly the historical fold, so
     those paths are byte-identical. *)
  let bind_at value body =
    let tag_let v t =
      tag_stepped t v;
      t
    in
    match offset_varying with
    | None ->
        List.fold_right
          (fun v acc -> tag_let v (TLet (v, value, acc)))
          stepped body
    | Some vv ->
        let k = fresh_cont "search_voff" in
        let others =
          List.fold_right
            (fun v acc ->
              if Transform_expr.same_ident v vv then acc
              else tag_let v (TLet (v, value, acc)))
            stepped body
        in
        let t =
          TLetCont
            (k, [ vv ], others, TPrimApp (PAdd, [ value; mk_var voff_var ], k))
        in
        tag_stepped t vv;
        t
  in
  (* [start_opt] carries the entry-index binder on the INDEXED BY
     path ([None] keeps the legacy path minting nothing new, so its
     bytes are untouched). *)
  let test_at start_opt index continue =
    (* Bind every stepped index and build a TIf-chain over the WHEN
       clauses, falling through to [continue] when nothing matches. *)
    let body_ctx = inner_ctx in
    let rec test_clauses = function
      | [] -> continue
      | (cond, stmts) :: rest ->
          let cond_term =
            Transform_expr.transform_condition ~position:"SEARCH WHEN"
              body_ctx cond
          in
          (* Lane 76 r7: each WHEN body runs in the entry state
             with the stepped installs; alternatives join after
             the SEARCH. *)
          Transform_context.lane76_restore_repr ctx lane76_entry_search;
          install_stepped ();
          let then_branch = transform_stmts body_ctx stmts in
          lane76_search_snaps :=
            Transform_context.lane76_snapshot_repr ctx
            :: !lane76_search_snaps;
          TIf (cond_term, then_branch, test_clauses rest)
    in
    let at_position =
      bind_at (mk_value (VInt index)) (test_clauses when_clauses)
    in
    match start_opt with
    | None -> at_position
    | Some start_var -> guard_le start_var index at_position continue
  in
  (* Capture the entry values on the serial INDEXED BY path: the
     table index into [start_var] always, plus the offset base
     [voff_var = VARYING_entry - INDEX_entry] when the offset rule
     applies (a LINKAGE VARYING entry arrives as Data and is
     unwrapped, exactly like a dynamic subscript index). *)
  let with_entry start_var first_idx body =
    let after_index =
      match offset_varying with
      | None -> body
      | Some vv ->
          let vent = fresh_var "search_ventry" in
          let koff = fresh_cont "search_voffbase" in
          let bind_voff rest =
            TLetCont
              ( koff,
                [ voff_var ],
                rest,
                TPrimApp (PSub, [ mk_var vent; mk_var start_var ], koff) )
          in
          if Transform_expr.search_varying_is_data ctx vv then
            let k = fresh_cont "search_ventry" in
            TLetCont
              ( k,
                [ vent ],
                bind_voff body,
                TPrimApp (PUnIData, [ mk_var vv ], k) )
          else TLet (vent, mk_var vv, bind_voff body)
    in
    TLet (start_var, TVar first_idx, after_index)
  in
  let lane76_search_term =
    match indexed_by with
    | None ->
        let rec build i =
          if i > occurs_count then not_found_branch
          else test_at None i (build (i + 1))
        in
        build 1
  | Some _ when ignore_entry ->
      (* Lane 65 r2 (B1): the entry index is ignored — the scan
         always runs positions 1..occurs. A hit binds the found
         position; exhaustion pins [occurs + 1]. *)
      let at_end_all =
        bind_at
          (mk_value (VInt (occurs_count + 1)))
          not_found_branch
      in
      let rec rebuild i =
        if i > occurs_count then at_end_all
        else test_at None i (rebuild (i + 1))
      in
      rebuild 1
  | Some first_idx ->
      (* Start from the table index's entry value (the first
         INDEXED BY name — never the VARYING name, which merely
         tracks the positions); an exhausted scan (entry [<=
         occurs]) leaves every stepped index at [occurs + 1],
         otherwise the entry value is untouched. *)
      let start_var = fresh_var "search_start" in
      let at_end_indexed =
        guard_le start_var occurs_count
          (bind_at
             (mk_value (VInt (occurs_count + 1)))
             not_found_branch)
          not_found_branch
      in
      let rec rebuild i =
        if i > occurs_count then at_end_indexed
        else test_at (Some start_var) i (rebuild (i + 1))
      in
      with_entry start_var first_idx (rebuild 1)
  in
  (* Lane 76 r7: install the join of at_end and every WHEN-body end
     state, seeded from the at_end state (which carries the stepped
     installs). Inert until the r7 consumers read the cell. *)
  Transform_context.lane76_restore_repr ctx lane76_search_def;
  List.iter
    (fun s ->
      let cur = Transform_context.lane76_snapshot_repr ctx in
      Transform_context.lane76_join_branches ctx lane76_entry_search cur s)
    !lane76_search_snaps;
  (* Lane 69 r11 (review r10 B1): tag the SEARCH top node with its
     searchref sequence. The post-splice walk evaluates exactly this
     record at the anchor — selection by lowered occurrence
     identity, never by anchor-span matching across COPY
     expansions. *)
  (match search_anchor_seq with
  | Some q -> Utils.cbl84_tag_search_anchor lane76_search_term q
  | None -> ());
  lane76_search_term

(** Look up the OCCURS count for a table identifier — first in
    working_storage_entries, then in linkage_records. Defaults to 0
    when not found (the caller will then emit only the at_end
    branch, which preserves the legacy "SEARCH compiles but does
    nothing for unknown tables" behaviour). *)
and find_occurs_count ctx table_name =
  let same n = String.uppercase_ascii n = String.uppercase_ascii table_name in
  let rec scan entries =
    List.find_map (fun (entry : data_entry node) ->
      match entry.node with
      | DataDescription d when same d.name ->
          (match d.occurs with Some (n, _) -> Some n | None -> Some 0)
      | DataDescription d -> scan d.subordinates
      | ConditionName _ -> None
    ) entries
  in
  match scan ctx.working_storage_entries with
  | Some n when n > 0 -> n
  | _ ->
      let from_linkage =
        List.find_map (fun (_, _, entries) -> scan entries) ctx.linkage_records
      in
      Option.value from_linkage ~default:0

(** Build an N-ary primop CALL: [arity] operands → primop → bind
    result to [returning]. Used for every CALL that maps directly
    to a UPLC builtin with a fixed arity. *)
and primop_call ~arity primop kname ctx call =
  if List.length call.using_params <> arity then
    Error.raise (InvalidCallUsage
      (Printf.sprintf "%s requires %d input(s) and a return variable"
         kname arity))
  else
    match call.returning with
    | None ->
        Error.raise (InvalidCallUsage
          (kname ^ " requires a RETURNING variable"))
    | Some result ->
        let arg_terms =
          List.map (Transform_expr.transform_operand ctx) call.using_params
        in
        (* Same LINKAGE auto-unwrap as FUNCTION dispatch (see
           [Transform_expr.OpFunctionCall]). All [primop_call]
           sites map to native UPLC builtins that expect Integer
           / ByteString — never Data. *)
        let pic_is_alphanumeric pic =
          String.contains pic 'X' || String.contains pic 'A'
        in
        let rec prepare ops raws acc body_fn = match ops, raws with
          | [], [] -> body_fn (List.rev acc)
          | op :: rest_ops, raw :: rest_raws ->
              let is_linkage = match op with
                | Cabol_common.Ast.OpIdentifier id ->
                    Field_resolver.find_field_hierarchical
                      ctx.linkage_records ctx.linkage_param_names id <> None
                | Cabol_common.Ast.OpQualified (field, record) ->
                    Field_resolver.resolve_qualified_field
                      ctx.linkage_records ctx.linkage_param_names
                      field [record] <> None
                | Cabol_common.Ast.OpQualifiedMulti (field, records) ->
                    (* G3.5: multi-level LINKAGE args unwrap like the
                       single-qualifier forms (shared resolution). *)
                    Field_resolver.resolve_qualified_field
                      ctx.linkage_records ctx.linkage_param_names
                      field records <> None
                | _ -> false
              in
              if not is_linkage then
                (match raw with
                 | TVar _ -> prepare rest_ops rest_raws (raw :: acc) body_fn
                 | _ ->
                     let v = fresh_var "cargs" in
                     TLet (v, raw,
                       prepare rest_ops rest_raws (TVar v :: acc) body_fn))
              else
                (* E2: CALL USING arg PIC dispatch through the shared
                   resolution (qualified LINKAGE args unwrap by their
                   own declaration). *)
                let bs = match op with
                  | Cabol_common.Ast.OpIdentifier _ as o ->
                      (match Transform_expr.cbl77_dispatch_pic ctx o with
                       | Some pic -> pic_is_alphanumeric pic
                       | None -> false)
                  | Cabol_common.Ast.OpQualified _ as o ->
                      (match Transform_expr.cbl77_dispatch_pic ctx o with
                       | Some pic -> pic_is_alphanumeric pic
                       | None -> false)
                  | Cabol_common.Ast.OpQualifiedMulti _ as o ->
                      (match Transform_expr.cbl77_dispatch_pic ctx o with
                       | Some pic -> pic_is_alphanumeric pic
                       | None -> false)
                  | _ -> false
                in
                let unwrap_primop = if bs then PUnBData else PUnIData in
                let v = fresh_var "carg_uw" in
                bind_primop unwrap_primop [raw] v
                  (prepare rest_ops rest_raws (TVar v :: acc) body_fn)
          | _ -> body_fn (List.rev acc)
        in
        prepare call.using_params arg_terms [] (fun unwrapped ->
          let k = fresh_cont (kname ^ "_cont") in
          let r = fresh_var (kname ^ "_result") in
          (* Lane 86 r33 (ADDENDUM 17(1) completion): a V-scaled
             RETURNING variable stores the builtin integer at its own
             scale (truncate toward zero, absolute value into unsigned
             receivers — COBOL MOVE rules); integer receivers keep the
             historical bind byte-for-byte. Non-integer builtin
             results into a V receiver fault at the conversion, as
             they faulted downstream before. *)
          let result_slots_tens =
            match Transform_expr.lane86_receiver_rounding ctx result with
            | None -> (0, 0)
            | Some (s, u) -> (s, u)
          in
          let result_unsigned =
            match size_bound_of_dest ctx result with
            | Some b -> not b.size_signed
            | None -> false
          in
          let store_result =
            match result_slots_tens with
            | (0, 0) -> TLet (result, TVar r, mk_value VUnit)
            | (slots, tens) ->
                let rv = fresh_var "cret" in
                Transform_expr.lane86_convert_scale ~abs:result_unsigned
                  (TVar r) 0 slots tens rv (fun v ->
                    TLet (result, TVar v, mk_value VUnit))
          in
          TLetCont (k, [r],
            (let t = store_result in
             (* Lane 69 r10 (R9-B3): CALL RETURNING binds under its
                own installation. *)
             Transform_expr.tag_plain_write_binder ctx ~target:0 result
               t;
             t),
            TPrimApp (primop, unwrapped, k)))

and unary_primop primop kname  = primop_call ~arity:1 primop kname
and binary_primop primop kname = primop_call ~arity:2 primop kname
and ternary_primop primop kname = primop_call ~arity:3 primop kname

(** [value-of-output-asset N policy name] — walks
    [txInfo.outputs[N].value] and returns the [(policy, name)]
    amount, or 0 when absent. N is a compile-time integer literal.
    The lookup helper lives in [Transform_v3_helpers] so the
    parallel FUNCTION surface in [transform_expr.ml] can share it. *)
and value_of_output_asset ctx call =
  match call.using_params, call.returning with
  | [n_op; policy_op; name_op], Some result ->
      let n = match n_op with
        | Cabol_common.Ast.OpInteger n -> n
        | _ ->
            Error.raise (InvalidCallUsage
              "value-of-output-asset N must be an integer literal")
      in
      let lookup =
        if is_empty_literal_operand policy_op
           && is_empty_literal_operand name_op then
          Transform_v3_helpers.output_lovelace_value_at_index_lookup ctx n
        else
          let policy_data_term =
            Transform_expr.lift_operand_to_data ctx policy_op
          in
          let name_data_term =
            Transform_expr.lift_operand_to_data ctx name_op
          in
          Transform_v3_helpers.output_asset_value_at_index_lookup ctx n
            ~policy_data_term ~name_data_term
      in
      let t =
        lane86_align_call_result ctx result
          lookup
      in
      (* Lane 69 r10 (R9-B3): CALL RETURNING binds under its own
         installation. *)
      Transform_expr.tag_plain_write_binder ctx ~target:0 result t;
      t
  | _ ->
      Error.raise (InvalidCallUsage
        "value-of-output-asset requires (N : Integer, policy, name) \
         and a RETURNING variable")

(** [value-of-input-asset N policy name] mirrors
    [value-of-output-asset] over [txInfo.inputs[N].resolved.value]. *)
and value_of_input_asset ctx call =
  match call.using_params, call.returning with
  | [n_op; policy_op; name_op], Some result ->
      let n =
        match n_op with
        | Cabol_common.Ast.OpInteger n -> n
        | _ ->
            Error.raise (InvalidCallUsage
              "value-of-input-asset N must be an integer literal")
      in
      let lookup =
        if is_empty_literal_operand policy_op
           && is_empty_literal_operand name_op then
          Transform_v3_helpers.input_lovelace_value_at_index_lookup ctx n
        else
          let policy_data_term =
            Transform_expr.lift_operand_to_data ctx policy_op
          in
          let name_data_term =
            Transform_expr.lift_operand_to_data ctx name_op
          in
          Transform_v3_helpers.input_asset_value_at_index_lookup ctx n
            ~policy_data_term ~name_data_term
      in
      let t =
        lane86_align_call_result ctx result
          lookup
      in
      (* Lane 69 r10 (R9-B3): CALL RETURNING binds under its own
         installation. *)
      Transform_expr.tag_plain_write_binder ctx ~target:0 result t;
      t
  | _ ->
      Error.raise (InvalidCallUsage
        "value-of-input-asset requires (N : Integer, policy, name) \
         and a RETURNING variable")

(** [value-of-reference-input-asset N policy name] mirrors
    [value-of-input-asset] over [txInfo.referenceInputs[N].resolved.value]
    (Wave 3e-1, CAP-09/CU-028 beacon). *)
and value_of_reference_input_asset ctx call =
  match call.using_params, call.returning with
  | [n_op; policy_op; name_op], Some result ->
      let n = match n_op with
        | Cabol_common.Ast.OpInteger n -> n
        | _ ->
            Error.raise (InvalidCallUsage
              "value-of-reference-input-asset N must be an integer literal")
      in
      let lookup =
        if is_empty_literal_operand policy_op
           && is_empty_literal_operand name_op then
          Transform_v3_helpers.reference_input_lovelace_value_at_index_lookup ctx n
        else
          let policy_data_term =
            Transform_expr.lift_operand_to_data ctx policy_op
          in
          let name_data_term =
            Transform_expr.lift_operand_to_data ctx name_op
          in
          Transform_v3_helpers.reference_input_asset_value_at_index_lookup ctx n
            ~policy_data_term ~name_data_term
      in
      let t =
        lane86_align_call_result ctx result
          lookup
      in
      (* Lane 69 r10 (R9-B3): CALL RETURNING binds under its own
         installation. *)
      Transform_expr.tag_plain_write_binder ctx ~target:0 result t;
      t
  | _ ->
      Error.raise (InvalidCallUsage
        "value-of-reference-input-asset requires (N : Integer, policy, name) and a RETURNING variable")

(** [value-of-mint-asset policy name] — looks up [(policy, name)]
    in [txInfo.mint]. Returns the integer mint quantity (negative
    for burns) or 0 when absent. Useful in minting validators to
    verify the exact mint amount before authorising. *)
and value_of_mint_asset ctx call =
  match call.using_params, call.returning with
  | [policy_op; name_op], Some result ->
      (* CBL-88 widths ride the central CALL gate
         ([check_cbl88_call_operands]); the builder stays a pure
         lowering. *)
      let policy_data_term = Transform_expr.lift_operand_to_data ctx policy_op in
      let name_data_term   = Transform_expr.lift_operand_to_data ctx name_op in
      lane86_align_call_result ctx result
        (Transform_v3_helpers.mint_asset_value_lookup ctx
          ~policy_data_term ~name_data_term)
  | _ ->
      Error.raise (InvalidCallUsage
        "value-of-mint-asset requires (policy, name) and a \
         RETURNING variable")

(** Lane 86 r34 (review r33 B3), r35 (review r34 B3'): store a
    ledger integer lookup into its RETURNING variable at the
    receiver's own decimal scale (truncate toward zero, absolute
    value into unsigned receivers — COBOL MOVE rules); integer
    receivers keep the historical bind byte-for-byte, so only
    V-scaled receivers change shape. Mirrors the r33 [primop_call]
    alignment for builtin integers. Every integer CALL RETURNING
    bind in this catalogue routes through this helper; Data,
    bytestring, boolean-dispatch and polymorphic builtins keep their
    historical stores. *)
and lane86_align_call_result ctx result raw_term =
  let result_slots_tens =
    match Transform_expr.lane86_receiver_rounding ctx result with
    | None -> (0, 0)
    | Some (s, u) -> (s, u)
  in
  let result_unsigned =
    match size_bound_of_dest ctx result with
    | Some b -> not b.size_signed
    | None -> false
  in
  match result_slots_tens with
  | (0, 0) -> TLet (result, raw_term, mk_value VUnit)
  | (slots, tens) ->
      let rv = fresh_var "cret" in
      Transform_expr.lane86_convert_scale ~abs:result_unsigned raw_term
        0 slots tens rv (fun v -> TLet (result, TVar v, mk_value VUnit))

(** [tx-valid-from] / [tx-valid-to] — return the tx validity
    range's lower / upper Finite bound as an integer. Take no
    USING params; bind the integer to RETURNING (at the receiver's
    scale — lane 86 r34). Errors at
    runtime if the bound is NegInf / PosInf (caller should
    enforce Finite bounds at the wallet layer). *)
and tx_valid_from ctx call =
  match call.using_params, call.returning with
  | [], Some result ->
      lane86_align_call_result ctx result
        (Transform_v3_helpers.valid_from_lookup ctx)
  | _ ->
      Error.raise (InvalidCallUsage
        "tx-valid-from takes no USING params and requires a \
         RETURNING variable")

and tx_valid_to ctx call =
  match call.using_params, call.returning with
  | [], Some result ->
      lane86_align_call_result ctx result
        (Transform_v3_helpers.valid_to_lookup ctx)
  | _ ->
      Error.raise (InvalidCallUsage
        "tx-valid-to takes no USING params and requires a \
         RETURNING variable")

(** [validate-time-at-or-before bound] — the inclusive upper-bound
    fence (T-C gap-closure 2026-10-03, WO-T-C). Accepts iff the tx
    validity range's effective inclusive upper endpoint is <= the
    bound; a non-finite (NegInf / PosInf) upper bound fails closed
    (TError at the statement location). Lowered by
    [Transform_validate.validate_time_at_or_before_fence]; the parser
    desugars [VALIDATE TIME-RANGE IS AT OR BEFORE <operand>] into this
    registry entry because the shared [validate_type] ADT is outside
    the lane ACL. Exactly one USING param, no RETURNING. *)
and validate_time_at_or_before ctx call =
  match call.using_params, call.returning with
  | [ bound_op ], None ->
      Transform_validate.validate_time_at_or_before_fence ctx bound_op
  | _ ->
      (* V-C convention for post-2026-10 registry probes: malformed use
         refuses with a typed Located diagnostic carrying the CALL
         statement's exact file:line:col. *)
      Error.raise_located !Utils.current_stmt_loc
        "validate-time-at-or-before takes exactly one USING bound \
         (POSIX ms) and no RETURNING variable"

(** [validate-time-at-or-after bound] — the inclusive lower-bound
    fence (QR gap-closure 2026-10-03, WO-QR-cabol route landing).
    Accepts iff the tx validity range's effective inclusive lower
    endpoint is >= the bound; a non-finite (NegInf / PosInf) lower
    bound fails closed (TError at the statement location). Lowered by
    [Transform_validate.validate_time_at_or_after_fence]; the parser
    desugars the locked qualified spelling `VALIDATE TIME-RANGE [OF
    TX-INFO [OF SCRIPT-CONTEXT]] IS AT OR AFTER <operand>` into this
    registry entry because the shared [validate_type] ADT is outside
    the lane ACL — the exact pattern lane T-C used for the inclusive
    upper-bound mirror. The direct CALL spelling stays available as a
    documented builtin. Exactly one USING param, no RETURNING. *)
and validate_time_at_or_after ctx call =
  match call.using_params, call.returning with
  | [ bound_op ], None ->
      Transform_validate.validate_time_at_or_after_fence ctx bound_op
  | _ ->
      Error.raise_located !Utils.current_stmt_loc
        "validate-time-at-or-after takes exactly one USING bound \
         (POSIX ms) and no RETURNING variable"

(** [value-spent-of-asset policy name] — folds over
    [txInfo.inputs], summing [(policy, name)] amount across every
    spent input's resolved value. Returns the total. Used to gate
    validators on "an authority NFT must be spent", e.g. oracles
    that publish on-chain values gated by NFT ownership. *)
and value_spent_of_asset ctx call =
  match call.using_params, call.returning with
  | [policy_op; name_op], Some result ->
      let policy_data_term = Transform_expr.lift_operand_to_data ctx policy_op in
      let name_data_term   = Transform_expr.lift_operand_to_data ctx name_op in
      lane86_align_call_result ctx result
        (Transform_v3_helpers.value_spent_of_asset_lookup ctx
          ~policy_data_term ~name_data_term)
  | _ ->
      Error.raise (InvalidCallUsage
        "value-spent-of-asset requires (policy, name) and a \
         RETURNING variable")

(** [value-paid-to-pubkey pkh policy name] — folds over
    [txInfo.outputs], summing [(policy, name)] amount across every
    entry whose address has a [PubKeyCredential] matching [pkh].
    Returns the total. Used by order-book validators to enforce
    "owner gets at least MIN-WANT of the WANT asset" without
    requiring the matcher to know which output index pays the
    owner. *)
and value_paid_to_pubkey ctx call =
  match call.using_params, call.returning with
  | [pkh_op; policy_op; name_op], Some result ->
      let pkh_data_term    = Transform_expr.lift_operand_to_data ctx pkh_op in
      let policy_data_term = Transform_expr.lift_operand_to_data ctx policy_op in
      let name_data_term   = Transform_expr.lift_operand_to_data ctx name_op in
      lane86_align_call_result ctx result
        (Transform_v3_helpers.value_paid_to_pubkey_lookup ctx
          ~pkh_data_term ~policy_data_term ~name_data_term)
  | _ ->
      Error.raise (InvalidCallUsage
        "value-paid-to-pubkey requires (pkh, policy, name) and \
         a RETURNING variable")

(** [value-geq payee expecting] — 1 iff the paid value covers the datum
    Value (Wave 3e-1, CAP-07/CU-139). [payee] is the pubkey-hash Data;
    [expecting] the datum Value Data. Per (policy, name, qty) entry,
    the outputs paid to [payee] must hold at least qty. *)
and value_geq ctx call =
  match call.using_params, call.returning with
  | [payee_op; expecting_op], Some result ->
      let payee_data_term =
        Transform_expr.lift_operand_to_data ctx payee_op
      in
      let expecting_data_term =
        Transform_expr.lift_operand_to_data ctx expecting_op
      in
      lane86_align_call_result ctx result
        (Transform_v3_helpers.value_geq_lookup ctx
          ~payee_data_term ~expecting_data_term)
  | _ ->
      Error.raise (InvalidCallUsage
        "value-geq requires (payee, expecting-value) and a RETURNING \
         variable")

(** [value-entry-count value] — Wave 3e-1 (CU-130 pValueLength): the
    total number of (policy, token) entries of a Value Data (sum of the
    inner token-map lengths over every policy). [value] is the Value
    Data (for example a TxOut value read with data-constr-field-data);
    a non-Map operand faults (fail-closed). *)
and value_entry_count ctx call =
  match call.using_params, call.returning with
  | [value_op], Some result ->
      let value_term = Transform_expr.lift_operand_to_data ctx value_op in
      lane86_align_call_result ctx result
        (Transform_v3_helpers.value_entry_count_lookup
           ~value_data_term:value_term)
  | _ ->
      Error.raise (InvalidCallUsage
        "value-entry-count requires (value) and a RETURNING variable")

(** [count-tx-inputs-at-script script-hash-id] — folds over
    [txInfo.inputs] counting entries whose payment credential is a
    [ScriptCredential] matching the supplied hash. Returns the
    integer count. Used by batched validators (Phase 3 v3 pool) to
    enforce "this tx must match at least N orders" / fee
    calculations / multi-input acceptance gates. *)
and count_tx_inputs_at_script ctx call =
  match call.using_params, call.returning with
  | [hash_op], Some result ->
      let hash_data_term = Transform_expr.lift_operand_to_data ctx hash_op in
      lane86_align_call_result ctx result
        (Transform_v3_helpers.count_inputs_at_script_lookup ctx ~hash_data_term)
  | _ ->
      Error.raise (InvalidCallUsage
        "count-tx-inputs-at-script requires (script-hash) and a \
         RETURNING variable")

(** [count-tx-reference-inputs] — R4RI (2026-10-13): folds over
    [txInfo.reference_inputs] (field 1) counting EVERY entry —
    reference inputs are read, not spent, so no credential filter
    applies. RETURNING var binds the integer count; a declared
    [FIELD-INDEX REFERENCE-INPUTS OCCURS n] LINKAGE bound makes the
    scan bounded (the count cannot exceed the declared bound); without
    a declaration the walk is the complete fix-point traversal (no
    numeric cap). Pairs with [count-tx-reference-inputs-at-script] for
    the presence-before-amount convention and with
    [sum-reference-input-value-of-asset] (the fold half of the class)
    and [read-reference-input-datum-field-*] (the read half). *)
and count_tx_reference_inputs ctx call =
  match call.using_params, call.returning with
  | [], Some result ->
      lane86_align_call_result ctx result
        (Transform_v3_helpers.count_reference_inputs_lookup ctx)
  | _ ->
      Error.raise_located !Utils.current_stmt_loc
        "count-tx-reference-inputs takes no USING params and requires \
         a RETURNING variable"

(** [count-tx-reference-inputs-at-script script-hash] — R4RI
    (2026-10-13): counts the reference inputs whose resolved output's
    payment credential is a [ScriptCredential] (Constr 1) whose hash
    equals [script-hash]. Pubkey-credentialed reference inputs never
    match (typed credential equality). Same walker template and
    declared-bound discipline as [count-tx-inputs-at-script], over
    field 1. *)
and count_tx_reference_inputs_at_script ctx call =
  match call.using_params, call.returning with
  | [hash_op], Some result ->
      let hash_data_term = Transform_expr.lift_operand_to_data ctx hash_op in
      lane86_align_call_result ctx result
        (Transform_v3_helpers.count_reference_inputs_at_script_lookup ctx
          ~hash_data_term)
  | _ ->
      Error.raise_located !Utils.current_stmt_loc
        "count-tx-reference-inputs-at-script requires (script-hash) \
         and a RETURNING variable"

(** [count-tx-inputs-at-own-address] — RETURNING var binds the number
    of inputs at the resolved own address (Wave 3e-1, CAP-06/CAP-08,
    CU-094/CU-234). Spending-purpose only: other purposes bind no
    spending outref, so the wrapper rejects them at compile time. *)
and count_tx_inputs_at_own_address ctx call =
  (match lowering_purpose ctx with
  | Spending -> ()
  | other ->
      Error.raise_located !Utils.current_stmt_loc
        (Printf.sprintf
           "count-tx-inputs-at-own-address requires SCRIPT-PURPOSE. \
            SPENDING. (the own address resolves from the spent input); \
            %s ScriptInfo carries no spending outref"
           (ic_purpose_spelling other)));
  match call.using_params, call.returning with
  | [], Some result ->
      lane86_align_call_result ctx result
        (Transform_v3_helpers.count_inputs_at_own_address_lookup ctx)
  | _ ->
      Error.raise_located !Utils.current_stmt_loc
        "count-tx-inputs-at-own-address takes no USING params and \
         requires a RETURNING variable"

(** [read-input-datum-field-int script-hash field-index] —
    finds the first spending input at [script-hash], asserts
    its resolved.datum is an inline OutputDatum, and returns
    field [field-index] of the inner Data Constr as an
    integer (PUnIData). [field-index] is a compile-time
    integer literal so the field-access chain inlines.

    Used by Phase 5 v5 treasury_withdrawal to read e.g.
    PROP-STATE from a coupled proposal spending input. *)
and read_input_datum_field_int ctx call =
  match call.using_params, call.returning with
  | [hash_op; idx_op], Some result ->
      let field_idx = match idx_op with
        | Cabol_common.Ast.OpInteger n -> n
        | _ ->
            Error.raise (InvalidCallUsage
              "read-input-datum-field-int field-index must be \
               an integer literal")
      in
      let hash_data_term = Transform_expr.lift_operand_to_data ctx hash_op in
      lane86_align_call_result ctx result
        (Transform_v3_helpers.read_input_datum_field_lookup ctx
          ~hash_data_term ~field_idx ~unwrap_op:(Some PUnIData))
  | _ ->
      Error.raise (InvalidCallUsage
        "read-input-datum-field-int requires (script-hash, \
         field-index) and a RETURNING variable")

(** [read-input-datum-field-bytes script-hash field-index] —
    same shape as the int variant but unwraps via PUnBData. *)
and read_input_datum_field_bytes ctx call =
  match call.using_params, call.returning with
  | [hash_op; idx_op], Some result ->
      let field_idx = match idx_op with
        | Cabol_common.Ast.OpInteger n -> n
        | _ ->
            Error.raise (InvalidCallUsage
              "read-input-datum-field-bytes field-index must be \
               an integer literal")
      in
      let hash_data_term = Transform_expr.lift_operand_to_data ctx hash_op in
      TLet (result,
        Transform_v3_helpers.read_input_datum_field_lookup ctx
          ~hash_data_term ~field_idx ~unwrap_op:(Some PUnBData),
        mk_value VUnit)
  | _ ->
      Error.raise (InvalidCallUsage
        "read-input-datum-field-bytes requires (script-hash, \
         field-index) and a RETURNING variable")

(** [read-input-datum-field-data script-hash field-index] —
    same shape as the int/bytes variants but returns the raw Data
    field. The RETURNING variable is registered as Data-bound so
    downstream Data-consuming CALLs do not re-wrap it. *)
and read_input_datum_field_data ctx call =
  match call.using_params, call.returning with
  | [hash_op; idx_op], Some result ->
      let field_idx = match idx_op with
        | Cabol_common.Ast.OpInteger n -> n
        | _ ->
            Error.raise (InvalidCallUsage
              "read-input-datum-field-data field-index must be \
               an integer literal")
      in
      Utils.mark_data_bound result;
      let hash_data_term = Transform_expr.lift_operand_to_data ctx hash_op in
      TLet (result,
        Transform_v3_helpers.read_input_datum_field_lookup ctx
          ~hash_data_term ~field_idx ~unwrap_op:None,
        mk_value VUnit)
  | _ ->
      Error.raise (InvalidCallUsage
        "read-input-datum-field-data requires (script-hash, \
         field-index) and a RETURNING variable")

(** [data-constr-tag data-var] — projects the Constr tag of a Data
    Constr value as a raw integer. The argument is typically a
    preamble-bound Data name like CURRENT-PROPOSAL,
    CURRENT-CERTIFICATE, CURRENT-STAKE-CRED, or CURRENT-VOTER, or
    a Data field of a LINKAGE record. Codegen emits
    PFstPair (PUnConstrData data). *)
and data_constr_tag ctx call =
  match call.using_params, call.returning with
  | [data_op], Some result ->
      let data_term = Transform_expr.lift_operand_to_data ctx data_op in
      let pair_var = fresh_var "dct_pair" in
      let tag_var  = fresh_var "dct_tag"  in
      bind_primop PUnConstrData [data_term] pair_var (
        bind_primop PFstPair [TVar pair_var] tag_var (
          lane86_align_call_result ctx result (TVar tag_var)))
  | _ ->
      Error.raise (InvalidCallUsage
        "data-constr-tag requires (data-var) and a RETURNING \
         integer variable")

(** Walk N TailLists into a Data list and project HEAD into a
    raw unwrapped value via [unwrap_op] (PUnIData / PUnBData).
    Lane 86 r35 (review r34 B3'): the int projection aligns at the
    receiver's scale ([align_result]); the bytes projection keeps the
    historical raw store. *)
and data_constr_field_walker ~unwrap_op ~kind_label ~align_result ctx call =
  match call.using_params, call.returning with
  | [data_op; idx_op], Some result ->
      let field_idx = match idx_op with
        | Cabol_common.Ast.OpInteger n -> n
        | _ ->
            Error.raise (InvalidCallUsage
              (Printf.sprintf
                "data-constr-field-%s field-index must be an \
                 integer literal" kind_label))
      in
      if field_idx < 0 then
        Error.raise (InvalidCallUsage
          (Printf.sprintf
            "data-constr-field-%s field-index must be \
             non-negative" kind_label));
      let data_term = Transform_expr.lift_operand_to_data ctx data_op in
      let pair_var   = fresh_var "dcf_pair"  in
      let fields_var = fresh_var "dcf_flds"  in
      let rec walk current_var n =
        if n = 0 then
          let head_var   = fresh_var "dcf_head"   in
          let unwrap_var = fresh_var "dcf_unwrap" in
          bind_primop PHeadList [TVar current_var] head_var (
            bind_primop unwrap_op [TVar head_var] unwrap_var (
              if align_result then
                lane86_align_call_result ctx result (TVar unwrap_var)
              else
                TLet (result, TVar unwrap_var, mk_value VUnit)))
        else
          let tail_var = fresh_var "dcf_tail" in
          bind_primop PTailList [TVar current_var] tail_var (
            walk tail_var (n - 1))
      in
      bind_primop PUnConstrData [data_term] pair_var (
        bind_primop PSndPair [TVar pair_var] fields_var (
          walk fields_var field_idx))
  | _ ->
      Error.raise (InvalidCallUsage
        (Printf.sprintf
          "data-constr-field-%s requires (data-var, field-index) \
           and a RETURNING variable" kind_label))

(** [data-constr-field-int data-var field-index] — projects the
    Nth field of a Data Constr value as a raw integer. Assumes the
    field is a Data Integer; runtime errors otherwise. *)
and data_constr_field_int ctx call =
  data_constr_field_walker ~unwrap_op:PUnIData ~kind_label:"int"
    ~align_result:true ctx call

(** [data-constr-field-bytes data-var field-index] — projects the
    Nth field of a Data Constr value as a raw bytestring. Assumes
    the field is a Data Bytestring; runtime errors otherwise. *)
and data_constr_field_bytes ctx call =
  data_constr_field_walker ~unwrap_op:PUnBData ~kind_label:"bytes"
    ~align_result:false ctx call

(** [data-constr-field-data data-var field-index] — projects the
    Nth field of a Data Constr value as a raw Data value (no
    unwrap). Used to drill into nested Constrs: extract the
    GovAction from inside a ProposalProcedure, the Credential from
    inside a Voter, etc. The returning variable is registered as a
    Data-bound name so subsequent uses (as USING arg to another
    data-constr-* CALL or in PEqualsData comparison) skip the
    re-lift in [Transform_expr.lift_operand_to_data]. *)
and data_constr_field_data ctx call =
  match call.using_params, call.returning with
  | [data_op; idx_op], Some result ->
      let field_idx = match idx_op with
        | Cabol_common.Ast.OpInteger n -> n
        | _ ->
            Error.raise (InvalidCallUsage
              "data-constr-field-data field-index must be an \
               integer literal")
      in
      if field_idx < 0 then
        Error.raise (InvalidCallUsage
          "data-constr-field-data field-index must be \
           non-negative");
      Utils.mark_data_bound result;
      let data_term = Transform_expr.lift_operand_to_data ctx data_op in
      let pair_var   = fresh_var "dcfd_pair"  in
      let fields_var = fresh_var "dcfd_flds"  in
      let rec walk current_var n =
        if n = 0 then
          let head_var = fresh_var "dcfd_head" in
          bind_primop PHeadList [TVar current_var] head_var (
            TLet (result, TVar head_var, mk_value VUnit))
        else
          let tail_var = fresh_var "dcfd_tail" in
          bind_primop PTailList [TVar current_var] tail_var (
            walk tail_var (n - 1))
      in
      bind_primop PUnConstrData [data_term] pair_var (
        bind_primop PSndPair [TVar pair_var] fields_var (
          walk fields_var field_idx))
  | _ ->
      Error.raise (InvalidCallUsage
        "data-constr-field-data requires (data-var, field-index) \
         and a RETURNING variable")

(** [data-equals left right] — compare two operands as raw Plutus
    Data and return 1 for equality, 0 otherwise. *)
and data_equals ctx call =
  match call.using_params, call.returning with
  | [left_op; right_op], Some result ->
      (* CBL-62: data-equals takes ANY Data value at both positions —
         a whole table is one legal value there (same classification
         as FUNCTION EQ-DATA). *)
      let whole = Some (Transform_expr.Data_any "data-equals") in
      let left_term =
        Transform_expr.lift_operand_to_data ~whole ctx left_op
      in
      let right_term =
        Transform_expr.lift_operand_to_data ~whole ctx right_op
      in
      let k = fresh_cont "deq" in
      let eq_var = fresh_var "deq_result" in
      lane86_align_call_result ctx result
        (TLetCont (k, [eq_var],
          TIf (TVar eq_var, mk_value (VInt 1), mk_value (VInt 0)),
          TPrimApp (PEqualsData, [left_term; right_term], k)))
  | _ ->
      Error.raise (InvalidCallUsage
        "data-equals requires (left, right) and a RETURNING variable")

(* R4-MO census class (map operations, 2026-10-13): keyed datum-map
   operations over Plutus Map Data, riding the landed MAP-OF type
   discipline (the same [map_fields] table the PERFORM VARYING K,V
   iteration resolves) and the shared [bind_pair_lookup] walk the
   value probes own. Read-only: Data maps are immutable values, so
   the family ships lookup / membership / size and strict raw-Data
   unwraps — map construction, update, and keys-list projection
   stay recorded residuals (iteration is the keys carrier).

   Malformed use refuses with a typed Located diagnostic carrying
   the CALL statement's exact file:line:col (the V-C convention).
   A non-map Data or a strict miss fails the transaction at runtime
   (fail-closed), matching the KeyError strictness the corpus
   records for dict subscripts (CU-104/CU-115). *)

(** Resolve a USING map operand's MAP-OF declaration, if the
    operand names a declared map item (plain or qualified) — through
    the shared resolution (lane 40 P3), so a qualified operand unwraps
    at its own declaration's MAP-OF type. *)
and resolve_map_decl ctx op = Transform_expr.map_decl_of_operand ctx op

(** [map-value-of-key map key] — read the FIRST entry whose key
    Data equals [key] (PEqualsData; ledger-canonical serializers
    emit unique keys, so first == only — the Map.lookup law).
    The value unwraps at the declared MAP-OF value type
    (INTEGER -> raw int via UnIData, BYTESTRING -> raw bytestring
    via UnBData, DATA -> raw Data registered data-bound); an
    undeclared map operand yields raw Data. A missing key or a
    non-map operand fails the transaction (strict KeyError
    reading; use map-contains-key for the checked probe). *)
and map_value_of_key ctx call =
  match call.using_params, call.returning with
  | [map_op; key_op], Some result ->
      let map_decl = resolve_map_decl ctx map_op in
      let map_term = Transform_expr.lift_operand_to_data ctx map_op in
      let key_term = Transform_expr.lift_operand_to_data ctx key_op in
      let entries = fresh_var "mov_entries" in
      let raw_value = fresh_var "mov_raw" in
      (* The walker's VALUE is the unwrapped entry value: the found
         body binds [result] and returns it as the term's value (the
         enclosing TLet then re-binds the same RETURNING variable). *)
      let found_body =
        match map_decl with
        | Some { value_type = MapInteger; _ } ->
            bind_primop PUnIData [TVar raw_value] result (TVar result)
        | Some { value_type = MapBytestring; _ } ->
            bind_primop PUnBData [TVar raw_value] result (TVar result)
        | _ ->
            Utils.mark_data_bound result;
            TVar raw_value
      in
      (* Lane 86 r35 (review r34 B3'): INTEGER-typed map values
         align at the receiver's scale; bytestring/data values keep
         the historical raw store. *)
      (match map_decl with
      | Some { value_type = MapInteger; _ } ->
          lane86_align_call_result ctx result
            (bind_primop PUnMapData [map_term] entries
              (Transform_v3_helpers.bind_pair_lookup
                entries key_term raw_value found_body
                (TError "map-value-of-key: key not found in map")))
      | _ ->
          TLet (result,
            bind_primop PUnMapData [map_term] entries
              (Transform_v3_helpers.bind_pair_lookup
                entries key_term raw_value found_body
                (TError "map-value-of-key: key not found in map")),
            mk_value VUnit))
  | _ ->
      Error.raise_located !Utils.current_stmt_loc
        "map-value-of-key requires (map, key) and a RETURNING variable"

(** [map-contains-key map key] — total membership predicate:
    1 when some entry's key Data equals [key], 0 otherwise. The
    checked form of the family (absence is an answer, not a
    failure). *)
and map_contains_key ctx call =
  match call.using_params, call.returning with
  | [map_op; key_op], Some result ->
      let map_term = Transform_expr.lift_operand_to_data ctx map_op in
      let key_term = Transform_expr.lift_operand_to_data ctx key_op in
      let entries = fresh_var "mck_entries" in
      let raw_value = fresh_var "mck_value" in
      lane86_align_call_result ctx result
        (bind_primop PUnMapData [map_term] entries
          (Transform_v3_helpers.bind_pair_lookup
            entries key_term raw_value
            (mk_value (VInt 1))
            (mk_value (VInt 0))))
  | _ ->
      Error.raise_located !Utils.current_stmt_loc
        "map-contains-key requires (map, key) and a RETURNING variable"

(** [map-entry-count map] — the number of entries of a Plutus Map
    (0 on an empty map). The size probe: len(mint[policy]) is
    spelled as map-value-of-key into the inner map followed by
    map-entry-count. A non-map operand fails the transaction
    (fail-closed). *)
and map_entry_count ctx call =
  match call.using_params, call.returning with
  | [map_op], Some result ->
      let map_term = Transform_expr.lift_operand_to_data ctx map_op in
      let entries = fresh_var "mec_entries" in
      bind_primop PUnMapData [map_term] entries
        (match Transform_expr.lane86_receiver_rounding ctx result with
        | Some (slots, tens) when slots <> 0 || tens <> 0 ->
            let raw = fresh_var "mec_raw" in
            bind_primop PListLength [TVar entries] raw
              (lane86_align_call_result ctx result (TVar raw))
        | _ ->
            bind_primop PListLength [TVar entries] result (mk_value VUnit))
  | _ ->
      Error.raise_located !Utils.current_stmt_loc
        "map-entry-count requires (map) and a RETURNING variable"

(** [data-as-integer data] — strict UnIData of a raw Data operand:
    the integer payload of a Data I value. A non-integer operand
    fails the transaction (fail-closed); pairs with
    map-value-of-key on undeclared maps whose values are
    integers. *)
and data_as_integer ctx call =
  match call.using_params, call.returning with
  | [data_op], Some result ->
      let data_term = Transform_expr.lift_operand_to_data ctx data_op in
      (* Lane 86 r35 (review r34 B3'): V-scaled receivers align;
         integer receivers keep the historical direct bind. *)
      (match Transform_expr.lane86_receiver_rounding ctx result with
      | Some (slots, tens) when slots <> 0 || tens <> 0 ->
          let raw = fresh_var "dai_raw" in
          bind_primop PUnIData [data_term] raw
            (lane86_align_call_result ctx result (TVar raw))
      | _ ->
          bind_primop PUnIData [data_term] result (mk_value VUnit))
  | _ ->
      Error.raise_located !Utils.current_stmt_loc
        "data-as-integer requires (data) and a RETURNING variable"

(** [data-as-bytestring data] — strict UnBData of a raw Data
    operand: the bytestring payload of a Data B value. A
    non-bytestring operand fails the transaction (fail-closed). *)
and data_as_bytestring ctx call =
  match call.using_params, call.returning with
  | [data_op], Some result ->
      let data_term = Transform_expr.lift_operand_to_data ctx data_op in
      bind_primop PUnBData [data_term] result (mk_value VUnit)
  | _ ->
      Error.raise_located !Utils.current_stmt_loc
        "data-as-bytestring requires (data) and a RETURNING variable"

(** [count-signatures-in present-0 signer-0 ...] — count
    transaction signatories among a fixed list of candidate signers.

    The USING list is an even number of operands interpreted as
    [(present-flag, signer-pkh)] pairs. A present flag of 0 skips
    the pair. A present flag of 1 requires [signer-pkh] to appear
    in [txInfo.signatories] and increments the returned count; if
    the signer is absent the helper rejects, matching the existing
    hand-written [IF PRESENT-i = 1 / VALIDATE SIGNATURE / ADD 1]
    idiom rather than silently treating a false present claim as
    zero. *)
and count_signatures_in ctx call =
  let rec pairs_of_params = function
    | [] -> []
    | present :: signer :: rest -> (present, signer) :: pairs_of_params rest
    | _ ->
        Error.raise (InvalidCallUsage
          "count-signatures-in requires an even number of USING \
           operands: present-flag/signer pairs")
  in
  let operand_as_int_term op =
    let op_node =
      Cabol_common.Ast.{
        loc = dummy_loc;
        node = AEOperand op;
      }
    in
    let raw = fresh_var "sig_present" in
    TLet (raw, Transform_expr.transform_operand ctx op,
      Transform_expr.maybe_unwrap_int
        (Transform_expr.is_linkage_field_expr ctx op_node)
        raw
        (fun present_ref -> TVar present_ref))
  in
  match call.using_params, call.returning with
  | params, Some result when params <> [] ->
      let pairs =
        pairs_of_params params
        |> List.map (fun (present_op, signer_op) ->
             (operand_as_int_term present_op,
              Transform_expr.lift_operand_to_data ctx signer_op))
      in
      lane86_align_call_result ctx result
        (Transform_v3_helpers.count_signatures_in_lookup ctx pairs)
  | _, Some _ ->
      Error.raise (InvalidCallUsage
        "count-signatures-in requires at least one present/signer pair")
  | _ ->
      Error.raise (InvalidCallUsage
        "count-signatures-in requires present/signer pairs and a \
         RETURNING variable")

(** [count-tx-outputs-at-script script-hash] — folds over
    [txInfo.outputs] counting entries whose payment credential
    is a ScriptCredential matching [script-hash]. The symmetric
    counterpart of [count-tx-inputs-at-script]; lets validators
    enforce "exactly one continuing output" without hardcoding
    an output index. *)
and count_tx_outputs_at_script ctx call =
  match call.using_params, call.returning with
  | [hash_op], Some result ->
      let hash_data_term = Transform_expr.lift_operand_to_data ctx hash_op in
      lane86_align_call_result ctx result
        (Transform_v3_helpers.count_outputs_at_script_lookup ctx ~hash_data_term)
  | _ ->
      Error.raise (InvalidCallUsage
        "count-tx-outputs-at-script requires (script-hash) and a \
         RETURNING variable")

(** {2 I-C gap-closure own-script identity (WO-I-C, gap-closure-2026-10-03)}

    The running validator's own Plutus credential, always derived
    from the transaction context — never a literal, never a label
    hash (FAM-2 family law).  ScriptInfo carries the own credential
    only for Spending (via the spent input's payment credential),
    Minting (the currency symbol) and Rewarding (the ScriptInfo
    credential itself); the other purposes are compile-time rejects
    with located diagnostics. *)

and ic_purpose_spelling = function
  | Spending -> "SPENDING"
  | Minting -> "MINTING"
  | Certifying -> "CERTIFYING"
  | Rewarding -> "REWARDING"
  | Voting -> "VOTING"
  | Proposing -> "PROPOSING"

and ic_require_own_identity_purpose form_name ctx =
  let purpose = lowering_purpose ctx in
  match purpose with
  | Spending | Minting | Rewarding -> ()
  | Certifying | Voting | Proposing ->
      Error.raise_located !Utils.current_stmt_loc
        (Printf.sprintf
           "%s requires a purpose whose ScriptInfo carries the running \
            script's own credential (SPENDING, MINTING or REWARDING); \
            %s ScriptInfo carries no own credential"
           form_name (ic_purpose_spelling purpose))

(** [own-script-credential] — RETURNING var binds the running
    validator's own Credential Data (Constr 0 [B pkh] pubkey /
    Constr 1 [B script-hash] script credential).  The result is
    Data-typed: subsequent uses as CALL arguments are not re-wrapped. *)
and own_script_credential ctx call =
  match call.using_params, call.returning with
  | [], Some result ->
      ic_require_own_identity_purpose "own-script-credential" ctx;
      Utils.mark_data_bound result;
      Transform_v3_helpers.own_script_credential_lookup ctx result
        (mk_value VUnit)
  | _ ->
      Error.raise_located !Utils.current_stmt_loc
        "own-script-credential takes no USING params and requires a \
         RETURNING variable"

(** [own-script-hash] — RETURNING var binds the running validator's
    own script hash as a raw bytestring, so it compares against
    PIC X(n) datum fields with plain bytestring equality (same
    typed-value contract as read-*-datum-field-bytes).  Minting
    yields the currency symbol. *)
and own_script_hash ctx call =
  match call.using_params, call.returning with
  | [], Some result ->
      ic_require_own_identity_purpose "own-script-hash" ctx;
      Transform_v3_helpers.own_script_hash_bytes_lookup ctx result
        (mk_value VUnit)
  | _ ->
      Error.raise_located !Utils.current_stmt_loc
        "own-script-hash takes no USING params and requires a \
         RETURNING variable"

(** [script-credential-equals declared context] — 1 when the two
    Credential Data values are equal, 0 otherwise.  Equality is
    tag-sensitive and bytewise on the credential payload
    (UnBData + EqualsByteString); a malformed credential shape
    faults the UPLC machine — fail-closed.  This is the role-token
    shape: declared side from the datum, context side typically
    [own-script-credential]. *)
and script_credential_equals ctx call =
  match call.using_params, call.returning with
  | [declared_op; context_op], Some result ->
      let declared_term =
        Transform_expr.lift_operand_to_data ctx declared_op in
      let context_term =
        Transform_expr.lift_operand_to_data ctx context_op in
      lane86_align_call_result ctx result
        (Transform_v3_helpers.script_credentials_equal_lookup
          ~cred_a_term:declared_term ~cred_b_term:context_term)
  | _ ->
      Error.raise_located !Utils.current_stmt_loc
        "script-credential-equals requires (declared-credential, \
         context-credential) and a RETURNING variable"

(** [count-tx-outputs-at-own-script] — the own-identity party-keyed
    form of [count-tx-outputs-at-script]: counts outputs whose
    payment credential equals the running validator's own
    ScriptCredential.  No SELECT SCRIPT-HASH literal is involved. *)
and count_tx_outputs_at_own_script ctx call =
  match call.using_params, call.returning with
  | [], Some result ->
      ic_require_own_identity_purpose
        "count-tx-outputs-at-own-script" ctx;
      lane86_align_call_result ctx result
        (Transform_v3_helpers.own_script_hash_data_lookup ctx ~prefix:"ic_cto_"
          (fun hash_data_term ->
             Transform_v3_helpers.count_outputs_at_script_lookup ctx
               ~hash_data_term))
  | _ ->
      Error.raise_located !Utils.current_stmt_loc
        "count-tx-outputs-at-own-script takes no USING params and \
         requires a RETURNING variable"

(** [value-paid-to-own-script policy name] — the own-identity
    party-keyed form of [value-paid-to-pubkey]: aggregates the
    [(policy, name)] asset amount across every output paid to the
    running validator's own script credential. *)
and value_paid_to_own_script ctx call =
  match call.using_params, call.returning with
  | [policy_op; name_op], Some result ->
      ic_require_own_identity_purpose "value-paid-to-own-script" ctx;
      let policy_data_term =
        Transform_expr.lift_operand_to_data ctx policy_op in
      let name_data_term =
        Transform_expr.lift_operand_to_data ctx name_op in
      lane86_align_call_result ctx result
        (Transform_v3_helpers.own_script_hash_data_lookup ctx ~prefix:"ic_vpo_"
          (fun hash_data_term ->
             Transform_v3_helpers.sum_output_value_at_script_lookup ctx
               ~hash_data_term ~policy_data_term ~name_data_term))
  | _ ->
      Error.raise_located !Utils.current_stmt_loc
        "value-paid-to-own-script requires (policy, name) and a \
         RETURNING variable"

(** {2 XR gap-closure rewarding boundary (WO-XR-cabol, gap-closure-2026-10-03)}

    The REWARDING script purpose boundary.  [reward-credential] reads
    the stake credential the reward is paid to — the withdrawals-view
    identity half (RewardingScript = Constr 2 [Credential]; the V3
    preamble binds it as CURRENT-STAKE-CRED only after validating the
    tag and arity, so a REWARDING validator run against a non-rewarding
    ScriptInfo fails closed at the preamble before any policy runs).
    The other four forms are the withdrawals view ([txInfo.wdrl], TxInfo
    field 6, Map Credential -> Lovelace) as presence/count/quantity
    probes; they read txInfo and stay purpose-agnostic, exactly like
    the V-C output probes.  Identity is context-derived only (FAM-2):
    the rewarding boundary never fabricates the stake credential, and
    [reward-credential] under a non-REWARDING declared purpose is a
    compile-time located reject, not a substitution. *)

and xr_require_rewarding form_name ctx =
  match lowering_purpose ctx with
  | Rewarding -> ()
  | other ->
      Error.raise_located !Utils.current_stmt_loc
        (Printf.sprintf
           "%s requires SCRIPT-PURPOSE. REWARDING. (the stake credential \
            exists only in Rewarding ScriptInfo); %s ScriptInfo carries \
            no reward credential"
           form_name (ic_purpose_spelling other))

(** [reward-credential] — RETURNING var binds the stake credential
    being rewarded, as Credential Data (Constr 0 [B pkh] pubkey /
    Constr 1 [B script-hash]).  Data-bound, so it feeds
    [script-credential-equals] / [count-tx-withdrawals-at-credential]
    without re-wrapping. *)
and reward_credential ctx call =
  match call.using_params, call.returning with
  | [], Some result ->
      xr_require_rewarding "reward-credential" ctx;
      Utils.mark_data_bound result;
      Transform_v3_helpers.reward_credential_lookup result
        (mk_value VUnit)
  | _ ->
      Error.raise_located !Utils.current_stmt_loc
        "reward-credential takes no USING params and requires a \
         RETURNING variable"

(** [count-tx-withdrawals] — RETURNING var binds the number of
    withdrawal entries in the transaction (the presence probe:
    0 entries = no reward claimed by this transaction). *)
and count_tx_withdrawals ctx call =
  match call.using_params, call.returning with
  | [], Some result ->
      lane86_align_call_result ctx result
        (Transform_v3_helpers.count_withdrawals_lookup ctx)
  | _ ->
      Error.raise_located !Utils.current_stmt_loc
        "count-tx-withdrawals takes no USING params and requires a \
         RETURNING variable"

(** [count-tx-votes] — RETURNING var binds the number of voter entries
    in [txInfo.votes] (Wave 3e-1, CAP-05/CU-214). The votes-side census
    sibling of [count-tx-withdrawals]. *)
and count_tx_votes ctx call =
  match call.using_params, call.returning with
  | [], Some result ->
      lane86_align_call_result ctx result
        (Transform_v3_helpers.count_votes_lookup ctx)
  | _ ->
      Error.raise_located !Utils.current_stmt_loc
        "count-tx-votes takes no USING params and requires a \
         RETURNING variable"

(** [count-tx-inputs] — RETURNING var binds the total number of
    transaction inputs: the list-length walk proper over
    [txInfo.inputs].  R4CL (residual-closure 2026-10-05): the
    total-count probe the at-script/address-keyed count family
    (CBL-31) lacked — those key entries, this counts the side.
    Elements are never inspected; a non-list field faults
    [UnListData] — fail-closed.  Guard a datum/redeemer-supplied
    index against this count before any [value-of-nth-*] read
    (CBL-32). *)
and count_tx_inputs ctx call =
  match call.using_params, call.returning with
  | [], Some result ->
      lane86_align_call_result ctx result
        (Transform_v3_helpers.txinfo_list_count_lookup ctx
          ~prefix:"r4cl_cti_"
          ~txinfo_field:Cabol_common.Plutus_v3.TxInfo.inputs)
  | _ ->
      Error.raise_located !Utils.current_stmt_loc
        "count-tx-inputs takes no USING params and requires a \
         RETURNING variable"

(** [count-tx-outputs] — RETURNING var binds the total number of
    transaction outputs: [count-tx-inputs]' mirror over
    [txInfo.outputs] (the "exactly-one-total-output" leg — CU-214's
    named missing probe). *)
and count_tx_outputs ctx call =
  match call.using_params, call.returning with
  | [], Some result ->
      lane86_align_call_result ctx result
        (Transform_v3_helpers.txinfo_list_count_lookup ctx
          ~prefix:"r4cl_cto_"
          ~txinfo_field:Cabol_common.Plutus_v3.TxInfo.outputs)
  | _ ->
      Error.raise_located !Utils.current_stmt_loc
        "count-tx-outputs takes no USING params and requires a \
         RETURNING variable"

(** [count-tx-withdrawals-at-credential credential] — RETURNING var
    binds the number of withdrawal entries whose key credential
    equals [credential] (typically [reward-credential] under
    REWARDING, or a datum-declared credential elsewhere). *)
and count_tx_withdrawals_at_credential ctx call =
  match call.using_params, call.returning with
  | [cred_op], Some result ->
      let cred_data_term =
        Transform_expr.lift_operand_to_data ctx cred_op in
      lane86_align_call_result ctx result
        (Transform_v3_helpers.count_withdrawals_at_credential_lookup ctx
          ~cred_data_term)
  | _ ->
      Error.raise_located !Utils.current_stmt_loc
        "count-tx-withdrawals-at-credential requires (credential) and \
         a RETURNING variable"

(** [sum-withdrawal-lovelace] — RETURNING var binds the total lovelace
    quantity across all withdrawal entries (the staking-side value
    probe; missing map = 0). *)
and sum_withdrawal_lovelace ctx call =
  match call.using_params, call.returning with
  | [], Some result ->
      lane86_align_call_result ctx result
        (Transform_v3_helpers.sum_withdrawal_lovelace_lookup ctx)
  | _ ->
      Error.raise_located !Utils.current_stmt_loc
        "sum-withdrawal-lovelace takes no USING params and requires a \
         RETURNING variable"

(** [withdrawal-lovelace-at-credential credential] — RETURNING var
    binds the lovelace quantity withdrawn at [credential]; no matching
    entry contributes 0 (map-sum semantics — pair it with
    [count-tx-withdrawals-at-credential] to separate absent from
    zero, per the CBL-31/CBL-32 presence-before-amount convention). *)
and withdrawal_lovelace_at_credential ctx call =
  match call.using_params, call.returning with
  | [cred_op], Some result ->
      let cred_data_term =
        Transform_expr.lift_operand_to_data ctx cred_op in
      lane86_align_call_result ctx result
        (Transform_v3_helpers.withdrawal_lovelace_at_credential_lookup ctx
          ~cred_data_term)
  | _ ->
      Error.raise_located !Utils.current_stmt_loc
        "withdrawal-lovelace-at-credential requires (credential) and \
         a RETURNING variable"

(** [count-tx-outputs-at-address-with-lovelace-at-least address min] —
    folds over [txInfo.outputs] counting entries whose full Address
    equals [address] and whose lovelace quantity is >= [min]. This is
    useful for marketplace-style checks where the seller/buyer address
    comes from datum data rather than a bare payment key hash. *)
and count_tx_outputs_at_address_lovelace_at_least ctx call =
  match call.using_params, call.returning with
  | [address_op; minimum_op], Some result ->
      let address_data_term =
        Transform_expr.lift_operand_to_data ctx address_op
      in
      let minimum_raw = Transform_expr.transform_operand ctx minimum_op in
      let minimum_expr =
        Cabol_common.Ast.{
          loc = { filename = ""; line_start = 0; col_start = 0;
                  line_end = 0; col_end = 0 };
          node = AEOperand minimum_op;
        }
      in
      let minimum_needs_unwrap =
        Transform_expr.is_linkage_field_expr ctx minimum_expr
      in
      let minimum_raw_var = fresh_var "coal_min_raw" in
      let minimum_term =
        TLet (minimum_raw_var, minimum_raw,
          Transform_expr.maybe_unwrap_int minimum_needs_unwrap
            minimum_raw_var
            (fun minimum_ref -> TVar minimum_ref))
      in
      lane86_align_call_result ctx result
        (Transform_v3_helpers.count_outputs_at_address_lovelace_at_least_lookup
          ctx ~address_data_term ~minimum_term)
  | _ ->
      Error.raise (InvalidCallUsage
        "count-tx-outputs-at-address-with-lovelace-at-least requires \
         (address, minimum-lovelace) and a RETURNING variable")

(** [count-tx-inputs-at-address-with-lovelace-at-least address min] —
    folds over [txInfo.inputs] counting resolved entries whose full
    Address equals [address] and whose lovelace quantity is >= [min]. *)
and count_tx_inputs_at_address_lovelace_at_least ctx call =
  match call.using_params, call.returning with
  | [address_op; minimum_op], Some result ->
      let address_data_term =
        Transform_expr.lift_operand_to_data ctx address_op
      in
      let minimum_raw = Transform_expr.transform_operand ctx minimum_op in
      let minimum_expr =
        Cabol_common.Ast.{
          loc = { filename = ""; line_start = 0; col_start = 0;
                  line_end = 0; col_end = 0 };
          node = AEOperand minimum_op;
        }
      in
      let minimum_needs_unwrap =
        Transform_expr.is_linkage_field_expr ctx minimum_expr
      in
      let minimum_raw_var = fresh_var "cial_min_raw" in
      let minimum_term =
        TLet (minimum_raw_var, minimum_raw,
          Transform_expr.maybe_unwrap_int minimum_needs_unwrap
            minimum_raw_var
            (fun minimum_ref -> TVar minimum_ref))
      in
      lane86_align_call_result ctx result
        (Transform_v3_helpers.count_inputs_at_address_lovelace_at_least_lookup
          ctx ~address_data_term ~minimum_term)
  | _ ->
      Error.raise (InvalidCallUsage
        "count-tx-inputs-at-address-with-lovelace-at-least requires \
         (address, minimum-lovelace) and a RETURNING variable")

(** [sum-output-value-at-address address policy name] — aggregates the
    [(policy, name)] asset amount across every output whose full Address
    equals [address]. *)
and sum_output_value_at_address ctx call =
  match call.using_params, call.returning with
  | [address_op; policy_op; name_op], Some result ->
      let address_data_term =
        Transform_expr.lift_operand_to_data ctx address_op
      in
      let policy_data_term = Transform_expr.lift_operand_to_data ctx policy_op in
      let name_data_term = Transform_expr.lift_operand_to_data ctx name_op in
      let lookup =
        match
          ( is_empty_literal_operand policy_op,
            is_empty_literal_operand name_op,
            Transform_v3_helpers.txinfo_occurs_bound ctx.linkage_records
              Cabol_common.Plutus_v3.TxInfo.outputs )
        with
        | true, true, Some limit ->
            Transform_v3_helpers.bounded_sum_output_lovelace_at_address_lookup
              ctx ~address_data_term limit
        | true, true, None ->
            Transform_v3_helpers.sum_output_lovelace_at_address_lookup ctx
              ~address_data_term
        | _, _, Some limit ->
            Transform_v3_helpers.bounded_sum_output_value_at_address_lookup
              ctx ~address_data_term ~policy_data_term ~name_data_term limit
        | _ ->
            Transform_v3_helpers.sum_output_value_at_address_lookup ctx
              ~address_data_term ~policy_data_term ~name_data_term
      in
      lane86_align_call_result ctx result
        lookup
  | _ ->
      Error.raise (InvalidCallUsage
        "sum-output-value-at-address requires (address, policy, name) \
         and a RETURNING variable")

(** [sum-input-value-at-address address policy name] — aggregates the
    [(policy, name)] asset amount across every resolved input whose full
    Address equals [address]. *)
and sum_input_value_at_address ctx call =
  match call.using_params, call.returning with
  | [address_op; policy_op; name_op], Some result ->
      let address_data_term =
        Transform_expr.lift_operand_to_data ctx address_op
      in
      let policy_data_term = Transform_expr.lift_operand_to_data ctx policy_op in
      let name_data_term = Transform_expr.lift_operand_to_data ctx name_op in
      lane86_align_call_result ctx result
        (Transform_v3_helpers.sum_input_value_at_address_lookup ctx
          ~address_data_term ~policy_data_term ~name_data_term)
  | _ ->
      Error.raise (InvalidCallUsage
        "sum-input-value-at-address requires (address, policy, name) \
         and a RETURNING variable")

(** [sum-output-value-at-script script-hash policy name] —
    aggregates the [(policy, name)] asset amount across every
    output whose payment credential is a ScriptCredential
    matching [script-hash]. Symmetric to
    [sum-input-value-at-script]. Lets a validator verify the
    AGGREGATE asset balance at its own script address after the
    tx, independent of output-index conventions. *)
and sum_output_value_at_script ctx call =
  match call.using_params, call.returning with
  | [hash_op; policy_op; name_op], Some result ->
      let hash_data_term   = Transform_expr.lift_operand_to_data ctx hash_op in
      let policy_data_term = Transform_expr.lift_operand_to_data ctx policy_op in
      let name_data_term   = Transform_expr.lift_operand_to_data ctx name_op in
      let lookup =
        match
          ( is_empty_literal_operand policy_op,
            is_empty_literal_operand name_op,
            Transform_v3_helpers.txinfo_occurs_bound ctx.linkage_records
              Cabol_common.Plutus_v3.TxInfo.outputs )
        with
        | true, true, Some limit ->
            Transform_v3_helpers
              .bounded_sum_output_lovelace_at_script_lookup ctx
              ~hash_data_term limit
        | _, _, Some limit ->
            Transform_v3_helpers
              .bounded_sum_output_value_at_script_lookup ctx
              ~hash_data_term ~policy_data_term ~name_data_term limit
        | _ ->
            Transform_v3_helpers.sum_output_value_at_script_lookup ctx
              ~hash_data_term ~policy_data_term ~name_data_term
      in
      lane86_align_call_result ctx result
        lookup
  | _ ->
      Error.raise (InvalidCallUsage
        "sum-output-value-at-script requires (script-hash, policy, \
         name) and a RETURNING variable")

(** [read-output-datum-field-int script-hash field-index] —
    finds the first output at [script-hash], asserts its datum
    is an inline OutputDatum, returns field [field-index] of
    the inner Constr as an integer. Symmetric to the input
    variant; lets a validator read the CONTINUING pool's
    declared new state without hardcoding an output index. *)
and read_output_datum_field_int ctx call =
  match call.using_params, call.returning with
  | [hash_op; idx_op], Some result ->
      let field_idx = match idx_op with
        | Cabol_common.Ast.OpInteger n -> n
        | _ ->
            Error.raise (InvalidCallUsage
              "read-output-datum-field-int field-index must be \
               an integer literal")
      in
      let hash_data_term = Transform_expr.lift_operand_to_data ctx hash_op in
      lane86_align_call_result ctx result
        (Transform_v3_helpers.read_output_datum_field_lookup ctx
          ~hash_data_term ~field_idx ~unwrap_op:(Some PUnIData))
  | _ ->
      Error.raise (InvalidCallUsage
        "read-output-datum-field-int requires (script-hash, \
         field-index) and a RETURNING variable")

(** [read-reference-input-datum-field-int script-hash field-index] —
    symmetric to [read-input-datum-field-int] but iterates
    [txInfo.referenceInputs] (V3 field 1). Used to read oracle
    state without consuming the oracle UTxO. *)
and read_reference_input_datum_field_int ctx call =
  match call.using_params, call.returning with
  | [hash_op; idx_op], Some result ->
      let field_idx = match idx_op with
        | Cabol_common.Ast.OpInteger n -> n
        | _ ->
            Error.raise (InvalidCallUsage
              "read-reference-input-datum-field-int field-index \
               must be an integer literal")
      in
      let hash_data_term = Transform_expr.lift_operand_to_data ctx hash_op in
      lane86_align_call_result ctx result
        (Transform_v3_helpers.read_reference_input_datum_field_lookup ctx
          ~hash_data_term ~field_idx ~unwrap_op:(Some PUnIData))
  | _ ->
      Error.raise (InvalidCallUsage
        "read-reference-input-datum-field-int requires \
         (script-hash, field-index) and a RETURNING variable")

(** [read-reference-input-datum-field-bytes script-hash field-index]
    — same as the int variant but unwraps via PUnBData. *)
and read_reference_input_datum_field_bytes ctx call =
  match call.using_params, call.returning with
  | [hash_op; idx_op], Some result ->
      let field_idx = match idx_op with
        | Cabol_common.Ast.OpInteger n -> n
        | _ ->
            Error.raise (InvalidCallUsage
              "read-reference-input-datum-field-bytes field-index \
               must be an integer literal")
      in
      let hash_data_term = Transform_expr.lift_operand_to_data ctx hash_op in
      TLet (result,
        Transform_v3_helpers.read_reference_input_datum_field_lookup ctx
          ~hash_data_term ~field_idx ~unwrap_op:(Some PUnBData),
        mk_value VUnit)
  | _ ->
      Error.raise (InvalidCallUsage
        "read-reference-input-datum-field-bytes requires \
         (script-hash, field-index) and a RETURNING variable")

(** [read-reference-input-datum-field-data script-hash field-index]
    — same shape as the int/bytes variants but returns the raw Data
    field. The RETURNING variable is registered as Data-bound so
    downstream Data-consuming CALLs do not re-wrap it. *)
and read_reference_input_datum_field_data ctx call =
  match call.using_params, call.returning with
  | [hash_op; idx_op], Some result ->
      let field_idx = match idx_op with
        | Cabol_common.Ast.OpInteger n -> n
        | _ ->
            Error.raise (InvalidCallUsage
              "read-reference-input-datum-field-data field-index \
               must be an integer literal")
      in
      Utils.mark_data_bound result;
      let hash_data_term = Transform_expr.lift_operand_to_data ctx hash_op in
      TLet (result,
        Transform_v3_helpers.read_reference_input_datum_field_lookup ctx
          ~hash_data_term ~field_idx ~unwrap_op:None,
        mk_value VUnit)
  | _ ->
      Error.raise (InvalidCallUsage
        "read-reference-input-datum-field-data requires \
         (script-hash, field-index) and a RETURNING variable")

(** [read-output-datum-field-bytes script-hash field-index] —
    same as the int variant but unwraps via PUnBData. *)
and read_output_datum_field_bytes ctx call =
  match call.using_params, call.returning with
  | [hash_op; idx_op], Some result ->
      let field_idx = match idx_op with
        | Cabol_common.Ast.OpInteger n -> n
        | _ ->
            Error.raise (InvalidCallUsage
              "read-output-datum-field-bytes field-index must \
               be an integer literal")
      in
      let hash_data_term = Transform_expr.lift_operand_to_data ctx hash_op in
      TLet (result,
        Transform_v3_helpers.read_output_datum_field_lookup ctx
          ~hash_data_term ~field_idx ~unwrap_op:(Some PUnBData),
        mk_value VUnit)
  | _ ->
      Error.raise (InvalidCallUsage
        "read-output-datum-field-bytes requires (script-hash, \
         field-index) and a RETURNING variable")

(** [read-output-datum-field-data script-hash field-index] —
    same shape as the int/bytes variants but returns the raw Data
    field. The RETURNING variable is registered as Data-bound so
    downstream Data-consuming CALLs do not re-wrap it. *)
and read_output_datum_field_data ctx call =
  match call.using_params, call.returning with
  | [hash_op; idx_op], Some result ->
      let field_idx = match idx_op with
        | Cabol_common.Ast.OpInteger n -> n
        | _ ->
            Error.raise (InvalidCallUsage
              "read-output-datum-field-data field-index must be \
               an integer literal")
      in
      Utils.mark_data_bound result;
      let hash_data_term = Transform_expr.lift_operand_to_data ctx hash_op in
      TLet (result,
        Transform_v3_helpers.read_output_datum_field_lookup ctx
          ~hash_data_term ~field_idx ~unwrap_op:None,
        mk_value VUnit)
  | _ ->
      Error.raise (InvalidCallUsage
        "read-output-datum-field-data requires (script-hash, \
         field-index) and a RETURNING variable")

(** [read-output-datum script-hash] — RETURNING var binds the whole
    inline datum Data of the first output at [script-hash] (Wave 3e-1,
    CAP-03/CU-183). The sibling of the [read-output-datum-field-*]
    family returning the datum whole. Data-bound, so it feeds
    [data-constr-tag] / [data-equals] without re-wrapping. *)
and read_output_datum ctx call =
  match call.using_params, call.returning with
  | [hash_op], Some result ->
      Utils.mark_data_bound result;
      let hash_data_term = Transform_expr.lift_operand_to_data ctx hash_op in
      TLet (result,
        Transform_v3_helpers.read_output_datum_lookup ctx
          ~hash_data_term,
        mk_value VUnit)
  | _ ->
      Error.raise (InvalidCallUsage
        "read-output-datum requires (script-hash) and a RETURNING \
         variable")

(** [read-attested-datum-field-int outref field-index] — int field of
    the inline datum of the input selected by TxOutRef (Wave 3e-1,
    CAP-04/CU-212). [outref] is the full TxOutRef Data (e.g.
    CURRENT-SPENDING-UTXO); [field-index] a compile-time integer
    literal. *)
and read_attested_datum_field_int ctx call =
  match call.using_params, call.returning with
  | [ref_op; idx_op], Some result ->
      let field_idx = match idx_op with
        | Cabol_common.Ast.OpInteger n -> n
        | _ ->
            Error.raise (InvalidCallUsage
              "read-attested-datum-field-int field-index must be \
               an integer literal")
      in
      let outref_data_term = Transform_expr.lift_operand_to_data ctx ref_op in
      lane86_align_call_result ctx result
        (Transform_v3_helpers.read_attested_datum_field_lookup ctx
          ~outref_data_term ~field_idx ~unwrap_op:(Some PUnIData))
  | _ ->
      Error.raise (InvalidCallUsage
        "read-attested-datum-field-int requires (outref, field-index) \
         and a RETURNING variable")

(** [sum-input-value-at-script script-hash policy name] — folds
    over [txInfo.inputs], summing the [(policy, name)] amount in
    each input's [resolved.value] when its payment credential is
    a [ScriptCredential] matching the supplied hash. Returns the
    aggregate integer. Used by Phase 3 v5 batched_pool to verify
    pool delta == aggregate order inflows without iterating
    individual orders at the CABOL level. *)
and sum_input_value_at_script ctx call =
  match call.using_params, call.returning with
  | [hash_op; policy_op; name_op], Some result ->
      let hash_data_term   = Transform_expr.lift_operand_to_data ctx hash_op in
      let policy_data_term = Transform_expr.lift_operand_to_data ctx policy_op in
      let name_data_term   = Transform_expr.lift_operand_to_data ctx name_op in
      let lookup =
        match
          ( is_empty_literal_operand policy_op,
            is_empty_literal_operand name_op,
            Transform_v3_helpers.txinfo_occurs_bound ctx.linkage_records
              Cabol_common.Plutus_v3.TxInfo.inputs )
        with
        | true, true, Some limit ->
            Transform_v3_helpers
              .bounded_sum_input_lovelace_at_script_lookup ctx
              ~hash_data_term limit
        | _, _, Some limit ->
            Transform_v3_helpers
              .bounded_sum_input_value_at_script_lookup ctx
              ~hash_data_term ~policy_data_term ~name_data_term limit
        | _ ->
            Transform_v3_helpers.sum_input_value_at_script_lookup ctx
              ~hash_data_term ~policy_data_term ~name_data_term
      in
      lane86_align_call_result ctx result
        lookup
  | _ ->
      Error.raise (InvalidCallUsage
        "sum-input-value-at-script requires (script-hash, policy, \
         name) and a RETURNING variable")

(** [get-current-time] pulls the LINKAGE field CURRENT-TIME / SCR-CURRENT-TIME. *)
and get_current_time ctx call =
  match call.using_params, call.returning with
  | [], Some result ->
      let time_term =
        match Utils.FieldResolver.find_field_in_linkage
          ctx.linkage_fields ctx.linkage_param_names
          ["CURRENT-TIME"; "SCR-CURRENT-TIME"] with
        | Some field_info ->
            TSelect (mk_var field_info.param_name, field_info.field_name)
        | None ->
            Error.raise (FieldNotFound "CURRENT-TIME")
      in
      lane86_align_call_result ctx result time_term
  | [], None ->
      mk_value VUnit
  | _ ->
      Error.raise (InvalidCallUsage "get-current-time takes no parameters")

(** H5: [choose-data d on-constr on-map on-list on-int on-bytes on-string]
    — eager six-way dispatch on the Data constructor. The Data operand is
    lifted raw (never unwrapped); the six branch operands are plain values
    evaluated eagerly like any CALL argument. Codegen wraps each branch in
    a trivial lambda for the UPLC builtin. *)
and choose_data_call ctx call =
  match call.using_params, call.returning with
  | [ data_op; b_constr; b_map; b_list; b_int; b_bs; b_str ], Some result ->
      let data_term = Transform_expr.lift_operand_to_data ctx data_op in
      let branch_terms =
        List.map (Transform_expr.transform_operand ctx)
          [ b_constr; b_map; b_list; b_int; b_bs; b_str ]
      in
      let rec bind_atoms raws acc body_fn =
        match raws with
        | [] -> body_fn (List.rev acc)
        | raw :: rest -> (
            match raw with
            | TVar _ -> bind_atoms rest (raw :: acc) body_fn
            | _ ->
                let v = fresh_var "cd_arg" in
                TLet (v, raw, bind_atoms rest (TVar v :: acc) body_fn))
      in
      bind_atoms (data_term :: branch_terms) [] (fun atoms ->
          let k = fresh_cont "choose_data_cont" in
          let r = fresh_var "choose_data_result" in
          TLetCont (k, [ r ],
            TLet (result, TVar r, mk_value VUnit),
            TPrimApp (PChooseData, atoms, k)))
  | _ ->
      Error.raise (InvalidCallUsage
        "choose-data requires (data, constr, map, list, int, bytestring, string) branches and a RETURNING variable")

(** H5: [choose-unit x] — the UPLC sequencing builtin. The compiler
    supplies the leading unit itself and returns [x] evaluated eagerly. *)
and choose_unit_call ctx call =
  match call.using_params, call.returning with
  | [ x_op ], Some result ->
      let x_term = Transform_expr.transform_operand ctx x_op in
      let k = fresh_cont "choose_unit_cont" in
      let r = fresh_var "choose_unit_result" in
      (match x_term with
       | TVar _ as atom ->
           TLetCont (k, [ r ],
             TLet (result, TVar r, mk_value VUnit),
             TPrimApp (PChooseUnit, [ TValue VUnit; atom ], k))
       | raw ->
           let v = fresh_var "cu_arg" in
           TLet (v, raw,
             TLetCont (k, [ r ],
               TLet (result, TVar r, mk_value VUnit),
               TPrimApp (PChooseUnit, [ TValue VUnit; TVar v ], k))))
  | _ ->
      Error.raise (InvalidCallUsage
        "choose-unit requires one operand and a RETURNING variable")

(** H5: [mk-nil-pair-data] — the empty [(Data * Data)] list; the
    compiler supplies the unit argument. *)
and mk_nil_pair_data_call _ctx call =
  match call.using_params, call.returning with
  | [], Some result ->
      let k = fresh_cont "mk_nil_pair_cont" in
      let r = fresh_var "mk_nil_pair_result" in
      TLetCont (k, [ r ],
        TLet (result, TVar r, mk_value VUnit),
        TPrimApp (PMkNilPairData, [ TValue VUnit ], k))
  | _ ->
      Error.raise (InvalidCallUsage
        "mk-nil-pair-data takes no parameters and requires a RETURNING variable")

(* V-C gap-closure value probes (WO-VC, gap-closure-2026-10-03).
   Malformed use of a new probe refuses at transform time with a
   typed Located diagnostic carrying the CALL statement's exact
   file:line:col (the pre-existing catalogue keeps its bare
   [InvalidCallUsage] channel — additive-only). *)

(** A runtime integer operand for the [value-of-nth-*] probes:
    transform, then unwrap once when the operand is a LINKAGE field
    (same LINKAGE auto-unwrap contract as the other CALL sites). *)
and vc_runtime_int_operand ctx op label =
  let raw = Transform_expr.transform_operand ctx op in
  let op_expr =
    Cabol_common.Ast.{
      loc = { filename = ""; line_start = 0; col_start = 0;
              line_end = 0; col_end = 0 };
      node = AEOperand op;
    }
  in
  let needs_unwrap = Transform_expr.is_linkage_field_expr ctx op_expr in
  let raw_var = fresh_var (label ^ "_raw") in
  TLet (raw_var, raw,
    Transform_expr.maybe_unwrap_int needs_unwrap raw_var
      (fun ref -> TVar ref))

(** [sum-output-value-of-asset policy name] — folds over ALL outputs,
    summing the [(policy, name)] amount in each value. Empty
    policy/name literals read the whole side's lovelace, matching the
    established empty-key convention of the at-script/at-address
    sums. *)
and sum_output_value_of_asset ctx call =
  match call.using_params, call.returning with
  | [policy_op; name_op], Some result ->
      let lookup =
        if is_empty_literal_operand policy_op
           && is_empty_literal_operand name_op then
          Transform_v3_helpers.sum_output_lovelace_lookup ctx
        else
          let policy_data_term =
            Transform_expr.lift_operand_to_data ctx policy_op
          in
          let name_data_term =
            Transform_expr.lift_operand_to_data ctx name_op
          in
          Transform_v3_helpers.sum_output_value_of_asset_lookup ctx
            ~policy_data_term ~name_data_term
      in
      lane86_align_call_result ctx result lookup
  | _ ->
      Error.raise_located !Utils.current_stmt_loc
        "sum-output-value-of-asset requires (policy, name) and a \
         RETURNING variable"

(** [sum-reference-input-value-of-asset policy name] — folds over
    [txInfo.referenceInputs], summing the [(policy, name)] amount in
    each resolved value (reference inputs are read, not spent).
    Empty policy/name literals read the reference side's lovelace. *)
and sum_reference_input_value_of_asset ctx call =
  match call.using_params, call.returning with
  | [policy_op; name_op], Some result ->
      let lookup =
        if is_empty_literal_operand policy_op
           && is_empty_literal_operand name_op then
          Transform_v3_helpers.sum_reference_input_lovelace_lookup ctx
        else
          let policy_data_term =
            Transform_expr.lift_operand_to_data ctx policy_op
          in
          let name_data_term =
            Transform_expr.lift_operand_to_data ctx name_op
          in
          Transform_v3_helpers.sum_reference_input_value_of_asset_lookup
            ctx ~policy_data_term ~name_data_term
      in
      lane86_align_call_result ctx result lookup
  | _ ->
      Error.raise_located !Utils.current_stmt_loc
        "sum-reference-input-value-of-asset requires (policy, name) \
         and a RETURNING variable"

(** [sum-input-lovelace] — folds over ALL inputs summing each
    resolved value's lovelace quantity. *)
and sum_input_lovelace ctx call =
  match call.using_params, call.returning with
  | [], Some result ->
      lane86_align_call_result ctx result
        (Transform_v3_helpers.sum_input_lovelace_lookup ctx)
  | _ ->
      Error.raise_located !Utils.current_stmt_loc
        "sum-input-lovelace takes no USING params and requires a \
         RETURNING variable"

(** [sum-output-lovelace] — folds over ALL outputs summing each
    value's lovelace quantity. *)
and sum_output_lovelace ctx call =
  match call.using_params, call.returning with
  | [], Some result ->
      lane86_align_call_result ctx result
        (Transform_v3_helpers.sum_output_lovelace_lookup ctx)
  | _ ->
      Error.raise_located !Utils.current_stmt_loc
        "sum-output-lovelace takes no USING params and requires a \
         RETURNING variable"

(** [count-tx-outputs-at-script-with-asset hash policy name] — counts
    the outputs whose payment credential is a ScriptCredential
    matching [hash] AND whose value carries [(policy, name)] with a
    quantity > 0. *)
and count_tx_outputs_at_script_with_asset ctx call =
  match call.using_params, call.returning with
  | [hash_op; policy_op; name_op], Some result ->
      let hash_data_term = Transform_expr.lift_operand_to_data ctx hash_op in
      let policy_data_term =
        Transform_expr.lift_operand_to_data ctx policy_op
      in
      let name_data_term =
        Transform_expr.lift_operand_to_data ctx name_op
      in
      lane86_align_call_result ctx result
        (Transform_v3_helpers.count_outputs_at_script_with_asset_lookup ctx
          ~hash_data_term ~policy_data_term ~name_data_term)
  | _ ->
      Error.raise_located !Utils.current_stmt_loc
        "count-tx-outputs-at-script-with-asset requires (script-hash, \
         policy, name) and a RETURNING variable"

(** [count-tx-inputs-at-script-with-asset hash policy name] — the
    inputs-side mirror: counts resolved inputs at [hash] whose value
    carries [(policy, name)] with a quantity > 0. *)
and count_tx_inputs_at_script_with_asset ctx call =
  match call.using_params, call.returning with
  | [hash_op; policy_op; name_op], Some result ->
      let hash_data_term = Transform_expr.lift_operand_to_data ctx hash_op in
      let policy_data_term =
        Transform_expr.lift_operand_to_data ctx policy_op
      in
      let name_data_term =
        Transform_expr.lift_operand_to_data ctx name_op
      in
      lane86_align_call_result ctx result
        (Transform_v3_helpers.count_inputs_at_script_with_asset_lookup ctx
          ~hash_data_term ~policy_data_term ~name_data_term)
  | _ ->
      Error.raise_located !Utils.current_stmt_loc
        "count-tx-inputs-at-script-with-asset requires (script-hash, \
         policy, name) and a RETURNING variable"

(** [count-output-assets N] — number of distinct [(policy, name)]
    assets carried by [txInfo.outputs[N].value]. N is a compile-time
    integer literal (as in [value-of-output-asset]); the census is
    bounded by the declared OUTPUT-VALUE-{POLICIES,TOKENS} OCCURS
    bounds when present. *)
and count_output_assets ctx call =
  match call.using_params, call.returning with
  | [n_op], Some result ->
      let n = match n_op with
        | Cabol_common.Ast.OpInteger n -> n
        | _ ->
            Error.raise_located !Utils.current_stmt_loc
              "count-output-assets N must be an integer literal"
      in
      lane86_align_call_result ctx result
        (Transform_v3_helpers.count_output_assets_lookup ctx n)
  | _ ->
      Error.raise_located !Utils.current_stmt_loc
        "count-output-assets requires (N : Integer) and a RETURNING \
         variable"

(** [count-input-assets N] — number of distinct assets carried by
    [txInfo.inputs[N].resolved.value]. *)
and count_input_assets ctx call =
  match call.using_params, call.returning with
  | [n_op], Some result ->
      let n = match n_op with
        | Cabol_common.Ast.OpInteger n -> n
        | _ ->
            Error.raise_located !Utils.current_stmt_loc
              "count-input-assets N must be an integer literal"
      in
      lane86_align_call_result ctx result
        (Transform_v3_helpers.count_input_assets_lookup ctx n)
  | _ ->
      Error.raise_located !Utils.current_stmt_loc
        "count-input-assets requires (N : Integer) and a RETURNING \
         variable"

(** [count-mint-assets] — number of distinct assets carried by
    [txInfo.mint]. *)
and count_mint_assets ctx call =
  match call.using_params, call.returning with
  | [], Some result ->
      lane86_align_call_result ctx result
        (Transform_v3_helpers.count_mint_assets_lookup ctx)
  | _ ->
      Error.raise_located !Utils.current_stmt_loc
        "count-mint-assets takes no USING params and requires a \
         RETURNING variable"

(** [count-mint-assets-under-policy policy] — number of distinct token
    names [txInfo.mint] carries under [policy]. The spending-side
    per-policy mint census (R4MV): an absent policy reads 0, so the
    probe never substitutes a guess for the ledger. *)
and count_mint_assets_under_policy ctx call =
  match call.using_params, call.returning with
  | [ policy_op ], Some result ->
      let policy_data_term =
        Transform_expr.lift_operand_to_data ctx policy_op
      in
      lane86_align_call_result ctx result
        (Transform_v3_helpers.count_mint_assets_under_policy_lookup ctx
          ~policy_data_term)
  | _ ->
      Error.raise_located !Utils.current_stmt_loc
        "count-mint-assets-under-policy requires (policy) and a \
         RETURNING variable"

(** [value-of-nth-input-asset i policy name] — per-asset quantity of
    the i-th input, with [i] an arbitrary runtime integer operand
    (unlike the compile-time-literal N of [value-of-input-asset]).
    An out-of-range or negative index fails closed with a runtime
    error, matching the literal-index HeadList-past-the-end shape.
    Empty policy/name literals walk the (empty, empty) ledger ADA
    key, i.e. the element's lovelace. *)
and value_of_nth_input_asset ctx call =
  match call.using_params, call.returning with
  | [index_op; policy_op; name_op], Some result ->
      let index_term = vc_runtime_int_operand ctx index_op "vni_idx" in
      let policy_data_term =
        Transform_expr.lift_operand_to_data ctx policy_op
      in
      let name_data_term =
        Transform_expr.lift_operand_to_data ctx name_op
      in
      lane86_align_call_result ctx result
        (Transform_v3_helpers.nth_input_asset_lookup ctx
          ~index_term ~policy_data_term ~name_data_term)
  | _ ->
      Error.raise_located !Utils.current_stmt_loc
        "value-of-nth-input-asset requires (index, policy, name) and \
         a RETURNING variable"

(** [value-of-nth-output-asset i policy name] — the outputs-side
    runtime-indexed mirror. *)
and value_of_nth_output_asset ctx call =
  match call.using_params, call.returning with
  | [index_op; policy_op; name_op], Some result ->
      let index_term = vc_runtime_int_operand ctx index_op "vno_idx" in
      let policy_data_term =
        Transform_expr.lift_operand_to_data ctx policy_op
      in
      let name_data_term =
        Transform_expr.lift_operand_to_data ctx name_op
      in
      lane86_align_call_result ctx result
        (Transform_v3_helpers.nth_output_asset_lookup ctx
          ~index_term ~policy_data_term ~name_data_term)
  | _ ->
      Error.raise_located !Utils.current_stmt_loc
        "value-of-nth-output-asset requires (index, policy, name) and \
         a RETURNING variable"

(** [value-of-nth-reference-input-asset index policy name] — per-asset
    quantity of the i-th reference input (Wave 3e-1, CAP-01/CU-014),
    with [i] an arbitrary runtime integer operand. Mirrors
    [value-of-nth-input-asset] over [txInfo.referenceInputs]. *)
and value_of_nth_reference_input_asset ctx call =
  match call.using_params, call.returning with
  | [index_op; policy_op; name_op], Some result ->
      let index_term = vc_runtime_int_operand ctx index_op "vnr_idx" in
      let policy_data_term =
        Transform_expr.lift_operand_to_data ctx policy_op
      in
      let name_data_term =
        Transform_expr.lift_operand_to_data ctx name_op
      in
      lane86_align_call_result ctx result
        (Transform_v3_helpers.nth_reference_input_asset_lookup ctx
          ~index_term ~policy_data_term ~name_data_term)
  | _ ->
      Error.raise_located !Utils.current_stmt_loc
        "value-of-nth-reference-input-asset requires (index, policy, \
         name) and a RETURNING variable"


(** Transform CALL statement — map CALL targets to UPLC operations.

    CALL dispatch table — name → body-builder. Each entry describes
    a builtin reachable via CALL "<name>"; the builder receives the
    transformation context and the call AST node and returns a CPS
    term implementing the call. Adding a new builtin is one row;
    both the static [CallLiteral] and dynamic [CallIdentifier] paths
    pick it up automatically. *)
(* CBL-88 (ADDENDUM 12(8) + 12(1)): statement-CALL operand width
   gate. Runs on the static CALL path before the builder, delegating
   to [Transform_expr.check_cbl88_builtin_operands] with the
   canonical name and exact USING shape. Dynamic CALL targets keep
   the builder's behavior (a runtime-valued target: widths
   unknown). The COMPUTE-fused asset paths, the reject-guard fusion
   path and the bounded-lookup cache path carry their own funnel
   gates, so each shape records at most once. *)
and check_cbl88_call_operands ctx name using_params =
  Transform_expr.check_cbl88_builtin_operands ctx ~surface:"CALL" name
    using_params

and transform_call_stmt ctx call =
  (* CBL-57 first (rule order): refuse the RETURNING name before
     dispatch (write_spans order: [returning?]). The validator used to
     run first, so the refusal keeps precedence over the dispatch's own
     errors. CBL-62 second: RETURNING into an unsubscripted table field
     writes one element without a subscript. One gate here covers every
     CALL builtin, which all bind [call.returning]. *)
  (match call.returning with
   | None -> ()
   | Some result ->
       Transform_expr.check_plain_write_target ctx ~target:0 result;
       Transform_expr.refuse_returned_kind ctx
         ~loc:(Transform_expr.write_operand_loc ctx ~target:0)
         result
         (Transform_expr.binding_kind_of ctx result));
  (* CBL-62 (checked by default): every USING operand is an element
     position unless the static CALL target names a builtin whose
     parameter accepts a whole table there — the same classification
     the FUNCTION surface uses per builtin parameter (see
     [Cabol_validation.Type_checker.function_list_positions]:
     data-equals takes ANY Data value at both positions, so a whole
     table is one legal value there). Classify each operand once,
     before the dispatch chain: static builders classify the same
     operands again during lowering (unreached when this fires, same
     rule and span), and the dynamic chain below must not swallow the
     refusal. Check-only, so later UPLC numbering is unchanged.
     Dynamic targets keep the element check on every operand (the
     target is unknown at compile time). *)
  let call_whole =
    match call.call_target with
    | CallLiteral name -> (
        match
          Cabol_validation.Type_checker.function_list_positions name
            (List.length call.using_params)
        with
        | None -> []
        | Some ps -> ps)
    | CallIdentifier _ -> []
  in
  List.iteri
    (fun i op ->
      if List.mem i call_whole then ()
      else Transform_expr.refuse_operand_element ctx op)
    call.using_params;
  let dispatch_table = [
    (* Cryptographic hashes (1 arg). LD-C4: static CALLs use canonical
       spellings only — "blake2b" is refused for static CALLs by the
       alias check below (and the checker above). The retired "blake2b"
       row below stays at its BASE position (between "sha3_256" and
       "blake2b_256", byte-identical to BASE, including the builder
       label) so runtime-valued dynamic targets dispatch exactly as on
       BASE instead of faulting. *)
    ("sha256",            unary_primop PSha256       "sha256");
    ("sha3_256",          unary_primop PSha3_256     "sha3_256");
    (* LD-C4 B2 (r3 revision of R1): retired alias row at its BASE
       position — a genuinely runtime-valued target holding "blake2b"
       dispatches to the canonical builder with BASE-identical UPLC
       (row order and binder names) at every level. *)
    ("blake2b",           unary_primop PBlake2b_256  "blake2b");
    ("blake2b_256",       unary_primop PBlake2b_256  "blake2b_256");
    ("blake2b_224",       unary_primop PBlake2b_224  "blake2b_224");
    ("keccak_256",        unary_primop PKeccak_256   "keccak_256");
    (* Signature verification (3 args: pubkey, message, signature). *)
    ("verify-ed25519-signature",
       ternary_primop PVerifyEd25519Signature "verify_ed25519");
    ("verify-ecdsa-secp256k1-signature",
       ternary_primop PVerifyEcdsaSecp256k1Signature
         "verify_ecdsa_secp256k1");
    ("verify-schnorr-secp256k1-signature",
       ternary_primop PVerifySchnorrSecp256k1Signature
         "verify_schnorr_secp256k1");
    (* BLS12-381 G1 ops. *)
    ("bls12_381_g1_add",         binary_primop  PBls12_381_G1_add         "g1_add");
    ("bls12_381_g1_neg",         unary_primop   PBls12_381_G1_neg         "g1_neg");
    ("bls12_381_g1_scalarmul",   binary_primop  PBls12_381_G1_scalarMul   "g1_scalarMul");
    ("bls12_381_g1_equal",       binary_primop  PBls12_381_G1_equal       "g1_equal");
    ("bls12_381_g1_hashtogroup", binary_primop  PBls12_381_G1_hashToGroup "g1_hashToGroup");
    ("bls12_381_g1_compress",    unary_primop   PBls12_381_G1_compress    "g1_compress");
    ("bls12_381_g1_uncompress",  unary_primop   PBls12_381_G1_uncompress  "g1_uncompress");
    (* BLS12-381 G2 ops. *)
    ("bls12_381_g2_add",         binary_primop  PBls12_381_G2_add         "g2_add");
    ("bls12_381_g2_neg",         unary_primop   PBls12_381_G2_neg         "g2_neg");
    ("bls12_381_g2_scalarmul",   binary_primop  PBls12_381_G2_scalarMul   "g2_scalarMul");
    ("bls12_381_g2_equal",       binary_primop  PBls12_381_G2_equal       "g2_equal");
    ("bls12_381_g2_hashtogroup", binary_primop  PBls12_381_G2_hashToGroup "g2_hashToGroup");
    ("bls12_381_g2_compress",    unary_primop   PBls12_381_G2_compress    "g2_compress");
    ("bls12_381_g2_uncompress",  unary_primop   PBls12_381_G2_uncompress  "g2_uncompress");
    (* BLS12-381 pairing. *)
    ("bls12_381_millerloop",     binary_primop  PBls12_381_millerLoop     "millerLoop");
    ("bls12_381_mulmlresult",    binary_primop  PBls12_381_mulMlResult    "mulMlResult");
    ("bls12_381_finalverify",    binary_primop  PBls12_381_finalVerify    "finalVerify");
    (* Bitwise ByteString. AND/OR/XOR take a Bool [extendToLeft] flag
       as their first argument at the UPLC layer, so CABOL passes
       TRUE/FALSE there via the OpBool surface (added 2026-05-19). *)
    ("and-bytestring",        ternary_primop PAndByteString        "and_bs");
    ("or-bytestring",         ternary_primop POrByteString         "or_bs");
    ("xor-bytestring",        ternary_primop PXorByteString        "xor_bs");
    ("complement-bytestring", unary_primop   PComplementByteString "compl_bs");
    ("shift-bytestring",      binary_primop  PShiftByteString      "shift_bs");
    ("rotate-bytestring",     binary_primop  PRotateByteString     "rotate_bs");
    ("test-bit-bytestring",   binary_primop  PTestBitByteString    "testbit_bs");
    ("write-bit-bytestring",  ternary_primop PWriteBitByteString   "writebit_bs");
    ("replicate-byte",        binary_primop  PReplicateByte        "replicate_byte");
    ("cons-bytestring",       binary_primop  PConsByteString       "cons_bs");
    (* ByteString <-> Integer conversion. *)
    ("integer-to-bytestring", ternary_primop PIntegerToByteString  "i2bs");
    ("bytestring-to-integer", binary_primop  PByteStringToInteger  "bs2i");
    (* V3 ScriptContext probes. *)
    ("value-of-output-asset",       value_of_output_asset);
    ("value-of-input-asset",        value_of_input_asset);
    ("value-of-reference-input-asset",
     value_of_reference_input_asset);
    ("value-of-mint-asset",         value_of_mint_asset);
    ("value-spent-of-asset",        value_spent_of_asset);
    ("value-paid-to-pubkey",        value_paid_to_pubkey);
    ("value-geq",                   value_geq);
    ("value-entry-count",           value_entry_count);
    (* V-C gap-closure value probes (WO-VC): per-side value sums,
       whole-side lovelace, per-asset presence censuses at script,
       distinct-asset enumeration of a single Value, and
       runtime-indexed positional asset reads. *)
    ("sum-output-value-of-asset",   sum_output_value_of_asset);
    ("sum-reference-input-value-of-asset",
     sum_reference_input_value_of_asset);
    ("sum-input-lovelace",          sum_input_lovelace);
    ("sum-output-lovelace",         sum_output_lovelace);
    ("count-tx-outputs-at-script-with-asset",
     count_tx_outputs_at_script_with_asset);
    ("count-tx-inputs-at-script-with-asset",
     count_tx_inputs_at_script_with_asset);
    ("count-output-assets",         count_output_assets);
    ("count-input-assets",          count_input_assets);
    ("count-mint-assets",           count_mint_assets);
    ("count-mint-assets-under-policy", count_mint_assets_under_policy);
    ("value-of-nth-input-asset",    value_of_nth_input_asset);
    ("value-of-nth-output-asset",   value_of_nth_output_asset);
    ("value-of-nth-reference-input-asset",
     value_of_nth_reference_input_asset);
    ("tx-valid-from",               tx_valid_from);
    ("tx-valid-to",                 tx_valid_to);
    (* T-C gap-closure: inclusive upper-bound validity fence; the
       parser desugars VALIDATE TIME-RANGE IS AT OR BEFORE into it. *)
    ("validate-time-at-or-before",  validate_time_at_or_before);
    (* QR gap-closure route landing: inclusive lower-bound validity
       fence; the parser desugars the locked VALIDATE TIME-RANGE ...
       IS AT OR AFTER spelling into it. *)
    ("validate-time-at-or-after",   validate_time_at_or_after);
    ("count-tx-inputs-at-script",   count_tx_inputs_at_script);
    ("sum-input-value-at-script",   sum_input_value_at_script);
    ("count-tx-outputs-at-script",  count_tx_outputs_at_script);
    (* R4CL (residual-closure 2026-10-05): the total-count probes —
       the list-length walk proper over txInfo.inputs/outputs (no
       key filter; the at-script variants above key entries). *)
    ("count-tx-inputs",             count_tx_inputs);
    ("count-tx-outputs",            count_tx_outputs);
    (* R4RI reference-input census (2026-10-13): the presence/count
       half of the reference-input class (goal SS0.4). Reference
       inputs are read, never spent; the at-script probe filters by
       the resolved output's Script credential. Both honor a declared
       FIELD-INDEX REFERENCE-INPUTS OCCURS bound (bounded scan), else
       walk the complete list. *)
    ("count-tx-reference-inputs",   count_tx_reference_inputs);
    ("count-tx-reference-inputs-at-script",
     count_tx_reference_inputs_at_script);
    (* I-C gap-closure own-script identity (WO-I-C): the running
       validator's own credential/hash from the transaction context,
       credential equality, and own-script-keyed output probes. *)
    ("own-script-credential",       own_script_credential);
    ("own-script-hash",             own_script_hash);
    ("script-credential-equals",    script_credential_equals);
    ("count-tx-outputs-at-own-script",
     count_tx_outputs_at_own_script);
    ("count-tx-inputs-at-own-address",
     count_tx_inputs_at_own_address);
    ("value-paid-to-own-script",    value_paid_to_own_script);
    (* XR gap-closure rewarding boundary (WO-XR-cabol): the rewarded
       stake credential read (REWARDING-only, located reject
       elsewhere) and the withdrawals view (txInfo.wdrl) as
       presence/count/quantity probes. *)
    ("reward-credential",           reward_credential);
    ("count-tx-withdrawals",        count_tx_withdrawals);
    ("count-tx-votes",              count_tx_votes);
    ("count-tx-withdrawals-at-credential",
     count_tx_withdrawals_at_credential);
    ("sum-withdrawal-lovelace",     sum_withdrawal_lovelace);
    ("withdrawal-lovelace-at-credential",
     withdrawal_lovelace_at_credential);
    ("count-tx-outputs-at-address-with-lovelace-at-least",
     count_tx_outputs_at_address_lovelace_at_least);
    ("count-tx-inputs-at-address-with-lovelace-at-least",
     count_tx_inputs_at_address_lovelace_at_least);
    ("sum-output-value-at-address",  sum_output_value_at_address);
    ("sum-input-value-at-address",   sum_input_value_at_address);
    ("sum-output-value-at-script",  sum_output_value_at_script);
    ("read-output-datum-field-int",   read_output_datum_field_int);
    ("read-output-datum-field-bytes", read_output_datum_field_bytes);
    ("read-output-datum-field-data",  read_output_datum_field_data);
    ("read-output-datum",             read_output_datum);
    ("read-attested-datum-field-int", read_attested_datum_field_int);
    ("read-reference-input-datum-field-int",   read_reference_input_datum_field_int);
    ("read-reference-input-datum-field-bytes", read_reference_input_datum_field_bytes);
    ("read-reference-input-datum-field-data",  read_reference_input_datum_field_data);
    ("read-input-datum-field-int",   read_input_datum_field_int);
    ("read-input-datum-field-bytes", read_input_datum_field_bytes);
    ("read-input-datum-field-data",  read_input_datum_field_data);
    ("count-signatures-in",          count_signatures_in);
    (* Generic Data Constr destructuring — for inspecting the
       contents of preamble-bound Data names (CURRENT-PROPOSAL,
       CURRENT-VOTER, CURRENT-CERTIFICATE, CURRENT-STAKE-CRED) or
       arbitrary Data fields on LINKAGE records. *)
    ("data-constr-tag",          data_constr_tag);
    ("data-constr-field-int",    data_constr_field_int);
    ("data-constr-field-bytes",  data_constr_field_bytes);
    ("data-constr-field-data",   data_constr_field_data);
    ("data-equals",              data_equals);
    (* R4-MO census class (map operations): keyed datum-map
       reads / membership / size and strict raw-Data unwraps. *)
    ("map-value-of-key",         map_value_of_key);
    ("map-contains-key",         map_contains_key);
    ("map-entry-count",          map_entry_count);
    ("data-as-integer",          data_as_integer);
    ("data-as-bytestring",       data_as_bytestring);
    (* Special: time-of-tx pseudo-builtin sourced from LINKAGE field. *)
    ("get-current-time",  get_current_time);
    (* H5 exposure of the seven UPLC builtins that had no CABOL route.
       String-value builtins round-trip String Data payloads; choose-data
       is the eager six-way Data dispatch; choose-unit / mk-nil-pair-data
       are the compiler-supplies-unit sequence and empty-list builders. *)
    ("append-string",     binary_primop PAppendString   "append-string");
    ("equals-string",     binary_primop PEqualsString   "equals-string");
    ("encode-utf8",       unary_primop  PEncodeUtf8     "encode-utf8");
    ("decode-utf8",       unary_primop  PDecodeUtf8     "decode-utf8");
    ("choose-data",       choose_data_call);
    ("choose-unit",       choose_unit_call);
    ("mk-nil-pair-data",  mk_nil_pair_data_call);
  ] in
  (* LD-C4 B2 (r3 revision of R1): the retired "blake2b" row lives at
     its BASE position inside [dispatch_table] above, so the dynamic
     chain below is order- and binder-identical to BASE. The static
     [CallLiteral] path never reaches it: [call_alias_target] refuses
     the alias spelling before [resolve_name]. *)
  (* LD-C4 (user decision 2026-11-13): CALL strings are exact values
     — the table holds the one canonical spelling per builtin plus the
     retired "blake2b" row at its BASE position for dynamic targets.
     [resolve_name] lowercases only so the alias check below can name
     the canonical spelling for letter-case variants; every accepted
     name matches its key exactly. *)
  let resolve_name name =
    let lower = String.lowercase_ascii name in
    List.assoc_opt lower dispatch_table
  in
  let call_term =
    match call.call_target with
  | CallLiteral name -> (
      match Cabol_validation.Type_checker.call_alias_target name with
      | Some canonical ->
          Error.raise_located !Utils.current_stmt_loc
            (Printf.sprintf
               "CALL \"%s\" is not the canonical spelling; use CALL \"%s\""
               name canonical)
      | None -> (
          match resolve_name name with
          | Some builder ->
              (* CBL-88 (ADDENDUM 12(8) + 12(1)): builtin hash/policy
                 operand widths. Records during lowering; the final
                 phase raises the smallest source-order refusal. *)
              check_cbl88_call_operands ctx name call.using_params;
              builder ctx call
       | None -> (
           (* D-S (gap-closure 2026-10-03): the datum-schema product
              family rides the CALL surface. A "datum-schema-<module>"
              literal resolves against the mined corpus datum library at
              check time and yields the module's declared primary Constr
              tag as an integer constant; unknown family names fail with
              a located diagnostic. Additive: names outside the family
              keep the pre-existing behavior below. *)
           match Datum_schema.resolve name with
           | Some r -> (
               match call.using_params, call.returning with
               | [], Some result -> (
                   match Datum_schema.primary_tag r with
                   | Some tag ->
                       lane86_align_call_result ctx result
                         (mk_value (VInt tag))
                   | None ->
                       Error.raise_located !Utils.current_stmt_loc
                         (Datum_schema.unrecorded_shape_message r))
               | _ :: _, _ ->
                   Error.raise_located !Utils.current_stmt_loc
                     (Datum_schema.using_params_message r)
               | [], None ->
                   Error.raise_located !Utils.current_stmt_loc
                     (Datum_schema.missing_returning_message r))
           | None ->
               if Datum_schema.is_family_spelling name then
                 Error.raise_located !Utils.current_stmt_loc
                   (Datum_schema.unknown_module_message name)
               else
                 (* L13: unknown static CALL refused at compile time with a
                    typed, located error instead of a runtime TError artifact. *)
                 Error.raise_located !Utils.current_stmt_loc
                   (Printf.sprintf "Invalid CALL usage: Unknown function: %s"
                      name))))
  | CallIdentifier id -> (
      (* Lane 69 r16 (DEBT-NAMECASE-R15-CALL-NOTHING): an undeclared
         dynamic CALL target used to lower to a free CPS variable and
         die unlocated in the backend ([BE-CPS-WF] Free variable in
         CPS). Refuse it here instead, located at the CALL operand
         (the recorded target span, else the CALL statement span),
         naming the undeclared program — the same contract the static
         [CallLiteral] path keeps (L13). Declared spellings (any
         denotation [resolve_bare_decl] finds, including a
         case-variant one the scope checks own) keep the legacy
         runtime-dispatch chain below. *)
      (match Transform_expr.resolve_bare_decl ctx id with
      | Transform_expr.R_unknown ->
          let at =
            match Transform_expr.resolve_id_loc ctx id with
            | Some _ as loc -> loc
            | None -> !Utils.current_stmt_loc
          in
          Error.raise_located at
            (Printf.sprintf "Invalid CALL usage: Unknown function: %s" id)
      | _ -> ());
      (* Dynamic CALL: compile-time dispatch via string comparison chain.
         The identifier variable holds a bytestring at runtime; we compare
         against each known builtin name and dispatch to the corresponding
         implementation, falling through to TError for unknown names.
         The chain covers the canonical table plus the retired "blake2b"
         row at its BASE position (LD-C4 B2): a genuinely runtime-valued
         target holding a retired spelling dispatches to the canonical
         builtin instead of faulting. CBL-62 (checked by default): the target is one
         bytestring value — an unsubscripted table field reads a list
         where one value is expected. *)
      (* CBL-62 decided from the kind the term call returns. *)
      let id_term, id_kind = Transform_expr.transform_identifier ctx id in
      Transform_expr.refuse_returned_kind ctx
        ?loc:(Transform_expr.resolve_id_loc ctx id)
        id id_kind;
      List.fold_right (fun (name, builder) fallback ->
        let k_eq = fresh_cont "call_eq" in
        let eq_result = fresh_var "call_match" in
        let contains_cbl62 msg =
          let needle = "[CBL-62]" in
          let nn = String.length needle and hn = String.length msg in
          let rec go i =
            i + nn <= hn
            && (String.sub msg i nn = needle || go (i + 1))
          in
          go 0
        in
        let branch =
          try builder ctx call
          with
          | Error.Error
              (Error.LinkageWrite _ | Error.DuplicateWsLinkage _
              | Error.AmbiguousName _ | Error.Internal_invariant _) as exn ->
              (* Never swallow a classification refusal (CBL-57,
                 CBL-61, CBL-77) or a compiler invariant: re-raise. *)
              raise exn
          | Error.Error (Error.Located (_, msg)) as exn
            when contains_cbl62 msg ->
              (* Never swallow a CBL-62 refusal: re-raise. Only the
                 coded refusal repeats the pre-pass diagnostic. A
                 bare Located without the code is a per-candidate
                 arity/type mismatch (builders raise those located at
                 the statement span, e.g. "map-contains-key requires
                 ..."): it must fall through to the next candidate,
                 else scalar dynamic targets (which base compiles)
                 stop compiling. The USING operands were already
                 classified by the pre-pass above. *)
              raise exn
          | Error.Error _ ->
              TError (Printf.sprintf "CALL does not match %s" name)
        in
        TLetCont (k_eq, [eq_result],
          TIf (TVar eq_result, branch, fallback),
          TPrimApp (PEqualsByteString,
            [id_term; mk_value (VByteString (Bytes.of_string name))], k_eq))
      ) dispatch_table
        (TError (Printf.sprintf "Unknown dynamic CALL target: %s" id)))
  in
  (* Lane 69 r10 (R9-B3): every CALL builder binds [call.returning]
     deep inside its own dispatched term; stamp those binders here
     by physical identity (write_spans order: [returning?] — target
     0), so later case-only reads resolve through the scope. *)
  (match call.returning with
  | None -> ()
  | Some result ->
      Transform_expr.tag_write_binders_deep ctx ~target:0 result
        call_term);
  call_term

(** Transform multiple statements into sequenced CPS.

    #157 — when a PERFORM VARYING / PERFORM UNTIL appears followed
    by more statements, the rest of the list is transformed inside
    the loop's [body_ctx] (with the accumulator local-overrides in
    scope) and spliced into the until-cond branch and the EXIT
    PERFORM short-circuit branch. This lets post-loop code see
    the final accumulator values rather than the WS / LINKAGE
    initial values.

    Non-PERFORM statements use the standard
    [CpsPatterns.sequence] splice/wrap: every terminal VUnit in
    the previous statement is replaced by the rest term, falling
    back to TLet-wrap when no terminal VUnit exists. *)
and transform_stmts ctx stmts =
  transform_stmts_with_tail ?cps_tail:None ctx stmts
and transform_stmts_with_tail ?cps_tail ctx stmts =
  let rec go ctx = function
    | [] -> mk_value VUnit
    | [ s ] -> (
        (* DEBT-D9 hybrid: the top tail loop of a function body exits
           through the return application. Every nested list uses the
           default, so mid-function exits keep sequencing. *)
        match cps_tail, s.node with
        | Some kapp, PerformStmt (PerformVarying { varying; from; by; until; body }) ->
            (* Merged CBL-57/CBL-62: the tail-loop fast path bypasses
               [transform_stmt] and its location scope — scope the
               statement here with the single [with_stmt_node]
               mechanism (sets both the span and the node, as
               [transform_stmt] would have), so the VARYING counter
               refusal and PERFORM-level lowerings (until/from/by, and
               element checks such as CBL-62) raise diagnostics located
               at the PERFORM itself. *)
            Utils.with_stmt_node s (fun () ->
                Transform_perform.transform_perform_varying
                  transform_stmts ctx ~rest_stmts:[] ~cps_rest:kapp
                  varying from by until body)
        | Some kapp, PerformStmt (PerformUntil { until; body }) ->
            (* Merged: same single-mechanism statement-span cover as above. *)
            Utils.with_stmt_node s (fun () ->
                Transform_perform.transform_perform_until
                  transform_stmts ctx ~rest_stmts:[] ~cps_rest:kapp
                  until body)
        | Some kapp, PerformStmt (PerformVaryingMap { key_var; value_var; map_name; body }) ->
            (* Merged: same single-mechanism statement-span cover as above. *)
            Utils.with_stmt_node s (fun () ->
                Transform_perform.transform_perform_varying_map
                  transform_stmts ctx ~rest_stmts:[] ~cps_rest:kapp
                  ~key_var ~value_var ~map_name body)
        | Some kapp, PerformStmt p -> (
            (* Lane 68: a single TIMES or WITH TEST AFTER loop as the
               whole tail threads the return application through the
               same rest-threading the multi-statement path uses;
               without this the chunk drops it and the call never
               resumes (the body's value becomes the call's). Any
               other form keeps today's shape. *)
            match p with
            | PerformTimes _ | PerformTestAfter _ ->
                Utils.with_stmt_node s (fun () ->
                    Transform_perform.transform_perform_stmt_with_rest
                      transform_stmts ctx ~rest_stmts:[] ~cps_rest:kapp
                      p)
            | _ -> transform_stmt ctx s)
        | _ -> transform_stmt ctx s)
    | s :: ((next :: rest_after) as rest) -> (
        let rec continue_with_statement ctx =
          let fused_two_count_output_value_guard =
            match rest with
            | first_if_stmt :: second_stmt :: second_if_stmt ::
              output_stmt :: output_if_stmt :: value_stmt ::
              value_if_stmt :: after_value ->
                try_input_script_two_count_output_value_guard_fusion ctx
                  s first_if_stmt second_stmt second_if_stmt output_stmt
                  output_if_stmt value_stmt value_if_stmt after_value
                  (fun () -> go ctx after_value)
            | _ -> None
          in
          match fused_two_count_output_value_guard with
          | Some term -> term
          | None -> (
          let fused_two_count_guard =
            match rest with
            | first_if_stmt :: second_stmt :: second_if_stmt :: after_second ->
                try_input_script_two_count_one_guard_fusion ctx
                  s first_if_stmt second_stmt second_if_stmt after_second
                  (fun () -> go ctx after_second)
            | _ -> None
          in
          match fused_two_count_guard with
          | Some term -> term
          | None -> (
          let fused_count_value_guard =
            match rest with
            | count_if_stmt :: sum_stmt :: sum_if_stmt :: after_sum ->
                try_output_script_count_one_value_guard_fusion ctx
                  s count_if_stmt sum_stmt sum_if_stmt after_sum
                  (fun () -> go ctx after_sum)
            | _ -> None
          in
          match fused_count_value_guard with
          | Some term -> term
          | None -> (
          match
            try_reject_guard_fusion ctx s next rest_after
              (fun next_ctx -> go next_ctx rest_after)
          with
          | Some term -> term
          | None -> (
              match bounded_asset_lookup_call_spec ctx s.node with
              | Some
                  (policy_var, name_var, policy_limit, token_limit as key)
                when stmts_contain_bounded_asset_lookup ctx key rest
                     && not (bounded_asset_lookup_cache_already_bound ctx key) ->
                  let lookup_fn =
                    fresh_var "voab_lookup_fn"
                  in
                  let cache = {
                    bounded_asset_policy_var = policy_var;
                    bounded_asset_name_var = name_var;
                    bounded_asset_policy_limit = policy_limit;
                    bounded_asset_token_limit = token_limit;
                    bounded_asset_lookup_fn_var = lookup_fn;
                  } in
                  let cached_ctx = {
                    ctx with
                    bounded_asset_lookup_fn_caches =
                      cache :: ctx.bounded_asset_lookup_fn_caches;
                  } in
                  let lookup_lambda =
                    Transform_v3_helpers.bounded_value_of_asset_lookup_lambda
                      ~policy_data_term:(TVar policy_var)
                      ~name_data_term:(TVar name_var)
                      ~policy_limit
                      ~token_limit
                  in
                  TLet (lookup_fn, lookup_lambda,
                    continue_with_statement cached_ctx)
              | _ -> (
              match indexed_txout_field_stmt_cache_spec s.node with
              | Some (txinfo_idx, n)
                when stmts_contain_non_value_indexed_txout_fields
                       txinfo_idx n rest
                     && Transform_v3_helpers.cached_indexed_txout_fields
                          ctx txinfo_idx n = None ->
                  let cache_var =
                    fresh_var (indexed_txout_fields_cache_prefix txinfo_idx)
                  in
                  let cache = {
                    txout_fields_txinfo_field_index = txinfo_idx;
                    txout_fields_position = n;
                    txout_fields_var = cache_var;
                  } in
                  let cached_ctx = {
                    ctx with
                    indexed_txout_fields_caches =
                      cache :: ctx.indexed_txout_fields_caches;
                  } in
                  let fields_term =
                    Transform_v3_helpers.indexed_txout_fields_uncached
                      ctx txinfo_idx n
                  in
                  TLet (cache_var, fields_term,
                    continue_with_statement cached_ctx)
              | _ -> (
              match indexed_value_call_cache_spec s.node with
              | Some (txinfo_idx, n)
                when stmts_contain_indexed_value_call txinfo_idx n rest
                     && Transform_v3_helpers.cached_indexed_value_pair_list
                          ctx txinfo_idx n = None ->
                  let cache_var =
                    fresh_var (indexed_value_pair_cache_prefix txinfo_idx)
                  in
                  let cache = {
                    value_pair_txinfo_field_index = txinfo_idx;
                    value_pair_position = n;
                    value_pair_list_var = cache_var;
                  } in
                  let cached_ctx = {
                    ctx with
                    indexed_value_pair_caches =
                      cache :: ctx.indexed_value_pair_caches;
                  } in
                  let pair_term =
                    Transform_v3_helpers.indexed_value_pair_list_uncached
                      ctx txinfo_idx n
                  in
                  let s_term = transform_stmt cached_ctx s in
                  (* Lane 41: sequence the rest after every completion
                     point (plain terminals as before, nested-loop exits
                     inside accumulator scope); the TLet fallback is
                     unchanged. Lane 44: thread the loop-exit stack so
                     an EXIT PERFORM transfer absorbs the rest. Lane
                     44 r7 (G1): the CYCLE stack threads too — an EXIT
                     PERFORM CYCLE transfer absorbs exactly like an
                     EXIT PERFORM one. *)
                  let exit_conts =
                    List.map fst cached_ctx.current_loop_exits
                    @ List.map fst cached_ctx.current_loop_cycles
                  in
                  (* Lane 86 r2 (review r1 B2): a stashed checked
                     statement takes per-arm rest lowerings; anything
                     else keeps the historical sequencing. A loop
                     lowering a single-statement body installs
                     [lane86_loop_flag] and takes the stash itself;
                     the statement-level take stands down for an
                     empty tail as above. *)
                  let body =
                    match
                      (if !(cached_ctx.lane86_loop_single) && rest = []
                       then None
                       else take_lane86_pending cached_ctx s)
                    with
                    | Some p ->
                        lane86_assemble_pending cached_ctx go rest p
                          ~append_site:"stmt-join-cached"
                          ~exit_site:"stmt-seq"
                          ~join_site:"transform-seq" exit_conts
                    | None ->
                        let rest_term = go cached_ctx rest in
                        Transform_perform.sequence_stmt_rest
                          ~append_site:"stmt-join-cached"
                          ~exit_site:"stmt-seq"
                          ~join_site:"transform-seq" exit_conts s_term
                          rest_term
                  in
                  TLet (cache_var, pair_term, body)
              | _ -> (
              match s.node with
              | PerformStmt p ->
                  (* F3: the rest carries this list's tail continuation
                     (a function return application when inside a
                     function body), so a loop ending the rest exits
                     through it instead of VUnit. With [cps_tail=None]
                     the closure is exactly [transform_stmts]. *)
                  let tail_stmts ctx' ss =
                    transform_stmts_with_tail ?cps_tail ctx' ss
                  in
                  (* Merged CBL-57/CBL-62: the fusion path bypasses
                     [transform_stmt], so scope the statement here with
                     the single [with_stmt_node] mechanism — see the
                     tail-loop arms above. Body and rest statements set
                     (and restore) their own spans as they lower, so
                     every refusal carries its operand's location on
                     every route. R1: lane-38 checks record; the final
                     raise is at the end of [transform_program_unlocked]. *)
                  Utils.with_stmt_node s (fun () ->
                      Transform_perform.transform_perform_stmt_with_rest
                        transform_stmts ~tail_stmts ?cps_rest:cps_tail
                        ~site:s.loc ctx ~rest_stmts:rest p)
              | _ ->
                  let s_term = transform_stmt ctx s in
                  (* Lane 41: sequence the rest after every completion
                     point (plain terminals as before, nested-loop exits
                     inside accumulator scope); the TLet fallback is
                     unchanged. Lane 44: the in-scope loop-exit stack
                     threads through, so an EXIT PERFORM transfer (which
                     already runs the loop's exit code) absorbs the
                     rest instead of running it twice. Lane 44 r7 (G1):
                     the CYCLE stack threads too — an EXIT PERFORM
                     CYCLE transfer absorbs exactly like an EXIT
                     PERFORM one. *)
                  let exit_conts =
                    List.map fst ctx.current_loop_exits
                    @ List.map fst ctx.current_loop_cycles
                  in
                  (* Lane 86 r2 (review r1 B2): a stashed checked
                     statement takes per-arm rest lowerings; anything
                     else keeps the historical sequencing via
                     [sequence_stmt_rest]. A loop lowering a
                     single-statement body installs [lane86_loop_flag]
                     and takes the stash itself after the body lowers
                     (per-arm post-loop rests); the statement-level
                     take stands down for an empty tail so the stash
                     survives (a singleton has no tail to specialise,
                     so standing down is a no-op semantically). *)
                  (match
                    (if !(ctx.lane86_loop_single) && rest = [] then
                       None
                     else take_lane86_pending ctx s)
                   with
                   | Some p ->
                       lane86_assemble_pending ctx go rest p
                         ~append_site:"stmt-join" ~exit_site:"tail-seq"
                         ~join_site:"transform-seq2" exit_conts
                   | None ->
                       let rest_term = go ctx rest in
                       Transform_perform.sequence_stmt_rest
                         ~append_site:"stmt-join"
                         ~exit_site:"tail-seq"
                         ~join_site:"transform-seq2" exit_conts s_term
                         rest_term))))))))
        in
        let with_leaf_cache ctx =
          let linkage_leaf_candidates =
            linkage_leaf_cache_stmt_candidates ctx s.node
            |> List.filter
                 (fun (id, _result) -> stmts_bare_mention id rest)
            |> dedup_linkage_leaf_candidates
          in
          match linkage_leaf_candidates with
          | _ :: _ ->
              let bindings =
                List.map
                  (fun (id, result) ->
                     let cache_var =
                       fresh_var (linkage_leaf_cache_prefix id)
                     in
                     ( id,
                       cache_var,
                       Transform_expr.field_access_from_result ctx result ))
                  linkage_leaf_candidates
              in
              let cached_ctx =
                {
                  ctx with
                  local_overrides =
                    List.fold_left
                      (fun acc (id, cache_var, _) ->
                         (* The cache TLet holds the linkage field
                            chain's value, so it records the shadowed
                            binding's kind in the installing (parent)
                            context — exactly what peeling the layer
                            would classify (R5 round-5 ONE
                            DERIVATION). *)
                         ( id,
                           ( cache_var,
                             Transform_expr.binding_kind_of ctx id ) )
                         :: acc)
                      ctx.local_overrides
                      bindings;
                }
              in
              List.fold_right
                (fun (_id, cache_var, term) acc ->
                   TLet (cache_var, term, acc))
                bindings
                (continue_with_statement cached_ctx)
          | [] -> continue_with_statement ctx
        in
        match linkage_record_cache_stmt_candidates ctx s rest with
        | _ :: _ as linkage_record_candidates ->
            let bindings =
              List.map
                (fun (result : Field_resolver.resolution_result) ->
                   let param_name = result.param_name in
                   let cache_var =
                     fresh_var
                       (linkage_record_fields_cache_prefix param_name)
                   in
                   (param_name, cache_var,
                    linkage_record_fields_term ctx param_name))
                linkage_record_candidates
            in
            let cached_ctx =
              {
                ctx with
                linkage_record_fields_caches =
                  List.fold_left
                    (fun acc (param_name, cache_var, _) ->
                       {
                         linkage_record_param_name = param_name;
                         linkage_record_fields_var = cache_var;
                       }
                       :: acc)
                    ctx.linkage_record_fields_caches
                    bindings;
              }
            in
            List.fold_right
              (fun (_param_name, cache_var, term) acc ->
                 TLet (cache_var, term, acc))
              bindings
              (with_leaf_cache cached_ctx)
        | [] -> with_leaf_cache ctx)
  in
  go ctx stmts

(** Transform EVALUATE statement — see {!Transform_evaluate}. *)
and transform_evaluate ctx expr when_clauses when_other =
  Transform_evaluate.transform_evaluate transform_stmts ctx expr when_clauses when_other

(** [transform_evaluate_matching ctx scrutinee arms when_other] lowers
    [EVALUATE MATCHING <data-var>
        WHEN CONSTR <tag> (<bind>, ...) <stmts>
        ...
        WHEN OTHER <stmts>
     END-EVALUATE].

    The scrutinee is expected to be a Data Constr (a LINKAGE field, a
    preamble-bound CURRENT-* name, or a name registered via
    [data-constr-field-data]). The tag is extracted via
    [PUnConstrData] + [PFstPair]; each arm dispatches on the tag and
    binds the matching Constr fields by position.

    Each bind's leaf type is inferred from its declared PIC:
      - PIC X / PIC A → PUnBData (bytestring)
      - PIC 9 / PIC S9 → PUnIData (integer)
      - MAP-OF / not declared → no unwrap, marked via
        [Utils.mark_data_bound] so subsequent references treat it
        as raw Data. *)
and transform_evaluate_matching ctx scrutinee arms when_other =
  (* CBL-57 first (rule order: binds are writes): a CONSTR/pattern bind
     writes its name — refuse LINKAGE denotations before lowering
     (write_spans order: flattened non-"_" arm binds, arm order). The
     arm bodies bind the bare name (no flow-local override is
     installed), so a LINKAGE bind is silently lost to the
     script-context field chain. *)
  (let bind_index = ref 0 in
   List.iter
     (fun arm ->
       (* CBL-77 (lane 39, A2): an arm bind introduces a pattern
          shadow — scoping, not ambiguity. Check the bind site with
          the arm's binds installed as pattern binders (exactly where
          the lowering binds them below); a bind introduces (lane 69
          r9, rule FIX-3), so only ambiguity and CBL-57 still check.
          Every other check sees the unchanged context. *)
       let binds = List.filter (fun b -> b <> "_") arm.arm_binds in
       let bind_ctx =
         { ctx with pattern_binders = binds @ ctx.pattern_binders }
       in
       List.iter
         (fun b ->
           (* S4 (lane 40 r3, review N2): a MATCHING bind of a name
              declared more than once with conflicting conversions is
              an ambiguous bare reference — refuse with CBL-77 at the
              binder's span before the write check and every
              first-match use below. *)
           Transform_expr.check_cbl77_match_bind bind_ctx
             ~loc:
               (Transform_expr.write_operand_loc bind_ctx
                  ~target:!bind_index)
             b;
           Transform_expr.check_plain_write_target ~introduction:true
             bind_ctx ~target:!bind_index b;
           incr bind_index)
         binds)
     arms);
  (* Lane 69 r7: record the arm-bind installations for the
     post-splice scope check (no CPS effect). The definition site is
     the EVALUATE statement span — exactly the rendering the
     reference checks use. Lane 69 r9, rule 1: keep each bind's
     installation identity to tag the arm-body binder nodes below. *)
  let match_bind_seqs =
    match !Utils.current_stmt_loc with
    | Some stmt_loc ->
        List.concat_map
          (fun arm ->
            List.filter_map
              (fun b ->
                if b = "_" then None
                else
                  Some
                    ( b,
                      Utils.cbl84_record_install
                        ~occ:(Utils.occ_id_of ctx.occ_identities b)
                        b stmt_loc stmt_loc ))
              arm.arm_binds)
          arms
    | None -> []
  in
  let tag_match_bind t name =
    match List.assoc_opt name match_bind_seqs with
    | Some q -> Utils.cbl84_tag_binder t [ (name, q) ]
    | None -> ()
  in
  (* CBL-62: the scrutinee is UnConstrData'd — one Data value. A bare
     table field there faults at runtime today; refuse it located at
     the scrutinee reference. The production flattens `scrutinee OF
     quals` to the bare name before reading, so classify the
     qualified reference first (same refusal as the operand spelling);
     the read below is unchanged. *)
  (* CBL-62 decided from the kind the term call returns. *)
  let scrutinee_term, scrutinee_kind =
    Transform_expr.transform_identifier ctx scrutinee
  in
  Transform_expr.refuse_returned_kind ctx
    ?loc:(Transform_expr.resolve_id_loc ctx scrutinee)
    scrutinee scrutinee_kind;
  let pair_var   = fresh_var "em_pair"  in
  let tag_var    = fresh_var "em_tag"   in
  let fields_var = fresh_var "em_flds"  in
  (* M2 R2: inside the arms of an EVALUATE MATCHING on the
     script-info item, purpose-specific CURRENT-* names are allowed
     (they resolve through the arm binds). WHEN OTHER keeps the
     caller's context. *)
  let arm_ctx =
    match ctx.script_purpose, ctx.linkage_pieces.script_info with
    | Any_purpose, Some si when same_ident scrutinee si ->
        { ctx with in_scriptinfo_match = true }
    | _ -> ctx
  in

  (* Pick the right unwrap op for a bind based on its declared PIC,
     or default to no-unwrap (raw Data) + mark_data_bound when the
     name is declared MAP-OF / unrecognised. *)
  let unwrap_for_bind name =
    match Transform_expr.bind_map_decl ctx name with
    | Some _ ->
        Utils.mark_data_bound name;
        None
    | None ->
      match Transform_expr.find_pic ctx name with
      | Some pic
        when String.contains pic 'X' || String.contains pic 'A' ->
          Some PUnBData
      | Some pic when String.contains pic '9' ->
          Some PUnIData
      | _ ->
          (* No PIC and not a Map. Treat as raw Data; future
             references go through the already-data path via
             mark_data_bound. *)
          Utils.mark_data_bound name;
          None
  in

  (* CBL-62: each arm's binds name the scalars the arm TLet's (see
     [Transform_expr.is_pattern_bound]): install them on the arm-body
     context — per arm, never leaking to siblings or WHEN OTHER — so
     reads and writes of a bound name classify as the scalar shadow,
     not the same-named table declaration. Term-neutral (a check-only
     list; the TLet already binds the spelling). *)
  let arm_ctx_of arm =
    let binds = List.filter (fun b -> b <> "_") arm.arm_binds in
    { arm_ctx with pattern_binders = binds @ arm_ctx.pattern_binders }
  in
  (* Build the arm body: walk N TailLists into [fields_var], extract
     each leaf via PHeadList, unwrap to the right type, and bind to
     the user-named identifier, then evaluate the arm's statements. *)
  let build_arm_body body_ctx binds stmts =
    let rec walk current_var binds =
      match binds with
      | [] -> transform_stmts body_ctx stmts
      | "_" :: rest ->
        if rest = [] then transform_stmts body_ctx stmts
        else
          let tail_var = fresh_var "em_tail" in
          bind_primop PTailList [TVar current_var] tail_var
            (walk tail_var rest)
      | name :: rest ->
        let head_var = fresh_var "em_head" in
        let tail_var = fresh_var "em_tail" in
        (* Lane 76 r7: the arm binds this name to the unwrapped
           leaf (raw Data, or a native of the unwrap's kind) —
           shadowing any same-named declaration for the arm body.
           Inert until the r7 consumers read the cell. *)
        (match unwrap_for_bind name with
         | None ->
             Transform_context.lane76_record_repr body_ctx name
               Transform_context.Lane76_data
         | Some PUnBData ->
             Transform_context.lane76_record_repr body_ctx name
               Transform_context.Lane76_bytes
         | Some _ ->
             Transform_context.lane76_record_repr body_ctx name
               Transform_context.Lane76_int);
        bind_primop PHeadList [TVar current_var] head_var (
          (match unwrap_for_bind name with
           | None ->
               let t =
                 TLet (name, TVar head_var,
                   (if rest = [] then transform_stmts body_ctx stmts
                    else
                      bind_primop PTailList [TVar current_var] tail_var
                        (walk tail_var rest)))
               in
               tag_match_bind t name;
               t
           | Some op ->
               let t =
                 bind_primop op [TVar head_var] name
                   (if rest = [] then transform_stmts body_ctx stmts
                    else
                      bind_primop PTailList [TVar current_var] tail_var
                        (walk tail_var rest))
               in
               tag_match_bind t name;
               t))
    in
    walk fields_var binds
  in

  (* Lane 76 r7: WHEN OTHER and every WHEN arm run in the entry
     state (only one arm's writes happen); the code after the
     EVALUATE observes the join of all arm-end states. The arm
     binder installs above never leak to siblings or WHEN OTHER.
     Inert until the r7 consumers read the cell.
     Lane 76 r8 (rule N1): with an explicit WHEN OTHER the arms are
     exhaustive, so the entry state is not a post state and is not
     joined in; without OTHER the no-match arm faults and the entry
     join stays (conservative). *)
  let lane76_entry = Transform_context.lane76_snapshot_repr ctx in
  let other_body =
    match when_other with
    | Some stmts -> transform_stmts ctx stmts
    | None ->
        TError "EVALUATE MATCHING: no arm matched (no WHEN OTHER)"
  in
  let lane76_snaps = ref [Transform_context.lane76_snapshot_repr ctx] in
  Transform_context.lane76_restore_repr ctx lane76_entry;
  let arm_chain =
    List.fold_right (fun arm rest ->
      let cmp_result = fresh_var "em_iseq" in
      Transform_context.lane76_restore_repr ctx lane76_entry;
      let arm_term =
        build_arm_body (arm_ctx_of arm) arm.arm_binds arm.arm_stmts
      in
      lane76_snaps :=
        Transform_context.lane76_snapshot_repr ctx :: !lane76_snaps;
      Transform_context.lane76_restore_repr ctx lane76_entry;
      bind_primop PEq
        [TVar tag_var; mk_value (VInt arm.arm_tag)] cmp_result
        (TIf (TVar cmp_result, arm_term, rest))
    ) arms other_body
  in
  (match List.rev !lane76_snaps with
   | [] -> ()
   | lane76_first :: lane76_rest_snaps ->
       Transform_context.lane76_restore_repr ctx lane76_first;
       List.iter
         (fun s ->
           let cur = Transform_context.lane76_snapshot_repr ctx in
           Transform_context.lane76_join_branches ctx lane76_entry cur s)
         lane76_rest_snaps);

  bind_primop PUnConstrData [scrutinee_term] pair_var (
    bind_primop PFstPair [TVar pair_var] tag_var (
      bind_primop PSndPair [TVar pair_var] fields_var
        arm_chain))

(** Transform a plain group-to-group MOVE with the byte-copy shape
    (lane 41 L3): concatenate the sending leaves' bytes (numeric
    leaves contribute their COBOL DISPLAY digits), space-pad to the
    receiving width, split at the receiving leaves' static offsets
    and convert back (digits parse to integers, bytes stay bytes),
    then bind every receiving leaf through
    [Transform_expr.group_move_dest_bindings]. All offsets, widths
    and the pad length are compile-time constants; the slices and
    indices can therefore never run out of range. *)
and transform_group_move_bytes ctx
    (shape : Transform_expr.group_move_shape) =
  let fresh = Utils.fresh_var in
  let int n = mk_value (VInt n) in
  (* A sending-leaf read through the live binding: the same lookup a
     plain [MOVE B TO X] uses, so earlier writes to the leaf stay
     visible (lane 41 r7, review B1). A qualified read resolves to
     the declaration's qualified binding, which scalar writes never
     update, so it would keep the declared VALUE. When the plain name
     is ambiguous a bare read would be a CBL-77 error, so keep the
     qualified declaration read: it refuses unless the qualifiers
     resolve to the one live declaration (CBL-77, LINKAGE faults and
     the bare fallback inside [transform_operand]), and that binding
     is maintained by every legal writer (scalar writes to an
     ambiguous name are refused, group/MOVE-CORRESPONDING destination
     writes bind it), so it is live exactly then. *)
  let read_leaf top leaf =
    if
      Transform_expr.cbl77_single_data_declaration ctx
        leaf.Transform_expr.gm_name
    then
      Transform_expr.transform_operand ctx
        (Cabol_common.Ast.OpIdentifier leaf.Transform_expr.gm_name)
    else
      Transform_expr.transform_operand ctx
        (Cabol_common.Ast.OpQualified
           (leaf.Transform_expr.gm_name, top))
  in
  (* Normalize an integer to [0, modulus): Plutus [PMod] may keep
     the dividend's sign, so shift a negative remainder up once. *)
  let normalize value modulus body =
    let raw = fresh "gm_mod" in
    let is_neg = fresh "gm_neg" in
    let shifted = fresh "gm_shift" in
    bind_primop PMod [ value; int modulus ] raw
      (bind_primop PLt [ TVar raw; int 0 ] is_neg
         (TIf
            ( TVar is_neg,
              bind_primop PAdd [ TVar raw; int modulus ] shifted
                (body (TVar shifted)),
              body (TVar raw) )))
  in
  (* Byte form of one sending leaf: its value as bytes ([k] receives
     the variable holding them). Numeric leaves contribute their
     low-order digits, zero-padded to the declared width. *)
  let byte_form top leaf rest =
    let v = read_leaf top leaf in
    match leaf.Transform_expr.gm_kind with
    | `Alpha _ -> rest v
    | `Num w ->
        let rec pow10 n acc = if n <= 0 then acc else pow10 (n - 1) (10 * acc) in
        let empty = fresh "gm_empty" in
        normalize v (pow10 w 1) (fun m ->
            let rec digits i rem tail k =
              if i >= w then k tail
              else
                let d = fresh "gm_digit" in
                let r = fresh "gm_rem" in
                let b = fresh "gm_byte" in
                let acc' = fresh "gm_acc" in
                bind_primop PRemainder [ rem; int 10 ] d
                  (bind_primop PQuotient [ rem; int 10 ] r
                     (bind_primop PAdd [ TVar d; int 48 ] b
                        (bind_primop PConsByteString [ TVar b; tail ] acc'
                           (digits (i + 1) (TVar r) (TVar acc') k))))
            in
            TLet
              ( empty,
                mk_value (VByteString Bytes.empty),
                digits 0 m (TVar empty) (fun bytes -> rest bytes) ))
  in
  (* Concatenate every sending leaf's bytes ([body] receives the
     variable holding them). *)
  let rec concat top leaves body =
    match leaves with
    | [] -> body (mk_value (VByteString Bytes.empty))
    | leaf :: rest ->
        byte_form top leaf (fun part ->
            concat top rest (fun tail ->
                let joined = fresh "gm_cat" in
                bind_primop PAppendByteString [ part; tail ] joined
                  (body (TVar joined))))
  in
  (* Convert one slice back to a leaf value ([body] receives the
     value term). Numeric slices parse decimal digits (Horner);
     non-digit bytes count as zero. *)
  let parse_slice src_bytes off leaf body =
    let w = Transform_expr.group_move_leaf_width leaf in
    let slice = fresh "gm_slice" in
    bind_primop PSliceByteString [ int off; int w; src_bytes ] slice
      (match leaf.Transform_expr.gm_kind with
       | `Alpha _ -> body (TVar slice)
       | `Num _ ->
           let rec horner i acc k =
             if i >= w then k acc
             else
               let byte = fresh "gm_b" in
               let low = fresh "gm_low" in
               let high = fresh "gm_high" in
               let scaled = fresh "gm_s" in
               let v = fresh "gm_v" in
               let d = fresh "gm_d" in
               let next dterm =
                 bind_primop PMul [ acc; int 10 ] scaled
                   (bind_primop PAdd [ TVar scaled; dterm ] v
                      (horner (i + 1) (TVar v) k))
               in
               bind_primop PIndexByteString [ TVar slice; int i ] byte
                 (bind_primop PLt [ TVar byte; int 48 ] low
                    (bind_primop PLt [ int 57; TVar byte ] high
                       (TIf
                          ( TVar low,
                            next (int 0),
                            TIf
                              ( TVar high,
                                next (int 0),
                                bind_primop PAdd [ TVar byte; int (-48) ]
                                  d
                                  (next (TVar d)) ) ))))
           in
           horner 0 (int 0) (fun v -> body v))
  in
  (* Split the (padded) bytes across the receiving leaves, binding
     every leaf through all of its storage bindings. *)
  let rec split src_bytes off dst_leaves body =
    match dst_leaves with
    | [] -> body
    | leaf :: rest ->
        let w = Transform_expr.group_move_leaf_width leaf in
        parse_slice src_bytes off leaf (fun value ->
            match
              Transform_expr.group_move_dest_bindings ctx
                shape.Transform_expr.gms_dst_top leaf
            with
            | [] -> split src_bytes (off + w) rest body
            | name :: names ->
                (* Lane 76 r7: the byte path stores the parsed slice
                   (bytes for alphanumeric leaves, a native integer
                   for numeric ones) through every storage binding.
                   Inert until the r7 consumers read the cell. *)
                let stored =
                  match leaf.Transform_expr.gm_kind with
                  | `Alpha _ -> Transform_context.Lane76_bytes
                  | `Num _ -> Transform_context.Lane76_int
                in
                List.iter
                  (fun n ->
                    Transform_context.lane76_record_repr ctx n stored)
                  (name :: names);
                TLet
                  ( name,
                    value,
                    List.fold_right
                      (fun n inner -> TLet (n, value, inner))
                      names
                      (split src_bytes (off + w) rest body) ))
  in
  let total leaves =
    List.fold_left
      (fun acc leaf -> acc + Transform_expr.group_move_leaf_width leaf)
      0 leaves
  in
  let src_total = total shape.Transform_expr.gms_src in
  let dst_total = total shape.Transform_expr.gms_dst in
  let pad = dst_total - src_total in
  concat shape.Transform_expr.gms_src_top shape.Transform_expr.gms_src
    (fun bytes ->
      if pad <= 0 then split bytes 0 shape.Transform_expr.gms_dst
        (mk_value VUnit)
      else
        let padded_var = fresh "gm_pad" in
        let spaces = mk_value (VByteString (Bytes.make pad '\x20')) in
        bind_primop PAppendByteString [ bytes; spaces ] padded_var
          (split (TVar padded_var) 0 shape.Transform_expr.gms_dst
             (mk_value VUnit)))

(** Transform PERFORM statement — see {!Transform_perform}. *)
and transform_perform_stmt ?site ctx pstmt =
  Transform_perform.transform_perform_stmt transform_stmts ?site ctx pstmt

(** Transform MOVE CORRESPONDING src TO dest: move fields with matching names
    between two group items. Group lookup, leaf collection and pairing
    all run through the ONE shared [Transform_expr.corr_*] pairing
    (H2/H4) the proof collector shares: corresponding items share the
    name AND the qualification path relative to the two groups (G3.2:
    COBOL, and BASE2), and a nested group moves through its top
    record's storage bindings (H4). *)
and transform_move_corresponding ctx src_record dest_record =
  let not_found name =
    Error.raise (UnsupportedPattern
      (Printf.sprintf "MOVE CORRESPONDING: group '%s' not found" name))
  in
  let src_group =
    match Transform_expr.corr_find_group ctx src_record with
    | Some g -> g
    | None -> not_found src_record
  in
  let dst_group =
    match Transform_expr.corr_find_group ctx dest_record with
    | Some g -> g
    | None -> not_found dest_record
  in
  let matching_fields =
    Transform_expr.corr_match_pairs
      (Transform_expr.corr_leaf_paths
         (Transform_expr.corr_group_subs src_group))
      (Transform_expr.corr_leaf_paths
         (Transform_expr.corr_group_subs dst_group))
    |> List.map (fun ((src_name, _), (dest_name, _)) ->
        (src_name, dest_name))
  in
  (* With no matching fields the statement writes nothing (a no-op):
     neither rule fires — the lane-25 round-8 pin
     (corresponding_no_match compiles as at base) holds. *)
  if matching_fields = [] then
    mk_value VUnit  (* No matching fields — MOVE CORRESPONDING is a no-op *)
  else (
    (* CBL-57 first (rule order: a LINKAGE destination-group write is
       CBL-57 whether or not its leaves are subscripted): a LINKAGE
       destination group with matching leaves is a write to LINKAGE
       storage — refuse at the dest-record operand (write_spans order:
       [dest record]). A WS destination group writes qualified WS
       bindings (never refused); an unknown group keeps the transform's
       own UnsupportedPattern above. *)
    (match dst_group with
     | Transform_expr.Corr_ws _ -> ()
     | Transform_expr.Corr_linkage _ ->
         Transform_expr.refuse_linkage_write_at ctx ~target:0
           ~written:dest_record ~linkage:dest_record);
    (* CBL-62: a corresponding pair whose source leaf is a table field
       under the source group — or whose destination leaf is one under
       the destination group — moves a table field without a subscript:
       a located compile error naming the leaf. The destination record
       operand is recorded (write_spans order: [dest record]); the
       source record reference is recorded in the read-operand table,
       so the source-leaf refusal points at it. *)
    List.iter
      (fun (src_name, dest_name) ->
        if Transform_expr.is_cbl62_exempt ctx src_name then ()
        else
          match
            Transform_expr.table_field_under_group ctx src_record src_name
          with
          | Some (occurs_name, count) ->
              Transform_expr.raise_cbl62 ctx
                ?loc:(Transform_expr.resolve_id_loc ctx src_record)
                src_name occurs_name count
          | None -> (
              if Transform_expr.is_cbl62_exempt ctx dest_name then ()
              else
                match
                  Transform_expr.table_field_under_group ctx dest_record
                    dest_name
                with
                | Some (occurs_name, count) ->
                    Transform_expr.raise_cbl62 ctx
                      ~loc:(Transform_expr.write_operand_loc ctx ~target:0)
                      dest_name occurs_name count
                | None -> ()))
      matching_fields;
    let src_top = Transform_expr.corr_group_top src_group
    and dst_top = Transform_expr.corr_group_top dst_group in
    let moves = List.map (fun (src_name, dest_name) ->
      (* H4: read the source leaf through the top record's qualified
         WS binding — the binding the rest of the lowering reads —
         so we don't accidentally pick up the destination's
         same-named field (which would have shadowed the source under
         bare-name resolution), and never a subgroup-named binding
         (A_q_N) the storage does not use. Write to the destination's
         top binding for the symmetrical reason. *)
      let qsrc =
        Transform_expr.corr_storage_binding src_top src_record src_name
      in
      let qdst =
        Transform_expr.corr_storage_binding dst_top dest_record dest_name
      in
      (* Lane 76 r7: a corresponding leaf copies its source leaf's
         value, so the destination binding keeps the source
         binding's reaching representation (Unknown when the source
         binding proves nothing, e.g. LINKAGE). Inert until the r7
         consumers read the cell. *)
      Transform_context.lane76_record_repr ctx qdst
        (Transform_context.lane76_lookup_repr ctx qsrc);
      TLet (qdst, mk_var qsrc, mk_value VUnit)
    ) matching_fields in
    Utils.CpsPatterns.sequence moves)

(* {1 Data and program-level transforms} *)

(** Walk WS / LINKAGE entries and fail compilation whenever a
    non-empty literal VALUE differs in length from the PIC X(N)
    width. Most real bugs (#F in lode/REVIEW-2026-05-24.md) come
    from hex literals — a 58-hex-char string fills a PIC X(28)
    field with 29 bytes which compares wrong against on-chain
    data. ASCII literals get the same check; users can elect to
    leave an empty VALUE (or VALUE SPACES, which becomes the
    empty literal) to skip the check.

    Recursive: walks subordinates too so an 05-level mismatch
    under an 01-level group is also caught.

    Strict (#158): mismatches are compile-stopping errors rather
    than warnings. UPLC stores literal bytes verbatim, so a
    mismatch produces a runtime constant that doesn't match the
    declared PIC width — almost always a bug. If you genuinely
    want a literal whose length differs from the PIC, declare the
    PIC to match the literal (PIC X(N) where N == literal length)
    or use VALUE SPACES / VALUE "" to defer initialization. *)
let check_pic_value_mismatch =
  (* CBL-68 (lane 36): the width rule lives in Transform_expr
     (shared with the MOVE-literal check); the VALUE path calls it. *)
  let pic_width entry name pic =
    Transform_expr.pic_display_width name pic entry.loc
  in
  let rec check entries =
    List.iter (fun (entry : data_entry node) ->
      (match entry.node with
       | DataDescription d ->
           (match d.picture, d.value with
            | Some pic, Some (OpLiteral bytes)
              when String.length bytes > 0 ->
                let w = pic_width entry d.name pic in
                let n = String.length bytes in
                if w <> n then
                  Error.raise (UnsupportedPattern
                    (Printf.sprintf
                       (* D4 (user decision 2026-10-27): printed column
                          is 1-based; the stored loc stays 0-based. *)
                       "%s:%d:%d: %s declared as PIC %s (%d bytes) \
                        but VALUE literal is %d bytes — UPLC will \
                        store %d bytes regardless of the PIC width. \
                        Either match the PIC to the literal \
                        (PIC X(%d)) or use VALUE SPACES / VALUE \"\" \
                        to defer initialization."
                       entry.loc.filename entry.loc.line_start
                       (entry.loc.col_start + 1)
                       d.name pic w n n n))
            | _ -> ());
           check d.subordinates
       | ConditionName _ -> ()))
      entries
  in
  fun entries -> check entries

(** Transform data division to context and initialization

    [script_params] carries the SCRIPT-PARAMETERS declarations (CBL-41):
    ordered (name, source loc) pairs. The names become the LEADING
    binders of the compiled entry (see [transform_program_unlocked]);
    each is data-bound so references resolve and lift as raw Plutus
    Data. *)
let transform_data_division ?(script_params = []) ?(cbl62_exempt = []) data_div =
  let process_entries_with_positions entries =
    Transform_perf.assign_field_positions entries
  in

  (* Lane 39: the PIC width vs VALUE length sanity check (#151 /
     #158) runs in [transform_program_unlocked], after the CBL-77
     reference pre-pass and the CBL-61/CBL-76 declaration checks (so a
     numeric item with a non-numeric VALUE still reports CBL-76 at the
     literal, and an ambiguous reference still reports CBL-77) but
     before any procedure lowering. See the call site below. *)
  let collect_condition_names entries =
    Utils.ConditionNames.collect_from_entries "" [] entries
  in

  let build_redefines_for_entries entries =
    (* DEF-B-03: also register the elementary subordinates of group
       REDEFINES, so YEAR under `01 DATE-REC REDEFINES WS-DATE` extracts
       from WS-DATE instead of reading a 0-initialized WS binding. *)
    Redefines_utils.build_full_redefines_map entries
  in

  (* Process working storage entries to get variable names and initial values.
     Multiply-bound names bind as at base (CBL-62 single-binding rule:
     no G1 inherited subordinate list). *)
  let ws_vars =
    Transform_perf.build_var_init_list ~exempt:cbl62_exempt
      data_div.node.working_storage
  in

  (* Process linkage records *)
  let linkage_fields =
    List.map
      (fun (name, _loc, entries) ->
        (name, process_entries_with_positions entries))
      data_div.node.linkage_records
  in
  let linkage_param_names = List.map (fun (name, _, _) -> name) data_div.node.linkage_records in

  (* Collect condition names from both working storage and linkage sections *)
  let ws_conditions = collect_condition_names data_div.node.working_storage in
  let linkage_conditions =
    List.fold_left
      (fun acc (_name, _loc, entries) ->
        let record_conditions = collect_condition_names entries in
        record_conditions @ acc
      )
      []
      data_div.node.linkage_records
  in

  let condition_values = Transform_perf.merge_condition_lists (ws_conditions @ linkage_conditions) in

  (* Collect REDEFINES mappings *)
  let ws_redefines = build_redefines_for_entries data_div.node.working_storage in
  let linkage_redefines =
    List.fold_left
      (fun acc (_name, _loc, entries) ->
        build_redefines_for_entries entries @ acc
      )
      []
      data_div.node.linkage_records
  in
  let redefines = ws_redefines @ linkage_redefines in

  (* Collect MAP-OF-declared identifiers from both WORKING-STORAGE
     and LINKAGE. Recurses into subordinates so a level-05
     MAP-OF inside a level-01 group is captured. *)
  let collect_map_fields entries =
    let rec scan acc entries =
      List.fold_left (fun acc e ->
        match e.node with
        | DataDescription d ->
            let acc =
              match d.map_of with
              | Some md -> (d.name, md) :: acc
              | None -> acc
            in
            scan acc d.subordinates
        | ConditionName _ -> acc
      ) acc entries
    in
    scan [] entries
  in
  let ws_map_fields = collect_map_fields data_div.node.working_storage in
  let linkage_map_fields =
    List.fold_left (fun acc (_name, _loc, entries) ->
      collect_map_fields entries @ acc
    ) [] data_div.node.linkage_records
  in
  let map_fields = ws_map_fields @ linkage_map_fields in

  (* USAGE DATA names hold raw Plutus Data values. Register them in
     the same table used by data-constr-field-data and MAP-OF DATA
     iteration so operand lifting/comparison does not wrap or unwrap
     them as bytestrings or integers. *)
  let rec mark_data_usage entries =
    List.iter (fun (entry : data_entry node) ->
      match entry.node with
      | DataDescription d ->
          if d.usage = Some Data then Utils.mark_data_bound d.name;
          mark_data_usage d.subordinates
      | ConditionName _ -> ())
      entries
  in
  mark_data_usage data_div.node.working_storage;
  List.iter (fun (_name, _loc, entries) -> mark_data_usage entries)
    data_div.node.linkage_records;

  (* SCRIPT-PARAMETERS binders (CBL-41) are raw-Data names: register
     them in the same table so operand lifting/comparison passes them
     through unwrapped, like the other USAGE DATA names. The uppercase
     form is registered too because the table is keyed by exact string;
     the reference itself resolves exactly (a case-only spelling is
     refused upstream as CBL-84). *)
  List.iter
    (fun (name, _loc) ->
       Utils.mark_data_bound name;
       Utils.mark_data_bound (String.uppercase_ascii name))
    script_params;

  (* CBL-77 (lane 39): snapshot the denotable DATA DIVISION
     declarations here — before [Linkage_role.explode_field_roots]
     (runs after the reference pre-pass, before procedure lowering)
     prepends its synthetic datum/redeemer role records, which share
     storage with the nested groups they alias and must never count
     as second declarations. *)
  let cbl77_decls =
    cbl77_collect_decls data_div.node.working_storage
      data_div.node.linkage_records
  in
  let ctx =
    {
      empty_context with
      linkage_fields;
      linkage_param_names;
      script_params;
      cbl77_decls;
      linkage_records = data_div.node.linkage_records;
      condition_values;
      redefines;
      working_storage_entries = data_div.node.working_storage;
      map_fields;
      iteration_binders = [];
      (* Fresh lane-37 first-use cell per compilation: [empty_context]
         is a single shared value, so its cell would otherwise leak a
         previous program's helper into this one. *)
      string_digits_use = ref None;
      (* Lane 95: a fresh datum-presence-probe cell per compilation,
         exactly as [string_digits_use] above. [empty_context] is a
         singleton, so without this a previous program's probe would
         leak into the next program compiled in the same process. *)
      datum_presence_probed = ref false;
      (* Lane 76 r8 (rule 5): a fresh reaching-representation cell per
         compilation, exactly as [string_digits_use] above.
         [empty_context] is a singleton, so without this a
         successful compilation's facts leak into the next program
         compiled in the same process (whose SELECT/REDEFINES reads
         consult the cell before their binder facts; review r7
         B6). *)
      lane76_value_repr = ref [];
      (* Lane 86 r12 (review r11 B2 follow-up): fresh take-cooperation
         cells per compilation, exactly as [lane76_value_repr]
         above. [empty_context] is a singleton, so without this a
         program that refuses mid-lowering (any guard raised with a
         loop sink pushed) leaks its sinks, records, flags, depth
         and deepest-take mark into the next program compiled in the
         same process — whose takes then see phantom enclosing loops
         (inflated gap/nesting) and refuse spuriously. The reg_CBL86
         suite compiles dozens of programs in one process, so the
         suite is where this bites. *)
      lane86_pending_checked = ref None;
      lane86_loop_flag = ref None;
      lane86_loop_single = ref false;
      lane86_arm_sinks = ref [];
      lane86_para_arms = ref [];
      lane86_arm_complex = ref false;
      lane86_outer_esc = ref None;
      lane86_take_below = ref 0;
      lane86_loop_depth = ref 0;
    }
  in

  (ctx, ws_vars)

(** Transform procedure division.

    The first paragraph (typically [MAIN-LOGIC]) is the entry point;
    its statements become the contract body. Every other paragraph
    has its body transformed into CPS once. PERFORM / PERFORM-THRU
    inside those bodies emit sentinel markers
    ([perform_marker name]) rather than splicing inline at that
    point — that lets paragraphs reference each other in any
    direction, including backward references that the previous
    REVERSE-source-order approach couldn't handle.

    Once all bodies are in hand a substitution pass replaces every
    marker with the actual body. Transitive references resolve in a
    single pass because each body in the map has itself already had
    its markers substituted.

    Inline splicing (not lambda application) is still necessary
    because COBOL paragraphs are imperative labels mutating shared
    state via TLet shadowing — encoding them as UPLC lambdas would
    require returning every mutated variable, which we don't yet
    thread. *)

(** Lane 59 r5 (controller ruling, fail-safe whitelist): conservative native-lift
    analysis.

    B1 (review r1): the r2 write-site marks made the mark mean "ever
    assigned Data", so a name MAIN leaves native (e.g. a WS COMP-5
    scalar overwritten by a native MOVE after a Data MOVE) was marked
    and a later lifted use passed a native where Data was expected
    ([Type mismatch: Expected data constant]), while the fault moved
    between valid inputs on the conditional variants. The required
    direction is NO behaviour regression vs MAIN on any program.

    Rule (W): a WORKING-STORAGE leaf scalar with an initial VALUE
    whose every PROCEDURE DIVISION occurrence (itself and every
    alias) is in a READ-ONLY WHITELIST position is native and is
    lifted at Data uses (the CU-129 fix: such a leaf holds its native
    init scalar); every other name keeps EXACTLY MAIN's representation
    and lowering. MAIN's declaration pass marks every [USAGE DATA]
    name and MAIN's lowering never marks at MOVE sites, so with both
    restored verbatim this analysis only SUBTRACTS the declaration
    mark from VALUE-initialised, read-only WS leaves, before Stage 1
    lowers any body. For programs with no such leaf nothing is
    subtracted and the output is byte-identical to MAIN.

    The whitelist (read-only positions) is listed on
    [unmark_native_ws_leaves] below. Any occurrence in any other
    position — any statement target, any write-position name, any
    alias occurrence outside the whitelist — keeps MAIN's mark. The
    check is a single pure pass over the AST: no fixpoint, no
    iteration cap (F2 holds by construction), monotone in the safe
    direction (names only kept).

    Fail-safe direction is deliberate and conservative: a name written
    anywhere keeps MAIN's blanket mark and reproduces MAIN at every
    lifted use, exactly like MAIN. Erring inclusive (a name kept
    marked) reproduces MAIN; erring exclusive would fault. A single
    name holding a native at one use and Data at another keeps MAIN's
    behaviour (double-wrap fault or accept, whichever MAIN does). *)
let unmark_native_ws_leaves ctx paragraph_bodies =
  (* FAIL-SAFE INVARIANT (lane 59 r5, controller ruling F1). A
     WORKING-STORAGE leaf loses MAIN's declaration Data mark ONLY IF it
     has an initial VALUE and EVERY occurrence of its name — and of
     every alias (REDEFINES-connected names and enclosing group
     parents, collected in [alias_set] below; qualified field/record
     counterparts match textually in the occurrence tests) — in the
     whole PROCEDURE DIVISION (every paragraph body, entry included)
     is in a position from the explicit READ-ONLY WHITELIST:

     - W1: MOVE / MOVE DISCLOSURE source operand (including nested
       FUNCTION arguments, array indices and qualified names inside
       the source);
     - W2: COMPUTE arithmetic expression operands (AEOperand leaves,
       AEBinary sides, LENGTH OF argument);
     - W3: ADD / SUBTRACT source operand;
     - W4: every condition operand (IF / EVALUATE WHEN / PERFORM UNTIL
       / SEARCH WHEN): comparison sides, 88-level tested names,
       CONTAINS / IN list and item operands, NOT / AND / OR recursion;
     - W5: EVALUATE subject identifier; WHEN value / range operands;
     - W6: EVALUATE MATCHING scrutinee;
     - W7: CALL USING arguments (BY REFERENCE is refused, so every
       USING argument is a by-value read);
     - W8: GOBACK RETURNING operand; DISPLAY operand;
     - W9: SET ... TO source operand;
     - W10: PERFORM VARYING FROM / BY operands; PERFORM TIMES count
       operand; PERFORM VARYING MAP map name;
     - W11: STRING sources and delimiters; UNSTRING source and
       delimiters;
     - W12: VALIDATE / ASSERT names and operands (pure observers: the
       lowering binds only fresh temporaries, never source names);
     - array indices and FUNCTION arguments are reads wherever they
       appear, including inside a destination array access.

     Any other occurrence keeps MAIN's mark:

     - every statement target (MOVE destinations, COMPUTE dest and
       extra dests, ADD / SUBTRACT dests, SET target, CALL RETURNING,
       PERFORM VARYING counter, PERFORM MAP key/value binders,
       EVALUATE MATCHING arm binders, STRING target / pointer,
       UNSTRING targets / pointer / tallying, SEARCH VARYING item,
       INSPECT tallying counter and REPLACING target);
     - MOVE CORRESPONDING record names, CALL dynamic-target names and
       PERFORM paragraph references (conservatively: not data reads);
     - any alias occurrence in any of those positions.

     The decision is a pure function of the AST: [bad_in_stmt] below
     is exhaustive over the statement type, so a future constructor
     breaks the build instead of slipping through unrecognised.
     Single pass, no fixpoint, no iteration cap — F2 holds by
     construction, there is no bound to hit, and any doubt keeps the
     mark. A name with an initial VALUE and only whitelisted read
     occurrences is the CU-129 class: it holds its native init scalar
     at every use, so operand lifting must wrap it. Local to one
     compilation; the global mark table is only selectively cleared
     below, never consulted (it still holds MAIN's blanket
     declaration marks at this point). *)
  let is_alias aliases name =
    List.exists (fun a -> same_ident a name) aliases
  in
  (* (child, parent) pairs for the whole WORKING-STORAGE hierarchy: an
     occurrence of a parent in a write position (e.g. a group MOVE
     destination) writes the leaf's storage. *)
  let ws_child_parent_pairs : (string * string) list =
    let rec walk ancestors entries acc =
      List.fold_left
        (fun acc entry ->
          match entry.node with
          | DataDescription d ->
              let acc =
                List.fold_left
                  (fun acc parent -> (d.name, parent) :: acc)
                  acc ancestors
              in
              walk (d.name :: ancestors) d.subordinates acc
          | ConditionName _ -> acc)
        acc entries
    in
    walk [] ctx.working_storage_entries []
  in
  let parents_of name =
    List.fold_left
      (fun acc (child, parent) ->
        if same_ident child name then parent :: acc else acc)
      [] ws_child_parent_pairs
  in
  (* Alias set of one name: itself, every enclosing group parent (a
     parent written anywhere writes this leaf), and the transitive
     REDEFINES closure (an alias write splices into shared storage).
     Union over duplicate spellings: over-approximating keeps MAIN's
     mark, never removes it. *)
  let alias_set name =
    let rec close acc work =
      match work with
      | [] -> acc
      | n :: rest ->
          if List.exists (same_ident n) acc then close acc rest
          else
            let neighbours =
              List.fold_left
                (fun neighbours (alias_name, (base_name, _)) ->
                  if same_ident alias_name n then base_name :: neighbours
                  else if same_ident base_name n then alias_name :: neighbours
                  else neighbours)
                [] ctx.redefines
            in
            close (n :: acc) (rest @ neighbours)
    in
    close [] (name :: parents_of name)
  in
  (* A destination operand disqualifies when an alias is its written
     base: bare name, array name, qualified field or record. Indices
     are reads (on the whitelist even inside a destination access). A
     FUNCTION-call destination is refused by lowering either way, so
     its treatment is unobservable; the function name is checked. *)
  let bad_in_dest_operand aliases dest =
    match dest with
    | OpIdentifier name -> is_alias aliases name
    | OpArrayAccess (arr, _) -> is_alias aliases arr
    | OpQualified (field, record) ->
        is_alias aliases field || is_alias aliases record
    | OpQualifiedMulti (field, records) ->
        is_alias aliases field || List.exists (is_alias aliases) records
    | OpQualifiedArray (field, record, _) ->
        is_alias aliases field || is_alias aliases record
    | OpFunctionCall (fname, _) -> is_alias aliases fname
    | OpLiteral _ | OpInteger _ | OpBool _ | OpDecimal _ -> false
  in
  let rec bad_in_perform aliases = function
    | PerformParagraph name -> is_alias aliases name
    | PerformThru { from_para; to_para } ->
        is_alias aliases from_para || is_alias aliases to_para
    | PerformVarying { varying; body; _ } ->
        is_alias aliases varying || bad_in_stmts aliases body
    | PerformUntil { body; _ } -> bad_in_stmts aliases body
    | PerformTimes { body; _ } -> bad_in_stmts aliases body
    | PerformVaryingMap { key_var; value_var; body; _ } ->
        is_alias aliases key_var || is_alias aliases value_var
        || bad_in_stmts aliases body
    | PerformTestAfter inner -> bad_in_perform aliases inner
  and bad_in_stmts aliases stmts =
    List.exists (fun s -> bad_in_stmt aliases s.node) stmts
  and bad_in_stmt aliases = function
    | IfStmt { then_stmts; else_stmts; _ } ->
        bad_in_stmts aliases then_stmts
        || (match else_stmts with
           | Some stmts -> bad_in_stmts aliases stmts
           | None -> false)
    | EvaluateStmt { when_clauses; when_other; _ } ->
        List.exists (fun (_, stmts) -> bad_in_stmts aliases stmts) when_clauses
        || (match when_other with
           | Some stmts -> bad_in_stmts aliases stmts
           | None -> false)
    | EvaluateMatchingStmt { arms; when_other; _ } ->
        List.exists
          (fun arm ->
            List.exists (is_alias aliases) arm.arm_binds
            || bad_in_stmts aliases arm.arm_stmts)
          arms
        || (match when_other with
           | Some stmts -> bad_in_stmts aliases stmts
           | None -> false)
    | PerformStmt perform -> bad_in_perform aliases perform
    | MoveStmt (_, dest) -> bad_in_dest_operand aliases dest
    | MoveDisclosureStmt (_, dest) -> bad_in_dest_operand aliases dest
    | MoveCorresponding (src_record, dest_record, _) ->
        is_alias aliases src_record || is_alias aliases dest_record
    | AddStmt { dest; on_size_error; not_on_size_error; _ } ->
        bad_in_dest_operand aliases dest
        || (match on_size_error with
           | Some stmts -> bad_in_stmts aliases stmts
           | None -> false)
        || (match not_on_size_error with
           | Some stmts -> bad_in_stmts aliases stmts
           | None -> false)
    | SubtractStmt { dest; on_size_error; not_on_size_error; _ } ->
        bad_in_dest_operand aliases dest
        || (match on_size_error with
           | Some stmts -> bad_in_stmts aliases stmts
           | None -> false)
        || (match not_on_size_error with
           | Some stmts -> bad_in_stmts aliases stmts
           | None -> false)
    | ComputeStmt { dest; extra_dests; on_size_error; not_on_size_error; _ } ->
        is_alias aliases dest
        || List.exists (is_alias aliases) extra_dests
        || (match on_size_error with
           | Some stmts -> bad_in_stmts aliases stmts
           | None -> false)
        || (match not_on_size_error with
           | Some stmts -> bad_in_stmts aliases stmts
           | None -> false)
    | InspectStmt { target; tallying; _ } ->
        is_alias aliases target || is_alias aliases tallying
    | InspectReplacingStmt { target; _ } -> is_alias aliases target
    | ValidateStmt _ -> false
    | AssertStmt _ -> false
    | RejectStmt _ -> false
    | RejectTransactionStmt _ -> false
    | GobackStmt _ -> false
    | AcceptStmt -> false
    | DisplayStmt _ -> false
    | ExitCircuitStmt -> false
    | ExitPerformStmt -> false
    | ExitPerformCycleStmt -> false
    | ContinueStmt -> false
    | StringStmt string_stmt ->
        is_alias aliases string_stmt.target
        || (match string_stmt.string_pointer with
           | Some pointer -> is_alias aliases pointer
           | None -> false)
    | UnstringStmt unstring_stmt ->
        List.exists (is_alias aliases) unstring_stmt.targets
        || (match unstring_stmt.unstring_pointer with
           | Some pointer -> is_alias aliases pointer
           | None -> false)
        || (match unstring_stmt.tallying with
           | Some tallying -> is_alias aliases tallying
           | None -> false)
    | SetStmt (SetIndex (name, _)) -> is_alias aliases name
    | SetStmt (SetCondition (name, _)) -> is_alias aliases name
    | SearchStmt (SearchBasic { varying; at_end; when_clauses; _ }) ->
        (match varying with
        | Some varying_name -> is_alias aliases varying_name
        | None -> false)
        || bad_in_stmts aliases at_end
        || List.exists
             (fun (_, stmts) -> bad_in_stmts aliases stmts)
             when_clauses
    | SearchStmt (SearchAll { at_end; when_clause; _ }) ->
        let _, stmts = when_clause in
        bad_in_stmts aliases at_end || bad_in_stmts aliases stmts
    | CallStmt call_stmt ->
        (match call_stmt.call_target with
        | CallLiteral _ -> false
        | CallIdentifier name -> is_alias aliases name)
        || (match call_stmt.returning with
           | Some result -> is_alias aliases result
           | None -> false)
  in
  (* Candidacy mirrors the r2 declaration condition exactly — tables,
     table members, MAP-OF names and non-leaves keep MAIN's mark — and
     adds the fail-safe gates: an initial VALUE (a valueless leaf has
     no native init scalar to preserve) and no REDEFINES involvement
     (an alias write splices into shared storage). Level-88 rows are
     condition names, never Data leaves. A candidate is unmarked only
     when no alias occurs outside the whitelist in any paragraph body
     AND no alias is installed by the environment ([env_bound] below:
     SELECT / CURRENT-* / LINKAGE / REFERENCE-INPUT / preamble names —
     lane 59 r6, controller ruling G1); any other case keeps EXACTLY
     MAIN's mark, hence MAIN's lowering. *)
  let redefined_names =
    List.fold_left
      (fun acc (alias_name, (base_name, _)) ->
        alias_name :: base_name :: acc)
      [] ctx.redefines
  in
  (* Lane 59 r6 (controller ruling G1): the installed-by-environment
     set. A WORKING-STORAGE leaf whose name — or any alias (a parent
     group or the REDEFINES closure in [alias_set]) — is bound by ANY
     environment/preamble/SELECT form holds the installed Data at
     runtime, not its native VALUE, however whitelisted its PROCEDURE
     DIVISION reads are; it keeps MAIN's mark. Computed from the same
     tables the lowering uses (all are installed on [ctx] before
     [transform_procedure] calls this pass):

     - [ctx.select_script_names]: SELECT ... ASSIGN TO SCRIPT-HASH /
       KEY-HASH / byte-constant (ASSET-NAME, POLICY-ID, DATUM-HASH,
       DATA) / ADDRESS — bound by [bind_script_hash],
       [bind_byte_string], [bind_selected_address] in
       [wrap_select_stmts];
     - [ctx.select_utxo_names]: SELECT ... ASSIGN TO UTXO-REFERENCE —
       bound by [bind_utxo_reference] in [wrap_select_stmts];
     - [ctx.reference_input_names]: SELECT ... ASSIGN TO
       REFERENCE-INPUT — bound to the inline datum by
       [bind_reference_input_lookup], wrapped by
       [wrap_reference_input_lookups] inside [generate_v3_preamble];
     - [ctx.script_params] names: SCRIPT-PARAMETERS — the leading
       entry binders ([params] in [transform_program_unlocked]);
     - [ctx.linkage_param_names]: the LINKAGE 01 record names (the
       ScriptContext record binds via [TLet (name, TVar "ctx")]);
     - every declared name inside [ctx.linkage_records] (nested
       included): bound by the preamble ([bind_declared_fields], the
       script-info walker binding [d.name], the boundary TLet reuse);
     - [ctx.linkage_pieces] names (context/txinfo/redeemer/script_info/
       datum): a subset of the LINKAGE names above, listed directly;
     - the CURRENT-* preamble literals bound in
       [generate_v3_preamble]: CURRENT-SPENDING-UTXO,
       CURRENT-POLICY-ID, CURRENT-CERT-INDEX, CURRENT-CERTIFICATE,
       CURRENT-STAKE-CRED, CURRENT-VOTER, CURRENT-PROPOSAL-INDEX,
       CURRENT-PROPOSAL.

     Deliberately absent: FILE SECTION / FD (the AST [data_division]
     has no file section) and OWN-INPUT (no such CABOL form; the own
     input is CURRENT-SPENDING-UTXO) — there is no binding site to
     list. Synthetic [v3_*] / fresh-var binders (txinfo caches,
     boundary vars, omitted-flag temps, walker temps) live in the
     freshened namespace no declared item can spell without literally
     naming it, so they contribute nothing. A new environment binding
     form added to the lowering must extend this set. Over-approx is
     the safe direction: an extra name only keeps MAIN's mark. *)
  let current_star_names =
    [ "CURRENT-SPENDING-UTXO"; "CURRENT-POLICY-ID"; "CURRENT-CERT-INDEX";
      "CURRENT-CERTIFICATE"; "CURRENT-STAKE-CRED"; "CURRENT-VOTER";
      "CURRENT-PROPOSAL-INDEX"; "CURRENT-PROPOSAL" ]
  in
  let pieces_names =
    List.filter_map
      (fun x -> x)
      [ ctx.linkage_pieces.context; ctx.linkage_pieces.txinfo;
        ctx.linkage_pieces.redeemer; ctx.linkage_pieces.script_info;
        ctx.linkage_pieces.datum ]
  in
  let rec linkage_names acc entries =
    List.fold_left
      (fun acc entry ->
        match entry.node with
        | DataDescription d -> linkage_names (d.name :: acc) d.subordinates
        | ConditionName cn -> cn.cn_name :: acc)
      acc entries
  in
  let linkage_declared =
    List.fold_left
      (fun acc (_, _, entries) -> linkage_names acc entries)
      [] ctx.linkage_records
  in
  let env_bound =
    ctx.select_script_names @ ctx.select_utxo_names @ ctx.reference_input_names
    @ List.map fst ctx.script_params
    @ ctx.linkage_param_names @ pieces_names @ linkage_declared
    @ current_star_names
  in
  let rec unmark_ws_entries ~in_table entries =
    List.iter
      (fun entry ->
        match entry.node with
        | DataDescription d ->
            let table_here = d.occurs <> None || d.occurs_dynamic in
            if
              d.usage = Some Data && (not table_here) && (not in_table)
              && d.map_of = None && d.subordinates = [] && d.level <> Level88
              && d.value <> None
              && (not
                    (List.exists
                       (fun n -> same_ident n d.name)
                       redefined_names))
            then (
              let aliases = alias_set d.name in
              (* Lane 59 r6 (G1): an environment-installed name (or
                 alias) holds installed Data at runtime — keep MAIN's
                 mark no matter how whitelisted its procedure reads
                 are. *)
              let env_shadowed =
                List.exists
                  (fun a -> List.exists (same_ident a) env_bound)
                  aliases
              in
              if
                (not env_shadowed)
                && not
                     (List.exists
                        (fun stmts -> bad_in_stmts aliases stmts)
                        paragraph_bodies)
              then Utils.unmark_data_bound d.name);
            unmark_ws_entries ~in_table:(in_table || table_here)
              d.subordinates
        | ConditionName _ -> ())
      entries
  in
  unmark_ws_entries ~in_table:false ctx.working_storage_entries

(* Lane 59 r5: the r3 Data-write collector and its fixpoint are removed;
   the fail-safe whitelist rule above replaces them. *)

(** Lane 86 r3 (review r2 F1): true when any ADD/SUBTRACT/COMPUTE in
    the program carries ON SIZE ERROR or NOT ON SIZE ERROR — including
    clauses nested in handler bodies, branches, SEARCH arms and inline
    loop bodies (the caller walks every paragraph). A clause nested
    anywhere marks the whole program for the WS-PIC-Data to group
    conversion; unlisted statement forms are reads for this pass
    (fail-closed: the conversion stays refused). *)
let rec lane86_stmts_have_size_clause stmts =
  List.exists lane86_stmt_has_size_clause stmts

and lane86_stmt_has_size_clause stmt =
  let in_opt = function
    | None -> false
    | Some stmts -> lane86_stmts_have_size_clause stmts
  in
  match stmt.node with
  | AddStmt { on_size_error; not_on_size_error; _ }
  | SubtractStmt { on_size_error; not_on_size_error; _ } ->
      Option.is_some on_size_error
      || Option.is_some not_on_size_error
      || in_opt on_size_error || in_opt not_on_size_error
  | ComputeStmt { on_size_error; not_on_size_error; _ } ->
      Option.is_some on_size_error
      || Option.is_some not_on_size_error
      || in_opt on_size_error || in_opt not_on_size_error
  | IfStmt { then_stmts; else_stmts; _ } ->
      lane86_stmts_have_size_clause then_stmts || in_opt else_stmts
  | EvaluateStmt { when_clauses; when_other; _ } ->
      List.exists
        (fun (_, stmts) -> lane86_stmts_have_size_clause stmts)
        when_clauses
      || in_opt when_other
  | EvaluateMatchingStmt { arms; when_other; _ } ->
      List.exists
        (fun arm -> lane86_stmts_have_size_clause arm.arm_stmts)
        arms
      || in_opt when_other
  | PerformStmt perform -> lane86_perform_has_size_clause perform
  | SearchStmt (SearchBasic { at_end; when_clauses; _ }) ->
      lane86_stmts_have_size_clause at_end
      || List.exists
           (fun (_, stmts) -> lane86_stmts_have_size_clause stmts)
           when_clauses
  | SearchStmt (SearchAll { at_end; when_clause; _ }) ->
      lane86_stmts_have_size_clause at_end
      || lane86_stmts_have_size_clause (snd when_clause)
  | _ -> false

and lane86_perform_has_size_clause = function
  | PerformParagraph _ | PerformThru _ -> false
  | PerformVarying { body; _ } | PerformUntil { body; _ }
  | PerformTimes { body; _ } | PerformVaryingMap { body; _ } ->
      lane86_stmts_have_size_clause body
  | PerformTestAfter inner -> lane86_perform_has_size_clause inner

let transform_procedure ctx proc_div =
  (* Lane 69 r7: the flow-scope records below belong to this lowering
     only (the pre-pass never records; lowering order gives the
     diagnostic order even when a paragraph is lowered more than
     once). *)
  Utils.cbl84_tables_clear ();
  let paragraphs = proc_div.node.paragraphs in
  match paragraphs with
  | [] -> Utils.mk_value VUnit
  | first :: rest ->
      (* Lane 40 P2: snapshot every paragraph's statement list (entry
         paragraph included) before Stage 1 lowers any body, so
         loop-accumulator collection can gather writes of PERFORMed
         paragraphs transitively. Read-only for lowering; no term
         effect by itself. *)
      let para_stmts =
        List.map
          (fun (para : paragraph node) ->
            (para.node.name, List.concat para.node.sentences))
          paragraphs
      in
      let ctx =
        { ctx with
          paragraph_stmts = para_stmts;
          (* Lane 86 r3 (review r2 F1): the WS-PIC-Data to group
             conversion applies only to programs carrying a SIZE
             ERROR clause somewhere. *)
          lane86_has_size_clause =
            lane86_stmts_have_size_clause
              (List.concat_map (fun (_, stmts) -> stmts) para_stmts) }
      in
      (* Lane 59 r3 (option A): drop declaration marks from WS leaf
         scalars with no Data-valued write anywhere (fixed point over
         the whole program, entry paragraph included) before Stage 1
         lowers any body — see [unmark_native_ws_leaves]. Names with
         a Data-valued write keep EXACTLY MAIN's marks, hence MAIN's
         lowering. *)
      unmark_native_ws_leaves ctx
        (List.map (fun (_, stmts) -> stmts) ctx.paragraph_stmts);
      (* Lane 76 r7: paragraphs lower once each, in source order,
         but execute in PERFORM order from any site — a paragraph
         body must not observe another paragraph's writes (that
         would claim a value no execution at that site sees). Drop
         every program-wide write — including internal _q_ leaf
         bindings (the CORRESPONDING, group-byte and SET-parent
         paths record them under the same keys the qualified reads
         consult) — every loop/binder spelling and every REDEFINES
         base before lowering each paragraph or the entry;
         straight-line writes inside re-record. The cross-site join
         is Unknown (main's behaviour); the snapshot returns
         afterwards so paragraphs never leak into each other. Inert
         until the r7 consumers read the cell. *)
      let lane76_para_drop =
        let all_stmts =
          List.concat_map (fun (_, stmts) -> stmts) ctx.paragraph_stmts
        in
        let writes =
          Transform_perform.collect_body_mutations
            ~condition_values:ctx.Transform_context.condition_values
            ~set_parent:(Transform_expr.set_condition_write_name ctx)
            ~ctx ~include_map_binders:true ~include_handler_bodies:true
            ~include_arm_binders:true ~include_search_indices:true
            ~include_string_aux:true all_stmts
        in
        let binders = List.map fst ctx.lane34_rebind_counts in
        let bases =
          List.map (fun (_, (base, _)) -> base) ctx.redefines
        in
        (* Lane 86 r3 (review r2 F6, para stale facts): the paragraph
           entry guard must also cover names no paragraph writes. A
           stale preamble precise fact (an integer VALUE scalar the
           caller will hold as Data) otherwise survives in the take
           ends, where the use-site loop-entry refinement cannot
           override it. Invalidate every currently recorded key too,
           so take ends carry [Unknown] (fillable at the use site).
           The guard restores afterwards, so entry lowering is
           unaffected; names the paragraph writes re-establish
           precise facts during its own lowering. *)
        let stale_keys = List.map fst !(ctx.lane76_value_repr) in
        List.sort_uniq String.compare (writes @ binders @ bases @ stale_keys)
      in
      let lane76_guard_para lower =
        let saved = Transform_context.lane76_snapshot_repr ctx in
        List.iter
          (Transform_context.lane76_invalidate_name_for_writes ctx)
          lane76_para_drop;
        let result = lower () in
        Transform_context.lane76_restore_repr ctx saved;
        result
      in
      (* Stage 1: transform every non-entry paragraph body in
         source order. Each body may contain unresolved
         [perform_marker name] sentinels. *)
      let raw_bodies =
        List.map (fun (para : paragraph node) ->
          let stmts = List.concat para.node.sentences in
          (* Z2: a paragraph body is a top-level statement list. *)
          (* Lane 86 r3 (review r2 F6): arm-record sink for the
             paragraph lowering; exactly one top-level split lands
             in the paragraph table for single-PERFORM loop exits. *)
          let sink =
            Transform_perform.lane86_para_sink_push ctx para.node.name
          in
          let body =
            lane76_guard_para (fun () -> transform_stmts ctx stmts)
          in
          Transform_perform.lane86_para_sink_pop ctx para.node.name stmts
            sink;
          (para.node.name, body)
        ) rest
      in
      (* DEBT-D9 step 1: default-off per-paragraph size diagnostic.
         Pure arithmetic over the stage-1 bodies (no fresh names, no
         reorder), so default output is unchanged. *)
      let () =
        Transform_perform.maybe_report_paragraph_sizes
          ~paragraph_names:ctx.paragraph_names ~raw_bodies
          ~entry_stmts:(List.concat first.node.sentences)
      in
      (* Stage 2: resolve markers within each paragraph body using
         the rest of the map. Iterate until no body changes — chains
         of backward references converge after at most N iterations
         where N is the number of paragraphs. Detects cycles via
         iteration cap. *)
      let max_iters = max 4 (4 * List.length raw_bodies) in
      let rec find_marker_loc enclosing = function
        | Cps_ast.TLocated (loc, inner) -> (
            match find_marker_loc (Some loc) inner with
            | Some _ as found -> found
            | None -> Some loc)
        | Cps_ast.TVar v -> (
            match Transform_perform.perform_marker_name v with
            | Some _ -> enclosing
            | None -> None)
        | Cps_ast.TLet (_, e, b) -> (
            match find_marker_loc enclosing e with
            | Some _ as found -> found
            | None -> find_marker_loc enclosing b)
        | Cps_ast.TLetCont (_, _, c, a) -> (
            match find_marker_loc enclosing c with
            | Some _ as found -> found
            | None -> find_marker_loc enclosing a)
        | Cps_ast.TApp (f, args) ->
            List.fold_left
              (fun acc arg ->
                match acc with
                | Some _ -> acc
                | None -> find_marker_loc enclosing arg)
              (find_marker_loc enclosing f)
              args
        | Cps_ast.TContApp (_, args) ->
            List.fold_left
              (fun acc arg ->
                match acc with
                | Some _ -> acc
                | None -> find_marker_loc enclosing arg)
              None args
        | Cps_ast.TPrimApp (_, args, _) ->
            List.fold_left
              (fun acc arg ->
                match acc with
                | Some _ -> acc
                | None -> find_marker_loc enclosing arg)
              None args
        | Cps_ast.TIf (c, th, el) -> (
            match find_marker_loc enclosing c with
            | Some _ as found -> found
            | None -> (
                match find_marker_loc enclosing th with
                | Some _ as found -> found
                | None -> find_marker_loc enclosing el))
        | Cps_ast.TSelect (e, _) -> find_marker_loc enclosing e
        | Cps_ast.THalt inner -> find_marker_loc enclosing inner
        | Cps_ast.TConstr (_, fields) ->
            List.fold_left
              (fun acc arg ->
                match acc with
                | Some _ -> acc
                | None -> find_marker_loc enclosing arg)
              None fields
        | Cps_ast.TCase (s, branches) -> (
            match find_marker_loc enclosing s with
            | Some _ as found -> found
            | None ->
                List.fold_left
                  (fun acc arg ->
                    match acc with
                    | Some _ -> acc
                    | None -> find_marker_loc enclosing arg)
                  None branches)
        | Cps_ast.TValue _ | Cps_ast.TError _ -> None
      in
      let rec resolve_fixpoint iter bodies =
        if iter <= 0 then
          let culprit, loc_opt =
            match
              List.find_opt
                (fun (_, b) -> Transform_perform.contains_marker b)
                bodies
            with
            | Some (name, body) -> (name, find_marker_loc None body)
            | None -> (
                match bodies with
                | (name, body) :: _ -> (name, find_marker_loc None body)
                | [] -> ("<unknown>", !Utils.current_stmt_loc))
          in
          let loc =
            match loc_opt with
            | Some _ as l -> l
            | None -> !Utils.current_stmt_loc
          in
          Error.raise_located loc
            (Printf.sprintf
               "PERFORM paragraph reference does not converge (possible                 cycle between paragraph definitions; stuck at PERFORM of                 %s)"
               culprit)
        else
          let progressed = ref false in
          let next =
            List.map (fun (n, b) ->
              let b', ch = Transform_perform.substitute_paragraph_markers bodies b in
              if ch then progressed := true;
              (n, b')
            ) bodies
          in
          if !progressed then resolve_fixpoint (iter - 1) next else next
      in
      (* DEBT-D9 hybrid: select paragraphs to compile to ONE shared
         function (reached from 2+ sites and pasted above budget).
         Empty selection takes today's path byte-identically. *)
      let entry_stmts = List.concat first.node.sentences in
      let para_stmts =
        List.map (fun (para : paragraph node) ->
          (para.node.name, List.concat para.node.sentences)
        ) rest
      in
      let selection =
        Transform_perform.select_functions ~ctx ~para_stmts
          ~raw_bodies ~entry_stmts
      in
      (* Paste reasons surface on stderr only under the explicit
         opt-in (user ruling 25): a punted over-budget paragraph keeps
         today's expansion behaviour, and UPLC bytes are unaffected. *)
      Transform_perform.maybe_report_punts selection.punts;
      (* Lane 86 r23: a PERFORM-cycle member failing a guard cannot
         paste, so it is a located refusal naming the cycle (never an
         unlocated "does not converge", never a hang). *)
      (match selection.rec_refusals with
       | [] -> ()
       | (name, reason) :: _ ->
           let cycle =
             match List.assoc_opt name selection.scc_info with
             | Some members -> members
             | None -> [ name ]
           in
           let path =
             match cycle with
             | [] -> name
             | first :: _ -> String.concat " -> " (cycle @ [ first ])
           in
           let all_stmts =
             entry_stmts @ List.concat_map snd para_stmts
           in
           let sites =
             Transform_perform.perform_site_locs ctx.paragraph_names
               all_stmts
           in
           let at =
             match
               List.find_opt (fun (t, _) -> List.mem t cycle) sites
             with
             | Some (_, loc) -> Some loc
             | None -> (
                 match List.assoc_opt name para_stmts with
                 | Some (s :: _) -> Some s.loc
                 | _ -> !Utils.current_stmt_loc)
           in
           Error.raise_located at
             (Printf.sprintf
                "PERFORM cycle (%s): paragraph %s cannot use the shared \
                 call/return path: %s. Recursive PERFORM needs every \
                 cycle member on that path."
                path name reason));
      (match selection.funcs with
      | [] ->
          (* Lane 86 r38 (review r37 B7'): repair lane-86 joins over each
             still-marked paragraph body before the fixpoint substitution
             below pastes them into each other, and over the entry body
             before it receives the resolved paragraphs (r37 B7). A
             receiver stored by an exact-path COMPUTE (or an ON/NOT ON
             SIZE ERROR arm) and read only inside a PERFORMed paragraph
             is invisible to the join's parameter set (the marker is the
             parameter, not the receiver) and post-substitution repair
             cannot see it either (loop-gated since r36, and bound to
             in-term binders). Expand body markers through the
             transitive reads and arm markers through the transitive
             writes, counting preamble-bound WORKING-STORAGE names as
             bound above. Marker-free bodies skip the pass entirely, so
             they keep today's term physically unchanged. *)
          let tables =
            lazy
              (let reads_tbl =
                 Transform_perform.transitive_reads ctx.paragraph_names
                   para_stmts raw_bodies ctx
               in
               let writes_tbl =
                 Transform_perform.transitive_writes ctx.paragraph_names
                   para_stmts ctx.condition_values
               in
               (* Marker names are definition-site spellings up to case;
                  the transitive tables are keyed by paragraph-table
                  spellings — exact hit first, case-insensitive
                  fallback (values keep their exact lowered spelling). *)
               let lookup tbl name =
                 match Hashtbl.find_opt tbl name with
                 | Some _ as found -> found
                 | None ->
                     Hashtbl.fold
                       (fun k v acc ->
                         match acc with
                         | Some _ -> acc
                         | None ->
                             if Transform_expr.same_ident k name then
                               Some v
                             else None)
                       tbl None
               in
               ( Some (lookup reads_tbl),
                 Some (lookup writes_tbl) ))
          in
          let repair_marked body =
            if Transform_perform.contains_marker body then (
              let marker_reads, marker_writes = Lazy.force tables in
              Transform_perform.repair_lane86_joins []
                ~repair_bound:
                  (Transform_perform.preamble_ws_bound_names ctx)
                ~marker_reads ~marker_writes body)
            else body
          in
          let raw_bodies =
            List.map (fun (n, b) -> (n, repair_marked b)) raw_bodies
          in
          let resolved_bodies = resolve_fixpoint max_iters raw_bodies in
          (* Lane 41 r10, K4: always-on H1 guard on each resolved paragraph
             (with its name for a located refusal) before entry splicing. *)
          List.iter
            (fun (n, b) -> Transform_perform.assert_no_halt_erase ~para:n b)
            resolved_bodies;
          (* Stage 3: transform the entry paragraph and substitute its
             markers using the fully-resolved body map. *)
          (* Z2: the entry paragraph is a top-level statement list. *)
          (* Lane 76 r8 (rule 2): the entry lowers under the preamble
             state, NOT the paragraph guard. The program starts here,
             so the preamble facts are exact (nothing ran before
             them); the invalidate-all guard would shadow them with
             Unknown for the whole entry and kill one-armed joins
             (a name kept on the untaken path would lose its proven
             preamble fact). Paragraph bodies keep the guard: they
             are callable from anywhere, so Unknown stays their
             join-safe entry fallback. *)
          let entry_body = transform_stmts ctx entry_stmts in
          (* Lane 86 r37 (B7) / r38 (B7'): the same still-marked repair
             over the entry body before substitution pastes the
             resolved paragraphs into it (see above). *)
          let entry_body = repair_marked entry_body in
          let final_body, _ = Transform_perform.substitute_paragraph_markers resolved_bodies entry_body in
          (* Lane 86 r34 (review r33 B2): the main entry body never passes
             through marker resolution, so repair its lane-86 joins here:
             a join whose arm stores a loop-carried name the body reads
             must carry that name as a parameter. No shared functions are
             in scope (all markers are substituted above), so [find] is
             empty.
             Lane 86 r36 (review r35 B6): the repair also grows a
             parameter on straight-line EVALUATE/IF joins with no loop
             in scope (DeFi bloat: amm_demo 558 -> 800 flat bytes and
             friends). It only fixes loop-carried stores, so skip
             loop-free entry bodies entirely. *)
          let final_body =
            if Transform_perform.entry_has_loop final_body then
              Transform_perform.repair_lane86_joins [] final_body
            else final_body
          in
          (* Lane 41 r10, K4: always-on H1 guard on the final body. *)
          Transform_perform.assert_no_halt_erase final_body;
          (* Lane 69 r7: post-splice flow-scope CBL-84 (controller
             ruling 2026-11-12) — records only during this lowering
             (cleared below), so the diagnostic is in lowering order. *)
          (* Lane 69 r13: literal-dead binders in the final
             (possibly pasted) body, before the walk reads them. *)
          Transform_perform.cbl84_collect_dead_binders final_body;
          Transform_expr.check_cbl84_flow_scope ctx final_body;
          final_body
      | funcs ->
          (* Hybrid path: Phase A splices pasted paragraphs only
             (function markers survive); Phase B turns function
             markers into calls. Only programs with an over-budget
             paragraph — or the test-only budget override — come
             here, so there is no identity constraint on this path. *)
          let func_names =
            List.map
              (fun (s : Transform_perform.func_spec) -> s.pname)
              funcs
          in
          (* Lane 86 r3 (review r2 F6): shared functions keep their
             flags inside the function — drop their paragraph-table
             entries so no loop exit selects on them. *)
          ctx.lane86_para_arms :=
            List.filter
              (fun (n, _) -> not (List.mem n func_names))
              !(ctx.lane86_para_arms);
          let para_callees =
            List.map
              (fun (name, stmts) ->
                (name, Transform_perform.direct_callees
                  ctx.paragraph_names stmts))
              para_stmts
          in
          let trans_tbl =
            Transform_perform.transitive_writes ctx.paragraph_names
              para_stmts ctx.condition_values
          in
          let func_writes =
            List.map
              (fun (s : Transform_perform.func_spec) ->
                (s.pname, Hashtbl.find trans_tbl s.pname))
              funcs
          in
          let ctx_ext =
            { ctx with
              paragraph_function_writes = func_writes;
              paragraph_callees = para_callees }
          in
          (* Pasted paragraphs: keep stage-1 bodies, except those
             whose loops transitively call a function (their loops
             need the extended threading). *)
          let pasted_bodies =
            List.filter_map
              (fun (para : paragraph node) ->
                let name = para.node.name in
                if List.mem name func_names then None
                else
                  let stmts = List.concat para.node.sentences in
                  if Transform_perform.paragraph_needs_retransform
                       ~paragraph_names:ctx.paragraph_names
                       ~func_names ~para_callees stmts
                  then
                    (* Lane 86 r3 (review r2 F6): arm-record sink
                       for the retransform (same table rule). *)
                    let sink =
                      Transform_perform.lane86_para_sink_push ctx_ext name
                    in
                    let body =
                      lane76_guard_para
                        (fun () -> transform_stmts ctx_ext stmts)
                    in
                    Transform_perform.lane86_para_sink_pop ctx_ext name
                      stmts sink;
                    Some (name, body)
                  else Some (name, List.assoc name raw_bodies))
              rest
          in
          (* Lane 86 r38 (review r37 B7'): same still-marked repair as
             the pasted path over each pasted body before the fixpoint
             substitution below inlines them into each other (a receiver
             stored by an exact-path COMPUTE, read only inside a
             PERFORMed pasted paragraph, is invisible to the join
             otherwise), and over the hybrid entry body before pasted
             paragraphs splice into it. Markers naming shared functions
             fall back to the transitive tables here; the
             shared-function resolution below re-repairs with the exact
             signatures. Marker-free bodies skip the pass entirely. *)
          let hybrid_tables =
            lazy
              (let reads_tbl =
                 Transform_perform.transitive_reads ctx.paragraph_names
                   para_stmts raw_bodies ctx
               in
               let lookup tbl name =
                 match Hashtbl.find_opt tbl name with
                 | Some _ as found -> found
                 | None ->
                     Hashtbl.fold
                       (fun k v acc ->
                         match acc with
                         | Some _ -> acc
                         | None ->
                             if Transform_expr.same_ident k name then
                               Some v
                             else None)
                       tbl None
               in
               ( Some (lookup reads_tbl),
                 Some (lookup trans_tbl) ))
          in
          let hybrid_repair_marked body =
            if Transform_perform.contains_marker body then (
              let marker_reads, marker_writes = Lazy.force hybrid_tables in
              Transform_perform.repair_lane86_joins []
                ~repair_bound:
                  (Transform_perform.preamble_ws_bound_names ctx_ext)
                ~marker_reads ~marker_writes body)
            else body
          in
          let pasted_bodies =
            List.map
              (fun (n, b) -> (n, hybrid_repair_marked b))
              pasted_bodies
          in
          let resolved_pasted = resolve_fixpoint max_iters pasted_bodies in
          (* Function paragraphs (topological order: callees first):
             re-transform with parameter shadowing, splice pasted
             callees, route exits through the return continuation,
             resolve nested function markers.
             Lane 86 r23: the entry table is TOTAL (every selected
             spec, single or cycle member) before any body is built.
             Topological order still emits callees outermost, but a
             cycle group's external callees can sort after the group
             (DFS order depends on the cycle's own edges); resolving
             the group against a partial table would leave that
             callee's marker in the dispatch, and the halt guard reads
             an unresolved marker as may-halt. Singles are unaffected
             (their markers only name earlier callees). *)
          (* Lane 86 r23: one PERFORM cycle as a single recursive
             function. All members share the union signature; the body
             is one [fix] over the tag dispatch with WORKING-STORAGE
             threaded as state. The shared name is [TLet]-aliased to
             the fix self binder inside, so member bodies (built with
             the ordinary chunk/resolve machinery, every cycle marker
             resolving to a call) target it directly; external calls
             target the shared name. Sequential-chunk helpers are bound
             inside the fix (under the alias) so recursive calls inside
             them stay in scope. *)
          (* Total entry table (see note above): every selected spec's
             pasted splice, computed once before any body build. *)
          let all_entries =
            List.map
              (fun (spec : Transform_perform.func_spec) ->
                let raw = List.assoc spec.pname raw_bodies in
                let splice_body, _ =
                  Transform_perform.substitute_paragraph_markers
                    resolved_pasted raw
                in
                ({ spec; splice_body } : Transform_perform.func_entry))
              funcs
          in
          let build_group
              (group : Transform_perform.scc_group) tab lams =
            let rep = List.hd group.gspecs in
            let member_entries =
              List.filter
                (fun (e : Transform_perform.func_entry) ->
                  List.mem e.spec.pname group.gmembers)
                all_entries
            in
            let fn_ctx =
              { ctx_ext with
                local_overrides =
                  List.map
                    (fun v ->
                      ( v,
                        ( v,
                          Transform_expr.binding_kind_of ctx_ext v ) ))
                    rep.overrides
                  @ ctx_ext.local_overrides }
            in
            let kapp =
              Transform_perform.return_app group.gkname rep.results
            in
            let build_member_chunk
                (spec : Transform_perform.func_spec) chunk_stmts =
              lane76_guard_para (fun () ->
              List.iter
                (Transform_context.lane76_invalidate_name_for_writes ctx)
                spec.overrides;
              let body =
                transform_stmts_with_tail ~cps_tail:kapp fn_ctx
                  chunk_stmts
              in
              let body, _ =
                Transform_perform.substitute_paragraph_markers
                  resolved_pasted body
              in
              (* Lane 86 r26 (review r22 B4): thread the return
                 continuation into every loop exit in every
                 conditional arm. *)
              let body =
                Transform_perform.thread_shared_tail
                  ~site:"shared-body-tail" body kapp
              in
              let resolved =
                Transform_perform.resolve_function_markers ~ctx:ctx_ext
                  ~funcs:(member_entries @ tab) ~top_hole:(Some kapp)
                  ~seed:(group.gtag :: spec.params @ [ spec.kname ])
                  ~repair_bound:
                    (Transform_perform.preamble_ws_bound_names ctx_ext)
                  ~scc_info:selection.scc_info body
              in
              let chunk_loc =
                match chunk_stmts with
                | s :: _ -> Some s.loc
                | [] -> None
              in
              Transform_perform.assert_shared_body_returns
                ~para:spec.pname ~khead:spec.kname chunk_loc resolved;
              resolved)
            in
            (* Split one member's statements into sequential chunk
               bodies, each ending in [kapp] — the same splitter the
               single path uses. *)
            let rec chunk_member
                (spec : Transform_perform.func_spec) = function
              | [] -> []
              | [ _ ] as single -> [ build_member_chunk spec single ]
              | chunk_stmts ->
                  let body = build_member_chunk spec chunk_stmts in
                  if
                    Transform_perform.cps_node_count body
                    <= Transform_perform.function_body_chunk_nodes
                  then [ body ]
                  else
                    let n = List.length chunk_stmts / 2 in
                    let left, right =
                      ( List.filteri (fun i _ -> i < n) chunk_stmts,
                        List.filteri (fun i _ -> i >= n) chunk_stmts )
                    in
                    chunk_member spec left @ chunk_member spec right
            in
            (* One member's dispatch branch: a single chunk as-is, or
               sequential helpers (non-recursive, same signature)
               chained over [kapp]. Helpers are bound inside the fix
               (under the self alias) so recursive calls in them stay
               in scope. *)
            let member_branch (spec : Transform_perform.func_spec) =
              let stmts = List.assoc spec.pname para_stmts in
              let para_loc =
                match stmts with
                | s :: _ -> Some s.loc
                | [] -> None
              in
              match chunk_member spec stmts with
              | [ body ] -> ([], body, para_loc)
              | bodies ->
                  let helper_pairs =
                    List.map
                      (fun chunk_body ->
                        let hname =
                          fresh_var
                            ("__cabol_perf_chunk_" ^ spec.pname)
                        in
                        (match para_loc with
                         | Some loc ->
                             Hashtbl.replace Utils.fresh_var_locs hname
                               loc
                         | None -> ());
                        let hspec =
                          { spec with fname = hname; stag = None }
                        in
                        let hlam =
                          Transform_perform.nest_lambdas
                            (spec.params @ [ spec.kname ])
                            chunk_body
                        in
                        Hashtbl.replace Utils.cbl84_func_body_occs
                          hname
                          (Transform_perform.cbl84_collect_body_occs
                             ~kname:spec.kname ~results:hspec.results
                             hlam);
                        (hspec, hlam))
                      bodies
                  in
                  let main_body =
                    List.fold_right
                      (fun (hspec, _) acc ->
                        Transform_perform.build_call ~ctx:ctx_ext
                          ?site:para_loc hspec acc)
                      helper_pairs kapp
                  in
                  (* Lane 86 r26: the assembled chain ends in the
                     return application by construction; refuse
                     rather than emit a unit body. *)
                  Transform_perform.assert_shared_body_returns
                    ~para:spec.pname ~khead:spec.kname para_loc
                      main_body;
                  (helper_pairs, main_body, para_loc)
            in
            let branches =
              List.map member_branch group.gspecs
            in
            let helpers =
              List.concat_map
                (fun (hs, _, _) -> hs)
                branches
            in
            let tagged =
              List.mapi
                (fun i (_, body, loc) -> (i, body, loc))
                branches
            in
            let dispatch =
              Transform_perform.build_scc_dispatch ~tagvar:group.gtag
                tagged
            in
            let with_helpers =
              List.fold_right
                (fun ((hspec : Transform_perform.func_spec), hlam) acc ->
                  TLet (hspec.fname, hlam, acc))
                helpers dispatch
            in
            (* The shared name aliases the fix self binder inside, so
               every member-body call targets it directly. *)
            let aliased =
              TLet (group.gname, TVar group.gself, with_helpers)
            in
            let lam =
              TApp
                ( mk_value (VBuiltin "fix"),
                  [
                    TApp
                      ( mk_value (VBuiltin "lambda"),
                        [
                          mk_var group.gself;
                          Transform_perform.nest_lambdas
                            (group.gtag :: rep.params @ [ rep.kname ])
                            aliased;
                        ] );
                  ] )
            in
            Hashtbl.replace Utils.cbl84_func_body_occs group.gname
              (Transform_perform.cbl84_collect_body_occs
                 ~kname:group.gkname ~results:rep.results lam);
            (member_entries @ tab, (rep, lam) :: lams)
          in
          (* Lane 86 r23: build order for emission. Without groups this
             is exactly [funcs] (today's order, byte-identical). With
             groups, order the condensation (singles + groups)
             topologically — DFS post-order from first-appearance
             order — so every item builds after its external callees;
             a group whose ordinary callee sorts after it (DFS order
             depends on the cycle's own edges) would otherwise emit
             outside that callee's binding. *)
          let build_order =
            if selection.groups = [] then
              List.map
                (fun (s : Transform_perform.func_spec) -> `Single s)
                funcs
            else begin
              let group_of_member
                  : (string, Transform_perform.scc_group) Hashtbl.t =
                Hashtbl.create 8
              in
              List.iter
                (fun (g : Transform_perform.scc_group) ->
                  List.iter
                    (fun m -> Hashtbl.replace group_of_member m g)
                    g.gmembers)
                selection.groups;
              let items = ref [] in
              let seen = Hashtbl.create 16 in
              let note it k =
                if not (Hashtbl.mem seen k) then (
                  Hashtbl.replace seen k ();
                  items := it :: !items)
              in
              List.iter
                (fun (s : Transform_perform.func_spec) ->
                  match Hashtbl.find_opt group_of_member s.pname with
                  | Some g -> note (`Group g) ("g:" ^ g.gname)
                  | None -> note (`Single s) ("s:" ^ s.pname))
                funcs;
              let items = List.rev !items in
              let callees_of_item = function
                | `Single (s : Transform_perform.func_spec) -> (
                    match List.assoc_opt s.pname para_stmts with
                    | Some ss ->
                        Transform_perform.direct_callees
                          ctx.paragraph_names ss
                    | None -> [])
                | `Group (g : Transform_perform.scc_group) ->
                    List.concat_map
                      (fun m ->
                        match List.assoc_opt m para_stmts with
                        | Some ss ->
                            Transform_perform.direct_callees
                              ctx.paragraph_names ss
                        | None -> [])
                      g.gmembers
              in
              let item_of_pname n =
                match Hashtbl.find_opt group_of_member n with
                | Some g -> Some (`Group g)
                | None -> (
                    match
                      List.find_opt
                        (fun (s : Transform_perform.func_spec) ->
                          s.pname = n)
                        funcs
                    with
                    | Some s -> Some (`Single s)
                    | None -> None)
              in
              let visited = Hashtbl.create 16 in
              let ordered = ref [] in
              let rec visit (it : [ `Single of Transform_perform.func_spec
                                   | `Group of Transform_perform.scc_group ]
                  ) =
                let k =
                  match it with
                  | `Single (s : Transform_perform.func_spec) ->
                      "s:" ^ s.pname
                  | `Group (g : Transform_perform.scc_group) ->
                      "g:" ^ g.gname
                in
                if not (Hashtbl.mem visited k) then begin
                  Hashtbl.replace visited k ();
                  List.iter
                    (fun d ->
                      match item_of_pname d with
                      | Some dit ->
                          let dk =
                            match dit with
                            | `Single (s : Transform_perform.func_spec) ->
                                "s:" ^ s.pname
                            | `Group (g : Transform_perform.scc_group) ->
                                "g:" ^ g.gname
                          in
                          if dk <> k then visit dit
                      | None -> ())
                    (List.sort_uniq String.compare
                       (callees_of_item it));
                  ordered := it :: !ordered
                end
              in
              List.iter visit items;
              List.rev !ordered
            end
          in
          let func_tab, func_lams =
            List.fold_left
              (fun (tab, lams) -> function
                | `Group group -> build_group group tab lams
                | `Single (spec : Transform_perform.func_spec) ->
                    let stmts = List.assoc spec.pname para_stmts in
                let fn_ctx =
                  { ctx_ext with
                    local_overrides =
                      List.map
                        (fun v ->
                          (* Function parameters hold their argument
                             values: the shadowed binding's kind in the
                             installing context (R5 round-5 ONE
                             DERIVATION). *)
                          ( v,
                            ( v,
                              Transform_expr.binding_kind_of ctx_ext
                                v ) ))
                        spec.overrides
                      @ ctx_ext.local_overrides }
                in
                let kapp =
                  Transform_perform.return_app spec.kname spec.results
                in
                let raw = List.assoc spec.pname raw_bodies in
                let splice_body, _ =
                  Transform_perform.substitute_paragraph_markers
                    resolved_pasted raw
                in
                let entry : Transform_perform.func_entry =
                  { spec; splice_body }
                in
                (* One resolved chunk body ending in [kapp]. *)
                let build_chunk chunk_stmts =
                  lane76_guard_para (fun () ->
                  (* Lane 76 r7: function parameters hold their
                     argument values, which vary by call site — a
                     shared chunk binds no site's representation. *)
                  List.iter
                    (Transform_context.lane76_invalidate_name_for_writes
                       ctx)
                    spec.overrides;
                  let body =
                    transform_stmts_with_tail ~cps_tail:kapp
                      fn_ctx chunk_stmts
                  in
                  let body, _ =
                    Transform_perform.substitute_paragraph_markers
                      resolved_pasted body
                  in
                  (* Lane 86 r26 (review r22 B4): thread the return
                     continuation into every loop exit in every
                     conditional arm. *)
                  let body =
                    Transform_perform.thread_shared_tail
                      ~site:"shared-body-tail" body kapp
                  in
                  let resolved =
                    Transform_perform.resolve_function_markers ~ctx:ctx_ext
                      ~funcs:(entry :: tab) ~top_hole:(Some kapp)
                      ~seed:(spec.params @ [ spec.kname ])
                      ~repair_bound:
                        (Transform_perform.preamble_ws_bound_names ctx_ext)
                      ~scc_info:selection.scc_info body
                  in
                  let chunk_loc =
                    match chunk_stmts with
                    | s :: _ -> Some s.loc
                    | [] -> None
                  in
                  Transform_perform.assert_shared_body_returns
                    ~para:spec.pname ~khead:spec.kname chunk_loc
                      resolved;
                  resolved)
                in
                (* Split a statement list into chunk bodies of at most
                   [function_body_chunk_nodes] CPS nodes each. Every
                   chunk ends in [kapp], so chunking is pure sequencing:
                   loops, IFs, and other control flow are single
                   statements and never split. A single statement that
                   still exceeds the budget is emitted as-is. *)
                let rec chunk_bodies = function
                  | [] -> []
                  | [ _ ] as single ->
                      [ build_chunk single ]
                  | stmts ->
                      let body = build_chunk stmts in
                      if
                        Transform_perform.cps_node_count body
                        <= Transform_perform.function_body_chunk_nodes
                      then [ body ]
                      else
                        let n = List.length stmts / 2 in
                        let left, right =
                          List.filteri
                            (fun i _ -> i < n)
                            stmts,
                          List.filteri (fun i _ -> i >= n) stmts
                        in
                        chunk_bodies left @ chunk_bodies right
                in
                let para_loc =
                  match stmts with
                  | s :: _ -> Some s.loc
                  | [] -> None
                in
                (match chunk_bodies stmts with
                | [ body ] ->
                    let lam =
                      Transform_perform.nest_lambdas
                        (spec.params @ [ spec.kname ])
                        body
                    in
                    (* Lane 69 r11: store this chunk's
                       body-occurrence sets under its generated
                       name; call sites plant arguments and SEARCH
                       copies from them. *)
                    Hashtbl.replace Utils.cbl84_func_body_occs spec.fname
                      (Transform_perform.cbl84_collect_body_occs
                         ~kname:spec.kname ~results:spec.results lam);
                    (entry :: tab, (spec, lam) :: lams)
                | bodies ->
                    (* Sequential helpers with the same parameters and
                       results: each takes the current values and
                       returns the updated ones, so threading them is
                       exactly what [build_call] does. *)
                    let helper_pairs =
                      List.map
                        (fun chunk_body ->
                          let hname =
                            fresh_var
                              ("__cabol_perf_chunk_" ^ spec.pname)
                          in
                          (match para_loc with
                          | Some loc ->
                              Hashtbl.replace Utils.fresh_var_locs hname
                                loc
                          | None -> ());
                          let hspec = { spec with fname = hname } in
                          let hlam =
                            Transform_perform.nest_lambdas
                              (spec.params @ [ spec.kname ])
                              chunk_body
                          in
                          (* Lane 69 r11: store each helper chunk's
                             body-occurrence sets under its generated
                             name. *)
                          Hashtbl.replace Utils.cbl84_func_body_occs
                            hname
                            (Transform_perform.cbl84_collect_body_occs
                               ~kname:spec.kname ~results:hspec.results
                               hlam);
                          (hspec, hlam))
                        bodies
                    in
                    let main_body =
                      List.fold_right
                        (fun (hspec, _) acc ->
                          Transform_perform.build_call ~ctx:ctx_ext
                            ?site:para_loc hspec acc)
                        helper_pairs kapp
                    in
                    (* Lane 86 r26: the assembled chain ends in the
                       return application by construction; refuse
                       rather than emit a unit body. *)
                    Transform_perform.assert_shared_body_returns
                      ~para:spec.pname ~khead:spec.kname para_loc
                        main_body;
                    let main_lam =
                      Transform_perform.nest_lambdas
                        (spec.params @ [ spec.kname ])
                        main_body
                    in
                    (* Lane 69 r11: the main chunk threads the helper
                       calls; the traversal unions their stored sets
                       (nested-callee structure) under the main
                       generated name. *)
                    Hashtbl.replace Utils.cbl84_func_body_occs spec.fname
                      (Transform_perform.cbl84_collect_body_occs
                         ~kname:spec.kname ~results:spec.results
                         main_lam);
                    ( entry :: tab,
                      (spec, main_lam)
                      :: List.rev helper_pairs @ lams )))
              ( (if selection.groups = [] then [] else all_entries),
                [] )
              build_order
          in
          (* Stage 3: entry with extended loop threading, Phase A
             with the pasted map, Phase B to calls, then one TLet
             per function (callees outermost). *)
          (* Z2: the entry paragraph is a top-level statement list. *)
          (* Lane 76 r8 (rule 2): as in the pasted path, the entry
             lowers under the exact preamble state, not the
             paragraph guard (which stays for bodies and chunks). *)
          let entry_body = transform_stmts ctx_ext entry_stmts in
          (* Lane 86 r38 (review r37 B7'): still-marked repair over the
             hybrid entry body before pasted paragraphs splice into it
             (see above); shared markers re-repair below. *)
          let entry_body = hybrid_repair_marked entry_body in
          let entry_resolved, _ =
            Transform_perform.substitute_paragraph_markers
              resolved_pasted entry_body
          in
          let entry_final =
            Transform_perform.resolve_function_markers ~ctx:ctx_ext
              ~funcs:func_tab
              ~top_hole:(Some (Utils.mk_value VUnit))
              ~repair_bound:
                (Transform_perform.preamble_ws_bound_names ctx_ext)
              ~scc_info:selection.scc_info entry_resolved
          in
          let program_body =
            List.fold_right
              (fun ((spec : Transform_perform.func_spec), lam) acc ->
                TLet (spec.fname, lam, acc))
              (List.rev func_lams) entry_final
          in
          (* Lane 41 r10, K4: always-on H1 guard. *)
          List.iter
            (fun (n, b) -> Transform_perform.assert_no_halt_erase ~para:n b)
            resolved_pasted;
          Transform_perform.assert_no_halt_erase program_body;
          (* Lane 69 r7: post-splice flow-scope CBL-84 (controller
             ruling 2026-11-12), hybrid path. *)
          (* Lane 69 r13: literal-dead binders in the final
             (possibly pasted) body, before the walk reads them. *)
          Transform_perform.cbl84_collect_dead_binders program_body;
          Transform_expr.check_cbl84_flow_scope ctx program_body;
          program_body)

(** {2 Plutus V3 ScriptContext destructuring}

    Plutus V3 validators receive a single ScriptContext argument (as Data).
    The preamble destructures it into the LINKAGE parameter bindings that
    the contract body expects: datum (spending only), redeemer, and txInfo.

    [generate_v3_preamble] is defined further down the file because it
    references [wrap_reference_input_lookups] which references
    [bind_reference_input_lookup] which uses [hex_to_bytes]. Everything
    is plain top-level let — the order is the only thing that matters. *)

(** Parse hex string to raw bytes.
    Converts "ab01ff" → Bytes [0xab; 0x01; 0xff]. *)
let hex_to_bytes hex_str =
  let len = String.length hex_str in
  if len mod 2 <> 0 then
    Error.raise_located !Utils.current_stmt_loc
      (Printf.sprintf "Invalid hex string (odd length): %s" hex_str);
  let result = Bytes.create (len / 2) in
  for i = 0 to (len / 2) - 1 do
    let hi = Char.code hex_str.[i * 2] and lo = Char.code hex_str.[i * 2 + 1] in
    let hex_val c =
      if c >= Char.code '0' && c <= Char.code '9' then c - Char.code '0'
      else if c >= Char.code 'a' && c <= Char.code 'f' then c - Char.code 'a' + 10
      else if c >= Char.code 'A' && c <= Char.code 'F' then c - Char.code 'A' + 10
      else Error.raise_located !Utils.current_stmt_loc
             (Printf.sprintf "Invalid hex character: %c" (Char.chr c))
    in
    Bytes.set result i (Char.chr ((hex_val hi lsl 4) lor hex_val lo))
  done;
  result

(** Construct a TxOutRef Data constant from a UTXO reference string "hash#index".
    Generates CPS code: mkNilData () → mkCons (iData idx) nil → mkCons (bData hash) list
    → constrData 0 fields → var_name.

    Plutus V3 TxOutRef = Constr 0 [B txid_bytes, I output_index] *)
let bind_utxo_reference ctx var_name utxo_ref_str body =
  (* Parse "hash#index" format *)
  let parts = String.split_on_char '#' utxo_ref_str in
  match parts with
  | [hash_hex; idx_str] ->
      (* CBL-88 (ADDENDUM 12(8)): a spent-input/authority reference
         carries a 32-byte transaction id; a compile-time-known hash
         of another width can never match a real TxOutRef. Malformed
         text stays silent here — the binding's own format error
         still reports it. *)
      Transform_expr.check_cbl88_hex_literal ctx
        ~slot:(Transform_expr.Cbl88_fixed 32)
        ~what:
          (Printf.sprintf "SELECT %s ASSIGN TO UTXO-REFERENCE (32-byte \
                           transaction id)" var_name)
        hash_hex;
      let hash_bytes = hex_to_bytes hash_hex in
      let output_idx =
        match int_of_string_opt idx_str with
        | Some n -> n
        | None ->
            Error.raise_located !Utils.current_stmt_loc
              (Printf.sprintf
                 "Invalid UTXO reference output index (expected integer): %s"
                 idx_str)
      in
      let nil_var = fresh_var "nil" in
      let idx_data = fresh_var "idx_d" in
      let list1 = fresh_var "ref_list" in
      let hash_data = fresh_var "hash_d" in
      let list2 = fresh_var "ref_fields" in
      bind_primop PMkNilData [mk_value VUnit] nil_var (
        bind_primop PIData [mk_value (VInt output_idx)] idx_data (
          bind_primop PMkCons [TVar idx_data; TVar nil_var] list1 (
            bind_primop PBData [mk_value (VByteString hash_bytes)] hash_data (
              bind_primop PMkCons [TVar hash_data; TVar list1] list2 (
                bind_primop PConstrData [mk_value (VInt 0); TVar list2] var_name
                  body)))))
  | _ ->
      Error.raise_located !Utils.current_stmt_loc
        (Printf.sprintf
           "Invalid UTXO reference format (expected hash#index): %s" utxo_ref_str)

(** Bind a script hash as a Data ByteString constant.

    The hash literal is parsed as 28-byte Plutus script hash and wrapped
    via PBData so the bound name carries a [Data] value usable directly
    in PEqualsData comparisons against script hashes pulled out of
    TxInInfo outputs / reference scripts / etc.

    Plutus uses Data-encoded ByteStrings (B bytes) for script hashes in
    on-chain contexts, so the Data wrapping matches the form CABOL
    contracts will compare against. *)
let bind_script_hash var_name hash_hex body =
  let hash_bytes = hex_to_bytes hash_hex in
  bind_primop PBData [mk_value (VByteString hash_bytes)] var_name body

(** Bind an arbitrary byte-string literal as a Data ByteString constant.

    Unlike hash-shaped constants, asset names may be authored as raw
    CABOL string literals for readability in tests and theorem
    annotations. *)
let bind_byte_string var_name value body =
  bind_primop PBData [mk_value (VByteString (Bytes.of_string value))] var_name body

let bind_selected_address var_name kind hash_hex body =
  let hash_bytes = hex_to_bytes hash_hex in
  let credential_tag =
    match kind with
    | Cabol_common.Ast.SelectKeyAddress -> 0
    | Cabol_common.Ast.SelectScriptAddress -> 1
  in
  let nil_var = fresh_var "addr_nil" in
  let hash_data = fresh_var "addr_hash_d" in
  let cred_fields = fresh_var "addr_cred_fields" in
  let cred_data = fresh_var "addr_cred_d" in
  let staking_fields = fresh_var "addr_stake_fields" in
  let staking_data = fresh_var "addr_stake_d" in
  let fields_tail = fresh_var "addr_fields_tail" in
  let fields = fresh_var "addr_fields" in
  bind_primop PMkNilData [mk_value VUnit] nil_var (
    bind_primop PBData [mk_value (VByteString hash_bytes)] hash_data (
      bind_primop PMkCons [TVar hash_data; TVar nil_var] cred_fields (
        bind_primop PConstrData [mk_value (VInt credential_tag); TVar cred_fields] cred_data (
          bind_primop PMkNilData [mk_value VUnit] staking_fields (
            bind_primop PConstrData [mk_value (VInt 1); TVar staking_fields] staking_data (
              bind_primop PMkCons [TVar staking_data; TVar nil_var] fields_tail (
                bind_primop PMkCons [TVar cred_data; TVar fields_tail] fields (
                  bind_primop PConstrData [mk_value (VInt 0); TVar fields] var_name
                    body))))))))

(** Synthesise the lookup of a single reference-input UTxO and bind
    its inline datum.

    Generated logic (informal):

    {[
      let walker = fix (lambda self. lambda lst.
        if nullList lst then ERROR "reference input <name> not found"
        else
          let txInInfo = headList lst in
          (* TxInInfo = Constr 0 [TxOutRef, TxOut] — TxOut at index 1 *)
          let txOut    = field 1 of txInInfo in
          let address  = field 0 of txOut in
          let cred     = field 0 of address in
          (* Credential = Constr 0 [pkh] | Constr 1 [scriptHash] *)
          let tag      = fstPair (unConstrData cred) in
          if tag = 1 then
            let credHash = unBData (headList (sndPair (unConstrData cred))) in
            if credHash = <target> then
              let outDatum  = field 2 of txOut in
              (* OutputDatum: Constr 0 = no, Constr 1 = hash, Constr 2 = inline *)
              let dTag = fstPair (unConstrData outDatum) in
              if dTag = 2 then
                let <name> = headList (sndPair (unConstrData outDatum)) in
                <body>
              else ERROR "reference input <name> has no inline datum"
            else self (tailList lst)
          else self (tailList lst))
      in walker txInfo.reference_inputs
    ]} *)
let bind_reference_input_lookup ctx ~txinfo_fields_var ~name ~hash_hex ~filters body =
  let module H = Transform_v3_helpers in
  (* CBL-88 (ADDENDUM 12(1)): the reference-input lookup key is a
     28-byte script hash; a compile-time-known value of another
     width can never match. Malformed text stays silent here — the
     binding's own invalid-hex error still reports it. *)
  Transform_expr.check_cbl88_hex_literal ctx
    ~slot:(Transform_expr.Cbl88_fixed 28)
    ~what:
      (Printf.sprintf "SELECT %s ASSIGN TO REFERENCE-INPUT AT SCRIPT-HASH \
                       (28-byte hash)" name)
    hash_hex;
  let target_bytes = hex_to_bytes hash_hex in

  (* Outer extraction: txInfo.reference_inputs as a List. *)
  let ri_data = fresh_var "ri_data" in
  let ri_list = fresh_var "ri_list" in

  (* fix walker function — recursive closure binding. *)
  let walker_fn = fresh_var "ri_walker" in
  let self_var  = fresh_var "ri_self" in
  let lst_var   = fresh_var "ri_lst" in

  let not_found_msg =
    Printf.sprintf "reference input %s not found" name
  in
  let no_inline_msg =
    Printf.sprintf "reference input %s has no inline datum" name
  in

  (* Body of the recursive walker, parameterised over `lst_var`.

     Reads bottom-up: each helper takes a continuation describing
     what to do once the named primop has bound its result. We build
     the innermost continuation first (extract inline datum + run
     body) and wrap outward. *)
  let walker_body =
    let recurse =
      let tail = fresh_var "ri_tail" in
      bind_primop PTailList [TVar lst_var] tail
        (TApp (TVar self_var, [TVar tail]))
    in

    (* Innermost: hash matched, datum extracted as Constr — verify
       inline-datum tag (2) then bind the inner Data to <name>.

       Note: [PFstPair] on [unConstrData]'s result returns the tag
       directly as [Integer] (not [Data Integer]) per Plutus's typing
       of [unConstrData : Data -> Pair Integer (List Data)] — we
       compare with [PEq] without an extra [PUnIData] unwrap. *)
    let extract_inline_datum to_flds =
      let dw_d     = fresh_var "ri_dwd"   in
      let d_pair   = fresh_var "ri_dpair" in
      let d_tag    = fresh_var "ri_dtag"  in
      let two_var  = fresh_var "ri_two"   in
      let is_inline = fresh_var "ri_isinl" in
      let k_inline  = fresh_cont "ri_inlk" in
      let d_flds   = fresh_var "ri_dflds" in
      let inline_d = name in
      let rec apply_filters to_flds inline_d filters success =
        match filters with
        | [] -> success
        | ReferenceInputContainingAsset (policy_op, name_op) :: rest ->
            (* CBL-88 (ADDENDUM 12(1)): the asset's currency symbol
               is 28 bytes, its token name at most 32; both empty is
               the Ada lovelace leg. *)
            Transform_expr.check_cbl88_policy_name_operands ctx
              ~what:"reference input CONTAINING ASSET" policy_op name_op;
            let value_d = fresh_var "ri_value" in
            let value_pairs = fresh_var "ri_value_pairs" in
            let amount = fresh_var "ri_asset_amount" in
            let is_positive = fresh_var "ri_asset_present" in
            let k_positive = fresh_cont "ri_asset_present" in
            H.access_field_at to_flds
              Cabol_common.Plutus_v3.TxOut.value value_d
              (bind_primop PUnMapData [TVar value_d] value_pairs
                (TLet (amount,
                  H.value_of_asset_lookup
                    ~policy_data_term:
                      (Transform_expr.lift_operand_to_data ctx policy_op)
                    ~name_data_term:
                      (Transform_expr.lift_operand_to_data ctx name_op)
                    (TVar value_pairs),
                  TLetCont (k_positive, [is_positive],
                    TIf (TVar is_positive,
                      apply_filters to_flds inline_d rest success,
                      recurse),
                    TPrimApp (PLt,
                      [mk_value (VInt 0); TVar amount], k_positive)))))
        | ReferenceInputDatumFieldEquals (idx, expected_op) :: rest ->
            let inline_pair = fresh_var "ri_inline_pair" in
            let inline_fields = fresh_var "ri_inline_fields" in
            let actual = fresh_var "ri_datum_field" in
            let matches = fresh_var "ri_datum_match" in
            let k_match = fresh_cont "ri_datum_match" in
            bind_primop PUnConstrData [TVar inline_d] inline_pair
              (bind_primop PSndPair [TVar inline_pair] inline_fields
                (H.access_field_at inline_fields idx actual
                  (TLetCont (k_match, [matches],
                    TIf (TVar matches,
                      apply_filters to_flds inline_d rest success,
                      recurse),
                    TPrimApp (PEqualsData,
                      [TVar actual;
                       Transform_expr.lift_operand_to_data ctx expected_op],
                      k_match)))))
        | ReferenceInputDatumFieldCompare (idx, op, expected_op) :: rest ->
            let inline_pair = fresh_var "ri_inline_pair" in
            let inline_fields = fresh_var "ri_inline_fields" in
            let actual = fresh_var "ri_datum_field" in
            let actual_int = fresh_var "ri_datum_field_int" in
            let expected_int = fresh_var "ri_expected_int" in
            let matches = fresh_var "ri_datum_cmp_match" in
            let k_match = fresh_cont "ri_datum_cmp_match" in
            let comparison =
              match op with
              | LessThan ->
                  TPrimApp (PLt, [TVar actual_int; TVar expected_int], k_match)
              | GreaterThan ->
                  TPrimApp (PLt, [TVar expected_int; TVar actual_int], k_match)
              | NotGreaterThan ->
                  TPrimApp (PLte, [TVar actual_int; TVar expected_int], k_match)
              | NotLessThan ->
                  TPrimApp (PLte, [TVar expected_int; TVar actual_int], k_match)
              | Equal | NotEqual ->
                  Error.raise_located !Utils.current_stmt_loc
                    "selected reference input datum-field comparisons support \
                     LESS THAN, GREATER THAN, NOT LESS THAN, and NOT GREATER THAN"
            in
            bind_primop PUnConstrData [TVar inline_d] inline_pair
              (bind_primop PSndPair [TVar inline_pair] inline_fields
                (H.access_field_at inline_fields idx actual
                  (bind_primop PUnIData [TVar actual] actual_int
                    (bind_primop PUnIData
                      [Transform_expr.lift_operand_to_data ctx expected_op]
                      expected_int
                      (TLetCont (k_match, [matches],
                        TIf (TVar matches,
                          apply_filters to_flds inline_d rest success,
                          recurse),
                        comparison))))))
        | ReferenceInputDatumFieldConstrTagIs (idx, expected_op) :: rest ->
            let inline_pair = fresh_var "ri_inline_pair" in
            let inline_fields = fresh_var "ri_inline_fields" in
            let actual = fresh_var "ri_datum_field" in
            let actual_pair = fresh_var "ri_datum_field_pair" in
            let actual_tag = fresh_var "ri_datum_field_tag" in
            let expected_tag = fresh_var "ri_expected_tag" in
            let matches = fresh_var "ri_datum_tag_match" in
            let k_match = fresh_cont "ri_datum_tag_match" in
            bind_primop PUnConstrData [TVar inline_d] inline_pair
              (bind_primop PSndPair [TVar inline_pair] inline_fields
                (H.access_field_at inline_fields idx actual
                  (bind_primop PUnConstrData [TVar actual] actual_pair
                    (bind_primop PFstPair [TVar actual_pair] actual_tag
                      (bind_primop PUnIData
                        [Transform_expr.lift_operand_to_data ctx expected_op]
                        expected_tag
                        (TLetCont (k_match, [matches],
                          TIf (TVar matches,
                            apply_filters to_flds inline_d rest success,
                            recurse),
                          TPrimApp (PEq,
                            [TVar actual_tag; TVar expected_tag],
                            k_match))))))))
      in
      let success_branch =
        bind_primop PSndPair [TVar d_pair] d_flds
          (bind_primop PHeadList [TVar d_flds] inline_d
            (apply_filters to_flds inline_d filters
              body))
      in
      let tag_eq_2 =
        TLetCont (k_inline, [is_inline],
          TIf (TVar is_inline, success_branch, TError no_inline_msg),
          TPrimApp (PEq, [TVar d_tag; TVar two_var], k_inline))
      in
      H.access_field_at to_flds 2 dw_d
        (bind_primop PUnConstrData [TVar dw_d] d_pair
           (bind_primop PFstPair [TVar d_pair] d_tag
              (TLet (two_var, mk_value (VInt 2), tag_eq_2))))
    in

    (* When credential tag is 1 (Script), compare its hash to the
       target. On match: extract inline datum. On miss: recurse. *)
    let check_script_hash cred_pair to_flds =
      let cred_flds   = fresh_var "ri_cred_flds" in
      let cred_hash_d = fresh_var "ri_chd"       in
      let cred_hash_b = fresh_var "ri_chb"       in
      let target_bs   = fresh_var "ri_target"    in
      let hash_match  = fresh_var "ri_hash_eq"   in
      let k_hmatch    = fresh_cont "ri_hmatchk"  in
      let chain =
        TLetCont (k_hmatch, [hash_match],
          TIf (TVar hash_match, extract_inline_datum to_flds, recurse),
          TPrimApp (PEqualsByteString,
            [TVar cred_hash_b; TVar target_bs], k_hmatch))
      in
      bind_primop PSndPair [TVar cred_pair] cred_flds
        (bind_primop PHeadList [TVar cred_flds] cred_hash_d
           (bind_primop PUnBData [TVar cred_hash_d] cred_hash_b
              (TLet (target_bs, mk_value (VByteString target_bytes), chain))))
    in

    (* From the head TxInInfo: navigate to credential, branch on
       tag. *)
    let inspect_head_with head_in =
      let in_flds     = fresh_var "ri_in_flds"   in
      let txout_d     = fresh_var "ri_txout"     in
      let to_flds     = fresh_var "ri_to_flds"   in
      let addr_d      = fresh_var "ri_addr"      in
      let addr_flds   = fresh_var "ri_addr_flds" in
      let cred_d      = fresh_var "ri_cred"      in
      let cred_pair   = fresh_var "ri_cred_pair" in
      let cred_tag    = fresh_var "ri_cred_tag"  in
      let one_var     = fresh_var "ri_one"       in
      let is_script   = fresh_var "ri_isscript"  in
      let k_isscr     = fresh_cont "ri_isscrk"   in
      let tag_branch _to_flds_arg =
        TLetCont (k_isscr, [is_script],
          TIf (TVar is_script, check_script_hash cred_pair to_flds, recurse),
          TPrimApp (PEq,
            [TVar cred_tag; TVar one_var], k_isscr))
      in
      H.unpack_constr_fields head_in in_flds
        (H.access_field_at in_flds 1 txout_d
           (H.unpack_constr_fields txout_d to_flds
              (H.access_field_at to_flds 0 addr_d
                 (H.unpack_constr_fields addr_d addr_flds
                    (H.access_field_at addr_flds 0 cred_d
                       (bind_primop PUnConstrData [TVar cred_d] cred_pair
                          (bind_primop PFstPair [TVar cred_pair] cred_tag
                             (TLet (one_var, mk_value (VInt 1),
                                    tag_branch to_flds)))))))))
    in

    (* nullList? if so, fail; otherwise headList → inspect. *)
    let is_empty = fresh_var "ri_empty"   in
    let k_empty  = fresh_cont "ri_emptyk" in
    let head_in  = fresh_var "ri_head"    in
    let inspect_head =
      bind_primop PHeadList [TVar lst_var] head_in
        (inspect_head_with head_in)
    in
    TLetCont (k_empty, [is_empty],
      TIf (TVar is_empty, TError not_found_msg, inspect_head),
      TPrimApp (PNullList, [TVar lst_var], k_empty))
  in

  let fix_term =
    TApp (TValue (VBuiltin "fix"), [
      TApp (TValue (VBuiltin "lambda"), [
        TVar self_var;
        TApp (TValue (VBuiltin "lambda"), [
          TVar lst_var;
          walker_body])])])
  in

  (* Outer scaffolding: project reference_inputs from the already validated
     TxInfo field list, unwrap it to a UPLC List, then apply the walker. *)
  H.access_field_at txinfo_fields_var
    Cabol_common.Plutus_v3.TxInfo.reference_inputs ri_data (
      bind_primop PUnListData [TVar ri_data] ri_list (
        TLet (walker_fn, fix_term,
          TApp (TVar walker_fn, [TVar ri_list]))))

(** Wrap [body] with reference-input lookups for every
    [SelectReferenceInput] declared in the ENVIRONMENT division.

    The walks reference [txinfo_fields_var] so this MUST be called from
    inside the V3 preamble (where validated TxInfo fields are bound), not
    before them. *)
let wrap_reference_input_lookups ctx ~txinfo_fields_var bindings body =
  List.fold_right (fun (name, hash_hex, filters) acc ->
    bind_reference_input_lookup ctx ~txinfo_fields_var ~name ~hash_hex ~filters acc
  ) bindings body

let wrap_txinfo_field_caches ?(already_bound = []) ctx ~txinfo_fields_var body =
  List.fold_right
    (fun (cache : txinfo_field_cache) acc ->
       let acc =
         match
           List.find_opt
             (fun list_cache ->
                list_cache.txinfo_list_field_index = cache.txinfo_field_index)
             ctx.txinfo_list_caches
         with
         | None -> acc
         | Some list_cache ->
             bind_primop PUnListData [TVar cache.txinfo_field_data_var]
               list_cache.txinfo_list_var acc
       in
       if List.mem cache.txinfo_field_index already_bound then acc
       else
         Transform_v3_helpers.access_field_at txinfo_fields_var
           cache.txinfo_field_index cache.txinfo_field_data_var acc)
    ctx.txinfo_field_caches body

(** Generate V3 preamble that destructures the single ScriptContext Data
    parameter into LINKAGE bindings for the contract body.

    ScriptContext   = Constr 0 [TxInfo, Redeemer, ScriptInfo]
    MintingScript   = Constr 0 [CurrencySymbol]
    SpendingScript  = Constr 1 [TxOutRef, Maybe Datum]
    RewardingScript = Constr 2 [Credential]
    CertifyingScript= Constr 3 [Integer, TxCert]
    VotingScript    = Constr 4 [Voter]
    ProposingScript = Constr 5 [Integer, ProposalProcedure]

    LINKAGE names are bound directly at extraction points (not via aliases)
    so that field_info lookups in codegen resolve correctly even after
    CPS optimization passes.

    [ref_input_bindings] is the list of (name, script-hash-hex) pairs
    declared via SELECT ... ASSIGN TO REFERENCE-INPUT. The preamble
    synthesises a walker per binding inside the txInfo destructuring
    chain so each binding sees txInfo in scope. *)
let generate_v3_preamble ctx (purpose : program_purpose)
                          ?(ref_input_bindings = []) body =
  let module P = Cabol_common.Plutus_v3 in
  let module PP = Cabol_common.Purpose_payload in
  (* Lane 48r2 S2: one shared-table payload field checked against its
     bound Data value. *)
  let policy = ctx.check_policy in
  (* Debug-only cross-version bisection (controller decision, lane 60
     round 3): [CABOL_DEBUG_P4_ROUNDTRIP_KEEP=1] restores the pre-P4
     (333fe80be) SI payload roundtrips in the Minting/Certifying/Proposing
     arms below, recovering the pre-P4 bytes for byte-identity
     comparisons. Read once per preamble from [Check_policy] (next to the
     D2 switch); never set in shipped builds. *)
  let p4_keep = Cabol_common.Check_policy.p4_roundtrip_keep () in
  let check_ledger_field ~reject (field : PP.field) data_var body =
    (* Lane 48 payload-shape checks own this gate: with
       [--unchecked=payload-shape] the preamble keeps the legacy
       walks and drops only these, restoring pre-lane-48 bytes for
       cross-version comparisons. *)
    if Cabol_common.Check_policy.class_on policy
         Cabol_common.Check_policy.Payload_shape then
      H.check_nested_field ~policy ~reject field data_var body
    else body
  in
  (* A context without a paragraph is rejected by validation
     (PURP001); direct transform callers get the legacy spending
     preamble. R1 (No_context with no context record) skips the
     preamble below; R2 (Any_purpose) skips the purpose check. *)
  let lowering =
    match purpose with
    | Named lowering -> lowering
    | No_context | Any_purpose -> Spending
  in
  let pieces = ctx.linkage_pieces in
  let ledger_on =
    Cabol_common.Check_policy.class_on policy
      Cabol_common.Check_policy.Ledger_context
  in
  let purpose_on =
    Cabol_common.Check_policy.class_on policy Cabol_common.Check_policy.Purpose
  in
  let fault_on =
    Cabol_common.Check_policy.class_on policy
      Cabol_common.Check_policy.Fault_guards
  in
  (* Lane 57 (gate-cost attribution): the fine families. Every gate
     below keeps its coarse condition and additionally consults its
     fine family, so all-on output is unchanged. *)
  let purpose_tag_on =
    Cabol_common.Check_policy.class_on policy
      Cabol_common.Check_policy.Purpose_tag
  in
  let si_payload_on =
    Cabol_common.Check_policy.class_on policy
      Cabol_common.Check_policy.Scriptinfo_payload
  in
  let txinfo_arity_on =
    Cabol_common.Check_policy.class_on policy
      Cabol_common.Check_policy.Txinfo_arity
  in
  let ctx_var = Option.value pieces.txinfo ~default:"v3txInfo" in
  let rdr_var = Option.value pieces.redeemer ~default:"v3redeemer" in
  let datum_var = Option.value pieces.datum ~default:"v3datum" in
  let si_var = Option.value pieces.script_info ~default:"v3_scriptInfo" in

  (* Older-text (untagged) payload bind: emitted only when [body] reads
     the name, so a program that never reads the payload keeps the
     bytes it had before the M3 bind (work order: no tagged record,
     behaves as today). *)
  let bind_payload_if_read body mk =
    if Optimize.SSet.mem datum_var (Optimize.free_vars_cps body)
    then mk body else body
  in

  (* Total decode (EP-CABOL identical-matrices round): the Data kind is
     tested before the unwrap, so a value that is not a constructor
     ends in the same explicit reject as a wrong tag, never in an
     [UnConstrData] fault. *)
  (* [tag_kind] says which class owns the tag test. The kind test is a
     fault guard in front of UnConstrData, and for ledger-built values
     it is also a ledger-context check. When every class that applies
     is on, the term is the historical one. Lane 57: [`Purpose] tags
     additionally consult purpose-tag; [`Envelope] tags (the
     ScriptContext/TxInfo envelope) additionally consult txinfo-arity.
     [`Ledger] keeps its coarse meaning for the walker's declared
     script-info children. *)
  let validate_constr ~tag_kind ~data_var ~pair_var ~tag_var ~fields_var ~tag
      ~tag_error ~body =
    let check_tag =
      match tag_kind with
      | `Ledger -> ledger_on
      | `Envelope -> ledger_on && txinfo_arity_on
      | `Purpose -> purpose_on && purpose_tag_on
      | `User -> true
    in
    (* D2 (user decision 2026-11-05): at default/O3 level the kind
       probe drops (the [PUnConstrData] below faults on a non-Constr);
       -O0/-O1 keep it. *)
    let d2 = Cabol_common.Check_policy.d2_on policy in
    let check_kind =
      match tag_kind with
      | `User -> fault_on || d2
      | `Ledger | `Purpose | `Envelope -> ledger_on && (fault_on || d2)
    in
    if check_kind && check_tag then
      H.require_kind ~policy ~kind:H.KConstr ~reject:tag_error data_var (
      bind_primop PUnConstrData [TVar data_var] pair_var (
        bind_primop PFstPair [TVar pair_var] tag_var (
          let tag_equal = fresh_var "v3_shape_tag_equal" in
          bind_primop PEq [TVar tag_var; mk_value (VInt tag)] tag_equal
            (TIf (TVar tag_equal,
               bind_primop PSndPair [TVar pair_var] fields_var
                 body,
               TError tag_error)))))
    else
      let projected =
        bind_primop PUnConstrData [TVar data_var] pair_var (
          bind_primop PFstPair [TVar pair_var] tag_var (
            let fields =
              bind_primop PSndPair [TVar pair_var] fields_var body
            in
            if check_tag then
              let tag_equal = fresh_var "v3_shape_tag_equal" in
              bind_primop PEq [TVar tag_var; mk_value (VInt tag)] tag_equal
                (TIf (TVar tag_equal, fields, TError tag_error))
            else fields))
      in
      if check_kind then
        H.require_kind ~policy ~kind:H.KConstr ~reject:tag_error data_var
          projected
      else projected
  in
  (* [~family] selects the fine gate owning the arity walk:
     [`Payload] walks drop with scriptinfo-payload off, [`Envelope]
     walks (the ScriptContext 3-field envelope) drop with txinfo-arity
     off. Either way the fields bind raw, mirroring the ledger-off
     projection, so the term stays well-formed. *)
  let bind_fields ~ledger ~family ~from_var ~expected ~fields ~reject body =
    let gated_off =
      match family with
      | `Payload -> not si_payload_on
      | `Envelope -> not txinfo_arity_on
    in
    if gated_off then
      H.project_fields_unchecked ~from_var ~expected ~fields body
    else
      H.bind_declared_fields ~policy ~ledger ~from_var ~expected ~fields
        ~reject body
  in

  (* The declared typed children of the TX-INFO group are checked at the
     boundary as their declared types, in the same walk that proves the
     sixteen fields (PAYMENT-KEY-HASH OCCURS DYNAMIC: a list of 28-byte
     hashes; POSIX-TIME-RANGE: the interval's lower bound; INTEGER /
     POSIX-TIME / BYTE-STRING: their Data kind). FILLER occupies a
     position and carries no check; a REDEFINES overlay occupies none.
     The checked list and interval decomposition are bound to fixed names
     the VALIDATE statements reuse. *)
  H.check_txinfo_positions ctx;
  H.refuse_unsupported_occurs ctx;
  let txinfo_typed_children = H.txinfo_typed_children ctx in
  let txinfo_bound_idxs = List.map fst txinfo_typed_children in
  let with_txinfo_typed body =
    H.validate_exact_typed ~policy ~ledger_shape:true
      ~shape_on:txinfo_arity_on
      ~var_for:(fun idx _ -> H.boundary_field_var ctx idx)
      ~list_var_for:(fun idx ->
        if idx = P.TxInfo.signatories then Some H.boundary_sig_list else None)
      ~interval_vars_for:(fun idx _ ->
        if idx = P.TxInfo.valid_range then Some H.boundary_interval_vars
        else None)
      ~from_var:"v3_txinfo_fields"
      ~expected:(P.TxInfo.treasury_donation + 1)
      ~positioned:txinfo_typed_children
      ~reject:"S-02A: invalid TxInfo arity"
      ~reject_for:(fun (d : data_description) ->
        Printf.sprintf "S-02A: invalid TxInfo %s" d.name)
      body
  in

  (* M4 walker (Transform_si_walker): on tagged records the declared
     script-info children drive the preamble bindings; untagged
     records keep the legacy datum bind below. *)
  let si_is_tagged =
    Cabol_common.Linkage_role.si_tagged ctx.linkage_records pieces
  in
  let positioned_children =
    Transform_si_walker.positioned_children ~lowering ctx.linkage_records
      pieces
  in
  let walk_si_children ~purpose_name ~fields_var body =
    Transform_si_walker.walk ~validate_constr ~policy ~purpose_name
      ~fields_var ~omitted_flags:ctx.omitted_flags positioned_children body
  in

  (* Lane 95 (user decision 2026-11-13: "ignorers accept, readers
     reject"): whether this SPENDING body reads the datum. The test
     runs on the exact term the spending arm below wraps — the arm's
     [body] argument, which already contains every post-lowering
     wrapper ([wrap_reference_input_lookups] filter operands lifted
     with [Transform_expr.lift_operand_to_data], then
     [wrap_txinfo_field_caches]) — never on the raw lowering output:
     a datum item used as a reference-input filter operand
     (WITH DATUM-FIELD n EQUAL TO <datum item>, comparisons,
     CONSTR-TAG checks, CONTAINING ASSET functions) is free only in
     the wrapped term, and testing the raw body would class such a
     program an ignorer and leave the datum unbound ([BE-CPS-WF]
     failure, lane 95 r2 B1). The datum variable is free in the
     wrapped body iff some path — any statement, including PERFORMed
     paragraphs and filter operands — references a datum LINKAGE item,
     its children, or a FUNCTION read of the spending datum; a
     FILLER-only datum group binds nothing, so it never counts. A
     datum-root presence probe ([ctx.datum_presence_probed], set by
     [transform_omitted_probe]) counts too: its constant NOT-omitted
     answer is only truthful while the preamble guarantees presence.
     A body that names the script-info root ([si_var] free in the
     wrapped term — only reachable through an explicit SCRIPT-INFO
     reference or an OF SCRIPT-INFO qualification, since the preamble
     is the sole binder of [si_var]) is also a reader: the datum is
     field 1 of ScriptInfo, so such a body can observe the Maybe
     itself (lane 95 r2 N1; e.g. D-AMOUNT OF FIELD-DATUM OF
     SCRIPT-INFO, or a MOVE of SCRIPT-INFO matched against Constr 1).
     This is conservative: a body that only touches field 0 (the
     TxOutRef) through the root is classed a reader too, fail-closed.
     No fresh names are allocated here, so the reader path below keeps
     its historical numbering bit-for-bit. *)
  let spending_body_reads_datum_of wrapped =
    let free = Optimize.free_vars_cps wrapped in
    Optimize.SSet.mem datum_var free
    || Optimize.SSet.mem si_var free
    || !(ctx.datum_presence_probed)
  in
  (* Lane 95: Maybe-datum dispatch for a datum-ignoring SPENDING
     program. List-case-first (lane 95 r2 N2): the fields list
     decides the arm, the tag is compared inside each arm, and the
     Just tail is proven empty with one null test instead of a second
     full arity walk — one fields projection instead of two, one fewer
     null test than the tag-first shape. Any other Data kind, tag, or
     arity rejects exactly as the reader's Just check — same [`User]
     D2/policy gating (kind probe, tag compares) and the same error
     texts: empty fields with a non-Nothing tag is the tag error; a
     singleton with a non-Just tag names the Nothing-arity rule (the
     value is neither a valid Just nor a valid Nothing, as before);
     a longer tail names the Just-arity rule. The dispatch validates
     to a unit value and the body runs after it in a plain [TLet]
     tail position — never under a join continuation. A [TLetCont]
     join (lane 95 r2 shape) is body-once in CPS and codegen, but its
     UPLC lambda sits in argument position of the binding redex, so
     the post-factor sharing walk ([src/uplc/share_post_factor.ml])
     must cross an argument-position lambda ([X] step) to reach any
     occurrence under the body and refuses every group there
     ([escape-lam]): programs with large shareable repeats lose the
     whole postshare shrink (lane 95 r3 B1: vaa_consumer 1947 -> 5036
     flat bytes at default, 31 vs 15 verifyEd25519 sites, while CPS
     node counts and pre-UPLC-opt bytes are identical modulo the
     dispatch). The [TLet]-unit shape keeps the body in pure
     straight-line tail position exactly like the reader path, so the
     walk — and every downstream sharing pass — sees the same term it
     shares on the reader path. The unit binding is unused but never
     dropped: its right-hand side provably may fail (the [TError]
     leaves), so the CPS shrinker (rule 2D: [cps_may_fail]) and the
     UPLC dead-binding elimination ([contains_error]/totality) both
     keep it, and the probe matrix pins every malformed Maybe shape
     still rejecting. *)
  let validate_maybe_datum_ignored ~data_var ~pair_var ~tag_var ~fields_var
      ~tag_error ~body =
    let d2 = Cabol_common.Check_policy.d2_on policy in
    let check_kind = fault_on || d2 in
    let ignore_unit = fresh_var "v3_maybe_ignore_unit" in
    let fields_empty = fresh_var "v3_maybe_fields_empty" in
    let tail_var = fresh_var "v3_maybe_fields_tail" in
    let tail_empty = fresh_var "v3_maybe_tail_empty" in
    let tag_is_nothing = fresh_var "v3_shape_maybe_tag_equal" in
    let tag_is_just = fresh_var "v3_shape_maybe_tag_equal" in
    let accept = mk_value VUnit in
    let dispatch =
      bind_primop PSndPair [TVar pair_var] fields_var
        (bind_primop PNullList [TVar fields_var] fields_empty
           (TIf (TVar fields_empty,
              bind_primop PEq
                [TVar tag_var; mk_value (VInt P.Maybe.nothing_tag)]
                tag_is_nothing
                (TIf (TVar tag_is_nothing, accept,
                   TError tag_error)),
              bind_primop PTailList [TVar fields_var] tail_var
                (bind_primop PNullList [TVar tail_var] tail_empty
                   (TIf (TVar tail_empty,
                      bind_primop PEq
                        [TVar tag_var; mk_value (VInt P.Maybe.just_tag)]
                        tag_is_just
                        (TIf (TVar tag_is_just, accept,
                           TError
                             "S-02A: invalid Spending Nothing arity")),
                      TError "S-02A: invalid Spending Just arity"))))))
    in
    let opened =
      if check_kind then
        H.require_kind ~policy ~kind:H.KConstr ~reject:tag_error data_var (
        bind_primop PUnConstrData [TVar data_var] pair_var (
          bind_primop PFstPair [TVar pair_var] tag_var dispatch))
      else
        bind_primop PUnConstrData [TVar data_var] pair_var (
          bind_primop PFstPair [TVar pair_var] tag_var dispatch)
    in
    TLet (ignore_unit, opened, body)
  in
  (* ScriptInfo destructuring (purpose-specific).  Each branch validates the
     selected purpose tag and exact field count before decoding its fields.
     The CURRENT-* names stay as aliases. Declared-children bindings
     come from the M4 walker on tagged records; untagged records keep
     the legacy datum bind. *)
  let with_scriptinfo body =
    match lowering with
    | Spending ->
      (* SpendingScript = Constr 1 [TxOutRef(0), MaybeDatum(1)].  Lane
         95 (user decision 2026-11-13): a program that never reads its
         datum accepts both Just and Nothing (Nothing is a legitimate
         ledger shape, CIP-69); a program that reads a datum field
         still requires Just, fail-closed with the named check. The
         tagged M4 walker path is unchanged. *)
      validate_constr ~tag_kind:`Purpose ~data_var:si_var ~pair_var:"v3_si_pair"
        ~tag_var:"v3_si_tag" ~fields_var:"v3_si_fields"
        ~tag:P.ScriptInfo.spending_tag
        ~tag_error:"S-02A: invalid Spending ScriptInfo tag"
        ~body:(bind_fields ~ledger:true ~family:`Payload
          ~from_var:"v3_si_fields" ~expected:2
          ~fields:[(0, "CURRENT-SPENDING-UTXO"); (1, "v3_maybeDatum")]
          ~reject:"S-02A: invalid Spending ScriptInfo arity"
          (* Lane 48r2 S2: the TxOutRef payload shape (table field 0);
             the Maybe datum keeps its Just check below. *)
          (check_ledger_field
             ~reject:"S-02A: invalid Spending TxOutRef payload"
             (List.nth (PP.spec PP.Spending).PP.fields 0)
             "CURRENT-SPENDING-UTXO"
          (if si_is_tagged then
             walk_si_children ~purpose_name:"Spending"
               ~fields_var:"v3_si_fields" body
           else if Cabol_common.Check_policy.datumnone_disabled_by_env ()
                   || spending_body_reads_datum_of body then
             validate_constr ~tag_kind:`User ~data_var:"v3_maybeDatum" ~pair_var:"v3_md_pair"
               ~tag_var:"v3_md_tag" ~fields_var:"v3_md_fields"
               ~tag:P.Maybe.just_tag
               ~tag_error:"S-02A: Spending datum is not Just"
               ~body:(bind_fields ~ledger:false ~family:`Payload
                 ~from_var:"v3_md_fields" ~expected:1
                 ~fields:[(0, datum_var)]
                 ~reject:"S-02A: invalid Spending Just arity" body)
           else
             validate_maybe_datum_ignored ~data_var:"v3_maybeDatum"
               ~pair_var:"v3_md_pair" ~tag_var:"v3_md_tag"
               ~fields_var:"v3_md_fields"
               ~tag_error:"S-02A: Spending datum is not Just" ~body)))
    | Minting ->
      (* MintingScript = Constr 0 [CurrencySymbol].  Keep the public role as
         Data, but check its required bytestring payload before binding
         it in the accepting branch. The kind probe above is the check:
         unwrap/re-wrap always roundtrips on bytes, so the equality arm
         could never reject and only cost bytes. *)
      validate_constr ~tag_kind:`Purpose ~data_var:si_var ~pair_var:"v3_mint_pair"
        ~tag_var:"v3_mint_tag" ~fields_var:"v3_mint_fields"
        ~tag:P.ScriptInfo.minting_tag
        ~tag_error:"S-02A: invalid Minting ScriptInfo tag"
        ~body:(bind_fields ~ledger:true ~family:`Payload
          ~from_var:"v3_mint_fields" ~expected:1
          ~fields:[(0, "v3_mint_currency_data")]
          ~reject:"S-02A: invalid Minting ScriptInfo arity"
          (H.require_kind ~policy ~unwraps:true
             ~skip:((not ledger_on) || (not si_payload_on))
             ~kind:H.KBytes
             ~reject:"S-02A: invalid Minting currency symbol payload"
             "v3_mint_currency_data"
             (if p4_keep then
                (* Pre-P4 lowering (333fe80be^): check and re-wrap the
                   bytestring payload, binding the roundtrip value. *)
                (bind_primop PUnBData [TVar "v3_mint_currency_data"]
                   "v3_mint_currency_bytes"
                   (bind_primop PBData [TVar "v3_mint_currency_bytes"]
                      "v3_mint_currency_roundtrip"
                      (bind_primop PEqualsData
                         [TVar "v3_mint_currency_data";
                          TVar "v3_mint_currency_roundtrip"]
                         "v3_mint_currency_valid"
                         (TIf (TVar "v3_mint_currency_valid",
                            (TLet ("CURRENT-POLICY-ID",
                               TVar "v3_mint_currency_roundtrip",
                               (if si_is_tagged then
                                  walk_si_children ~purpose_name:"Minting"
                                    ~fields_var:"v3_mint_fields" body
                                else
                                  bind_payload_if_read body (fun body ->
                                    bind_primop PHeadList
                                      [TVar "v3_mint_fields"] datum_var
                                      body)))),
                            TError
                              "S-02A: invalid Minting currency symbol payload")))))
              else
                (TLet ("CURRENT-POLICY-ID",
                   TVar "v3_mint_currency_data",
                   (if si_is_tagged then
                      walk_si_children ~purpose_name:"Minting"
                        ~fields_var:"v3_mint_fields" body
                    else
                      (* Positional payload: re-extract field 0
                         structurally (an alias would inline into
                         TSelect roots the backend cannot resolve). *)
                      bind_payload_if_read body (fun body ->
                        bind_primop PHeadList
                          [TVar "v3_mint_fields"] datum_var body)))))))
    | Certifying ->
      (* CertifyingScript = Constr 3 [Integer cert_index, TxCert]
         Bind CURRENT-CERT-INDEX as a raw (already-unwrapped) integer so
         contracts can use it directly in arithmetic / comparison. The
         kind probe above is the payload check: unwrap/re-wrap always
         roundtrips on integers, so the equality arm could never reject.
         Bind CURRENT-CERTIFICATE as raw Data (the cert Constr); the
         contract can destructure it with the usual Data primops. *)
      validate_constr ~tag_kind:`Purpose ~data_var:si_var ~pair_var:"v3_cert_pair"
        ~tag_var:"v3_cert_tag" ~fields_var:"v3_cert_fields"
        ~tag:P.ScriptInfo.certifying_tag
        ~tag_error:"S-02A: invalid Certifying ScriptInfo tag"
        ~body:(bind_fields ~ledger:true ~family:`Payload
          ~from_var:"v3_cert_fields" ~expected:2
          ~fields:[(0, "v3_cert_idx_data"); (1, "CURRENT-CERTIFICATE")]
          ~reject:"S-02A: invalid Certifying ScriptInfo arity"
          (H.require_kind ~policy ~unwraps:true
             ~skip:((not ledger_on) || (not si_payload_on))
             ~kind:H.KInt
             ~reject:"S-02A: invalid Certifying certificate index payload"
             "v3_cert_idx_data"
             (if p4_keep then
                (* Pre-P4 lowering (333fe80be^): validate the integer
                   Data roundtrip, binding the unwrapped value. *)
                (bind_primop PUnIData [TVar "v3_cert_idx_data"]
                   "v3_cert_idx"
                   (bind_primop PIData [TVar "v3_cert_idx"]
                      "v3_cert_idx_roundtrip"
                      (bind_primop PEqualsData
                         [TVar "v3_cert_idx_data";
                          TVar "v3_cert_idx_roundtrip"]
                         "v3_cert_idx_valid"
                         (TIf (TVar "v3_cert_idx_valid",
                            (TLet ("CURRENT-CERT-INDEX",
                               TVar "v3_cert_idx",
                               (check_ledger_field
                                  ~reject:"S-02A: invalid Certifying certificate payload"
                                  (List.nth (PP.spec PP.Certifying).PP.fields 1)
                                  "CURRENT-CERTIFICATE"
                               (if si_is_tagged then
                                  walk_si_children ~purpose_name:"Certifying"
                                    ~fields_var:"v3_cert_fields" body
                                else
                                  bind_payload_if_read body (fun body ->
                                    bind_primop PTailList
                                      [TVar "v3_cert_fields"]
                                      "v3_cert_datum_tail"
                                      (bind_primop PHeadList
                                         [TVar "v3_cert_datum_tail"] datum_var
                                         body)))))),
                            TError
                              "S-02A: invalid Certifying certificate index payload")))))
              else
                (bind_primop PUnIData [TVar "v3_cert_idx_data"]
                   "v3_cert_idx"
                   (TLet ("CURRENT-CERT-INDEX",
                     TVar "v3_cert_idx",
                     (check_ledger_field
                        ~reject:"S-02A: invalid Certifying certificate payload"
                        (List.nth (PP.spec PP.Certifying).PP.fields 1)
                        "CURRENT-CERTIFICATE"
                     (if si_is_tagged then
                        walk_si_children ~purpose_name:"Certifying"
                          ~fields_var:"v3_cert_fields" body
                      else
                        (* Positional payload: field 1, structurally. *)
                        bind_payload_if_read body (fun body ->
                          bind_primop PTailList [TVar "v3_cert_fields"]
                            "v3_cert_datum_tail"
                            (bind_primop PHeadList
                               [TVar "v3_cert_datum_tail"] datum_var body))))))))))
    | Rewarding ->
      (* RewardingScript = Constr 2 [Credential]
         Bind CURRENT-STAKE-CRED (Data, holding the Credential Constr
         tag + hash payload) so contracts can extract the script-hash
         or pubkey-hash and assert equality against an expected value. *)
      validate_constr ~tag_kind:`Purpose ~data_var:si_var ~pair_var:"v3_rew_pair"
        ~tag_var:"v3_rew_tag" ~fields_var:"v3_rew_fields"
        ~tag:P.ScriptInfo.rewarding_tag
        ~tag_error:"S-02A: invalid Rewarding ScriptInfo tag"
        ~body:(bind_fields ~ledger:true ~family:`Payload
          ~from_var:"v3_rew_fields" ~expected:1
          ~fields:[(0, "CURRENT-STAKE-CRED")]
          ~reject:"S-02A: invalid Rewarding ScriptInfo arity"
          (* Lane 48r2 S2: the Credential payload shape (table field 0). *)
          (check_ledger_field
             ~reject:"S-02A: invalid Rewarding credential payload"
             (List.nth (PP.spec PP.Rewarding).PP.fields 0)
             "CURRENT-STAKE-CRED"
          (if si_is_tagged then
             walk_si_children ~purpose_name:"Rewarding"
               ~fields_var:"v3_rew_fields" body
           else
             bind_payload_if_read body (fun body ->
               bind_primop PHeadList [TVar "v3_rew_fields"] datum_var body))))
    | Voting ->
      (* VotingScript = Constr 4 [Voter]
         Bind CURRENT-VOTER (Data, holding the Voter Constr — one of
         CommitteeVoter / DRepVoter / StakePoolVoter). The contract can
         match on the outer tag or read the inner credential. *)
      validate_constr ~tag_kind:`Purpose ~data_var:si_var ~pair_var:"v3_vote_pair"
        ~tag_var:"v3_vote_tag" ~fields_var:"v3_vote_fields"
        ~tag:P.ScriptInfo.voting_tag
        ~tag_error:"S-02A: invalid Voting ScriptInfo tag"
        ~body:(bind_fields ~ledger:true ~family:`Payload
          ~from_var:"v3_vote_fields" ~expected:1
          ~fields:[(0, "CURRENT-VOTER")]
          ~reject:"S-02A: invalid Voting ScriptInfo arity"
          (* Lane 48r2 S2: the Voter payload shape (table field 0). *)
          (check_ledger_field
             ~reject:"S-02A: invalid Voting voter payload"
             (List.nth (PP.spec PP.Voting).PP.fields 0)
             "CURRENT-VOTER"
          (if si_is_tagged then
             walk_si_children ~purpose_name:"Voting"
               ~fields_var:"v3_vote_fields" body
           else
             bind_payload_if_read body (fun body ->
               bind_primop PHeadList [TVar "v3_vote_fields"] datum_var body))))
    | Proposing ->
      (* ProposingScript = Constr 5 [Integer, ProposalProcedure]
         Bind CURRENT-PROPOSAL-INDEX (UnIData'd integer, the index into
         txInfo.proposalProcedures) and CURRENT-PROPOSAL (the raw Data
         Constr; ProposalProcedure carries deposit, return address,
         governance action). The kind probe above is the payload check:
         unwrap/re-wrap always roundtrips on integers, so the equality
         arm could never reject and only cost bytes. *)
      validate_constr ~tag_kind:`Purpose ~data_var:si_var ~pair_var:"v3_prop_pair"
        ~tag_var:"v3_prop_tag" ~fields_var:"v3_prop_fields"
        ~tag:P.ScriptInfo.proposing_tag
        ~tag_error:"S-02A: invalid Proposing ScriptInfo tag"
        ~body:(bind_fields ~ledger:true ~family:`Payload
          ~from_var:"v3_prop_fields" ~expected:2
          ~fields:[(0, "v3_prop_idx_data"); (1, "CURRENT-PROPOSAL")]
          ~reject:"S-02A: invalid Proposing ScriptInfo arity"
          (H.require_kind ~policy ~unwraps:true
             ~skip:((not ledger_on) || (not si_payload_on))
             ~kind:H.KInt
             ~reject:"S-02A: invalid Proposing proposal index payload"
             "v3_prop_idx_data"
             (if p4_keep then
                (* Pre-P4 lowering (333fe80be^): validate the integer
                   Data roundtrip, binding the unwrapped value. *)
                (bind_primop PUnIData [TVar "v3_prop_idx_data"]
                   "v3_prop_idx"
                   (bind_primop PIData [TVar "v3_prop_idx"]
                      "v3_prop_idx_roundtrip"
                      (bind_primop PEqualsData
                         [TVar "v3_prop_idx_data";
                          TVar "v3_prop_idx_roundtrip"]
                         "v3_prop_idx_valid"
                         (TIf (TVar "v3_prop_idx_valid",
                            (TLet ("CURRENT-PROPOSAL-INDEX",
                               TVar "v3_prop_idx",
                               (check_ledger_field
                                  ~reject:"S-02A: invalid Proposing proposal payload"
                                  (List.nth (PP.spec PP.Proposing).PP.fields 1)
                                  "CURRENT-PROPOSAL"
                               (if si_is_tagged then
                                  walk_si_children ~purpose_name:"Proposing"
                                    ~fields_var:"v3_prop_fields" body
                                else
                                  bind_payload_if_read body (fun body ->
                                    bind_primop PTailList
                                      [TVar "v3_prop_fields"]
                                      "v3_prop_datum_tail"
                                      (bind_primop PHeadList
                                         [TVar "v3_prop_datum_tail"] datum_var
                                         body)))))),
                            TError
                              "S-02A: invalid Proposing proposal index payload")))))
              else
                (bind_primop PUnIData [TVar "v3_prop_idx_data"]
                   "v3_prop_idx"
                   (TLet ("CURRENT-PROPOSAL-INDEX",
                     TVar "v3_prop_idx",
                     (check_ledger_field
                        ~reject:"S-02A: invalid Proposing proposal payload"
                        (List.nth (PP.spec PP.Proposing).PP.fields 1)
                        "CURRENT-PROPOSAL"
                     (if si_is_tagged then
                        walk_si_children ~purpose_name:"Proposing"
                          ~fields_var:"v3_prop_fields" body
                      else
                        (* Positional payload: field 1, structurally. *)
                        bind_payload_if_read body (fun body ->
                          bind_primop PTailList [TVar "v3_prop_fields"]
                            "v3_prop_datum_tail"
                            (bind_primop PHeadList
                               [TVar "v3_prop_datum_tail"] datum_var body))))))))))
  in

  (* R2 tail: the script-info item is bound raw, but the position
     must still hold a constructor — the roundtrip through
     UnConstrData/ConstrData fails closed on any other Data while
     binding the value unchanged, so a malformed script info
     rejects. Any tag and any arity passes. *)
  let si_tail body =
    match purpose with
    | Any_purpose ->
        let pair_var = fresh_var "v3_any_si_pair" in
        let tag_var = fresh_var "v3_any_si_tag" in
        let fields_var = fresh_var "v3_any_si_fields" in
        (* M4: ANY binds no walker, so a tagged record's allocated
           flags bind here to not-omitted. *)
        let body =
          Transform_si_walker.bind_any_fallback_flags ctx.omitted_flags
            body
        in
        (* The outer constructor is required (kind first); its tag and
           field count stay arbitrary. *)
        H.require_kind ~policy ~unwraps:true ~skip:(not ledger_on)
          ~kind:H.KConstr
          ~reject:"S-02A: invalid ANY ScriptInfo (not a constructor)" si_var
        (bind_primop PUnConstrData [TVar si_var] pair_var
          (bind_primop PFstPair [TVar pair_var] tag_var
             (bind_primop PSndPair [TVar pair_var] fields_var
                (bind_primop PConstrData [TVar tag_var; TVar fields_var]
                   si_var body))))
    | Named _ | No_context -> with_scriptinfo body
  in

  (* ScriptContext = Constr 0 [TxInfo(0), Redeemer(1), ScriptInfo(2)]. *)
  let term =
  validate_constr ~tag_kind:`Envelope ~data_var:"ctx" ~pair_var:"v3_ctx_pair"
    ~tag_var:"v3_ctx_tag" ~fields_var:"v3_ctx_fields"
    ~tag:P.ScriptContext.constr_tag
    ~tag_error:"S-02A: invalid ScriptContext tag"
    ~body:(bind_fields ~ledger:true ~family:`Envelope
      ~from_var:"v3_ctx_fields" ~expected:(P.ScriptContext.script_info_idx + 1)
      ~fields:[(P.ScriptContext.txinfo_idx, ctx_var);
               (P.ScriptContext.redeemer_idx, rdr_var);
               (P.ScriptContext.script_info_idx, si_var)]
      ~reject:"S-02A: invalid ScriptContext arity"
      (validate_constr ~tag_kind:`Envelope ~data_var:ctx_var ~pair_var:"v3_txinfo_pair"
         ~tag_var:"v3_txinfo_tag" ~fields_var:"v3_txinfo_fields"
         ~tag:P.TxInfo.constr_tag
         ~tag_error:"S-02A: invalid TxInfo tag"
         ~body:(with_txinfo_typed
            (si_tail
             (let body =
                wrap_reference_input_lookups ctx
                  ~txinfo_fields_var:"v3_txinfo_fields"
                  ref_input_bindings body
              in
              wrap_txinfo_field_caches ctx
                ~already_bound:txinfo_bound_idxs
                ~txinfo_fields_var:"v3_txinfo_fields" body)))))
  in
  match purpose, pieces.context with
  (* R1: no paragraph and no context record — no preamble at all.
     The compiled script ignores its argument. *)
  | No_context, None -> body
  | _, Some name when not (same_ident name "ctx") ->
      TLet (name, TVar "ctx", term)
  | _ -> term

(** Process SELECT statements from the ENVIRONMENT DIVISION.

    Wraps the body with bindings for each SELECT clause:
    * UTXO-REFERENCE → TxOutRef Data constant
      ([Constr 0 [B hash, I idx]])
    * SCRIPT-HASH / KEY-HASH / selected hash constants →
      hex-decoded Data ByteString constant ([B hash])
    * ASSET-NAME → raw Data ByteString constant ([B bytes])
    * REFERENCE-INPUT → handled separately in
      [wrap_reference_input_lookups], not here. *)
let selected_script_credential_cache caches name =
  List.find_opt
    (fun cache -> same_ident cache.script_credential_hash_var name)
    caches

let selected_script_hash_operand_name selected_names = function
  | OpIdentifier name when List.exists (same_ident name) selected_names ->
      Some name
  | _ -> None

let bump_selected_script_hash_use selected_names operand counts =
  match selected_script_hash_operand_name selected_names operand with
  | Some name ->
      List.map
        (fun (selected_name, count) ->
          if same_ident selected_name name then (selected_name, count + 1)
          else (selected_name, count))
        counts
  | None -> counts

let script_hash_helper_uses_in_function selected_names name args counts =
  match String.uppercase_ascii name, args with
  | ("COUNT-TX-INPUTS-AT-SCRIPT" | "COUNT_TX_INPUTS_AT_SCRIPT"), [hash_op]
  | ("COUNT-TX-OUTPUTS-AT-SCRIPT" | "COUNT_TX_OUTPUTS_AT_SCRIPT"), [hash_op]
  | ("SUM-INPUT-VALUE-AT-SCRIPT" | "SUM_INPUT_VALUE_AT_SCRIPT"),
    [hash_op; _; _]
  | ("SUM-OUTPUT-VALUE-AT-SCRIPT" | "SUM_OUTPUT_VALUE_AT_SCRIPT"),
    [hash_op; _; _] ->
      bump_selected_script_hash_use selected_names hash_op counts
  | _ -> counts

let rec selected_script_hash_uses_in_operand selected_names operand counts =
  match operand with
  | OpFunctionCall (name, args) ->
      let counts =
        script_hash_helper_uses_in_function selected_names name args counts
      in
      List.fold_left
        (fun acc arg ->
          selected_script_hash_uses_in_operand selected_names arg acc)
        counts args
  | OpArrayAccess (_, indices) | OpQualifiedArray (_, _, indices) ->
      List.fold_left
        (fun acc index ->
          selected_script_hash_uses_in_operand selected_names index acc)
        counts indices
  | OpIdentifier _ | OpQualified _ | OpQualifiedMulti _ | OpLiteral _
  | OpInteger _ | OpBool _ | OpDecimal _ ->
      counts

let rec selected_script_hash_uses_in_arithmetic selected_names expr counts =
  match expr with
  | AEOperand operand ->
      selected_script_hash_uses_in_operand selected_names operand counts
  | AEBinary (left, _, right) ->
      let counts =
        selected_script_hash_uses_in_arithmetic selected_names left.node counts
      in
      selected_script_hash_uses_in_arithmetic selected_names right.node counts
  | AELengthOf _ -> counts

let selected_script_hash_uses_in_call selected_names call counts =
  match call.call_target with
  | CallLiteral name ->
      script_hash_helper_uses_in_function selected_names name call.using_params
        counts
  | CallIdentifier _ -> counts

let selected_script_hash_uses_in_continuing_clause selected_names clause
    counts =
  match clause with
  | ContinuingCount operand ->
      selected_script_hash_uses_in_operand selected_names operand counts
  | ContinuingDatumConstr (_, operands) ->
      List.fold_left
        (fun acc operand ->
          selected_script_hash_uses_in_operand selected_names operand acc)
        counts operands
  | ContinuingDatumFrom (_, replacements) ->
      List.fold_left
        (fun acc replacement ->
          selected_script_hash_uses_in_operand selected_names
            replacement.replace_value acc)
        counts replacements
  | ContinuingValue (policy, name, amount) ->
      selected_script_hash_uses_in_operand selected_names amount
        (selected_script_hash_uses_in_operand selected_names name
          (selected_script_hash_uses_in_operand selected_names policy counts))

let rec selected_script_hash_uses_in_assert selected_names atype counts =
  match atype with
  | AssertWithReason (inner, _) ->
      selected_script_hash_uses_in_assert selected_names inner counts
  | AssertOutputAtScriptHash (_, name) ->
      bump_selected_script_hash_use selected_names (OpIdentifier name) counts
  | AssertContinuingOutput (_, script_hash, clauses) ->
      List.fold_left
        (fun acc clause ->
          let acc =
            match clause with
            | ContinuingCount _ ->
                bump_selected_script_hash_use selected_names
                  (OpIdentifier script_hash) acc
            | _ -> acc
          in
          selected_script_hash_uses_in_continuing_clause selected_names clause acc)
        (bump_selected_script_hash_use selected_names
          (OpIdentifier script_hash) counts)
        clauses
  | AssertOutputDatumConstr (_, _, operands) ->
      List.fold_left
        (fun acc operand ->
          selected_script_hash_uses_in_operand selected_names operand acc)
        counts operands
  | AssertOutputDatumFrom (_, _, replacements) ->
      List.fold_left
        (fun acc replacement ->
          selected_script_hash_uses_in_operand selected_names
            replacement.replace_value acc)
        counts replacements
  | AssertOutputHasValue _ | AssertOutputHasDatum _ | AssertOutputMatches _
  | AssertMintedValue _ | AssertTxInputAtScriptHash _ ->
      counts

let output_count_value_fusion_hash_operand ctx count_stmt count_if_stmt sum_stmt
    sum_if_stmt rest_after =
  match count_stmt.node, sum_stmt.node with
  | CallStmt count_call, CallStmt sum_call -> (
      match
        ( literal_call_name count_call,
          literal_call_name sum_call,
          count_call.returning,
          sum_call.returning,
          count_call.using_params,
          sum_call.using_params,
          reject_if_payload count_if_stmt,
          reject_if_payload sum_if_stmt )
      with
      | ( Some "count-tx-outputs-at-script",
          Some "sum-output-value-at-script",
          Some count_result,
          Some sum_result,
          [count_hash_op],
          [sum_hash_op; policy_op; name_op],
          Some (count_condition, _),
          Some (sum_condition, _) )
        when operand_equal count_hash_op sum_hash_op
             && not (is_empty_literal_operand policy_op)
             && not (is_empty_literal_operand name_op)
             && Option.is_some
                  (Transform_v3_helpers.output_value_map_bounds
                     ctx.linkage_records)
             && not (stmts_mention count_result
                       (sum_stmt :: sum_if_stmt :: rest_after))
             && not (stmts_mention sum_result rest_after) -> (
          match
            ( exact_count_reject_value count_result count_condition,
              exact_count_reject_value sum_result sum_condition,
              Transform_v3_helpers.txinfo_occurs_bound
                ctx.linkage_records Cabol_common.Plutus_v3.TxInfo.outputs )
          with
          | Some 1, Some expected, Some _ when expected >= 0 ->
              Some count_hash_op
          | _ -> None)
      | _ -> None)
  | _ -> None

let selected_script_credential_use_counts ctx selected_names procedure =
  let initial_counts = List.map (fun name -> (name, 0)) selected_names in
  let rec count_one_stmt stmt counts =
    match stmt.node with
    | CallStmt call -> selected_script_hash_uses_in_call selected_names call counts
    | MoveStmt (src, dest) | MoveDisclosureStmt (src, dest) ->
        let counts =
          selected_script_hash_uses_in_operand selected_names src.node counts
        in
        selected_script_hash_uses_in_operand selected_names dest counts
    | ComputeStmt { expr; _ } ->
        selected_script_hash_uses_in_arithmetic selected_names expr.node counts
    | IfStmt { then_stmts; else_stmts; _ } ->
        let counts = count_stmts then_stmts counts in
        Option.fold ~none:counts ~some:(fun stmts -> count_stmts stmts counts)
          else_stmts
    | EvaluateStmt { when_clauses; when_other; _ } ->
        let counts =
          List.fold_left
            (fun acc (_, stmts) -> count_stmts stmts acc)
            counts when_clauses
        in
        Option.fold ~none:counts ~some:(fun stmts -> count_stmts stmts counts)
          when_other
    | EvaluateMatchingStmt { arms; when_other; _ } ->
        let counts =
          List.fold_left
            (fun acc arm -> count_stmts arm.arm_stmts acc)
            counts arms
        in
        Option.fold ~none:counts ~some:(fun stmts -> count_stmts stmts counts)
          when_other
    | PerformStmt
        (PerformVarying { body; _ } | PerformUntil { body; _ }
        | PerformVaryingMap { body; _ } | PerformTimes { body; _ }) ->
        count_stmts body counts
    | PerformStmt (PerformTestAfter inner) -> (
        (* Lane 44 r7 (G1): sites inside the wrapper count exactly as
           in the wrapped loop. *)
        match inner with
        | PerformVarying { body; _ } | PerformUntil { body; _ }
        | PerformVaryingMap { body; _ } | PerformTimes { body; _ } ->
            count_stmts body counts
        | PerformTestAfter _ | PerformParagraph _ | PerformThru _ ->
            counts)
    | SearchStmt (SearchBasic { at_end; when_clauses; _ }) ->
        let counts = count_stmts at_end counts in
        List.fold_left
          (fun acc (_, stmts) -> count_stmts stmts acc)
          counts when_clauses
    | SearchStmt (SearchAll { at_end; when_clause = _, stmts; _ }) ->
        count_stmts stmts (count_stmts at_end counts)
    | AddStmt { source; dest; _ } | SubtractStmt { source; dest; _ } ->
        let counts =
          selected_script_hash_uses_in_operand selected_names source.node counts
        in
        selected_script_hash_uses_in_operand selected_names dest counts
    | InspectReplacingStmt { search; replacement; _ } ->
        let counts =
          selected_script_hash_uses_in_operand selected_names search counts
        in
        selected_script_hash_uses_in_operand selected_names replacement counts
    | DisplayStmt operand ->
        selected_script_hash_uses_in_operand selected_names operand counts
    | StringStmt { sources; _ } ->
        List.fold_left
          (fun acc (operand, delimiter) ->
            let acc =
              selected_script_hash_uses_in_operand selected_names operand acc
            in
            match delimiter with
            | Some (DelimitedBy delimiter_operand) ->
                selected_script_hash_uses_in_operand selected_names
                  delimiter_operand acc
            | Some DelimitedSize | None -> acc)
          counts sources
    | UnstringStmt { source; delimiters; _ } ->
        List.fold_left
          (fun acc operand ->
            selected_script_hash_uses_in_operand selected_names operand acc)
          (selected_script_hash_uses_in_operand selected_names source counts)
          delimiters
    | SetStmt (SetIndex (_, operand)) ->
        selected_script_hash_uses_in_operand selected_names operand counts
    | AssertStmt atype ->
        selected_script_hash_uses_in_assert selected_names atype counts
    | PerformStmt (PerformParagraph _ | PerformThru _)
    | InspectStmt _ | ValidateStmt _ | RejectStmt _
    | RejectTransactionStmt _ | GobackStmt _ | AcceptStmt | SetStmt _
    | ExitCircuitStmt | ExitPerformStmt | ExitPerformCycleStmt
    | ContinueStmt
    | MoveCorresponding _ ->
        counts
  and count_stmts stmts counts =
    match stmts with
    | count_call_stmt :: count_if_stmt :: sum_call_stmt :: sum_if_stmt :: rest -> (
        match
          output_count_value_fusion_hash_operand ctx count_call_stmt
            count_if_stmt sum_call_stmt sum_if_stmt rest
        with
        | Some hash_op ->
            let counts =
              bump_selected_script_hash_use selected_names hash_op counts
            in
            count_stmts rest counts
        | None ->
            count_stmts (count_if_stmt :: sum_call_stmt :: sum_if_stmt :: rest)
              (count_one_stmt count_call_stmt counts))
    | stmt :: rest ->
        count_stmts rest (count_one_stmt stmt counts)
    | [] -> counts
  in
  List.fold_left
    (fun counts paragraph ->
      count_stmts (List.concat paragraph.node.sentences) counts)
    initial_counts procedure.node.paragraphs

let function_lovelace_lookup_count ctx name args =
  match String.uppercase_ascii name, args with
  | ("VALUE-OF-INPUT-ASSET" | "VALUE_OF_INPUT_ASSET"),
    [OpInteger _; policy_op; name_op]
  | ("VALUE-OF-OUTPUT-ASSET" | "VALUE_OF_OUTPUT_ASSET"),
    [OpInteger _; policy_op; name_op]
  | ("SUM-OUTPUT-VALUE-AT-ADDRESS" | "SUM_OUTPUT_VALUE_AT_ADDRESS"),
    [_; policy_op; name_op]
    when is_empty_literal_operand policy_op
         && is_empty_literal_operand name_op ->
      1
  | ("SUM-INPUT-VALUE-AT-SCRIPT" | "SUM_INPUT_VALUE_AT_SCRIPT"),
    [_; policy_op; name_op]
    when is_empty_literal_operand policy_op
         && is_empty_literal_operand name_op
         && Option.is_some
              (Transform_v3_helpers.txinfo_occurs_bound
                 ctx.linkage_records Cabol_common.Plutus_v3.TxInfo.inputs) ->
      1
  | ("SUM-OUTPUT-VALUE-AT-SCRIPT" | "SUM_OUTPUT_VALUE_AT_SCRIPT"),
    [_; policy_op; name_op]
    when is_empty_literal_operand policy_op
         && is_empty_literal_operand name_op
         && Option.is_some
              (Transform_v3_helpers.txinfo_occurs_bound
                 ctx.linkage_records Cabol_common.Plutus_v3.TxInfo.outputs) ->
      1
  | ("COUNT-TX-OUTPUTS-AT-ADDRESS-WITH-LOVELACE-AT-LEAST"
    | "COUNT_TX_OUTPUTS_AT_ADDRESS_WITH_LOVELACE_AT_LEAST"),
    [_; _]
  | ("COUNT-TX-INPUTS-AT-ADDRESS-WITH-LOVELACE-AT-LEAST"
    | "COUNT_TX_INPUTS_AT_ADDRESS_WITH_LOVELACE_AT_LEAST"),
    [_; _] ->
      1
  | _ -> 0

let rec lovelace_lookup_count_in_operand ctx = function
  | OpFunctionCall (name, args) ->
      function_lovelace_lookup_count ctx name args
      + List.fold_left
          (fun acc arg -> acc + lovelace_lookup_count_in_operand ctx arg)
          0 args
  | OpArrayAccess (_, indices) | OpQualifiedArray (_, _, indices) ->
      List.fold_left
        (fun acc index -> acc + lovelace_lookup_count_in_operand ctx index)
        0 indices
  | OpIdentifier _ | OpQualified _ | OpQualifiedMulti _ | OpLiteral _
  | OpInteger _ | OpBool _ | OpDecimal _ ->
      0

let rec lovelace_lookup_count_in_arithmetic ctx expr =
  match expr.node with
  | AEOperand operand -> lovelace_lookup_count_in_operand ctx operand
  | AEBinary (left, _, right) ->
      lovelace_lookup_count_in_arithmetic ctx left
      + lovelace_lookup_count_in_arithmetic ctx right
  | AELengthOf _ -> 0

let rec lovelace_lookup_count_in_condition ctx cond =
  match cond.node with
  | CondCompare (left, _, right) ->
      lovelace_lookup_count_in_arithmetic ctx left
      + lovelace_lookup_count_in_arithmetic ctx right
  | CondContainsOp (_, operand) | CondIn (operand, _) ->
      lovelace_lookup_count_in_operand ctx operand
  | CondNot inner -> lovelace_lookup_count_in_condition ctx inner
  | CondAnd (left, right) | CondOr (left, right) ->
      lovelace_lookup_count_in_condition ctx left
      + lovelace_lookup_count_in_condition ctx right
  | CondIdentifier _ | CondQualified _ | CondContains _
  | CondTrue | CondFalse ->
      0

let lovelace_lookup_count_in_value_or_condition ctx voc =
  match voc.node with
  | ValueCond operand -> lovelace_lookup_count_in_operand ctx operand
  | Condition cond -> lovelace_lookup_count_in_condition ctx cond
  | RangeCond (low, high) ->
      lovelace_lookup_count_in_operand ctx low
      + lovelace_lookup_count_in_operand ctx high

let lovelace_lookup_count_in_datum_replacement ctx replacement =
  lovelace_lookup_count_in_operand ctx replacement.replace_value

let lovelace_lookup_count_in_continuing_clause ctx = function
  | ContinuingCount operand -> lovelace_lookup_count_in_operand ctx operand
  | ContinuingDatumConstr (_, operands) ->
      List.fold_left
        (fun acc operand -> acc + lovelace_lookup_count_in_operand ctx operand)
        0 operands
  | ContinuingDatumFrom (_, replacements) ->
      List.fold_left
        (fun acc replacement ->
           acc + lovelace_lookup_count_in_datum_replacement ctx replacement)
        0 replacements
  | ContinuingValue (policy_op, name_op, expected_op) ->
      let direct =
        if is_empty_literal_operand policy_op
           && is_empty_literal_operand name_op then
          1
        else
          0
      in
      direct
      + lovelace_lookup_count_in_operand ctx policy_op
      + lovelace_lookup_count_in_operand ctx name_op
      + lovelace_lookup_count_in_operand ctx expected_op

let rec lovelace_lookup_count_in_assert ctx = function
  | AssertWithReason (inner, _) -> lovelace_lookup_count_in_assert ctx inner
  | AssertOutputDatumConstr (_, _, operands) ->
      List.fold_left
        (fun acc operand -> acc + lovelace_lookup_count_in_operand ctx operand)
        0 operands
  | AssertOutputDatumFrom (_, _, replacements) ->
      List.fold_left
        (fun acc replacement ->
           acc + lovelace_lookup_count_in_datum_replacement ctx replacement)
        0 replacements
  | AssertContinuingOutput (_, _, clauses) ->
      List.fold_left
        (fun acc clause ->
           acc + lovelace_lookup_count_in_continuing_clause ctx clause)
        0 clauses
  | AssertOutputHasValue _ | AssertOutputAtScriptHash _
  | AssertOutputHasDatum _ | AssertOutputMatches _
  | AssertMintedValue _ | AssertTxInputAtScriptHash _ ->
      0

let lovelace_lookup_count_in_validate ctx = function
  | ValidateSignatureThreshold threshold ->
      lovelace_lookup_count_in_operand ctx threshold.threshold_at_least
  | ValidateSignature _ | ValidateTimeAfter _
  | ValidateTimeBefore _ | ValidateRangeEndAfter _ ->
      0

let rec lovelace_lookup_count_in_stmt ctx stmt =
  match stmt.node with
  | CallStmt call ->
      let call_count =
        match call.call_target with
        | CallLiteral name ->
            function_lovelace_lookup_count ctx name call.using_params
        | CallIdentifier _ -> 0
      in
      call_count
      + List.fold_left
          (fun acc operand -> acc + lovelace_lookup_count_in_operand ctx operand)
          0 call.using_params
  | MoveStmt (source, dest) | MoveDisclosureStmt (source, dest) ->
      lovelace_lookup_count_in_operand ctx source.node
      + lovelace_lookup_count_in_operand ctx dest
  | MoveCorresponding _ -> 0
  | AddStmt { source; dest; on_size_error; not_on_size_error; _ }
  | SubtractStmt { source; dest; on_size_error; not_on_size_error; _ } ->
      lovelace_lookup_count_in_operand ctx source.node
      + lovelace_lookup_count_in_operand ctx dest
      + Option.fold ~none:0 ~some:(lovelace_lookup_count_in_stmts ctx)
          on_size_error
      + Option.fold
          ~none:0 ~some:(lovelace_lookup_count_in_stmts ctx) not_on_size_error
  | ComputeStmt { expr; on_size_error; not_on_size_error; _ } ->
      lovelace_lookup_count_in_arithmetic ctx expr
      + Option.fold ~none:0 ~some:(lovelace_lookup_count_in_stmts ctx)
          on_size_error
      + Option.fold
          ~none:0 ~some:(lovelace_lookup_count_in_stmts ctx) not_on_size_error
  | IfStmt { condition; then_stmts; else_stmts } ->
      lovelace_lookup_count_in_condition ctx condition
      + lovelace_lookup_count_in_stmts ctx then_stmts
      + Option.fold ~none:0 ~some:(lovelace_lookup_count_in_stmts ctx)
          else_stmts
  | EvaluateStmt { when_clauses; when_other; _ } ->
      List.fold_left
        (fun acc (voc, stmts) ->
           acc + lovelace_lookup_count_in_value_or_condition ctx voc
           + lovelace_lookup_count_in_stmts ctx stmts)
        0 when_clauses
      + Option.fold ~none:0 ~some:(lovelace_lookup_count_in_stmts ctx)
          when_other
  | EvaluateMatchingStmt { arms; when_other; _ } ->
      List.fold_left
        (fun acc arm -> acc + lovelace_lookup_count_in_stmts ctx arm.arm_stmts)
        0 arms
      + Option.fold ~none:0 ~some:(lovelace_lookup_count_in_stmts ctx)
          when_other
  | PerformStmt perform -> lovelace_lookup_count_in_perform ctx perform
  | ValidateStmt validate -> lovelace_lookup_count_in_validate ctx validate
  | AssertStmt atype -> lovelace_lookup_count_in_assert ctx atype
  | DisplayStmt operand -> lovelace_lookup_count_in_operand ctx operand
  | StringStmt { sources; _ } ->
      List.fold_left
        (fun acc (operand, delimiter) ->
           let delimiter_count =
             match delimiter with
             | Some (DelimitedBy delimiter_operand) ->
                 lovelace_lookup_count_in_operand ctx delimiter_operand
             | Some DelimitedSize | None -> 0
           in
           acc + lovelace_lookup_count_in_operand ctx operand + delimiter_count)
        0 sources
  | UnstringStmt { source; delimiters; _ } ->
      lovelace_lookup_count_in_operand ctx source
      + List.fold_left
          (fun acc delimiter ->
             acc + lovelace_lookup_count_in_operand ctx delimiter)
          0 delimiters
  | InspectReplacingStmt { search; replacement; _ } ->
      lovelace_lookup_count_in_operand ctx search
      + lovelace_lookup_count_in_operand ctx replacement
  | SearchStmt search -> lovelace_lookup_count_in_search ctx search
  | SetStmt (SetIndex (_, operand)) ->
      lovelace_lookup_count_in_operand ctx operand
  | GobackStmt operand ->
      Option.fold ~none:0 ~some:(lovelace_lookup_count_in_operand ctx) operand
  | InspectStmt _ | RejectStmt _ | RejectTransactionStmt _
  | AcceptStmt | SetStmt (SetCondition _)
  | ExitCircuitStmt | ExitPerformStmt | ExitPerformCycleStmt | ContinueStmt ->
      0

and lovelace_lookup_count_in_perform ctx = function
  | PerformVarying { from; by; until; body; _ } ->
      lovelace_lookup_count_in_operand ctx from.node
      + lovelace_lookup_count_in_operand ctx by.node
      + lovelace_lookup_count_in_condition ctx until
      + lovelace_lookup_count_in_stmts ctx body
  | PerformUntil { until; body } ->
      lovelace_lookup_count_in_condition ctx until
      + lovelace_lookup_count_in_stmts ctx body
  | PerformVaryingMap { body; _ } ->
      lovelace_lookup_count_in_stmts ctx body
  | PerformTimes { count; body } ->
      (* Lane 44 r7 (G1): the count is a read like FROM/BY. *)
      lovelace_lookup_count_in_operand ctx count.node
      + lovelace_lookup_count_in_stmts ctx body
  | PerformTestAfter inner -> (
      (* Lane 44 r7 (G1): the wrapper is transparent. *)
      match inner with
      | PerformVarying { from; by; until; body; _ } ->
          lovelace_lookup_count_in_operand ctx from.node
          + lovelace_lookup_count_in_operand ctx by.node
          + lovelace_lookup_count_in_condition ctx until
          + lovelace_lookup_count_in_stmts ctx body
      | PerformUntil { until; body } ->
          lovelace_lookup_count_in_condition ctx until
          + lovelace_lookup_count_in_stmts ctx body
      | PerformVaryingMap { body; _ } ->
          lovelace_lookup_count_in_stmts ctx body
      | PerformTimes { count; body } ->
          lovelace_lookup_count_in_operand ctx count.node
          + lovelace_lookup_count_in_stmts ctx body
      | PerformTestAfter _ | PerformParagraph _ | PerformThru _ -> 0)
  | PerformParagraph _ | PerformThru _ -> 0

and lovelace_lookup_count_in_search ctx = function
  | SearchBasic { at_end; when_clauses; _ } ->
      lovelace_lookup_count_in_stmts ctx at_end
      + List.fold_left
          (fun acc (condition, stmts) ->
             acc + lovelace_lookup_count_in_condition ctx condition
             + lovelace_lookup_count_in_stmts ctx stmts)
          0 when_clauses
  | SearchAll { at_end; when_clause; _ } ->
      let condition, stmts = when_clause in
      lovelace_lookup_count_in_stmts ctx at_end
      + lovelace_lookup_count_in_condition ctx condition
      + lovelace_lookup_count_in_stmts ctx stmts

and lovelace_lookup_count_in_stmts ctx stmts =
  List.fold_left
    (fun acc stmt -> acc + lovelace_lookup_count_in_stmt ctx stmt)
    0 stmts

let procedure_lovelace_lookup_count ctx procedure =
  List.fold_left
    (fun acc paragraph ->
       acc + lovelace_lookup_count_in_stmts ctx
         (List.concat paragraph.node.sentences))
    0 procedure.node.paragraphs

let wrap_ada_data_cache cache_var body =
  match cache_var with
  | Some var ->
      bind_primop PBData [ mk_value (VByteString Bytes.empty) ] var body
  | None -> body

let wrap_select_stmts ctx
    (script_credential_caches : script_credential_cache list)
    (select_stmts : Cabol_common.Ast.select_stmt list) body =
  List.fold_right (fun stmt acc ->
    match stmt with
    | Cabol_common.Ast.SelectUtxo (name, lit) ->
        bind_utxo_reference ctx name lit acc
    | Cabol_common.Ast.SelectScript (name, hash) ->
        let acc =
          match selected_script_credential_cache script_credential_caches name with
          | Some cache ->
              Transform_v3_helpers.construct_script_credential
                name cache.script_credential_var acc
          | None -> acc
        in
        bind_script_hash name hash acc
    | Cabol_common.Ast.SelectKeyHash (name, hash) ->
        bind_script_hash name hash acc
    | Cabol_common.Ast.SelectBytes
        (name, Cabol_common.Ast.SelectAssetName, value) ->
        bind_byte_string name value acc
    | Cabol_common.Ast.SelectData (name, value) ->
        bind_byte_string name value acc
    | Cabol_common.Ast.SelectBytes
        (name, Cabol_common.Ast.SelectPolicyId, value)
    | Cabol_common.Ast.SelectBytes
        (name, Cabol_common.Ast.SelectDatumHash, value) ->
        bind_script_hash name value acc
    | Cabol_common.Ast.SelectAddress (name, kind, hash) ->
        bind_selected_address name kind hash acc
    | Cabol_common.Ast.SelectReferenceInput _ ->
        (* REFERENCE-INPUT bindings are synthesised by the V3 preamble
           *after* it has destructured txInfo, since they iterate
           [txInfo.reference_inputs]. They are handled in
           [wrap_reference_input_lookups] below, not here. *)
        acc
  ) select_stmts body

(** SCRIPT-PARAMETERS write guard (CBL-41 / SUB-PARAM-1).

    A parameter is a compile-time constant: its value is applied from
    the deployment sidecar to the leading binder before optimization,
    so no procedure may write it. Any write-target that names a
    parameter (MOVE / ADD / SUBTRACT / COMPUTE destinations,
    MOVE CORRESPONDING, STRING/UNSTRING targets, SET index or
    condition, PERFORM VARYING / VARYING-MAP accumulators, SEARCH
    VARYING, INSPECT REPLACING targets, INSPECT TALLYING counters,
    CALL … RETURNING targets) is refused with a located diagnostic
    before any lowering runs. Reads are unaffected. *)
let refuse_script_param_writes ctx proc_div =
  match ctx.script_params with
  | [] -> ()
  | params ->
    let is_param id = List.exists (fun (n, _) -> same_ident n id) params in
    let refuse loc id =
      Error.raise_located (Some loc)
        (Printf.sprintf
           "Script parameter %s is a compile-time constant (SUB-PARAM-1: \
            its value comes from the deployment sidecar, never from \
            source text): procedures may read it as raw Data through the \
            data-constr family but never write it. Compute into a \
            WORKING-STORAGE item instead."
           id)
    in
    let dest_is_param loc = function
      | Cabol_common.Ast.OpIdentifier id when is_param id ->
          refuse loc id
      | Cabol_common.Ast.OpQualified (field, _)
      | Cabol_common.Ast.OpQualifiedMulti (field, _) when is_param field ->
          refuse loc field
      | _ -> ()
    in
    let rec walk (stmt : statement node) =
      let loc = stmt.loc in
      match stmt.node with
      | MoveStmt (_, dest) | MoveDisclosureStmt (_, dest) ->
          dest_is_param loc dest
      | MoveCorresponding (_src, dst, _) -> if is_param dst then refuse loc dst
      | AddStmt { dest; _ } | SubtractStmt { dest; _ } ->
          dest_is_param loc dest
      | ComputeStmt { dest; extra_dests; _ } ->
          if is_param dest then refuse loc dest;
          List.iter (fun d -> if is_param d then refuse loc d) extra_dests
      | IfStmt { then_stmts; else_stmts; _ } ->
          List.iter walk then_stmts;
          Option.iter (List.iter walk) else_stmts
      | EvaluateStmt { when_clauses; when_other; _ } ->
          List.iter (fun (_, stmts) -> List.iter walk stmts) when_clauses;
          Option.iter (List.iter walk) when_other
      | EvaluateMatchingStmt { arms; when_other; _ } ->
          List.iter (fun arm -> List.iter walk arm.arm_stmts) arms;
          Option.iter (List.iter walk) when_other
      | PerformStmt (PerformVarying { varying; body; _ }) ->
          if is_param varying then refuse loc varying;
          List.iter walk body
      | PerformStmt (PerformUntil { body; _ }) -> List.iter walk body
      | PerformStmt (PerformVaryingMap { key_var; value_var; body; _ }) ->
          if is_param key_var then refuse loc key_var;
          if is_param value_var then refuse loc value_var;
          List.iter walk body
      | PerformStmt (PerformTimes { body; _ }) ->
          (* Lane 44 r7 (G1): the internal counter is fresh (never
             a param); the body may still write one. *)
          List.iter walk body
      | PerformStmt (PerformTestAfter inner) -> (
          (* Lane 44 r7 (G1): the wrapper is transparent. *)
          match inner with
          | PerformVarying { varying; body; _ } ->
              if is_param varying then refuse loc varying;
              List.iter walk body
          | PerformUntil { body; _ } | PerformTimes { body; _ } ->
              List.iter walk body
          | PerformVaryingMap { key_var; value_var; body; _ } ->
              if is_param key_var then refuse loc key_var;
              if is_param value_var then refuse loc value_var;
              List.iter walk body
          | PerformTestAfter _ | PerformParagraph _ | PerformThru _ -> ())
      | PerformStmt _ -> ()
      | StringStmt { target; _ } -> if is_param target then refuse loc target
      | UnstringStmt { targets; tallying; _ } ->
          List.iter (fun t -> if is_param t then refuse loc t) targets;
          Option.iter (fun t -> if is_param t then refuse loc t) tallying
      | SetStmt (SetIndex (id, _)) | SetStmt (SetCondition (id, _)) ->
          if is_param id then refuse loc id
      | SearchStmt (SearchBasic { varying; at_end; when_clauses; _ }) ->
          Option.iter (fun v -> if is_param v then refuse loc v) varying;
          List.iter walk at_end;
          List.iter (fun (_, stmts) -> List.iter walk stmts) when_clauses
      | SearchStmt (SearchAll { at_end; when_clause = (_, stmts); _ }) ->
          List.iter walk at_end;
          List.iter walk stmts
      | InspectStmt { tallying; _ } ->
          (* INSPECT … TALLYING writes the counter (the inspected item
             is read): transform_inspect rebinds it (TLet tally_var).
             Fix round, R4-P1 review finding 2. *)
          if is_param tallying then refuse loc tallying
      | InspectReplacingStmt { target; _ } ->
          (* INSPECT … REPLACING rebinds the target through the
             fix-combinator result (TLet target_var,
             transform_validate.ml). Fix round, R4-P1 review finding 2. *)
          if is_param target then refuse loc target
      | CallStmt { returning; _ } ->
          (* CALL … RETURNING rebinds the receiving identifier
             (TLet result, transform_call). Fix round, R4-P1 review
             finding 2. *)
          Option.iter (fun r -> if is_param r then refuse loc r) returning
      | ValidateStmt _
      | AssertStmt _ | RejectStmt _ | RejectTransactionStmt _
      | GobackStmt _ | DisplayStmt _ | ContinueStmt
      | AcceptStmt | ExitCircuitStmt | ExitPerformStmt | ExitPerformCycleStmt
        -> ()
    in
    List.iter
      (fun (para : paragraph node) ->
        List.iter (List.iter walk) para.node.sentences)
      proc_div.node.paragraphs;
    List.iter
      (fun (ep : entry_point node) ->
         List.iter (List.iter walk) ep.node.entry_sentences)
      proc_div.node.entry_points

(** Main transformation function.

    [~optimization] is the compilation's effective level and keys the D2
    reject-kind rule (user decision 2026-11-05): [Some O3] (the default)
    drops D2-eligible kind probes, anything else keeps every named
    check. [None] (library/test callers that do not compile at a known
    level) keeps every check. *)
let transform_program_unlocked
    ?(optimization : Cabol_common.Optimization_level.t option = None)
    ?(check_cli = Cabol_common.Check_policy.empty_cli)
    (prog : Cabol_common.Ast.program) : Cps_ast.program =
  let merged_policy =
    Cabol_common.Check_policy.merge ~cli:check_cli
      ~source:prog.environment.node.check_directives
  in
  let check_policy =
    match optimization with
    | None -> merged_policy
    | Some level ->
        Cabol_common.Check_policy.with_d2_for_level level merged_policy
  in
  Cabol_common.Check_policy.report check_policy;
  (* Reset fresh name generation. Counters live in Transform_utils;
     the old Cps_ast.{fresh_var,fresh_cont} pool was dead and got
     removed alongside its reset hooks. *)
  Utils.reset_var_counter ();

  (* Desugaring stage (DEBT-D2): normalize the AST before CPS. Currently
     rewrites conditions to negation-normal form. Loc-preserving, so the
     name-keyed source-map loc map built from the original program in
     cabol.ml stays valid. *)
  let prog = Desugar.desugar_program prog in

  (* CBL-62 single-binding rule (user decision 2026-10-27): the
     multiply-bound names, collected once per program (case-insensitive,
     after copybook expansion). The DATA DIVISION bindings (G1 base
     lowering for exempt names) and every CBL-62 site consume it. *)
  let cbl62_exempt = Transform_expr.compute_cbl62_multiply_bound prog in
  let cbl57_active =
    prog.environment.node.compiler_target
    = Cabol_common.Ast.CardanoUplcV3
  in
  (* Build initial context from data division and get working storage vars *)
  let ctx, ws_vars =
    transform_data_division ~script_params:prog.script_parameters
      ~cbl62_exempt prog.data
  in

  (* CBL-57 (user decision 2026-10-24): a procedure write to a LINKAGE
     item is a located compile error — on the Cardano target only,
     where LINKAGE items are read-only transaction inputs. Under
     MIDNIGHT-ZKIR-V1 LINKAGE holds ENTRY-POINT USING arguments and
     GOBACK RETURNING outputs and writing them is legitimate, so the
     transform-side checks below stay silent there (and the CPS
     transform is not the Midnight lowering anyway). *)
  let ctx =
    {
      ctx with
      cbl57_active;
      cbl57_spans = prog.write_spans;
      cbl57_span_stmts = prog.write_span_stmts;
      read_operand_spans = prog.read_operand_spans;
      read_qual_chains = prog.read_qual_chains;
      occ_identities = prog.occ_identities;
      function_call_spans = prog.function_call_spans;
    }
  in

  (* The DATA DIVISION step above already collected the multiply-bound
     names; install them before the write-path fixpoint and every
     CBL-62 site consume the filtered kind (round 12, decision F1:
     the fixpoint's provenance and invalidation consult the
     exemption too). *)
  let ctx = { ctx with cbl62_multiply_bound = cbl62_exempt } in

  (* Lane 39 (CBL-77): SELECT-bound names shadow WORKING-STORAGE
     declarations (the read binds the SELECT scalar — scoping, not
     ambiguity, decision A2), so the reference pre-pass must see the
     same SELECT scope the lowering sees. Collect and install the
     three SELECT name lists here, before the pre-pass — not with
     the lowering caches below. *)
  let select_utxo_names =
    List.filter_map (function
      | Cabol_common.Ast.SelectUtxo (name, _) -> Some name
      | _ -> None)
      prog.environment.node.reference_inputs
  in
  let select_script_names =
    List.filter_map (function
      | Cabol_common.Ast.SelectScript (name, _) -> Some name
      | Cabol_common.Ast.SelectKeyHash (name, _) -> Some name
      | Cabol_common.Ast.SelectBytes (name, _, _) -> Some name
      | Cabol_common.Ast.SelectData (name, _) -> Some name
      | Cabol_common.Ast.SelectAddress (name, _, _) -> Some name
      | _ -> None)
      prog.environment.node.reference_scripts
  in
  let reference_input_names =
    List.filter_map (function
      | Cabol_common.Ast.SelectReferenceInput (n, _, _) -> Some n
      | _ -> None)
      prog.environment.node.reference_inputs
  in
  (* CBL-88 (ADDENDUM 12(8) + 12(1)): the SELECT byte slots with
     their literal text, for the width judgments in
     [Transform_expr]. DATUM, ADDRESS and REFERENCE-INPUT bindings
     carry no CBL-88 slot. *)
  let select_cbl88 =
    let scripts =
      List.filter_map
        (function
          | Cabol_common.Ast.SelectScript (name, lit) ->
              Some (name, Cbl88_hash 28, lit)
          | Cabol_common.Ast.SelectKeyHash (name, lit) ->
              Some (name, Cbl88_hash 28, lit)
          | Cabol_common.Ast.SelectBytes (name, SelectPolicyId, lit) ->
              Some (name, Cbl88_hash 28, lit)
          | Cabol_common.Ast.SelectBytes (name, SelectDatumHash, lit) ->
              Some (name, Cbl88_hash 32, lit)
          | Cabol_common.Ast.SelectBytes (name, SelectAssetName, lit) ->
              Some (name, Cbl88_asset, lit)
          | Cabol_common.Ast.SelectData _ | Cabol_common.Ast.SelectAddress _
            ->
              None
          | Cabol_common.Ast.SelectUtxo _
          | Cabol_common.Ast.SelectReferenceInput _ ->
              None)
        prog.environment.node.reference_scripts
    in
    let utxos =
      List.filter_map
        (function
          | Cabol_common.Ast.SelectUtxo (name, lit) ->
              Some (name, Cbl88_txoutref, lit)
          | Cabol_common.Ast.SelectReferenceInput _ -> None
          | _ -> None)
        prog.environment.node.reference_inputs
    in
    scripts @ utxos
  in
  let ctx =
    {
      ctx with
      select_utxo_names;
      select_script_names;
      reference_input_names;
      select_cbl88;
      select_env_loc = prog.environment.loc;
    }
  in

  (* Lane 39 (CBL-77, user decision 2026-10-30): the reference
     pre-pass runs before the declaration checks below and before
     lowering, so the first ambiguous reference in source order
     reports CBL-77 — never CBL-61, CBL-76, or a lowering error. *)
  Transform_expr.check_cbl77_program ctx prog;
  (* Lane 37 round 7 (controller decision 6): declaration checks
     run before the data-division lowering (hence before the
     PIC/VALUE width check inside it) so a numeric item with a
     non-numeric VALUE reports CBL-76 at the literal rather than
     the width error. CBL-77 first (pre-pass above), then CBL-61,
     then CBL-76, CBL-78 and CBL-80, as documented on each check.
     CBL-61, CBL-76, CBL-78 and CBL-80 read only the DATA DIVISION
     declarations and the target gate — nothing the lowering
     computes. *)
  Transform_expr.check_ws_linkage_clashes ~cbl57_active prog.data;
  Transform_expr.check_cbl76_numeric_values ~cbl57_active prog.data;
  (* Lane 45 G3: a BYTE-STRING item with a numeric/boolean VALUE is a
     located CBL-78 error at the literal — after CBL-76 (disjoint
     shapes: CBL-76 is numeric-PIC with non-numeric VALUE), before the
     PIC/VALUE width check and any statement check. *)
  Transform_expr.check_cbl78_bytestring_values ~cbl57_active prog.data;
  (* Lane 45 R5: a numeric item whose integer VALUE does not fit its
     PIC is a located CBL-80 error at the literal — after CBL-76/78
     (disjoint shapes: those are non-numeric VALUEs), before the
     PIC/VALUE width check and any statement check. *)
  Transform_expr.check_cbl80_numeric_value_fits ~cbl57_active prog.data;
  (* Lane 39: PIC width vs VALUE length sanity check (#151 / #158),
     moved out of [transform_data_division] (which must run before the
     reference pre-pass above to build its context). It still runs
     before any procedure lowering — after CBL-77, CBL-61 and CBL-76 —
     so declaration diagnostics keep their decided precedence. *)
  check_pic_value_mismatch prog.data.node.working_storage;
  List.iter
    (fun (_, _, entries) -> check_pic_value_mismatch entries)
    prog.data.node.linkage_records;

  (* Lane 37 round 7 (controller decision 1): the write-path
     greatest fixpoint — one flow-insensitive walk over every
     paragraph and entry-point body (post-desugar, the trees
     lowering sees), proving per-storage representation facts
     from the allow-list. The lane-37 classifiers answer from
     this (unknown = base behavior). Target-independent
     representation fact; each refusal site keeps its own Cardano
     gating, so Midnight is unchanged. *)
  let ( lane37_kinds,
        lane38_builtin_dropped,
        lane37_written_keys,
        lane34_void_spellings,
        lane34_rebind_counts,
        lane34_data_kinds ) =
    Transform_expr.collect_lane37_storage_kinds ctx
      prog.procedure.node.paragraphs
      (List.map
         (fun (e : Cabol_common.Ast.entry_point Cabol_common.Ast.node) ->
           e.node.entry_sentences)
         prog.procedure.node.entry_points)
  in
  (* Lane 44 r5 (F2/N1) + r6 (review R3 B1/B2/B3): the same
     whole-program walk as the lane-37 fixpoint above, collecting
     every name the lowering binds as a flow-local
     ([Transform_perform.collect_body_mutations] destinations and
     counters, flow-insensitive over every paragraph and entry-point
     body). An undeclared name on this list is an implicit
     flow-local — the write's [TLet] binds the raw name — so the
     undeclared-comparison refusal exempts it exactly as main
     compiled it. MAP iteration binders count as bound too
     ([include_map_binders]): a MAP binder read in a comparison
     compiles on main/HEAD3 even inside a performed paragraph
     (Z2b), so refusing it would be a new refusal. Lane 44 r6 adds
     the three exemption-only widenings (NOT ON SIZE ERROR handler
     bodies, MATCHING arm binds, SEARCH/SEARCH ALL indices): each
     is bound by the lowering ([TLet] or fix parameter) but never
     threaded as a loop accumulator, so every lowering call site
     keeps the defaults and loop-accumulator semantics are
     unchanged — only this refusal exemption widens.
     (STRING/UNSTRING auxiliaries stay uncollected by design: the
     lowering reads the pointer/tally before rebinding it, so an
     aux written solely by STRING/UNSTRING is a free variable on
     MAIN too.) *)
  let program_bound_names =
    let all =
      List.concat_map
        (fun (p : Cabol_common.Ast.paragraph Cabol_common.Ast.node) ->
          List.concat p.node.sentences)
        prog.procedure.node.paragraphs
      @ List.concat_map List.concat
          (List.map
             (fun (e : Cabol_common.Ast.entry_point Cabol_common.Ast.node) ->
               e.node.entry_sentences)
             prog.procedure.node.entry_points)
    in
    Transform_perform.collect_body_mutations
      ~condition_values:ctx.Transform_context.condition_values
      ~include_map_binders:true ~include_handler_bodies:true
      ~include_arm_binders:true ~include_search_indices:true all
  in
  (* Lane 44 r8 (G1): the DATA DIVISION's declaration-side binders
     (OCCURS ... INDEXED BY names, WORKING-STORAGE and LINKAGE, at
     any level) for the undeclared-comparison refusal exemption.
     Lane 44 r8 (G2): both binder lists are complete from here on,
     so the refusal may fire. *)
  let data_index_names = Transform_expr.collect_data_index_names ctx in
  let ctx =
    {
      ctx with
      lane37_kinds;
      lane38_builtin_dropped;
      lane37_written_keys;
      lane34_void_spellings;
      lane34_rebind_counts;
      lane34_data_kinds;
      program_bound_names;
      data_index_names;
      program_binders_available = true;
    }
  in

  (* Lane 37 round 8 (controller decision 2a): pre-pass observation
     point for the debug hook — stderr only, never the term. *)
  Transform_expr.lane37_debug_emit_prepass ctx;


  (* A parameter is a compile-time constant (SUB-PARAM-1): refuse every
     procedure write to a SCRIPT-PARAMETERS name before lowering. *)
  refuse_script_param_writes ctx prog.procedure;

  (* Collect paragraph names for PERFORM THRU resolution *)
  let paragraph_names =
    List.map
      (fun (p : Cabol_common.Ast.paragraph Cabol_common.Ast.node) -> p.node.name)
      prog.procedure.node.paragraphs
  in
  (* [select_utxo_names]/[select_script_names] are installed on the
     context before the CBL-77 reference pre-pass above (SELECT-bound
     names shadow WS declarations). INSPECT TALLYING uses the UTXO set
     to know when its [for_what] operand is a TxOutRef Data constant;
     the SCRIPT set tells [lift_identifier_to_data] to skip the re-lift
     on already-Data bindings. Both live on: REFERENCE-SCRIPT-CONTROL
     holds SCRIPT-HASH / KEY-HASH / byte-constant bindings, separate
     from REFERENCE-INPUT-CONTROL where the UTxO refs live. *)
  let script_credential_use_counts =
    selected_script_credential_use_counts ctx select_script_names prog.procedure
  in
  let selected_script_credential_use_count name =
    List.assoc_opt name script_credential_use_counts
    |> Option.value ~default:0
  in
  let script_credential_caches =
    List.filter_map (function
      | Cabol_common.Ast.SelectScript (name, _)
          when selected_script_credential_use_count name >= 2 ->
          Some {
            script_credential_hash_var = name;
            script_credential_var = fresh_var "selected_script_cred";
          }
      | _ -> None)
      prog.environment.node.reference_scripts
  in
  let ada_data_cache_var =
    if procedure_lovelace_lookup_count ctx prog.procedure >= 2 then
      Some (fresh_var "ada")
    else
      None
  in
  let txinfo_field_caches =
    Transform_v3_helpers.txinfo_field_caches_for_linkage_records
      ctx.linkage_records
  in
  let txinfo_list_caches =
    Transform_v3_helpers.txinfo_list_caches_for_field_caches
      txinfo_field_caches
  in
  (* [reference_input_names] is installed on the context before the
     CBL-77 reference pre-pass above. *)
  let linkage_pieces =
    Cabol_common.Linkage_role.of_records ~skip:reference_input_names
      ctx.linkage_records
  in
  (* TxInfo sharing evidence (cabol-context-once): the preamble binds
     the shared decoded field list on every path except R1 (no
     paragraph and no context record — no preamble at all, mirroring
     [generate_v3_preamble]'s own skip). Only on that path does
     [transform_program_unlocked] run [resolve_txinfo_sharing] below;
     Karda and generic callers keep the legacy decode. *)
  let v3_preamble_binds_txinfo_fields =
    not
      (Transform_context.is_r1
         { ctx with
           script_purpose = prog.identification.node.script_purpose;
           linkage_pieces })
  in
  let ctx =
    {
      ctx with
      paragraph_names;
      select_utxo_names;
      select_script_names;
      txinfo_field_caches;
      txinfo_list_caches;
      script_credential_caches;
      ada_data_cache_var;
      script_purpose = prog.identification.node.script_purpose;
      check_policy;
      reference_input_names;
      linkage_pieces;
    }
  in
  (* M4: allocate the omitted-flag variables now — the body (IS
     [NOT] OMITTED probe) lowers before the preamble is built, so the
     probe and the walker share these names through the context. *)
  let ctx =
    {
      ctx with
      omitted_flags =
        Transform_si_walker.alloc_omitted_flags ctx.linkage_records
          ctx.linkage_pieces;
    }
  in
  let exploded =
    Cabol_common.Linkage_role.explode_field_roots ctx.linkage_records
      ctx.linkage_pieces
  in
  let ctx =
    {
      ctx with
      linkage_records = exploded;
      linkage_param_names = List.map (fun (n, _, _) -> n) exploded;
      linkage_fields =
        List.map
          (fun (name, _, entries) ->
            (name, Transform_perf.assign_field_positions entries))
          exploded;
    }
  in
  (* Transform procedure division. WORKING-STORAGE and SELECT constant
     bindings are wrapped outside the V3 preamble below so synthesized
     preamble code (notably filtered REFERENCE-INPUT walkers) can use
     named constants such as REF-POLICY / REF-NAME. *)
  (* Lane 76 r7: install the representation of every WORKING-STORAGE
     preamble binding before any procedure statement lowers, so every
     read observes the reaching write in program order (the shared
     cell is visible to the whole lowering; straight-line order is
     program order). The term mirror
     [Transform_expr.lane76_repr_of_init_term] classifies exactly
     what the preamble binds — in particular a VALUE integer under
     USAGE DATA binds a native integer (B1). INDEXED BY positions
     bind native 1; SCRIPT-PARAMETERS binders receive raw Plutus
     Data from the deployment sidecar. Inert until the r7 consumers
     read the cell.
     Lane 76 r8 (rule 4): REDEFINES aliases record nothing — the
     alias initializer describes dead storage no read extracts
     (the read resolves to the base or the numeric extraction;
     review r7 B5). *)
  (List.iter
     (fun (name, init_val) ->
       if
         List.exists
           (fun (alias, _) -> same_ident alias name)
           ctx.redefines
       then ()
       else
         Transform_context.lane76_record_repr ctx name
           (Transform_expr.lane76_repr_of_init_term init_val))
     ws_vars;
   List.iter
     (fun idx_name ->
       Transform_context.lane76_record_repr ctx idx_name
         Transform_context.Lane76_int)
     (List.sort_uniq String.compare
        (Transform_expr.collect_data_index_names ctx));
   List.iter
     (fun (name, _) ->
       Transform_context.lane76_record_repr ctx name
         Transform_context.Lane76_data)
     ctx.script_params);
  let body = transform_procedure ctx prog.procedure in
  (* Lane 37 (S1): bind the shared COBOL-digits formatter around the
     lowered body — inside the WS/SELECT wrappers below, so every
     paragraph (including function paragraphs) sees it — only when a
     STRING statement formatted a numeric source. The closure is
     minted inside the first using statement's location scope, so its
     source-map spans belong to that STRING statement. Programs
     without a numeric source skip this and keep byte-identical
     output. *)
  let body =
    match !(ctx.string_digits_use) with
    | None -> body
    | Some (fmt_var, fmt_loc) ->
        Utils.with_stmt_loc fmt_loc (fun () ->
            TLocated (fmt_loc, TLet (fmt_var, build_string_digits_fmt (), body)))
  in

  (* Generated ScriptContext destructuring uses the entry paragraph as its
     fallback origin. Nested procedure nodes retain their exact AST spans. *)
  let purpose = prog.identification.node.script_purpose in
  let preamble_loc =
    match prog.procedure.node.paragraphs with
    | p :: _ -> p.loc
    | [] -> prog.procedure.loc
  in
  (* Collect REFERENCE-INPUT bindings from the ENVIRONMENT division.
     These get synthesised inside the V3 preamble (they need txInfo
     in scope to iterate [reference_inputs]). *)
  let selected_script_hashes =
    List.filter_map (function
      | Cabol_common.Ast.SelectScript (name, hash) -> Some (name, hash)
      | _ -> None)
      prog.environment.node.reference_scripts
  in
  let resolve_script_hash_target = function
    | Cabol_common.Ast.ScriptHashLiteral hash -> hash
    | Cabol_common.Ast.ScriptHashBinding name ->
        (match List.assoc_opt name selected_script_hashes with
         | Some hash -> hash
         | None ->
             Error.raise (InvalidCallUsage
               (Printf.sprintf
                  "SELECT REFERENCE-INPUT AT SCRIPT-HASH %s requires a \
                   matching SELECT %s ASSIGN TO SCRIPT-HASH declaration"
                  name name)))
  in
  let ref_input_bindings =
    List.filter_map (function
      | Cabol_common.Ast.SelectReferenceInput (n, target, filters) ->
          Some (n, resolve_script_hash_target target, filters)
      | _ -> None)
      prog.environment.node.reference_inputs
  in

  (* Reference-input 01s sit alongside the ScriptContext record in
     linkage_records (for field-resolution) but the preamble binds them
     via the iterate-and-match walker, not as Constr fields of ctx. *)
  let v3_body =
    TLocated (preamble_loc, Utils.with_stmt_loc preamble_loc (fun () ->
      let preamble =
        generate_v3_preamble ctx purpose
          ~ref_input_bindings body
      in
      (* Sound-by-construction TxInfo sharing (cabol-context-once):
         promote a legacy TxInfo-root decode to the preamble's field
         list only where the lowered CPS proves the preamble's binder
         is still in scope at the read. Runs on the preamble before
         the SELECT/WS wrappers, which bind outside it. Only on the
         CABOL preamble-producing path (F3); R1 has no preamble and
         Karda/generic callers keep the legacy decode. *)
      if v3_preamble_binds_txinfo_fields then
        H.resolve_txinfo_sharing ~txinfo_name:(H.find_txinfo_var ctx)
          preamble
      else preamble))
  in

  (* Wrap with SELECT constants and working storage after generating
     the V3 preamble, so both the preamble and the procedure body can
     see those names. *)
  let v3_body_with_selects =
    let selects =
      prog.environment.node.reference_inputs @
      prog.environment.node.reference_scripts
    in
    (* Tag SELECT-clause lowering with the ENVIRONMENT DIVISION location
       so errors from invalid SELECT hex / UTXO references
       ([hex_to_bytes]) carry a source location instead of surfacing as
       a bare [Failure]. select_stmt carries no per-clause loc, so the
       division is the most precise anchor available; the offending hex
       string is included in the message to disambiguate the clause. *)
    TLocated (prog.environment.loc, Utils.with_stmt_loc prog.environment.loc (fun () ->
      wrap_select_stmts ctx ctx.script_credential_caches selects v3_body
      |> wrap_ada_data_cache ctx.ada_data_cache_var))
  in
  let v3_body =
    List.fold_left
      (fun acc_body (var_name, init_val) ->
        let declaration = List.find_opt (fun (entry : Cabol_common.Ast.data_entry Cabol_common.Ast.node) ->
          match entry.node with
          | DataDescription { name; _ } -> name = var_name
          | ConditionName { cn_name; _ } -> cn_name = var_name)
          prog.data.node.working_storage in
        let location = match declaration with Some entry -> entry.loc | None -> prog.data.loc in
        TLocated (location, TLet (var_name, init_val, acc_body)))
      v3_body_with_selects ws_vars
  in
  (* Lane 65 (ITEM A): every OCCURS ... INDEXED BY name is program
     state holding a scalar 1-based position, initialized to 1
     outermost (a WS homonym keeps today's binding inside, and the
     SEARCH position TLets shadow both). Without this the entry
     index capture ([TVar] of the primary stepped index) and any
     shared-paragraph call-site argument would be unbound when the
     program never SET the index — an unlocated [BE-CPS-WF] crash.
     A program that SETs the index first (the COBOL discipline the
     decided SEARCH semantics presupposes) threads that value
     through and never observes the initial 1. *)
  let v3_body =
    List.fold_left
      (fun acc_body idx_name ->
        TLocated (prog.data.loc, TLet (idx_name, mk_value (VInt 1), acc_body)))
      v3_body
      (List.sort_uniq String.compare
         (Transform_expr.collect_data_index_names ctx))
  in
  (* Preserve the legacy synthetic-name table for installed clients. The
     compiler's owned snapshot comes from located CPS bindings below. *)
  List.iter (fun name ->
    Hashtbl.replace Utils.fresh_var_locs name preamble_loc
  ) ctx.linkage_param_names;

  (* Build encoding map: LINKAGE params → PlutusData, WS vars → ChurchEncoded.
     The V3 preamble destructures "ctx" into the individual LINKAGE names,
     so we map each LINKAGE name to PlutusData. SCRIPT-PARAMETERS binders
     (CBL-41) are raw Plutus Data too: their values are applied from the
     deployment sidecar at the backend seam, so they encode as PlutusData
     wherever an operand lift consults the map. *)
  let var_encodings =
    let script_param_encodings =
      List.map (fun (name, _) -> (name, PlutusData)) ctx.script_params
    in
    let linkage_encodings =
      List.map (fun name -> (name, PlutusData)) ctx.linkage_param_names
    in
    let ws_encodings =
      List.map (fun (name, _) -> (name, ChurchEncoded)) ws_vars
    in
    script_param_encodings @ linkage_encodings @ ws_encodings
  in

  (* Lane 38 R6 R1: the final phase of the CPS lowering. The whole
     lowering above succeeded, so raise the recorded lane-38 refusal
     with the smallest source position (no-op when none recorded),
     before the record is returned to the backend/optimizer. Any error
     raised above propagates instead and the record is discarded. *)
  Utils.lane38_raise_recorded ();
  {
    name = prog.identification.node.contract_id;
    (* Binder-order law (SUB-PARAM-1): SCRIPT-PARAMETERS names are the
       LEADING entry binders, in declaration order; [ctx] — the script
       context the LINKAGE SECTION names — stays the final binder, the
       one argument the V3 ledger applies. [Apply_params.apply_leading]
       removes exactly this leading prefix. *)
    params = List.map fst ctx.script_params @ ["ctx"];
    (* Lane 42 W4: continuation sharing lives in the level-aware CPS
       optimizer ([Optimize.optimize_at_level] entry), not here: the
       depth budget that keeps sub-O3 artifacts flat-encodable
       depends on the optimization level, which the transform does
       not know. This tree is lane-41-identical. *)
    body = v3_body;
    var_encodings;
  }

(** Serialize transformation while it uses the shared fresh-name state.
    Return binding locations derived from the owned CPS tree. *)
let transform_program_with_locations
    ?(optimization : Cabol_common.Optimization_level.t option = None)
    ?(check_cli = Cabol_common.Check_policy.empty_cli)
    prog =
  Utils.with_compiler_state_lock
    (fun () ->
      (* OX-D03: an AST with a known scalar-category mismatch cannot enter
         lowering. The legacy type checker result is named [warning] for
         installed API compatibility, but each current TYPE001..TYPE006 path
         is proven to emit an invalid UPLC builtin application. Keeping this
         guard at the public CPS seam also protects library callers that do
         not use the CLI/LSP validation chain. *)
      (match Cabol_validation.Type_checker.check_program prog with
      | [] -> ()
      | issue :: _ ->
          Error.raise
            (Located
               ( Some issue.w_loc,
                 Printf.sprintf "error: [%s] %s" issue.w_code
                   issue.w_message )));
      (* Round-3 F1b: fresh TxInfo-decode temporaries mint the reserved
         underscore spelling for this compilation, so no generated binder
         can capture an accepted source name. Restored afterwards, so
         other callers sharing this process (notably Karda) keep the
         historical spellings and byte-identical output. *)
      let program =
        Fun.protect
          ~finally:(fun () ->
            Utils.decode_temporaries_legacy_names := true)
          (fun () ->
            Utils.decode_temporaries_legacy_names := false;
            (* Lane 38 R6 R1: a lowering error propagates exactly as
               BASE reports it; discard the recorded lane-38 refusals
               (the next compilation's reset clears anyway). *)
            (try transform_program_unlocked ~optimization ~check_cli prog
             with e ->
               Utils.lane38_clear ();
               raise e))
      in
      let locations = Add_locations_enhanced.cps_binding_locations program.body in
      (program, locations))

let transform_program ?(optimization : Cabol_common.Optimization_level.t option = None)
    ?(check_cli = Cabol_common.Check_policy.empty_cli) prog =
  fst (transform_program_with_locations ~optimization ~check_cli prog)
