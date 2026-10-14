type position = {
  offset : int;
  line : int;
  column : int;
}

type span = {
  filename : string;
  start_pos : position;
  end_pos : position;
}

type ident = {
  spelling : string;
  span : span;
}

type scalar_type =
  | Integer
  | Boolean
  | PaymentKeyHash
  | Lovelace
  | PosixTime
  | ScriptContext

(* M-P (gap-closure 2026-10-03): the multiplicative arithmetic operators —
   see the [arith_op] documentation in the .mli. *)
type arith_op = Mul | Div | Mod

type type_ref =
  | Scalar of scalar_type
  | Named of ident

type constructor = {
  label : ident;
  fields : type_ref list;
  span : span;
}

type type_kind =
  | Enum of constructor list
  | Variant of constructor list

type type_decl = {
  name : ident;
  kind : type_kind;
  span : span;
}

type parameter = {
  name : ident;
  typ : type_ref;
  span : span;
}

type declaration = {
  name : ident;
  typ : type_ref;
  mutable_ : bool;
  span : span;
}

type expr =
  | Integer_literal of {
      value : Z.t;
      span : span;
    }
  | Boolean_literal of {
      value : bool;
      span : span;
    }
  | Payment_key_hash_literal of {
      value : string;
      span : span;
    }
  | Lovelace_literal of {
      value : Z.t;
      span : span;
    }
  | Posix_time_literal of {
      value : Z.t;
      span : span;
    }
  | Identifier of ident
  | String_literal of {
      value : string;
      span : span;
    }
  | Datum_field_ref of {
      record : ident;
      field : ident;
      span : span;
    }
  | Context_redeemer of {
      context : ident;
      projection : ident;
      action_type : ident;
      span : span;
    }
  (** R-P (2026-10-03): typed Constr redeemer field reads — dotted
      [Context.Redeemer.] accessors usable as predicate operands.
      [index] is the zero-based field index within the redeemer Constr
      (never the tag). *)
  | Redeemer_int_field of {
      context : ident;
      index : Z.t;
      index_span : span;
      span : span;
    }
  | Redeemer_bytes_field of {
      context : ident;
      index : Z.t;
      index_span : span;
      span : span;
    }
  (** The redeemer Constr tag itself, read as an Integer. *)
  | Redeemer_tag of {
      context : ident;
      span : span;
    }
  (** I-P lane (gap-closure 2026-10-03): the running script's own
      credential payload, read from the transaction context — the spending
      ScriptInfo's TxOutRef resolved against TxInfo inputs, then the
      address credential's script-hash bytes. Dotted [Ctx.OwnHash]; usable
      as a bytes predicate operand. Identity comes from the context only —
      never a literal, never a label hash. *)
  | Own_hash_ref of {
      context : ident;
      span : span;
    }
  (** XR lane (gap-closure 2026-10-03): the rewarding boundary's stake
      credential payload, read from the Rewarding ScriptInfo (Constr 2
      [Credential]) — the credential the reward is paid to (the
      withdrawals view). Dotted [Ctx.RewardCred]; usable as a bytes
      predicate operand on the rewarding route. Identity comes from the
      context only — never a literal. *)
  | Reward_cred_ref of {
      context : ident;
      span : span;
    }
  (** M-P (gap-closure 2026-10-03): infix integer arithmetic — see the
      [expr] documentation in the .mli. *)
  | Arith of {
      op : arith_op;
      lhs : expr;
      rhs : expr;
      span : span;
    }
  (** D-P (2026-10-03): typed output-datum reads usable as predicate
      operands — [Ctx.Tx.OutputDatum(<output>)] selects the output at the
      zero-based [output] index of TxInfo.outputs and reads its inline
      datum. [Tag] reads the datum Constr's tag as an Integer;
      [IntField(n)] / [BytesField(n)] read the zero-based field [n] of the
      datum Constr decoded as an Integer / bytes. A missing (NoDatum) or
      hash-only datum is a policy failure at the read, never a default. *)
  | Output_datum_tag of {
      context : ident;
      output : Z.t;
      output_span : span;
      span : span;
    }
  | Output_datum_int_field of {
      context : ident;
      output : Z.t;
      output_span : span;
      field : Z.t;
      field_span : span;
      span : span;
    }
  | Output_datum_bytes_field of {
      context : ident;
      output : Z.t;
      output_span : span;
      field : Z.t;
      field_span : span;
      span : span;
    }

type requirement =
  | Signed_by of {
      signer : expr;
      span : span;
    }
  | Signer_count_at_least of {
      threshold : expr;
      authorized : expr list;
      span : span;
    }
  | Validity_starts_at_or_after of {
      time : expr;
      span : span;
    }
  | Value_paid_to_at_least of {
      address : expr;
      amount : expr;
      span : span;
    }

type case_arm = {
  label : ident;
  bindings : ident list;
  body : statement list;
  span : span;
}

and statement =
  | Accept of span
  | Require of {
      requirement : requirement;
      span : span;
    }
  | Assign of {
      target : ident;
      value : expr;
      span : span;
    }
  | Block of {
      declarations : declaration list;
      body : statement list;
      span : span;
    }
  | Case of {
      scrutinee : expr;
      arms : case_arm list;
      default : statement list;
      span : span;
    }

type program = {
  name : ident;
  parameters : parameter list;
  types : type_decl list;
  declarations : declaration list;
  body : statement list;
  purpose : Cabol_kernel.Script_context.purpose option;
  span : span;
}

type v2_set_decl = {
  name : ident;
  element : type_ref;
  capacity : Z.t;
  capacity_span : span;
  span : span;
}

(** Additive public initializer shape for installed-library clients.
    [v2_const_decl] keeps [elements]; this type is not a record field. *)
type v2_const_init =
  | Set_members of expr list
  | Scalar_value of expr

type v2_const_decl = {
  name : ident;
  typ : type_ref;
  elements : expr list;
  span : span;
}

type v2_action_decl = {
  name : ident;
  constructors : ident list;
  span : span;
}

type v2_record_field = {
  field_name : ident;
  typ : type_ref;
  span : span;
}

type v2_record_decl = {
  name : ident;
  fields : v2_record_field list;
  span : span;
}

type v2_requirement =
  | V2_signed_by of {
      context : ident;
      tx : ident;
      signer : expr;
      span : span;
    }
  | V2_validity_starts_at_or_after of {
      context : ident;
      validity : ident;
      deadline : expr;
      span : span;
    }
  | V2_validity_starts_after of {
      context : ident;
      validity : ident;
      deadline : expr;
      span : span;
    }
  (* T-P lane (gap-closure 2026-10-03): validity UPPER-bound fences — the
     mirror image of the Starts* family (PAS-16 helper-mapping law). Both
     decode the REAL interval upper bound and fail closed (FALSE) when it
     is infinite: [EndsBefore(b)] demands the effective upper endpoint
     strictly before [b]; [EndsAtOrBefore(b)] demands it at or before [b]. *)
  | V2_validity_ends_before of {
      context : ident;
      validity : ident;
      bound : expr;
      span : span;
    }
  | V2_validity_ends_at_or_before of {
      context : ident;
      validity : ident;
      bound : expr;
      span : span;
    }
  | V2_value_paid_to_at_least of {
      context : ident;
      tx : ident;
      beneficiary : expr;
      amount : expr;
      span : span;
    }
  | V2_unique_count_at_least of {
      context : ident;
      tx : ident;
      signatories : ident;
      (* [None] reads the whole signatory list. [Some n] is the author's cap. *)
      runtime_bound : Z.t option;
      runtime_bound_span : span option;
      set_name : ident;
      threshold : Z.t;
      threshold_span : span;
      span : span;
    }
  | V2_validity_datum_deadline of {
      context : ident;
      validity : ident;
      span : span;
    }
  | V2_redeemer_message of {
      context : ident;
      redeemer : ident;
      message : expr;
      span : span;
    }
  | V2_redeemer_sha256 of {
      context : ident;
      redeemer : ident;
      digest : expr;
      span : span;
    }
  | V2_authority_spent of {
      context : ident;
      tx : ident;
      tx_id : expr;
      index : Z.t;
      index_span : span;
      span : span;
    }
  | V2_mints_exactly_one of {
      context : ident;
      tx : ident;
      span : span;
    }
  (* VP lane (gap-closure 2026-10-03): value/token predicate family.
     Semantics are the register's `>=`-only comparison law (PAS-15(11)):
     every form is a require guard over real Plutus V3 ledger shapes.
     [symbol]/[token] are byte operands (quoted hex / const / Datum field);
     [quantity]/[bound]/[lovelace] are integer operands. *)
  | V2_output_pays_asset_at_least of {
      context : ident;
      tx : ident;
      party : expr;
      symbol : expr;
      token : expr;
      quantity : expr;
      span : span;
    }
  | V2_asset_paid_to_at_least of {
      context : ident;
      tx : ident;
      party : expr;
      symbol : expr;
      token : expr;
      bound : expr;
      span : span;
    }
  | V2_output_pays_lovelace_at_least of {
      context : ident;
      tx : ident;
      party : expr;
      lovelace : expr;
      span : span;
    }
  | V2_mints_asset_at_least of {
      context : ident;
      tx : ident;
      symbol : expr;
      token : expr;
      bound : expr;
      span : span;
    }
  (* R4MV: the exact-quantity mint read — the equality twin of the
     at-least family on the spending surface; a negative quantity is a
     burn. *)
  | V2_mints_asset_exactly of {
      context : ident;
      tx : ident;
      symbol : expr;
      token : expr;
      quantity : expr;
      span : span;
    }
  | V2_spends_asset_at_least of {
      context : ident;
      tx : ident;
      symbol : expr;
      token : expr;
      bound : expr;
      span : span;
    }
  (* I-P lane (gap-closure 2026-10-03): own-credential equality. Bytewise
     equality of the running script's own credential payload (context
     derived) against a declared credential operand — datum field, const,
     or literal (role-token / "is this output at MY script" policies). *)
  | V2_own_hash_is of {
      context : ident;
      expected : expr;
      span : span;
    }

  (* XR lane (gap-closure 2026-10-03): the rewarding boundary.
     [V2_reward_cred_is] is bytewise equality of the Rewarding ScriptInfo's
     stake credential payload against a declared credential operand;
     [V2_reward_cred_is_pub_key] demands the PubKey (stake-key) variant;
     [V2_withdraws_from] demands the tx's withdrawals map carry an entry
     keyed by the credential operand; [V2_withdraws_at_least] demands that
     entry's withdrawn lovelace be at least the bound. *)
  | V2_reward_cred_is of {
      context : ident;
      expected : expr;
      span : span;
    }
  | V2_reward_cred_is_pub_key of { context : ident; span : span }
  | V2_withdraws_from of {
      context : ident;
      tx : ident;
      cred : expr;
      span : span;
    }
  | V2_withdraws_at_least of {
      context : ident;
      tx : ident;
      cred : expr;
      minimum : expr;
      span : span;
    }

  (* XP lane (residual-closure R3 wave 2, 2026-10-08): the governance
     boundaries over the CERTIFYING / VOTING / PROPOSING ScriptInfo.
     [V2_cert_kind_is] / [V2_voter_kind_is] / [V2_proposal_action_is]
     demand the ledger constructor named by the kind identifier (resolved
     against the fixed ledger spelling tables at resolve time; an unknown
     name is a located refusal); [V2_cert_cred_is] / [V2_voter_cred_is]
     are bytewise equality of the head key payload (wrapped Credential or
     raw pool pubkey); [V2_proposal_deposit_at_least] demands the
     proposal deposit be at least the bound. *)
  | V2_cert_kind_is of {
      context : ident;
      kind : ident;
      span : span;
    }
  | V2_cert_cred_is of {
      context : ident;
      expected : expr;
      span : span;
    }
  | V2_voter_kind_is of {
      context : ident;
      kind : ident;
      span : span;
    }
  | V2_voter_cred_is of {
      context : ident;
      expected : expr;
      span : span;
    }
  | V2_proposal_action_is of {
      context : ident;
      kind : ident;
      span : span;
    }
  | V2_proposal_deposit_at_least of {
      context : ident;
      minimum : expr;
      span : span;
    }

type v2_case_arm = {
  label : ident;
  body : v2_statement list;
  span : span;
}

and v2_statement =
  | V2_accept of span
  | V2_require of { requirement : v2_requirement; span : span }
  | V2_case of {
      scrutinee : expr;
      arms : v2_case_arm list;
      default : v2_statement list;
      span : span;
    }
  | V2_call of {
      name : ident;
      span : span;
    }

type v2_function_decl = {
  name : ident;
  body : v2_statement list;
  span : span;
}

type v2_program = {
  name : ident;
  parameters : parameter list;
  purpose : Cabol_kernel.Script_context.purpose option;
  sets : v2_set_decl list;
  constants : v2_const_decl list;
  actions : v2_action_decl list;
  records : v2_record_decl list;
  functions : v2_function_decl list;
  body : v2_statement list;
  span : span;
}

type diagnostic = {
  code : string;
  primary : span;
  message : string;
  related : span option;
}

let make_position ~offset ~line ~column = { offset; line; column }
let make_span ~filename ~start_pos ~end_pos = { filename; start_pos; end_pos }

let span_of_expr = function
  | Integer_literal { span; _ }
  | Boolean_literal { span; _ }
  | Payment_key_hash_literal { span; _ }
  | Lovelace_literal { span; _ }
  | Posix_time_literal { span; _ } -> span
  | String_literal { span; _ } | Datum_field_ref { span; _ } -> span
  | Identifier { span; _ } -> span
  | Context_redeemer { span; _ } -> span
  | Redeemer_int_field { span; _ }
  | Redeemer_bytes_field { span; _ }
  | Redeemer_tag { span; _ } -> span
  | Own_hash_ref { span; _ } -> span
  | Reward_cred_ref { span; _ } -> span
  | Arith { span; _ } -> span
  | Output_datum_tag { span; _ }
  | Output_datum_int_field { span; _ }
  | Output_datum_bytes_field { span; _ } -> span

let span_of_requirement = function
  | Signed_by { span; _ }
  | Signer_count_at_least { span; _ }
  | Validity_starts_at_or_after { span; _ }
  | Value_paid_to_at_least { span; _ } -> span

let span_of_statement = function
  | Accept span -> span
  | Require { span; _ }
  | Assign { span; _ }
  | Block { span; _ }
  | Case { span; _ } -> span

let diagnostic_to_string d =
  let p = d.primary.start_pos in
  let related =
    match d.related with
    | None -> ""
    | Some span ->
        let p = span.start_pos in
        Printf.sprintf " (related %s:%d:%d)" span.filename p.line p.column
  in
  Printf.sprintf "%s: %s:%d:%d: %s%s" d.code d.primary.filename p.line
    p.column d.message related
