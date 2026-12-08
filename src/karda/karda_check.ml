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
  let need_int what =
    if not (is_int valv_ty) then
      err "KARD-E1053" sp
        (Printf.sprintf "`%s` over a list/map needs integer elements, got %s" what
           (show_ty valv_ty))
  and need_bool what =
    if valv_ty <> IR.TBool then
      err "KARD-E1053" sp
        (Printf.sprintf "`%s` over a list/map needs Boolean elements, got %s" what
           (show_ty valv_ty))
  in
  let acc = fresh cx "a" and el = fresh cx "e" and ix = fresh cx "i" in
  let ev = IR.EVar (el, sp) in
  let valv =
    match ty with
    | IR.TMap _ -> IR.EProject (ev, 1, sp)
    | _ -> ev
  in
  let acc_ty, init, body =
    match kind with
    | `Sum ->
        need_int "+/";
        ( IR.TInt, mk_int sp 0,
          fun ~acc ~elem -> IR.EBinop (IR.Add, acc, elem, sp) )
    | `Prod ->
        if (not (is_int valv_ty)) && valv_ty <> IR.TBool then
          err "KARD-E1053" sp
            (Printf.sprintf "`*/` over a list/map needs integer elements, got %s"
               (show_ty valv_ty));
        ( IR.TInt, mk_int sp 1,
          fun ~acc ~elem -> IR.EBinop (IR.Mul, acc, as_int sp elem valv_ty, sp) )
    | `All all ->
        need_bool (if all then "&/" else "|/");
        ( IR.TBool, IR.EBool (all, sp),
          fun ~acc ~elem ->
            IR.EBinop ((if all then IR.And else IR.Or), acc, elem, sp) )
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

(* ------------------------------------------------------------------ *)
(* Environment helpers                                                 *)
(* ------------------------------------------------------------------ *)

let rec last_of = function [ x ] -> x | _ :: r -> last_of r | [] -> assert false

let path_key segs = String.concat "." segs

let q_words = [ "first"; "count"; "last"; "sum"; "max"; "min"; "distinct" ]

let tx_columns =
  [ "tx.sigs"; "tx.out.{pkh,script,lovelace,datum,hasdatum,addr,asset}";
    "tx.in.{...,ref,txid,ix,out}"; "tx.ref.{...}"; "tx.mint.{pol,tok,qty}";
    "tx.wdrl.{cred,lovelace}"; "tx.votes.{voter,ballots}"; "tx.certs";
    "tx.proposals"; "tx.valid.{from,before}"; "tx.fee"; "tx.id";
    "tx.spent" ]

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
  | [ "out"; p ] -> txo IR.TxOutputs p "out"
  | [ "in"; p ] -> txo IR.TxInputs p "in"
  | [ "ref"; p ] -> txo IR.TxRefInputs p "ref"
  | [ "mint"; "pol" ] -> v IR.TxMintFlattened (VCol C_mint_pol) "mint.pol"
  | [ "mint"; "tok" ] -> v IR.TxMintFlattened (VCol C_mint_tok) "mint.tok"
  | [ "mint"; "qty" ] -> v IR.TxMintFlattened (VCol C_mint_qty) "mint.qty"
  | [ "wdrl"; "cred" ] -> v IR.TxWithdrawals (VCol C_t0) "wdrl.cred"
  | [ "wdrl"; "lovelace" ] -> v IR.TxWithdrawals (VCol C_t1) "wdrl.lovelace"
  | [ "votes"; "voter" ] -> v IR.TxVotes (VCol C_t0) "votes.voter"
  | [ "votes"; "ballots" ] -> v IR.TxVotes (VCol C_t1) "votes.ballots"
  | [ "certs" ] -> v IR.TxCerts (VCol C_elem) "certs"
  | [ "proposals" ] -> v IR.TxProposals (VCol C_elem) "proposals"
  | [ "valid"; "from" ] -> KBound Lo
  | [ "valid"; "before" ] -> KBound Hi
  | ("out" | "in" | "ref" | "mint" | "wdrl" | "votes" | "valid") :: [] ->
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
      if not (is_int ta && is_int tb) then
        err "KARD-E1020" sp
          (Printf.sprintf "comparison needs integers, got %s and %s"
             (show_ty ta) (show_ty tb));
      (IR.EBinop (op, a, b, sp), IR.TBool)
  | IR.Eq | Neq -> (IR.EBinop (op, a, b, sp), IR.TBool)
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
  | _ ->
      err "KARD-E1012" sp
        (Printf.sprintf "unknown ScriptInfo view `ctx.%s` (available: ctx.cert, ctx.proposal)"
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
      | _ ->
          err "KARD-E1040" sp
            (Printf.sprintf "`%s` of type %s has no field `%s`" key
               (show_ty ty) f))

(* -- scalars -------------------------------------------------------- *)

and to_scalar cx sp (v : kv) : IR.expr * IR.ty =
  match v with
  | KS (e, t) -> (e, t)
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
            (* A bare statement: evaluate for effect only if it is a scalar. *)
            let kv, lets = collect cx (fun () -> elab cx s) in
            ignore lets;
            ignore kv;
            go cx rest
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
  | ",", _ -> KAst (Monad (",", x, sp))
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
      match elab cx x with
      | KV vc when velem_ty vc.vc vc.ve = IR.TBool ->
          KS (all_any_vec cx sp vc ~all:(v = "&"), IR.TBool)
      | KS (e, ((IR.TList _ | IR.TMap _) as t)) ->
          KS (fold_user cx sp e t ~kind:(`All (v = "&")), IR.TBool)
      | other -> err "KARD-E1024" sp (Printf.sprintf "`%s/` needs a Boolean ledger vector or a Boolean list/map, got %s" v (kv_name other)))
  | "+", "\\" -> (
      match elab cx x with
      | KV vc -> KScan vc
      | v -> err "KARD-E1024" sp (Printf.sprintf "`+\\` needs a ledger vector, got %s" (kv_name v)))
  | _ ->
      err "KARD-E1010" sp
        (Printf.sprintf "`%s%s` is not in the statically-terminating subset (use +/ */ &/ |/ +\\)" v a)

and lambda_cx cx = { cx with env = []; refs = []; guards = [] }

and elab_each cx f x sp : kv =
  match (elab cx f, elab cx x) with
  | KFn ([ p ], body, lsp), KV vc ->
      let var = fresh cx p in
      let et = velem_ty vc.vc vc.ve in
      let cx' = { (lambda_cx cx) with env = [ (p, KS (IR.EVar (var, lsp), et)) ] } in
      let res, rt = scalar_closed cx' (Block (body, lsp)) in
      KV { vc with ve = VMap (vc.ve, var, et, res, rt) }
  | KFn _, KV _ -> err "KARD-E1010" sp "an each lambda takes exactly one parameter"
  | _ -> err "KARD-E1010" sp "`f' xs` needs a unary lambda and a ledger vector"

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
      | KS (me, (IR.TMap { key = kt; value = vt } as mt)), KS (ke, kty) ->
          (* [m @ k]: first-match map lookup; a miss is None. *)
          if not (eq_compatible kty kt) then
            err "KARD-E1053" sp
              (Printf.sprintf "map lookup needs a %s key, got %s" (show_ty kt) (show_ty kty));
          let me = atomize cx sp me mt and ke = atomize cx sp ke kty in
          KS
            ( IR.EMapLookup (me, ke, sp),
              IR.TOption { some_tag = 0; none_tag = 1; elem = vt } )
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
          KV { vc = c; ve = VAsset (pe, te); vpreds = []; vkey = "asset" }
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
      (* [n _ bs]: drop the first [n] bytes. *)
      match (elab cx a, elab cx b) with
      | KS (n, t), KS (bs, bt) when is_int t && IR.is_bytes_like bt ->
          let bs = atomize cx sp bs bt and n = atomize cx sp n t in
          KS
            ( IR.ETernop
                ( IR.SliceBytes, n,
                  IR.EBinop (IR.Sub, IR.EUnop (IR.ByteLength, bs, sp), n, sp),
                  bs, sp ),
              IR.TBytes )
      | _ -> err "KARD-E1020" sp "`n _ bs` drops bytes: an integer and a byte string")
  | "#" -> (
      (* [n # bs]: take the first [n] bytes. *)
      match (elab cx a, elab cx b) with
      | KS (n, t), KS (bs, bt) when is_int t && IR.is_bytes_like bt ->
          KS (IR.ETernop (IR.SliceBytes, mk_int sp 0, n, bs, sp), IR.TBytes)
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
      if c.vkey = "" || c.vkey <> vc.vkey || c.vpreds <> [] || vc.vpreds <> [] then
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
         count side only contributes the comparison direction; when both
         sides name their list the names must agree. *)
      (match (lf.lf_name, lc.lc_name) with
      | Some n1, Some n2 when n1 <> n2 ->
          err "KARD-E1027" sp
            (Printf.sprintf "membership is `(xs ? y) < #xs` over the same list, got `%s` and `%s`" n1 n2)
      | _ -> ());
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
    hoisted let when computed), so the body sees each argument once. *)
and call_lambda ?(mt = false) cx ps body lsp args sp : kv =
  if List.length ps <> List.length args then
    err "KARD-E1014" sp
      (Printf.sprintf "lambda takes %d argument(s), got %d" (List.length ps)
         (List.length args));
  let bound =
    List.map2
      (fun p a ->
        match elab cx a with
        | KS (e, t) -> (p, KS (atomize cx (span_of a) e t, t))
        | KCount vc ->
            let e = count_vec cx (span_of a) vc in
            (p, KS (atomize cx (span_of a) e IR.TInt, IR.TInt))
        | v -> (p, v))
      ps args
  in
  let cx' = { (lambda_cx cx) with env = bound } in
  elab_block ~mt cx' body lsp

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
  | [ "verifyEd25519" ] | [ "ed25519" ] -> verify "verifyEd25519" IR.VerifyEd25519
  | [ "verifyEcdsa" ] | [ "ecdsa_secp256k1" ] -> verify "verifyEcdsa" IR.VerifyEcdsaSecp256k1
  | [ "verifySchnorr" ] | [ "schnorr_secp256k1" ] ->
      verify "verifySchnorr" IR.VerifySchnorrSecp256k1
  | [ "spending" ] -> arm_of "spending" Cabol_kernel.Script_context.Spending true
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
      | [ Int (tag, _); fields ] ->
          KConstr { c_tag = Z.to_int tag; c_fields = fields_of_ast cx sp fields }
      | _ -> err "KARD-E1035" sp "PlutusV3.constr[tag; `field ! type ...] takes an integer tag and a dictionary")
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
  { env = []; globals; refs = []; guards = []; frame = ref []; fresh = ref 0 }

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
                  | "spending" -> "PlutusV3.spending[Datum; Redeemer; {[tx;d;r;own] ...}]"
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
let elab_logic (c : checked) (args : kv list) : IR.expr =
  let cx = new_cx c.c_globals in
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
  | KS (e, IR.TBool) -> wrap_lets lets e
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
let elab_arm (c : checked) (s : arm_spec) :
    (string * IR.ty * IR.expr) list * IR.expr =
  let open Cabol_kernel.Script_context in
  let cx = new_cx c.c_globals in
  let sp = s.a_span in
  let ps = s.a_ps in
  let take i =
    match List.nth_opt ps i with
    | Some p -> p
    | None ->
        err "KARD-E1014" sp
          "a dispatch arm lambda names every bound value ([tx;d;r;own] for spending, [tx;r;own] otherwise)"
  in
  let tx_p, r_p, own_p =
    match s.a_purpose with
    | Spending -> (take 0, take 2, take 3)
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
    match s.a_purpose with
    | Spending -> (
        match !kvs with
        | [ d; r; own ] -> [ KTx; d; r; own ]
        | _ -> assert false)
    | _ -> (
        match !kvs with
        | [ r; own ] -> [ KTx; r; own ]
        | _ -> assert false)
  in
  let names =
    match s.a_purpose with
    | Spending -> [ tx_p; take 1; r_p; own_p ]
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
  (!binds, logic)

(** Elaborate every dispatch arm of a multi-purpose validator to a
    [Cardano_ir.dispatch_arm] (each arm body is the prelude lets around
    an [ERequire] of the arm logic). *)
let dispatch_arms (c : checked) : IR.dispatch_arm list =
  List.map
    (fun (s : arm_spec) ->
      let binds, logic = elab_arm c s in
      let sp = s.a_span in
      let body =
        List.fold_right
          (fun (x, ty, e) acc -> IR.ELet (x, ty, e, acc, sp))
          binds
          (IR.ERequire (logic, sp))
      in
      { IR.dispatch_purpose = s.a_purpose; IR.dispatch_body = body })
    c.c_vspec.v_arms

(** The tx-bound names the prelude binds before the logic runs. *)
let scalar_kv = scalar_arg
