(** Wave 1 Phase 1A — shared compositional Plutus V3 middle IR. *)

type span = Diagnostic.loc
type var = string

type ty =
  | TUnit
  | TBool
  | TInt
  | TBytes
  | THash28
  | THash32
  | TAssetName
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
  | TOpaqueData
  | TBlsG1
  | TBlsG2
  | TBlsMlResult

and arity = Exact_arity | Open_arity

and variant_arm = {
  arm_tag : int;
  arm_name : string;
  arm_fields : (string * ty) list;
}

type binop =
  | Add | Sub | Mul | Div | Quot | Rem | Mod
  | Eq | Neq | Lt | Lte | Gt | Gte
  | And | Or
  | AppendBytes | ConsByte | ReplicateByte | IndexByte | BitAnd | BitOr | BitXor
  | ShiftBytes | RotateBytes | ReadBit | ByteStringToInteger | ConstrData
  | BlsG1Add | BlsG1Equal | BlsG1ScalarMul | BlsG1HashToGroup
  | BlsG2Add | BlsG2Equal | BlsG2ScalarMul | BlsG2HashToGroup
  | BlsMillerLoop | BlsMulMlResult | BlsFinalVerify
  | AppendString | EqualsString | ChooseUnit

type unop =
  | Neg | Not
  | ByteLength
  | ComplementBytes
  | EncodeUtf8 | DecodeUtf8 | MkNilPairData
  | Sha2_256 | Sha3_256 | Blake2b_256 | Blake2b_224 | Keccak_256
  | Ripemd160 | CountSetBits | FindFirstSetBit
  | EncodeData of ty
  | DecodeData of ty
  | TraceValue of string  (** Trace a label with the operand as its result, then return unit. *)
  | SerialiseData
  | IData | BData | ListData | MapData
  | UnConstrTag | UnConstrFields | UnIData | UnBData | UnListData | UnMapData
  | BlsG1Neg | BlsG1Compress | BlsG1Uncompress
  | BlsG2Neg | BlsG2Compress | BlsG2Uncompress

type ternop =
  | MulDiv | SliceBytes | VerifyEd25519 | VerifyEcdsaSecp256k1
  | VerifySchnorrSecp256k1
  | IntegerToByteString | WriteBits | ExpModInteger

type effect_class = Pure_total | Pure_may_fail | Impure_io_mem

let effect_of_binop = function
  | Div | Quot | Rem | Mod | ConsByte | ReplicateByte | IndexByte | ReadBit
  | BlsG1HashToGroup | BlsG2HashToGroup ->
      Pure_may_fail
  | _ -> Pure_total

let effect_of_unop = function
  | DecodeUtf8 | UnConstrTag | UnConstrFields | UnIData | UnBData
  | UnListData | UnMapData | BlsG1Uncompress | BlsG2Uncompress
  | DecodeData _ ->
      Pure_may_fail
  | _ -> Pure_total

let effect_of_ternop = function
  | MulDiv | IntegerToByteString | WriteBits | ExpModInteger -> Pure_may_fail
  | _ -> Pure_total

type scriptinfo_arg =
  | SICert
  | SIProposal
  | SIVoter
  | SISpendingDatum  (** The unmodified Maybe Datum from SpendingScript. *)
  | SIRewardCred
  | SICertIndex
  | SIProposalIndex

type time_fence =
  | StartsAtOrAfter | StartsAfter | EndsBefore | EndsAtOrBefore

type collection =
  | TxInputs | TxRefInputs | TxOutputs | TxSignatories | TxMintFlattened
  | TxWithdrawals | TxCerts | TxVotes | TxProposals
  | TxRedeemers | TxDatums
  | UserList of expr

and txout_proj =
  | OutPaymentPkh | OutScriptHash
  | OutPaysPkh of expr | OutPaysScript of expr
  | OutAddressData | OutLovelace
  | OutAsset of { policy : expr; token : expr }
  | OutInlineDatum | OutHasInlineDatum
  | OutDatumHash
  | OutValueData

and txin_proj =
  | InOutRef
  | InOutRefTxId
  | InOutRefIdx
  | InOutput
  | InTxOut of txout_proj

and dispatch_arm = {
  dispatch_purpose : Cabol_kernel.Script_context.purpose;
  dispatch_body : expr;
}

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
  | EMakeRecord of ty * expr list * span
  | EProject of expr * int * span
  | EMakeVariant of ty * int * expr list * span
  | EMatchVariant of expr * match_arm list * span
  | EOwnTxOutRef of span
  | EOwnScriptHash of span
  | EDatum of ty * span
  | ERedeemer of ty * span
  | EScriptContext of span
      (** The original V3 ScriptContext Data, including all three fields. *)
  | EScriptInfo of span
  | EScriptSubject of span
  | EScriptInfoArg of scriptinfo_arg * span
  | ETxInProj of txin_proj * expr * span
  | ETxFee of span
  | ETxId of span
  | ETxDatumLookup of expr * span
  | ETxRedeemerLookup of expr * span
  | ETxCerts of span
  | ETxVotes of span
  | ETxProposals of span
  | ETxMintData of span
  | ETxInputs of span
  | ETxRefInputs of span
  | ETxOutputs of span
  | ETxWithdrawals of span
  | ETxSignatories of span
  | ETxRedeemers of span
  | ETxDatums of span
  | EListNil of ty * span
  | EListCons of expr * expr * span
  | EListRev of expr * span
  | EListAt of expr * expr * span
  | EMapAt of expr * expr * span
  | EMatchList of match_list_spec * span
  | EFoldTree of fold_tree_spec * span
  | EMapKeys of expr * span
  | EMapEntries of expr * span
  | EWithdrawOf of expr * span
  | EMintQty of expr * expr * span
  | EListLen of expr * span
  | EDataKind of expr * span
  | EListMem of expr * expr * span
  | EValidTime of span
  | EEndpoint of [ `Lower | `Upper ] * span
      (** First or last included millisecond. Reject an infinite endpoint. *)
  | EFence of time_fence * expr * span
  | ETxOutProj of txout_proj * expr * span
  | EFold of fold_spec * span
  | EFindUnique of find_spec * span
  | EMapLookup of expr * expr * span
  | EForRange of for_range_spec * span
  | EMapFold of map_fold_spec * span
  | EValueQty of expr * expr * expr * span
  | EValueLovelace of expr * span
  | ERequire of expr * span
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
  fold_index : var;
  fold_pred : expr option;
  fold_body : expr;
}

and find_spec = {
  find_coll : collection;
  find_elem : var;
  find_index : var;
  find_pred : expr;
  find_ty : ty;
  find_body : expr;
}

and for_range_spec = {
  for_lo : expr;
  for_hi : expr;
  for_bound : int;
  for_acc_ty : ty;
  for_acc_init : expr;
  for_acc : var;
  for_index : var;
  for_stop : expr option;
      (** Optional boolean checked before each step in the index and
          accumulator scope. True returns the current accumulator. *)
  for_body : expr;
}

and map_fold_spec = {
  map_fold_map : expr;
  map_fold_acc_ty : ty;
  map_fold_acc_init : expr;
  map_fold_acc : var;
  map_fold_key : var;
  map_fold_value : var;
  map_fold_body : expr;
}

and match_list_spec = {
  ml_list : expr;
  ml_nil : expr;
  ml_head : var;
  ml_tail : var;
  ml_cons : expr;
}

and tree_field_spec =
  | TfLeaf of var * ty
  | TfChild of var
  | TfChildList of var

and tree_arm = {
  ta_tag : int;
  ta_arity : arity;
  ta_fields : tree_field_spec list;
  ta_body : expr;
}

and fold_tree_spec = {
  ft_root : expr;
  ft_result_ty : ty;
  ft_arms : tree_arm list;
}

let max_for_range_bound = 4096

type fn_decl = {
  fn_name : var;
  fn_params : (var * ty) list;
  fn_return : ty;
  fn_body : expr;
  fn_span : span;
}

type check_policy = Strict_lengths | Lenient_lengths

type program = {
  prog_name : string;
  (** Owning frontend id (["pascard"], ["cabol"], ...), preserved by
      validation/lowering diagnostics instead of being overwritten
      with ["cardano-ir"]. [None] for hand-built IR programs. *)
  language_id : string option;
  purpose : Cabol_kernel.Script_context.purpose option;
  script_params : (string * ty) list;
  check_policy : check_policy;
  source_path : string;
  fns : fn_decl list;
  body : expr;
}

module D = Diagnostic

(** The frontend id diagnostics for [prog] carry: the preserved
    [prog.language_id], falling back to ["cardano-ir"] for hand-built
    IR programs that name no frontend. *)
let effective_language_id (prog : program) =
  Option.value prog.language_id ~default:"cardano-ir"

let err ?(language_id = "cardano-ir") code message primary =
  D.error ~code ~message ~primary ~origin:D.Lowering
    ~language_id ()

let rec equal_ty a b =
  match (a, b) with
  | TUnit, TUnit | TBool, TBool | TInt, TInt | TBytes, TBytes
  | THash28, THash28 | THash32, THash32 | TAssetName, TAssetName
  | TPosixTime, TPosixTime | TOpaqueData, TOpaqueData
  | TBlsG1, TBlsG1 | TBlsG2, TBlsG2 | TBlsMlResult, TBlsMlResult ->
      true
  | TOption x, TOption y ->
      x.some_tag = y.some_tag && x.none_tag = y.none_tag
      && equal_ty x.elem y.elem
  | TList x, TList y -> equal_ty x y
  | TMap x, TMap y -> equal_ty x.key y.key && equal_ty x.value y.value
  | TTuple xs, TTuple ys ->
      List.length xs = List.length ys && List.for_all2 equal_ty xs ys
  | TRecord x, TRecord y ->
      x.constr_tag = y.constr_tag
      && List.length x.fields = List.length y.fields
      && List.for_all2
           (fun (n1, t1) (n2, t2) -> n1 = n2 && equal_ty t1 t2)
           x.fields y.fields
  | TVariant x, TVariant y ->
      List.length x.arms = List.length y.arms
      && List.for_all2
           (fun (a1 : variant_arm) (a2 : variant_arm) ->
             a1.arm_tag = a2.arm_tag && a1.arm_name = a2.arm_name
             && List.length a1.arm_fields = List.length a2.arm_fields
             && List.for_all2
                  (fun (n1, t1) (n2, t2) -> n1 = n2 && equal_ty t1 t2)
                  a1.arm_fields a2.arm_fields)
           x.arms y.arms
  | _ -> false

let is_bytes_like = function
  | TBytes | THash28 | THash32 | TAssetName -> true
  | _ -> false

let is_int_like = function
  | TInt | TPosixTime -> true
  | _ -> false

let is_data_ty = function
  | TOption _ | TList _ | TMap _ | TTuple _ | TRecord _ | TVariant _
  | TOpaqueData ->
      true
  | _ -> false

(** Canonical multi-asset [Value] shape:
    [TMap (CurrencySymbol, TMap (TokenName, Integer))]. *)
let value_ty =
  TMap
    {
      key = TBytes;
      value = TMap { key = TBytes; value = TInt };
    }

let collection_elem_ty = function
  | TxInputs | TxRefInputs | TxOutputs | TxCerts | TxProposals -> TOpaqueData
  | TxWithdrawals -> TTuple [ TOpaqueData; TInt ]
  | TxVotes ->
      TTuple [ TOpaqueData; TMap { key = TOpaqueData; value = TOpaqueData } ]
  | TxRedeemers -> TTuple [ TOpaqueData; TOpaqueData ]
  | TxDatums -> TTuple [ THash32; TOpaqueData ]
  | TxSignatories -> TBytes
  | TxMintFlattened -> TOpaqueData
  | UserList _ -> TOpaqueData

let find_fn prog name = List.find_opt (fun f -> f.fn_name = name) prog.fns

let span_of_expr = function
  | EInt (_, s) | EBytes (_, s) | EBool (_, s) | EUnit s | EVar (_, s)
  | ELet (_, _, _, _, s) | ECall (_, _, s) | EHalt (_, s) | EUnop (_, _, s)
  | EBinop (_, _, _, s) | ETernop (_, _, _, _, s) | EIf (_, _, _, s)
  | EMakeRecord (_, _, s) | EProject (_, _, s) | EMakeVariant (_, _, _, s)
  | EOwnTxOutRef s | EOwnScriptHash s | EDatum (_, s) | ERedeemer (_, s)
  | EScriptContext s | EScriptInfo s | EScriptSubject s | EScriptInfoArg (_, s) | ETxFee s | ETxId s
  | ETxDatumLookup (_, s) | ETxRedeemerLookup (_, s) | ETxCerts s
  | ETxVotes s | ETxProposals s | ETxMintData s | ETxInputs s
  | ETxRefInputs s | ETxOutputs s | ETxWithdrawals s | ETxSignatories s
  | ETxRedeemers s | ETxDatums s | EListNil (_, s) | EListCons (_, _, s)
  | EListRev (_, s) | EListAt (_, _, s) | EMapAt (_, _, s)
  | EMatchList (_, s) | EFoldTree (_, s) | EMapKeys (_, s)
  | EMapEntries (_, s) | EValidTime s | EEndpoint (_, s) | EFence (_, _, s)
  | ETxOutProj (_, _, s) | ETxInProj (_, _, s) | EWithdrawOf (_, s)
  | EMintQty (_, _, s) | EListLen (_, s) | EDataKind (_, s) | EListMem (_, _, s)
  | EFold (_, s) | EFindUnique (_, s) | EMapLookup (_, _, s)
  | EForRange (_, s) | EMapFold (_, s) | EValueQty (_, _, _, s)
  | EValueLovelace (_, s) | ERequire (_, s) | EReject (_, _, s) ->
      s
  | EMatchVariant (_, _, s) | EDispatch (_, s) -> s

let rec is_trivially_true = function
  | EBool (true, _) | EUnit _ -> true
  | ELet (_, _, b, body, _) ->
      (is_pure_atom b || is_trivially_true b) && is_trivially_true body
  | ERequire (e, _) -> is_trivially_true e
  | EIf (_, t, f, _) -> is_trivially_true t && is_trivially_true f
  | EDispatch (arms, _) ->
      arms <> [] && List.for_all (fun a -> is_trivially_true a.dispatch_body) arms
  | _ -> false

(** Atoms that can neither fail nor depend on the transaction. *)
and is_pure_atom = function
  | EInt _ | EBytes _ | EBool _ | EUnit _ | EVar _ -> true
  | _ -> false

(* ------------------------------------------------------------------ *)
(* Type checker                                                       *)
(* ------------------------------------------------------------------ *)

type cx = {
  prog : program;
  env : (var * ty) list;
  errors : D.t list ref;
}

let error cx code message sp =
  cx.errors :=
    err ~language_id:(effective_language_id cx.prog) code message sp
    :: !(cx.errors)

(** Types that compare freely: equal, both [Data]-represented, both
    bytes-like or both int-like. *)
let eq_compatible ta tb =
  equal_ty ta tb
  || (is_data_ty ta && is_data_ty tb)
  || (is_bytes_like ta && is_bytes_like tb)
  || (is_int_like ta && is_int_like tb)

let is_bls_ty = function
  | TBlsG1 | TBlsG2 | TBlsMlResult -> true
  | _ -> false

let rec typeof_expr prog env e =
  let cx = { prog; env; errors = ref [] } in
  let t = infer cx e in
  match List.rev !(cx.errors) with
  | [] -> Ok t
  | d :: _ -> Error d

and infer cx e =
  match e with
  | EInt _ -> TInt
  | EBytes _ -> TBytes
  | EBool _ -> TBool
  | EUnit _ -> TUnit
  | EVar (x, sp) -> (
      match List.assoc_opt x cx.env with
      | Some t -> t
      | None ->
          error cx "CIR-E-UNBOUND" ("unbound variable '" ^ x ^ "'") sp;
          TOpaqueData)
  | ELet (x, ty, bound, body, sp) ->
      let tb = infer cx bound in
      if not (equal_ty tb ty) then
        error cx "CIR-E-TYPE"
          ("let '" ^ x ^ "' declares a different type than its bound") sp;
      infer { cx with env = (x, ty) :: cx.env } body
  | ECall (f, args, sp) -> (
      match find_fn cx.prog f with
      | None ->
          error cx "CIR-E-UNBOUND" ("call to unknown helper '" ^ f ^ "'") sp;
          List.iter (fun a -> ignore (infer cx a)) args;
          TOpaqueData
      | Some decl ->
          if List.length args <> List.length decl.fn_params then (
            error cx "CIR-E-ARITY"
              ("helper '" ^ f ^ "' arity mismatch") sp;
            List.iter (fun a -> ignore (infer cx a)) args)
          else
            List.iter2
              (fun (p, pt) a ->
                let at = infer cx a in
                if not (equal_ty at pt) then
                  error cx "CIR-E-TYPE"
                    ("helper '" ^ f ^ "' parameter '" ^ p
                   ^ "' type mismatch")
                    (span_of_expr a))
              decl.fn_params args;
          decl.fn_return)
  | EHalt (a, _) -> ignore (infer cx a); TUnit
  | EUnop (op, a, sp) -> infer_unop cx op a sp
  | EBinop (op, a, b, sp) -> infer_binop cx op a b sp
  | ETernop (op, a, b, c, sp) -> infer_ternop cx op a b c sp
  | EIf (c, t, f, sp) ->
      let tc = infer cx c in
      if not (equal_ty tc TBool) then
        error cx "CIR-E-TYPE" "if condition must be TBool" (span_of_expr c);
      let tt = infer cx t in
      let tf = infer cx f in
      if not (equal_ty tt tf) then
        error cx "CIR-E-TYPE" "if branches disagree" sp;
      tt
  | EMakeRecord (ty, fields, sp) -> (
      match ty with
      | TRecord r ->
          if List.length fields <> List.length r.fields then (
            error cx "CIR-E-ARITY" ("record '" ^ r.name ^ "' arity mismatch") sp;
            List.iter (fun fe -> ignore (infer cx fe)) fields)
          else
            List.iter2
              (fun (n, ft) fe ->
                let at = infer cx fe in
                if not (equal_ty at ft) then
                  error cx "CIR-E-TYPE"
                    ("record '" ^ r.name ^ "' field '" ^ n ^ "' type mismatch")
                    (span_of_expr fe))
              r.fields fields;
          ty
      | _ ->
          error cx "CIR-E-TYPE" "EMakeRecord needs a TRecord type" sp;
          TOpaqueData)
  | EProject (e, i, sp) -> (
      match infer cx e with
      | TRecord r -> (
          match List.nth_opt r.fields i with
          | Some (_, ft) -> ft
          | None ->
              error cx "CIR-E-PROJECT" "record field index out of range" sp;
              TOpaqueData)
      | TTuple ts -> (
          match List.nth_opt ts i with
          | Some t -> t
          | None ->
              error cx "CIR-E-PROJECT" "tuple index out of range" sp;
              TOpaqueData)
      | _ ->
          error cx "CIR-E-TYPE" "EProject needs a record or tuple" sp;
          TOpaqueData)
  | EMakeVariant (ty, tag, args, sp) -> (
      match ty with
      | TVariant v -> (
          match List.find_opt (fun (a : variant_arm) -> a.arm_tag = tag) v.arms with
          | None ->
              error cx "CIR-E-TAG" "unknown variant arm tag" sp;
              TOpaqueData
          | Some arm ->
              if List.length args <> List.length arm.arm_fields then (
                error cx "CIR-E-ARITY"
                  ("variant arm '" ^ arm.arm_name ^ "' arity mismatch") sp;
                List.iter (fun fe -> ignore (infer cx fe)) args)
              else
                List.iter2
                  (fun (n, ft) fe ->
                    let at = infer cx fe in
                    if not (equal_ty at ft) then
                      error cx "CIR-E-TYPE"
                        ("variant arm '" ^ arm.arm_name ^ "' field '" ^ n
                       ^ "' type mismatch")
                        (span_of_expr fe))
                  arm.arm_fields args;
              ty)
      | _ ->
          error cx "CIR-E-TYPE" "EMakeVariant needs a TVariant type" sp;
          TOpaqueData)
  | EMatchVariant (e, arms, _) ->
      let ts = infer cx e in
      infer_match cx ts e arms
  | EOwnTxOutRef _ -> TOpaqueData
  | EOwnScriptHash _ -> THash28
  | EDatum (ty, sp) -> (
      match ty with
      | TBlsG1 | TBlsG2 | TBlsMlResult ->
          error cx "CIR-E-TYPE" "EDatum to a BLS point has no Data decoding"
            sp;
          ty
      | _ -> ty)
  | ERedeemer (ty, sp) -> (
      match ty with
      | TBlsG1 | TBlsG2 | TBlsMlResult ->
          error cx "CIR-E-TYPE" "ERedeemer to a BLS point has no Data decoding"
            sp;
          ty
      | _ -> ty)
  | EScriptContext _ | EScriptInfo _ | EScriptSubject _ -> TOpaqueData
  | EScriptInfoArg (a, _) -> (
      match a with
      | SICertIndex | SIProposalIndex -> TInt
      | SICert | SIProposal | SIVoter | SIRewardCred | SISpendingDatum -> TOpaqueData)
  | ETxFee _ -> TInt
  | ETxId _ -> THash32
  | ETxDatumLookup (h, sp) ->
      let th = infer cx h in
      if not (is_bytes_like th) then
        error cx "CIR-E-TYPE" "ETxDatumLookup needs a bytes-like datum hash"
          sp;
      TOption { some_tag = 0; none_tag = 1; elem = TOpaqueData }
  | ETxRedeemerLookup (p, sp) ->
      let tp = infer cx p in
      if not (equal_ty tp TOpaqueData) then
        error cx "CIR-E-TYPE"
          "ETxRedeemerLookup needs a script-purpose Data value" sp;
      TOption { some_tag = 0; none_tag = 1; elem = TOpaqueData }
  | ETxCerts _ -> TList TOpaqueData
  | ETxVotes _ -> TMap { key = TOpaqueData; value = TOpaqueData }
  | ETxProposals _ -> TList TOpaqueData
  | ETxMintData _ -> value_ty
  | ETxInputs _ | ETxRefInputs _ | ETxOutputs _ -> TList TOpaqueData
  | ETxWithdrawals _ -> TMap { key = TOpaqueData; value = TInt }
  | ETxSignatories _ -> TList TBytes
  | ETxRedeemers _ -> TMap { key = TOpaqueData; value = TOpaqueData }
  | ETxDatums _ -> TMap { key = THash32; value = TOpaqueData }
  | EListNil (ty, sp) -> (
      match ty with
      | TBlsG1 | TBlsG2 | TBlsMlResult ->
          error cx "CIR-E-TYPE"
            "EListNil of a BLS point has no Data cell encoding" sp;
          TList ty
      | _ -> TList ty)
  | EListCons (hd, tl, sp) -> (
      let thd = infer cx hd in
      if is_bls_ty thd then
        error cx "CIR-E-TYPE"
          "EListCons of a BLS point has no Data cell encoding" sp;
      match infer cx tl with
      | TList t ->
          if not (equal_ty thd t) then
            error cx "CIR-E-TYPE" "EListCons head type mismatch" sp;
          TList t
      | TOpaqueData ->
          if not (is_data_ty thd) then
            error cx "CIR-E-TYPE"
              "EListCons over a Data list needs a Data head" sp;
          TList TOpaqueData
      | _ ->
          error cx "CIR-E-TYPE" "EListCons tail needs TList or Data" sp;
          TList thd)
  | EListRev (e, sp) -> (
      match infer cx e with
      | TList t ->
          if is_bls_ty t then
            error cx "CIR-E-TYPE"
              "EListRev of a BLS list has no Data decoding" sp;
          TList t
      | TOpaqueData -> TList TOpaqueData
      | _ ->
          error cx "CIR-E-TYPE" "EListRev needs a TList or Data list" sp;
          TList TOpaqueData)
  | EListAt (xs, idx, sp) -> (
      let tix = infer cx idx in
      if not (is_int_like tix) then
        error cx "CIR-E-TYPE" "EListAt index must be TInt/TPosixTime" sp;
      match infer cx xs with
      | TList t ->
          if is_bls_ty t then
            error cx "CIR-E-TYPE"
              "EListAt over a BLS list has no Data decoding" sp;
          TOption { some_tag = 0; none_tag = 1; elem = t }
      | TOpaqueData ->
          TOption { some_tag = 0; none_tag = 1; elem = TOpaqueData }
      | _ ->
          error cx "CIR-E-TYPE" "EListAt needs a TList or Data list" sp;
          TOpaqueData)
  | EMapAt (m, idx, sp) -> (
      let tix = infer cx idx in
      if not (is_int_like tix) then
        error cx "CIR-E-TYPE" "EMapAt index must be TInt/TPosixTime" sp;
      match infer cx m with
      | TMap { key; value } -> (
          match (key, value) with
          | (TBlsG1 | TBlsG2 | TBlsMlResult), _
          | _, (TBlsG1 | TBlsG2 | TBlsMlResult) ->
              error cx "CIR-E-TYPE"
                "EMapAt over BLS keys/values is not supported" sp;
              TOpaqueData
          | _ ->
              TOption
                {
                  some_tag = 0;
                  none_tag = 1;
                  elem = TTuple [ key; value ];
                })
      | _ ->
          error cx "CIR-E-TYPE" "EMapAt needs a TMap" sp;
          TOpaqueData)
  | EMatchList (s, sp) -> (
      let elem =
        match infer cx s.ml_list with
        | TList t -> Some t
        | TOpaqueData -> Some TOpaqueData
        | _ ->
            error cx "CIR-E-TYPE"
              "EMatchList needs a TList or Data list" sp;
            None
      in
      (match elem with
      | Some t when is_bls_ty t ->
          error cx "CIR-E-TYPE"
            "EMatchList over a BLS list has no Data decoding" sp
      | _ -> ());
      let elem = match elem with Some t -> t | None -> TOpaqueData in
      let tn = infer cx s.ml_nil in
      let env' =
        (s.ml_head, elem) :: (s.ml_tail, TList elem) :: cx.env
      in
      let tc = infer { cx with env = env' } s.ml_cons in
      if not (equal_ty tn tc) then
        error cx "CIR-E-TYPE" "EMatchList arms disagree" sp;
      tn)
  | EFoldTree (s, sp) -> infer_fold_tree cx s sp
  | EMapKeys (m, sp) -> (
      match infer cx m with
      | TMap { key; _ } -> (
          match key with
          | TBlsG1 | TBlsG2 | TBlsMlResult ->
              error cx "CIR-E-TYPE" "EMapKeys over BLS keys is not supported"
                sp;
              TList TOpaqueData
          | _ -> TList key)
      | _ ->
          error cx "CIR-E-TYPE" "EMapKeys needs a TMap" sp;
          TList TOpaqueData)
  | EMapEntries (m, sp) -> (
      match infer cx m with
      | TMap { key; value } -> (
          match (key, value) with
          | (TBlsG1 | TBlsG2 | TBlsMlResult), _
          | _, (TBlsG1 | TBlsG2 | TBlsMlResult) ->
              error cx "CIR-E-TYPE"
                "EMapEntries over BLS keys/values is not supported" sp;
              TList (TTuple [ TOpaqueData; TOpaqueData ])
          | _ -> TList (TTuple [ key; value ]))
      | _ ->
          error cx "CIR-E-TYPE" "EMapEntries needs a TMap" sp;
          TList (TTuple [ TOpaqueData; TOpaqueData ]))
  | EWithdrawOf (cred, sp) ->
      let tc = infer cx cred in
      if not (equal_ty tc TOpaqueData) then
        error cx "CIR-E-TYPE" "EWithdrawOf needs a credential Data value" sp;
      TInt
  | EMintQty (pol, tok, _) ->
      let check_bytes what ex =
        let tx = infer cx ex in
        if not (is_bytes_like tx) then
          error cx "CIR-E-TYPE"
            ("EMintQty " ^ what ^ " must be bytes-like")
            (span_of_expr ex)
      in
      check_bytes "policy" pol;
      check_bytes "token" tok;
      TInt
  | EListLen (e, sp) -> (
      match infer cx e with
      | TList _ | TOpaqueData -> TInt
      | _ ->
          error cx "CIR-E-TYPE" "EListLen needs a TList or Data list" sp;
          TInt)
  | EDataKind (e, sp) -> (
      match infer cx e with
      | TOpaqueData -> TInt
      | _ ->
          error cx "CIR-E-TYPE" "EDataKind needs a TOpaqueData argument" sp;
          TInt)
  | EListMem (elem, e, sp) -> (
      let te = infer cx elem in
      match infer cx e with
      | TList t ->
          if not (equal_ty te t) then
            error cx "CIR-E-TYPE" "EListMem element type mismatch" sp;
          TBool
      | TOpaqueData ->
          if not (equal_ty te TOpaqueData || is_data_ty te) then
            error cx "CIR-E-TYPE"
              "EListMem over Data needs a Data element" sp;
          TBool
      | _ ->
          error cx "CIR-E-TYPE" "EListMem needs a TList or Data list" sp;
          TBool)
  | EValidTime _ -> TOpaqueData
  | EEndpoint _ -> TInt
  | EFence (_, d, sp) ->
      let td = infer cx d in
      if not (is_int_like td) then
        error cx "CIR-E-TYPE" "fence deadline must be TInt/TPosixTime" sp;
      TBool
  | ETxOutProj (p, e, sp) -> (
      let te = infer cx e in
      if not (equal_ty te TOpaqueData) then
        error cx "CIR-E-TYPE" "ETxOutProj needs a TxOut Data value" sp;
      check_txout_payloads cx p;
      typeof_txout_proj p)
  | ETxInProj (p, e, sp) -> (
      let te = infer cx e in
      if not (equal_ty te TOpaqueData) then
        error cx "CIR-E-TYPE" "ETxInProj needs a TxInInfo Data value" sp;
      (match p with
      | InTxOut q -> check_txout_payloads cx q
      | InOutRef | InOutRefTxId | InOutRefIdx | InOutput -> ());
      match p with
      | InOutRef -> TOpaqueData
      | InOutRefTxId -> THash32
      | InOutRefIdx -> TInt
      | InOutput -> TOpaqueData
      | InTxOut q -> typeof_txout_proj q)
  | EDispatch (arms, sp) -> (
      match arms with
      | [] ->
          error cx "CIR-E-ARITY" "EDispatch needs at least one purpose arm"
            sp;
          TOpaqueData
      | first :: rest ->
          let t0 = infer cx first.dispatch_body in
          List.iter
            (fun (a : dispatch_arm) ->
              let ta = infer cx a.dispatch_body in
              if not (equal_ty ta t0) then
                error cx "CIR-E-TYPE" "dispatch arms disagree"
                  (span_of_expr a.dispatch_body))
            rest;
          t0)
  | EFold (s, _) ->
      let elem_ty = fold_elem_ty cx s.fold_coll in
      let ta = infer cx s.fold_acc_init in
      if not (equal_ty ta s.fold_acc_ty) then
        error cx "CIR-E-TYPE" "fold accumulator init type mismatch"
          (span_of_expr s.fold_acc_init);
      let env' =
        (s.fold_acc, s.fold_acc_ty)
        :: (s.fold_elem, elem_ty)
        :: (s.fold_index, TInt)
        :: cx.env
      in
      (match s.fold_pred with
      | Some p ->
          let tp = infer { cx with env = env' } p in
          if not (equal_ty tp TBool) then
            error cx "CIR-E-TYPE" "fold filter must be TBool"
              (span_of_expr p)
      | None -> ());
      let tb = infer { cx with env = env' } s.fold_body in
      if not (equal_ty tb s.fold_acc_ty) then
        error cx "CIR-E-TYPE" "fold body must match accumulator type"
          (span_of_expr s.fold_body);
      s.fold_acc_ty
  | EFindUnique (s, _) ->
      let elem_ty = fold_elem_ty cx s.find_coll in
      let env' =
        (s.find_elem, elem_ty) :: (s.find_index, TInt) :: cx.env
      in
      let tp = infer { cx with env = env' } s.find_pred in
      if not (equal_ty tp TBool) then
        error cx "CIR-E-TYPE" "findUnique predicate must be TBool"
          (span_of_expr s.find_pred);
      let tb = infer { cx with env = env' } s.find_body in
      if not (equal_ty tb s.find_ty) then
        error cx "CIR-E-TYPE" "findUnique body must match find_ty"
          (span_of_expr s.find_body);
      s.find_ty
  | EMapLookup (m, key, sp) -> (
      let tm = infer cx m in
      let tk = infer cx key in
      match tm with
      | TMap { key = kt; value = vt } ->
          if not (eq_compatible tk kt) then
            error cx "CIR-E-TYPE" "EMapLookup key type mismatch" sp;
          TOption { some_tag = 0; none_tag = 1; elem = vt }
      | _ ->
          error cx "CIR-E-TYPE" "EMapLookup needs a TMap" sp;
          TOpaqueData)
  | EForRange (s, sp) ->
      if s.for_bound < 1 || s.for_bound > max_for_range_bound then
        error cx "CIR-E-ARITY"
          ("EForRange bound must be within [1, "
         ^ string_of_int max_for_range_bound
         ^ "]")
          sp;
      let tlo = infer cx s.for_lo in
      if not (is_int_like tlo) then
        error cx "CIR-E-TYPE" "EForRange lo must be TInt/TPosixTime"
          (span_of_expr s.for_lo);
      let thi = infer cx s.for_hi in
      if not (is_int_like thi) then
        error cx "CIR-E-TYPE" "EForRange hi must be TInt/TPosixTime"
          (span_of_expr s.for_hi);
      let ta = infer cx s.for_acc_init in
      if not (equal_ty ta s.for_acc_ty) then
        error cx "CIR-E-TYPE" "for-range accumulator init type mismatch"
          (span_of_expr s.for_acc_init);
      let env' =
        (s.for_acc, s.for_acc_ty)
        :: (s.for_index, TInt)
        :: cx.env
      in
      Option.iter (fun pred ->
        if not (equal_ty (infer { cx with env = env' } pred) TBool) then
          error cx "CIR-E-TYPE" "for-range stop condition must be boolean"
            (span_of_expr pred)) s.for_stop;
      let tb = infer { cx with env = env' } s.for_body in
      if not (equal_ty tb s.for_acc_ty) then
        error cx "CIR-E-TYPE" "for-range body must match accumulator type"
          (span_of_expr s.for_body);
      s.for_acc_ty
  | EMapFold (s, sp) -> (
      let tm = infer cx s.map_fold_map in
      (match tm with
      | TMap { key = kt; value = vt } -> (
          (match kt with
          | TBlsG1 | TBlsG2 | TBlsMlResult ->
              error cx "CIR-E-TYPE" "EMapFold over BLS keys is not supported"
                sp
          | _ -> ());
          (match vt with
          | TBlsG1 | TBlsG2 | TBlsMlResult ->
              error cx "CIR-E-TYPE" "EMapFold over BLS values is not supported"
                sp
          | _ -> ());
          let ta = infer cx s.map_fold_acc_init in
          if not (equal_ty ta s.map_fold_acc_ty) then
            error cx "CIR-E-TYPE" "map-fold accumulator init type mismatch"
              (span_of_expr s.map_fold_acc_init);
          let env' =
            (s.map_fold_acc, s.map_fold_acc_ty)
            :: (s.map_fold_key, kt)
            :: (s.map_fold_value, vt)
            :: cx.env
          in
          let tb = infer { cx with env = env' } s.map_fold_body in
          if not (equal_ty tb s.map_fold_acc_ty) then
            error cx "CIR-E-TYPE" "map-fold body must match accumulator type"
              (span_of_expr s.map_fold_body))
      | _ ->
          error cx "CIR-E-TYPE" "EMapFold needs a TMap" sp;
          ignore (infer cx s.map_fold_acc_init);
          ignore (infer cx s.map_fold_body));
      s.map_fold_acc_ty)
  | EValueQty (v, pol, tok, sp) ->
      check_value_ty cx v sp;
      let check_bytes what ex =
        let tx = infer cx ex in
        if not (is_bytes_like tx) then
          error cx "CIR-E-TYPE"
            ("EValueQty " ^ what ^ " must be bytes-like")
            (span_of_expr ex)
      in
      check_bytes "policy" pol;
      check_bytes "token" tok;
      TInt
  | EValueLovelace (v, sp) ->
      check_value_ty cx v sp;
      TInt
  | ERequire (e, sp) ->
      let t = infer cx e in
      if not (equal_ty t TBool) then
        error cx "CIR-E-TYPE" "ERequire needs TBool" sp;
      TUnit
  | EReject (ty, _, _) -> ty

and infer_unop cx op a sp =
  let ta = infer cx a in
  let need_int_like what =
    if not (is_int_like ta) then (
      error cx "CIR-E-TYPE" (what ^ " needs TInt/TPosixTime") sp;
      TInt)
    else TInt
  in
  let need_bool what =
    if not (equal_ty ta TBool) then (
      error cx "CIR-E-TYPE" (what ^ " needs TBool") sp;
      TBool)
    else TBool
  in
  let need_bytes what =
    if not (is_bytes_like ta) then (
      error cx "CIR-E-TYPE" (what ^ " needs bytes") sp;
      TBytes)
    else TBytes
  in
  match op with
  | Neg -> ignore (need_int_like "Neg");
      TInt
  | Not -> need_bool "Not"
  | ByteLength ->
      ignore (need_bytes "ByteLength");
      TInt
  | ComplementBytes -> need_bytes "ComplementBytes"
  | EncodeUtf8 -> need_bytes "EncodeUtf8"
  | DecodeUtf8 -> need_bytes "DecodeUtf8"
  | MkNilPairData ->
      if not (equal_ty ta TUnit) then
        error cx "CIR-E-TYPE" "MkNilPairData needs TUnit" sp;
      TList (TTuple [ TOpaqueData; TOpaqueData ])
  | Sha2_256 | Sha3_256 | Blake2b_256 | Blake2b_224 | Keccak_256 ->
      ignore (need_bytes "hash");
      TBytes
  | Ripemd160 ->
      ignore (need_bytes "Ripemd160");
      TBytes
  | CountSetBits ->
      ignore (need_bytes "CountSetBits");
      TInt
  | FindFirstSetBit ->
      ignore (need_bytes "FindFirstSetBit");
      TInt
  | EncodeData ty -> (
      match ty with
      | TBlsG1 | TBlsG2 | TBlsMlResult ->
          error cx "CIR-E-TYPE"
            "EncodeData over a BLS point: G1/G2/Miller results have no \
             Data encoding" sp;
          TOpaqueData
      | _ ->
          if not (equal_ty ta ty) then
            error cx "CIR-E-TYPE" "EncodeData argument type mismatch" sp;
          TOpaqueData)
  | DecodeData ty -> (
      match ty with
      | TBlsG1 | TBlsG2 | TBlsMlResult ->
          error cx "CIR-E-TYPE"
            "DecodeData to a BLS point: G1/G2/Miller results have no \
             Data encoding" sp;
          ty
      | _ ->
          if not (is_data_ty ta) then
            error cx "CIR-E-TYPE" "DecodeData needs a Data value" sp;
          ty)
  | TraceValue _ -> TUnit
  | SerialiseData ->
      if not (is_data_ty ta) then
        error cx "CIR-E-TYPE" "SerialiseData needs a Data value" sp;
      TBytes
  | IData ->
      if not (is_int_like ta) then
        error cx "CIR-E-TYPE" "IData needs TInt/TPosixTime" sp;
      TOpaqueData
  | BData ->
      if not (is_bytes_like ta) then
        error cx "CIR-E-TYPE" "BData needs bytes" sp;
      TOpaqueData
  | ListData -> (
      match ta with
      | TList TOpaqueData -> TOpaqueData
      | _ ->
          error cx "CIR-E-TYPE" "ListData needs TList TOpaqueData" sp;
          TOpaqueData)
  | MapData -> (
      match ta with
      | TList (TTuple [ TOpaqueData; TOpaqueData ]) -> TOpaqueData
      | _ ->
          error cx "CIR-E-TYPE"
            "MapData needs TList (TTuple [TOpaqueData; TOpaqueData])" sp;
          TOpaqueData)
  | UnConstrTag ->
      if not (equal_ty ta TOpaqueData) then
        error cx "CIR-E-TYPE" "UnConstrTag needs a Data value" sp;
      TInt
  | UnConstrFields ->
      if not (equal_ty ta TOpaqueData) then
        error cx "CIR-E-TYPE" "UnConstrFields needs a Data value" sp;
      TList TOpaqueData
  | UnIData ->
      if not (equal_ty ta TOpaqueData) then
        error cx "CIR-E-TYPE" "UnIData needs a Data value" sp;
      TInt
  | UnBData ->
      if not (equal_ty ta TOpaqueData) then
        error cx "CIR-E-TYPE" "UnBData needs a Data value" sp;
      TBytes
  | UnListData ->
      if not (equal_ty ta TOpaqueData) then
        error cx "CIR-E-TYPE" "UnListData needs a Data value" sp;
      TList TOpaqueData
  | UnMapData ->
      if not (equal_ty ta TOpaqueData) then
        error cx "CIR-E-TYPE" "UnMapData needs a Data value" sp;
      TList (TTuple [ TOpaqueData; TOpaqueData ])
  | BlsG1Neg ->
      if not (equal_ty ta TBlsG1) then
        error cx "CIR-E-TYPE" "BlsG1Neg needs TBlsG1" sp;
      TBlsG1
  | BlsG1Compress ->
      if not (equal_ty ta TBlsG1) then
        error cx "CIR-E-TYPE" "BlsG1Compress needs TBlsG1" sp;
      TBytes
  | BlsG1Uncompress ->
      if not (is_bytes_like ta) then
        error cx "CIR-E-TYPE" "BlsG1Uncompress needs bytes" sp;
      TBlsG1
  | BlsG2Neg ->
      if not (equal_ty ta TBlsG2) then
        error cx "CIR-E-TYPE" "BlsG2Neg needs TBlsG2" sp;
      TBlsG2
  | BlsG2Compress ->
      if not (equal_ty ta TBlsG2) then
        error cx "CIR-E-TYPE" "BlsG2Compress needs TBlsG2" sp;
      TBytes
  | BlsG2Uncompress ->
      if not (is_bytes_like ta) then
        error cx "CIR-E-TYPE" "BlsG2Uncompress needs bytes" sp;
      TBlsG2

and infer_binop cx op a b sp =
  let ta = infer cx a in
  let tb = infer cx b in
  (match op with
  | Add | Sub | Mul | Div | Quot | Rem | Mod ->
      if not (is_int_like ta && is_int_like tb) then
        error cx "CIR-E-TYPE" "arithmetic needs TInt/TPosixTime" sp
  | Eq | Neq ->
      if not (eq_compatible ta tb) then
        error cx "CIR-E-TYPE"
          "equality needs matching types (Data, bytes-like and int-like \
           refinements compare freely)" sp
      else if equal_ty ta TBlsMlResult && equal_ty tb TBlsMlResult then
        error cx "CIR-E-TYPE"
          "equality over TBlsMlResult is not supported (compare pairings \
           with BlsFinalVerify)" sp
  | Lt | Lte | Gt | Gte ->
      if
        not
          ((is_int_like ta && is_int_like tb)
           || (is_bytes_like ta && is_bytes_like tb))
      then
        error cx "CIR-E-TYPE"
          "comparison needs TInt/TPosixTime on both sides, or bytes-like \
           on both sides" sp
  | And | Or ->
      if not (equal_ty ta TBool && equal_ty tb TBool) then
        error cx "CIR-E-TYPE" "logic needs TBool" sp
  | AppendBytes ->
      if not (is_bytes_like ta && is_bytes_like tb) then
        error cx "CIR-E-TYPE" "AppendBytes needs bytes" sp
  | AppendString | EqualsString ->
      if not (is_bytes_like ta && is_bytes_like tb) then
        error cx "CIR-E-TYPE" "string ops need bytes (IR string payload)" sp
  | ChooseUnit ->
      if not (equal_ty ta TUnit) then
        error cx "CIR-E-TYPE" "ChooseUnit needs TUnit as its first argument" sp
  | ConsByte ->
      if not (is_int_like ta && is_bytes_like tb) then
        error cx "CIR-E-TYPE" "ConsByte needs (TInt, bytes)" sp
  | ReplicateByte ->
      if not (is_int_like ta && is_int_like tb) then
        error cx "CIR-E-TYPE" "ReplicateByte needs (TInt, TInt)" sp
  | IndexByte ->
      if not (is_bytes_like ta && is_int_like tb) then
        error cx "CIR-E-TYPE" "IndexByte needs (bytes, TInt)" sp
  | BitAnd | BitOr | BitXor ->
      if not (is_bytes_like ta && is_bytes_like tb) then
        error cx "CIR-E-TYPE" "bitwise ops need bytes" sp
  | ShiftBytes | RotateBytes ->
      if not (is_bytes_like ta && is_int_like tb) then
        error cx "CIR-E-TYPE" "shift/rotate needs (bytes, TInt)" sp
  | ReadBit ->
      if not (is_bytes_like ta && is_int_like tb) then
        error cx "CIR-E-TYPE" "ReadBit needs (bytes, TInt)" sp
  | ByteStringToInteger ->
      if not (equal_ty ta TBool && is_bytes_like tb) then
        error cx "CIR-E-TYPE" "ByteStringToInteger needs (TBool, bytes)" sp
  | ConstrData ->
      if not (is_int_like ta) then
        error cx "CIR-E-TYPE" "ConstrData tag needs TInt" sp;
      (match tb with
      | TList TOpaqueData -> ()
      | _ ->
          error cx "CIR-E-TYPE" "ConstrData fields need TList TOpaqueData"
            sp)
  | BlsG1Add | BlsG1Equal ->
      if not (equal_ty ta TBlsG1 && equal_ty tb TBlsG1) then
        error cx "CIR-E-TYPE" "G1 ops need (TBlsG1, TBlsG1)" sp
  | BlsG1ScalarMul ->
      if not (is_int_like ta && equal_ty tb TBlsG1) then
        error cx "CIR-E-TYPE" "BlsG1ScalarMul needs (TInt, TBlsG1)" sp
  | BlsG1HashToGroup ->
      if not (is_bytes_like ta && is_bytes_like tb) then
        error cx "CIR-E-TYPE" "BlsG1HashToGroup needs (bytes, bytes)" sp
  | BlsG2Add | BlsG2Equal ->
      if not (equal_ty ta TBlsG2 && equal_ty tb TBlsG2) then
        error cx "CIR-E-TYPE" "G2 ops need (TBlsG2, TBlsG2)" sp
  | BlsG2ScalarMul ->
      if not (is_int_like ta && equal_ty tb TBlsG2) then
        error cx "CIR-E-TYPE" "BlsG2ScalarMul needs (TInt, TBlsG2)" sp
  | BlsG2HashToGroup ->
      if not (is_bytes_like ta && is_bytes_like tb) then
        error cx "CIR-E-TYPE" "BlsG2HashToGroup needs (bytes, bytes)" sp
  | BlsMillerLoop ->
      if not (equal_ty ta TBlsG1 && equal_ty tb TBlsG2) then
        error cx "CIR-E-TYPE" "BlsMillerLoop needs (TBlsG1, TBlsG2)" sp
  | BlsMulMlResult ->
      if not (equal_ty ta TBlsMlResult && equal_ty tb TBlsMlResult) then
        error cx "CIR-E-TYPE" "BlsMulMlResult needs (TBlsMlResult, TBlsMlResult)"
          sp
  | BlsFinalVerify ->
      if not (equal_ty ta TBlsMlResult && equal_ty tb TBlsMlResult) then
        error cx "CIR-E-TYPE" "BlsFinalVerify needs (TBlsMlResult, TBlsMlResult)"
          sp);
  match op with
  | Add | Sub | Mul | Div | Quot | Rem | Mod | IndexByte -> TInt
  | Eq | Neq | Lt | Lte | Gt | Gte | And | Or | EqualsString -> TBool
  | AppendBytes | ConsByte | ReplicateByte | BitAnd | BitOr | BitXor
  | ShiftBytes | RotateBytes | AppendString ->
      TBytes
  | ChooseUnit -> tb
  | ReadBit | BlsG1Equal | BlsG2Equal | BlsFinalVerify -> TBool
  | ByteStringToInteger -> TInt
  | ConstrData -> TOpaqueData
  | BlsG1Add | BlsG1ScalarMul | BlsG1HashToGroup -> TBlsG1
  | BlsG2Add | BlsG2ScalarMul | BlsG2HashToGroup -> TBlsG2
  | BlsMillerLoop | BlsMulMlResult -> TBlsMlResult

and infer_ternop cx op a b c sp =
  let ta = infer cx a in
  let tb = infer cx b in
  let tc = infer cx c in
  (match op with
  | MulDiv ->
      if not (is_int_like ta && is_int_like tb && is_int_like tc) then
        error cx "CIR-E-TYPE" "MulDiv needs TInt/TPosixTime" sp
  | SliceBytes ->
      if not (is_int_like ta && is_int_like tb && is_bytes_like tc) then
        error cx "CIR-E-TYPE" "SliceBytes needs (TInt, TInt, bytes)" sp
  | VerifyEd25519 | VerifyEcdsaSecp256k1 | VerifySchnorrSecp256k1 ->
      if not (is_bytes_like ta && is_bytes_like tb && is_bytes_like tc) then
        error cx "CIR-E-TYPE" "verify needs (bytes, bytes, bytes)" sp
  | IntegerToByteString ->
      if not (equal_ty ta TBool && is_int_like tb && is_int_like tc) then
        error cx "CIR-E-TYPE"
          "IntegerToByteString needs (TBool, TInt, TInt)" sp
  | WriteBits ->
      if not (is_bytes_like ta) then
        error cx "CIR-E-TYPE" "WriteBits needs bytes as its first argument"
          sp;
      (match tb with
      | TList t when equal_ty t TInt -> ()
      | _ ->
          error cx "CIR-E-TYPE" "WriteBits indices need TList TInt" sp);
      if not (equal_ty tc TBool) then
        error cx "CIR-E-TYPE" "WriteBits flag needs TBool" sp
  | ExpModInteger ->
      if not (is_int_like ta && is_int_like tb && is_int_like tc) then
        error cx "CIR-E-TYPE" "ExpModInteger needs (TInt, TInt, TInt)" sp);
  match op with
  | MulDiv -> TInt
  | SliceBytes -> TBytes
  | VerifyEd25519 | VerifyEcdsaSecp256k1 | VerifySchnorrSecp256k1 -> TBool
  | IntegerToByteString -> TBytes
  | WriteBits -> TBytes
  | ExpModInteger -> TInt

and infer_fold_tree cx s sp =
  let tr = infer cx s.ft_root in
  if not (equal_ty tr TOpaqueData) then
    error cx "CIR-E-TYPE" "EFoldTree root must be TOpaqueData"
      (span_of_expr s.ft_root);
  (match s.ft_arms with
  | [] ->
      error cx "CIR-E-ARITY" "EFoldTree needs at least one arm" sp
  | _ -> ());
  let tags = List.map (fun (a : tree_arm) -> a.ta_tag) s.ft_arms in
  (match
     List.find_opt
       (fun t -> List.length (List.filter (fun t2 -> t2 = t) tags) > 1)
       tags
   with
  | Some t ->
      error cx "CIR-E-DUP"
        ("EFoldTree duplicate arm tag " ^ string_of_int t) sp
  | None -> ());
  let has_child_list =
    List.exists
      (fun (a : tree_arm) ->
        List.exists
          (function TfChildList _ -> true | _ -> false)
          a.ta_fields)
      s.ft_arms
  in
  if has_child_list && is_bls_ty s.ft_result_ty then
    error cx "CIR-E-TYPE"
      "EFoldTree with a BLS result cannot encode TfChildList results to \
       Data" sp;
  List.iter
    (fun (a : tree_arm) ->
      let binder_of = function
        | TfLeaf (v, ty) -> (v, ty)
        | TfChild v -> (v, s.ft_result_ty)
        | TfChildList v -> (v, TList s.ft_result_ty)
      in
      let binders = List.map binder_of a.ta_fields in
      let names = List.map fst binders in
      (match
         List.find_opt
           (fun n -> List.length (List.filter (fun n2 -> n2 = n) names) > 1)
           names
       with
      | Some n ->
          error cx "CIR-E-DUP"
            ("EFoldTree arm " ^ string_of_int a.ta_tag
           ^ " binds '" ^ n ^ "' twice") sp
      | None -> ());
      List.iter
        (function
          | TfLeaf (_, ty) when is_bls_ty ty ->
              error cx "CIR-E-TYPE"
                "EFoldTree TfLeaf cannot decode a BLS point from Data" sp
          | _ -> ())
        a.ta_fields;
      let tb = infer { cx with env = binders @ cx.env } a.ta_body in
      if not (equal_ty tb s.ft_result_ty) then
        error cx "CIR-E-TYPE"
          ("EFoldTree arm " ^ string_of_int a.ta_tag
         ^ " body must have the fold result type")
          (span_of_expr a.ta_body))
    s.ft_arms;
  s.ft_result_ty

and fold_elem_ty cx = function
  | UserList e -> (
      match infer cx e with
      | TList t -> t
      | TMap { key; value } -> TTuple [ key; value ]
      | TOpaqueData -> TOpaqueData
      | _ ->
          error cx "CIR-E-TYPE" "UserList needs TList, TMap or Data"
            (span_of_expr e);
          TOpaqueData)
  | c -> collection_elem_ty c

and infer_match cx ts scrut arms =
  match ts with
  | TVariant v ->
      let tags = List.map (fun (a : variant_arm) -> a.arm_tag) v.arms in
      let got = List.map (fun (a : match_arm) -> a.arm_tag) arms in
      if List.sort compare got <> List.sort compare tags then (
        error cx "CIR-E-TAG" "match arms must cover the variant exactly once"
          (span_of_expr scrut);
        TOpaqueData)
      else infer_arms cx v.arms arms
  | TOption o ->
      if List.length arms <> 2 then (
        error cx "CIR-E-TAG" "option match needs exactly two arms"
          (span_of_expr scrut);
        TOpaqueData)
      else
        let arm_some =
          List.find_opt (fun (a : match_arm) -> a.arm_tag = o.some_tag) arms
        in
        let arm_none =
          List.find_opt (fun (a : match_arm) -> a.arm_tag = o.none_tag) arms
        in
        (match (arm_some, arm_none) with
        | Some s, Some n -> (
            (match s.binders with
            | [ (_, bt) ] ->
                if not (equal_ty bt o.elem) then
                  error cx "CIR-E-TYPE" "Some binder type mismatch"
                    (span_of_expr scrut)
            | _ ->
                error cx "CIR-E-ARITY" "Some arm binds exactly one value"
                  (span_of_expr scrut));
            if n.binders <> [] then
              error cx "CIR-E-ARITY" "None arm binds nothing"
                (span_of_expr scrut);
            let tb =
              infer
                { cx with env = s.binders @ cx.env }
                s.arm_body
            in
            let tn =
              infer { cx with env = n.binders @ cx.env } n.arm_body
            in
            if not (equal_ty tb tn) then
              error cx "CIR-E-TYPE" "match arms disagree"
                (span_of_expr scrut);
            tb)
        | _ ->
            error cx "CIR-E-TAG" "option arms must use some/none tags"
              (span_of_expr scrut);
            TOpaqueData)
  | _ ->
      error cx "CIR-E-TYPE" "match needs a variant or option"
        (span_of_expr scrut);
      TOpaqueData

and infer_arms cx armspecs arms =
  let results =
    List.map
      (fun (arm : match_arm) ->
        match
          List.find_opt
            (fun (a : variant_arm) -> a.arm_tag = arm.arm_tag)
            armspecs
        with
        | None ->
            error cx "CIR-E-TAG" "match arm tag not in variant"
              (span_of_expr arm.arm_body);
            TOpaqueData
        | Some spec ->
            if
              List.length arm.binders <> List.length spec.arm_fields
            then (
              error cx "CIR-E-ARITY"
                ("arm '" ^ spec.arm_name ^ "' binder count mismatch")
                (span_of_expr arm.arm_body);
              TOpaqueData)
            else (
              List.iter2
                (fun (_, bt) (_, ft) ->
                  if not (equal_ty bt ft) then
                    error cx "CIR-E-TYPE"
                      ("arm '" ^ spec.arm_name ^ "' binder type mismatch")
                      (span_of_expr arm.arm_body))
                arm.binders spec.arm_fields;
              infer
                { cx with env = arm.binders @ cx.env }
                arm.arm_body))
      arms
  in
  (match results with
  | [] ->
      error cx "CIR-E-TAG" "match needs at least one arm"
        D.
          {
            filename = "<cardano-ir>";
            line_start = 1;
            line_end = 1;
            col_start = 0;
            col_end = 0;
          };
      TOpaqueData
  | t :: rest ->
      List.iter
        (fun t2 ->
          if not (equal_ty t t2) then
            error cx "CIR-E-TYPE" "match arms disagree"
              D.
                {
                  filename = "<cardano-ir>";
                  line_start = 1;
                  line_end = 1;
                  col_start = 0;
                  col_end = 0;
                })
        rest;
      t)

(** Payload expressions carried by a [txout_proj] (checked in the
    ambient environment). *)
and check_txout_payloads cx p =
  (match p with
  | OutAsset { policy; token } ->
      let check_bytes what ex =
        let tx = infer cx ex in
        if not (is_bytes_like tx) then
          error cx "CIR-E-TYPE"
            ("OutAsset " ^ what ^ " must be bytes-like")
            (span_of_expr ex)
      in
      check_bytes "policy" policy;
      check_bytes "token" token
  | OutPaysPkh ex | OutPaysScript ex ->
      let tx = infer cx ex in
      if not (is_bytes_like tx) then
        error cx "CIR-E-TYPE" "OutPays* hash must be bytes-like"
          (span_of_expr ex)
  | _ -> ())

(** A [Value]-shaped map expression: [TMap] of bytes-like policy to
    [TMap] of bytes-like token to int-like quantity. Records a
    [CIR-E-TYPE] error otherwise. *)
and check_value_ty cx v sp =
  (match infer cx v with
  | TMap { key = k1; value = TMap { key = k2; value = q } } ->
      if not (is_bytes_like k1) then
        error cx "CIR-E-TYPE" "Value policy map needs a bytes-like key" sp;
      if not (is_bytes_like k2) then
        error cx "CIR-E-TYPE" "Value token map needs a bytes-like key" sp;
      if not (is_int_like q) then
        error cx "CIR-E-TYPE" "Value quantities must be TInt/TPosixTime" sp
  | _ ->
      error cx "CIR-E-TYPE" "Value expression must have Value map shape" sp)

(** Result type of a [txout_proj]. *)
and typeof_txout_proj = function
  | OutPaymentPkh -> TBytes
  | OutScriptHash -> THash28
  | OutAddressData -> TOpaqueData
  | OutLovelace -> TInt
  | OutAsset _ -> TInt
  | OutPaysPkh _ | OutPaysScript _ -> TBool
  | OutInlineDatum -> TOpaqueData
  | OutHasInlineDatum -> TBool
  | OutDatumHash -> THash32
  | OutValueData -> value_ty

(** Sub-expressions carried by a [txout_proj] (payload hashes). *)
let txout_payloads p =
  match p with
  | OutAsset { policy; token } -> [ policy; token ]
  | OutPaysPkh x | OutPaysScript x -> [ x ]
  | _ -> []

(* Call-graph cycle detection. *)
let calls_in_expr e =
  let acc = ref [] in
  let rec go = function
    | EInt _ | EBytes _ | EBool _ | EUnit _ | EVar _ | EOwnTxOutRef _
    | EOwnScriptHash _ | EDatum _ | ERedeemer _ | EScriptContext _ | EScriptInfo _ | EScriptSubject _
    | EScriptInfoArg _ | ETxFee _ | ETxId _ | ETxCerts _ | ETxVotes _
    | ETxProposals _ | ETxMintData _ | ETxInputs _ | ETxRefInputs _
    | ETxOutputs _ | ETxWithdrawals _ | ETxSignatories _ | ETxRedeemers _
    | ETxDatums _ | EListNil _ | EValidTime _ | EEndpoint _ ->
        ()
    | ETxDatumLookup (e, _) | ETxRedeemerLookup (e, _) | EMapKeys (e, _)
    | EMapEntries (e, _) | EListRev (e, _) ->
        go e
    | EListCons (a, b, _) | EListAt (a, b, _) | EMapAt (a, b, _) ->
        go a; go b
    | EMatchList (s, _) -> go s.ml_list; go s.ml_nil; go s.ml_cons
    | EFoldTree (s, _) ->
        go s.ft_root;
        List.iter (fun (a : tree_arm) -> go a.ta_body) s.ft_arms
    | ELet (_, _, b, body, _) -> go b; go body
    | ECall (f, args, _) ->
        acc := f :: !acc;
        List.iter go args
    | EHalt (a, _) | EUnop (_, a, _) -> go a
    | EBinop (_, a, b, _) -> go a; go b
    | ETernop (_, a, b, c, _) -> go a; go b; go c
    | EIf (c, t, f, _) -> go c; go t; go f
    | EDispatch (arms, _) -> List.iter (fun a -> go a.dispatch_body) arms
    | EMakeRecord (_, fs, _) -> List.iter go fs
    | EProject (e, _, _) -> go e
    | EMakeVariant (_, _, fs, _) -> List.iter go fs
    | EMatchVariant (e, arms, _) ->
        go e;
        List.iter (fun a -> go a.arm_body) arms
    | EFence (_, d, _) -> go d
    | ETxOutProj (p, e, _) ->
        go e;
        List.iter go (txout_payloads p)
    | ETxInProj (p, e, _) -> (
        go e;
        match p with
        | InTxOut q -> List.iter go (txout_payloads q)
        | _ -> ())
    | EWithdrawOf (c, _) -> go c
    | EMintQty (a, b, _) -> go a; go b
    | EListLen (e, _) -> go e
    | EDataKind (e, _) -> go e
    | EListMem (a, b, _) -> go a; go b
    | EFold (s, _) -> (
        (match s.fold_coll with
        | UserList e -> go e
        | _ -> ());
        go s.fold_acc_init;
        (match s.fold_pred with
        | Some p -> go p
        | None -> ());
        go s.fold_body)
    | EFindUnique (s, _) -> (
        (match s.find_coll with
        | UserList e -> go e
        | _ -> ());
        go s.find_pred;
        go s.find_body)
    | EMapLookup (m, key, _) -> go m; go key
    | EForRange (s, _) ->
        go s.for_lo;
        go s.for_hi;
        go s.for_acc_init;
        Option.iter (go) s.for_stop;
        go s.for_body
    | EMapFold (s, _) ->
        go s.map_fold_map;
        go s.map_fold_acc_init;
        go s.map_fold_body
    | EValueQty (v, a, b, _) -> go v; go a; go b
    | EValueLovelace (v, _) -> go v
    | ERequire (e, _) -> go e
    | EReject _ -> ()
  in
  go e;
  !acc

(** Every name a user expression binds, with the span that introduces it. *)
let binders_in_expr e =
  let acc = ref [] in
  let add n sp = acc := (n, sp) :: !acc in
  let rec go = function
    | EInt _ | EBytes _ | EBool _ | EUnit _ | EVar _ | EOwnTxOutRef _
    | EOwnScriptHash _ | EDatum _ | ERedeemer _ | EScriptContext _ | EScriptInfo _ | EScriptSubject _
    | EScriptInfoArg _ | ETxFee _ | ETxId _ | ETxCerts _ | ETxVotes _
    | ETxProposals _ | ETxMintData _ | ETxInputs _ | ETxRefInputs _
    | ETxOutputs _ | ETxWithdrawals _ | ETxSignatories _ | ETxRedeemers _
    | ETxDatums _ | EListNil _ | EValidTime _ | EEndpoint _ | EReject _ ->
        ()
    | ETxDatumLookup (e, _) | ETxRedeemerLookup (e, _) | EMapKeys (e, _)
    | EMapEntries (e, _) | EListRev (e, _) ->
        go e
    | EListCons (a, b, _) | EListAt (a, b, _) | EMapAt (a, b, _) ->
        go a; go b
    | EMatchList (s, sp) ->
        add s.ml_head sp;
        add s.ml_tail sp;
        go s.ml_list;
        go s.ml_nil;
        go s.ml_cons
    | EFoldTree (s, sp) ->
        go s.ft_root;
        List.iter
          (fun (a : tree_arm) ->
            List.iter
              (function
                | TfLeaf (v, _) | TfChild v | TfChildList v -> add v sp)
              a.ta_fields;
            go a.ta_body)
          s.ft_arms
    | ELet (x, _, b, body, sp) -> add x sp; go b; go body
    | ECall (_, args, _) -> List.iter go args
    | EHalt (a, _) | EUnop (_, a, _) -> go a
    | EBinop (_, a, b, _) -> go a; go b
    | ETernop (_, a, b, c, _) -> go a; go b; go c
    | EIf (c, t, f, _) -> go c; go t; go f
    | EDispatch (arms, _) -> List.iter (fun a -> go a.dispatch_body) arms
    | EMakeRecord (_, fs, _) | EMakeVariant (_, _, fs, _) -> List.iter go fs
    | EProject (e, _, _) -> go e
    | EMatchVariant (e, arms, sp) ->
        go e;
        List.iter
          (fun a ->
            List.iter (fun (n, _) -> add n sp) a.binders;
            go a.arm_body)
          arms
    | EFence (_, d, _) -> go d
    | ETxOutProj (p, e, _) ->
        go e;
        List.iter go (txout_payloads p)
    | ETxInProj (p, e, _) -> (
        go e;
        match p with
        | InTxOut q -> List.iter go (txout_payloads q)
        | _ -> ())
    | EWithdrawOf (c, _) -> go c
    | EMintQty (a, b, _) -> go a; go b
    | EListLen (e, _) -> go e
    | EDataKind (e, _) -> go e
    | EListMem (a, b, _) -> go a; go b
    | EFold (s, sp) ->
        add s.fold_acc sp;
        add s.fold_elem sp;
        add s.fold_index sp;
        (match s.fold_coll with UserList e -> go e | _ -> ());
        go s.fold_acc_init;
        (match s.fold_pred with Some p -> go p | None -> ());
        go s.fold_body
    | EFindUnique (s, sp) ->
        add s.find_elem sp;
        add s.find_index sp;
        (match s.find_coll with UserList e -> go e | _ -> ());
        go s.find_pred;
        go s.find_body
    | EMapLookup (m, key, _) -> go m; go key
    | EForRange (s, sp) ->
        add s.for_acc sp;
        add s.for_index sp;
        go s.for_lo;
        go s.for_hi;
        go s.for_acc_init;
        Option.iter (go) s.for_stop;
        go s.for_body
    | EMapFold (s, sp) ->
        add s.map_fold_acc sp;
        add s.map_fold_key sp;
        add s.map_fold_value sp;
        go s.map_fold_map;
        go s.map_fold_acc_init;
        go s.map_fold_body
    | EValueQty (v, a, b, _) -> go v; go a; go b
    | EValueLovelace (v, _) -> go v
    | ERequire (e, _) -> go e
  in
  go e;
  List.rev !acc

(** Names the lowering mints itself ([cir_*] variables, [cirjoin_k_*]
    continuations); user names may not use them. *)
let is_reserved_name n =
  let has p =
    String.length n >= String.length p
    && String.sub n 0 (String.length p) = p
  in
  has "cir_" || has "cirjoin_"

let validate ?(allow_self_recursion = false) prog =
  let err = err ~language_id:(effective_language_id prog) in
  let errors = ref [] in
  let push d = errors := d :: !errors in
  let start_sp =
    D.
      {
        filename = prog.source_path;
        line_start = 1;
        line_end = 1;
        col_start = 0;
        col_end = 0;
      }
  in
  (* Hygiene: lowering-internal names are reserved (CIR-E-RESERVED). *)
  let check_reserved what n sp =
    if is_reserved_name n then
      push
        (err "CIR-E-RESERVED"
           (what ^ " '" ^ n
          ^ "' uses a name prefix reserved for lowering (cir_/cirjoin_)")
           sp)
  in
  List.iter (fun (n, _) -> check_reserved "script param" n start_sp)
    prog.script_params;
  List.iter
    (fun (n, t) ->
      match t with
      | TBlsG1 | TBlsG2 | TBlsMlResult ->
          push
            (err "CIR-E-TYPE"
               ("script param '" ^ n
              ^ "' cannot be a BLS point (no Data encoding)")
               start_sp)
      | _ -> ())
    prog.script_params;
  (let pnames = List.map fst prog.script_params in
   match
     List.find_opt
       (fun n -> List.length (List.filter (( = ) n) pnames) > 1)
       pnames
   with
   | Some n ->
       push (err "CIR-E-DUP" ("duplicate script param '" ^ n ^ "'") start_sp)
   | None -> ());
  List.iter
    (fun f ->
      check_reserved "helper" f.fn_name f.fn_span;
      List.iter (fun (p, _) -> check_reserved "helper param" p f.fn_span)
        f.fn_params;
      List.iter (fun (n, sp) -> check_reserved "binder" n sp)
        (binders_in_expr f.fn_body))
    prog.fns;
  List.iter (fun (n, sp) -> check_reserved "binder" n sp)
    (binders_in_expr prog.body);
  (* Duplicate helper names. *)
  let names = List.map (fun f -> f.fn_name) prog.fns in
  let dup =
    List.find_opt
      (fun n -> List.length (List.filter (( = ) n) names) > 1)
      names
  in
  (match dup with
  | Some n ->
      push
        (err "CIR-E-DUP"
           ("duplicate helper '" ^ n ^ "'")
           (match prog.fns with
           | f :: _ -> f.fn_span
           | [] ->
               D.
                 {
                   filename = prog.source_path;
                   line_start = 1;
                   line_end = 1;
                   col_start = 0;
                   col_end = 0;
                 }))
  | None -> ());
  (* Unknown callees. *)
  let known f = List.exists (fun d -> d.fn_name = f) prog.fns in
  let check_calls what e =
    List.iter
      (fun f ->
        if not (known f) then
          push
            (err "CIR-E-UNBOUND"
               ("call to unknown helper '" ^ f ^ "' in " ^ what)
               (span_of_expr e)))
      (calls_in_expr e)
  in
  List.iter (fun f -> check_calls ("helper '" ^ f.fn_name ^ "'") f.fn_body) prog.fns;
  check_calls "validator body" prog.body;
  (* Cycle detection over known helpers. *)
  let edges =
    List.map
      (fun f ->
        let edge n =
          known n && not (allow_self_recursion && String.equal f.fn_name n)
        in
        (f.fn_name, List.filter edge (calls_in_expr f.fn_body)))
      prog.fns
  in
  (* Memoised DFS (black set): without it, visit re-explores shared
     callees on every path, which is exponential on deep DAG-shaped
     helper graphs (e.g. a 60-deep doubling call chain). *)
  let visited = Hashtbl.create 32 in
  let rec visit stack name =
    if Hashtbl.mem visited name then ()
    else if List.mem name stack then
      let cycle = String.concat " -> " (List.rev (name :: stack)) in
      push
        (err "CIR-E-CYCLE"
           ("cyclic helper call graph: " ^ cycle)
           (match List.find_opt (fun f -> f.fn_name = name) prog.fns with
           | Some f -> f.fn_span
           | None ->
               D.
                 {
                   filename = prog.source_path;
                   line_start = 1;
                   line_end = 1;
                   col_start = 0;
                   col_end = 0;
                 }))
    else
      match List.assoc_opt name edges with
      | None -> ()
      | Some callees ->
          List.iter (visit (name :: stack)) callees;
          Hashtbl.replace visited name ()
  in
  List.iter (fun f -> visit [] f.fn_name) prog.fns;
  (* Type agreement. *)
  let cx_of env = { prog; env; errors } in
  let penv = prog.script_params in
  List.iter
    (fun f ->
      let cx = cx_of (f.fn_params @ penv) in
      let t = infer cx f.fn_body in
      if not (equal_ty t f.fn_return) then
        push
          (err "CIR-E-TYPE"
             ("helper '" ^ f.fn_name ^ "' body type mismatch")
             f.fn_span))
    prog.fns;
  let cx = cx_of penv in
  let tb = infer cx prog.body in
  if not (equal_ty tb TUnit) then
    push
      (err "CIR-E-TYPE" "validator body must have type TUnit"
         (span_of_expr prog.body));
  (* Purpose legality: purpose-specific expressions are legal under the
     fixed [program.purpose] or inside the matching [EDispatch] arm. *)
  let module SC = Cabol_kernel.Script_context in
  let rec legal allowed e =
    let gate purposes what sp =
      let fixed =
        match prog.purpose with
        | Some p -> List.mem p purposes
        | None -> false
      in
      if not (fixed || List.exists (fun p -> List.mem p allowed) purposes)
      then
        push
          (err "CIR-E-PURPOSE"
             (what ^ " is only legal under "
             ^ String.concat "/" (List.map SC.purpose_to_string purposes)
             ^ " purpose")
             sp)
    in
    let txout_legality p =
      List.iter (legal allowed) (txout_payloads p)
    in
    match e with
    | EInt _ | EBytes _ | EBool _ | EUnit _ | EVar _ | ETxFee _ | ETxId _
    | EScriptContext _ | EScriptInfo _ | EScriptSubject _ | EValidTime _ | EEndpoint _ | EReject _ | ERedeemer _ | ETxCerts _
    | ETxVotes _ | ETxProposals _ | ETxMintData _ | ETxInputs _
    | ETxRefInputs _ | ETxOutputs _ | ETxWithdrawals _ | ETxSignatories _
    | ETxRedeemers _ | ETxDatums _ | EListNil _ ->
        ()
    | ETxDatumLookup (e, _) | ETxRedeemerLookup (e, _) | EMapKeys (e, _)
    | EMapEntries (e, _) | EListRev (e, _) ->
        legal allowed e
    | EListCons (a, b, _) | EListAt (a, b, _) | EMapAt (a, b, _) ->
        legal allowed a; legal allowed b
    | EMatchList (s, _) ->
        legal allowed s.ml_list;
        legal allowed s.ml_nil;
        legal allowed s.ml_cons
    | EFoldTree (s, _) ->
        legal allowed s.ft_root;
        List.iter (fun (a : tree_arm) -> legal allowed a.ta_body) s.ft_arms
    | EOwnTxOutRef sp -> gate [ SC.Spending ] "EOwnTxOutRef" sp
    | EOwnScriptHash sp -> gate [ SC.Spending ] "EOwnScriptHash" sp
    | EDatum (_, sp) -> gate [ SC.Spending ] "EDatum" sp
    | EScriptInfoArg (a, sp) -> (
        match a with
        | SICert -> gate [ SC.Certifying ] "EScriptInfoArg SICert" sp
        | SIProposal -> gate [ SC.Proposing ] "EScriptInfoArg SIProposal" sp
        | SIVoter -> gate [ SC.Voting ] "EScriptInfoArg SIVoter" sp
        | SISpendingDatum ->
            gate [ SC.Spending ] "EScriptInfoArg SISpendingDatum" sp
        | SIRewardCred ->
            gate [ SC.Rewarding ] "EScriptInfoArg SIRewardCred" sp
        | SICertIndex ->
            gate [ SC.Certifying ] "EScriptInfoArg SICertIndex" sp
        | SIProposalIndex ->
            gate [ SC.Proposing ] "EScriptInfoArg SIProposalIndex" sp)
    | ELet (_, _, b, body, _) -> legal allowed b; legal allowed body
    | ECall (_, args, _) -> List.iter (legal allowed) args
    | EHalt (a, _) | EUnop (_, a, _) -> legal allowed a
    | EBinop (_, a, b, _) -> legal allowed a; legal allowed b
    | ETernop (_, a, b, c, _) ->
        legal allowed a;
        legal allowed b;
        legal allowed c
    | EIf (c, t, f, _) -> legal allowed c; legal allowed t; legal allowed f
    | EDispatch (arms, sp) -> (
        (match arms with
        | [] ->
            push
              (err "CIR-E-ARITY"
                 "EDispatch needs at least one purpose arm" sp)
        | _ -> ());
        let seen = ref [] in
        List.iter
          (fun (a : dispatch_arm) ->
            (if List.mem a.dispatch_purpose !seen then
               push
                 (err "CIR-E-DUP"
                    ("duplicate EDispatch arm for purpose '"
                   ^ SC.purpose_to_string a.dispatch_purpose
                   ^ "'")
                    (span_of_expr a.dispatch_body));
             seen := a.dispatch_purpose :: !seen);
            (match prog.purpose with
            | Some p when not (SC.purpose_equal p a.dispatch_purpose) ->
                push
                  (err "CIR-E-PURPOSE"
                     ("EDispatch arm for '"
                     ^ SC.purpose_to_string a.dispatch_purpose
                     ^ "' disagrees with program purpose '"
                     ^ SC.purpose_to_string p
                     ^ "'")
                     (span_of_expr a.dispatch_body))
            | _ -> ());
            legal (a.dispatch_purpose :: allowed) a.dispatch_body)
          arms)
    | EMakeRecord (_, fs, _) -> List.iter (legal allowed) fs
    | EProject (r, _, _) -> legal allowed r
    | EMakeVariant (_, _, fs, _) -> List.iter (legal allowed) fs
    | EMatchVariant (r, arms, _) ->
        legal allowed r;
        List.iter (fun a -> legal allowed a.arm_body) arms
    | EFence (_, d, _) -> legal allowed d
    | ETxOutProj (p, r, _) -> legal allowed r; txout_legality p
    | ETxInProj (p, r, _) -> (
        legal allowed r;
        match p with
        | InTxOut q -> txout_legality q
        | _ -> ())
    | EWithdrawOf (c, _) -> legal allowed c
    | EMintQty (a, b, _) -> legal allowed a; legal allowed b
    | EListLen (r, _) -> legal allowed r
    | EDataKind (r, _) -> legal allowed r
    | EListMem (a, b, _) -> legal allowed a; legal allowed b
    | EFold (s, _) -> (
        (match s.fold_coll with
        | UserList r -> legal allowed r
        | _ -> ());
        legal allowed s.fold_acc_init;
        (match s.fold_pred with
        | Some p -> legal allowed p
        | None -> ());
        legal allowed s.fold_body)
    | EFindUnique (s, _) -> (
        (match s.find_coll with
        | UserList r -> legal allowed r
        | _ -> ());
        legal allowed s.find_pred;
        legal allowed s.find_body)
    | EMapLookup (m, key, _) -> legal allowed m; legal allowed key
    | EForRange (s, _) ->
        legal allowed s.for_lo;
        legal allowed s.for_hi;
        legal allowed s.for_acc_init;
        Option.iter (legal allowed) s.for_stop;
        legal allowed s.for_body
    | EMapFold (s, _) ->
        legal allowed s.map_fold_map;
        legal allowed s.map_fold_acc_init;
        legal allowed s.map_fold_body
    | EValueQty (v, a, b, _) ->
        legal allowed v; legal allowed a; legal allowed b
    | EValueLovelace (v, _) -> legal allowed v
    | ERequire (c, _) -> legal allowed c
  in
  List.iter (fun f -> legal [] f.fn_body) prog.fns;
  legal [] prog.body;
  match List.rev !errors with
  | [] -> Ok ()
  | ds -> Error ds

let unconditional_accept_warning prog =
  match prog.purpose with
  | Some _ -> None
  | None ->
      if is_trivially_true prog.body then
        Some
          (D.warning ~code:"CIR-W-R1R2"
             ~message:
               "validator with no purpose accepts unconditionally \
                (R1/R2 review required)"
             ~primary:(span_of_expr prog.body)
             ~origin:D.Lowering
             ~language_id:(effective_language_id prog) ())
      else None

(** Single lowering path [Cardano_ir] → [Cps_ast] →
    [Compile.compile_from_cps] under [Backend_input.No_fields] is
    implemented in [Cardano_ir_lower] (OCaml forbids cyclic compilation
    units, so the entry point lives there as [Cardano_ir_lower.compile];
    see its interface). *)
