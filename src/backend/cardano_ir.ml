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
  | AppendBytes | ConsByte | IndexByte | BitAnd | BitOr | BitXor

type unop =
  | Neg | Not
  | ByteLength
  | ComplementBytes
  | Sha2_256 | Sha3_256 | Blake2b_256 | Blake2b_224 | Keccak_256
  | EncodeData of ty
  | DecodeData of ty
  | SerialiseData

type ternop =
  | MulDiv | SliceBytes | VerifyEd25519 | VerifyEcdsaSecp256k1
  | VerifySchnorrSecp256k1

type scriptinfo_arg =
  | SICert
  | SIProposal

type time_fence =
  | StartsAtOrAfter | StartsAfter | EndsBefore | EndsAtOrBefore

type collection =
  | TxInputs | TxRefInputs | TxOutputs | TxSignatories | TxMintFlattened
  | TxWithdrawals | TxCerts | TxVotes | TxProposals
  | UserList of expr

and txout_proj =
  | OutPaymentPkh | OutScriptHash
  | OutPaysPkh of expr | OutPaysScript of expr
  | OutAddressData | OutLovelace
  | OutAsset of { policy : expr; token : expr }
  | OutInlineDatum | OutHasInlineDatum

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
  | EScriptSubject of span
  | EScriptInfoArg of scriptinfo_arg * span
  | ETxInProj of txin_proj * expr * span
  | ETxFee of span
  | ETxId of span
  | EWithdrawOf of expr * span
  | EMintQty of expr * expr * span
  | EListLen of expr * span
  | EListMem of expr * expr * span
  | EValidTime of span
  | EFence of time_fence * expr * span
  | ETxOutProj of txout_proj * expr * span
  | EFold of fold_spec * span
  | EFindUnique of find_spec * span
  | EMapLookup of expr * expr * span
  | ERequire of expr * span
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
  purpose : Cabol_kernel.Script_context.purpose option;
  script_params : (string * ty) list;
  check_policy : check_policy;
  source_path : string;
  fns : fn_decl list;
  body : expr;
}

module D = Diagnostic

let err code message primary =
  D.error ~code ~message ~primary ~origin:D.Lowering
    ~language_id:"cardano-ir" ()

let rec equal_ty a b =
  match (a, b) with
  | TUnit, TUnit | TBool, TBool | TInt, TInt | TBytes, TBytes
  | THash28, THash28 | THash32, THash32 | TAssetName, TAssetName
  | TPosixTime, TPosixTime | TOpaqueData, TOpaqueData ->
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

let collection_elem_ty = function
  | TxInputs | TxRefInputs | TxOutputs | TxCerts | TxProposals -> TOpaqueData
  | TxWithdrawals -> TTuple [ TOpaqueData; TInt ]
  | TxVotes ->
      TTuple [ TOpaqueData; TMap { key = TOpaqueData; value = TOpaqueData } ]
  | TxSignatories -> TBytes
  | TxMintFlattened -> TOpaqueData
  | UserList _ -> TOpaqueData

let find_fn prog name = List.find_opt (fun f -> f.fn_name = name) prog.fns

let span_of_expr = function
  | EInt (_, s) | EBytes (_, s) | EBool (_, s) | EUnit s | EVar (_, s)
  | ELet (_, _, _, _, s) | ECall (_, _, s) | EUnop (_, _, s)
  | EBinop (_, _, _, s) | ETernop (_, _, _, _, s) | EIf (_, _, _, s)
  | EMakeRecord (_, _, s) | EProject (_, _, s) | EMakeVariant (_, _, _, s)
  | EOwnTxOutRef s | EOwnScriptHash s | EDatum (_, s) | ERedeemer (_, s)
  | EScriptSubject s | EScriptInfoArg (_, s) | ETxFee s | ETxId s
  | EValidTime s | EFence (_, _, s) | ETxOutProj (_, _, s)
  | ETxInProj (_, _, s) | EWithdrawOf (_, s) | EMintQty (_, _, s)
  | EListLen (_, s) | EListMem (_, _, s) | EFold (_, s) | EFindUnique (_, s)
  | EMapLookup (_, _, s) | ERequire (_, s) | EReject (_, _, s) ->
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
  cx.errors := err code message sp :: !(cx.errors)

(** Types that compare freely: equal, both [Data]-represented, both
    bytes-like or both int-like. *)
let eq_compatible ta tb =
  equal_ty ta tb
  || (is_data_ty ta && is_data_ty tb)
  || (is_bytes_like ta && is_bytes_like tb)
  || (is_int_like ta && is_int_like tb)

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
  | EDatum (ty, _) -> ty
  | ERedeemer (ty, _) -> ty
  | EScriptSubject _ -> TOpaqueData
  | EScriptInfoArg _ -> TOpaqueData
  | ETxFee _ -> TInt
  | ETxId _ -> THash32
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
  | Sha2_256 | Sha3_256 | Blake2b_256 | Blake2b_224 | Keccak_256 ->
      ignore (need_bytes "hash");
      TBytes
  | EncodeData ty ->
      if not (equal_ty ta ty) then
        error cx "CIR-E-TYPE" "EncodeData argument type mismatch" sp;
      TOpaqueData
  | DecodeData ty ->
      if not (is_data_ty ta) then
        error cx "CIR-E-TYPE" "DecodeData needs a Data value" sp;
      ty
  | SerialiseData ->
      if not (is_data_ty ta) then
        error cx "CIR-E-TYPE" "SerialiseData needs a Data value" sp;
      TBytes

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
  | Lt | Lte | Gt | Gte ->
      if not (is_int_like ta && is_int_like tb) then
        error cx "CIR-E-TYPE" "comparison needs TInt/TPosixTime" sp
  | And | Or ->
      if not (equal_ty ta TBool && equal_ty tb TBool) then
        error cx "CIR-E-TYPE" "logic needs TBool" sp
  | AppendBytes ->
      if not (is_bytes_like ta && is_bytes_like tb) then
        error cx "CIR-E-TYPE" "AppendBytes needs bytes" sp
  | ConsByte ->
      if not (is_int_like ta && is_bytes_like tb) then
        error cx "CIR-E-TYPE" "ConsByte needs (TInt, bytes)" sp
  | IndexByte ->
      if not (is_bytes_like ta && is_int_like tb) then
        error cx "CIR-E-TYPE" "IndexByte needs (bytes, TInt)" sp
  | BitAnd | BitOr | BitXor ->
      if not (is_bytes_like ta && is_bytes_like tb) then
        error cx "CIR-E-TYPE" "bitwise ops need bytes" sp);
  match op with
  | Add | Sub | Mul | Div | Quot | Rem | Mod | IndexByte -> TInt
  | Eq | Neq | Lt | Lte | Gt | Gte | And | Or -> TBool
  | AppendBytes | ConsByte | BitAnd | BitOr | BitXor -> TBytes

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
        error cx "CIR-E-TYPE" "verify needs (bytes, bytes, bytes)" sp);
  match op with
  | MulDiv -> TInt
  | SliceBytes -> TBytes
  | VerifyEd25519 | VerifyEcdsaSecp256k1 | VerifySchnorrSecp256k1 -> TBool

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
    | EOwnScriptHash _ | EDatum _ | ERedeemer _ | EScriptSubject _
    | EScriptInfoArg _ | ETxFee _ | ETxId _ | EValidTime _ ->
        ()
    | ELet (_, _, b, body, _) -> go b; go body
    | ECall (f, args, _) ->
        acc := f :: !acc;
        List.iter go args
    | EUnop (_, a, _) -> go a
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
    | EOwnScriptHash _ | EDatum _ | ERedeemer _ | EScriptSubject _
    | EScriptInfoArg _ | ETxFee _ | ETxId _ | EValidTime _ | EReject _ ->
        ()
    | ELet (x, _, b, body, sp) -> add x sp; go b; go body
    | ECall (_, args, _) -> List.iter go args
    | EUnop (_, a, _) -> go a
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

let validate prog =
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
      (fun f -> (f.fn_name, List.filter known (calls_in_expr f.fn_body)))
      prog.fns
  in
  let rec visit stack name =
    if List.mem name stack then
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
      | Some callees -> List.iter (visit (name :: stack)) callees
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
    | EScriptSubject _ | EValidTime _ | EReject _ | ERedeemer _ ->
        ()
    | EOwnTxOutRef sp -> gate [ SC.Spending ] "EOwnTxOutRef" sp
    | EOwnScriptHash sp -> gate [ SC.Spending ] "EOwnScriptHash" sp
    | EDatum (_, sp) -> gate [ SC.Spending ] "EDatum" sp
    | EScriptInfoArg (a, sp) -> (
        match a with
        | SICert -> gate [ SC.Certifying ] "EScriptInfoArg SICert" sp
        | SIProposal -> gate [ SC.Proposing ] "EScriptInfoArg SIProposal" sp)
    | ELet (_, _, b, body, _) -> legal allowed b; legal allowed body
    | ECall (_, args, _) -> List.iter (legal allowed) args
    | EUnop (_, a, _) -> legal allowed a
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
             ~origin:D.Lowering ~language_id:"cardano-ir" ())
      else None

(** Single lowering path [Cardano_ir] → [Cps_ast] →
    [Compile.compile_from_cps] under [Backend_input.No_fields] is
    implemented in [Cardano_ir_lower] (OCaml forbids cyclic compilation
    units, so the entry point lives there as [Cardano_ir_lower.compile];
    see its interface). *)
