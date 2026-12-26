(** Karda checker: shapes, ranks and static Struct-of-Arrays fusion.

    Elaborates the K surface ({!Karda_ast}) straight to
    [Cabol_backend.Cardano_ir] expressions. Ledger vectors never exist at
    run time: [tx.out.lovelace], [tx.sigs], ... are {e symbolic columns} of a
    ledger collection, and every consumer fuses into one pass over it:

    - [+/ col * mask] becomes one [EFold] (mask = fold predicate);
    - [(tx.sigs ? who) < #tx.sigs] becomes one membership [EFold];
    - [& mask] is a symbolic index set; under the guard [1 = #idx] the
      unique index [*idx] and every [col @ ci] fuse into one
      [EFindUnique] (no intermediate index list);
    - [xs @ & mask] is the masked vector, consumed by the same folds.

    Evaluation is statically terminating: every loop is a structural fold
    over a ledger collection. *)

open Karda_ast
module IR = Cabol_backend.Cardano_ir
module D = Cabol_backend.Diagnostic

(* ------------------------------------------------------------------ *)
(* Types of the K surface                                              *)
(* ------------------------------------------------------------------ *)

let type_of_symbol = function
  | "int" -> Some IR.TInt
  | "bool" -> Some IR.TBool
  | "bytes" -> Some IR.TBytes
  | "asset" -> Some IR.TAssetName
  | "pkh" | "bytes28" -> Some IR.THash28
  | "bytes32" -> Some IR.THash32
  | "posix" -> Some IR.TPosixTime
  | "data" -> Some IR.TOpaqueData
  | "unit" -> Some IR.TUnit
  | _ -> None

let rec show_ty = function
  | IR.TUnit -> "unit"
  | TBool -> "bool"
  | TInt -> "int"
  | TBytes -> "bytes"
  | THash28 -> "pkh"
  | THash32 -> "bytes32"
  | TAssetName -> "asset"
  | TPosixTime -> "posix"
  | TOption { elem; _ } -> "option[" ^ show_ty elem ^ "]"
  | TList t -> "list[" ^ show_ty t ^ "]"
  | TMap { key; value } -> "map[" ^ show_ty key ^ ";" ^ show_ty value ^ "]"
  | TTuple ts -> "(" ^ String.concat ";" (List.map show_ty ts) ^ ")"
  | TRecord { name; _ } -> name
  | TVariant { name; _ } -> name
  | TOpaqueData -> "data"
  | TBlsG1 -> "blsg1"
  | TBlsG2 -> "blsg2"
  | TBlsMlResult -> "blsml"

(** A [constr[tag; fields]] codec: an unnamed product (a variant arm until
    the surrounding binding names it). *)
type constr = { c_tag : int; c_fields : (string * IR.ty) list }

(* ------------------------------------------------------------------ *)
(* Symbolic ledger columns                                             *)
(* ------------------------------------------------------------------ *)

type col =
  | C_lovelace
  | C_pkh
  | C_script
  | C_datum
  | C_hasdatum
  | C_addr
  | C_ref  (** Input out-ref [Data]. *)
  | C_txid  (** Input out-ref transaction id (32 bytes). *)
  | C_ix  (** Input out-ref output index. *)
  | C_out  (** Input resolved [TxOut] [Data] ([tx.in.out]/[tx.ref.out]). *)
  | C_elem  (** The element itself ([tx.sigs]). *)
  | C_mint_pol
  | C_mint_tok
  | C_mint_qty
  | C_t0  (** First tuple component ([tx.wdrl.cred]). *)
  | C_t1
  | C_dh  (** Output datum hash ([tx.out.dh], [THash32]). *)
  | C_val  (** Output raw Value map ([tx.out.val], nested asset map). *)
  | C_dkind
      (** Output datum variant ([tx.out.dkind]): 0 none, 1 hash, 2 inline.
          Never aborts. *)
  | C_dhb
      (** Output datum hash as bytes ([tx.out.dhb]): the hash when the
          output carries one, the empty byte string otherwise. Never aborts
          (unlike the strict [tx.out.dh]). *)
  | C_rscript
      (** Output reference-script hash as bytes ([tx.out.rscript]): the
          script hash when present, the empty byte string otherwise. *)

type velem =
  | VCol of col
  | VAsset of IR.expr * IR.expr  (** [tx.out.asset . (pol;tok)]. *)
  | VLit of IR.expr * IR.ty  (** Broadcast scalar. *)
  | VBin of IR.binop * velem * velem * span
  | VNot of velem * span
  | VPays of [ `Pkh | `Script ] * IR.expr * span
      (** [tx.out.pkh = who]: the payment credential is that key. *)
  | VDecode of IR.ty * velem * span  (** [Codec $ col]. *)
  | VMap of velem * string * IR.ty * IR.expr * IR.ty
      (** [VMap (inner, var, var_ty, body, body_ty)]: [f' inner]. *)

type vec = {
  vc : IR.collection;
  ve : velem;
  vpreds : velem list;  (** Filter masks from [xs @ & mask]. *)
  vkey : string;  (** Column name, for the membership pattern. *)
}

type idx = { iid : int; ic : IR.collection; ipred : velem }
type refine = { r_arm : IR.variant_arm; r_vars : (string * string * IR.ty) list }
type bound = Lo | Hi

(** A multi-purpose dispatch arm under construction: the purpose, the
    datum codec (spending arms only), the redeemer codec and the arm
    lambda. Lowers to one [Cardano_ir.dispatch_arm]. *)
type arm_spec = {
  a_purpose : Cabol_kernel.Script_context.purpose;
  a_datum : IR.ty option;
  a_redeemer : IR.ty option;
  a_ps : string list;
  a_body : expr list;
  a_span : span;
}

type kv =
  | KS of IR.expr * IR.ty
  | KV of vec
  | KIdx of idx
  | KUniq of string * string * IR.collection  (** Element var, index var. *)
  | KArm of arm_spec
  | KDispatch of arm_spec list
  | KListCount of {
      lc_expr : IR.expr;
      lc_ty : IR.ty;
      lc_name : string option;
    }
  | KListFind of {
      lf_expr : IR.expr;
      lf_ty : IR.ty;
      lf_elem : IR.expr;
      lf_name : string option;
    }
  | KTx
  | KTxPath of string list
  | KAssetCol of IR.collection
  | KBound of bound
  | KType of IR.ty
  | KConstr of constr
  | KFn of string list * expr list * span
  | KSyms of string list
  | KFind of vec * IR.expr * IR.ty
  | KCount of vec
  | KScan of vec
  | KNs of string list  (** [PlutusV3.<path>]. *)
  | KAst of expr  (** An unelaborated literal, typed by its use site. *)

type cx = {
  env : (string * kv) list;
  globals : (string * kv) list;
  refs : (string * refine) list;
  guards : (int * (string * string * IR.collection)) list;
  frame : (string * IR.ty * IR.expr) list ref;
  fresh : int ref;
  (** Static higher-order specialization registry: monomorphised
      [H__spec_<n>] declarations plus the in-progress/done keys that
      keep specialization terminating (a recursive higher-order call
      falls back to inlining). Refs are shared by every [lambda_cx]
      copy, so one registry serves a whole elaboration. *)
  spec_fns : IR.fn_decl list ref;
  spec_done : (string * (string * IR.ty)) list ref;
  spec_busy : string list ref;
  spec_counter : int ref;
  share_reductions : bool;
}

let fresh cx base =
  incr cx.fresh;
  Printf.sprintf "k_%s_%d" base !(cx.fresh)

let err ?help code sp msg = refuse ?help code sp msg
let is_int ty = IR.is_int_like ty
let mk_int sp n = IR.EInt (Z.of_int n, sp)

(** Equality compatibility for map keys: the backend rule (equal types,
    both Data, both bytes-like, or both int-like). *)
let eq_compatible ta tb =
  IR.equal_ty ta tb
  || (IR.is_data_ty ta && IR.is_data_ty tb)
  || (IR.is_bytes_like ta && IR.is_bytes_like tb)
  || (is_int ta && is_int tb)

let elem_ty_of = function
  | IR.UserList _ -> IR.TOpaqueData
  | c -> IR.collection_elem_ty c

(** The canonical multi-asset Value shape ([CurrencySymbol, [TokenName,
    Integer]]); mirrors [Cardano_ir.value_ty] without touching the
    shared backend. *)
let value_ty =
  IR.TMap
    { key = IR.TBytes; value = IR.TMap { key = IR.TBytes; value = IR.TInt } }

let col_ty coll c =
  match (c, elem_ty_of coll) with
  | C_lovelace, _ | C_mint_qty, _ -> IR.TInt
  | C_pkh, _ -> IR.TBytes
  | C_txid, _ -> IR.THash32
  | C_ix, _ -> IR.TInt
  | C_script, _ -> IR.THash28
  | (C_datum | C_addr | C_ref | C_out), _ -> IR.TOpaqueData
  | C_hasdatum, _ -> IR.TBool
  | C_mint_pol, _ -> IR.THash28
  | C_mint_tok, _ -> IR.TAssetName
  | C_t0, IR.TTuple (a :: _) -> a
  | C_t1, IR.TTuple (_ :: b :: _) -> b
  | (C_t0 | C_t1), t -> t
  | C_elem, t -> t
  | C_dh, _ -> IR.THash32
  | C_dkind, _ -> IR.TInt
  | (C_dhb | C_rscript), _ -> IR.TBytes
  | C_val, _ -> value_ty

let rec velem_ty coll = function
  | VCol c -> col_ty coll c
  | VAsset _ -> IR.TInt
  | VLit (_, t) -> t
  | VNot _ | VPays _ -> IR.TBool
  | VDecode (t, _, _) -> t
  | VMap (_, _, _, _, t) -> t
  | VBin (op, a, b, _) -> (
      match op with
      | IR.Add | Sub | Mul | Div | Quot | Rem | Mod ->
          if op = IR.Mul && velem_ty coll a = IR.TBool && velem_ty coll b = IR.TBool
          then IR.TBool
          else IR.TInt
      | IR.BitAnd | BitOr | BitXor -> IR.TBytes
      | _ -> IR.TBool)

(* ------------------------------------------------------------------ *)
(* Lowering a symbolic column element to a Cardano_ir expression        *)
(* ------------------------------------------------------------------ *)

let t_txin =
  IR.TRecord
    { name = "TxInInfo"; constr_tag = 0; arity = IR.Exact_arity;
      fields = [ ("ref", IR.TOpaqueData); ("out", IR.TOpaqueData) ] }

let t_mint =
  IR.TRecord
    { name = "MintEntry"; constr_tag = 0; arity = IR.Exact_arity;
      fields =
        [ ("policy", IR.THash28); ("token", IR.TAssetName); ("qty", IR.TInt) ] }

let t_outref =
  IR.TRecord
    { name = "TxOutRef"; constr_tag = 0; arity = IR.Exact_arity;
      fields = [ ("txid", IR.THash32); ("ix", IR.TInt) ] }

(** A [TxOut] as four opaque fields (address, value, datum, reference
    script), for the non-aborting datum and reference-script views. *)
let t_txout4 =
  IR.TRecord
    { name = "TxOut"; constr_tag = 0; arity = IR.Exact_arity;
      fields =
        [ ("addr", IR.TOpaqueData); ("value", IR.TOpaqueData);
          ("datum", IR.TOpaqueData); ("rscript", IR.TOpaqueData) ] }

(** [DatumHash h] ([Constr 1 [B h]]) and [Just h] ([Constr 0 [B h]]) as
    one-bytes-field records; decoded only under a tag test. *)
let t_hash_box tag =
  IR.TRecord
    { name = "HashBox"; constr_tag = tag; arity = IR.Exact_arity;
      fields = [ ("h", IR.TBytes) ] }

let txout_of coll e sp =
  match coll with
  | IR.TxInputs | IR.TxRefInputs ->
      IR.EProject (IR.EUnop (IR.DecodeData t_txin, e, sp), 1, sp)
  | _ -> e

let as_int sp e ty =
  if ty = IR.TBool then IR.EIf (e, mk_int sp 1, mk_int sp 0, sp) else e

let rec lower_velem coll ve (e : IR.expr) : IR.expr =
  let sp = IR.span_of_expr e in
  let out p = IR.ETxOutProj (p, txout_of coll e sp, sp) in
  match ve with
  | VCol C_lovelace -> out IR.OutLovelace
  | VCol C_pkh -> out IR.OutPaymentPkh
  | VCol C_script -> out IR.OutScriptHash
  | VCol C_datum -> out IR.OutInlineDatum
  | VCol C_hasdatum -> out IR.OutHasInlineDatum
  | VCol C_dh -> out IR.OutDatumHash
  | VCol C_val -> out IR.OutValueData
  | VCol C_dkind ->
      (* The tag of the datum field: 0 NoOutputDatum, 1 OutputDatumHash,
         2 OutputDatum. *)
      IR.EUnop
        ( IR.UnConstrTag,
          IR.EProject (IR.EUnop (IR.DecodeData t_txout4, txout_of coll e sp, sp), 2, sp),
          sp )
  | VCol C_dhb ->
      let o = IR.EVar ("kd_o", sp) in
      let d = IR.EProject (o, 2, sp) in
      IR.ELet
        ( "kd_o", t_txout4,
          IR.EUnop (IR.DecodeData t_txout4, txout_of coll e sp, sp),
          IR.EIf
            ( IR.EBinop (IR.Eq, IR.EUnop (IR.UnConstrTag, d, sp), mk_int sp 1, sp),
              IR.EProject (IR.EUnop (IR.DecodeData (t_hash_box 1), d, sp), 0, sp),
              IR.EBytes (Bytes.empty, sp), sp ),
          sp )
  | VCol C_rscript ->
      let o = IR.EVar ("kd_o", sp) in
      let r = IR.EProject (o, 3, sp) in
      IR.ELet
        ( "kd_o", t_txout4,
          IR.EUnop (IR.DecodeData t_txout4, txout_of coll e sp, sp),
          IR.EIf
            ( IR.EBinop (IR.Eq, IR.EUnop (IR.UnConstrTag, r, sp), mk_int sp 0, sp),
              IR.EProject (IR.EUnop (IR.DecodeData (t_hash_box 0), r, sp), 0, sp),
              IR.EBytes (Bytes.empty, sp), sp ),
          sp )
  | VCol C_addr -> out IR.OutAddressData
  | VCol C_ref -> IR.EProject (IR.EUnop (IR.DecodeData t_txin, e, sp), 0, sp)
  | VCol C_out -> IR.ETxInProj (IR.InOutput, e, sp)
  | VCol C_txid | VCol C_ix ->
      let ref_data = IR.EProject (IR.EUnop (IR.DecodeData t_txin, e, sp), 0, sp) in
      IR.EProject
        ( IR.EUnop (IR.DecodeData t_outref, ref_data, sp),
          (if ve = VCol C_txid then 0 else 1),
          sp )
  | VCol C_elem -> e
  | VCol C_mint_pol -> IR.EProject (IR.EUnop (IR.DecodeData t_mint, e, sp), 0, sp)
  | VCol C_mint_tok -> IR.EProject (IR.EUnop (IR.DecodeData t_mint, e, sp), 1, sp)
  | VCol C_mint_qty -> IR.EProject (IR.EUnop (IR.DecodeData t_mint, e, sp), 2, sp)
  | VCol C_t0 -> IR.EProject (e, 0, sp)
  | VCol C_t1 -> IR.EProject (e, 1, sp)
  | VAsset (pol, tok) ->
      IR.ETxOutProj (IR.OutAsset { policy = pol; token = tok }, txout_of coll e sp, sp)
  | VLit (x, _) -> x
  | VPays (`Pkh, who, s) -> IR.ETxOutProj (IR.OutPaysPkh who, txout_of coll e s, s)
  | VPays (`Script, h, s) -> IR.ETxOutProj (IR.OutPaysScript h, txout_of coll e s, s)
  | VNot (a, s) -> IR.EUnop (IR.Not, lower_velem coll a e, s)
  | VDecode (t, a, s) -> IR.EUnop (IR.DecodeData t, lower_velem coll a e, s)
  | VBin (op, a, b, s) -> (
      let ta = velem_ty coll a and tb = velem_ty coll b in
      let la = lower_velem coll a e and lb = lower_velem coll b e in
      match op with
      | IR.Mul when ta = IR.TBool && tb = IR.TBool -> IR.EBinop (IR.And, la, lb, s)
      | IR.Lt | IR.Lte | IR.Gt | IR.Gte
        when IR.is_bytes_like ta && IR.is_bytes_like tb ->
          (* Bytewise order over a vector: direct lexicographic
             [PlessThanByteString] etc. (IR-1), for strings of any
             length. *)
          IR.EBinop (op, la, lb, s)
      | IR.Add | Sub | Mul | Div | Quot | Rem | Mod ->
          IR.EBinop (op, as_int s la ta, as_int s lb tb, s)
      | _ -> IR.EBinop (op, la, lb, s))
  | VMap (inner, var, vt, body, _) ->
      IR.ELet (var, vt, lower_velem coll inner e, body, IR.span_of_expr body)

(** Elementwise application over a vector: the element index [i] is only
    needed by scans, which pass it explicitly. *)
let and_all sp = function
  | [] -> None
  | p :: ps -> Some (List.fold_left (fun a b -> IR.EBinop (IR.And, a, b, sp)) p ps)

let rec split_mask sp coll ve : velem list * velem =
  match ve with
  | VBin (IR.Mul, a, b, _)
    when velem_ty coll b = IR.TBool && velem_ty coll a <> IR.TBool ->
      let ps, body = split_mask sp coll a in
      (b :: ps, body)
  | VBin (IR.Mul, a, b, _)
    when velem_ty coll a = IR.TBool && velem_ty coll b <> IR.TBool ->
      let ps, body = split_mask sp coll b in
      (a :: ps, body)
  | _ when velem_ty coll ve = IR.TBool -> ([ ve ], VLit (mk_int sp 1, IR.TInt))
  | _ -> ([], ve)

(** One fold over [coll]: [body ~acc ~elem] builds the new accumulator. *)
let mk_fold cx sp (v : vec) ~acc_ty ~init ~(extra_preds : velem list)
    ~(body : acc:IR.expr -> elem:IR.expr -> IR.expr) =
  let acc = fresh cx "a" and el = fresh cx "e" and ix = fresh cx "i" in
  let ev = IR.EVar (el, sp) in
  let preds =
    List.map (fun p -> lower_velem v.vc p ev) (v.vpreds @ extra_preds)
  in
  IR.EFold
    ( { fold_coll = v.vc; fold_acc_ty = acc_ty; fold_acc_init = init;
        fold_acc = acc; fold_elem = el; fold_index = ix;
        fold_pred = and_all sp preds;
        fold_body = body ~acc:(IR.EVar (acc, sp)) ~elem:ev },
      sp )

let sum_vec cx sp (v : vec) : IR.expr =
  let ps, body = split_mask sp v.vc v.ve in
  mk_fold cx sp v ~acc_ty:IR.TInt ~init:(mk_int sp 0) ~extra_preds:ps
    ~body:(fun ~acc ~elem ->
      IR.EBinop (IR.Add, acc, lower_velem v.vc body elem, sp))

let count_vec cx sp (v : vec) : IR.expr =
  mk_fold cx sp v ~acc_ty:IR.TInt ~init:(mk_int sp 0) ~extra_preds:[]
    ~body:(fun ~acc ~elem:_ -> IR.EBinop (IR.Add, acc, mk_int sp 1, sp))

let exists_vec cx sp (v : vec) (y : IR.expr) : IR.expr =
  mk_fold cx sp v ~acc_ty:IR.TBool ~init:(IR.EBool (false, sp)) ~extra_preds:[]
    ~body:(fun ~acc ~elem ->
      IR.EBinop
        ( IR.Or, acc,
          IR.EBinop (IR.Eq, lower_velem v.vc v.ve elem, y, sp), sp ))

(** [&/ v] (all) and [|/ v] (any) over a Boolean vector. *)
let all_any_vec cx sp (v : vec) ~all : IR.expr =
  mk_fold cx sp v ~acc_ty:IR.TBool ~init:(IR.EBool (all, sp)) ~extra_preds:[]
    ~body:(fun ~acc ~elem ->
      IR.EBinop ((if all then IR.And else IR.Or), acc, lower_velem v.vc v.ve elem, sp))

let prod_vec cx sp (v : vec) : IR.expr =
  mk_fold cx sp v ~acc_ty:IR.TInt ~init:(mk_int sp 1) ~extra_preds:[]
    ~body:(fun ~acc ~elem ->
      IR.EBinop (IR.Mul, acc, as_int sp (lower_velem v.vc v.ve elem) (velem_ty v.vc v.ve), sp))

(** Byte-string concatenation over a ledger vector: one fused fold
    appending each element. *)
let concat_vec cx sp (v : vec) : IR.expr =
  mk_fold cx sp v ~acc_ty:IR.TBytes ~init:(IR.EBytes (Bytes.empty, sp))
    ~extra_preds:[]
    ~body:(fun ~acc ~elem ->
      IR.EBinop (IR.AppendBytes, acc, lower_velem v.vc v.ve elem, sp))

(** Fold over a user collection value ([TList]/[TMap]): the fold runs
    over [UserList e]. A list folds its elements; a map folds its
    values (field 1 of the key/value pair), so asset-quantity maps sum
    directly. Raw [Data] lists must be decoded first
    (`` Codec $ xs ``). *)
let fold_user cx sp e ty ~kind : IR.expr =
  let valv_ty =
    match ty with
    | IR.TList t -> t
    | IR.TMap { value = vt; _ } -> vt
    | _ ->
        err "KARD-E1053" sp
          "a user fold needs a decoded list or map: decode raw Data first (`Codec $ xs`)"
  in
  let need_bool what =
    if valv_ty <> IR.TBool then
      err "KARD-E1053" sp
        (Printf.sprintf "`%s` over a list/map needs Boolean elements, got %s" what
           (show_ty valv_ty))
  in
  let acc = fresh cx "a" and el = fresh cx "e" and ix = fresh cx "i" in
  let ev = IR.EVar (el, sp) in
  (* A fold over raw Data decodes each element with [UnIData] first, so
     Merkle/MPF-style tallies sum dynamic Data lists and vote/map-value
     shapes directly; Boolean folds still need real Booleans. *)
  let over_data = IR.equal_ty valv_ty IR.TOpaqueData in
  let valv =
    let raw =
      match ty with
      | IR.TMap _ -> IR.EProject (ev, 1, sp)
      | _ -> ev
    in
    if over_data then IR.EUnop (IR.UnIData, raw, sp) else raw
  in
  let need_num what =
    if (not (is_int valv_ty)) && not over_data then
      err "KARD-E1053" sp
        (Printf.sprintf "`%s` over a list/map needs integer elements, got %s" what
           (show_ty valv_ty))
  in
  let valv_bytes =
    let raw =
      match ty with
      | IR.TMap _ -> IR.EProject (ev, 1, sp)
      | _ -> ev
    in
    if over_data then IR.EUnop (IR.UnBData, raw, sp) else raw
  in
  let acc_ty, init, body =
    match kind with
    | `Sum ->
        need_num "+/";
        ( IR.TInt, mk_int sp 0,
          fun ~acc ~elem -> IR.EBinop (IR.Add, acc, elem, sp) )
    | `Prod ->
        if valv_ty <> IR.TBool then need_num "*/";
        ( IR.TInt, mk_int sp 1,
          fun ~acc ~elem -> IR.EBinop (IR.Mul, acc, as_int sp elem valv_ty, sp) )
    | `All all ->
        need_bool (if all then "&/" else "|/");
        ( IR.TBool, IR.EBool (all, sp),
          fun ~acc ~elem ->
            IR.EBinop ((if all then IR.And else IR.Or), acc, elem, sp) )
    | `Concat ->
        if (not (IR.is_bytes_like valv_ty)) && not over_data then
          err "KARD-E1053" sp
            (Printf.sprintf "`(,/)` over a list/map needs byte-string elements, got %s"
               (show_ty valv_ty));
        ( IR.TBytes, IR.EBytes (Bytes.empty, sp),
          fun ~acc ~elem ->
            let _ = elem in
            IR.EBinop (IR.AppendBytes, acc, valv_bytes, sp) )
  in
  IR.EFold
    ( { fold_coll = IR.UserList e; fold_acc_ty = acc_ty; fold_acc_init = init;
        fold_acc = acc; fold_elem = el; fold_index = ix; fold_pred = None;
        fold_body = body ~acc:(IR.EVar (acc, sp)) ~elem:valv },
      sp )

(* ------------------------------------------------------------------ *)
(* Frames: hoisted lets                                                *)
(* ------------------------------------------------------------------ *)

let wrap_lets lets (e : IR.expr) : IR.expr =
  List.fold_left
    (fun acc (x, ty, bound) ->
      IR.ELet (x, ty, bound, acc, IR.span_of_expr bound))
    e lets
(* [lets] is most-recent-first, so folding left nests earliest outermost. *)

let collect cx f =
  let saved = !(cx.frame) in
  cx.frame := [];
  let r = try f () with ex -> cx.frame := saved; raise ex in
  let lets = !(cx.frame) in
  cx.frame := saved;
  (r, lets)

let is_atom = function
  | IR.EInt _ | IR.EBytes _ | IR.EBool _ | IR.EUnit _ | IR.EVar _ -> true
  | _ -> false

(** Bind a scalar to a fresh variable in the current frame unless it is
    already an atom; returns the atom to reference. *)
let atomize cx sp (e : IR.expr) ty : IR.expr =
  if is_atom e then e
  else
    let x = fresh cx "t" in
    cx.frame := (x, ty, e) :: !(cx.frame);
    IR.EVar (x, sp)

(** Value algebra over raw [Value] maps (policy -> token -> quantity),
    built from the generic map lookup and structural folds. *)
let value_of_ir _cx sp (v : IR.expr) (pol : IR.expr) (tok : IR.expr) : IR.expr =
  let inner_m = "vo_m" and inner_q = "vo_q" in
  IR.EMatchVariant
    ( IR.EMapLookup (v, pol, sp),
      [ { IR.arm_tag = 0;
          binders = [ (inner_m, IR.TMap { key = IR.TBytes; value = IR.TInt }) ];
          arm_body =
            IR.EMatchVariant
              ( IR.EMapLookup (IR.EVar (inner_m, sp), tok, sp),
                [ { IR.arm_tag = 0; binders = [ (inner_q, IR.TInt) ];
                    arm_body = IR.EVar (inner_q, sp) };
                  { IR.arm_tag = 1; binders = []; arm_body = mk_int sp 0 } ],
                sp ) };
        { IR.arm_tag = 1; binders = []; arm_body = mk_int sp 0 } ],
      sp )

(** [a >= b] over the union of entries, in two passes: every entry of [a]
    covers [b]'s amount, and every entry of [b] is covered by [a]'s. *)
let value_geq_ir cx sp (a : IR.expr) (b : IR.expr) : IR.expr =
  let pass (x : IR.expr) (y : IR.expr) (cmp : IR.expr -> IR.expr -> IR.expr) =
    (* all (p,t,q) in x: cmp q (y(p,t)) *)
    let e1 = fresh cx "ge" and i1 = fresh cx "gi" and a1 = fresh cx "ga" in
    let e2 = fresh cx "gf" and i2 = fresh cx "gj" and a2 = fresh cx "gb" in
    let inner =
      IR.EFold
        ( { fold_coll = IR.UserList (IR.EProject (IR.EVar (e1, sp), 1, sp));
            fold_acc_ty = IR.TBool; fold_acc_init = IR.EBool (true, sp);
            fold_acc = a2; fold_elem = e2; fold_index = i2; fold_pred = None;
            fold_body =
              IR.EBinop
                ( IR.And, IR.EVar (a2, sp),
                  cmp
                    (IR.EProject (IR.EVar (e2, sp), 1, sp))
                    (value_of_ir cx sp y
                       (IR.EProject (IR.EVar (e1, sp), 0, sp))
                       (IR.EProject (IR.EVar (e2, sp), 0, sp))),
                  sp ) },
          sp )
    in
    IR.EFold
      ( { fold_coll = IR.UserList x; fold_acc_ty = IR.TBool;
          fold_acc_init = IR.EBool (true, sp); fold_acc = a1; fold_elem = e1;
          fold_index = i1; fold_pred = None;
          fold_body = IR.EBinop (IR.And, IR.EVar (a1, sp), inner, sp) },
        sp )
  in
  IR.EBinop
    ( IR.And,
      pass a b (fun q o -> IR.EBinop (IR.Gte, q, o, sp)),
      pass b a (fun q o -> IR.EBinop (IR.Lte, q, o, sp)),
      sp )

(* ------------------------------------------------------------------ *)
(* Environment helpers                                                 *)
(* ------------------------------------------------------------------ *)

let rec last_of = function [ x ] -> x | _ :: r -> last_of r | [] -> assert false

let path_key segs = String.concat "." segs

let q_words = [ "first"; "count"; "last"; "sum"; "max"; "min"; "distinct" ]

let tx_columns =
  [ "tx.sigs"; "tx.out.{pkh,script,lovelace,datum,hasdatum,addr,asset,dh,datum_hash,val,dkind,dhb,rscript}";
    "tx.in.{...,ref,txid,ix,out,dh,datum_hash,val}"; "tx.ref.{...}";
    "tx.mint.{pol,tok,qty}"; "tx.mintdata"; "tx.wdrl.{cred,lovelace}";
    "tx.votes.{voter,ballots}"; "tx.certs"; "tx.proposals";
    "tx.datums @ hash"; "tx.redeemers @ purpose"; "tx.valid.{from,before}";
    "tx.validity"; "tx.fee"; "tx.id"; "tx.spent";
    "tx.{inputs,refinputs,outputs,withdrawals{cred,lovelace},signatories,redeemers,datums} (whole ledger views)" ]

let tx_path sp (rest : string list) : kv =
  let v coll ve key = KV { vc = coll; ve; vpreds = []; vkey = key } in
  let txo coll p name =
    match p with
    | "out" when coll <> IR.TxOutputs -> v coll (VCol C_out) (name ^ ".out")
    | "pkh" -> v coll (VCol C_pkh) (name ^ ".pkh")
    | "script" -> v coll (VCol C_script) (name ^ ".script")
    | "lovelace" -> v coll (VCol C_lovelace) (name ^ ".lovelace")
    | "datum" -> v coll (VCol C_datum) (name ^ ".datum")
    | "hasdatum" -> v coll (VCol C_hasdatum) (name ^ ".hasdatum")
    | "addr" -> v coll (VCol C_addr) (name ^ ".addr")
    | "asset" -> KAssetCol coll
    | "dh" | "datum_hash" -> v coll (VCol C_dh) (name ^ ".dh")
    | "val" -> v coll (VCol C_val) (name ^ ".val")
    | "dkind" -> v coll (VCol C_dkind) (name ^ ".dkind")
    | "dhb" -> v coll (VCol C_dhb) (name ^ ".dhb")
    | "rscript" -> v coll (VCol C_rscript) (name ^ ".rscript")
    | "ref" when coll <> IR.TxOutputs -> v coll (VCol C_ref) (name ^ ".ref")
    | "txid" when coll <> IR.TxOutputs -> v coll (VCol C_txid) (name ^ ".txid")
    | "ix" when coll <> IR.TxOutputs -> v coll (VCol C_ix) (name ^ ".ix")
    | _ ->
        err "KARD-E1012" sp
          (Printf.sprintf "unknown ledger column `%s.%s`" name p)
  in
  match rest with
  | [ "sigs" ] -> v IR.TxSignatories (VCol C_elem) "sigs"
  | [ "fee" ] -> KS (IR.ETxFee sp, IR.TInt)
  | [ "id" ] -> KS (IR.ETxId sp, IR.THash32)
  | [ "spent" ] ->
      (* [tx.spent]: the spending [ScriptInfo]'s out-ref (opaque Data,
         [EOwnTxOutRef]). Identifies the spent input exactly:
         [sidx: & (tx.in.ref ~ tx.spent)] is always unique, so
         [$[1 = #sidx; [si: *sidx; ...]; 0b]] finds the source's own
         input by out-ref (no first-match approximation). The backend
         purpose gate ([CIR-E-PURPOSE]) refuses non-spending uses, the
         same posture as [ctx.cert]/[ctx.proposal]. *)
      KS (IR.EOwnTxOutRef sp, IR.TOpaqueData)
  | [ "out" ] ->
      (* Bare [tx.out]: the whole outputs as opaque Data, one per element
         (the resolved-output twin of [tx.in.out]); feeds elementwise
         {[o] PlutusV3.serialise[o]}' maps and the take/concat folds. *)
      v IR.TxOutputs (VCol C_elem) "out"
  | [ "out"; p ] -> txo IR.TxOutputs p "out"
  | [ "in"; p ] -> txo IR.TxInputs p "in"
  | [ "ref"; p ] -> txo IR.TxRefInputs p "ref"
  (* Whole-ledger views (IR-2): the raw [TxInfo] field as one decoded
     list/map, alongside the SoA column vectors above. [tx.inputs] is
     the twin of the [tx.in] collection, [tx.refinputs] of [tx.ref],
     [tx.outputs] of [tx.out], [tx.withdrawals] of [tx.wdrl] and
     [tx.signatories] of [tx.sigs]; [tx.redeemers]/[tx.datums] stay
     lookup paths under [@]/[?] and become whole maps as scalars
     (see [to_scalar]). *)
  | [ "inputs" ] -> KS (IR.ETxInputs sp, IR.TList IR.TOpaqueData)
  | [ "inputs"; p ] -> txo IR.TxInputs p "in"
  | [ "refinputs" ] -> KS (IR.ETxRefInputs sp, IR.TList IR.TOpaqueData)
  | [ "refinputs"; p ] -> txo IR.TxRefInputs p "ref"
  | [ "outputs" ] -> KS (IR.ETxOutputs sp, IR.TList IR.TOpaqueData)
  | [ "outputs"; p ] -> txo IR.TxOutputs p "out"
  | [ "withdrawals" ] ->
      KS (IR.ETxWithdrawals sp, IR.TMap { key = IR.TOpaqueData; value = IR.TInt })
  | [ "withdrawals"; "cred" ] -> v IR.TxWithdrawals (VCol C_t0) "wdrl.cred"
  | [ "withdrawals"; "lovelace" ] -> v IR.TxWithdrawals (VCol C_t1) "wdrl.lovelace"
  | [ "signatories" ] -> KS (IR.ETxSignatories sp, IR.TList IR.TBytes)
  | [ "mint"; "pol" ] -> v IR.TxMintFlattened (VCol C_mint_pol) "mint.pol"
  | [ "mint"; "tok" ] -> v IR.TxMintFlattened (VCol C_mint_tok) "mint.tok"
  | [ "mint"; "qty" ] -> v IR.TxMintFlattened (VCol C_mint_qty) "mint.qty"
  | [ "wdrl"; "cred" ] -> v IR.TxWithdrawals (VCol C_t0) "wdrl.cred"
  | [ "wdrl"; "lovelace" ] -> v IR.TxWithdrawals (VCol C_t1) "wdrl.lovelace"
  | [ "votes"; "voter" ] -> v IR.TxVotes (VCol C_t0) "votes.voter"
  | [ "votes"; "ballots" ] -> v IR.TxVotes (VCol C_t1) "votes.ballots"
  | [ "certs" ] -> v IR.TxCerts (VCol C_elem) "certs"
  | [ "proposals" ] -> v IR.TxProposals (VCol C_elem) "proposals"
  | [ "datums" ] -> KTxPath [ "datums" ]
  | [ "redeemers" ] -> KTxPath [ "redeemers" ]
  | [ "mintdata" ] -> KS (IR.ETxMintData sp, value_ty)
  | [ "valid"; "from" ] -> KBound Lo
  | [ "valid"; "before" ] -> KBound Hi
  | [ "validity" ] -> KS (IR.EValidTime sp, IR.TOpaqueData)
  | ("in" | "ref" | "mint" | "wdrl" | "votes" | "valid") :: [] ->
      KTxPath rest
  | _ ->
      err "KARD-E1012" sp
        (Printf.sprintf "unknown ledger view `tx.%s`" (path_key rest))
        ~help:("available: " ^ String.concat ", " tx_columns)

(* ------------------------------------------------------------------ *)
(* Scalar operators                                                    *)
(* ------------------------------------------------------------------ *)

let binop_of_verb sp = function
  | "+" -> IR.Add
  | "-" -> IR.Sub
  | "*" -> IR.Mul
  | "%" -> IR.Div
  | "<" -> IR.Lt
  | ">" -> IR.Gt
  | "<=" -> IR.Lte
  | ">=" -> IR.Gte
  | "=" | "~" -> IR.Eq
  | "<>" -> IR.Neq
  | "^" -> IR.BitXor
  | v -> err "KARD-E1010" sp (Printf.sprintf "verb `%s` is not available here" v)

let scalar_binop sp op (a, ta) (b, tb) : IR.expr * IR.ty =
  match op with
  | IR.Add | Sub | Mul | Div | Mod ->
      if op = IR.Mul && ta = IR.TBool && tb = IR.TBool then
        (IR.EBinop (IR.And, a, b, sp), IR.TBool)
      else (
        let a = as_int sp a ta and b = as_int sp b tb in
        let ta' = if ta = IR.TBool then IR.TInt else ta in
        if not (is_int ta' && is_int (if tb = IR.TBool then IR.TInt else tb)) then
          err "KARD-E1020" sp
            (Printf.sprintf "arithmetic needs integers, got %s and %s"
               (show_ty ta) (show_ty tb));
        (IR.EBinop (op, a, b, sp), IR.TInt))
  | IR.Lt | Lte | Gt | Gte ->
      if IR.is_bytes_like ta && IR.is_bytes_like tb then
        (* Bytewise order (IR-1): [Lt]/[Lte]/[Gt]/[Gte] directly over
           byte-like operands, any length. *)
        (IR.EBinop (op, a, b, sp), IR.TBool)
      else if not (is_int ta && is_int tb) then
        err "KARD-E1020" sp
          (Printf.sprintf "comparison needs integers or byte strings, got %s and %s"
             (show_ty ta) (show_ty tb))
      else (IR.EBinop (op, a, b, sp), IR.TBool)
  | IR.Eq | Neq ->
      if ta = IR.TBlsMlResult || tb = IR.TBlsMlResult then
        err "KARD-E1020" sp
          "`=` over pairing results is rejected: compare pairings with PlutusV3.blsFinalVerify";
      (IR.EBinop (op, a, b, sp), IR.TBool)
  | IR.And | Or ->
      if IR.is_bytes_like ta && IR.is_bytes_like tb then
        (IR.EBinop ((if op = IR.And then IR.BitAnd else IR.BitOr), a, b, sp), IR.TBytes)
      else if not (ta = IR.TBool && tb = IR.TBool) then
        err "KARD-E1020" sp
          (Printf.sprintf "`&` and `|` need Booleans or byte strings, got %s and %s"
             (show_ty ta) (show_ty tb))
      else (IR.EBinop (op, a, b, sp), IR.TBool)
  | IR.BitXor ->
      if IR.is_bytes_like ta && IR.is_bytes_like tb then
        (IR.EBinop (op, a, b, sp), IR.TBytes)
      else
        err "KARD-E1020" sp
          (Printf.sprintf "`^` needs two byte strings, got %s and %s"
             (show_ty ta) (show_ty tb))
  | _ -> err "KARD-E1010" sp "unsupported scalar operator"

(* ------------------------------------------------------------------ *)
(* Must-true analysis (fail-closed unique-find admissibility)          *)
(* ------------------------------------------------------------------ *)

module SS = Set.Make (String)

let rec mt_names (e : expr) : SS.t =
  match e with
  | Name ([ v ], _) -> SS.singleton v
  | Dyad ("&", a, b, _) -> SS.union (mt_names a) (mt_names b)
  | Cond (xs, _) ->
      let rec branches = function
        | [ e ] -> [ e ]
        | _ :: t :: rest -> t :: branches rest
        | [] -> []
      in
      (match List.map mt_names (branches xs) with
      | [] -> SS.empty
      | s :: ss -> List.fold_left SS.inter s ss)
  | Block (xs, _) when xs <> [] -> mt_names (last_of xs)
  | _ -> SS.empty

(* ------------------------------------------------------------------ *)
(* Elaboration                                                         *)
(* ------------------------------------------------------------------ *)

let kv_name = function
  | KS _ -> "a scalar"
  | KV _ -> "a ledger vector"
  | KIdx _ -> "an index set"
  | KUniq _ -> "a unique index"
  | KTx -> "the transaction view"
  | KTxPath [ "datums" ] -> "a datum lookup (use `tx.datums @ hash`)"
  | KTxPath [ "redeemers" ] -> "a redeemer lookup (use `tx.redeemers @ purpose`)"
  | KTxPath [ "votes" ] -> "a votes-map lookup (use `tx.votes @ voter`)"
  | KTxPath _ -> "a partial ledger path"
  | KArm _ -> "a dispatch arm (use it inside `PlutusV3.dispatch[...]`)"
  | KDispatch _ -> "a multi-purpose dispatch (a validator: export it)"
  | KListCount _ -> "a list count (compare it with a list find: `(xs ? y) < #xs`)"
  | KListFind _ -> "a list find (`xs ? y`); use `(xs ? y) < #xs`"
  | KAssetCol _ -> "the asset column (apply `. (policy;token)`)"
  | KBound _ -> "a validity bound"
  | KType _ | KConstr _ -> "a codec"
  | KFn _ -> "a lambda"
  | KSyms _ -> "a symbol"
  | KFind _ -> "a find (`xs ? y`); use `(xs ? y) < #xs`"
  | KCount _ -> "a count"
  | KScan _ -> "a scan"
  | KNs _ -> "a PlutusV3 namespace entry"
  | KAst _ -> "a dictionary/variant literal (it needs a declared codec)"

let rec elab ?(mt = false) cx (e : expr) : kv =
  match e with
  | Int (z, sp) -> KS (IR.EInt (z, sp), IR.TInt)
  | Bool (b, sp) -> KS (IR.EBool (b, sp), IR.TBool)
  | Bytes (b, sp) -> KS (IR.EBytes (b, sp), IR.TBytes)
  | Str (s, sp) -> KS (IR.EBytes (Bytes.of_string s, sp), IR.TBytes)
  | Sym (names, _) -> KSyms names
  | Name (segs, sp) -> elab_path cx segs sp
  | Empty _ | List _ -> KAst e
  | Assign (_, _, sp) ->
      err "KARD-E1004" sp "an assignment is a statement, not an expression"
  | Lambda (ps, body, sp) -> KFn (ps, body, sp)
  | Block (xs, sp) -> elab_block ~mt cx xs sp
  | Cond (xs, sp) -> elab_cond ~mt cx xs sp
  | Monad (v, x, sp) -> elab_monad cx v x sp
  | Derived (v, a, x, sp) -> elab_derived cx v a x sp
  | Each (f, x, sp) -> elab_each cx f x sp
  | App (f, args, sp) -> elab_app ~mt cx f args sp
  | Dyad (v, a, b, sp) -> elab_dyad ~mt cx v a b sp

(* -- names and paths ------------------------------------------------ *)

and lookup cx name =
  match List.assoc_opt name cx.env with
  | Some v -> Some v
  | None -> List.assoc_opt name cx.globals

(** The [ctx] root: purpose-gated [ScriptInfo] field projections. *)
and ctx_path sp (rest : string list) : kv =
  match rest with
  | [ "cert" ] -> KS (IR.EScriptInfoArg (IR.SICert, sp), IR.TOpaqueData)
  | [ "proposal" ] -> KS (IR.EScriptInfoArg (IR.SIProposal, sp), IR.TOpaqueData)
  | [ "voter" ] -> KS (IR.EScriptInfoArg (IR.SIVoter, sp), IR.TOpaqueData)
  | [ "reward_cred" ] -> KS (IR.EScriptInfoArg (IR.SIRewardCred, sp), IR.TOpaqueData)
  | [ "cert_idx" ] -> KS (IR.EScriptInfoArg (IR.SICertIndex, sp), IR.TInt)
  | [ "proposal_idx" ] -> KS (IR.EScriptInfoArg (IR.SIProposalIndex, sp), IR.TInt)
  | _ ->
      err "KARD-E1012" sp
        (Printf.sprintf "unknown ScriptInfo view `ctx.%s` (available: ctx.cert, ctx.proposal, ctx.voter, ctx.reward_cred, ctx.cert_idx, ctx.proposal_idx)"
           (path_key rest))

and elab_path cx segs sp : kv =
  match segs with
  | "PlutusV3" :: rest -> KNs rest
  | "ctx" :: rest when rest <> [] -> ctx_path sp rest
  | first :: rest -> (
      match lookup cx first with
      | None ->
          let help =
            if List.mem first q_words then
              Some
                (Printf.sprintf
                   "`%s` is a q English verb; Karda is pure K: use the monad \
                    `*` (first) / `#` (count) / `+/` (sum)" first)
            else None
          in
          err ?help "KARD-E1011" sp (Printf.sprintf "unbound name `%s`" first)
      | Some KTx when rest <> [] -> tx_path sp rest
      | Some (KTxPath p) when rest <> [] -> tx_path sp (p @ rest)
      | Some (KS (e, ty)) when rest <> [] -> project cx first (e, ty) rest sp
      | Some v when rest = [] -> v
      | Some v ->
          err "KARD-E1011" sp
            (Printf.sprintf "`%s` is %s and has no fields" first (kv_name v)))
  | [] -> err "KARD-E1011" sp "empty name"

(** Field access on a scalar record or (tag-refined) variant. *)
and project cx key (e, ty) rest sp : kv =
  match rest with
  | [] -> KS (e, ty)
  | f :: more -> (
      match ty with
      | IR.TRecord r -> (
          let rec idx i = function
            | [] -> None
            | (n, t) :: tl -> if n = f then Some (i, t) else idx (i + 1) tl
          in
          match idx 0 r.fields with
          | Some (i, ft) ->
              project cx (key ^ "." ^ f) (IR.EProject (e, i, sp), ft) more sp
          | None ->
              err "KARD-E1040" sp
                (Printf.sprintf "record `%s` has no field `%s` (fields: %s)"
                   r.name f (String.concat ", " (List.map fst r.fields))))
      | IR.TVariant v -> (
          match List.assoc_opt key cx.refs with
          | None ->
              err "KARD-E1041" sp
                (Printf.sprintf
                   "field `%s` of variant `%s` needs a tag test first: \
                    $[%s.tag ~ `Arm; ...]" f v.name key)
          | Some r -> (
              match List.find_opt (fun (n, _, _) -> n = f) r.r_vars with
              | Some (_, var, ft) ->
                  project cx (key ^ "." ^ f) (IR.EVar (var, sp), ft) more sp
              | None ->
                  err "KARD-E1041" sp
                    (Printf.sprintf "arm `%s` of `%s` has no field `%s`"
                       r.r_arm.IR.arm_name v.name f)))
      | IR.TOption _ -> (
          match List.assoc_opt key cx.refs with
          | None ->
              err "KARD-E1041" sp
                (Printf.sprintf
                   "field `%s` of the option needs a tag test first: \
                    $[%s.tag ~ `Some; ...]" f key)
          | Some r -> (
              match List.find_opt (fun (n, _, _) -> n = f) r.r_vars with
              | Some (_, var, ft) ->
                  project cx (key ^ "." ^ f) (IR.EVar (var, sp), ft) more sp
              | None ->
                  err "KARD-E1041" sp
                    (Printf.sprintf "the `Some` arm binds only `v`, not `%s`" f)))
      | IR.TTuple [ kt; vt ] when f = "k" || f = "v" ->
          (* A map entry (`?m` entries, a fold over a decoded map): `.k`
             is the key, `.v` the value. *)
          let i, ft = if f = "k" then (0, kt) else (1, vt) in
          project cx (key ^ "." ^ f) (IR.EProject (e, i, sp), ft) more sp
      | _ ->
          err "KARD-E1040" sp
            (Printf.sprintf "`%s` of type %s has no field `%s`" key
               (show_ty ty) f))

(* -- scalars -------------------------------------------------------- *)

and to_scalar cx sp (v : kv) : IR.expr * IR.ty =
  match v with
  | KS (e, t) -> (e, t)
  | KTxPath [ "datums" ] ->
      (* Bare [tx.datums]: the whole datums map (ledger order). *)
      ( IR.ETxDatums sp,
        IR.TMap { key = IR.THash32; value = IR.TOpaqueData } )
  | KTxPath [ "redeemers" ] ->
      (* Bare [tx.redeemers]: the whole redeemers map (ledger order). *)
      ( IR.ETxRedeemers sp,
        IR.TMap { key = IR.TOpaqueData; value = IR.TOpaqueData } )
  | KTxPath [ "wdrl" ] ->
      ( IR.ETxWithdrawals sp,
        IR.TMap { key = IR.TOpaqueData; value = IR.TInt } )
  | KTxPath [ "votes" ] ->
      ( IR.ETxVotes sp,
        IR.TMap { key = IR.TOpaqueData; value = IR.TOpaqueData } )
  | KCount vc -> (count_vec cx sp vc, IR.TInt)
  | KListCount lc -> (IR.EListLen (lc.lc_expr, sp), IR.TInt)
  | KBound _ ->
      err "KARD-E1021" sp
        "a validity bound is only comparable: tx.valid.from >= d, \
         tx.valid.before < d"
  | v ->
      err "KARD-E1022" sp
        (Printf.sprintf "expected a scalar value, got %s" (kv_name v))

and scalar ?(mt = false) cx (e : expr) : IR.expr * IR.ty =
  to_scalar cx (span_of e) (elab ~mt cx e)

(** Elaborate [e] as a complete expression: hoisted lets wrap it. *)
and scalar_closed ?(mt = false) cx e : IR.expr * IR.ty =
  let (x, ty), lets = collect cx (fun () -> scalar ~mt cx e) in
  (wrap_lets lets x, ty)

(* -- literals against declared types -------------------------------- *)

and values_of (keys : string list) (rhs : expr) sp : expr list =
  match (rhs, keys) with
  | List (xs, _), _ -> xs
  | Empty _, _ -> []
  | Monad (",", x, _), [ _ ] -> [ x ]
  | x, [ _ ] -> [ x ]
  | _ -> err "KARD-E1030" sp "dictionary values must be a parenthesised list"

and dict_of_ast sp (e : expr) : (string * expr) list =
  match e with
  | Dyad ("!", Sym (keys, _), rhs, _) ->
      let vals = values_of keys rhs sp in
      if List.length keys <> List.length vals then
        err "KARD-E1030" sp
          (Printf.sprintf "dictionary has %d keys but %d values"
             (List.length keys) (List.length vals));
      List.combine keys vals
  | Dyad ("!", Empty _, Empty _, _) -> []
  | Empty _ -> []
  | _ -> err "KARD-E1030" (span_of e) "expected a dictionary literal (`keys ! values`)"

and check_against cx ty (e : expr) : IR.expr =
  let sp = span_of e in
  match (ty, e) with
  | IR.TRecord r, Dyad ("!", _, _, _) ->
      let given = dict_of_ast sp e in
      List.iter
        (fun (k, _) ->
          if not (List.mem_assoc k r.fields) then
            err "KARD-E1031" sp
              (Printf.sprintf "record `%s` has no field `%s`" r.name k))
        given;
      let fields =
        List.map
          (fun (n, ft) ->
            match List.assoc_opt n given with
            | Some v -> check_against cx ft v
            | None ->
                err "KARD-E1031" sp
                  (Printf.sprintf "record `%s` literal is missing field `%s`"
                     r.name n))
          r.fields
      in
      IR.EMakeRecord (ty, fields, sp)
  | IR.TVariant v, List ([ Sym ([ arm ], _); payload ], _) -> (
      match List.find_opt (fun (a : IR.variant_arm) -> a.arm_name = arm) v.arms with
      | None -> err "KARD-E1032" sp (Printf.sprintf "variant `%s` has no arm `%s`" v.name arm)
      | Some a ->
          let given = dict_of_ast sp payload in
          let fields =
            List.map
              (fun (n, ft) ->
                match List.assoc_opt n given with
                | Some x -> check_against cx ft x
                | None ->
                    err "KARD-E1032" sp
                      (Printf.sprintf "arm `%s` literal is missing field `%s`" arm n))
              a.arm_fields
          in
          IR.EMakeVariant (ty, a.arm_tag, fields, sp))
  | IR.TVariant v, Sym ([ arm ], _) -> (
      match List.find_opt (fun (a : IR.variant_arm) -> a.arm_name = arm) v.arms with
      | Some a when a.arm_fields = [] -> IR.EMakeVariant (ty, a.arm_tag, [], sp)
      | Some _ -> err "KARD-E1032" sp (Printf.sprintf "arm `%s` carries fields: write (`%s; fields ! (...))" arm arm)
      | None -> err "KARD-E1032" sp (Printf.sprintf "variant `%s` has no arm `%s`" v.name arm))
  | IR.TList elem, Empty _ ->
      (* The empty list against a declared list type: [()] is the
         typed nil [EListNil elem]. *)
      IR.EListNil (elem, sp)
  | _ ->
      let x, xt = scalar cx e in
      if not (IR.equal_ty xt ty) then
        err "KARD-E1033" sp
          (Printf.sprintf "expected %s, got %s" (show_ty ty) (show_ty xt));
      x

(* -- statements and blocks ------------------------------------------ *)

and elab_block ?(mt = false) cx xs sp : kv =
  match xs with
  | [] -> err "KARD-E1004" sp "empty block"
  | _ ->
      let final_mt = if mt then mt_names (last_of xs) else SS.empty in
      let rec bind_scalar cx n asp bound ty rest =
        let var = fresh cx n in
        let cx' = { cx with env = (n, KS (IR.EVar (var, asp), ty)) :: cx.env } in
        let (_, r), lets_rest = collect cx (fun () -> go cx' rest) in
        (match r with
        | KS (rx, rt) ->
            (cx', lift_let cx var ty bound asp (KS (wrap_lets lets_rest rx, rt)))
        | other ->
            (* A static result (vector, index set, ...) may mention the
               binding: hoist it into the enclosing frame instead. *)
            cx.frame := lets_rest @ ((var, ty, bound) :: !(cx.frame));
            (cx', other))
      and go cx = function
        | [ last ] ->
            let (r : kv) = elab ~mt cx last in
            (cx, r)
        | Assign (n, rhs, asp) :: rest ->
            (* Scalars become lets; everything else is a static binding. *)
            let rhs_mt = mt && SS.mem n final_mt in
            let (kv, lets) = collect cx (fun () -> elab ~mt:rhs_mt cx rhs) in
            (match kv with
            | KS (x, ty) -> bind_scalar cx n asp (wrap_lets lets x) ty rest
            | KCount vc ->
                let x = count_vec cx asp vc in
                bind_scalar cx n asp (wrap_lets lets x) IR.TInt rest
            | other ->
                let cx' = { cx with env = (n, other) :: cx.env } in
                cx.frame := lets @ !(cx.frame);
                go cx' rest)
        | s :: rest ->
            (* A bare statement is a guard: it must be Boolean and is
               sequenced as a require before the rest of the block.
               Silently discarding it (the old behaviour) accepted
               past failed guards. Non-Boolean bare statements have
               no effect in a pure language and are refused. *)
            let kv, lets = collect cx (fun () -> elab cx s) in
            let sp = span_of s in
            (match kv with
            | KS (x, ty) when ty = IR.TBool ->
                let g = fresh cx "guard" in
                let guard =
                  IR.ERequire (wrap_lets lets x, sp)
                in
                (* Sequence the guard BEFORE the rest of the block: push
                   it into the frame before elaborating [rest], so it is
                   the earliest let and [wrap_lets] nests it outermost
                   (evaluated first). Pushing it after [go rest] made it
                   the most-recent let, evaluated after later static
                   computations it was meant to guard. *)
                cx.frame := (g, IR.TUnit, guard) :: !(cx.frame);
                let cx2, r = go cx rest in
                (cx2, r)
            | _ ->
                err "KARD-E1061" sp
                  "a bare statement must be Boolean (a guard); bind a \
                   non-Boolean value with `name: value` instead")
        | [] -> assert false
      in
      snd (go cx xs)

(** Wrap the already-elaborated scalar remainder of a block in a let. *)
and lift_let _cx var ty bound sp (r : kv) : kv =
  match r with
  | KS (x, rt) -> KS (IR.ELet (var, ty, bound, x, sp), rt)
  | other -> other

(* -- conditionals --------------------------------------------------- *)

and elab_cond ?(mt = false) cx xs sp : kv =
  match xs with
  | [ c; t; f ] -> (
      match try_tag_test cx c with
      | Some (key, scrut, vty, arm) -> tag_cond ~mt cx key scrut vty arm t f sp
      | None -> (
          match try_unique_guard cx c with
          | Some idx -> unique_cond ~mt cx idx t f sp
          | None ->
              let ce, ct = scalar_closed cx c in
              if ct <> IR.TBool then
                err "KARD-E1023" (span_of c) "a condition must be Boolean";
              let te, tt = scalar_closed ~mt cx t in
              let fe, ft = scalar_closed ~mt cx f in
              if not (IR.equal_ty tt ft) then
                err "KARD-E1023" sp
                  (Printf.sprintf "the branches of $[...] disagree: %s vs %s"
                     (show_ty tt) (show_ty ft));
              KS (IR.EIf (ce, te, fe, sp), tt)))
  | c :: t :: rest -> elab_cond ~mt cx [ c; t; Cond (rest, sp) ] sp
  | _ -> err "KARD-E1003" sp "malformed $[...]"

(** The two refinement arms of an option: `Some` binds the value as `v`,
    `None` binds nothing. *)
and option_arms ~some_tag ~none_tag ~elem : IR.variant_arm list =
  [ { IR.arm_tag = some_tag; arm_name = "Some"; arm_fields = [ ("v", elem) ] };
    { IR.arm_tag = none_tag; arm_name = "None"; arm_fields = [] } ]

(** [x.tag ~ `Arm] (either side), where [x] is a variant (or option) path. *)
and try_tag_test cx (c : expr) =
  let tag_path = function
    | Name (segs, _) when List.length segs >= 2 && last_of segs = "tag" ->
        Some (List.rev (List.tl (List.rev segs)))
    | _ -> None
  in
  let split =
    match c with
    | Dyad ("~", l, Sym ([ arm ], _), _) | Dyad ("~", Sym ([ arm ], _), l, _) -> (
        match tag_path l with Some p -> Some (p, arm) | None -> None)
    | _ -> None
  in
  match split with
  | None -> None
  | Some (segs, arm) -> (
      let sp = span_of c in
      match elab_path cx segs sp with
      | KS (e, (IR.TVariant v as vt)) ->
          let a =
            match List.find_opt (fun (a : IR.variant_arm) -> a.arm_name = arm) v.arms with
            | Some a -> a
            | None ->
                err "KARD-E1032" sp
                  (Printf.sprintf "variant `%s` has no arm `%s` (arms: %s)"
                     v.name arm
                     (String.concat ", " (List.map (fun (a : IR.variant_arm) -> a.arm_name) v.arms)))
          in
          Some (path_key segs, e, vt, a)
      | KS (e, (IR.TOption o as ot)) ->
          let arms =
            option_arms ~some_tag:o.some_tag ~none_tag:o.none_tag
              ~elem:o.elem
          in
          let a =
            match List.find_opt (fun (a : IR.variant_arm) -> a.arm_name = arm) arms with
            | Some a -> a
            | None ->
                err "KARD-E1053" sp
                  (Printf.sprintf "an option refines with `` `Some `` (binds `v`) or `` `None ``, not `` `%s ``" arm)
          in
          Some (path_key segs, e, ot, a)
      | _ -> None)

and arm_vars cx (a : IR.variant_arm) =
  List.map (fun (f, t) -> (f, fresh cx f, t)) a.arm_fields

and tag_cond ~mt cx key scrut vty (arm : IR.variant_arm) t f sp : kv =
  let all_arms =
    match vty with
    | IR.TVariant v -> v.arms
    | IR.TOption o ->
        option_arms ~some_tag:o.some_tag ~none_tag:o.none_tag
          ~elem:o.elem
    | _ -> assert false
  in
  let branch (a : IR.variant_arm) body =
    let vars = arm_vars cx a in
    let cx' = { cx with refs = (key, { r_arm = a; r_vars = vars }) :: cx.refs } in
    let x, ty = scalar_closed ~mt cx' body in
    ( { IR.arm_tag = a.arm_tag;
        binders = List.map (fun (_, v, t) -> (v, t)) vars;
        arm_body = x },
      ty )
  in
  let first, ty1 = branch arm t in
  let others =
    List.filter (fun (a : IR.variant_arm) -> a.arm_tag <> arm.arm_tag) all_arms
  in
  let rest = List.map (fun a -> branch a f) others in
  List.iter
    (fun (_, ty) ->
      if not (IR.equal_ty ty ty1) then
        err "KARD-E1023" sp
          (Printf.sprintf "the branches of the tag test disagree: %s vs %s"
             (show_ty ty1) (show_ty ty)))
    rest;
  KS (IR.EMatchVariant (scrut, first :: List.map fst rest, sp), ty1)

(** [1 = #idx] with [idx] an index set. *)
and try_unique_guard cx (c : expr) : idx option =
  let name_of = function Name ([ n ], _) -> Some n | _ -> None in
  let pick = function
    | Dyad ("=", Int (z, _), Monad ("#", x, _), _)
    | Dyad ("=", Monad ("#", x, _), Int (z, _), _)
      when Z.equal z Z.one ->
        name_of x
    | _ -> None
  in
  match pick c with
  | None -> None
  | Some n -> (
      match lookup cx n with Some (KIdx i) -> Some i | _ -> None)

and unique_cond ~mt cx (i : idx) t f sp : kv =
  if not mt then
    err "KARD-E1050" sp
      "the unique-index form $[1 = #idx; ...; 0b] fails the whole script when \
       the match is not unique, so it is only admissible where its value must \
       be true (a conjunct of the validator result)"
      ~help:"bind it as `ok: $[1 = #idx; ...; 0b]` and conjoin `... & ok`";
  (match f with
  | Bool (false, _) -> ()
  | _ ->
      err "KARD-E1050" (span_of f)
        "the else branch of the unique-index form must be the literal `0b`");
  let ev = fresh cx "o" and iv = fresh cx "i" in
  let cx' = { cx with guards = (i.iid, (ev, iv, i.ic)) :: cx.guards } in
  let body, bt = scalar_closed ~mt:true cx' t in
  if bt <> IR.TBool then
    err "KARD-E1023" (span_of t) "the unique-index body must be Boolean";
  let pred = lower_velem i.ic i.ipred (IR.EVar (ev, sp)) in
  KS
    ( IR.EFindUnique
        ( { find_coll = i.ic; find_elem = ev; find_index = iv;
            find_pred = pred; find_ty = IR.TBool; find_body = body },
          sp ),
      IR.TBool )

(* -- monadic verbs -------------------------------------------------- *)

and elab_monad cx v x sp : kv =
  match (v, x) with
  | "&", _ -> (
      match elab cx x with
      | KV vc ->
          if velem_ty vc.vc vc.ve <> IR.TBool then
            err "KARD-E1024" sp "`& mask` needs a Boolean vector";
          incr cx.fresh;
          let pred =
            match vc.vpreds with
            | [] -> vc.ve
            | ps -> List.fold_left (fun a b -> VBin (IR.And, a, b, sp)) vc.ve ps
          in
          KIdx { iid = !(cx.fresh); ic = vc.vc; ipred = pred }
      | v -> err "KARD-E1024" sp (Printf.sprintf "`&` (indices of ones) needs a Boolean ledger vector, got %s" (kv_name v)))
  | "#", _ -> (
      match elab cx x with
      | KV vc -> KCount vc
      | KIdx i ->
          KCount
            { vc = i.ic; ve = VLit (IR.EBool (true, sp), IR.TBool);
              vpreds = [ i.ipred ]; vkey = "" }
      | KS (e, t) when IR.is_bytes_like t ->
          (* Monadic `#` on a byte string: its length. *)
          KS (IR.EUnop (IR.ByteLength, e, sp), IR.TInt)
      | KS (e, ((IR.TList _ | IR.TOpaqueData) as t)) ->
          (* Monadic `#` on a decoded or raw-Data list: a list count,
             usable bare (its length) or paired (`(xs ? y) < #xs`). *)
          let name =
            match x with Name ([ n ], _) -> Some n | _ -> None
          in
          KListCount { lc_expr = e; lc_ty = t; lc_name = name }
      | KListCount _ as c -> c
      | v -> err "KARD-E1024" sp (Printf.sprintf "`#` (count) needs a ledger vector, a byte string or a list, got %s" (kv_name v)))
  | "*", _ when (match x with Monad ("&", _, _) -> true | _ -> false) -> (
      (* [*& mask]: the least index of the ones in a (possibly non-unique)
         mask, as an Integer scalar; an empty match fails the script, as
         the source's [list.find]/[head] does. Feeds [col @ *& mask]. *)
      match elab cx x with
      | KIdx i ->
          let ev = fresh cx "o" and iv = fresh cx "i" and acc = fresh cx "a"
          and r = fresh cx "f" in
          let pred = lower_velem i.ic i.ipred (IR.EVar (ev, sp)) in
          let first =
            IR.EFold
              ( { fold_coll = i.ic; fold_acc_ty = IR.TInt;
                  fold_acc_init = mk_int sp (-1); fold_acc = acc;
                  fold_elem = ev; fold_index = iv; fold_pred = Some pred;
                  fold_body =
                    IR.EIf
                      ( IR.EBinop (IR.Lt, IR.EVar (acc, sp), mk_int sp 0, sp),
                        IR.EVar (iv, sp), IR.EVar (acc, sp), sp ) },
                sp )
          in
          KS
            ( IR.ELet
                ( r, IR.TInt, first,
                  IR.EIf
                    ( IR.EBinop (IR.Lt, IR.EVar (r, sp), mk_int sp 0, sp),
                      IR.EReject (IR.TInt, "karda: first of an empty match", sp),
                      IR.EVar (r, sp), sp ),
                  sp ),
              IR.TInt )
      | v -> err "KARD-E1024" sp (Printf.sprintf "`*&` (first match) needs a Boolean ledger vector, got %s" (kv_name v)))
  | "*", _ -> (
      match elab cx x with
      | KIdx i -> (
          match List.assoc_opt i.iid cx.guards with
          | Some (ev, iv, c) -> KUniq (ev, iv, c)
          | None ->
              err "KARD-E1051" sp
                "`*idx` (first index) is only available under the guard \
                 `$[1 = #idx; ...; 0b]`, which proves the match unique")
      | v -> err "KARD-E1024" sp (Printf.sprintf "`*` (first) needs an index set, got %s" (kv_name v)))
  | "-", _ -> (
      match elab cx x with
      | KS (e, t) when is_int t -> KS (IR.EUnop (IR.Neg, e, sp), IR.TInt)
      | KV vc -> KV { vc with ve = VBin (IR.Sub, VLit (mk_int sp 0, IR.TInt), vc.ve, sp) }
      | v -> err "KARD-E1020" sp (Printf.sprintf "cannot negate %s" (kv_name v)))
  | "~", _ -> (
      match elab cx x with
      | KS (e, IR.TBool) -> KS (IR.EUnop (IR.Not, e, sp), IR.TBool)
      | KS (e, t) when IR.is_bytes_like t ->
          (* Monadic `~` on a byte string: bitwise complement. *)
          KS (IR.EUnop (IR.ComplementBytes, e, sp), IR.TBytes)
      | KV vc when velem_ty vc.vc vc.ve = IR.TBool ->
          KV { vc with ve = VNot (vc.ve, sp) }
      | v -> err "KARD-E1020" sp (Printf.sprintf "`~` (not) needs a Boolean or a byte string, got %s" (kv_name v)))
  | ",", _ -> (
      (* Monadic [ ,x ]: the singleton list [x , ()]. In type position
         (`PlutusV3.list[`int] $ ,...`) the leading [,] is stripped by
         [type_of_ast] before elaboration; as a value it enlists. *)
      match elab cx x with
      | KS (e, t) ->
          let e = atomize cx sp e t in
          KS (IR.EListCons (e, IR.EListNil (t, sp), sp), IR.TList t)
      | v ->
          err "KARD-E1024" sp
            (Printf.sprintf "monadic `,` enlists a scalar, got %s" (kv_name v)))
  | "|:", _ -> (
      (* [|: xs]: reverse a decoded (or raw Data) list. *)
      match elab cx x with
      | KS (e, IR.TList t) -> KS (IR.EListRev (e, sp), IR.TList t)
      | KS (e, IR.TOpaqueData) -> KS (IR.EListRev (e, sp), IR.TList IR.TOpaqueData)
      | v ->
          err "KARD-E1024" sp
            (Printf.sprintf "`|:` (reverse) needs a list, got %s" (kv_name v)))
  | "!", _ -> (
      match elab cx x with
      | KS (e, (IR.TMap { key = kt; _ })) ->
          (* [!m]: the keys of a map (reverse map order; commuting
             folds — sums, counts, membership — are unaffected). *)
          KS (IR.EMapKeys (e, sp), IR.TList kt)
      | v ->
          err "KARD-E1010" sp
            (Printf.sprintf "`!` (map keys) needs a map, got %s" (kv_name v)))
  | "?", _ -> (
      match elab cx x with
      | KS (e, (IR.TMap { key = kt; value = vt })) ->
          (* [?m]: the entries of a map as (key; value) pairs. *)
          KS (IR.EMapEntries (e, sp), IR.TList (IR.TTuple [ kt; vt ]))
      | v ->
          err "KARD-E1010" sp
            (Printf.sprintf "`?` (map entries) needs a map, got %s" (kv_name v)))
  | v, _ ->
      err "KARD-E1010" sp
        (Printf.sprintf "monadic `%s` is not in the statically-terminating subset" v)

and elab_derived cx v a x sp : kv =
  match (v, a) with
  | "+", "/" -> (
      match elab cx x with
      | KV vc -> KS (sum_vec cx sp vc, IR.TInt)
      | KS (e, ((IR.TList _ | IR.TMap _) as t)) ->
          KS (fold_user cx sp e t ~kind:`Sum, IR.TInt)
      | v -> err "KARD-E1024" sp (Printf.sprintf "`+/` needs a ledger vector or an integer list/map, got %s" (kv_name v)))
  | "*", "/" -> (
      match elab cx x with
      | KV vc -> KS (prod_vec cx sp vc, IR.TInt)
      | KS (e, ((IR.TList _ | IR.TMap _) as t)) ->
          KS (fold_user cx sp e t ~kind:`Prod, IR.TInt)
      | v -> err "KARD-E1024" sp (Printf.sprintf "`*/` needs a ledger vector or an integer list/map, got %s" (kv_name v)))
  | "&", "/" | "|", "/" -> (
      match pair_scan_of cx x with
      | Some (p1, p2, body, lsp, xs, esp) ->
          if v = "&" then KS (pair_scan_all cx p1 p2 body lsp xs esp sp, IR.TBool)
          else
            err "KARD-E1010" sp
              "`|/ f':xs` (existential pair scan) is not in the \
               statically-terminating subset; state the universal `&/ f':xs`"
      | None -> (
          match elab cx x with
          | KV vc when velem_ty vc.vc vc.ve = IR.TBool ->
              KS (all_any_vec cx sp vc ~all:(v = "&"), IR.TBool)
          | KS (e, ((IR.TList _ | IR.TMap _) as t)) ->
              KS (fold_user cx sp e t ~kind:(`All (v = "&")), IR.TBool)
          | other ->
              err "KARD-E1024" sp
                (Printf.sprintf "`%s/` needs a Boolean ledger vector or a Boolean list/map, got %s" v
                   (kv_name other))))
  | "+", "\\" -> (
      match elab cx x with
      | KV vc -> KScan vc
      | v -> err "KARD-E1024" sp (Printf.sprintf "`+\\` needs a ledger vector, got %s" (kv_name v)))
  | ",", "/" -> (
      match elab cx x with
      | KV vc when IR.is_bytes_like (velem_ty vc.vc vc.ve) ->
          KS (concat_vec cx sp vc, IR.TBytes)
      | KS (e, ((IR.TList _ | IR.TMap _) as t)) ->
          KS (fold_user cx sp e t ~kind:`Concat, IR.TBytes)
      | v ->
          err "KARD-E1024" sp
            (Printf.sprintf "`,/` needs a byte-string ledger vector or a byte-string list/map, got %s"
               (kv_name v)))
  | _ ->
      err "KARD-E1010" sp
        (Printf.sprintf "`%s%s` is not in the statically-terminating subset (use +/ */ &/ |/ +\\ ,/)" v a)

and lambda_cx cx = { cx with env = []; refs = []; guards = [] }

and elab_each cx f x sp : kv =
  match (elab cx f, elab cx x) with
  | KFn ([ p ], body, lsp), KV vc ->
      let var = fresh cx p in
      let et = velem_ty vc.vc vc.ve in
      (* The lambda closes over the surrounding names (datum, redeemer,
         an enclosing each's element): a per-element body may read them. *)
      let cx' = { cx with env = (p, KS (IR.EVar (var, lsp), et)) :: cx.env } in
      let res, rt = scalar_closed cx' (Block (body, lsp)) in
      KV { vc with ve = VMap (vc.ve, var, et, res, rt) }
  | KFn ([ p ], body, lsp), KS (le, ((IR.TList _ | IR.TMap _ | IR.TOpaqueData) as lt)) ->
      (* [{[e] ..}' xs] over a decoded list or map (entries are
         key/value pairs; `e.k`, `e.v`) or a raw Data list. Unlike a
         ledger-vector each, the lambda closes over the surrounding
         names, so a per-element body can read the datum, the redeemer
         and other bound scalars. The result is a vector over the user
         collection that feeds the usual folds: `&/`, `|/`, `+/`, `#&`. *)
      let le = atomize cx sp le lt in
      let et =
        match lt with
        | IR.TList t -> t
        | IR.TMap { key; value } -> IR.TTuple [ key; value ]
        | _ -> IR.TOpaqueData
      in
      let var = fresh cx p in
      let cx' = { cx with env = (p, KS (IR.EVar (var, lsp), et)) :: cx.env } in
      let res, rt = scalar_closed cx' (Block (body, lsp)) in
      KV { vc = IR.UserList le; ve = VMap (VCol C_elem, var, et, res, rt);
           vpreds = []; vkey = "" }
  | KFn ([ _ ], _, _), _ ->
      err "KARD-E1010" sp "`f' xs` needs a ledger vector, a decoded list or a map on the right"
  | KFn _, _ ->
      err "KARD-E1010" sp
        "an each lambda takes exactly one parameter; a two-parameter lambda \
         scans adjacent pairs under `&/` (`&/ f':xs`)"
  | _ -> err "KARD-E1010" sp "`f' xs` needs a unary lambda and a ledger vector, list or map"

(** Recognize an adjacent-pair scan operand ([f':xs] with a two-parameter
    lambda): [Some] carries the lambda parts and the list operand for
    [pair_scan_all], [None] keeps the ordinary each/fold path. *)
and pair_scan_of cx x =
  match x with
  | Each (f, xs, esp) -> (
      match elab cx f with
      | KFn ([ p1; p2 ], body, lsp) -> Some (p1, p2, body, lsp, xs, esp)
      | _ -> None)
  | _ -> None

(** Universal adjacent-pair scan ([&/ f':xs]): every consecutive pair of
    the decoded list [xs] satisfies the two-parameter predicate [f]. One
    fused fold threads the previous element as the accumulator; the
    index seeds the first step (no sentinel value), so empty and
    singleton lists hold vacuously. A violating pair fails the script
    (fail-closed); the threaded value is discarded. *)
and pair_scan_all cx p1 p2 body lsp xs esp sp : IR.expr =
  let le, lt =
    match elab cx xs with
    | KS (le, (IR.TList _ as lt)) -> (atomize cx esp le lt, lt)
    | KS (_, t) ->
        err "KARD-E1053" esp
          (Printf.sprintf "`&/ f':xs` scans adjacent pairs of a decoded list, got %s"
             (show_ty t))
    | v ->
        err "KARD-E1053" esp
          (Printf.sprintf "`&/ f':xs` scans adjacent pairs of a decoded list, got %s"
             (kv_name v))
  in
  let et = match lt with IR.TList t -> t | _ -> assert false in
  let init =
    if is_int et then mk_int sp 0
    else if et = IR.TBool then IR.EBool (false, sp)
    else if IR.is_bytes_like et then IR.EBytes (Bytes.empty, sp)
    else
      err "KARD-E1053" esp
        "pair scans need integer, Boolean or byte-string elements"
  in
  let acc = fresh cx "pa" and el = fresh cx "pe" and ix = fresh cx "pi" in
  let cx' =
    { cx with
      env =
        (p1, KS (IR.EVar (acc, lsp), et)) :: (p2, KS (IR.EVar (el, lsp), et)) :: cx.env }
  in
  let res, rt = scalar_closed cx' (Block (body, lsp)) in
  if rt <> IR.TBool then
    err "KARD-E1020" esp "`&/ f':xs` needs a Boolean pair predicate";
  let fold =
    IR.EFold
      ( { fold_coll = IR.UserList le; fold_acc_ty = et; fold_acc_init = init;
          fold_acc = acc; fold_elem = el; fold_index = ix; fold_pred = None;
          fold_body =
            IR.EIf
              ( IR.EBinop (IR.Eq, IR.EVar (ix, sp), mk_int sp 0, sp),
                IR.EVar (el, sp),
                IR.EIf
                  ( res,
                    IR.EVar (el, sp),
                    IR.EReject (et, "karda: adjacent pair violates the scan", sp),
                    sp ),
                sp ) },
        sp )
  in
  let tmp = fresh cx "ps" in
  IR.ELet (tmp, et, fold, IR.EBool (true, sp), sp)

(* -- TxInfo map views ------------------------------------------------ *)

(** First-n concatenation ([PlutusV3.takeConcat[n; proj; xs]]): the
    [proj] bytes of the first [n] elements concatenated. [xs] is a decoded
    list of projectable elements or a ledger vector; [n] counts from the
    front, so negative counts take nothing. One fused fold threads the
    bytes while the fold index guards each element, so no take materializes. *)
and take_concat cx n f xs sp : kv =
  let ne, nt = scalar cx n in
  if not (is_int nt) then
    err "KARD-E1020" sp
      "takeConcat takes (count; projection; collection): the count is an integer";
  let ne = atomize cx sp ne nt in
  let pv = fresh cx "tp" and acc = fresh cx "ta" and el = fresh cx "te"
  and ix = fresh cx "ti" in
  let proj, elem_ty, coll, low =
    match (elab cx f, elab cx xs) with
    | KFn ([ p ], body, lsp), KS (le, (IR.TList t as lt)) ->
        let le = atomize cx sp le lt in
        let cx' = { cx with env = (p, KS (IR.EVar (pv, lsp), t)) :: cx.env } in
        let res, rt = scalar_closed cx' (Block (body, lsp)) in
        if not (IR.is_bytes_like rt) then
          err "KARD-E1020" sp "takeConcat needs a byte-string projection";
        (res, t, IR.UserList le, IR.EVar (el, sp))
    | KFn ([ p ], body, lsp), KV vc ->
        if vc.vpreds <> [] then
          err "KARD-E1026" sp "takeConcat folds an unmasked vector";
        let t = velem_ty vc.vc vc.ve in
        let cx' = { cx with env = (p, KS (IR.EVar (pv, lsp), t)) :: cx.env } in
        let res, rt = scalar_closed cx' (Block (body, lsp)) in
        if not (IR.is_bytes_like rt) then
          err "KARD-E1020" sp "takeConcat needs a byte-string projection";
        (res, t, vc.vc, lower_velem vc.vc vc.ve (IR.EVar (el, sp)))
    | KFn _, _ ->
        err "KARD-E1014" sp
          "takeConcat takes (count; unary projection; list or vector)"
    | _, _ -> err "KARD-E1014" sp "takeConcat takes (count; projection; collection)"
  in
  KS
    ( IR.EFold
        ( { fold_coll = coll; fold_acc_ty = IR.TBytes;
            fold_acc_init = IR.EBytes (Bytes.empty, sp); fold_acc = acc;
            fold_elem = el; fold_index = ix; fold_pred = None;
            fold_body =
              IR.EIf
                ( IR.EBinop (IR.Lt, IR.EVar (ix, sp), ne, sp),
                  IR.ELet
                    ( pv, elem_ty, low,
                      IR.EBinop
                        (IR.AppendBytes, IR.EVar (acc, sp), proj, sp),
                      sp ),
                  IR.EVar (acc, sp), sp ) },
          sp ),
      IR.TBytes )

(** Sorted concatenation ([PlutusV3.sortedConcat[less; proj; xs]]):
    insertion-sort the decoded list [xs] by the strict-less predicate
    [less] (later equal elements sort first) and concatenate the [proj]
    bytes in sorted order. One fused pair of folds: the outer threads the
    sorted bytes; each step counts, over the whole list, the
    strictly-less processed lengths for the insertion point (the fold
    index marks processed elements) and splices the new payload in. *)
and sorted_concat cx less proj xs sp : kv =
  let le, et =
    match elab cx xs with
    | KS (le, (IR.TList t as lt)) -> (atomize cx sp le lt, t)
    | KS (_, t) ->
        err "KARD-E1053" sp
          (Printf.sprintf "sortedConcat sorts a decoded list, got %s" (show_ty t))
    | v ->
        err "KARD-E1053" sp
          (Printf.sprintf "sortedConcat sorts a decoded list, got %s" (kv_name v))
  in
  let a, b, lbody, llsp, p, pbody, plsp =
    match (elab cx less, elab cx proj) with
    | KFn ([ a; b ], lbody, llsp), KFn ([ p ], pbody, plsp) ->
        (a, b, lbody, llsp, p, pbody, plsp)
    | _ ->
        err "KARD-E1014" sp
          "sortedConcat takes (two-parameter less; unary projection; list)"
  in
  let acc = fresh cx "sa" and el = fresh cx "se" and ix = fresh cx "si" in
  let acc2 = fresh cx "sj" and el2 = fresh cx "sk" and ix2 = fresh cx "sl" in
  let pv = fresh cx "sm" and pi = fresh cx "sn" in
  let cx_less =
    { cx with
      env =
        (a, KS (IR.EVar (el2, llsp), et))
        :: (b, KS (IR.EVar (el, llsp), et))
        :: cx.env }
  in
  let less_res, less_rt = scalar_closed cx_less (Block (lbody, llsp)) in
  if less_rt <> IR.TBool then
    err "KARD-E1020" sp "sortedConcat needs a Boolean less predicate";
  let proj_of evname =
    let cx' = { cx with env = (p, KS (IR.EVar (evname, plsp), et)) :: cx.env } in
    let res, rt = scalar_closed cx' (Block (pbody, plsp)) in
    if not (IR.is_bytes_like rt) then
      err "KARD-E1020" sp "sortedConcat needs a byte-string projection";
    res
  in
  let proj_outer = proj_of el and proj_inner = proj_of el2 in
  let pinsert =
    IR.EFold
      ( { fold_coll = IR.UserList le; fold_acc_ty = IR.TInt;
          fold_acc_init = mk_int sp 0; fold_acc = acc2; fold_elem = el2;
          fold_index = ix2; fold_pred = None;
          fold_body =
            IR.EIf
              ( IR.EBinop (IR.And,
                  IR.EBinop (IR.Lt, IR.EVar (ix2, sp), IR.EVar (ix, sp), sp),
                  less_res, sp),
                IR.EBinop (IR.Add, IR.EVar (acc2, sp),
                  IR.EUnop (IR.ByteLength, proj_inner, sp),
                  sp),
                IR.EVar (acc2, sp), sp ) },
        sp )
  in
  KS
    ( IR.EFold
        ( { fold_coll = IR.UserList le; fold_acc_ty = IR.TBytes;
            fold_acc_init = IR.EBytes (Bytes.empty, sp); fold_acc = acc;
            fold_elem = el; fold_index = ix; fold_pred = None;
            fold_body =
              IR.ELet (pv, IR.TBytes, proj_outer,
                IR.ELet (pi, IR.TInt, pinsert,
                  IR.EBinop (IR.AppendBytes,
                    IR.EBinop (IR.AppendBytes,
                      IR.ETernop (IR.SliceBytes, mk_int sp 0, IR.EVar (pi, sp),
                        IR.EVar (acc, sp), sp),
                      IR.EVar (pv, sp), sp),
                    IR.ETernop (IR.SliceBytes, IR.EVar (pi, sp),
                      IR.EBinop (IR.Sub, IR.EUnop (IR.ByteLength, IR.EVar (acc, sp), sp),
                        IR.EVar (pi, sp), sp),
                      IR.EVar (acc, sp), sp),
                    sp), sp), sp) },
          sp ),
      IR.TBytes )

(** [PlutusV3.forRange[lo; hi; bound; init; {[acc; i] ...}]]: a
    bounded index loop over the half-open range from [lo] (inclusive),
    stepping the index while it stays below [hi]. The static [bound] is
    an integer literal with 1 <= bound <= 4096: a range width ([hi-lo],
    clamped at 0 for an empty range) above it fails the script
    (fail-closed), so the loop is statically terminating however it is
    invoked. The two-parameter lambda threads the accumulator of [init]'s
    type and reads the index; the body must return the accumulator type.
    This is the K bounded repeat ([N f/ x] lineage) compiled to
    [EForRange]: one shared recursive step combinator, the body emitted
    once. *)
and for_range cx lo hi bound init fn sp : kv =
  let loe, lot = scalar cx lo in
  if not (is_int lot) then
    err "KARD-E1020" sp "forRange lo must be an integer";
  let hie, hit = scalar cx hi in
  if not (is_int hit) then
    err "KARD-E1020" sp "forRange hi must be an integer";
  let b =
    match bound with
    | Int (n, _) -> (
        if n < Z.one || n > Z.of_int IR.max_for_range_bound then
          err "KARD-E1014" sp
            (Printf.sprintf "forRange bound must be within [1, %d]"
               IR.max_for_range_bound);
        Z.to_int n)
    | _ -> err "KARD-E1014" sp "forRange bound must be an integer literal"
  in
  let inite, init_ty = scalar cx init in
  match elab cx fn with
  | KFn ([ pa; pi ], body, lsp) ->
      let acc = fresh cx "fr" and ix = fresh cx "fi" in
      let cx' =
        { cx with
          env =
            (pa, KS (IR.EVar (acc, lsp), init_ty))
            :: (pi, KS (IR.EVar (ix, lsp), IR.TInt))
            :: cx.env }
      in
      let res, rt = scalar_closed cx' (Block (body, lsp)) in
      if not (IR.equal_ty rt init_ty) then
        err "KARD-E1020" sp
          "forRange body must return the accumulator type";
      KS
        ( IR.EForRange
            ( { for_lo = atomize cx sp loe lot; for_hi = atomize cx sp hie hit;
                for_bound = b; for_acc_ty = init_ty;
                for_acc_init = atomize cx sp inite init_ty; for_acc = acc;
                for_index = ix; for_stop = None; for_body = res },
              sp ),
          init_ty )
  | KFn _ ->
      err "KARD-E1014" sp
        "forRange takes a two-parameter lambda {[acc; i] ...}"
  | _ -> err "KARD-E1014" sp "forRange takes (lo; hi; bound; init; lambda)"

(** [PlutusV3.mapFold[init; {[acc; k; v] ...}; m]]: a fold directly over
    the entries of the decoded map [m] (no key list materialises). The
    three-parameter lambda threads the accumulator of [init]'s type and
    reads each entry's key and value; the body must return the
    accumulator type. BLS keys or values are refused, mirroring the
    backend rule. Lowers to [EMapFold]: one shared recursive combinator
    over the entry list, each pair split and decoded fail-closed. *)
and map_fold cx init fn m sp : kv =
  let me, mt = scalar cx m in
  let kt, vt =
    match mt with
    | IR.TMap { key; value } -> (
        (match (key, value) with
        | (IR.TBlsG1 | IR.TBlsG2 | IR.TBlsMlResult), _
        | _, (IR.TBlsG1 | IR.TBlsG2 | IR.TBlsMlResult) ->
            err "KARD-E1020" sp
              "mapFold over BLS keys or values is not supported"
        | _ -> (key, value)))
    | _ -> err "KARD-E1020" sp "mapFold needs a map"
  in
  let inite, init_ty = scalar cx init in
  match elab cx fn with
  | KFn ([ pa; pk; pv ], body, lsp) ->
      let acc = fresh cx "mf" and k = fresh cx "mk" and v = fresh cx "mv" in
      let cx' =
        { cx with
          env =
            (pa, KS (IR.EVar (acc, lsp), init_ty))
            :: (pk, KS (IR.EVar (k, lsp), kt))
            :: (pv, KS (IR.EVar (v, lsp), vt))
            :: cx.env }
      in
      let res, rt = scalar_closed cx' (Block (body, lsp)) in
      if not (IR.equal_ty rt init_ty) then
        err "KARD-E1020" sp "mapFold body must return the accumulator type";
      KS
        ( IR.EMapFold
            ( { map_fold_map = atomize cx sp me mt;
                map_fold_acc_ty = init_ty;
                map_fold_acc_init = atomize cx sp inite init_ty;
                map_fold_acc = acc; map_fold_key = k; map_fold_value = v;
                map_fold_body = res },
              sp ),
          init_ty )
  | KFn _ ->
      err "KARD-E1014" sp
        "mapFold takes a three-parameter lambda {[acc; k; v] ...}"
  | _ -> err "KARD-E1014" sp "mapFold takes (init; lambda; map)"

(** [tx.datums @ h]: the datum Data behind a datum hash (a hit binds
    the datum Data; a miss is None). *)
and datum_lookup _cx sp h ht : kv =
  if not (IR.is_bytes_like ht) then
    err "KARD-E1020" sp
      (Printf.sprintf "`tx.datums @ hash` needs a hash, got %s" (show_ty ht));
  KS
    ( IR.ETxDatumLookup (h, sp),
      IR.TOption { some_tag = 0; none_tag = 1; elem = IR.TOpaqueData } )

(** [tx.redeemers @ p]: the redeemer behind a script-purpose Data
    value (unblocks withdraw-zero and delegated-redeemer contracts; a
    miss is None). *)
and redeemer_lookup _cx sp p pt : kv =
  if not (IR.is_data_ty pt) then
    err "KARD-E1020" sp
      (Printf.sprintf "`tx.redeemers @ purpose` needs a script-purpose Data value, got %s"
         (show_ty pt));
  KS
    ( IR.ETxRedeemerLookup (p, sp),
      IR.TOption { some_tag = 0; none_tag = 1; elem = IR.TOpaqueData } )

(** [tx.votes @ voter]: the ballots map behind a voter (the TxInfo
    votes-map view; a miss is None). The guarded vector idiom proves
    the same row; this is the direct spelling. *)
and votes_lookup _cx sp ke kty : kv =
  if not (IR.is_data_ty kty) then
    err "KARD-E1053" sp
      (Printf.sprintf "`tx.votes @ voter` needs a voter Data value, got %s"
         (show_ty kty));
  KS
    ( IR.EMapLookup (IR.ETxVotes sp, ke, sp),
      IR.TOption { some_tag = 0; none_tag = 1; elem = IR.TOpaqueData } )

(* -- dyadic verbs --------------------------------------------------- *)

and elab_dyad ?(mt = false) cx v a b sp : kv =
  match v with
  | "&" | "|" -> (
      let ka = elab ~mt cx a in
      let kb = elab ~mt cx b in
      match (ka, kb) with
      | (KV _, _) | (_, KV _) -> combine_values cx v ka kb sp
      | _ ->
          let ea, ta = to_scalar cx sp ka and eb, tb = to_scalar cx sp kb in
          if ta = IR.TBool && tb = IR.TBool then
            KS (IR.EBinop ((if v = "&" then IR.And else IR.Or), ea, eb, sp), IR.TBool)
          else if IR.is_bytes_like ta && IR.is_bytes_like tb then
            KS
              ( IR.EBinop ((if v = "&" then IR.BitAnd else IR.BitOr), ea, eb, sp),
                IR.TBytes )
          else if is_int ta && is_int tb then
            let cmp = if v = "&" then IR.Lt else IR.Gt in
            let ea = atomize cx sp ea ta and eb = atomize cx sp eb tb in
            KS (IR.EIf (IR.EBinop (cmp, ea, eb, sp), ea, eb, sp), IR.TInt)
          else
            err "KARD-E1020" sp
              (Printf.sprintf "`%s` needs two Booleans, two integers or two byte strings, got %s and %s"
                 v (show_ty ta) (show_ty tb)))
  | "!" -> (
      match elab cx a with
      | KSyms _ -> KAst (Dyad ("!", a, b, sp))
      | KAst _ -> KAst (Dyad ("!", a, b, sp))
      | KS (n, t) when is_int t ->
          let m, mt_ = scalar cx b in
          let r, _ = scalar_binop sp IR.Mod (m, mt_) (n, t) in
          KS (r, IR.TInt)
      | v -> err "KARD-E1010" sp (Printf.sprintf "`!` needs symbol keys or an integer modulus, got %s" (kv_name v)))
  | "," -> (
      match elab cx a with
      | KS (d, (IR.TRecord r as ty)) ->
          let upd = dict_of_ast sp b in
          List.iter
            (fun (k, _) ->
              if not (List.mem_assoc k r.fields) then
                err "KARD-E1031" sp (Printf.sprintf "record `%s` has no field `%s`" r.name k))
            upd;
          let d = atomize cx sp d ty in
          let fields =
            List.mapi
              (fun i (n, ft) ->
                match List.assoc_opt n upd with
                | Some x -> check_against cx ft x
                | None -> IR.EProject (d, i, sp))
              r.fields
          in
          KS (IR.EMakeRecord (ty, fields, sp), ty)
      | KS (x, tx) when IR.is_bytes_like tx ->
          let y, ty = scalar cx b in
          if not (IR.is_bytes_like ty) then
            err "KARD-E1020" sp "`,` joins bytes with bytes";
          KS (IR.EBinop (IR.AppendBytes, x, y, sp), IR.TBytes)
      | KS (x, tx) -> (
          (* List cons/join (IR-2): [hd , xs] conses, [xs , x] appends
             one element, [xs , ys] joins two lists. A decoded element
             joins a raw [Data] list by encoding first. *)
          let elem_of = function
            | IR.TList t -> Some t
            | IR.TOpaqueData -> Some IR.TOpaqueData
            | _ -> None
          in
          let fit elem (e, t) =
            if IR.equal_ty t elem then Some e
            else if elem = IR.TOpaqueData && IR.is_data_ty t then
              Some (IR.EUnop (IR.EncodeData t, e, sp))
            else None
          in
          match (elem_of tx, elab cx b) with
          | Some elem, KS (y, ty) when elem_of ty = Some elem -> (
              (* [xs , ys]: join two lists. Fold the reversed left
                 list onto the right with plain cons: [rev xs] yields
                 xs's last element first, so consing each onto [ys]
                 rebuilds [xs] in front of [ys] in source order. *)
              let xs_ty =
                match tx with
                | IR.TOpaqueData -> IR.TList IR.TOpaqueData
                | t -> t
              in
              let xs = atomize cx sp x tx and ys = atomize cx sp y ty in
              let acc = fresh cx "ja" and el = fresh cx "je"
              and ix = fresh cx "ji" in
              let ev = IR.EVar (el, sp) in
              let body = IR.EListCons (ev, IR.EVar (acc, sp), sp) in
              KS
                ( IR.EFold
                    ( { fold_coll =
                          IR.UserList (IR.EListRev (xs, sp));
                        fold_acc_ty = xs_ty;
                        fold_acc_init = ys;
                        fold_acc = acc;
                        fold_elem = el;
                        fold_index = ix;
                        fold_pred = None;
                        fold_body = body },
                      sp ),
                  xs_ty ))
          | Some elem, KS (y, ty) -> (
              (* [xs , x]: append one element (reverse-cons-reverse). *)
              match fit elem (y, ty) with
              | Some y ->
                  let xs = atomize cx sp x tx and y = atomize cx sp y elem in
                  let xs_ty = match tx with IR.TOpaqueData -> IR.TList IR.TOpaqueData | t -> t in
                  KS
                    ( IR.EListRev
                        ( IR.EListCons (y, IR.EListRev (xs, sp), sp),
                          sp ),
                      xs_ty )
              | None ->
                  err "KARD-E1020" sp
                    (Printf.sprintf "`,` appends a %s element, got %s"
                       (show_ty elem) (show_ty ty)))
          | _, KS (y, ty) -> (
              (* [hd , xs]: cons onto a decoded or raw Data list. *)
              match elem_of ty with
              | Some elem -> (
                  match fit elem (x, tx) with
                  | Some x ->
                      let x = atomize cx sp x elem
                      and y = atomize cx sp y ty in
                      KS (IR.EListCons (x, y, sp), IR.TList elem)
                  | None ->
                      err "KARD-E1020" sp
                        (Printf.sprintf "`,` conses a %s element, got %s"
                           (show_ty elem) (show_ty tx)))
              | None ->
                  err "KARD-E1010" sp
                    "dyadic `,` needs a record update, bytes, or a list cons/join")
          | _, v ->
              err "KARD-E1010" sp
                (Printf.sprintf
                   "dyadic `,` needs a record update, bytes, a list cons, or a list join, got %s"
                   (kv_name v)))
      | v -> err "KARD-E1010" sp (Printf.sprintf "dyadic `,` needs a record update or bytes, got %s" (kv_name v)))
  | "$" -> (
      match (elab cx a, elab cx b) with
      | KType ty, KS (x, IR.TOpaqueData) -> KS (IR.EUnop (IR.DecodeData ty, x, sp), ty)
      | KType ty, KV vc when velem_ty vc.vc vc.ve = IR.TOpaqueData ->
          KV { vc with ve = VDecode (ty, vc.ve, sp) }
      | KType _, other ->
          err "KARD-E1025" sp
            (Printf.sprintf "`Codec $ x` decodes raw Data, got %s" (kv_name other))
      | other, _ ->
          err "KARD-E1025" sp
            (Printf.sprintf "`Codec $ x` needs a codec on the left, got %s" (kv_name other)))
  | "@" -> (
      match (elab cx a, elab cx b) with
      | KV vc, KUniq (ev, _iv, c) ->
          if c <> vc.vc then
            err "KARD-E1026" sp "the index belongs to a different ledger collection";
          if vc.vpreds <> [] then
            err "KARD-E1026" sp "cannot point-index a masked vector";
          KS (lower_velem vc.vc vc.ve (IR.EVar (ev, sp)), velem_ty vc.vc vc.ve)
      | KIdx i, KS (ke, kt) when is_int kt ->
          (* [(& mask) @ k]: the index of the k-th (0-based) one of a
             non-unique mask. The element at position [j] is the k-th when
             it is a one and exactly k+1 ones lie at positions <= j; a
             missing k-th match (or negative k) fails the script. *)
          let ke = atomize cx sp ke kt in
          let ev = fresh cx "o" and iv = fresh cx "i" in
          let e2 = fresh cx "p" and i2 = fresh cx "j" and acc = fresh cx "a" in
          let pred_at v = lower_velem i.ic i.ipred (IR.EVar (v, sp)) in
          let upto =
            IR.EFold
              ( { fold_coll = i.ic; fold_acc_ty = IR.TInt;
                  fold_acc_init = mk_int sp 0; fold_acc = acc; fold_elem = e2;
                  fold_index = i2;
                  fold_pred =
                    Some
                      (IR.EBinop
                         ( IR.And, pred_at e2,
                           IR.EBinop (IR.Lte, IR.EVar (i2, sp), IR.EVar (iv, sp), sp),
                           sp ));
                  fold_body =
                    IR.EBinop (IR.Add, IR.EVar (acc, sp), mk_int sp 1, sp) },
                sp )
          in
          KS
            ( IR.EFindUnique
                ( { find_coll = i.ic; find_elem = ev; find_index = iv;
                    find_pred =
                      IR.EBinop
                        ( IR.And, pred_at ev,
                          IR.EBinop
                            ( IR.Eq, upto,
                              IR.EBinop (IR.Add, ke, mk_int sp 1, sp), sp ),
                          sp );
                    find_ty = IR.TInt; find_body = IR.EVar (iv, sp) },
                  sp ),
              IR.TInt )
      | KV vc, KIdx i ->
          if i.ic <> vc.vc then
            err "KARD-E1026" sp "the mask belongs to a different ledger collection";
          KV { vc with vpreds = vc.vpreds @ [ i.ipred ] }
      | KScan vc, KUniq (ev, iv, c) ->
          if c <> vc.vc then err "KARD-E1026" sp "the index belongs to a different ledger collection";
          (* (+\ v) @ ci: sum of v over the elements up to and including ci. *)
          let ex = fresh cx "e" and ix = fresh cx "j" and acc = fresh cx "a" in
          ignore ev;
          let evx = IR.EVar (ex, sp) in
          KS
            ( IR.EFold
                ( { fold_coll = vc.vc; fold_acc_ty = IR.TInt;
                    fold_acc_init = mk_int sp 0; fold_acc = acc;
                    fold_elem = ex; fold_index = ix;
                    fold_pred =
                      Some (IR.EBinop (IR.Lte, IR.EVar (ix, sp), IR.EVar (iv, sp), sp));
                    fold_body =
                      IR.EBinop
                        ( IR.Add, IR.EVar (acc, sp),
                          as_int sp (lower_velem vc.vc vc.ve evx) (velem_ty vc.vc vc.ve), sp ) },
                  sp ),
              IR.TInt )
      | KTxPath [ "wdrl" ], KS (cred, IR.TOpaqueData) ->
          (* [tx.wdrl @ cred]: the lovelace withdrawn for a credential
             (missing = 0). The credential is a Data value: pass the
             datum/redeemer credential through. *)
          KS (IR.EWithdrawOf (cred, sp), IR.TInt)
      | KTxPath [ "wdrl" ], KS (_, t) ->
          err "KARD-E1020" sp
            (Printf.sprintf "`tx.wdrl @ cred` needs a credential Data value, got %s" (show_ty t))
      | KTxPath [ "datums" ], KS (h, ht) -> datum_lookup cx sp h ht
      | KTxPath [ "datums" ], _ ->
          err "KARD-E1026" sp "`tx.datums` is indexed by a datum hash: `tx.datums @ hash`"
      | KTxPath [ "redeemers" ], KS (p, pt) -> redeemer_lookup cx sp p pt
      | KTxPath [ "redeemers" ], _ ->
          err "KARD-E1026" sp "`tx.redeemers` is indexed by a script-purpose Data value: `tx.redeemers @ purpose`"
      | KTxPath [ "votes" ], KS (ke, kty) -> votes_lookup cx sp ke kty
      | KTxPath [ "votes" ], _ ->
          err "KARD-E1026" sp "`tx.votes` is indexed by a voter: `tx.votes @ voter`"
      | KS (me, (IR.TMap { key = kt; value = vt } as mt)), KS (ke, kty) ->
          (* [m @ k]: first-match map lookup; a miss is None. *)
          if not (eq_compatible kty kt) then
            err "KARD-E1053" sp
              (Printf.sprintf "map lookup needs a %s key, got %s" (show_ty kt) (show_ty kty));
          let me = atomize cx sp me mt and ke = atomize cx sp ke kty in
          KS
            ( IR.EMapLookup (me, ke, sp),
              IR.TOption { some_tag = 0; none_tag = 1; elem = vt } )
      | KV vc, KS (ie, it) when is_int it ->
          (* [xs @ i] (also [tx.out @ i], [tx.in.lovelace @ i], ...): the
             element at 0-based position [i]. A statically bounded find
             over the ledger collection whose predicate is the position
             test, so an out-of-range (or negative) index fails the whole
             script, as the source's partial indexing does. *)
          if vc.vpreds <> [] then
            err "KARD-E1026" sp "cannot point-index a masked vector";
          let ie = atomize cx sp ie it in
          let ev = fresh cx "o" and iv = fresh cx "i" in
          let ety = velem_ty vc.vc vc.ve in
          KS
            ( IR.EFindUnique
                ( { find_coll = vc.vc; find_elem = ev; find_index = iv;
                    find_pred = IR.EBinop (IR.Eq, IR.EVar (iv, sp), ie, sp);
                    find_ty = ety;
                    find_body = lower_velem vc.vc vc.ve (IR.EVar (ev, sp)) },
                  sp ),
              ety )
      | KS (le, ((IR.TList _ | IR.TOpaqueData) as lt)), KS (ie, it)
        when is_int it ->
          (* [xs @ i] on a decoded or raw-Data list: the element at
             0-based position [i]; out of range fails the script. *)
          let ie = atomize cx sp ie it in
          let le = atomize cx sp le lt in
          let ev = fresh cx "o" and iv = fresh cx "i" in
          let ety = match lt with IR.TList t -> t | _ -> IR.TOpaqueData in
          KS
            ( IR.EFindUnique
                ( { find_coll = IR.UserList le; find_elem = ev; find_index = iv;
                    find_pred = IR.EBinop (IR.Eq, IR.EVar (iv, sp), ie, sp);
                    find_ty = ety; find_body = IR.EVar (ev, sp) },
                  sp ),
              ety )
      | KS (be, bt), KS (ie, it)
        when IR.is_bytes_like bt && is_int it ->
          (* [bs @ i]: the i-th byte. *)
          KS (IR.EBinop (IR.IndexByte, be, ie, sp), IR.TInt)
      | KV _, _ ->
          err "KARD-E1026" sp
            "a ledger vector is indexed by an index set (`xs @ & mask`) or by the unique index of a guarded match"
      | v, _ -> err "KARD-E1026" sp (Printf.sprintf "cannot index %s" (kv_name v)))
  | "." -> (
      match (elab cx a, b) with
      | KAssetCol c, List ([ pol; tok ], _) ->
          let pe, pt = scalar cx pol and te, tt = scalar cx tok in
          if not (IR.is_bytes_like pt && IR.is_bytes_like tt) then
            err "KARD-E1020" sp "an asset is addressed by (policy; token) bytes";
          let pe = atomize cx sp pe pt and te = atomize cx sp te tt in
          (* Collection-qualified vkey: bare "asset" collided across
             TxInputs/TxOutputs in the membership-fusion identity. *)
          let key =
            match c with
            | IR.TxInputs -> "in.asset"
            | IR.TxOutputs -> "out.asset"
            | IR.TxRefInputs -> "ref.asset"
            | _ -> "asset:" ^ collection_shape c
          in
          KV { vc = c; ve = VAsset (pe, te); vpreds = []; vkey = key }
      | KAssetCol _, _ -> err "KARD-E1026" sp "the asset column is applied to a (policy; token) pair"
      | KTxPath [ "mint" ], List ([ pol; tok ], _) ->
          (* [tx.mint . (pol;tok)]: the minted quantity (missing = 0). *)
          let pe, pt = scalar cx pol and te, tt = scalar cx tok in
          if not (IR.is_bytes_like pt && IR.is_bytes_like tt) then
            err "KARD-E1020" sp
              "a mint quantity is addressed by (policy; token) bytes";
          KS
            ( IR.EMintQty (atomize cx sp pe pt, atomize cx sp te tt, sp),
              IR.TInt )
      | KTxPath [ "mint" ], _ ->
          err "KARD-E1026" sp
            "the mint quantity is addressed by a (policy; token) pair: `tx.mint . (pol;tok)`"
      | v, _ -> err "KARD-E1010" sp (Printf.sprintf "dyadic `.` needs the asset column or `tx.mint`, got %s" (kv_name v)))
  | "?" -> (
      match (elab cx a, elab cx b) with
      | KTxPath [ "datums" ], KS (h, ht) -> datum_lookup cx sp h ht
      | KTxPath [ "datums" ], _ ->
          err "KARD-E1026" sp "`tx.datums` is indexed by a datum hash: `tx.datums ? hash`"
      | KTxPath [ "redeemers" ], KS (p, pt) -> redeemer_lookup cx sp p pt
      | KTxPath [ "redeemers" ], _ ->
          err "KARD-E1026" sp "`tx.redeemers` is indexed by a script-purpose Data value: `tx.redeemers ? purpose`"
      | KTxPath [ "votes" ], KS (ke, kty) -> votes_lookup cx sp ke kty
      | KTxPath [ "votes" ], _ ->
          err "KARD-E1026" sp "`tx.votes` is indexed by a voter: `tx.votes ? voter`"
      | KV vc, KS (y, ty) ->
          if not (IR.is_bytes_like ty || is_int ty || IR.is_data_ty ty) then
            err "KARD-E1020" sp "find needs a comparable scalar";
          KFind (vc, atomize cx sp y ty, ty)
      | KS (me, (IR.TMap { key = kt; value = vt } as mt)), KS (ke, kty) ->
          (* [m ? k]: map lookup, the same total lookup as [m @ k]. *)
          if not (eq_compatible kty kt) then
            err "KARD-E1053" sp
              (Printf.sprintf "map lookup needs a %s key, got %s" (show_ty kt) (show_ty kty));
          let me = atomize cx sp me mt and ke = atomize cx sp ke kty in
          KS
            ( IR.EMapLookup (me, ke, sp),
              IR.TOption { some_tag = 0; none_tag = 1; elem = vt } )
      | KS (le, ((IR.TList _ | IR.TOpaqueData) as lt)), KS (ye, yty) ->
          (* [xs ? y]: list find, usable as `(xs ? y) < #xs`. *)
          let probe, probe_ty =
            match lt with
            | IR.TList t ->
                if not (IR.equal_ty yty t) then
                  err "KARD-E1053" sp
                    (Printf.sprintf "list find needs a %s element, got %s" (show_ty t)
                       (show_ty yty));
                (ye, t)
            | _ ->
                if yty = IR.TOpaqueData || IR.is_data_ty yty then (ye, yty)
                else (IR.EUnop (IR.EncodeData yty, ye, sp), IR.TOpaqueData)
          in
          let name = match a with Name ([ n ], _) -> Some n | _ -> None in
          KListFind
            { lf_expr = le; lf_ty = lt;
              lf_elem = atomize cx sp probe probe_ty;
              lf_name = name }
      | _ -> err "KARD-E1024" sp "`xs ? y` needs a ledger vector and a scalar, a map and a key, or a list and an element")
  | "_" -> (
      (* [n _ bs]: drop bytes. [n >= 0] drops the first [n] (clamped
         to the length); [n < 0] drops the last [|n|] (clamped). *)
      match (elab cx a, elab cx b) with
      | KS (n, t), KS (bs, bt) when is_int t && IR.is_bytes_like bt ->
          let bs = atomize cx sp bs bt and n = atomize cx sp n t in
          let bin op x y = IR.EBinop (op, x, y, sp) in
          let len_e = IR.EUnop (IR.ByteLength, bs, sp) in
          let zero = mk_int sp 0 in
          let drop_hi = bin IR.Add len_e n in
          let slice s e = IR.ETernop (IR.SliceBytes, s, e, bs, sp) in
          KS
            ( IR.EIf
                ( bin IR.Gte n zero,
                  slice (IR.EIf (bin IR.Gte n len_e, len_e, n, sp)) len_e,
                  slice zero
                    (IR.EIf (bin IR.Gte drop_hi zero, drop_hi, zero, sp)),
                  sp ),
              IR.TBytes )
      | _ -> err "KARD-E1020" sp "`n _ bs` drops bytes: an integer and a byte string")
  | "#" -> (
      (* [n # bs]: take bytes. [n >= 0] takes the first [n] (clamped
         to the length); [n < 0] takes the last [|n|] (clamped).
         Owner decision 5A (measured against authentic-K cyclic 5B:
         5B inflated the common dynamic-count case from 95 to 338
         FLAT bytes and 1.78M to 4.79M CPU at -O3, which the
         optimizer cannot remove, so clamping wins). *)
      match (elab cx a, elab cx b) with
      | KS (n, t), KS (bs, bt) when is_int t && IR.is_bytes_like bt ->
          let bs = atomize cx sp bs bt and n = atomize cx sp n t in
          let bin op x y = IR.EBinop (op, x, y, sp) in
          let len_e = IR.EUnop (IR.ByteLength, bs, sp) in
          let zero = mk_int sp 0 in
          let end_e = bin IR.Add len_e n in
          let slice s e = IR.ETernop (IR.SliceBytes, s, e, bs, sp) in
          KS
            ( IR.EIf
                ( bin IR.Gte n zero,
                  slice zero (IR.EIf (bin IR.Gte n len_e, len_e, n, sp)),
                  slice
                    (IR.EIf (bin IR.Gte end_e zero, end_e, zero, sp))
                    len_e,
                  sp ),
              IR.TBytes )
      | _ -> err "KARD-E1020" sp "`n # bs` takes bytes: an integer and a byte string")
  | "~" | "=" | "<" | ">" | "<=" | ">=" | "<>" | "+" | "-" | "*" | "%" | "^" ->
      elab_arith ~mt cx v a b sp
  | v -> err "KARD-E1010" sp (Printf.sprintf "dyadic `%s` is not in the statically-terminating subset" v)

and fence_of sp bound verb ~bound_left : IR.time_fence =
  (* Normalise to "bound OP d". *)
  let op =
    if bound_left then verb
    else match verb with "<" -> ">" | ">" -> "<" | "<=" -> ">=" | ">=" -> "<=" | v -> v
  in
  match (bound, op) with
  | Hi, "<" -> IR.EndsBefore
  | Hi, "<=" -> IR.EndsAtOrBefore
  | Lo, ">=" -> IR.StartsAtOrAfter
  | Lo, ">" -> IR.StartsAfter
  | Hi, _ ->
      err "KARD-E1021" sp
        "the validity upper bound is only comparable as `tx.valid.before < d` or `<= d`"
  | Lo, _ ->
      err "KARD-E1021" sp
        "the validity lower bound is only comparable as `tx.valid.from >= d` or `> d`"

and expr_shape_with : (string * string) option -> IR.expr -> string =
  fun bound ->
   let rec go : IR.expr -> string = function
    | IR.EInt (z, _) -> "i" ^ Z.to_string z
    | IR.EBytes (b, _) ->
        let buf = Buffer.create (Bytes.length b * 2) in
        Bytes.iter (fun ch -> Printf.bprintf buf "%02x" (Char.code ch)) b;
        "b" ^ Buffer.contents buf
    | IR.EBool (v, _) -> "t" ^ string_of_bool v
    | IR.EUnit _ -> "u"
    | IR.EVar (v, _) -> (
        match bound with
        | Some (name, _) when name = v -> "$elem"
        | _ -> "v" ^ v)
    | IR.ELet (v, _, e1, e2, _) ->
        "let(" ^ v ^ "," ^ go e1 ^ "," ^ go e2 ^ ")"
    | IR.ECall (f, args, _) ->
        "call(" ^ f ^ "," ^ String.concat "," (List.map go args) ^ ")"
    | IR.EUnop (op, e, _) -> "un" ^ string_of_int (Obj.magic op : int) ^ "(" ^ go e ^ ")"
    | IR.EBinop (op, a, b, _) ->
        "bin" ^ string_of_int (Obj.magic op : int) ^ "(" ^ go a ^ "," ^ go b ^ ")"
    | IR.ETernop (op, a, b, c, _) ->
        "ter" ^ string_of_int (Obj.magic op : int) ^ "(" ^ go a ^ "," ^ go b ^ "," ^ go c ^ ")"
    | IR.EIf (a, b, c, _) -> "if(" ^ go a ^ "," ^ go b ^ "," ^ go c ^ ")"
    | IR.EProject (e, i, _) -> "proj" ^ string_of_int i ^ "(" ^ go e ^ ")"
    | IR.EListCons (a, b, _) -> "cons(" ^ go a ^ "," ^ go b ^ ")"
    | IR.EListRev (e, _) -> "rev(" ^ go e ^ ")"
    | IR.EListAt (a, b, _) -> "at(" ^ go a ^ "," ^ go b ^ ")"
    | IR.EMakeRecord (_, es, _) -> "rec(" ^ String.concat "," (List.map go es) ^ ")"
    | IR.EMakeVariant (_, i, es, _) ->
        "var" ^ string_of_int i ^ "(" ^ String.concat "," (List.map go es) ^ ")"
    (* R2 (0.9.3): every remaining constructor gets its own tagged
       shape recursing into sub-expressions. The old catch-all ["x"]
       made ANY two distinct unnamed expressions (folds over
       different collections, map folds, finds, ...) shape-equal, so
       membership fusion could spuriously fuse `(xs ? y) < #ys` over
       two different lists. No constructor may fall through to a
       shared tag now. *)
    | IR.EDispatch (arms, _) ->
        "dispatch("
        ^ String.concat ","
            (List.map
               (fun (a : IR.dispatch_arm) ->
                 string_of_int (Obj.magic a.dispatch_purpose : int)
                 ^ ":" ^ go a.dispatch_body)
               arms)
        ^ ")"
    | IR.EMatchVariant (e, arms, _) ->
        "matchvar(" ^ go e ^ ","
        ^ String.concat ","
            (List.map
               (fun (a : IR.match_arm) ->
                 string_of_int a.arm_tag ^ "("
                 ^ String.concat "+" (List.map fst a.binders)
                 ^ ")=" ^ go a.arm_body)
               arms)
        ^ ")"
    | IR.EOwnTxOutRef _ -> "ownref"
    | IR.EOwnScriptHash _ -> "ownsh"
    | IR.EDatum _ -> "datum"
    | IR.ERedeemer _ -> "redeemer"
    | IR.EScriptContext _ -> "ctx"
    | IR.EScriptInfo _ -> "si"
    | IR.EScriptSubject _ -> "subj"
    | IR.EScriptInfoArg (a, _) ->
        "siarg" ^ string_of_int (Obj.magic a : int)
    | IR.ETxInProj (p, e, _) ->
        "txinproj" ^ string_of_int (Obj.magic p : int) ^ "(" ^ go e ^ ")"
    | IR.ETxFee _ -> "txfee"
    | IR.ETxId _ -> "txid"
    | IR.ETxDatumLookup (e, _) -> "txdatum(" ^ go e ^ ")"
    | IR.ETxRedeemerLookup (e, _) -> "txredeemer(" ^ go e ^ ")"
    | IR.ETxCerts _ -> "txcerts"
    | IR.ETxVotes _ -> "txvotes"
    | IR.ETxProposals _ -> "txprops"
    | IR.ETxMintData _ -> "txmint"
    | IR.ETxInputs _ -> "txinputs"
    | IR.ETxRefInputs _ -> "txrefinputs"
    | IR.ETxOutputs _ -> "txoutputs"
    | IR.ETxWithdrawals _ -> "txwdrl"
    | IR.ETxSignatories _ -> "txsigs"
    | IR.ETxRedeemers _ -> "txredeemers"
    | IR.ETxDatums _ -> "txdatums"
    | IR.EListNil _ -> "nil"
    | IR.EMapAt (a, b, _) -> "mapat(" ^ go a ^ "," ^ go b ^ ")"
    | IR.EMatchList (spec, _) ->
        "matchlist(" ^ spec.ml_head ^ "," ^ spec.ml_tail ^ ","
        ^ go spec.ml_list ^ "," ^ go spec.ml_nil ^ "," ^ go spec.ml_cons
        ^ ")"
    | IR.EFoldTree (spec, _) ->
        "foldtree(" ^ go spec.ft_root ^ ","
        ^ String.concat ","
            (List.map
               (fun (a : IR.tree_arm) ->
                 string_of_int a.ta_tag ^ "=" ^ go a.ta_body)
               spec.ft_arms)
        ^ ")"
    | IR.EMapKeys (e, _) -> "mapkeys(" ^ go e ^ ")"
    | IR.EMapEntries (e, _) -> "mapentries(" ^ go e ^ ")"
    | IR.EWithdrawOf (e, _) -> "withdrawof(" ^ go e ^ ")"
    | IR.EMintQty (a, b, _) -> "mintqty(" ^ go a ^ "," ^ go b ^ ")"
    | IR.EListLen (e, _) -> "listlen(" ^ go e ^ ")"
    | IR.EDataKind (e, _) -> "datakind(" ^ go e ^ ")"
    | IR.EListMem (a, b, _) -> "listmem(" ^ go a ^ "," ^ go b ^ ")"
    | IR.EValidTime _ -> "validtime"
    | IR.EEndpoint (`Lower, _) -> "endpoint-lower"
    | IR.EEndpoint (`Upper, _) -> "endpoint-upper"
    | IR.EFence (f, e, _) ->
        "fence" ^ string_of_int (Obj.magic f : int) ^ "(" ^ go e ^ ")"
    | IR.ETxOutProj (p, e, _) ->
        "txoutproj" ^ string_of_int (Obj.magic p : int) ^ "(" ^ go e ^ ")"
    | IR.EFold (spec, _) ->
        "fold(" ^ collection_shape spec.fold_coll ^ "," ^ spec.fold_acc
        ^ "," ^ spec.fold_elem ^ "," ^ spec.fold_index ^ ","
        ^ go spec.fold_acc_init ^ ","
        ^ (match spec.fold_pred with None -> "-" | Some p -> go p)
        ^ "," ^ go spec.fold_body ^ ")"
    | IR.EFindUnique (spec, _) ->
        "finduniq(" ^ collection_shape spec.find_coll ^ ","
        ^ spec.find_elem ^ "," ^ spec.find_index ^ "," ^ go spec.find_pred
        ^ "," ^ go spec.find_body ^ ")"
    | IR.EMapLookup (a, b, _) -> "maplookup(" ^ go a ^ "," ^ go b ^ ")"
    | IR.EForRange (spec, _) ->
        "forrange(" ^ go spec.for_lo ^ "," ^ go spec.for_hi ^ ","
        ^ spec.for_acc ^ "," ^ spec.for_index ^ "," ^ go spec.for_acc_init
        ^ ","
        ^ (match spec.for_stop with None -> "-" | Some p -> go p)
        ^ "," ^ go spec.for_body ^ ")"
    | IR.EMapFold (spec, _) ->
        "mapfold(" ^ go spec.map_fold_map ^ "," ^ spec.map_fold_acc
        ^ "," ^ spec.map_fold_key ^ "," ^ spec.map_fold_value ^ ","
        ^ go spec.map_fold_acc_init ^ "," ^ go spec.map_fold_body ^ ")"
    | IR.EValueQty (a, b, c, _) ->
        "valueqty(" ^ go a ^ "," ^ go b ^ "," ^ go c ^ ")"
    | IR.EValueLovelace (e, _) -> "valuelovelace(" ^ go e ^ ")"
    | IR.ERequire (e, _) -> "require(" ^ go e ^ ")"
    | IR.EHalt (e, _) -> "halt(" ^ go e ^ ")"
    | IR.EReject (_, msg, _) -> "reject:" ^ msg
  in
  go

and expr_shape e = expr_shape_with None e

and collection_shape : IR.collection -> string = function
  | IR.TxInputs -> "in"
  | IR.TxRefInputs -> "ref"
  | IR.TxOutputs -> "out"
  | IR.TxSignatories -> "sigs"
  | IR.TxMintFlattened -> "mint"
  | IR.TxWithdrawals -> "wdrl"
  | IR.TxCerts -> "certs"
  | IR.TxVotes -> "votes"
  | IR.TxProposals -> "props"
  | IR.TxRedeemers -> "redeemers"
  | IR.TxDatums -> "datums"
  | IR.UserList e -> "user(" ^ expr_shape e ^ ")"

and velem_shape : velem -> string = function
  | VCol c -> "col" ^ string_of_int (Obj.magic c : int)
  | VAsset (a, b) -> "asset(" ^ expr_shape a ^ "," ^ expr_shape b ^ ")"
  | VLit (e, _) -> "lit(" ^ expr_shape e ^ ")"
  | VBin (op, a, b, _) ->
      "bin" ^ string_of_int (Obj.magic op : int) ^ "(" ^ velem_shape a ^ "," ^ velem_shape b ^ ")"
  | VNot (a, _) -> "not(" ^ velem_shape a ^ ")"
  | VPays (kind, e, _) ->
      "pays(" ^ (match kind with `Pkh -> "pkh" | `Script -> "script") ^ "," ^ expr_shape e ^ ")"
  | VDecode (_, a, _) -> "decode(" ^ velem_shape a ^ ")"
  | VMap (inner, var, _, body, _) ->
      "map(" ^ velem_shape inner ^ "," ^ expr_shape_with (Some (var, var)) body ^ ")"

and velem_is_derived : velem -> bool = function
  | VCol _ | VAsset _ | VLit _ -> false
  | VBin _ | VNot _ | VPays _ | VDecode _ | VMap _ -> true

(* Membership fusion identity: `(xs ? y) < #xs` may fuse the find and the
   count into one exists-fold only when both sides denote the SAME vector:
   same collection, same column (vkey, collection-qualified at creation),
   same element expression (span-insensitive shape), both unmasked.
   A derived (elementwise) side fuses with its plain base side because
   derivations preserve length; two derived sides must shape-match.
   The old vkey-string-only compare fused e.g. input-asset with
   output-asset vectors (both vkey "asset") into a cross-list membership. *)
and membership_fusion_ok (a : vec) (b : vec) =
  a.vpreds = [] && b.vpreds = [] && a.vkey <> "" && String.equal a.vkey b.vkey
  && String.equal (collection_shape a.vc) (collection_shape b.vc)
  && (String.equal (velem_shape a.ve) (velem_shape b.ve)
      || velem_is_derived a.ve <> velem_is_derived b.ve)

and elab_arith ~mt:_ cx v a b sp : kv =
  let ka = elab cx a and kb = elab cx b in
  (* A dictionary / variant literal beside a typed scalar takes its type:
     `(`a`b ! (1;2)) ~ d` builds the record `d` is declared as. *)
  let typed_literal ty lit = KS (check_against cx ty lit, ty) in
  let ka, kb =
    match (ka, kb) with
    | KAst lit, KS (_, ty) when IR.is_data_ty ty -> (typed_literal ty lit, kb)
    | KS (_, ty), KAst lit when IR.is_data_ty ty -> (ka, typed_literal ty lit)
    | _ -> (ka, kb)
  in
  match (ka, kb) with
  | KBound bd, KS (d, t) | KS (d, t), KBound bd ->
      if not (is_int t) then err "KARD-E1021" sp "a validity bound compares with an integer time";
      let bound_left = (match ka with KBound _ -> true | _ -> false) in
      KS (IR.EFence (fence_of sp bd v ~bound_left, d, sp), IR.TBool)
  | KBound _, _ | _, KBound _ ->
      err "KARD-E1021" sp "a validity bound compares only with an integer time"
  | KFind (vc, y, _), KCount c | KCount c, KFind (vc, y, _) ->
      if not (membership_fusion_ok vc c) then
        err "KARD-E1027" sp
          "membership is `(xs ? y) < #xs` over the same unmasked vector";
      let find_left = (match ka with KFind _ -> true | _ -> false) in
      let present =
        match (find_left, v) with
        | true, "<" | false, ">" -> true
        | true, ("=" | "~" | ">=") | false, ("=" | "~" | "<=") -> false
        | _ ->
            err "KARD-E1027" sp
              "use `(xs ? y) < #xs` (member) or `(xs ? y) = #xs` (absent)"
      in
      let ex = exists_vec cx sp vc y in
      KS ((if present then ex else IR.EUnop (IR.Not, ex, sp)), IR.TBool)
  | KFind _, _ | _, KFind _ ->
      err "KARD-E1027" sp "`xs ? y` is only usable as `(xs ? y) < #xs`"
  | KListFind lf, KListCount lc | KListCount lc, KListFind lf ->
      (* List membership is `(xs ? y) < #xs`, lowered to [EListMem]. The
         count side only contributes the comparison direction; identity is
         structural now, not name-only: named sides must agree AND the
         list expressions must shape-match (span-insensitive), so an
         unnamed/computed side can no longer silently fuse with a
         different list. *)
      (match (lf.lf_name, lc.lc_name) with
      | Some n1, Some n2 when n1 <> n2 ->
          err "KARD-E1027" sp
            (Printf.sprintf "membership is `(xs ? y) < #xs` over the same list, got `%s` and `%s`" n1 n2)
      | _ -> ());
      if not (String.equal (expr_shape lf.lf_expr) (expr_shape lc.lc_expr)) then
        err "KARD-E1027" sp
          "membership is `(xs ? y) < #xs` over the same list";
      let find_left = (match ka with KListFind _ -> true | _ -> false) in
      let present =
        match (find_left, v) with
        | true, "<" | false, ">" -> true
        | true, ("=" | "~" | ">=") | false, ("=" | "~" | "<=") -> false
        | _ ->
            err "KARD-E1027" sp
              "use `(xs ? y) < #xs` (member) or `(xs ? y) = #xs` (absent)"
      in
      let mem = IR.EListMem (lf.lf_elem, lf.lf_expr, sp) in
      KS ((if present then mem else IR.EUnop (IR.Not, mem, sp)), IR.TBool)
  | KListFind _, _ | _, KListFind _ ->
      err "KARD-E1027" sp "`xs ? y` is only usable as `(xs ? y) < #xs`"
  | (KV _ | KS _ | KCount _ | KListCount _), (KV _ | KS _ | KCount _ | KListCount _) ->
      combine_values cx v ka kb sp
  | _ ->
      err "KARD-E1020" sp
        (Printf.sprintf "`%s` cannot combine %s and %s" v (kv_name ka) (kv_name kb))

and combine_values cx v ka kb sp : kv =
      let as_vec = function
        | KV vc -> Some vc
        | _ -> None
      in
      match (as_vec ka, as_vec kb) with
      | None, None ->
          let x = to_scalar cx sp ka and y = to_scalar cx sp kb in
          (* K `=` is atomic; `~` (match) also compares structured Data. *)
          (match (v, fst x, snd x, snd y) with
          | "=", _, (IR.TRecord _ | IR.TVariant _), _ | "=", _, _, (IR.TRecord _ | IR.TVariant _) ->
              err "KARD-E1028" sp
                "`=` compares atoms; use `~` (match) for records and variants"
          | _ -> ());
          let x, y =
            match (v, snd x, snd y) with
            | (("<" | "<=" | ">" | ">="), ta, tb)
              when IR.is_bytes_like ta && IR.is_bytes_like tb ->
                (* Bytewise order reads each side twice (key length and
                   key integer): hoist computed operands so hashes and
                   decodes run once. *)
                ((atomize cx sp (fst x) ta, ta), (atomize cx sp (fst y) tb, tb))
            | _ -> (x, y)
          in
          let r, rt = scalar_binop sp (binop_of_verb sp v) x y in
          KS (r, rt)
      | _ ->
          let coll =
            match (as_vec ka, as_vec kb) with
            | Some x, Some y ->
                if x.vc <> y.vc then
                  err "KARD-E1029" sp "misaligned ledger vectors (different collections)";
                x.vc
            | Some x, None | None, Some x -> x.vc
            | None, None -> assert false
          in
          let lift k =
            match k with
            | KV vc -> (vc.ve, vc.vpreds)
            | k ->
                let e, t = to_scalar cx sp k in
                (VLit (atomize cx sp e t, t), [])
          in
          let (la, pa), (lb, pb) = (lift ka, lift kb) in
          let elem_ty k =
            match k with
            | KV vc -> velem_ty vc.vc vc.ve
            | k -> snd (to_scalar cx sp k)
          in
          let op =
            match v with
            | "&" | "|" when IR.is_bytes_like (elem_ty ka) && IR.is_bytes_like (elem_ty kb) ->
                if v = "&" then IR.BitAnd else IR.BitOr
            | "&" -> IR.And
            | "|" -> IR.Or
            | _ -> binop_of_verb sp v
          in
          (* [col = scalar] on a payment credential column: Pays peephole. *)
          let ve =
            match (op, la, lb) with
            | IR.Eq, VCol C_pkh, VLit (w, t) | IR.Eq, VLit (w, t), VCol C_pkh
              when IR.is_bytes_like t -> VPays (`Pkh, w, sp)
            | IR.Eq, VCol C_script, VLit (w, t) | IR.Eq, VLit (w, t), VCol C_script
              when IR.is_bytes_like t -> VPays (`Script, w, sp)
            | _ -> VBin (op, la, lb, sp)
          in
          KV { vc = coll; ve; vpreds = pa @ pb; vkey = "" }

(* -- application ---------------------------------------------------- *)

and elab_app ?(mt = false) cx f args sp : kv =
  match f with
  | Name ("PlutusV3" :: rest, _) -> elab_builtin cx rest args sp
  | _ -> (
      match elab cx f with
      | KFn (ps, body, lsp) -> call_lambda ~mt cx ps body lsp args sp
      | v -> err "KARD-E1013" sp (Printf.sprintf "cannot apply %s" (kv_name v)))

(** Inline a lambda at its call site. Scalar arguments become atoms (a
    hoisted let when computed), so the body sees each argument once.

    Static higher-order specialization ([CU-083/085/087/088]): when a
    call passes a lambda ([KFn]) as an argument and every other
    argument is a scalar, the callee is monomorphised into a fresh
    first-order [IR.fn_decl] named [H__spec_<n>] whose parameters are
    exactly the scalar arguments; the callback parameter is
    substituted away (its body inlines at each use inside the spec).
    [Cardano_ir] therefore stays 100% first-order — no dynamic
    closures ever reach the backend. Calls whose arguments are not
    all scalars (a ledger vector or whole collections) and
    recursive higher-order calls (already being specialised) fall
    back to plain inlining, which is the same substitution without
    the named declaration. *)
and call_lambda ?(mt = false) cx ps body lsp args sp : kv =
  if List.length ps <> List.length args then
    err "KARD-E1014" sp
      (Printf.sprintf "lambda takes %d argument(s), got %d" (List.length ps)
         (List.length args));
  let arg_kvs = List.map (elab cx) args in
  let inline () =
    let bound =
      List.map2
        (fun p (a, kv) ->
          match kv with
          | KS (e, t) -> (p, KS (atomize cx (span_of a) e t, t))
          | KCount vc ->
              let e = count_vec cx (span_of a) vc in
              (p, KS (atomize cx (span_of a) e IR.TInt, IR.TInt))
          | v -> (p, v))
        ps (List.combine args arg_kvs)
    in
    let cx' = { (lambda_cx cx) with env = bound } in
    elab_block ~mt cx' body lsp
  in
  let scalar_of = function
    | KS (e, t) -> Some (e, t)
    | KCount vc -> Some (count_vec cx sp vc, IR.TInt)
    | KFn _ -> None
    | _ -> None
  in
  let has_cb = List.exists (function KFn _ -> true | _ -> false) arg_kvs in
  let all_scalar_or_cb =
    List.for_all
      (fun kv ->
        (match kv with KFn _ -> true | _ -> Option.is_some (scalar_of kv)))
      arg_kvs
  in
  (* A transaction view is a compile-time namespace. Numeric reductions
     can share their loop by specializing the view away, with each
     remaining scalar passed by value. Keep Boolean reductions inline:
     passing their results through a function loses the local Boolean
     proof and increases execution costs on short lists. *)
  let reduction =
    cx.share_reductions &&
    (match body with [Derived (("+" | "*"), "/", _, _)] -> true | _ -> false) &&
    List.exists (function KTx -> true | _ -> false) arg_kvs &&
    List.exists (function KS _ -> true | _ -> false) arg_kvs &&
    List.for_all (function
      | KTx | KS (_, (IR.TInt | IR.TBytes | IR.THash28 | IR.THash32 | IR.TAssetName)) -> true
      | _ -> false) arg_kvs
  in
  if not (reduction || (has_cb && all_scalar_or_cb)) then inline ()
  else begin
    (* The specialization key: callee span, callback spans and the
       scalar argument shapes. Distinct call sites with the same
       callee, callbacks and shapes share one declaration. *)
    let span_key (s : span) =
      Printf.sprintf "%d:%d-%d:%d" s.line_start s.col_start s.line_end
        s.col_end
    in
    let cb_key kv =
      match kv with
      | KTx -> "tx"
      | KFn (_, _, csp) -> "cb" ^ span_key csp
      | KS (_, t) -> "s" ^ show_ty t
      | KCount _ -> "sint"
      | _ -> "?"
    in
    let key =
      span_key lsp ^ "|" ^ String.concat "," (List.map cb_key arg_kvs)
    in
    let scalar_args =
      List.map2
        (fun p kv ->
          match scalar_of kv with
          | Some (e, t) -> Some (p, e, t)
          | None -> None)
        ps arg_kvs
    in
    let call_args () =
      List.filter_map
        (fun so ->
          match so with
          | Some (_, e, t) -> Some (atomize cx sp e t)
          | None -> None)
        scalar_args
    in
    match List.assoc_opt key !(cx.spec_done) with
    | Some (name, rt) -> KS (IR.ECall (name, call_args (), sp), rt)
    | None ->
        if List.mem key !(cx.spec_busy) then inline ()
        else begin
          let saved_fns = !(cx.spec_fns) and saved_done = !(cx.spec_done) in
          incr cx.spec_counter;
          let name = Printf.sprintf "H__spec_%d" !(cx.spec_counter) in
          let params =
            List.filter_map
              (fun so ->
                match so with
                | Some (p, _, t) ->
                    Some (p, fresh cx "sp", t)
                | None -> None)
              scalar_args
          in
          let bound =
            List.map2
              (fun (so, kv) p ->
                match (so, kv) with
                | Some (_, _, t), KS _ | Some (_, _, t), KCount _ ->
                    let _, vv, _ = List.find (fun (pp, _, _) -> pp = p) params in
                    (p, KS (IR.EVar (vv, lsp), t))
                | _, (KFn _ as f) -> (p, f)
                | _ -> (p, kv))
              (List.combine scalar_args arg_kvs) ps
          in
          let cx_body = { (lambda_cx cx) with env = bound } in
          let attempt () =
            cx.spec_busy := key :: !(cx.spec_busy);
            let res, rt =
              (try scalar_closed cx_body (Block (body, lsp))
               with ex ->
                 cx.spec_busy :=
                   List.filter (fun k -> k <> key) !(cx.spec_busy);
                 raise ex)
            in
            cx.spec_busy :=
              List.filter (fun k -> k <> key) !(cx.spec_busy);
            (res, rt)
          in
          match (try Ok (attempt ()) with Refuse _ -> Error ()) with
          | Error () ->
              cx.spec_fns := saved_fns;
              cx.spec_done := saved_done;
              inline ()
          | Ok (res, rt) ->
              cx.spec_fns :=
                { IR.fn_name = name;
                  fn_params = List.map (fun (_, v, t) -> (v, t)) params;
                  fn_return = rt;
                  fn_body = res;
                  fn_span = sp }
                :: !(cx.spec_fns);
              cx.spec_done := (key, (name, rt)) :: !(cx.spec_done);
              KS (IR.ECall (name, call_args (), sp), rt)
        end
  end

and type_of_ast cx (e : expr) : IR.ty =
  match e with
  | Sym ([ s ], sp) -> (
      match type_of_symbol s with
      | Some t -> t
      | None ->
          err "KARD-E1034" sp
            (Printf.sprintf "unknown type symbol `%s" s)
            ~help:"types: `int `bool `bytes `asset `pkh `bytes28 `bytes32 `posix `data `unit")
  | Monad (",", x, _) -> type_of_ast cx x
  | Name _ | App _ -> (
      match elab cx e with
      | KType t -> t
      | KConstr c ->
          IR.TRecord
            { name = "constr"; constr_tag = c.c_tag; arity = IR.Exact_arity;
              fields = c.c_fields }
      | v ->
          err "KARD-E1034" (span_of e)
            (Printf.sprintf "expected a type, got %s" (kv_name v)))
  | _ -> err "KARD-E1034" (span_of e) "expected a type (a symbol like `int or a codec name)"

and fields_of_ast cx sp (e : expr) : (string * IR.ty) list =
  List.map (fun (k, v) -> (k, type_of_ast cx v)) (dict_of_ast sp e)

and constr_of_kv sp = function
  | KConstr c -> c
  | KType (IR.TRecord r) -> { c_tag = r.constr_tag; c_fields = r.fields }
  | _ -> err "KARD-E1035" sp "a variant arm must be a PlutusV3.constr[...] codec"

(** [PlutusV3.matchList[xs; nil; {[h;t] ...}]]: the list pattern split
    ([EMatchList]). The nil arm is a plain expression or a
    zero-parameter lambda; the cons arm binds the head and the tail.
    Both arms must agree on the result type. *)
and match_list cx xs nil_e cons_e sp : kv =
  let le, lt = scalar cx xs in
  let elem =
    match lt with
    | IR.TList t -> t
    | IR.TOpaqueData -> IR.TOpaqueData
    | _ ->
        err "KARD-E1020" sp
          (Printf.sprintf "matchList needs a list, got %s" (show_ty lt))
  in
  let le = atomize cx sp le lt in
  (* Each arm elaborates once, under [collect]: lets hoisted while
     elaborating the arm expression (atomized call arguments, block
     bindings) wrap that arm's own result, so they evaluate only when
     the arm is taken. Elaborating outside [collect] leaked them into
     the enclosing frame and evaluated the unused arm. *)
  let nil_res, nil_ty =
    let kv, lets = collect cx (fun () -> elab cx nil_e) in
    match kv with
    | KFn ([], body, lsp) ->
        let res, rt = scalar_closed cx (Block (body, lsp)) in
        (wrap_lets lets res, rt)
    | KFn _ ->
        err "KARD-E1014" (span_of nil_e)
          "matchList's nil arm takes no parameters (`{[] ...}` or a plain expression)"
    | v ->
        let (x, ty), lets2 =
          collect cx (fun () -> to_scalar cx (span_of nil_e) v)
        in
        (wrap_lets (lets2 @ lets) x, ty)
  in
  let cons_kv, cons_lets = collect cx (fun () -> elab cx cons_e) in
  match cons_kv with
  | KFn ([ hp; tp ], body, lsp) ->
      let hv = fresh cx hp and tv = fresh cx tp in
      let tail_ty =
        match lt with IR.TOpaqueData -> IR.TOpaqueData | _ -> IR.TList elem
      in
      let cx' =
        { cx with
          env =
            (hp, KS (IR.EVar (hv, lsp), elem))
            :: (tp, KS (IR.EVar (tv, lsp), tail_ty))
            :: cx.env;
          refs = [];
          guards = [] }
      in
      let cons_res, cons_ty = scalar_closed cx' (Block (body, lsp)) in
      let cons_res = wrap_lets cons_lets cons_res in
      if not (IR.equal_ty nil_ty cons_ty) then
        err "KARD-E1020" sp
          (Printf.sprintf "matchList arms disagree: %s vs %s"
             (show_ty nil_ty) (show_ty cons_ty));
      KS
        ( IR.EMatchList
            ( { ml_list = le;
                ml_nil = nil_res;
                ml_head = hv;
                ml_tail = tv;
                ml_cons = cons_res },
              sp ),
          nil_ty )
  | KFn _ ->
      err "KARD-E1014" (span_of cons_e)
        "matchList's cons arm is a two-parameter lambda {[h;t] ...}"
  | _ ->
      err "KARD-E1014" (span_of cons_e)
        "matchList takes (list; nil arm; {[h;t] ...} cons arm)"

(** [PlutusV3.foldTree[root; ResultTy; arm; ...]]: the structural
    tree-fold combinator over a recursive [Data] shape ([EFoldTree],
    IR-0). Each arm is a K list [(tag; fields; {[binder; ...] body})]
    in Constr tag order binding order; a field is
    [(`leaf; name; Type)] (a non-recursive field decoded fail-closed
    as [Type]), [(`child; name)] (one recursive child, bound at the
    result type) or [(`children; name)] (a [List Data] field of
    recursive children, bound as the list of child results — fold it
    directly with [+/]/[&/]|[|/] so the backend fuses the recursion
    into the fold). Pure K notation: no query words. Recursive calls
    occur only on strict subterms, so termination is structural. *)
and fold_tree cx root_e rty_e arm_es sp : kv =
  if arm_es = [] then
    err "KARD-E1014" sp "foldTree needs at least one tag arm";
  let rty = type_of_ast cx rty_e in
  let re, rt = scalar cx root_e in
  let root =
    if IR.equal_ty rt IR.TOpaqueData then re
    else if IR.is_data_ty rt then IR.EUnop (IR.EncodeData rt, re, sp)
    else
      err "KARD-E1020" (span_of root_e)
        (Printf.sprintf "foldTree's root is a Data value, got %s" (show_ty rt))
  in
  let root = atomize cx sp root IR.TOpaqueData in
  let arm_of e =
    let esp = span_of e in
    match e with
    | List ([ Int (tag, _); fields_e; Lambda (ps, body, lsp) ], _) -> (
        let field_es =
          (* The fields argument is a K list of field specs, or one
             bare spec for a single-field arm: a spec starts with a
             `` `leaf ``child` ``children` marker symbol, a fields
             list starts with a spec list. *)
          match fields_e with
          | List (List _ :: _ as fs, _) -> fs
          | List ([ Sym _; _ ], _) | List ([ Sym _; _; _ ], _) ->
              [ fields_e ]
          | List (fs, _) -> fs
          | Empty _ -> []
          | one -> [ one ]
        in
        if List.length field_es <> List.length ps then
          err "KARD-E1014" esp
            (Printf.sprintf
               "foldTree arm for tag %s declares %d field(s) but its lambda binds %d"
               (Z.to_string tag) (List.length field_es) (List.length ps));
        let specs, binds =
          List.fold_left
            (fun (specs, binds) (fe, p) ->
              let fsp = span_of fe in
              match fe with
              | List ([ Sym ([ "leaf" ], _); Name ([ n ], _); ty_e ], _) ->
                  if n <> p then
                    err "KARD-E1014" fsp
                      "a foldTree leaf field names its lambda binder";
                  let ty = type_of_ast cx ty_e in
                  let v = fresh cx n in
                  ( IR.TfLeaf (v, ty) :: specs,
                    (p, KS (IR.EVar (v, fsp), ty)) :: binds )
              | List ([ Sym ([ "child" ], _); Name ([ n ], _) ], _) ->
                  if n <> p then
                    err "KARD-E1014" fsp
                      "a foldTree child field names its lambda binder";
                  let v = fresh cx n in
                  ( IR.TfChild v :: specs,
                    (p, KS (IR.EVar (v, fsp), rty)) :: binds )
              | List ([ Sym ([ "children" ], _); Name ([ n ], _) ], _) ->
                  if n <> p then
                    err "KARD-E1014" fsp
                      "a foldTree `children` field names its lambda binder";
                  let v = fresh cx n in
                  ( IR.TfChildList v :: specs,
                    (p, KS (IR.EVar (v, fsp), IR.TList rty)) :: binds )
              | _ ->
                  err "KARD-E1014" fsp
                    "a foldTree field is (`leaf; name; Type), (`child; name) or (`children; name)")
            ([], []) (List.combine field_es ps)
        in
        let specs = List.rev specs and binds = List.rev binds in
        let cx' =
          { cx with env = binds @ cx.env; refs = []; guards = [] }
        in
        let res, rt2 = scalar_closed cx' (Block (body, lsp)) in
        if not (IR.equal_ty rt2 rty) then
          err "KARD-E1020" esp
            (Printf.sprintf
               "foldTree arm for tag %s must return %s, got %s"
               (Z.to_string tag) (show_ty rty) (show_ty rt2));
        ({ IR.ta_tag = Z.to_int tag;
           ta_arity = IR.Exact_arity;
           ta_fields = specs;
           ta_body = res } : IR.tree_arm))
    | _ ->
        err "KARD-E1014" esp
          "a foldTree arm is (tag; fields; {[binders] body})"
  in
  let arms = List.map arm_of arm_es in
  let tags = List.map (fun (a : IR.tree_arm) -> a.ta_tag) arms in
  if List.length (List.sort_uniq compare tags) <> List.length tags then
    err "KARD-E1014" sp "foldTree arm tags must be distinct";
  KS
    ( IR.EFoldTree
        ( ({ IR.ft_root = root;
             ft_result_ty = rty;
             ft_arms = arms } : IR.fold_tree_spec),
          sp ),
      rty )

and elab_builtin cx path args sp : kv =
  let sc a = scalar cx a in
  let bytes_like (e, t) what =
    if not (IR.is_bytes_like t) then
      err "KARD-E1020" sp (Printf.sprintf "%s needs bytes, got %s" what (show_ty t));
    e
  in
  let int_like (e, t) what =
    if not (is_int t) then
      err "KARD-E1020" sp (Printf.sprintf "%s needs an integer, got %s" what (show_ty t));
    e
  in
  let value_arg (e, t) what =
    if not (IR.equal_ty t value_ty) then
      err "KARD-E1020" sp
        (Printf.sprintf "%s needs a raw Value map, got %s" what (show_ty t));
    e
  in
  let bool_arg (e, t) what =
    if t <> IR.TBool then
      err "KARD-E1020" sp (Printf.sprintf "%s needs a Boolean, got %s" what (show_ty t));
    e
  in
  (* A Data value for the generic [BuiltinData] operators: opaque Data
     passes through; any other Data-encoded value (a decoded record,
     variant, list or map) is re-encoded first. *)
  let data_arg (e, t) what =
    if IR.equal_ty t IR.TOpaqueData then e
    else if IR.is_data_ty t then IR.EUnop (IR.EncodeData t, e, sp)
    else
      err "KARD-E1020" sp (Printf.sprintf "%s needs a Data value, got %s" what (show_ty t))
  in
  let bls_arg want (e, t) what =
    if not (IR.equal_ty t want) then
      err "KARD-E1020" sp
        (Printf.sprintf "%s needs %s, got %s" what (show_ty want) (show_ty t));
    e
  in
  let g1_arg = bls_arg IR.TBlsG1 and g2_arg = bls_arg IR.TBlsG2
  and ml_arg = bls_arg IR.TBlsMlResult in
  let unary name op =
    match args with
    | [ a ] -> KS (IR.EUnop (op, bytes_like (sc a) name, sp), IR.TBytes)
    | _ -> err "KARD-E1014" sp (name ^ " takes one argument")
  in
  let verify name op =
    match args with
    | [ k; m; g ] ->
        KS
          ( IR.ETernop
              ( op, bytes_like (sc k) name, bytes_like (sc m) name,
                bytes_like (sc g) name, sp ),
            IR.TBool )
    | _ -> err "KARD-E1014" sp (name ^ " takes (key; message; signature)")
  in
  let arm_of purpose_nm purpose has_datum =
    let shape =
      if has_datum then
        Printf.sprintf "PlutusV3.%s[Datum; Redeemer; {[tx;d;r;own] ...}]" purpose_nm
      else
        Printf.sprintf "PlutusV3.%s[Redeemer; {[tx;r;own] ...}]" purpose_nm
    in
    let lambda_of fn_e =
      match elab cx fn_e with
      | KFn (ps, body, lsp) -> (ps, body, lsp)
      | v ->
          err "KARD-E1053" (span_of fn_e)
            (Printf.sprintf "%s needs a lambda, got %s" shape (kv_name v))
    in
    let check_params ps want =
      if List.length ps <> want then
        err "KARD-E1014" sp
          (Printf.sprintf "%s takes %d parameters, found %d" shape want
             (List.length ps))
    in
    match args with
    | [ dty_e; rty_e; fn_e ] when has_datum ->
        let dty = type_of_ast cx dty_e and rty = type_of_ast cx rty_e in
        let ps, body, _ = lambda_of fn_e in
        check_params ps 4;
        KArm
          { a_purpose = purpose; a_datum = Some dty; a_redeemer = Some rty;
            a_ps = ps; a_body = body; a_span = sp }
    | [ rty_e; fn_e ] when not has_datum ->
        let rty = type_of_ast cx rty_e in
        let ps, body, _ = lambda_of fn_e in
        check_params ps 3;
        KArm
          { a_purpose = purpose; a_datum = None; a_redeemer = Some rty;
            a_ps = ps; a_body = body; a_span = sp }
    | _ -> err "KARD-E1014" sp (Printf.sprintf "%s takes %s" shape
        (if has_datum then "a datum codec, a redeemer codec and a lambda"
         else "a redeemer codec and a lambda"))
  in
  match path with
  | [ "sha256" ] | [ "sha2_256" ] -> unary "sha256" IR.Sha2_256
  | [ "sha3" ] | [ "sha3_256" ] -> unary "sha3" IR.Sha3_256
  | [ "blake2b256" ] | [ "blake2b_256" ] -> unary "blake2b256" IR.Blake2b_256
  | [ "blake2b224" ] | [ "blake2b_224" ] -> unary "blake2b224" IR.Blake2b_224
  | [ "keccak256" ] | [ "keccak_256" ] -> unary "keccak256" IR.Keccak_256
  | [ "complement" ] -> unary "complement" IR.ComplementBytes
  | [ "serialise" ] | [ "serialize" ] -> (
      match args with
      | [ a ] ->
          let x, t = sc a in
          if not (IR.is_data_ty t) then
            err "KARD-E1020" sp
              (Printf.sprintf "serialise needs Data, got %s" (show_ty t));
          KS (IR.EUnop (IR.SerialiseData, x, sp), IR.TBytes)
      | _ -> err "KARD-E1014" sp "serialise takes one argument")
  | [ "takeConcat" ] -> (
      match args with
      | [ n; f; xs ] -> take_concat cx n f xs sp
      | _ -> err "KARD-E1014" sp "takeConcat takes (count; projection; collection)")
  | [ "sortedConcat" ] -> (
      match args with
      | [ less; proj; xs ] -> sorted_concat cx less proj xs sp
      | _ -> err "KARD-E1014" sp "sortedConcat takes (less; projection; list)")
  | [ "forRange" ] -> (
      match args with
      | [ lo; hi; bound; init; fn ] -> for_range cx lo hi bound init fn sp
      | _ -> err "KARD-E1014" sp "forRange takes (lo; hi; bound; init; lambda)")
  | [ "mapFold" ] -> (
      match args with
      | [ init; fn; m ] -> map_fold cx init fn m sp
      | _ -> err "KARD-E1014" sp "mapFold takes (init; lambda; map)")
  | [ "nil" ] -> (
      match args with
      | [ t ] ->
          let elem = type_of_ast cx t in
          KS (IR.EListNil (elem, sp), IR.TList elem)
      | _ -> err "KARD-E1014" sp "nil takes one element type (`int, `bytes, ...)")
  | [ "listAt" ] -> (
      match args with
      | [ xs; i ] ->
          let xe, xt = sc xs in
          let elem =
            match xt with
            | IR.TList t -> t
            | IR.TOpaqueData -> IR.TOpaqueData
            | _ ->
                err "KARD-E1020" sp
                  (Printf.sprintf "listAt needs a list, got %s" (show_ty xt))
          in
          KS
            ( IR.EListAt
                ( atomize cx sp xe xt, int_like (sc i) "listAt", sp ),
              IR.TOption { some_tag = 0; none_tag = 1; elem } )
      | _ -> err "KARD-E1014" sp "listAt takes (list; index)")
  | [ "mapAt" ] -> (
      match args with
      | [ m; i ] ->
          let me, mt = sc m in
          let elem =
            match mt with
            | IR.TMap { key; value } -> IR.TTuple [ key; value ]
            | _ ->
                err "KARD-E1020" sp
                  (Printf.sprintf "mapAt needs a map, got %s" (show_ty mt))
          in
          KS
            ( IR.EMapAt
                ( atomize cx sp me mt, int_like (sc i) "mapAt", sp ),
              IR.TOption { some_tag = 0; none_tag = 1; elem } )
      | _ -> err "KARD-E1014" sp "mapAt takes (map; index)")
  | [ "listRev" ] -> (
      match args with
      | [ xs ] ->
          let xe, xt = sc xs in
          (match xt with
          | IR.TList t -> KS (IR.EListRev (xe, sp), IR.TList t)
          | IR.TOpaqueData ->
              KS (IR.EListRev (xe, sp), IR.TList IR.TOpaqueData)
          | _ ->
              err "KARD-E1020" sp
                (Printf.sprintf "listRev needs a list, got %s" (show_ty xt)))
      | _ -> err "KARD-E1014" sp "listRev takes one list")
  | [ "matchList" ] -> (
      match args with
      | [ xs; nil_e; cons_e ] -> match_list cx xs nil_e cons_e sp
      | _ ->
          err "KARD-E1014" sp
            "matchList takes (list; nil arm; {[h;t] ...} cons arm)")
  | [ "foldTree" ] | [ "foldtree" ] -> (
      match args with
      | root_e :: rty_e :: arm_es -> fold_tree cx root_e rty_e arm_es sp
      | _ ->
          err "KARD-E1014" sp
            "foldTree takes (root; ResultTy; (tag; fields; lambda); ...)")
  | [ "cons" ] | [ "consByte" ] -> (
      match args with
      | [ n; bs ] ->
          KS
            ( IR.EBinop (IR.ConsByte, int_like (sc n) "cons", bytes_like (sc bs) "cons", sp),
              IR.TBytes )
      | _ -> err "KARD-E1014" sp "cons takes (byte; bytes)")
  | [ "len" ] -> (
      match args with
      | [ a ] -> KS (IR.EUnop (IR.ByteLength, bytes_like (sc a) "len", sp), IR.TInt)
      | _ -> err "KARD-E1014" sp "len takes one argument")
  | [ "slice" ] -> (
      match args with
      | [ st; ln; bs ] ->
          KS
            ( IR.ETernop
                ( IR.SliceBytes, int_like (sc st) "slice", int_like (sc ln) "slice",
                  bytes_like (sc bs) "slice", sp ),
              IR.TBytes )
      | _ -> err "KARD-E1014" sp "slice takes (start; length; bytes)")
  | [ "at" ] -> (
      match args with
      | [ bs; i ] ->
          KS
            ( IR.EBinop (IR.IndexByte, bytes_like (sc bs) "at", int_like (sc i) "at", sp),
              IR.TInt )
      | _ -> err "KARD-E1014" sp "at takes (bytes; index)")
  | [ "mulDiv" ] -> (
      match args with
      | [ a; b; c ] ->
          KS
            ( IR.ETernop
                ( IR.MulDiv, int_like (sc a) "mulDiv", int_like (sc b) "mulDiv",
                  int_like (sc c) "mulDiv", sp ),
              IR.TInt )
      | _ -> err "KARD-E1014" sp "mulDiv takes three integers")
  | [ "intToBytes" ] -> (
      match args with
      | [ be; w; n ] ->
          KS
            ( IR.ETernop
                ( IR.IntegerToByteString, bool_arg (sc be) "intToBytes",
                  int_like (sc w) "intToBytes", int_like (sc n) "intToBytes",
                  sp ),
              IR.TBytes )
      | _ -> err "KARD-E1014" sp "intToBytes takes (big-endian; width; value)")
  | [ "bytesToInt" ] -> (
      match args with
      | [ be; bs ] ->
          KS
            ( IR.EBinop
                ( IR.ByteStringToInteger, bool_arg (sc be) "bytesToInt",
                  bytes_like (sc bs) "bytesToInt", sp ),
              IR.TInt )
      | _ -> err "KARD-E1014" sp "bytesToInt takes (big-endian; bytes)")
  | [ "shift" ] -> (
      match args with
      | [ bs; n ] ->
          KS
            ( IR.EBinop
                ( IR.ShiftBytes, bytes_like (sc bs) "shift",
                  int_like (sc n) "shift", sp ),
              IR.TBytes )
      | _ -> err "KARD-E1014" sp "shift takes (bytes; places)")
  | [ "rotate" ] -> (
      match args with
      | [ bs; n ] ->
          KS
            ( IR.EBinop
                ( IR.RotateBytes, bytes_like (sc bs) "rotate",
                  int_like (sc n) "rotate", sp ),
              IR.TBytes )
      | _ -> err "KARD-E1014" sp "rotate takes (bytes; places)")
  | [ "bit" ] -> (
      match args with
      | [ bs; i ] ->
          KS
            ( IR.EBinop
                ( IR.ReadBit, bytes_like (sc bs) "bit", int_like (sc i) "bit",
                  sp ),
              IR.TBool )
      | _ -> err "KARD-E1014" sp "bit takes (bytes; index)")
  | [ "setBits" ] -> (
      match args with
      | [ bs; idxs; b ] ->
          let ie, it = sc idxs in
          if not (IR.equal_ty it (IR.TList IR.TInt)) then
            err "KARD-E1020" sp
              (Printf.sprintf
                 "setBits takes (bytes; integer list; Boolean): decode an index list first (`PlutusV3.list[`int] $ xs`), got %s"
                 (show_ty it));
          KS
            ( IR.ETernop
                ( IR.WriteBits, bytes_like (sc bs) "setBits", ie,
                  bool_arg (sc b) "setBits", sp ),
              IR.TBytes )
      | _ -> err "KARD-E1014" sp "setBits takes (bytes; indices; Boolean)")
  | [ "popcnt" ] -> (
      match args with
      | [ a ] ->
          KS (IR.EUnop (IR.CountSetBits, bytes_like (sc a) "popcnt", sp), IR.TInt)
      | _ -> err "KARD-E1014" sp "popcnt takes one byte string")
  | [ "ffs" ] -> (
      match args with
      | [ a ] ->
          KS (IR.EUnop (IR.FindFirstSetBit, bytes_like (sc a) "ffs", sp), IR.TInt)
      | _ -> err "KARD-E1014" sp "ffs takes one byte string")
  | [ "replicateByte" ] -> (
      match args with
      | [ n; b ] ->
          KS
            ( IR.EBinop
                ( IR.ReplicateByte, int_like (sc n) "replicateByte",
                  int_like (sc b) "replicateByte", sp ),
              IR.TBytes )
      | _ -> err "KARD-E1014" sp "replicateByte takes (count; byte)")
  | [ "ripemd160" ] | [ "ripemd_160" ] -> unary "ripemd160" IR.Ripemd160
  | [ "expMod" ] -> (
      match args with
      | [ b; e; m ] ->
          KS
            ( IR.ETernop
                ( IR.ExpModInteger, int_like (sc b) "expMod",
                  int_like (sc e) "expMod", int_like (sc m) "expMod", sp ),
              IR.TInt )
      | _ -> err "KARD-E1014" sp "expMod takes (base; exponent; modulus)")
  | [ "valueOf" ] -> (
      (* [PlutusV3.valueOf[v; pol; tok]]: the quantity of one asset in a
         raw Value map; an absent policy or token is 0. *)
      match args with
      | [ v; pol; tok ] ->
          let ve = value_arg (sc v) "valueOf" in
          KS
            ( value_of_ir cx sp ve
                (bytes_like (sc pol) "valueOf") (bytes_like (sc tok) "valueOf"),
              IR.TInt )
      | _ -> err "KARD-E1014" sp "valueOf takes (value; policy; token)")
  | [ "valueGeq" ] -> (
      (* [PlutusV3.valueGeq[a; b]]: Plutus [geq]: every (policy, token)
         of the union has [a >= b] (an absent entry is 0). *)
      match args with
      | [ a; b ] ->
          let ae = atomize cx sp (value_arg (sc a) "valueGeq") value_ty
          and be = atomize cx sp (value_arg (sc b) "valueGeq") value_ty in
          KS (value_geq_ir cx sp ae be, IR.TBool)
      | _ -> err "KARD-E1014" sp "valueGeq takes two Values")
  | [ "valueEq" ] -> (
      (* [PlutusV3.valueEq[a; b]]: the Values are equal as multi-asset
         amounts, whatever their map order or zero entries. *)
      match args with
      | [ a; b ] ->
          let ae = atomize cx sp (value_arg (sc a) "valueEq") value_ty
          and be = atomize cx sp (value_arg (sc b) "valueEq") value_ty in
          KS
            ( IR.EBinop
                (IR.And, value_geq_ir cx sp ae be, value_geq_ir cx sp be ae, sp),
              IR.TBool )
      | _ -> err "KARD-E1014" sp "valueEq takes two Values")
  | [ "valueQty" ] -> (
      (* [PlutusV3.valueQty[v; pol; tok]]: the quantity of one asset in
         an arbitrary (Data-level) Value map; a missing policy or token
         is 0. The direct single-prim spelling of the quantity probe
         ([EValueQty]); [valueOf] is the structural nested-lookup
         spelling over the same raw Value shape. *)
      match args with
      | [ v; pol; tok ] ->
          let ve = value_arg (sc v) "valueQty" in
          KS
            ( IR.EValueQty
                ( ve, bytes_like (sc pol) "valueQty",
                  bytes_like (sc tok) "valueQty", sp ),
              IR.TInt )
      | _ -> err "KARD-E1014" sp "valueQty takes (value; policy; token)")
  | [ "valueLovelace" ] -> (
      (* [PlutusV3.valueLovelace[v]]: the lovelace in an arbitrary
         (Data-level) Value map (missing = 0). Lowers to
         [EValueLovelace]. *)
      match args with
      | [ v ] ->
          KS
            ( IR.EValueLovelace (value_arg (sc v) "valueLovelace", sp),
              IR.TInt )
      | _ -> err "KARD-E1014" sp "valueLovelace takes one Value")
  | [ "verifyEd25519" ] | [ "ed25519" ] -> verify "verifyEd25519" IR.VerifyEd25519
  | [ "verifyEcdsa" ] | [ "ecdsa_secp256k1" ] -> verify "verifyEcdsa" IR.VerifyEcdsaSecp256k1
  | [ "verifySchnorr" ] | [ "schnorr_secp256k1" ] ->
      verify "verifySchnorr" IR.VerifySchnorrSecp256k1
  | [ "spending" ] -> (
      (* Datum-read arms take [Datum; Redeemer; fn]; datum-unread arms
         take [Redeemer; fn], mirroring the top-level spending forms. *)
      match args with
      | [ _; _; _ ] ->
          arm_of "spending" Cabol_kernel.Script_context.Spending true
      | [ _; _ ] -> arm_of "spending" Cabol_kernel.Script_context.Spending false
      | _ ->
          err "KARD-E1014" sp
            "PlutusV3.spending takes a datum codec, a redeemer codec and a lambda, or (datum unread) a redeemer codec and a lambda")
  | [ "minting" ] -> arm_of "minting" Cabol_kernel.Script_context.Minting false
  | [ "rewarding" ] -> arm_of "rewarding" Cabol_kernel.Script_context.Rewarding false
  | [ "certifying" ] -> arm_of "certifying" Cabol_kernel.Script_context.Certifying false
  | [ "voting" ] -> arm_of "voting" Cabol_kernel.Script_context.Voting false
  | [ "proposing" ] -> arm_of "proposing" Cabol_kernel.Script_context.Proposing false
  | [ "dispatch" ] -> (
      let arms =
        List.map
          (fun a ->
            match elab cx a with
            | KArm s -> s
            | v ->
                err "KARD-E1052" (span_of a)
                  (Printf.sprintf "PlutusV3.dispatch takes dispatch arms (`PlutusV3.spending[Datum; Redeemer; fn]` etc.), got %s"
                     (kv_name v)))
          args
      in
      if arms = [] then
        err "KARD-E1052" sp "PlutusV3.dispatch needs at least one arm";
      let seen = ref [] in
      List.iter
        (fun (s : arm_spec) ->
          if List.mem s.a_purpose !seen then
            err "KARD-E1052" s.a_span
              (Printf.sprintf "PlutusV3.dispatch repeats the `%s` purpose"
                 (Cabol_kernel.Script_context.purpose_to_string s.a_purpose));
          seen := s.a_purpose :: !seen)
        arms;
      KDispatch arms)
  | [ "constr" ] -> (
      match args with
      | [ Int (tag, _); fields ]
        when (match fields with Dyad ("!", _, _, _) | Empty _ -> true | _ -> false) ->
          KConstr { c_tag = Z.to_int tag; c_fields = fields_of_ast cx sp fields }
      | [ Int (tag, _); xs ] ->
          (* A Data field list builds a fresh Constr Data value (the
             fields usually come from [unConstrFields] or a decoded
             [`data] list). *)
          let xe, xt = sc xs in
          if not (IR.equal_ty xt (IR.TList IR.TOpaqueData)) then
            err "KARD-E1035" sp
              (Printf.sprintf
                 "PlutusV3.constr[tag; fields] takes a Data field list, got %s"
                 (show_ty xt));
          KS (IR.EBinop (IR.ConstrData, IR.EInt (tag, sp), xe, sp), IR.TOpaqueData)
      | [ te; xs ] ->
          (* A computed tag over a Data field list. *)
          let xe, xt = sc xs in
          if not (IR.equal_ty xt (IR.TList IR.TOpaqueData)) then
            err "KARD-E1035" sp
              (Printf.sprintf
                 "PlutusV3.constr[tag; fields] takes a Data field list, got %s"
                 (show_ty xt));
          KS
            ( IR.EBinop (IR.ConstrData, int_like (sc te) "constr", xe, sp),
              IR.TOpaqueData )
      | _ -> err "KARD-E1035" sp "PlutusV3.constr[tag; `field ! type ...] takes an integer tag and a dictionary, or PlutusV3.constr[tag; fields] a Data field list")
  | [ "iData" ] -> (
      match args with
      | [ a ] ->
          KS (IR.EUnop (IR.IData, int_like (sc a) "iData", sp), IR.TOpaqueData)
      | _ -> err "KARD-E1014" sp "iData takes one integer")
  | [ "bData" ] -> (
      match args with
      | [ a ] ->
          KS (IR.EUnop (IR.BData, bytes_like (sc a) "bData", sp), IR.TOpaqueData)
      | _ -> err "KARD-E1014" sp "bData takes one byte string")
  | [ "listData" ] -> (
      match args with
      | [ a ] ->
          let xe, xt = sc a in
          if not (IR.equal_ty xt (IR.TList IR.TOpaqueData)) then
            err "KARD-E1020" sp
              (Printf.sprintf "listData takes a Data list, got %s" (show_ty xt));
          KS (IR.EUnop (IR.ListData, xe, sp), IR.TOpaqueData)
      | _ -> err "KARD-E1014" sp "listData takes one Data list")
  | [ "mapData" ] -> (
      match args with
      | [ a ] ->
          let xe, xt = sc a in
          if
            not
              (IR.equal_ty xt
                 (IR.TList (IR.TTuple [ IR.TOpaqueData; IR.TOpaqueData ])))
          then
            err "KARD-E1020" sp
              (Printf.sprintf "mapData takes a Data pair list, got %s" (show_ty xt));
          KS (IR.EUnop (IR.MapData, xe, sp), IR.TOpaqueData)
      | _ -> err "KARD-E1014" sp "mapData takes one Data pair list")
  | [ "unConstrTag" ] -> (
      match args with
      | [ a ] ->
          let xe, xt = sc a in
          KS (IR.EUnop (IR.UnConstrTag, data_arg (xe, xt) "unConstrTag", sp), IR.TInt)
      | _ -> err "KARD-E1014" sp "unConstrTag takes one Data value")
  | [ "unConstrFields" ] -> (
      match args with
      | [ a ] ->
          let xe, xt = sc a in
          KS
            ( IR.EUnop (IR.UnConstrFields, data_arg (xe, xt) "unConstrFields", sp),
              IR.TList IR.TOpaqueData )
      | _ -> err "KARD-E1014" sp "unConstrFields takes one Data value")
  | [ "unI" ] -> (
      match args with
      | [ a ] ->
          let xe, xt = sc a in
          KS (IR.EUnop (IR.UnIData, data_arg (xe, xt) "unI", sp), IR.TInt)
      | _ -> err "KARD-E1014" sp "unI takes one Data value")
  | [ "unB" ] -> (
      match args with
      | [ a ] ->
          let xe, xt = sc a in
          KS (IR.EUnop (IR.UnBData, data_arg (xe, xt) "unB", sp), IR.TBytes)
      | _ -> err "KARD-E1014" sp "unB takes one Data value")
  | [ "unList" ] -> (
      match args with
      | [ a ] ->
          let xe, xt = sc a in
          KS
            ( IR.EUnop (IR.UnListData, data_arg (xe, xt) "unList", sp),
              IR.TList IR.TOpaqueData )
      | _ -> err "KARD-E1014" sp "unList takes one Data value")
  | [ "unMap" ] -> (
      match args with
      | [ a ] ->
          let xe, xt = sc a in
          KS
            ( IR.EUnop
                (IR.UnMapData, data_arg (xe, xt) "unMap", sp),
              IR.TList (IR.TTuple [ IR.TOpaqueData; IR.TOpaqueData ]) )
      | _ -> err "KARD-E1014" sp "unMap takes one Data value")
  | [ "blsG1Add" ] -> (
      match args with
      | [ a; b ] ->
          KS
            ( IR.EBinop (IR.BlsG1Add, g1_arg (sc a) "blsG1Add", g1_arg (sc b) "blsG1Add", sp),
              IR.TBlsG1 )
      | _ -> err "KARD-E1014" sp "blsG1Add takes two G1 points")
  | [ "blsG1Eq" ] -> (
      match args with
      | [ a; b ] ->
          KS
            ( IR.EBinop (IR.BlsG1Equal, g1_arg (sc a) "blsG1Eq", g1_arg (sc b) "blsG1Eq", sp),
              IR.TBool )
      | _ -> err "KARD-E1014" sp "blsG1Eq takes two G1 points")
  | [ "blsG1Mul" ] -> (
      match args with
      | [ n; p ] ->
          KS
            ( IR.EBinop (IR.BlsG1ScalarMul, int_like (sc n) "blsG1Mul", g1_arg (sc p) "blsG1Mul", sp),
              IR.TBlsG1 )
      | _ -> err "KARD-E1014" sp "blsG1Mul takes (scalar; point)")
  | [ "blsG1Hash" ] -> (
      match args with
      | [ dst; msg ] ->
          KS
            ( IR.EBinop
                ( IR.BlsG1HashToGroup, bytes_like (sc dst) "blsG1Hash",
                  bytes_like (sc msg) "blsG1Hash", sp ),
              IR.TBlsG1 )
      | _ -> err "KARD-E1014" sp "blsG1Hash takes (domain-tag; message)")
  | [ "blsG1Neg" ] -> (
      match args with
      | [ a ] -> KS (IR.EUnop (IR.BlsG1Neg, g1_arg (sc a) "blsG1Neg", sp), IR.TBlsG1)
      | _ -> err "KARD-E1014" sp "blsG1Neg takes one G1 point")
  | [ "blsG1Compress" ] -> (
      match args with
      | [ a ] ->
          KS (IR.EUnop (IR.BlsG1Compress, g1_arg (sc a) "blsG1Compress", sp), IR.TBytes)
      | _ -> err "KARD-E1014" sp "blsG1Compress takes one G1 point")
  | [ "blsG1Uncompress" ] -> (
      match args with
      | [ a ] ->
          KS (IR.EUnop (IR.BlsG1Uncompress, bytes_like (sc a) "blsG1Uncompress", sp), IR.TBlsG1)
      | _ -> err "KARD-E1014" sp "blsG1Uncompress takes bytes")
  | [ "blsG2Add" ] -> (
      match args with
      | [ a; b ] ->
          KS
            ( IR.EBinop (IR.BlsG2Add, g2_arg (sc a) "blsG2Add", g2_arg (sc b) "blsG2Add", sp),
              IR.TBlsG2 )
      | _ -> err "KARD-E1014" sp "blsG2Add takes two G2 points")
  | [ "blsG2Eq" ] -> (
      match args with
      | [ a; b ] ->
          KS
            ( IR.EBinop (IR.BlsG2Equal, g2_arg (sc a) "blsG2Eq", g2_arg (sc b) "blsG2Eq", sp),
              IR.TBool )
      | _ -> err "KARD-E1014" sp "blsG2Eq takes two G2 points")
  | [ "blsG2Mul" ] -> (
      match args with
      | [ n; p ] ->
          KS
            ( IR.EBinop (IR.BlsG2ScalarMul, int_like (sc n) "blsG2Mul", g2_arg (sc p) "blsG2Mul", sp),
              IR.TBlsG2 )
      | _ -> err "KARD-E1014" sp "blsG2Mul takes (scalar; point)")
  | [ "blsG2Hash" ] -> (
      match args with
      | [ dst; msg ] ->
          KS
            ( IR.EBinop
                ( IR.BlsG2HashToGroup, bytes_like (sc dst) "blsG2Hash",
                  bytes_like (sc msg) "blsG2Hash", sp ),
              IR.TBlsG2 )
      | _ -> err "KARD-E1014" sp "blsG2Hash takes (domain-tag; message)")
  | [ "blsG2Neg" ] -> (
      match args with
      | [ a ] -> KS (IR.EUnop (IR.BlsG2Neg, g2_arg (sc a) "blsG2Neg", sp), IR.TBlsG2)
      | _ -> err "KARD-E1014" sp "blsG2Neg takes one G2 point")
  | [ "blsG2Compress" ] -> (
      match args with
      | [ a ] ->
          KS (IR.EUnop (IR.BlsG2Compress, g2_arg (sc a) "blsG2Compress", sp), IR.TBytes)
      | _ -> err "KARD-E1014" sp "blsG2Compress takes one G2 point")
  | [ "blsG2Uncompress" ] -> (
      match args with
      | [ a ] ->
          KS (IR.EUnop (IR.BlsG2Uncompress, bytes_like (sc a) "blsG2Uncompress", sp), IR.TBlsG2)
      | _ -> err "KARD-E1014" sp "blsG2Uncompress takes bytes")
  | [ "blsMillerLoop" ] -> (
      match args with
      | [ a; b ] ->
          KS
            ( IR.EBinop
                ( IR.BlsMillerLoop, g1_arg (sc a) "blsMillerLoop",
                  g2_arg (sc b) "blsMillerLoop", sp ),
              IR.TBlsMlResult )
      | _ -> err "KARD-E1014" sp "blsMillerLoop takes (G1; G2)")
  | [ "blsMulMl" ] -> (
      match args with
      | [ a; b ] ->
          KS
            ( IR.EBinop (IR.BlsMulMlResult, ml_arg (sc a) "blsMulMl", ml_arg (sc b) "blsMulMl", sp),
              IR.TBlsMlResult )
      | _ -> err "KARD-E1014" sp "blsMulMl takes two Miller-loop results")
  | [ "blsFinalVerify" ] -> (
      match args with
      | [ a; b ] ->
          KS
            ( IR.EBinop
                ( IR.BlsFinalVerify, ml_arg (sc a) "blsFinalVerify",
                  ml_arg (sc b) "blsFinalVerify", sp ),
              IR.TBool )
      | _ -> err "KARD-E1014" sp "blsFinalVerify takes two Miller-loop results")
  | [ "variant" ] -> (
      match args with
      | [ Dyad ("!", Sym (names, _), rhs, _) ] ->
          let codecs = values_of names rhs sp in
          if List.length names <> List.length codecs then
            err "KARD-E1035" sp "variant: tag names and codecs differ in count";
          let arms =
            List.map2
              (fun n c ->
                let c = constr_of_kv sp (elab cx c) in
                { IR.arm_tag = c.c_tag; arm_name = n; arm_fields = c.c_fields })
              names codecs
          in
          let tags = List.map (fun (a : IR.variant_arm) -> a.arm_tag) arms in
          if List.length (List.sort_uniq compare tags) <> List.length tags then
            err "KARD-E1035" sp "variant arms must use distinct Constr tags";
          KType (IR.TVariant { name = "variant"; arms })
      | _ -> err "KARD-E1035" sp "PlutusV3.variant[`A`B ! (codecA; codecB)]")
  | [ "option" ] -> (
      match args with
      | [ t ] ->
          KType (IR.TOption { some_tag = 0; none_tag = 1; elem = type_of_ast cx t })
      | _ -> err "KARD-E1035" sp "PlutusV3.option[type]")
  | [ "list" ] -> (
      match args with
      | [ t ] -> KType (IR.TList (type_of_ast cx t))
      | _ -> err "KARD-E1035" sp "PlutusV3.list[type]")
  | [ "map" ] -> (
      match args with
      | [ k; v ] ->
          KType (IR.TMap { key = type_of_ast cx k; value = type_of_ast cx v })
      | _ -> err "KARD-E1035" sp "PlutusV3.map[key; value]")
  | name ->
      err "KARD-E1013" sp
        (Printf.sprintf "unknown PlutusV3 entry `PlutusV3.%s`" (String.concat "." name))

(* ------------------------------------------------------------------ *)
(* Modules                                                             *)
(* ------------------------------------------------------------------ *)

type vspec = {
  v_name : string;
  v_purpose : Cabol_kernel.Script_context.purpose option;
  v_datum : IR.ty option;
  v_redeemer : IR.ty option;
  v_logic : string list * expr list * span;
  v_arms : arm_spec list;
  v_span : span;
}

type checked = {
  c_name : string;
  c_params : (string * IR.ty) list;
  c_globals : (string * kv) list;
  c_vspec : vspec;
  c_path : string;
}

let combinators =
  let open Cabol_kernel.Script_context in
  [ ("spending", Some Spending); ("minting", Some Minting);
    ("certifying", Some Certifying); ("rewarding", Some Rewarding);
    ("voting", Some Voting); ("proposing", Some Proposing);
    ("validator", None) ]

let new_cx globals =
  { env = [];
    globals;
    refs = [];
    guards = [];
    frame = ref [];
    fresh = ref 0;
    spec_fns = ref [];
    spec_done = ref [];
    spec_busy = ref [];
    spec_counter = ref 0;
    share_reductions = false }

(** Name a freshly built codec after the binding that introduces it. *)
let name_codec n = function
  | KConstr c ->
      KType
        (IR.TRecord
           { name = n; constr_tag = c.c_tag; arity = IR.Exact_arity;
             fields = c.c_fields })
  | KType (IR.TVariant v) -> KType (IR.TVariant { v with name = n })
  | v -> v

let check_module (m : module_) : checked =
  let globals = ref [] in
  let params = ref [] in
  let vspecs = ref [] in
  let export = ref None in
  let mk () = new_cx !globals in
  let lambda_of cx sp (e : expr) =
    match elab cx e with
    | KFn (ps, body, lsp) -> (ps, body, lsp)
    | _ -> err "KARD-E1036" sp "the validator logic must be a lambda {[tx;...] ...}"
  in
  List.iter
    (fun (st : expr) ->
      match st with
      | Assign (n, App (Name ([ "PlutusV3"; "param" ], _), [ t ], psp), _) ->
          if List.mem_assoc n !params then
            err "KARD-E1037" psp (Printf.sprintf "parameter `%s` declared twice" n);
          let ty = type_of_ast (mk ()) t in
          params := !params @ [ (n, ty) ];
          globals := (n, KS (IR.EVar (n, psp), ty)) :: !globals
      | Assign (n, App (Name ([ "PlutusV3"; comb ], _), args, csp), asp)
        when List.mem_assoc comb combinators -> (
          let cx = mk () in
          let purpose = List.assoc comb combinators in
          let ty a = type_of_ast cx a in
          let spec =
            match (comb, args) with
            | "spending", [ d; r; l ] ->
                { v_name = n; v_purpose = purpose; v_datum = Some (ty d);
                  v_redeemer = Some (ty r); v_logic = lambda_of cx csp l;
                  v_arms = []; v_span = asp }
            | "spending", [ r; l ] ->
                (* Datum-unread spending: the script pins the spending
                   purpose but never decodes the datum, so datum-less
                   spends stay admissible (the datum prelude is skipped
                   exactly like the minting family). *)
                { v_name = n; v_purpose = purpose; v_datum = None;
                  v_redeemer = Some (ty r); v_logic = lambda_of cx csp l;
                  v_arms = []; v_span = asp }
            | "validator", [ l ] ->
                { v_name = n; v_purpose = None; v_datum = None;
                  v_redeemer = None; v_logic = lambda_of cx csp l; v_arms = [];
                  v_span = asp }
            | ( ("minting" | "certifying" | "rewarding" | "voting" | "proposing"),
                [ r; l ] ) ->
                { v_name = n; v_purpose = purpose; v_datum = None;
                  v_redeemer = Some (ty r); v_logic = lambda_of cx csp l;
                  v_arms = []; v_span = asp }
            | _ ->
                err "KARD-E1038" csp
                  (match comb with
                  | "spending" -> "PlutusV3.spending[Datum; Redeemer; {[tx;d;r;own] ...}] or PlutusV3.spending[Redeemer; {[tx;r;own] ...}] (datum unread)"
                  | "validator" -> "PlutusV3.validator[{[tx] ...}]"
                  | c -> Printf.sprintf "PlutusV3.%s[Redeemer; {[tx;r;own] ...}]" c)
          in
          vspecs := (n, spec) :: !vspecs)
      | Assign (n, ((App (Name ([ "PlutusV3"; "dispatch" ], _), _, _)) as app), asp) ->
          (* A multi-purpose validator: each arm is a purpose combinator
             applied inline (`PlutusV3.spending[Datum; Redeemer; fn]`). *)
          let cx = mk () in
          let arms =
            match elab cx app with
            | KDispatch arms -> arms
            | v ->
                err "KARD-E1052" asp
                  (Printf.sprintf "a dispatch validator binds `PlutusV3.dispatch[...]`, got %s"
                     (kv_name v))
          in
          if !(cx.frame) <> [] then
            err "KARD-E1039" asp "a dispatch validator must be a closed constant";
          vspecs :=
            ( n,
              { v_name = n; v_purpose = None; v_datum = None; v_redeemer = None;
                v_logic = ([], [], asp); v_arms = arms; v_span = asp } )
            :: !vspecs
      | App (Name ([ "PlutusV3"; "export" ], _), [ Sym ([ _ ], _); Name ([ n ], _) ], _) ->
          export := Some n
      | Assign (n, rhs, _) ->
          let cx = mk () in
          let v = name_codec n (elab cx rhs) in
          if !(cx.frame) <> [] then
            err "KARD-E1039" (span_of rhs) "a top-level binding must be a closed constant";
          globals := (n, v) :: !globals
      | other ->
          err "KARD-E1039" (span_of other)
            "a top-level statement is a binding `name: expr` or PlutusV3.export[`name; name]")
    m.stmts;
  let vspec =
    match (!export, !vspecs) with
    | Some n, specs -> (
        match List.assoc_opt n specs with
        | Some s -> s
        | None ->
            let sp =
              match m.stmts with s :: _ -> span_of s | [] -> assert false
            in
            err "KARD-E1060" sp
              (Printf.sprintf "PlutusV3.export names `%s`, which is not a validator" n))
    | None, [ (_, s) ] ->
        err "KARD-E1060" s.v_span
          "no entry selected: add PlutusV3.export[`name; name] naming the validator"
    | None, [] ->
        let sp = match m.stmts with s :: _ -> span_of s | [] ->
          { D.filename = m.source_path; line_start = 1; line_end = 1; col_start = 0; col_end = 0 } in
        err "KARD-E1060" sp "the module declares no validator (PlutusV3.spending[...] etc.)"
    | None, _ ->
        err "KARD-E1060" (snd (List.hd !vspecs)).v_span
          "several validators: select one with PlutusV3.export[`name; name]"
  in
  let name = Filename.remove_extension (Filename.basename m.source_path) in
  { c_name = name; c_params = !params; c_globals = !globals; c_vspec = vspec;
    c_path = m.source_path }

(** Elaborate the validator logic applied to [args] (the transaction view is
    added by this function as the first argument). The result is a Boolean
    [Cardano_ir] expression whose unique-index forms are in must-true
    position. *)
let elab_logic ~share_reductions (c : checked) (args : kv list) : IR.expr * IR.fn_decl list =
  let cx = { (new_cx c.c_globals) with share_reductions } in
  let ps, body, lsp = c.c_vspec.v_logic in
  let sp = c.c_vspec.v_span in
  let args = KTx :: args in
  if List.length ps <> List.length args then
    err "KARD-E1014" lsp
      (Printf.sprintf "the logic lambda takes %d parameter(s) here (tx plus %d), found %d"
         (List.length args) (List.length args - 1) (List.length ps));
  let bound = List.map2 (fun p a -> (p, a)) ps args in
  let cx' = { (lambda_cx cx) with env = bound } in
  let (r, lets) =
    collect cx' (fun () -> elab_block ~mt:true cx' body lsp)
  in
  match r with
  | KS (e, IR.TBool) -> (wrap_lets lets e, List.rev !(cx.spec_fns))
  | KS (_, t) ->
      err "KARD-E1023" lsp
        (Printf.sprintf "the validator logic must return a Boolean, got %s" (show_ty t))
  | v ->
      ignore sp;
      err "KARD-E1023" lsp
        (Printf.sprintf "the validator logic must return a Boolean, got %s" (kv_name v))

(** Whether the surface name [n] occurs in the arm body (mirrors the
    prelude-keep rule: an unmentioned parameter stays unbound). *)
let rec uses_arm n (e : expr) : bool =
  match e with
  | Name (m :: _, _) -> m = n
  | Name ([], _) | Int _ | Bool _ | Bytes _ | Str _ | Sym _ | Empty _ -> false
  | Monad (_, x, _) | Derived (_, _, x, _) | Assign (_, x, _) ->
      uses_arm n x
  | Dyad (_, a, b, _) | Each (a, b, _) -> uses_arm n a || uses_arm n b
  | App (f, xs, _) -> uses_arm n f || List.exists (uses_arm n) xs
  | Lambda (_, xs, _) | Cond (xs, _) | Block (xs, _) | List (xs, _) ->
      List.exists (uses_arm n) xs

(** Fresh KS binding for a runtime value supplied by the purpose prelude. *)
let scalar_arg name ty sp = KS (IR.EVar (name, sp), ty)

(** Elaborate one dispatch arm: bind the transaction view, the arm's
    datum (spending only), redeemer and subject, then elaborate the arm
    body to a Boolean. Returns the prelude lets and the body. *)
let elab_arm (c : checked) (shared : cx) (s : arm_spec) :
    (string * IR.ty * IR.expr) list * IR.expr * IR.fn_decl list =
  let open Cabol_kernel.Script_context in
  (* Share one specialization registry across every dispatch arm: a
     fresh registry per arm resets [spec_counter], colliding
     [H__spec_<n>] names (CIR-E-DUP) when several arms specialize. *)
  let cx =
    { (new_cx c.c_globals) with
      spec_fns = shared.spec_fns;
      spec_done = shared.spec_done;
      spec_busy = shared.spec_busy;
      spec_counter = shared.spec_counter;
      share_reductions = shared.share_reductions }
  in
  let fns_before = !(cx.spec_fns) in
  let sp = s.a_span in
  let ps = s.a_ps in
  let take i =
    match List.nth_opt ps i with
    | Some p -> p
    | None ->
        err "KARD-E1014" sp
          "a dispatch arm lambda names every bound value ([tx;d;r;own] for spending, [tx;r;own] otherwise)"
  in
  let has_datum_arm = Option.is_some s.a_datum in
  let tx_p, r_p, own_p =
    match (s.a_purpose, has_datum_arm) with
    | Spending, true -> (take 0, take 2, take 3)
    | Spending, false -> (take 0, take 1, take 2)
    | _ -> (take 0, take 1, take 2)
  in
  let kvs = ref [] and binds = ref [] in
  let push kv = kvs := !kvs @ [ kv ] in
  let bind x ty e = binds := !binds @ [ (x, ty, e) ] in
  let datum_n, redeemer_n, own_n = ("k_datum", "k_redeemer", "k_own") in
  let used p = List.exists (uses_arm p) s.a_body && List.mem p ps in
  (match s.a_datum with
  | Some dty ->
      bind datum_n dty (IR.EDatum (dty, sp));
      push (scalar_arg datum_n dty sp)
  | None -> ());
  (match s.a_redeemer with
  | Some rty ->
      bind redeemer_n rty (IR.ERedeemer (rty, sp));
      push (scalar_arg redeemer_n rty sp)
  | None -> ());
  let subject_wanted =
    match List.nth_opt ps (List.length !kvs + 1) with
    | Some p -> used p
    | None -> false
  in
  (match s.a_purpose with
  | Spending ->
      if subject_wanted then bind own_n IR.THash28 (IR.EOwnScriptHash sp);
      push (scalar_arg own_n IR.THash28 sp)
  | Minting ->
      if subject_wanted then
        bind own_n IR.THash28
          (IR.EUnop (IR.DecodeData IR.THash28, IR.EScriptSubject sp, sp));
      push (scalar_arg own_n IR.THash28 sp)
  | Rewarding | Certifying | Voting | Proposing ->
      if subject_wanted then bind own_n IR.TOpaqueData (IR.EScriptSubject sp);
      push (scalar_arg own_n IR.TOpaqueData sp));
  let args =
    match (s.a_purpose, has_datum_arm) with
    | Spending, true -> (
        match !kvs with
        | [ d; r; own ] -> [ KTx; d; r; own ]
        | _ -> assert false)
    | Spending, false -> (
        match !kvs with
        | [ r; own ] -> [ KTx; r; own ]
        | _ -> assert false)
    | _ -> (
        match !kvs with
        | [ r; own ] -> [ KTx; r; own ]
        | _ -> assert false)
  in
  let names =
    match (s.a_purpose, has_datum_arm) with
    | Spending, true -> [ tx_p; take 1; r_p; own_p ]
    | Spending, false -> [ tx_p; r_p; own_p ]
    | _ -> [ tx_p; r_p; own_p ]
  in
  let bound = List.map2 (fun p a -> (p, a)) names args in
  let cx' = { (lambda_cx cx) with env = bound } in
  let lsp =
    match s.a_body with b :: _ -> span_of b | [] -> sp
  in
  let (r, lets) =
    collect cx' (fun () -> elab_block ~mt:true cx' s.a_body lsp)
  in
  let logic =
    match r with
    | KS (e, IR.TBool) -> wrap_lets lets e
    | KS (_, t) ->
        err "KARD-E1023" lsp
          (Printf.sprintf "a dispatch arm must return a Boolean, got %s" (show_ty t))
    | v ->
        err "KARD-E1023" lsp
          (Printf.sprintf "a dispatch arm must return a Boolean, got %s" (kv_name v))
  in
  let n_new = List.length !(cx.spec_fns) - List.length fns_before in
  let rec take_new n = function
    | [] -> []
    | f :: rest when n > 0 -> f :: take_new (n - 1) rest
    | _ -> []
  in
  (!binds, logic, List.rev (take_new n_new !(cx.spec_fns)))

(** Elaborate every dispatch arm of a multi-purpose validator to a
    [Cardano_ir.dispatch_arm] (each arm body is the prelude lets around
    an [ERequire] of the arm logic), together with the specialised
    [H__spec_<n>] declarations the arms emitted. *)
let dispatch_arms ~share_reductions (c : checked) : IR.dispatch_arm list * IR.fn_decl list =
  let shared = { (new_cx c.c_globals) with share_reductions } in
  let arms, fns =
    List.fold_left
      (fun (arms, fns) (s : arm_spec) ->
        let binds, logic, arm_fns = elab_arm c shared s in
        let sp = s.a_span in
        let body =
          List.fold_right
            (fun (x, ty, e) acc -> IR.ELet (x, ty, e, acc, sp))
            binds
            (IR.ERequire (logic, sp))
        in
        ( { IR.dispatch_purpose = s.a_purpose; IR.dispatch_body = body }
          :: arms,
          arm_fns @ fns ))
      ([], []) c.c_vspec.v_arms
  in
  (List.rev arms, fns)

(** The tx-bound names the prelude binds before the logic runs. *)
let scalar_kv = scalar_arg
