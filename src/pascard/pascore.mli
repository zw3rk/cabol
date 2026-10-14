(** Typed PasCard core for the located P3 scalar seam.

    Names in this module are resolved bindings or nominal declarations; no
    unresolved identifier or overload remains.  Integer payloads use [Z.t].
    The integer IDs are resolution-local and deterministic. *)

type scalar =
  | Integer
  | Boolean
  | PaymentKeyHash
  | Lovelace
  | PosixTime
  | ScriptContext

type nominal_kind = Enum | Variant
type type_id = int
type constructor_id = int
type binding_id = int

type nominal = {
  id : type_id;
  spelling : string;
  kind : nominal_kind;
  span : Surface_ast.span;
}

type typ =
  | Scalar of scalar
  | Nominal of nominal

type constructor = {
  id : constructor_id;
  owner : nominal;
  spelling : string;
  fields : typ list;
  span : Surface_ast.span;
}

type nominal_decl = {
  nominal : nominal;
  constructors : constructor list;
  span : Surface_ast.span;
}

type binding = {
  id : binding_id;
  spelling : string;
  typ : typ;
  immutable : bool;
  declaration_span : Surface_ast.span;
}

type expr =
  | Integer_literal of Z.t * Surface_ast.span
  | Boolean_literal of bool * Surface_ast.span
  | Payment_key_hash_literal of string * Surface_ast.span
  | Lovelace_literal of Z.t * Surface_ast.span
  | Posix_time_literal of Z.t * Surface_ast.span
  | Variable of binding * Surface_ast.span
  | Context_redeemer of {
      context : binding;
      context_span : Surface_ast.span;
      projection_span : Surface_ast.span;
      action_type : nominal;
      span : Surface_ast.span;
    }

type predicate =
  | Signed_by of expr
  | Signer_count_at_least of expr * expr list
  | Validity_starts_at_or_after of expr
  | Value_paid_to_at_least of expr * expr

type case_arm = {
  constructor : constructor;
  bindings : binding list;
  body : statement list;
  span : Surface_ast.span;
}

and statement =
  | Accept of Surface_ast.span
  | Require of predicate * Surface_ast.span
  | Assign of {
      target : binding;
      value : expr;
      span : Surface_ast.span;
    }
  | Block of {
      declarations : binding list;
      body : statement list;
      span : Surface_ast.span;
    }
  | Case of {
      scrutinee : expr;
      arms : case_arm list;
      default : statement list;
      span : Surface_ast.span;
    }

type program = {
  name : string;
  name_span : Surface_ast.span;
  parameters : binding list;
  types : nominal_decl list;
  declarations : binding list;
  body : statement list;
  purpose : Cabol_kernel.Script_context.purpose option;
  span : Surface_ast.span;
}

val expr_span : expr -> Surface_ast.span
val statement_span : statement -> Surface_ast.span
val equal_semantic : program -> program -> bool

(** Typed P5 bounded-set IR.  This is intentionally separate from the
    scalar P3 program so all existing v1 semantic identities remain frozen. *)
type bounded_set = {
  id : int;
  spelling : string;
  element : scalar;
  capacity : Z.t;
  span : Surface_ast.span;
}

type set_member = {
  value : string;
  span : Surface_ast.span;
}

type set_value = {
  name : string;
  typ : bounded_set;
  (** Each member retains its exact source use span (token of a scalar
      reference or quoted literal), not only the enclosing const span. *)
  elements : set_member list;
  (** Aggregate [set(...)] expression span. FC03 membership lowering is one
      authorized-axis walk with a single site, so maps use this span rather
      than falsely claiming per-member comparison sites. *)
  span : Surface_ast.span;
}

(** Declared [const name: PaymentKeyHash = "…56-hex…"] — [value] is the decoded
    28-byte PaymentKeyHash, not the source hex spelling. *)
type pkh_constant = {
  name : string;
  value : string;
  span : Surface_ast.span;
}

(** [Bytes_lit (value, use_span)] pairs decoded or teaching bytes with the
    exact reference/use span (not the enclosing predicate span).
    [Bytes_datum] keeps the Datum field spelling; family residuals map that
    name to a Constr index from the declared record's field order.
    [Bytes_redeemer_field] (R-P, 2026-10-03) reads that zero-based field
    index of the redeemer Constr at run time, decoded as bytes.
    [Bytes_own_hash] (I-P, 2026-10-03) is the running script's own
    credential payload, derived from the transaction context at run time
    (spending ScriptInfo TxOutRef resolved against TxInfo inputs).
    [Bytes_output_datum_field] (D-P, 2026-10-03) reads the inline datum of
    the TxInfo.outputs element at [output] (zero-based), decoded as bytes;
    a missing or hash-only datum is a policy failure at the read.
    [Bytes_reward_cred] (XR, 2026-10-03) is the rewarding boundary's stake
    credential payload, read from the Rewarding ScriptInfo (Constr 2
    [Credential]) at run time — identity from the context only. *)
type bytes_operand =
  | Bytes_lit of string * Surface_ast.span
  | Bytes_datum of string
  | Bytes_redeemer_field of { index : int; index_span : Surface_ast.span }
  | Bytes_output_datum_field of {
      output : int; (* zero-based TxInfo.outputs index *)
      output_span : Surface_ast.span;
      field : int; (* zero-based field index within the datum Constr *)
      field_span : Surface_ast.span;
    }
  | Bytes_own_hash of Surface_ast.span
  | Bytes_reward_cred of Surface_ast.span

(** M-P (gap-closure 2026-10-03): the multiplicative arithmetic operators.
    [AMul] spells [*], [ADiv] spells [div], [AMod] spells [mod]. *)
type arith_op = AMul | ADiv | AMod

type int_operand =
  | Int_lit of Z.t
  | Int_datum of string
  | Int_redeemer_field of { index : int; index_span : Surface_ast.span }
  (** The redeemer Constr tag itself, read as an Integer (R-P, 2026-10-03). *)
  | Int_redeemer_tag of Surface_ast.span
  | Int_output_datum_field of {
      output : int; (* zero-based TxInfo.outputs index *)
      output_span : Surface_ast.span;
      field : int; (* zero-based field index within the datum Constr *)
      field_span : Surface_ast.span;
    }
  (** The output datum Constr's tag itself, read as an Integer
      (D-P, 2026-10-03). *)
  | Int_output_datum_tag of {
      output : int;
      output_span : Surface_ast.span;
    }
  (** M-P (gap-closure 2026-10-03): dynamic integer arithmetic over the
      atom operands above — [lhs op rhs], left-associative chains. Literal-
      only trees fold to [Int_lit] at resolve; dynamic trees lower in CPS on
      the value-predicate route ([Value_predicates]) with the truncating
      pair ([div] = quotientInteger toward zero, [mod] = remainderInteger,
      sign of the dividend) and a located runtime reject on a zero divisor;
      a dynamic operand on a legacy predicate leg refuses, located. *)
  | Int_arith of {
      op : arith_op;
      lhs : int_operand;
      rhs : int_operand;
      span : Surface_ast.span;
    }

type v2_predicate =
  | V2_signed_by of {
      context : binding;
      signer : bytes_operand;
      span : Surface_ast.span;
    }
  | V2_validity_starts_at_or_after of {
      context : binding;
      deadline : int_operand;
      span : Surface_ast.span;
    }
  | V2_validity_starts_after of {
      context : binding;
      deadline : int_operand;
      span : Surface_ast.span;
    }
  (** T-P lane (gap-closure 2026-10-03): validity UPPER-bound fences.
      [V2_validity_ends_before] demands the interval's EFFECTIVE upper
      endpoint strictly before [bound]; [V2_validity_ends_at_or_before]
      demands it at or before [bound]. Both are FALSE — never a
      wall-clock read, never a sentinel — when the upper bound is
      infinite, and reject on a malformed interval shape. *)
  | V2_validity_ends_before of {
      context : binding;
      bound : int_operand;
      span : Surface_ast.span;
    }
  | V2_validity_ends_at_or_before of {
      context : binding;
      bound : int_operand;
      span : Surface_ast.span;
    }
  | V2_validity_datum_deadline of { context : binding; span : Surface_ast.span }
  | V2_value_paid_to_at_least of {
      context : binding;
      beneficiary : bytes_operand;
      amount : int_operand;
      span : Surface_ast.span;
    }
  | V2_redeemer_message of { context : binding; message : string; span : Surface_ast.span }
  | V2_redeemer_sha256 of {
      context : binding;
      digest : bytes_operand;
      span : Surface_ast.span;
    }
  | V2_authority_spent of { context : binding; tx_id : string; index : int; span : Surface_ast.span }
  | V2_mints_exactly_one of { context : binding; span : Surface_ast.span }
  | V2_unique_count_at_least of {
      context : binding;
      set_value : set_value;
      (* [None] reads the whole signatory list. [Some n] is the author's cap. *)
      runtime_bound : Z.t option;
      threshold : Z.t;
      span : Surface_ast.span;
      runtime_bound_span : Surface_ast.span option;
      threshold_span : Surface_ast.span;
    }
  (* VP lane (gap-closure 2026-10-03): value/token predicate family.
     [symbol]/[token] carry decoded or teaching bytes ([Bytes_lit]) or a
     datum field spelling ([Bytes_datum]); [quantity]/[bound]/[lovelace]
     are integer operands. Lowering lives in [Value_predicates]. *)
  | V2_output_pays_asset_at_least of {
      context : binding;
      party : bytes_operand;
      symbol : bytes_operand;
      token : bytes_operand;
      quantity : int_operand;
      span : Surface_ast.span;
    }
  | V2_asset_paid_to_at_least of {
      context : binding;
      party : bytes_operand;
      symbol : bytes_operand;
      token : bytes_operand;
      bound : int_operand;
      span : Surface_ast.span;
    }
  | V2_output_pays_lovelace_at_least of {
      context : binding;
      party : bytes_operand;
      lovelace : int_operand;
      span : Surface_ast.span;
    }
  | V2_mints_asset_at_least of {
      context : binding;
      symbol : bytes_operand;
      token : bytes_operand;
      bound : int_operand;
      span : Surface_ast.span;
    }
  (* R4MV: the exact-quantity mint read — the equality twin; a negative
     quantity is a burn. *)
  | V2_mints_asset_exactly of {
      context : binding;
      symbol : bytes_operand;
      token : bytes_operand;
      quantity : int_operand;
      span : Surface_ast.span;
    }
  | V2_spends_asset_at_least of {
      context : binding;
      symbol : bytes_operand;
      token : bytes_operand;
      bound : int_operand;
      span : Surface_ast.span;
    }
  (* I-P lane (gap-closure 2026-10-03): own-credential equality — bytewise
     equality of the running script's own credential payload against a
     declared credential operand. Lowering lives in [Value_predicates]. *)
  | V2_own_hash_is of {
      context : binding;
      expected : bytes_operand;
      span : Surface_ast.span;
    }
  (* XR lane (gap-closure 2026-10-03): the rewarding boundary over the
     Rewarding ScriptInfo's stake credential (the withdrawals view's
     reward recipient). [V2_reward_cred_is] is bytewise equality of the
     reward credential payload against a declared credential operand;
     [V2_reward_cred_is_pub_key] demands the PubKey (stake-key) variant,
     fail-closed on a Script credential; [V2_withdraws_from] demands the
     tx's withdrawals map carry an entry keyed by the credential operand;
     [V2_withdraws_at_least] demands that entry's withdrawn lovelace be at
     least the bound. Lowering lives in [Reward_cred]. *)
  | V2_reward_cred_is of {
      context : binding;
      expected : bytes_operand;
      span : Surface_ast.span;
    }
  | V2_reward_cred_is_pub_key of { context : binding; span : Surface_ast.span }
  | V2_withdraws_from of {
      context : binding;
      cred : bytes_operand;
      span : Surface_ast.span;
    }
  | V2_withdraws_at_least of {
      context : binding;
      cred : bytes_operand;
      minimum : int_operand;
      span : Surface_ast.span;
    }
  (* XP lane (residual-closure R3 wave 2, 2026-10-08): the governance
     boundaries over the ScriptInfo the CERTIFYING / VOTING / PROPOSING
     purposes carry:
     - CertifyingScript = Constr 3 [Integer, TxCert]:
       [V2_cert_kind_is] demands the certificate's ledger constructor (the
       kind name resolved to its Constr tag at resolve time), and
       [V2_cert_cred_is] is bytewise equality of the certificate's head
       key payload (a wrapped Credential's bytes, or the raw pool
       pubkey) against a declared key operand;
     - VotingScript = Constr 4 [Voter]: [V2_voter_kind_is] demands the
       voter role (Committee / DRep / StakePool), [V2_voter_cred_is] the
       voter credential's payload bytes;
     - ProposingScript = Constr 5 [Integer, ProposalProcedure]:
       [V2_proposal_action_is] demands the governance action kind,
       [V2_proposal_deposit_at_least] demands the proposal deposit be at
       least the non-negative bound.
     Kind legs carry the resolved ledger tag ([kind]) plus the canonical
     spelling it resolved from ([kind_name], display only — semantic
     equality is the tag). Identity stays context-derived (FAM-2): the
     guards' subjects are read from ScriptInfo at run time, only the
     EXPECTED key may be a literal or const. Lowering lives in
     [Gov_boundary]. *)
  | V2_cert_kind_is of {
      context : binding;
      kind : int;
      kind_name : string;
      span : Surface_ast.span;
    }
  | V2_cert_cred_is of {
      context : binding;
      expected : bytes_operand;
      span : Surface_ast.span;
    }
  | V2_voter_kind_is of {
      context : binding;
      kind : int;
      kind_name : string;
      span : Surface_ast.span;
    }
  | V2_voter_cred_is of {
      context : binding;
      expected : bytes_operand;
      span : Surface_ast.span;
    }
  | V2_proposal_action_is of {
      context : binding;
      kind : int;
      kind_name : string;
      span : Surface_ast.span;
    }
  | V2_proposal_deposit_at_least of {
      context : binding;
      minimum : int_operand;
      span : Surface_ast.span;
    }

val equal_bytes_operand : bytes_operand -> bytes_operand -> bool
val equal_int_operand : int_operand -> int_operand -> bool

type v2_action_constructor = {
  id : constructor_id;
  owner : nominal;
  spelling : string;
  tag : int;
  span : Surface_ast.span;
}

type v2_action = {
  id : type_id;
  spelling : string;
  constructors : v2_action_constructor list;
  span : Surface_ast.span;
}

type v2_record_field = {
  name : string;
  typ : scalar;
  span : Surface_ast.span;
}

type v2_record = {
  name : string;
  fields : v2_record_field list;
  span : Surface_ast.span;
}

type v2_statement =
  | V2_accept of Surface_ast.span
  | V2_require of v2_predicate * Surface_ast.span
  | V2_case of {
      scrutinee : expr;
      action : v2_action;
      arms : v2_case_arm list;
      default : v2_statement list;
      span : Surface_ast.span;
    }

and v2_case_arm = {
  constructor : v2_action_constructor;
  body : v2_statement list;
  span : Surface_ast.span;
}

type v2_program = {
  name : string;
  name_span : Surface_ast.span;
  parameters : binding list;
  purpose : Cabol_kernel.Script_context.purpose option;
  sets : bounded_set list;
  constants : set_value list;
  pkh_constants : pkh_constant list;
  actions : v2_action list;
  records : v2_record list;
  body : v2_statement list;
  span : Surface_ast.span;
}

val equal_v2_semantic : v2_program -> v2_program -> bool
