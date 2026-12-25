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
  | TBlsG1  (** Opaque BLS12-381 G1 element (never [Data]-encoded). *)
  | TBlsG2  (** Opaque BLS12-381 G2 element (never [Data]-encoded). *)
  | TBlsMlResult  (** Opaque BLS12-381 Miller-loop result. *)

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
  | ReplicateByte
      (** [(count, byte)]: [TInt] × [TInt] → [TBytes]; UPLC
          [replicateByte]: [count] copies of [byte] ([0..255]). *)
  | IndexByte  (** [IndexByte (bs, i)]: [i]-th byte of [bs] as [TInt]. *)
  | BitAnd | BitOr | BitXor
      (** Bitwise ops ([TBytes] result). The result is the longer input's
          length; the shorter is right-padded with the identity ([0xff] for
          [BitAnd], [0x00] for [BitOr]/[BitXor]). Equal-length operands —
          the normal case — are unaffected. *)
  | ShiftBytes  (** [(bs, n)]: bytes-like × int-like → [TBytes]. *)
  | RotateBytes  (** [(bs, n)]: bytes-like × int-like → [TBytes]. *)
  | ReadBit  (** [(bs, i)]: bytes-like × int-like → [TBool]. *)
  | ByteStringToInteger
      (** [(big_endian, bs)]: [TBool] × bytes-like → [TInt]. *)
  | ConstrData
      (** [(tag, fields)]: [TInt] × [TList TOpaqueData] → [TOpaqueData]. *)
  | BlsG1Add  (** [TBlsG1] × [TBlsG1] → [TBlsG1]. *)
  | BlsG1Equal  (** [TBlsG1] × [TBlsG1] → [TBool]. *)
  | BlsG1ScalarMul  (** Int-like × [TBlsG1] → [TBlsG1]. *)
  | BlsG1HashToGroup  (** Bytes-like × bytes-like → [TBlsG1]. *)
  | BlsG2Add  (** [TBlsG2] × [TBlsG2] → [TBlsG2]. *)
  | BlsG2Equal  (** [TBlsG2] × [TBlsG2] → [TBool]. *)
  | BlsG2ScalarMul  (** Int-like × [TBlsG2] → [TBlsG2]. *)
  | BlsG2HashToGroup  (** Bytes-like × bytes-like → [TBlsG2]. *)
  | BlsMillerLoop  (** [TBlsG1] × [TBlsG2] → [TBlsMlResult]. *)
  | BlsMulMlResult  (** [TBlsMlResult] × [TBlsMlResult] → [TBlsMlResult]. *)
  | BlsFinalVerify  (** [TBlsMlResult] × [TBlsMlResult] → [TBool]. *)
  | AppendString  (** String payload (bytes at IR level) concatenation. *)
  | EqualsString  (** String payload equality → [TBool]. *)
  | ChooseUnit  (** [(unit, v)]: [TUnit] × α → α ([chooseUnit]). *)

(** Pure unary operators. *)
type unop =
  | Neg | Not
  | ByteLength
  | ComplementBytes
  | EncodeUtf8  (** String payload → [TBytes] ([encodeUtf8]). *)
  | DecodeUtf8  (** [TBytes] → string payload ([decodeUtf8]). *)
  | MkNilPairData  (** [TUnit] → empty pair-data list ([mkNilPairData]). *)
  | Sha2_256 | Sha3_256 | Blake2b_256 | Blake2b_224 | Keccak_256
  | Ripemd160  (** [TBytes] (20-byte digest); argument bytes-like. *)
  | CountSetBits  (** Population count; bytes-like argument, [TInt]. *)
  | FindFirstSetBit
      (** Index of the lowest set bit (bit 0 = LSB of the last byte),
          [-1] when no bit is set; bytes-like argument, [TInt]. *)
  | EncodeData of ty
  | DecodeData of ty
  | TraceValue of string  (** Trace a label with the operand as its result, then return unit. *)
  | SerialiseData  (** Argument must lower to Plutus [Data]. *)
  | IData  (** [TInt] → [TOpaqueData] ([IData]). *)
  | BData  (** Bytes-like → [TOpaqueData] ([BData]). *)
  | ListData  (** [TList TOpaqueData] → [TOpaqueData] ([ListData]). *)
  | MapData
      (** [TList (TTuple [TOpaqueData; TOpaqueData])] → [TOpaqueData]
          ([MapData] over the pair list). *)
  | UnConstrTag  (** [TOpaqueData] → [TInt] (constr tag). *)
  | UnConstrFields  (** [TOpaqueData] → [TList TOpaqueData]. *)
  | UnIData  (** [TOpaqueData] → [TInt]. *)
  | UnBData  (** [TOpaqueData] → [TBytes]. *)
  | UnListData  (** [TOpaqueData] → [TList TOpaqueData]. *)
  | UnMapData
      (** [TOpaqueData] → [TList (TTuple [TOpaqueData; TOpaqueData])]
          (entry list, reverse map order — see [EMapKeys]). *)
  | BlsG1Neg  (** [TBlsG1] → [TBlsG1]. *)
  | BlsG1Compress  (** [TBlsG1] → [TBytes]. *)
  | BlsG1Uncompress  (** Bytes-like → [TBlsG1]. *)
  | BlsG2Neg  (** [TBlsG2] → [TBlsG2]. *)
  | BlsG2Compress  (** [TBlsG2] → [TBytes]. *)
  | BlsG2Uncompress  (** Bytes-like → [TBlsG2]. *)

(** Pure ternary operators. *)
type ternop =
  | MulDiv  (** [(a * b) div c] with floor division. *)
  | SliceBytes  (** [SliceBytes (start, len, bs)]. *)
  | VerifyEd25519  (** [(key, msg, sig)]. *)
  | VerifyEcdsaSecp256k1  (** [(key, msg, sig)]. *)
  | VerifySchnorrSecp256k1  (** [(key, msg, sig)]. *)
  | IntegerToByteString
      (** [(big_endian, width, value)]: [TBool] × int-like × int-like →
          [TBytes]. *)
  | WriteBits
      (** [(bs, indices, flag)]: bytes-like × [TList TInt] × [TBool] →
          [TBytes]. *)
  | ExpModInteger  (** [(base, exp, m)]: int-like triple → [TInt]. *)

(** Three-tier effect class mirroring [Uplc_ast.effect_class] /
    [Cps_ast.effect_class]. Pure Cardano IR operators are never
    [Impure_io_mem] (foreign primitives enter at the CPS layer via
    [Foreign_ffi]); may-fail operators are [Pure_may_fail]. *)
type effect_class = Pure_total | Pure_may_fail | Impure_io_mem

val effect_of_binop : binop -> effect_class
val effect_of_unop : unop -> effect_class
val effect_of_ternop : ternop -> effect_class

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
    runtime unless the script purpose matches. [SIVoter] is the [Voter] at
    field 0 of a [VotingScript] payload; [SIRewardCred] the staking
    [Credential] at field 0 of a [RewardingScript] payload (both
    [TOpaqueData]); [SICertIndex]/[SIProposalIndex] are the index fields
    ([TInt]) of [CertifyingScript]/[ProposingScript] payloads. *)
type scriptinfo_arg =
  | SICert
  | SIProposal
  | SIVoter  (** Voting only: the [Voter] at field 0, as [TOpaqueData]. *)
  | SISpendingDatum  (** The unmodified Maybe Datum from SpendingScript. *)
  | SIRewardCred
      (** Rewarding only: the staking [Credential] at field 0, as
          [TOpaqueData]. *)
  | SICertIndex  (** Certifying only: the cert index at field 0 ([TInt]). *)
  | SIProposalIndex
      (** Proposing only: the proposal index at field 0 ([TInt]). *)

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
  | TxRedeemers
      (** Elements are [TTuple [TOpaqueData; TOpaqueData]]:
          [(script purpose, redeemer)] in ledger ([PUnMapData]) order —
          index 0 is the ledger-first entry, never the reversed last. *)
  | TxDatums
      (** Elements are [TTuple [THash32; TOpaqueData]]:
          [(datum hash, datum)] in ledger order. *)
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
  | OutDatumHash
      (** [THash32]: the datum hash of an [OutputDatumHash] datum
          ([Constr 1 [hash]]); fails closed on any other datum shape. *)
  | OutValueData
      (** The raw [Value] map as
          [TMap {key = TBytes; value = TMap {key = TBytes; value = TInt}}]:
          iterate with a [UserList] fold for policy/token enumeration. *)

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
  | EScriptContext of span
      (** The original V3 ScriptContext Data, including all three fields. *)
  | EScriptInfo of span
      (** Entire V3 ScriptInfo constructor, including its tag and all fields. *)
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
  | ETxDatumLookup of expr * span
      (** Bytes-like datum hash → [TOption {some_tag = 0; none_tag = 1;
          elem = TOpaqueData}] over [TxInfo] field 10 ([datums]). A hit
          binds the datum [Data]; a miss is [None] (total,
          fail-closed-on-malformed-map). *)
  | ETxRedeemerLookup of expr * span
      (** [TOpaqueData] script-purpose [Data] (e.g. [Constr 2 [cred]] for
          Rewarding) → the same [TOption] shape over [TxInfo] field 9
          ([redeemers]). Unblocks withdraw-zero and delegated-redeemer
          contracts. *)
  | ETxCerts of span  (** [TList TOpaqueData]: [TxInfo] field 5. *)
  | ETxVotes of span
      (** [TMap {key = TOpaqueData; value = TOpaqueData}]: [TxInfo]
          field 12 (voter → governance-action map). *)
  | ETxProposals of span  (** [TList TOpaqueData]: [TxInfo] field 13. *)
  | ETxMintData of span
      (** The raw mint [Value] as
          [TMap {key = TBytes; value = TMap {key = TBytes; value = TInt}}]:
          [TxInfo] field 4. *)
  | ETxInputs of span  (** [TList TOpaqueData]: [TxInfo] field 0. *)
  | ETxRefInputs of span  (** [TList TOpaqueData]: [TxInfo] field 1. *)
  | ETxOutputs of span  (** [TList TOpaqueData]: [TxInfo] field 2. *)
  | ETxWithdrawals of span
      (** [TMap {key = TOpaqueData; value = TInt}]: [TxInfo] field 6. *)
  | ETxSignatories of span
      (** [TList TBytes]: [TxInfo] field 8 (the raw [Data] list of
          [BData] key hashes — the same cell representation the
          [TxSignatories] collection unwraps elementwise). *)
  | ETxRedeemers of span
      (** [TMap {key = TOpaqueData; value = TOpaqueData}]: [TxInfo]
          field 9, in ledger map order. *)
  | ETxDatums of span
      (** [TMap {key = THash32; value = TOpaqueData}]: [TxInfo] field 10,
          in ledger map order. *)
  | EListNil of ty * span  (** Empty list: [TList ty]. *)
  | EListCons of expr * expr * span
      (** [(head, tail)]: [TList elem] where [tail : TList elem]
          (or [TOpaqueData] for [TList TOpaqueData]). *)
  | EListRev of expr * span
      (** [TList t] → [TList t] ([TOpaqueData] → [TList TOpaqueData]):
          tail-recursive reverse. *)
  | EListAt of expr * expr * span
      (** [(xs, idx)] →
          [TOption {some_tag = 0; none_tag = 1; elem}]: total 0-based
          index via [DropList] + list [Case]; [idx < 0] or
          [idx >= len] yields [None]. *)
  | EMapAt of expr * expr * span
      (** [(m, idx)] →
          [TOption {some_tag = 0; none_tag = 1; elem = TTuple [k; v]}]:
          total 0-based index directly on the [PUnMapData] pair list in
          EXACT LEDGER MAP ORDER (never the reversed [EMapEntries]
          order); out of range yields [None]. *)
  | EMatchList of match_list_spec * span
      (** Single list [Case]: [ml_nil] (no binders) or [ml_cons] with
          [ml_head : elem] and [ml_tail : TList elem] bound. Both arms
          have the same type; a [Rep_sop] arm coerces to [Rep_data]
          when the join is [Rep_data]. *)
  | EFoldTree of fold_tree_spec * span
      (** Statically terminating catamorphism over a [Data] rose tree:
          one recursive combinator whose calls occur only on direct
          [Constr] fields ([TfChild]) or elements of a direct
          [List Data] field ([TfChildList]) — strict subterms, so
          divergence is structurally impossible. Unmatched tag or
          wrong arity fails closed at runtime. *)
  | EMapKeys of expr * span
      (** [TMap {key; value}] → [TList key]: the map's keys in reverse
          map order (cons-built, so folds that commute — sums, counts,
          existence — are unaffected; order-sensitive uses must sort). *)
  | EMapEntries of expr * span
      (** [TMap {key; value}] → [TList (TTuple [key; value])]: entries in
          the same reverse map order as [EMapKeys]. *)
  | EWithdrawOf of expr * span
      (** [TInt]: lovelace withdrawn for a staking credential ([TOpaqueData]
          credential [Data]); missing entry = 0. *)
  | EMintQty of expr * expr * span
      (** [TInt]: minted quantity for a [(policy, token)] pair (both
          bytes-like); missing entry = 0. *)
  | EListLen of expr * span
      (** [TInt]: length of a [TList]/[Data] list value. *)
  | EDataKind of expr * span
      (** [TInt]: total Data-kind index of a [TOpaqueData] value
          (0 constr, 1 map, 2 list, 3 int, 4 bytes) — the Plutus
          [chooseData] discrimination, as a value. Lowers to
          [chooseData] with integer branches 0–4. *)
  | EListMem of expr * expr * span
      (** [TBool]: [(elem, list)] membership by [Data] equality. *)
  | EValidTime of span  (** Raw validity interval as [TOpaqueData]. *)
  | EEndpoint of [ `Lower | `Upper ] * span
      (** First or last included millisecond. Reject an infinite endpoint. *)
  | EFence of time_fence * expr * span  (** Deadline: [TPosixTime]/[TInt]. *)
  | ETxOutProj of txout_proj * expr * span
  | EFold of fold_spec * span
  | EFindUnique of find_spec * span
  | EMapLookup of expr * expr * span
      (** [EMapLookup (map, key, _)]: first-match lookup in a [TMap {key;
          value}]. The result is
          [TOption {some_tag = 0; none_tag = 1; elem = value}], so a miss is
          [None] (a total, fail-closed-on-malformed-map lookup). *)
  | EForRange of for_range_spec * span
      (** Bounded index loop: [for acc = init, i = lo .. hi-1 do body]
          with the statically declared iteration limit [for_bound].
          Semantically the accumulator starts at [for_acc_init] and each
          [i] in [[for_lo], [for_hi]) updates it via [for_body] (which
          must have type [for_acc_ty]); an empty range ([hi <= lo])
          yields the initial accumulator. The loop is statically
          terminating: [1 <= for_bound <= max_for_range_bound] is
          enforced by [validate], and at runtime the range width
          ([hi - lo]) must fit in [for_bound] (fail closed otherwise).
          Covers fixed-iteration solvers (Stableswap/Newton CU-045),
          bounded sorts/medians (CU-059) and fixed-depth folds (CU-229).
          Lowers to one shared recursive step combinator (no AST
          duplication of the body). *)
  | EMapFold of map_fold_spec * span
      (** Direct fold over the entries of a [TMap] value (no intermediate
          key/entry list): [map_fold_map] must have type
          [TMap {key; value}]; the accumulator starts at
          [map_fold_acc_init] and each [(key, value)] entry updates it
          via [map_fold_body] (type [map_fold_acc_ty]). Entries are
          visited in forward ledger-map order (head-to-tail left fold
          over the wire [MapData] pair list:
          [f (... (f (f init k1 v1) k2 v2) ...) kn vn]), matching
          [EFold] over a [UserList] of a [TMap] and every producer
          (bounded asset scans, [COUNT-OUTPUT-ASSETS],
          [mint_flattened_leaf], [PERFORM VARYING] over a map,
          [PlutusV3.mapFold]). Statically terminating (a finite
          map walk). Covers DEX pool validators (CU-043, CU-044,
          CU-128) and CIP-113 programmable tokens (CU-160, CU-161). *)
  | EValueQty of expr * expr * expr * span
      (** [EValueQty (value, policy, token, _)]: quantity of
          [(policy, token)] in an arbitrary [Value] map ([value] must
          have the canonical [Value] shape: [TMap {key = bytes-like;
          value = TMap {key = bytes-like; value = int-like}}];
          [policy]/[token] must be bytes-like). Missing entry = 0.
          Generalises [EMintQty] (which reads the fixed [TxInfo] mint
          field) to input/output/parameter values, so conservation
          ([in = out + fee]) and diff checks compose from [Eq]/[Sub]. *)
  | EValueLovelace of expr * span
      (** [EValueLovelace (value, _)]: lovelace (empty policy/token) in
          an arbitrary [Value] map; missing = 0. *)
  | ERequire of expr * span  (** [TBool] → [TUnit]; error when false. *)
  | EHalt of expr * span
      (** Terminate with the operand value. Used by CABOL GOBACK RETURNING.
          The expression has no normal successor, just like EReject. *)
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

and for_range_spec = {
  for_lo : expr;  (** Inclusive lower bound ([TInt]/[TPosixTime]). *)
  for_hi : expr;  (** Exclusive upper bound ([TInt]/[TPosixTime]). *)
  for_bound : int;
      (** Static iteration limit: the range width must fit in it.
          [1 <= for_bound <= max_for_range_bound]. *)
  for_acc_ty : ty;
  for_acc_init : expr;
  for_acc : var;
  for_index : var;  (** Bound to the current [i] ([TInt]). *)
  for_stop : expr option;
      (** Optional boolean checked before each step in the index and
          accumulator scope. True returns the current accumulator. *)
  for_body : expr;  (** Must have type [for_acc_ty]. *)
}

and map_fold_spec = {
  map_fold_map : expr;  (** Must have type [TMap {key; value}]. *)
  map_fold_acc_ty : ty;
  map_fold_acc_init : expr;
  map_fold_acc : var;
  map_fold_key : var;
  map_fold_value : var;
  map_fold_body : expr;  (** Must have type [map_fold_acc_ty]. *)
}

and match_list_spec = {
  ml_list : expr;  (** Must have type [TList elem] (or [TOpaqueData]). *)
  ml_nil : expr;
  ml_head : var;  (** Bound to [elem] in [ml_cons] only. *)
  ml_tail : var;  (** Bound to [TList elem] in [ml_cons] only. *)
  ml_cons : expr;  (** Must have the same type as [ml_nil]. *)
}

and tree_field_spec =
  | TfLeaf of var * ty
      (** Non-recursive field, decoded fail-closed as [ty]. *)
  | TfChild of var
      (** Single recursive child [Data]: evaluated by the
          catamorphism and bound as [ft_result_ty]. *)
  | TfChildList of var
      (** [List Data] field of recursive children: each element is
          evaluated and bound as [TList ft_result_ty] (in field
          order), or fused directly into an immediate [EFold] over
          the variable in [ta_body]. *)

and tree_arm = {
  ta_tag : int;
  ta_arity : arity;
      (** [Exact_arity]: the field list has exactly
          [List.length ta_fields] cells; [Open_arity]: at least. *)
  ta_fields : tree_field_spec list;
  ta_body : expr;  (** Must have type [ft_result_ty]; no recursion
                         binder is in scope. *)
}

and fold_tree_spec = {
  ft_root : expr;  (** Must have type [TOpaqueData]. *)
  ft_result_ty : ty;
  ft_arms : tree_arm list;
      (** Non-empty, distinct [ta_tag]s; unmatched tag or wrong arity
          fails closed at runtime. *)
}

(** Static cap on [for_range_spec.for_bound]: every bounded loop
    declares at most this many iterations (Newton solvers, bounded
    sorts and fixed-depth folds all fit comfortably). *)
val max_for_range_bound : int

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
  (** Owning frontend id, preserved by validation/lowering
      diagnostics; [None] for hand-built IR programs. *)
  language_id : string option;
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
    [EScriptInfoArg SICert]/[SICertIndex] only under [Certifying],
    [SIProposal]/[SIProposalIndex] only under [Proposing], [SIVoter] only
    under [Voting], [SISpendingDatum] only under [Spending],
    [SIRewardCred] only under [Rewarding] (or inside the
    matching dispatch arm); every [EDispatch] arm must name
    the fixed [program.purpose] when one is set), and hygiene: every user
    binder (let/match/fold/find binders, script params, helper names and
    parameters) is rejected with [CIR-E-RESERVED] when it starts with
    [cir_] or [cirjoin_], the prefixes of lowering-internal names.
    [DecodeData]/[ERedeemer]/[EDatum] decoding is shallow: nested fields
    are checked when projected or matched, so unread malformed fields are
    accepted. Only the CABOL paragraph lowering may opt in to direct self-calls.
    Distinct mutually recursive helpers are always refused. *)
val validate : ?allow_self_recursion:bool -> program -> (unit, Diagnostic.t list) result

(** [prog.language_id] when set, else ["cardano-ir"]. Validation and
    lowering diagnostics carry this id so the owning frontend's
    errors are never re-labelled as generic IR errors. *)
val effective_language_id : program -> string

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

(** Canonical multi-asset [Value] shape:
    [TMap (CurrencySymbol, TMap (TokenName, Integer))]. *)
val value_ty : ty

(** Element type of a folded collection. Ledger collections are
    [TOpaqueData] ([TxSignatories]: [TBytes]; [TxWithdrawals]/[TxVotes]/
    [TxRedeemers]/[TxDatums]: key/value [TTuple]). A [UserList] element
    type depends on the list expression and is resolved by
    [typeof_expr] ([TList t] is [t], [TMap] is [TTuple [key; value]]);
    here it is [TOpaqueData]. *)
val collection_elem_ty : collection -> ty

(** Look up a helper by name. *)
val find_fn : program -> var -> fn_decl option

(** Names of helpers called anywhere in [e] (for cycle checks). *)
val calls_in_expr : expr -> var list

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
