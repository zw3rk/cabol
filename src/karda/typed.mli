(** K2's additive type and shape checker for [Karda.Syntax]. *)

type axis =
  | Output
  | Signer
  | Asset
  | Input
  | Declared_row of string

type element_type =
  | Integer
  | Boolean
  | String
  | Address
  | Value
  | Lovelace
  | Posix_time
  | Payment_key_hash

type bound =
  | Unbounded
  | Static of Z.t
  | Dynamic of {
      guard_id : string;
      source : string;
      maximum : Z.t;
    }

type shape = {
  axis : axis;
  bound : bound;
}

val string_of_bound : bound -> string
val string_of_shape : shape -> string

type typ =
  | Scalar of element_type
  | Array of element_type * axis
  | Shaped_array of element_type * shape
  | Keyed_array of element_type * element_type * shape
  | Option of element_type
  | Option_array of element_type * shape

val string_of_axis : axis -> string
val string_of_element_type : element_type -> string
val string_of_type : typ -> string

type schema

type schema_error = {
  code : string;
  path : string;
  message : string;
}

val default_schema : schema

val add_projection :
  ?bound:bound ->
  schema ->
  path:string list ->
  element:element_type ->
  axis:axis ->
  (schema, schema_error) result

val add_scalar_projection :
  schema ->
  path:string list ->
  element:element_type ->
  (schema, schema_error) result

val update_projection_bound :
  schema ->
  path:string list ->
  element:element_type ->
  axis:axis ->
  bound:bound ->
  (schema, schema_error) result

val add_keyed_projection :
  ?bound:bound ->
  schema ->
  path:string list ->
  key:element_type ->
  value:element_type ->
  axis:axis ->
  (schema, schema_error) result

(** Additively enable same-typed scalar [=] for a schema.  Existing schemas
    retain their earlier vector-only equality behavior unless they opt in. *)
val with_scalar_equality : schema -> schema

val fc05_schema :
  output_guard_id:string ->
  signer_guard_id:string ->
  output_source:string ->
  signer_source:string ->
  ?output_maximum:Z.t ->
  ?signer_maximum:Z.t ->
  unit ->
  (schema, schema_error) result

(** {1 Checked TxInfo value views} *)

(** Which TxInfo list a view walks. *)
type view_side =
  | View_outputs
  | View_inputs
  | View_reference_inputs
      (** R4RI (2026-10-13): `` tx[`reference_inputs; …] `` — the reference
          inputs (TxInfo field 1), read never spent. TxInInfo rows like
          `` `inputs ``; the `` lovelace_at `` / `` asset_at `` / `` count_at
          `` keys walk the resolved outputs' credentials and values. *)

(** Where a view identity argument comes from.  A quoted hex argument is
    width-decoded to bytes at typing; the symbolic [`` `script ``] argument is
    the running script's own identity — derived from the ScriptContext's
    script info at lowering (WO-I-K), never a literal and never a label hash. *)
type identity_source =
  | Fixed of Bytes.t
      (** A quoted hex identity, width-decoded at typing. *)
  | Own_script
      (** The running script's own credential payload (its script hash): the
          payment credential of the spending ScriptInfo's own reference
          resolved against the transaction inputs, or the minting
          ScriptInfo's currency symbol.  Malformed shapes fail closed. *)

(** A party resolved from a view argument with its argument span. *)
type view_party = {
  party : identity_source;
  party_span : Syntax.span;
}

(** A fully resolved view: spellings checked, identity arguments resolved.
    Party and policy-id (currency symbol) slots accept [Own_script]; a token
    name never does — a token name is data, never the running script's
    identity. *)
type resolved_view =
  | View_lovelace_at of view_side * view_party
  | View_asset_at of view_side * view_party * identity_source * Bytes.t
  | View_asset_anywhere of identity_source * Bytes.t
  | View_reference_asset of identity_source * Bytes.t
      (** R4RI (2026-10-13): `` tx[`reference_inputs;`asset(cs;tn)] `` — the
          party-less asset sum over the reference inputs (read, never
          spent); the fold half of the reference-input census class. *)
  | View_mint_asset of identity_source * Bytes.t
  | View_count_at of view_side * view_party
  | View_mint_count_at of identity_source
      (** R4MV: distinct token names minted under the policy argument in
          the mint map (the per-policy mint census; [`script] = own
          policy). *)
  | View_mint_count
      (** R4MV: distinct (policy, token) assets in the whole mint map. *)
  | View_datum_tag of view_party
      (** WO D-K: the Constr tag of the unique datum-carrying output's datum
          at a party credential. *)
  | View_datum_field of
    view_party * datum_field_type * Z.t * Z.t
      (** WO D-K: field [index] of the declared-tag Constr, read with the
          inline declared field type (raw Constr field read until the shared
          datum-module library lands). *)

  | View_validity_from
  (** `` tx[`validity;`from] `` — the effective *finite* lower validity
      bound in POSIX ms (KRD-06/KRD-09): a closed bound [t] reads as [t],
      an open bound [t] reads as [t+1]. An infinite (NegInf/PosInf) or
      malformed bound rejects on access, mirroring the documented view. *)
  | View_validity_to
  (** `` tx[`validity;`to] `` — the effective *finite* upper validity
      bound in POSIX ms: a closed bound [t] ("valid through [t]") reads
      as [t], an open bound [t] ("valid before [t]") reads as [t-1]. When
      the interval's upper bound is infinite there is no readable value:
      every fence over the view is FALSE — fail-closed, never wall-clock,
      never a sentinel. A malformed interval fails at the CEK. *)

(** The inline declared field type of a [View_datum_field] read.  One value
    today — integer fields — because the shared datum-module library (lane
    D-S) has not landed; the variant is the hook module shapes plug into. *)
and datum_field_type = Datum_field_int

(** WO-M-K arithmetic kind: [Mul] (`` * ``), [Div] (`` / ``, truncating
    toward zero), [Mod] (`` mod ``, remainder with the dividend's sign).
    The percent sign is the canonical line comment, so `%` is not a
    spelling. *)
type arith = Mul | Div | Mod

type checked_expr = {
  source : Syntax.expr Syntax.located;
  typ : typ;
  form : checked_form;
}

and checked_form =
  | Checked_string_literal of string
  | Checked_integer_literal of Z.t
  | Checked_array_literal of checked_expr list
  | Checked_name of string
  | Checked_projection
  | Checked_int_each of checked_expr
  | Checked_credential_each of checked_expr
  | Checked_lovelace_of of checked_expr
  | Checked_sha256_of of checked_expr
  | Checked_equality_each of checked_expr * checked_expr
  | Checked_equality of checked_expr * checked_expr
  | Checked_mask_where of checked_expr * checked_expr
  | Checked_reduction of Syntax.reduction * checked_expr
  | Checked_membership of checked_expr * checked_expr
  | Checked_greater_equal of checked_expr * checked_expr
  | Checked_greater_than of checked_expr * checked_expr
      (** Strict-after with a value view as an operand; lowered only by the
          value-view route (other routes keep KARD-E2511 for [>]). *)
  | Checked_arith of arith * checked_expr * checked_expr
      (** [Mul]/[Div]/[Mod] over scalar Integer widths (and Lovelace where
          the unit table keeps the result a width); lowered in require
          comparisons by the value-view route. *)
  | Checked_boolean_and of checked_expr * checked_expr
  | Checked_boolean_or of checked_expr * checked_expr
  | Checked_value_view of resolved_view
  | Checked_lookup of checked_expr * checked_expr * checked_expr option
  | Checked_param of string
      (** KRD-29: a declared script parameter referenced by name, typed
          Integer (sidecar Data consumed through unIData at the comparison,
          fail-closed on any other Data). Lowered only by the value-view
          route as the leading entry binder; the applied value substitutes it
          at compile time (SUB-PARAM-1). *)

type checked_binding = {
  source_binding : Syntax.binding Syntax.located;
  value : checked_expr;
}

type checked_require = {
  source_require : Syntax.require Syntax.located;
  predicate : checked_expr;
}

type checked_statement =
  | Checked_binding of checked_binding
  | Checked_require of checked_require
  | Checked_require_always_accept of string Syntax.located
      (** The enrolled always-accept policy statement: no predicate to check,
          so the checker records the message and demands nothing of the
          schema. Whether it may sit beside other statements is the canonical
          route's decision. *)
  | Checked_params of string Syntax.located list
      (** The KRD-29 parameter block, name-law validated (at most one block;
          unique names; [ctx] reserved; no binding collisions — all
          KARD-E2007 at the offending name). Produces no operation; the
          declaration rides the checked program. *)

type checked_program = checked_statement list

type error = {
  code : string;
  span : Syntax.span;
  message : string;
}

exception Refuse of error
(** Structural owned refusal. Prefer raising this over formatting
    [string_of_error] into [Invalid_argument]; [Surface.compile_located]
    consumes it natively and [compile_auto] rewrites it at the legacy
    boundary. *)

val check_expr :
  ?schema:schema ->
  Syntax.expr Syntax.located ->
  (checked_expr, error) result

val check_binding :
  ?schema:schema ->
  Syntax.binding Syntax.located ->
  (checked_binding, error) result

val check_program :
  ?schema:schema ->
  Syntax.program ->
  (checked_program, error) result

(** Schema for the canonical FC03 signer-vector plan.  The projection keeps a
    visible runtime guard instead of inheriting the legacy unbounded default. *)
val fc03_schema :
  guard_id:string -> source:string -> ?maximum:Z.t -> unit ->
  (schema, schema_error) result

(** Schema for the shared family policy shape: the FC03 signer bound plus the
    scalar [datum.deadline] and [tx.validity.from] projections a validity leg
    needs. Without it a family port testing validity fails the checker with
    "unknown projection". *)
val family_policy_schema :
  guard_id:string -> source:string -> ?maximum:Z.t -> unit ->
  (schema, schema_error) result

(** Schema for general typed minting-array programs: bounded Input/Asset
    projections, [script_info.current_policy], and scalar equality. *)
val minting_array_schema :
  guard_id:string -> ?maximum:Z.t -> unit -> (schema, schema_error) result

(* Schema for the typed output-mask foundation.  Address and value projections
   share one bounded output-axis guard; [datum.beneficiary] is scalar. *)
val output_mask_schema :
  guard_id:string -> source:string -> ?maximum:Z.t -> unit ->
  (schema, schema_error) result

(** FC01 scalar foundation schema.  Validity endpoints are finite fixture
    scalars; optional/unbounded interval endpoints and live ScriptContext
    decoding are future work. *)
val fc01_scalar_schema :
  guard_id:string -> source:string -> ?maximum:Z.t -> unit ->
  (schema, schema_error) result

val validate_plan_program :
  ?schema:schema ->
  Syntax.program ->
  (checked_program, error) result

(** FC03-only: layout plus the canonical authorized/signed/votes/count/enough
    binding contract. Do not use for generic Array-IR programs. *)
val validate_checked_plan : checked_program -> (unit, error) result

(** Generic Array-IR layout only: exactly one terminal [Checked_require] with
    a scalar Boolean predicate; no [Checked_require_always_accept]. Inspects
    no binding names, so arbitrary names (including [count] or [authorized])
    do not change the outcome. Used by {!Array_ir.lower_program}. *)
val validate_checked_program_layout : checked_program -> (unit, error) result

val string_of_schema_error : schema_error -> string
val string_of_error : ?path:string -> error -> string
