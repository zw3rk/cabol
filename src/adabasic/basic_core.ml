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

(* Residual-closure 2026-10-05 stage R3 wave 2 lane XA: the sanctioned
   Conway governance-action kinds (PlutusLedgerApi.V3.Contexts.hs,
   GovernanceAction): ParameterChange (0), HardForkInitiation (1),
   TreasuryWithdrawals (2), NoConfidence (3), UpdateCommittee (4),
   NewConstitution (5), InfoAction (6). The check layer resolves the
   surface keyword to one of these; the lowering compares the constructor
   tag. *)
type governance_action_kind =
  | Parameter_change
  | Hard_fork_initiation
  | Treasury_withdrawals
  | No_confidence
  | Update_committee
  | New_constitution
  | Info_action

let governance_action_kind_tag = function
  | Parameter_change -> 0
  | Hard_fork_initiation -> 1
  | Treasury_withdrawals -> 2
  | No_confidence -> 3
  | Update_committee -> 4
  | New_constitution -> 5
  | Info_action -> 6

let governance_action_kind_names =
  [
    "PARAMETER_CHANGE";
    "HARD_FORK_INITIATION";
    "TREASURY_WITHDRAWALS";
    "NO_CONFIDENCE";
    "UPDATE_COMMITTEE";
    "NEW_CONSTITUTION";
    "INFO";
  ]

type purpose =
  | Spending
  | Minting
  | Certifying
  | Rewarding
  | Voting
  | Proposing
  | Any

type target = PlutusV3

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

(* Lane 99 r18 (ADDENDUM 12(8), family-wide txid slot rule), narrowed
   lane 99 r20 per the r18 REVISE: the compile-time provenance of a
   bound value for the txid slot gate. Only [Known_bytes]/[Known_key]
   mark a value the slot refuses with ABAS-E2317; every other origin is
   either an allowed txid origin (gated 64-hex const, ledger read, or a
   value already typed TxId) or a dynamic value the existing diagnostics
   keep (a helper parameter is always dynamic; a DIM assignment never
   updates the origin). The lowering ignores this field. *)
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
  (* Lane 99 r18, narrowed lane 99 r20: the compile-time provenance
     of the RETURN value, so a known byte literal a helper RETURNS
     still reaches the txid slot gate (ABAS-E2317). A value merely
     passed through a helper PARAMETER is dynamic and keeps the
     nominal-TxId-type refusals. The lowering ignores this field. *)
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
  | Name of binding
  | Enum_constructor of enum_constructor
  (* 2026-08-22 adversarial review item 4 (FC01 source values): typed
     literals so a canonical source can STATE its specialization instead of
     only naming parameters. A PosixTime deadline is an integer literal at a
     PosixTime operand position; a PaymentKeyHash is a PaymentKeyHash("56-hex")
     constructor (or a declared key) at a keyhash operand position. The
     checkers below produce these only at
     those positions — they are the source-stated policy values the FC01
     recognizer compares against the CLI specialization. *)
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
  (* EP-ADABASIC M2: the readable signatories list and effective
     validity lower bound; decoded by the general lowering. *)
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
     position demands Integer, PosixTime, or PaymentKeyHash. The general
     lowering decodes them from the decoded context with the same raw
     projections the residual narrowing/record routes use (raw unIData of
     the redeemer for the int/time views, raw unBData for the key view,
     the spent TxOutRef field-0 bytes, the minting policy bytes). *)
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
     Typed predicate builtins in REQUIRE position over the transaction
     outputs' inline datums. [tag]/[arity]/[field] are compile-time checked
     literals (non-negative, [field] < [arity]) — the inline declared datum
     shape this surface reads (the shared datum-module library, lane D-S, had
     not landed at dispatch, so field reads are positional Constr reads with
     the field type declared by the builtin variant). Lowering resolves
     [party]/[bound]/[own] to a live datum field binding or a checked
     literal (Basic_datum_residual). *)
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
     equality in REQUIRE position. The running script's own credential is
     read from the transaction context only (ScriptInfo's Spending TxOutRef
     resolved against TxInfo.inputs) — never from a literal or a label hash
     (FAM-2). Equality is bytewise on the credential payload. Operand typing
     is enforced at check (Basic_check_intrinsic); lowering resolves the
     credential operand to a live Credential datum field binding
     (Basic_value_residual). *)
  | Own_script_credential_eq of { credential : expr }
  | Outputs_pay_asset_at_least_own_script of {
      policy : expr;
      name : expr;
      bound : expr;
    }
  | Output_paid_any_asset_own_script of { policy : expr; name : expr }
  (* Gap-closure 2026-10-03 lane X-R: the rewarding boundary
     (WO-XR-adabasic). The policy view is the credential being rewarded —
     ScriptInfo's Rewarding payload (Constr 2 [Credential]), read from the
     transaction context only, never a literal and never a label hash
     (FAM-2). The operands are typed datum field reads enforced at check
     (Basic_check_intrinsic); lowering resolves them against the live datum
     bindings (Basic_rewarding_residual) and fails closed on a malformed
     credential or withdrawals shape. *)
  | Reward_credential_eq of { credential : expr }
      (** The reward credential equals the Credential-typed datum field —
          bytewise payload equality, tag-sensitive. *)
  | Reward_pays_to_key of { key : expr }
      (** The reward credential is a PubKey credential whose payload equals
          the PaymentKeyHash operand; a Script credential makes the predicate
          false (reject), a malformed shape fails closed. *)
  | Reward_withdrawn_present
      (** The withdrawals view (TxInfo.wdrl, field 6) lists an entry keyed by
          the reward credential — the claim is visible in the transaction. *)
  | Reward_withdrawn_at_least of { bound : expr }
      (** The lovelace withdrawn for the reward credential is >= the bound
          (an absent entry counts as 0 — the value predicates' bound law). *)
  (* Residual-closure 2026-10-05 stage R3 lane MA: the minting boundary
     (WO-R3-MA). The policy view is the minted value — TxInfo.mint (field 4,
     a Value map) — read from the transaction context only; the running
     policy's own identity is ScriptInfo's Minting payload (Constr 0
     [CurrencySymbol]), read from the context only, never a literal and
     never a label hash (FAM-2). The operands are typed payload-field reads
     enforced at check (Basic_check_intrinsic); lowering resolves them
     against the live payload bindings (Basic_minting_residual) and fails
     closed on a malformed mint-value shape. *)
  | Mints_own_asset_at_least of { name : expr; bound : expr }
      (** The minted quantity of (own policy, TokenName) is >= the bound
          (an absent asset counts as 0 — the value predicates' bound law). *)
  | Mints_own_asset_present of { name : expr }
      (** The mint view carries a strictly positive quantity of (own
          policy, TokenName) — the presence probe; a zero or negative
          (burn) entry is a well-formed "no". *)
  | Mints_own_assets_exactly of { count : expr }
      (** The number of distinct token names minted under the own policy
          with a nonzero quantity equals the count exactly (the one-shot
          probe; count 1 is the FC04 one-shot law). *)
  (* Residual-closure 2026-10-05 stage R3 wave 2 lane XA: the governance
     boundaries (WO-R3-XA). Each purpose's policy view is its ScriptInfo
     payload, read from the transaction context only — CertifyingScript
     Constr 3 [Integer index, TxCert], VotingScript Constr 4 [Voter],
     ProposingScript Constr 5 [Integer index, ProposalProcedure] — never
     a literal and never a fabricated identity (FAM-2). The operands are
     typed payload-field reads / sanctioned keywords enforced at check
     (Basic_check_intrinsic); lowering resolves them against the live
     payload bindings (Basic_governance_residual) and fails closed on a
     malformed purpose-payload shape. *)
  | Cert_at_index of { index : expr }
      (** The certificate this script certifies at is the one at
          ScriptInfo's Integer index (equality: an exact match; a
          negative field operand is a well-formed "no"). *)
  | Cert_credential_is of { credential : expr }
      (** The certificate carries a Credential (the Conway
          credential-carrying cert kinds — tags 0–6 and 9–10; field 0 is
          a Credential for each) equal to the Credential-typed payload
          field — bytewise payload equality, tag-sensitive; the pool
          kinds (TxCertPoolRegister 7, TxCertPoolRetire 8) carry no
          Credential and are well-formed "no"s; an unknown cert tag
          fails closed. *)
  | Voter_is_committee
      (** The voter is a committee voter (Voter tag 0). *)
  | Voter_is_drep
      (** The voter is a DRep voter (Voter tag 1). *)
  | Voter_is_stake_pool
      (** The voter is a stake-pool voter (Voter tag 2). *)
  | Voter_credential_is of { credential : expr }
      (** The voter is a committee or DRep voter (Voter tags 0–1) whose
          Credential equals the Credential-typed payload field; a
          stake-pool voter (tag 2) carries no Credential and is a
          well-formed "no"; an unknown voter tag fails closed. *)
  | Proposal_deposit_at_least of { bound : expr }
      (** The proposal's deposit (ProposalProcedure field 0; the
          ScriptInfo Integer is the proposal index, never the deposit) is
          >= the bound; a field bound carries the runtime non-negative
          guard, a negative literal is refused at check. *)
  | Proposal_action_is of { kind : governance_action_kind }
      (** The proposal procedure's governance action has the named Conway
          kind (ParameterChange 0 … Info 6); a malformed procedure or
          action shape fails closed. *)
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

(* The compiler-private nominal name of the type of [Ctx.Signers]. No
   AdaBasic identifier can spell it (identifiers are letters, digits and
   underscore), so no source-declared list type is ever the same type. *)
let context_signers_name = "<context-signers>"

let typ_name = function
  | Integer -> "Integer"
  | Boolean -> "Boolean"
  | ByteString -> "ByteString"
  | PosixTime -> "PosixTime"
  | Lovelace -> "Lovelace"
  | PaymentKeyHash -> "PaymentKeyHash"
  | TxId -> "TxId"
  | Credential -> "Credential"
  | TxOutput -> "TxOutput"
  | ScriptContext -> "ScriptContext"
  | Enum reference -> reference.name
  | Record reference -> reference.name
  | Constr reference -> reference.name
  | List (reference, _, _) when String.equal reference.name context_signers_name ->
      (* Never show the private name: say what the value is. *)
      "the context signer view (LIST OF PaymentKeyHash)"
  | List (reference, _, max_size)
    when String.equal reference.name "TransactionOutputs" && Z.sign max_size < 0 ->
      (* The omitted transaction-output walk uses a negative sentinel on the
         List type. It is not an author MAX. *)
      "TRANSACTION OUTPUTS"
  | List (reference, _, max_size) ->
      Printf.sprintf "%s (LIST MAX %s)" reference.name (Z.to_string max_size)

let purpose_name = function
  | Spending -> "SPENDING"
  | Minting -> "MINTING"
  | Certifying -> "CERTIFYING"
  | Rewarding -> "REWARDING"
  | Voting -> "VOTING"
  | Proposing -> "PROPOSING"
  | Any -> "ANY"

let binding_name (binding : binding) = binding.declared_name
