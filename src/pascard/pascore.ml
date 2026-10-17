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

type typ = Scalar of scalar | Nominal of nominal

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

let expr_span = function
  | Integer_literal (_, span)
  | Boolean_literal (_, span)
  | Payment_key_hash_literal (_, span)
  | Lovelace_literal (_, span)
  | Posix_time_literal (_, span)
  | Variable (_, span) -> span
  | Context_redeemer { span; _ } -> span

let statement_span = function
  | Accept span
  | Require (_, span)
  | Block { span; _ }
  | Case { span; _ }
  | Assign { span; _ } -> span

let equal_scalar a b = a = b

let equal_typ a b =
  match a, b with
  | Scalar a, Scalar b -> equal_scalar a b
  | Nominal a, Nominal b -> a.id = b.id && a.spelling = b.spelling
  | Scalar _, Nominal _ | Nominal _, Scalar _ -> false

let equal_expr a b =
  match a, b with
  | Integer_literal (a, _), Integer_literal (b, _) -> Z.equal a b
  | Boolean_literal (a, _), Boolean_literal (b, _) -> Bool.equal a b
  | Payment_key_hash_literal (a, _), Payment_key_hash_literal (b, _) -> String.equal a b
  | Lovelace_literal (a, _), Lovelace_literal (b, _) -> Z.equal a b
  | Posix_time_literal (a, _), Posix_time_literal (b, _) -> Z.equal a b
  | Variable (a, _), Variable (b, _) -> a.id = b.id && equal_typ a.typ b.typ
  | Context_redeemer a, Context_redeemer b ->
      a.context.id = b.context.id
      && a.action_type.id = b.action_type.id
  | _ -> false

let equal_binding a b =
  a.id = b.id && String.equal a.spelling b.spelling
  && equal_typ a.typ b.typ && Bool.equal a.immutable b.immutable

let rec equal_predicate a b =
  match a, b with
  | Signed_by a, Signed_by b -> equal_expr a b
  | Signer_count_at_least (a, as_), Signer_count_at_least (b, bs) ->
      equal_expr a b && List.length as_ = List.length bs
      && List.for_all2 equal_expr as_ bs
  | Validity_starts_at_or_after a, Validity_starts_at_or_after b -> equal_expr a b
  | Value_paid_to_at_least (a, an), Value_paid_to_at_least (b, bn) ->
      equal_expr a b && equal_expr an bn
  | _ -> false

and equal_statement a b =
  match a, b with
  | Accept _, Accept _ -> true
  | Require (a, _), Require (b, _) -> equal_predicate a b
  | Assign a, Assign b -> equal_binding a.target b.target && equal_expr a.value b.value
  | Block a, Block b ->
      List.length a.declarations = List.length b.declarations
      && List.for_all2 equal_binding a.declarations b.declarations
      && equal_statements a.body b.body
  | Case a, Case b ->
      equal_expr a.scrutinee b.scrutinee
      && List.length a.arms = List.length b.arms
      && List.for_all2 equal_case_arm a.arms b.arms
      && equal_statements a.default b.default
  | _ -> false

and equal_case_arm a b =
  a.constructor.id = b.constructor.id
  && String.equal a.constructor.spelling b.constructor.spelling
  && List.length a.bindings = List.length b.bindings
  && List.for_all2 equal_binding a.bindings b.bindings
  && equal_statements a.body b.body

and equal_statements a b =
  List.length a = List.length b && List.for_all2 equal_statement a b

let equal_nominal_decl a b =
  a.nominal.id = b.nominal.id
  && String.equal a.nominal.spelling b.nominal.spelling
  && a.nominal.kind = b.nominal.kind
  && List.length a.constructors = List.length b.constructors
  && List.for_all2
       (fun (a : constructor) (b : constructor) ->
         a.id = b.id && String.equal a.spelling b.spelling
         && List.length a.fields = List.length b.fields
         && List.for_all2 equal_typ a.fields b.fields)
       a.constructors b.constructors

let equal_semantic a b =
  String.equal a.name b.name
  && a.purpose = b.purpose
  && List.length a.parameters = List.length b.parameters
  && List.for_all2 equal_binding a.parameters b.parameters
  && List.length a.types = List.length b.types
  && List.for_all2 equal_nominal_decl a.types b.types
  && List.length a.declarations = List.length b.declarations
  && List.for_all2 equal_binding a.declarations b.declarations
  && equal_statements a.body b.body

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
  elements : set_member list;
  span : Surface_ast.span;
}

(** Declared [const name: PaymentKeyHash = "…56-hex…"] — [value] is the decoded
    28-byte PaymentKeyHash, not the source hex spelling. *)
type pkh_constant = {
  name : string;
  value : string;
  span : Surface_ast.span;
}

(** Literal vs datum-field operand. Field spellings name Constr indices on
    the declared datum record; unknown names are a located family error.
    R-P (2026-10-03) adds the typed Constr redeemer reads: field [index]
    is the zero-based position within the redeemer Constr (never the tag);
    [index_span] locates the source index for diagnostics. D-P
    (2026-10-03) adds the typed output-datum reads: [output] is the
    zero-based TxInfo.outputs index, [field] the zero-based field within
    that output's inline datum Constr (or the datum tag itself for
    [Int_output_datum_tag]); a missing or hash-only datum is a policy
    failure at the read. *)
type bytes_operand =
  | Bytes_lit of string * Surface_ast.span
  | Bytes_datum of string
  | Bytes_redeemer_field of { index : int; index_span : Surface_ast.span }
  | Bytes_output_datum_field of {
      output : int;
      output_span : Surface_ast.span;
      field : int;
      field_span : Surface_ast.span;
    }
  (** I-P lane (gap-closure 2026-10-03): the running script's own
      credential payload, derived from the transaction context at run time
      (spending ScriptInfo TxOutRef resolved against TxInfo inputs). The
      span locates the [Ctx.OwnHash] read for diagnostics. *)
  | Bytes_own_hash of Surface_ast.span
  (** XR lane (gap-closure 2026-10-03): the rewarding boundary's stake
      credential payload, read from the Rewarding ScriptInfo (Constr 2
      [Credential]) at run time — the credential the reward is paid to.
      Identity from the context only, never a literal. The span locates
      the [Ctx.RewardCred] read for diagnostics. *)
  | Bytes_reward_cred of Surface_ast.span

type arith_op = AMul | ADiv | AMod

type int_operand =
  | Int_lit of Z.t
  | Int_datum of string
  | Int_redeemer_field of { index : int; index_span : Surface_ast.span }
  (** The redeemer Constr tag itself, read as an Integer. *)
  | Int_redeemer_tag of Surface_ast.span
  | Int_output_datum_field of {
      output : int;
      output_span : Surface_ast.span;
      field : int;
      field_span : Surface_ast.span;
    }
  | Int_output_datum_tag of {
      output : int;
      output_span : Surface_ast.span;
    }
  (* M-P (gap-closure 2026-10-03): dynamic integer arithmetic — see the
     [int_operand] documentation in the .mli. *)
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
  (* T-P lane (gap-closure 2026-10-03): validity UPPER-bound fences — the
     mirror image of the Starts* family; both FALSE on an infinite upper
     bound (fail closed), reject on a malformed interval. *)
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
  (* VP lane (gap-closure 2026-10-03): value/token predicate family. *)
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
  (* R4MV: the exact-quantity mint read — the equality twin of the
     at-least family; a negative quantity is a burn. *)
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
     declared credential operand. *)
  | V2_own_hash_is of {
      context : binding;
      expected : bytes_operand;
      span : Surface_ast.span;
    }
  (* XR lane (gap-closure 2026-10-03): the rewarding boundary — the stake
     credential the REWARDING ScriptInfo carries, enforced as policy.
     [V2_reward_cred_is] is bytewise equality of the reward credential
     payload against a declared credential operand; [V2_reward_cred_is_pub_key]
     demands the PubKey (stake-key) variant; [V2_withdraws_from] demands the
     tx's withdrawals map carry an entry for the credential operand;
     [V2_withdraws_at_least] demands its withdrawn lovelace be at least the
     bound. Lowering lives in [Reward_cred]. *)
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
     boundaries — CERTIFYING / VOTING / PROPOSING policy legs over the
     ScriptInfo each purpose carries. The kind legs demand the ledger
     constructor the source names: [kind] is the ledger Constr tag and
     [kind_name] the canonical spelling it resolved from (display only;
     semantic equality is the tag). The credential legs are bytewise
     equality of the head key payload (pubkey credential, script
     credential, or raw pool pubkey — the three ledger encodings).
     Lowering lives in [Gov_boundary]. *)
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

let equal_bytes_operand a b =
  match a, b with
  | Bytes_lit (a, _), Bytes_lit (b, _) -> String.equal a b
  | Bytes_datum a, Bytes_datum b -> String.equal a b
  | Bytes_redeemer_field a, Bytes_redeemer_field b -> a.index = b.index
  | Bytes_own_hash _, Bytes_own_hash _ -> true
  | Bytes_reward_cred _, Bytes_reward_cred _ -> true
  | ( Bytes_output_datum_field a,
      Bytes_output_datum_field b ) ->
      a.output = b.output && a.field = b.field
  | _ -> false

let rec equal_int_operand a b =
  match a, b with
  | Int_lit a, Int_lit b -> Z.equal a b
  | Int_datum a, Int_datum b -> String.equal a b
  | Int_redeemer_field a, Int_redeemer_field b -> a.index = b.index
  | Int_redeemer_tag _, Int_redeemer_tag _ -> true
  | Int_arith a, Int_arith b ->
      a.op = b.op
      && equal_int_operand a.lhs b.lhs
      && equal_int_operand a.rhs b.rhs
  | Int_output_datum_field a, Int_output_datum_field b ->
      a.output = b.output && a.field = b.field
  | Int_output_datum_tag a, Int_output_datum_tag b -> a.output = b.output
  | _ -> false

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

let equal_set_member_values (a : set_member list) (b : set_member list) =
  List.map (fun (m : set_member) -> m.value) a
  = List.map (fun (m : set_member) -> m.value) b

let rec equal_v2_semantic a b =
  String.equal a.name b.name
  && List.length a.parameters = List.length b.parameters
  && List.for_all2 equal_binding a.parameters b.parameters
  && List.length a.sets = List.length b.sets
  && List.for_all2
       (fun (a : bounded_set) (b : bounded_set) ->
         String.equal a.spelling b.spelling && a.element = b.element
         && Z.equal a.capacity b.capacity)
       a.sets b.sets
  && List.length a.constants = List.length b.constants
  && List.for_all2
       (fun (a : set_value) (b : set_value) ->
         String.equal a.name b.name && a.typ.spelling = b.typ.spelling
         && equal_set_member_values a.elements b.elements)
       a.constants b.constants
  && List.length a.pkh_constants = List.length b.pkh_constants
  && List.for_all2
       (fun (a : pkh_constant) (b : pkh_constant) ->
         String.equal a.name b.name && String.equal a.value b.value)
       a.pkh_constants b.pkh_constants
  && List.length a.actions = List.length b.actions
  && List.for_all2
       (fun (a : v2_action) (b : v2_action) ->
         a.id = b.id && String.equal a.spelling b.spelling
         && List.length a.constructors = List.length b.constructors
         && List.for_all2
              (fun (a : v2_action_constructor) (b : v2_action_constructor) ->
                a.id = b.id && a.tag = b.tag
                && String.equal a.spelling b.spelling
                && a.owner.id = b.owner.id)
              a.constructors b.constructors)
       a.actions b.actions
  && List.length a.records = List.length b.records
  && List.for_all2
       (fun (a : v2_record) (b : v2_record) ->
         String.equal a.name b.name
         && List.length a.fields = List.length b.fields
         && List.for_all2
              (fun (a : v2_record_field) (b : v2_record_field) ->
                String.equal a.name b.name && a.typ = b.typ)
              a.fields b.fields)
       a.records b.records
  && a.purpose = b.purpose
  && List.length a.body = List.length b.body
  && List.for_all2
       (fun a b ->
         match a, b with
         | V2_accept _, V2_accept _ -> true
         | V2_require (a, _), V2_require (b, _) -> (
             match a, b with
             | V2_signed_by a, V2_signed_by b ->
                 a.context.id = b.context.id
                 && equal_bytes_operand a.signer b.signer
             | V2_validity_starts_at_or_after a, V2_validity_starts_at_or_after b ->
                 a.context.id = b.context.id
                 && equal_int_operand a.deadline b.deadline
             | V2_validity_starts_after a, V2_validity_starts_after b ->
                 a.context.id = b.context.id
                 && equal_int_operand a.deadline b.deadline
             | V2_validity_ends_before a, V2_validity_ends_before b ->
                 a.context.id = b.context.id
                 && equal_int_operand a.bound b.bound
             | V2_validity_ends_at_or_before a, V2_validity_ends_at_or_before b ->
                 a.context.id = b.context.id
                 && equal_int_operand a.bound b.bound
             | V2_value_paid_to_at_least a, V2_value_paid_to_at_least b ->
                 a.context.id = b.context.id
                 && equal_bytes_operand a.beneficiary b.beneficiary
                 && equal_int_operand a.amount b.amount
             | V2_unique_count_at_least a, V2_unique_count_at_least b ->
                 a.context.id = b.context.id
                 && equal_set_member_values a.set_value.elements
                      b.set_value.elements
                 && Option.equal Z.equal a.runtime_bound b.runtime_bound
                 && Z.equal a.threshold b.threshold
             | V2_validity_datum_deadline a, V2_validity_datum_deadline b ->
                 a.context.id = b.context.id
             | V2_redeemer_message a, V2_redeemer_message b ->
                 a.context.id = b.context.id && a.message = b.message
             | V2_redeemer_sha256 a, V2_redeemer_sha256 b ->
                 a.context.id = b.context.id
                 && equal_bytes_operand a.digest b.digest
             | V2_authority_spent a, V2_authority_spent b ->
                 a.context.id = b.context.id && a.tx_id = b.tx_id && a.index = b.index
             | V2_mints_exactly_one a, V2_mints_exactly_one b ->
                 a.context.id = b.context.id
             | V2_output_pays_asset_at_least a, V2_output_pays_asset_at_least b ->
                 a.context.id = b.context.id
                 && equal_bytes_operand a.party b.party
                 && equal_bytes_operand a.symbol b.symbol
                 && equal_bytes_operand a.token b.token
                 && equal_int_operand a.quantity b.quantity
             | V2_asset_paid_to_at_least a, V2_asset_paid_to_at_least b ->
                 a.context.id = b.context.id
                 && equal_bytes_operand a.party b.party
                 && equal_bytes_operand a.symbol b.symbol
                 && equal_bytes_operand a.token b.token
                 && equal_int_operand a.bound b.bound
             | V2_output_pays_lovelace_at_least a
               , V2_output_pays_lovelace_at_least b ->
                 a.context.id = b.context.id
                 && equal_bytes_operand a.party b.party
                 && equal_int_operand a.lovelace b.lovelace
             | V2_mints_asset_at_least a, V2_mints_asset_at_least b ->
                 a.context.id = b.context.id
                 && equal_bytes_operand a.symbol b.symbol
                 && equal_bytes_operand a.token b.token
                 && equal_int_operand a.bound b.bound
             | V2_spends_asset_at_least a, V2_spends_asset_at_least b ->
                 a.context.id = b.context.id
                 && equal_bytes_operand a.symbol b.symbol
                 && equal_bytes_operand a.token b.token
                 && equal_int_operand a.bound b.bound
             | V2_own_hash_is a, V2_own_hash_is b ->
                 a.context.id = b.context.id
                 && equal_bytes_operand a.expected b.expected
             | V2_reward_cred_is a, V2_reward_cred_is b ->
                 a.context.id = b.context.id
                 && equal_bytes_operand a.expected b.expected
             | V2_reward_cred_is_pub_key a, V2_reward_cred_is_pub_key b ->
                 a.context.id = b.context.id
             | V2_withdraws_from a, V2_withdraws_from b ->
                 a.context.id = b.context.id
                 && equal_bytes_operand a.cred b.cred
             | V2_withdraws_at_least a, V2_withdraws_at_least b ->
                 a.context.id = b.context.id
                 && equal_bytes_operand a.cred b.cred
                 && equal_int_operand a.minimum b.minimum
             | V2_cert_kind_is a, V2_cert_kind_is b ->
                 a.context.id = b.context.id && a.kind = b.kind
             | V2_cert_cred_is a, V2_cert_cred_is b ->
                 a.context.id = b.context.id
                 && equal_bytes_operand a.expected b.expected
             | V2_voter_kind_is a, V2_voter_kind_is b ->
                 a.context.id = b.context.id && a.kind = b.kind
             | V2_voter_cred_is a, V2_voter_cred_is b ->
                 a.context.id = b.context.id
                 && equal_bytes_operand a.expected b.expected
             | V2_proposal_action_is a, V2_proposal_action_is b ->
                 a.context.id = b.context.id && a.kind = b.kind
             | V2_proposal_deposit_at_least a, V2_proposal_deposit_at_least b ->
                 a.context.id = b.context.id
                 && equal_int_operand a.minimum b.minimum
             | _ -> false)
         | V2_case a, V2_case b ->
             equal_expr a.scrutinee b.scrutinee
             && a.action.id = b.action.id
             && List.length a.arms = List.length b.arms
             && List.for_all2
                  (fun (a : v2_case_arm) (b : v2_case_arm) ->
                    a.constructor.id = b.constructor.id
                    && a.constructor.tag = b.constructor.tag
                    && String.equal a.constructor.spelling b.constructor.spelling
                    && equal_v2_statements a.body b.body)
                  a.arms b.arms
             && equal_v2_statements a.default b.default
         | _ -> false)
       a.body b.body

and equal_v2_statement a b =
  match a, b with
  | V2_accept _, V2_accept _ -> true
  | V2_require (a, _), V2_require (b, _) -> (
      match a, b with
      | V2_signed_by a, V2_signed_by b ->
          a.context.id = b.context.id && equal_bytes_operand a.signer b.signer
      | V2_validity_starts_at_or_after a, V2_validity_starts_at_or_after b ->
          a.context.id = b.context.id && equal_int_operand a.deadline b.deadline
      | V2_validity_starts_after a, V2_validity_starts_after b ->
          a.context.id = b.context.id && equal_int_operand a.deadline b.deadline
      | V2_validity_ends_before a, V2_validity_ends_before b ->
          a.context.id = b.context.id && equal_int_operand a.bound b.bound
      | V2_validity_ends_at_or_before a, V2_validity_ends_at_or_before b ->
          a.context.id = b.context.id && equal_int_operand a.bound b.bound
      | V2_value_paid_to_at_least a, V2_value_paid_to_at_least b ->
          a.context.id = b.context.id
          && equal_bytes_operand a.beneficiary b.beneficiary
          && equal_int_operand a.amount b.amount
      | V2_unique_count_at_least a, V2_unique_count_at_least b ->
          a.context.id = b.context.id
          && equal_set_member_values a.set_value.elements b.set_value.elements
          && Option.equal Z.equal a.runtime_bound b.runtime_bound
          && Z.equal a.threshold b.threshold
      | V2_validity_datum_deadline a, V2_validity_datum_deadline b ->
          a.context.id = b.context.id
      | V2_redeemer_message a, V2_redeemer_message b ->
          a.context.id = b.context.id && a.message = b.message
      | V2_redeemer_sha256 a, V2_redeemer_sha256 b ->
          a.context.id = b.context.id && equal_bytes_operand a.digest b.digest
      | V2_authority_spent a, V2_authority_spent b ->
          a.context.id = b.context.id && a.tx_id = b.tx_id && a.index = b.index
      | V2_mints_exactly_one a, V2_mints_exactly_one b ->
          a.context.id = b.context.id
      | V2_output_pays_asset_at_least a, V2_output_pays_asset_at_least b ->
          a.context.id = b.context.id
          && equal_bytes_operand a.party b.party
          && equal_bytes_operand a.symbol b.symbol
          && equal_bytes_operand a.token b.token
          && equal_int_operand a.quantity b.quantity
      | V2_asset_paid_to_at_least a, V2_asset_paid_to_at_least b ->
          a.context.id = b.context.id
          && equal_bytes_operand a.party b.party
          && equal_bytes_operand a.symbol b.symbol
          && equal_bytes_operand a.token b.token
          && equal_int_operand a.bound b.bound
      | V2_output_pays_lovelace_at_least a, V2_output_pays_lovelace_at_least b ->
          a.context.id = b.context.id
          && equal_bytes_operand a.party b.party
          && equal_int_operand a.lovelace b.lovelace
      | V2_mints_asset_at_least a, V2_mints_asset_at_least b ->
          a.context.id = b.context.id
          && equal_bytes_operand a.symbol b.symbol
          && equal_bytes_operand a.token b.token
          && equal_int_operand a.bound b.bound
      | V2_mints_asset_exactly a, V2_mints_asset_exactly b ->
          a.context.id = b.context.id
          && equal_bytes_operand a.symbol b.symbol
          && equal_bytes_operand a.token b.token
          && equal_int_operand a.quantity b.quantity
      | V2_spends_asset_at_least a, V2_spends_asset_at_least b ->
          a.context.id = b.context.id
          && equal_bytes_operand a.symbol b.symbol
          && equal_bytes_operand a.token b.token
          && equal_int_operand a.bound b.bound
      | V2_own_hash_is a, V2_own_hash_is b ->
          a.context.id = b.context.id
          && equal_bytes_operand a.expected b.expected
      | V2_reward_cred_is a, V2_reward_cred_is b ->
          a.context.id = b.context.id
          && equal_bytes_operand a.expected b.expected
      | V2_reward_cred_is_pub_key a, V2_reward_cred_is_pub_key b ->
          a.context.id = b.context.id
      | V2_withdraws_from a, V2_withdraws_from b ->
          a.context.id = b.context.id && equal_bytes_operand a.cred b.cred
      | V2_withdraws_at_least a, V2_withdraws_at_least b ->
          a.context.id = b.context.id
          && equal_bytes_operand a.cred b.cred
          && equal_int_operand a.minimum b.minimum
      | V2_cert_kind_is a, V2_cert_kind_is b ->
          a.context.id = b.context.id && a.kind = b.kind
      | V2_cert_cred_is a, V2_cert_cred_is b ->
          a.context.id = b.context.id
          && equal_bytes_operand a.expected b.expected
      | V2_voter_kind_is a, V2_voter_kind_is b ->
          a.context.id = b.context.id && a.kind = b.kind
      | V2_voter_cred_is a, V2_voter_cred_is b ->
          a.context.id = b.context.id
          && equal_bytes_operand a.expected b.expected
      | V2_proposal_action_is a, V2_proposal_action_is b ->
          a.context.id = b.context.id && a.kind = b.kind
      | V2_proposal_deposit_at_least a, V2_proposal_deposit_at_least b ->
          a.context.id = b.context.id
          && equal_int_operand a.minimum b.minimum
      | _ -> false)
  | V2_case a, V2_case b ->
      equal_expr a.scrutinee b.scrutinee
      && a.action.id = b.action.id
      && List.length a.arms = List.length b.arms
      && List.for_all2
           (fun (a : v2_case_arm) (b : v2_case_arm) ->
             a.constructor.id = b.constructor.id
             && a.constructor.tag = b.constructor.tag
             && String.equal a.constructor.spelling b.constructor.spelling
             && equal_v2_statements a.body b.body)
           a.arms b.arms
      && equal_v2_statements a.default b.default
  | _ -> false

and equal_v2_statements a b =
  List.length a = List.length b && List.for_all2 equal_v2_statement a b
