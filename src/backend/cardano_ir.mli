(** Wave 1 Phase 1A — shared compositional Plutus V3 middle IR.

    [Cardano_ir] is the language-neutral middle IR that all four sibling
    frontends (PasCard, AdaBasic, CardaLog, Karda) target. It models
    arbitrary user Plutus [Data] schemas (sums-of-products with user tags,
    nested records/variants, [Option]/[List]/[Map], bare primitives),
    compositional pure operators, first-class ledger views with statically
    terminating folds, and six-purpose Plutus V3 dispatch.

    Single lowering path: [Cardano_ir] → [Cps_ast] →
    [Compile.compile_from_cps] under [Backend_input.No_fields]
    (see [Cardano_ir_lower]). *)

(** Source span for every [expr] node (same shape as [Diagnostic.loc] and
    [Cabol_common.Ast.loc]; preserved into Source Map v3). *)
type span = Diagnostic.loc

type var = string

(** Open-world user types. *)
type ty =
  | TUnit
  | TBool
  | TInt
  | TBytes
  | THash28  (** FAM-2 payment/key hash: exactly 28 bytes when strict. *)
  | THash32
      (** FAM-2 32-byte digest ([TxId], datum hash): exactly 32 bytes when
          strict. Script hashes and policy ids are 28 bytes ([THash28]). *)
  | TAssetName  (** At most 32 bytes when strict. *)
  | TPosixTime
  | TOption of { some_tag : int; none_tag : int; elem : ty }
  | TList of ty
  | TMap of { key : ty; value : ty }
  | TTuple of ty list
  | TRecord of {
      name : string;
      constr_tag : int;
      arity : arity;
      fields : (string * ty) list;
    }
  | TVariant of { name : string; arms : variant_arm list }
  | TOpaqueData  (** Arbitrary Plutus [Data] passthrough. *)

and arity =
  | Exact_arity  (** Fail closed unless the field list has exactly [n]. *)
  | Open_arity  (** Fail closed unless the field list has at least [n]. *)

and variant_arm = {
  arm_tag : int;
  arm_name : string;
  arm_fields : (string * ty) list;
}

(** Pure binary operators. *)
type binop =
  | Add | Sub | Mul | Div | Quot | Rem | Mod
  | Eq | Neq | Lt | Lte | Gt | Gte
  | And | Or
  | AppendBytes
  | ConsByte  (** [ConsByte (n, bs)]: prepend byte [n] (0..255) to [bs]. *)
  | IndexByte  (** [IndexByte (bs, i)]: [i]-th byte of [bs] as [TInt]. *)
  | BitAnd | BitOr | BitXor
      (** Bitwise ops ([TBytes] result). The result is the longer input's
          length; the shorter is right-padded with the identity ([0xff] for
          [BitAnd], [0x00] for [BitOr]/[BitXor]). Equal-length operands —
          the normal case — are unaffected. *)

(** Pure unary operators. *)
type unop =
  | Neg | Not
  | ByteLength
  | ComplementBytes
  | Sha2_256 | Sha3_256 | Blake2b_256 | Blake2b_224 | Keccak_256
  | EncodeData of ty
  | DecodeData of ty
  | SerialiseData  (** Argument must lower to Plutus [Data]. *)

(** Pure ternary operators. *)
type ternop =
  | MulDiv  (** [(a * b) div c] with floor division. *)
  | SliceBytes  (** [SliceBytes (start, len, bs)]. *)
  | VerifyEd25519  (** [(key, msg, sig)]. *)
  | VerifyEcdsaSecp256k1  (** [(key, msg, sig)]. *)
  | VerifySchnorrSecp256k1  (** [(key, msg, sig)]. *)

(** Validity-range fences with exact Plutus V3 integral [IntervalBound]
    semantics. Plutus V3 time is integral, so each finite bound is first
    normalised to its closed form: [lo = L] (closed) or [L + 1] (open),
    [hi = U] (closed) or [U - 1] (open). The fence then compares the
    deadline [d] against [lo]/[hi]. A fence over an infinite bound on the
    constrained side is [false]; a non-0/1 closure flag is a hard error. *)
type time_fence =
  | StartsAtOrAfter  (** The range starts at or after [d]: [d <= lo]. *)
  | StartsAfter  (** The range starts strictly after [d]: [d < lo]. *)
  | EndsBefore  (** The range ends strictly before [d]: [hi < d]. *)
  | EndsAtOrBefore  (** The range ends at or before [d]: [hi <= d]. *)

(** A purpose-gated ScriptInfo field projection.

    [SICert] is the [TxCert] at field 1 of a [CertifyingScript] payload;
    [SIProposal] is the [ProposalProcedure] at field 1 of a
    [ProposingScript] payload. Both are [TOpaqueData] and fail closed at
    runtime unless the script purpose matches. *)
type scriptinfo_arg =
  | SICert
  | SIProposal

(** Ledger collections for statically terminating folds. *)
type collection =
  | TxInputs
  | TxRefInputs
  | TxOutputs
  | TxSignatories
  | TxMintFlattened
      (** Flattened [(policy, token, qty)] triples, built per policy in
          reverse ledger order ([fold_index] counts that order). *)
  | TxWithdrawals
      (** Elements are [TTuple [TOpaqueData; TInt]]: [(credential,
          lovelace)]. *)
  | TxCerts
  | TxVotes
      (** Elements are [TTuple [TOpaqueData; TMap _]]: [(voter, votes)]. *)
  | TxProposals
  | UserList of expr
      (** Must have type [TList t] (each head cell is decoded fail-closed as
          [t]), [TMap {key; value}] (elements are [TTuple [key; value]]
          pairs) or [TOpaqueData] (raw list of [Data] cells). *)

(** TxOut projections (argument must be a [TxOut] [Data] value). *)
and txout_proj =
  | OutPaymentPkh  (** [TBytes]; fails closed on script credentials. *)
  | OutScriptHash  (** [THash28]; fails closed on key credentials. *)
  | OutPaysPkh of expr
      (** [TBool]: payment credential is a key credential whose hash equals
          the bytes-like argument. A script credential is [false] (never an
          error), so it is safe in a fold/find predicate over mixed outputs;
          a malformed address still fails closed. *)
  | OutPaysScript of expr
      (** [TBool]: as [OutPaysPkh] for script credentials. *)
  | OutAddressData  (** [TOpaqueData]: the whole address. *)
  | OutLovelace  (** [TInt]: ADA (empty policy/token), missing = 0. *)
  | OutAsset of { policy : expr; token : expr }
      (** [TInt]: nested Map lookup, missing = 0. Both must be
          bytes-like ([TBytes]/[THash28]/[THash32]/[TAssetName]). *)
  | OutInlineDatum  (** [TOpaqueData]: fails closed unless inline datum. *)
  | OutHasInlineDatum  (** [TBool]. *)

and dispatch_arm = {
  dispatch_purpose : Cabol_kernel.Script_context.purpose;
  dispatch_body : expr;
}

(** [TxInInfo] projections (argument must be a [TxInInfo] [Data] value,
    e.g. a [TxInputs]/[TxRefInputs] fold element).

    [InOutRef] is the [TxOutRef] as [Data]; [InOutRefTxId] its transaction
    id ([THash32]); [InOutRefIdx] its output index ([TInt]); [InOutput]
    the resolved [TxOut] as [Data]. [InTxOut p] applies the [txout_proj]
    [p] to the resolved output, so every [TxOut] convenience (payment
    key hash, script hash, lovelace, asset quantity, inline datum, …) is
    available on inputs without rebinding. *)
and txin_proj =
  | InOutRef
  | InOutRefTxId
  | InOutRefIdx
  | InOutput
  | InTxOut of txout_proj

and expr =
  | EInt of Z.t * span
  | EBytes of bytes * span
  | EBool of bool * span
  | EUnit of span
  | EVar of var * span
  | ELet of var * ty * expr * expr * span
  | ECall of var * expr list * span
  | EUnop of unop * expr * span
  | EBinop of binop * expr * expr * span
  | ETernop of ternop * expr * expr * expr * span
  | EIf of expr * expr * expr * span
  | EDispatch of dispatch_arm list * span
      (** Multi-purpose [ScriptInfo] dispatch: at runtime the [ScriptInfo]
          Constr tag selects the matching arm (binding that purpose's
          fields: [TxOutRef]/datum/subject on [Spending], the policy,
          credential, cert index, voter or proposal index subject on the
          others); an unmatched tag fails closed. Purpose-specific
          expressions are legal inside the matching arm. At least one arm
          is required and purposes must not repeat. Under a fixed
          [program.purpose] every arm must name that purpose. *)
  | EMakeRecord of ty * expr list * span
      (** [ty] must be [TRecord]; fields in declaration order. *)
  | EProject of expr * int * span  (** 0-based field index. *)
  | EMakeVariant of ty * int * expr list * span
      (** [ty] must be [TVariant], [int] the arm tag. *)
  | EMatchVariant of expr * match_arm list * span
      (** Scrutinised arms; every arm of the [TVariant] appears exactly once. *)
  | EOwnTxOutRef of span  (** Spending only. *)
  | EOwnScriptHash of span  (** Spending only ([THash28]). *)
  | EDatum of ty * span  (** Spending only: decoded Spending datum. *)
  | ERedeemer of ty * span  (** Decoded redeemer. *)
  | EScriptSubject of span
      (** Purpose payload subject as [Data] (e.g. Minting policy,
          Spending out-ref). *)
  | EScriptInfoArg of scriptinfo_arg * span
      (** Purpose-gated [ScriptInfo] field-1 projection as [Data]
          ([SICert]/[SIProposal]). *)
  | ETxInProj of txin_proj * expr * span
      (** [TxInInfo] projection over a [TxInInfo] [Data] value. *)
  | ETxFee of span  (** [TInt]: the [TxInfo] fee (lovelace). *)
  | ETxId of span  (** [THash32]: the [TxInfo] transaction id. *)
  | EWithdrawOf of expr * span
      (** [TInt]: lovelace withdrawn for a staking credential ([TOpaqueData]
          credential [Data]); missing entry = 0. *)
  | EMintQty of expr * expr * span
      (** [TInt]: minted quantity for a [(policy, token)] pair (both
          bytes-like); missing entry = 0. *)
  | EListLen of expr * span
      (** [TInt]: length of a [TList]/[Data] list value. *)
  | EListMem of expr * expr * span
      (** [TBool]: [(elem, list)] membership by [Data] equality. *)
  | EValidTime of span  (** Raw validity interval as [TOpaqueData]. *)
  | EFence of time_fence * expr * span  (** Deadline: [TPosixTime]/[TInt]. *)
  | ETxOutProj of txout_proj * expr * span
  | EFold of fold_spec * span
  | EFindUnique of find_spec * span
  | EMapLookup of expr * expr * span
      (** [EMapLookup (map, key, _)]: first-match lookup in a [TMap {key;
          value}]. The result is
          [TOption {some_tag = 0; none_tag = 1; elem = value}], so a miss is
          [None] (a total, fail-closed-on-malformed-map lookup). *)
  | ERequire of expr * span  (** [TBool] → [TUnit]; error when false. *)
  | EReject of ty * string * span

and match_arm = {
  arm_tag : int;
  binders : (var * ty) list;
  arm_body : expr;
}

and fold_spec = {
  fold_coll : collection;
  fold_acc_ty : ty;
  fold_acc_init : expr;
  fold_acc : var;
  fold_elem : var;
  fold_index : var;  (** 0-based; preserves UTXO multiplicity. *)
  fold_pred : expr option;  (** Optional [TBool] filter. *)
  fold_body : expr;  (** Must have type [fold_acc_ty]. *)
}

and find_spec = {
  find_coll : collection;
  find_elem : var;
  find_index : var;
  find_pred : expr;  (** [TBool] over the bound element/index. *)
  find_ty : ty;  (** Result type of [find_body]. *)
  find_body : expr;
}

(** Pure helper function declaration. Recursive and mutually recursive
    helpers are rejected ([CIR-E-CYCLE]). *)
type fn_decl = {
  fn_name : var;
  fn_params : (var * ty) list;
  fn_return : ty;
  fn_body : expr;
  fn_span : span;
}

(** FAM-2 byte-length policy for [THash28]/[THash32]/[TAssetName] decodes. *)
type check_policy =
  | Strict_lengths  (** Assert exact/upper byte lengths, fail closed. *)
  | Lenient_lengths  (** Skip byte-length assertions. *)

type program = {
  prog_name : string;
  purpose : Cabol_kernel.Script_context.purpose option;
  script_params : (string * ty) list;
  (** Typed [SUB-PARAM-1] script parameters. Each name is a leading CPS
      binder ([Apply_params]-compatible leading lambda) carrying raw
      [Data]; the lowering decodes it once in the preamble as its type
      under [check_policy] and binds the name (typed) in the helper and
      body environments. *)
  check_policy : check_policy;
  source_path : string;
  fns : fn_decl list;
  body : expr;  (** Must have type [TUnit]. *)
}

(** Validate a program: acyclic helper call graph, type agreement (script
    params are in scope in helpers and the body), purpose legality
    ([EOwnTxOutRef]/[EOwnScriptHash]/[EDatum] only under [Spending] or
    inside the [Spending] arm of an [EDispatch];
    [EScriptInfoArg SICert]/[SIProposal] only under [Certifying]/[Proposing]
    or inside the matching dispatch arm; every [EDispatch] arm must name
    the fixed [program.purpose] when one is set), and hygiene: every user
    binder (let/match/fold/find binders, script params, helper names and
    parameters) is rejected with [CIR-E-RESERVED] when it starts with
    [cir_] or [cirjoin_], the prefixes of lowering-internal names.
    [DecodeData]/[ERedeemer]/[EDatum] decoding is shallow: nested fields
    are checked when projected or matched, so unread malformed fields are
    accepted. *)
val validate : program -> (unit, Diagnostic.t list) result

(** R1/R2 unconditional-accept warning ([None] when inapplicable). Surfaced
    by [compile] even though [validate] only reports errors. *)
val unconditional_accept_warning : program -> Diagnostic.t option

(** Sub-expressions carried by a [txout_proj] (payload hashes). *)
val txout_payloads : txout_proj -> expr list

(** Structural type equality. *)
val equal_ty : ty -> ty -> bool

(** True for [TBytes]/[THash28]/[THash32]/[TAssetName]. *)
val is_bytes_like : ty -> bool

(** True for [TInt]/[TPosixTime]. *)
val is_int_like : ty -> bool

(** True for [Data]-represented types
    ([TOption]/[TList]/[TMap]/[TTuple]/[TRecord]/[TVariant]/[TOpaqueData]). *)
val is_data_ty : ty -> bool

(** Element type of a folded collection. Ledger collections are
    [TOpaqueData] ([TxSignatories]: [TBytes]; [TxWithdrawals]/[TxVotes]:
    key/value [TTuple]). A [UserList] element type depends on the list
    expression and is resolved by [typeof_expr] ([TList t] is [t], [TMap]
    is [TTuple [key; value]]); here it is [TOpaqueData]. *)
val collection_elem_ty : collection -> ty

(** Look up a helper by name. *)
val find_fn : program -> var -> fn_decl option

(** Type of an expression under an environment ([Error] on first mismatch).
    The lowering pass uses this so both paths share one type assignment. *)
val typeof_expr :
  program ->
  (var * ty) list ->
  expr ->
  (ty, Diagnostic.t) result

(** Span carried by an expression node. *)
val span_of_expr : expr -> span

(** True when the body unconditionally accepts: [EUnit]/[EBool true],
    [ERequire] of a trivially true condition, [EIf] with trivial branches,
    and [ELet] whose bound is pure (atom) or trivially true and whose body
    is trivially true. *)
val is_trivially_true : expr -> bool

(** Single lowering path: [Cardano_ir] → [Cps_ast] →
    [Compile.compile_from_cps] under [Backend_input.No_fields].

    OCaml forbids cyclic compilation units, so the lowering and the
    end-to-end entry point live in [Cardano_ir_lower] (which depends on
    this module): callers use [Cardano_ir_lower.compile] and
    [Cardano_ir_lower.lower_program]. This module owns the IR, the
    validator ([validate]), and the shared type queries the lowering
    uses ([typeof_expr], [equal_ty], [collection_elem_ty]). *)
