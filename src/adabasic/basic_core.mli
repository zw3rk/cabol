(** Language-owned, checked AdaBasic core.

    This IR contains no evaluator, CPS node, backend term, or host-folding
    operation.  Every expression and statement keeps its source span. *)

[@@@warning "-30"]

type typ =
  | Integer
  | Boolean
  | ByteString
  | PosixTime
  | Lovelace
  | PaymentKeyHash
  | TxId
  | Credential
  | TxOutput
  | ScriptContext
  | Enum of type_ref
  | Record of type_ref
  | Constr of type_ref
  | List of type_ref * typ * Z.t

and type_ref = {
  name : string;
  span : Syntax.span;
}

type enum_constructor = {
  enum_name : string;
  name : string;
  span : Syntax.span;
}

type enum_declaration = {
  enum_name : string;
  constructors : enum_constructor list;
  span : Syntax.span;
}

type record_field = {
  record_name : string;
  field_name : string;
  typ : typ;
  span : Syntax.span;
}

type record_declaration = {
  record_name : string;
  fields : record_field list;
  span : Syntax.span;
}

type list_declaration = {
  list_name : string;
  element_type : typ;
  max_size : Z.t;
  span : Syntax.span;
}

type constr_field = {
  constr_name : string;
  field_name : string;
  typ : typ;
  span : Syntax.span;
}

type constr_declaration = {
  constr_name : string;
  tag : Z.t;
  fields : constr_field list;
  span : Syntax.span;
}

type type_declaration =
  | Enum_declaration of enum_declaration
  | Record_declaration of record_declaration
  | Constr_declaration of constr_declaration
  | List_declaration of list_declaration

type ty = typ

type purpose =
  | Spending
  | Minting
  | Certifying
  | Rewarding
  | Voting
  | Proposing
  (* EP-ADABASIC M1: [ANY CONTEXT <name>] — transaction and redeemer
     reads under no purpose check. *)
  | Any

type target = PlutusV3

(* Residual-closure 2026-10-05 stage R3 wave 2 lane XA: the sanctioned
   Conway governance-action kinds (see basic_core.ml for the tag table). *)
type governance_action_kind =
  | Parameter_change
  | Hard_fork_initiation
  | Treasury_withdrawals
  | No_confidence
  | Update_committee
  | New_constitution
  | Info_action

val governance_action_kind_tag : governance_action_kind -> int

val governance_action_kind_names : string list

type binding_kind =
  | Parameter
  | Dim
  | Let
  (* Lane M-A: the [COMPUTE name AS Type = expr] statement. Distinct from
     [Let] so the lowering plans can tell the new COMPUTE form from legacy
     [LET] spellings at the Core level (round-2 review finding N1). *)
  | Compute
  | Const
  | Loop_variable

type binding_origin =
  | Origin_dynamic
  | Origin_known_bytes of int
  | Origin_known_key

type binding = {
  declared_name : string;
  typ : typ;
  kind : binding_kind;
  span : Syntax.span;
  origin : binding_origin;
}

type function_parameter = {
  declared_name : string;
  typ : typ;
  span : Syntax.span;
}

type function_signature = {
  name : string;
  parameters : function_parameter list;
  return_type : typ;
  span : Syntax.span;
  return_origin : binding_origin;
}

type unary_operator =
  | Negate
  | Positive
  | Not

type binary_operator =
  | Multiply
  | Divide
  | Mod
      (** Lane M-A: integer remainder, sign of the divisor (UPLC modInteger /
          Haskell [mod]). Pairs with [Divide]'s floor semantics so
          [a = b * (a / b) + (a MOD b)] holds for every b <> 0. *)
  | Add
  | Subtract
  | Equal
  | Not_equal
  | Less
  | Less_equal
  | Greater
  | Greater_equal
  | And
  | Or

type expr = {
  node : expr_node;
  typ : typ;
  span : Syntax.span;
}

and expr_node =
  | Int of Z.t
  | Bool of bool
  | Bytes_literal of bytes
      (** A quoted ByteString literal. It is nominally distinct from
          [Keyhash], including when its contents happen to be 56 hex digits. *)
  | Name of binding
  | Enum_constructor of enum_constructor
  (* Source-stated policy values (review item 4): a PosixTime literal
     (posix-ms) and a 56-hex PaymentKeyHash literal, produced by the
     intrinsic checkers at their operand positions only. *)
  | Time of Z.t
  | Keyhash of bytes
  | Signer_present of { signers : expr; signer : expr }
  | Validity_starts_at_or_after of { validity_lower : expr; deadline : expr }
  | Output_paid_to of { output : expr; beneficiary : expr }
  | Transaction_signed_by of { signer : expr }
  | Transaction_redeemer_message of { message : expr }
  | Transaction_authority_spent of { tx_id : expr; index : expr }
  | Transaction_mints_exactly_one
  | Transaction_validity_starts_at_or_after of { deadline : expr }
  | Transaction_validity_starts_after of { deadline : expr }
  (* Gap-closure 2026-10-03 lane T-A: validity-interval UPPER bound. The
     projection is the readable finite-case value (PosixTime); the two fence
     shapes pin the ordering so only the sanctioned spellings reach lowering
     (Basic_validity_end_residual). [Validity_ends_before] is strict (<),
     [Validity_ends_at_or_before] is non-strict (<=), both against the
     effective upper bound: a finite closed bound t reads t ("valid through
     t"), a finite open bound reads t - 1; an infinite upper bound makes any
     fence FALSE (fail closed — never wall-clock, never a sentinel). *)
  | Context_validity_end
  | Validity_ends_at_or_before of { bound : expr }
  | Validity_ends_before of { bound : expr }
  (* EP-ADABASIC M2: the readable signatories list (LIST OF
     PaymentKeyHash) and the readable effective validity lower bound
     (PosixTime: closed t reads t, open t reads t + 1; an infinite or
     malformed lower bound rejects). The general lowering decodes both
     before the body runs. *)
  | Context_signers
  | Context_validity_start
  (* EP-ADABASIC M3: the script redeemer Constr tag (Integer),
     synthesized by the checker for bindless SELECT CASE REDEEMER
     (labels resolve to module CONSTR tags; the general lowering
     decodes the tag before the dispatch runs). A malformed (non-Constr)
     redeemer rejects. *)
  | Redeemer_constr_tag
  (* Lane 89 r2 (FAM-1 parity): value views on the script redeemer and the
     script fields, elaborated by the checker from the [Ctx.Redeemer] /
     [Ctx.Script.Ref.Id] / [Ctx.Script.Policy] spellings where the operand
     position demands Integer, PosixTime, or PaymentKeyHash (see the .ml
     for the lowering contract). *)
  | Redeemer_int
  | Redeemer_time
  | Redeemer_key
  | Script_ref
  | Script_ref_id
  | Script_policy
  | Value_paid_to_at_least of { beneficiary : expr; minimum : expr }
  | Sha2_256_equals of { preimage : expr; digest : expr }
  (* Gap-closure 2026-10-03 lane V-A: typed multi-asset value predicates in
     REQUIRE position. Operand typing is enforced at check
     (Basic_check_intrinsic); lowering resolves each operand to a live datum
     field binding, a decoded keyhash literal, or an integer literal
     (Basic_value_residual). *)
  | Outputs_pay_asset_at_least of {
      beneficiary : expr;
      policy : expr;
      name : expr;
      bound : expr;
    }
  | Inputs_pay_asset_at_least of { policy : expr; name : expr; bound : expr }
  | Mints_asset_at_least of { policy : expr; name : expr; bound : expr }
  | Mints_asset_exactly of { policy : expr; name : expr; quantity : expr }
  | Output_paid_any_asset of { beneficiary : expr; policy : expr; name : expr }
  (* Gap-closure 2026-10-03 lane D-A: output-datum / continuation reads.
     [tag]/[arity]/[field] are checked compile-time literals (non-negative,
     [field] < [arity]) declaring the inline datum shape the predicate
     reads; [party]/[bound]/[own] are typed operands (checked at
     Basic_check_intrinsic, resolved at Basic_datum_residual). *)
  | Continuation_datum_int_at_least of {
      party : expr;
      tag : Z.t;
      arity : int;
      field : int;
      bound : expr;
    }
  | Continuation_datum_bytes_equal of {
      party : expr;
      tag : Z.t;
      arity : int;
      field : int;
      own : expr;
    }
  (* Gap-closure 2026-10-03 lane I-A: own-script identity + credential
     equality in REQUIRE position (see basic_core.ml for the lowering
     contract). *)
  | Own_script_credential_eq of { credential : expr }
  | Outputs_pay_asset_at_least_own_script of {
      policy : expr;
      name : expr;
      bound : expr;
    }
  | Output_paid_any_asset_own_script of { policy : expr; name : expr }
  (* Gap-closure 2026-10-03 lane X-R: the rewarding boundary in REQUIRE
     position (see basic_core.ml for the lowering contract). The policy view
     is the credential being rewarded (ScriptInfo Constr 2 [Credential]),
     read from the transaction context only — FAM-2. *)
  | Reward_credential_eq of { credential : expr }
  | Reward_pays_to_key of { key : expr }
  | Reward_withdrawn_present
  | Reward_withdrawn_at_least of { bound : expr }
  (* Residual-closure 2026-10-05 stage R3 lane MA: the minting boundary in
     REQUIRE position (see basic_core.ml for the lowering contract). The
     policy view is the minted value (TxInfo.mint); the running policy's
     own identity is ScriptInfo's Minting payload (Constr 0
     [CurrencySymbol]), read from the transaction context only — FAM-2. *)
  | Mints_own_asset_at_least of { name : expr; bound : expr }
  | Mints_own_asset_present of { name : expr }
  | Mints_own_assets_exactly of { count : expr }
  (* Residual-closure 2026-10-05 stage R3 wave 2 lane XA: the governance
     boundaries in REQUIRE position (see basic_core.ml for the lowering
     contract). Each purpose's policy view is its ScriptInfo payload —
     CertifyingScript Constr 3 [Integer, TxCert], VotingScript Constr 4
     [Voter], ProposingScript Constr 5 [Integer, ProposalProcedure] — read
     from the transaction context only; no identity operand exists on any
     leg (FAM-2). *)
  | Cert_at_index of { index : expr }
  | Cert_credential_is of { credential : expr }
  | Voter_is_committee
  | Voter_is_drep
  | Voter_is_stake_pool
  | Voter_credential_is of { credential : expr }
  | Proposal_deposit_at_least of { bound : expr }
  | Proposal_action_is of { kind : governance_action_kind }
  | Transaction_outputs of {
      max_outputs : Z.t option;
      (** [None] reads every output. [Some n] is the author's cap. *)
      bound_span : Syntax.span;
    }
  | Call of function_signature * expr list
  | Field_projection of expr * record_field
  | Parenthesized of expr
  | Unary of unary_operator * expr
  | Binary of binary_operator * expr * expr

type function_definition = {
  signature : function_signature;
  body : expr;
  span : Syntax.span;
}

type statement = {
  id : int;
  span : Syntax.span;
  node : statement_node;
}

and statement_node =
  | Declare of binding
  | Assign of binding * expr
  | Bind of binding * expr
  | If of expr * statement list * statement list
  | Select of expr * case list * statement list option
  | For_each of binding * expr * statement list
  | Reduce_transaction_outputs of {
      output : binding;
      max_outputs : Z.t option;
      (** [None] reads every output. [Some n] is the author's cap. *)
      bound_span : Syntax.span;
      predicate : expr;
      contribution : expr;
      accumulator : binding;
      accumulator_use_span : Syntax.span;
      loop_span : Syntax.span;
      sum_span : Syntax.span;
    }
  | Require of expr
  | Accept
  | Reject of string
  | With_as of expr * typ * statement list
  | Match_as of expr * match_arm list * statement list

and match_arm = {
  constr : constr_declaration;
  (** R-A redeemer payload binds: [Some binds] decodes exactly those
      constructor fields, positionally, into the arm's named locals
      ([CASE Label (Name AS Type, …)]); [None] opens every declared field
      (the [MATCH … WHEN AS] form). Each entry pairs the checked binding
      with its zero-based field index. *)
  binds : (binding * int) list option;
  body : statement list;
  span : Syntax.span;
}

and case = {
  pattern : expr;
  body : statement list;
  span : Syntax.span;
}

type validator = {
  name : string;
  (* EP-ADABASIC M1: [None] is the purpose-free (R1) validator. *)
  purpose : purpose option;
  parameters : binding list;
  context : string option;
  body : statement list;
  span : Syntax.span;
}

type contract = {
  name : string;
  target : target;
  type_declarations : type_declaration list;
  functions : function_definition list;
  validators : validator list;
  span : Syntax.span;
}

val typ_name : typ -> string
val purpose_name : purpose -> string
val binding_name : binding -> string
