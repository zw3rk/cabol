(** AdaBasic elaboration and lowering to [Cabol_backend.Cardano_ir.program].

    Statements lower in continuation style, so [DIM]/assignment is SSA over
    [ELet] and block scoping is lexical:

    - [IF]/[SELECT CASE] without an early exit ([ACCEPT]/[RETURN]) lower
      to one [EIf]/[EMatchVariant] whose value is the tuple of outer
      variables the branches assign (a join); the rest of the block runs
      once after it. With an exit, the continuation is lowered into every
      branch that falls through (direct mode; also used for a tail
      statement, where the continuation is a few lines of packing).
    - [FOR EACH] lowers its actual body into the step of an [EFold]; the
      accumulator is the assigned outer variable, or an anonymous record of
      all of them ([ContCount]/[ContOk] mutate in one loop).
    - [FOR i = a TO b [STEP s]] has static bounds and is unrolled.
    - Ledger views ([Ctx.Outputs], [TxOutList] parameters) are static: a
      helper taking a view is specialised per call-site collection.

    Every name bound here is a user name (lower-cased) or a [_]-prefixed
    temporary ([_] is not a legal first character of a user name). *)

open Basic_ast
open Basic_check
module IR = Cabol_backend.Cardano_ir
module D = Cabol_backend.Diagnostic
module SC = Cabol_kernel.Script_context

type binding =
  | Local of { ir : string; vty : vty; mut_ : bool }
  | ViewB of IR.collection * vty
  | CtxB

type value =
  | Val of IR.expr * vty
  | ViewV of IR.collection * vty
  | ValidityV
  | CtxV

type mode = MValidator | MFunction | MLoop

type st = {
  g : genv;
  mutable counter : int;
  mutable out_fns : IR.fn_decl list;
  instances : (string, unit) Hashtbl.t;
}

type cx = {
  st : st;
  scope : (string * binding) list;
  purpose : SC.purpose option;
  res : IR.ty;  (** type of a terminator's value in this context *)
  mode : mode;
  cheap_k : bool;  (** the continuation is a few lines: safe to duplicate *)
  ctx_name : string option;
}

let fresh st prefix =
  st.counter <- st.counter + 1;
  Printf.sprintf "_%s%d" prefix st.counter

let rec show_ty (t : IR.ty) =
  match t with
  | IR.TUnit -> "Unit"
  | IR.TBool -> "Boolean"
  | IR.TInt | IR.TPosixTime -> "Integer"
  | IR.TBytes -> "ByteString"
  | IR.THash28 -> "PaymentKeyHash"
  | IR.THash32 -> "TxId"
  | IR.TAssetName -> "AssetName"
  | IR.TOpaqueData -> "Data"
  | IR.TList t -> "LIST OF " ^ show_ty t
  | IR.TOption { elem; _ } -> "OPTION OF " ^ show_ty elem
  | IR.TMap { key; value } ->
      Printf.sprintf "MAP OF %s TO %s" (show_ty key) (show_ty value)
  | IR.TTuple _ -> "Tuple"
  | IR.TRecord r -> r.name
  | IR.TVariant v -> v.name
  | IR.TBlsG1 -> "BlsG1"
  | IR.TBlsG2 -> "BlsG2"
  | IR.TBlsMlResult -> "BlsMlResult"

let mismatch loc what ~want ~have =
  fail ~code:"ABAS-E2308" loc
    (Printf.sprintf
       "%s: expected %s but found %s (AdaBasic has no implicit coercions)"
       what (show_ty want) (show_ty have))

let eq_compat a b =
  IR.equal_ty a b
  || (IR.is_data_ty a && IR.is_data_ty b)
  || (IR.is_bytes_like a && IR.is_bytes_like b)
  || (IR.is_int_like a && IR.is_int_like b)

let check_name loc n =
  let k = norm n in
  let starts p =
    String.length k >= String.length p && String.sub k 0 (String.length p) = p
  in
  if starts "cir_" || starts "cirjoin_" then
    fail ~code:"ABAS-E2204" loc
      (Printf.sprintf "'%s' uses a prefix reserved by the compiler" n)

(* ---------------------------------------------------------------- *)
(* Literals.                                                         *)
(* ---------------------------------------------------------------- *)

let hex_bytes loc s =
  let n = String.length s in
  if n mod 2 <> 0 then
    fail ~code:"ABAS-E2314" loc "hex literal needs an even number of digits";
  let digit c =
    match c with
    | '0' .. '9' -> Char.code c - 48
    | 'a' .. 'f' -> Char.code c - 87
    | 'A' .. 'F' -> Char.code c - 55
    | _ -> fail ~code:"ABAS-E2314" loc "hex literal has a non-hex digit"
  in
  Bytes.init (n / 2) (fun i ->
      Char.chr ((digit s.[2 * i] lsl 4) lor digit s.[(2 * i) + 1]))

(** A bytes literal typed as [ty] ([THash28]/[THash32]/[TAssetName]) through
    a shallow encode/decode, so FAM-2 width checks apply to it too. *)
let typed_bytes loc ty b =
  let lit = IR.EBytes (b, loc) in
  if ty = IR.TBytes then lit
  else
    IR.EUnop (IR.DecodeData ty, IR.EUnop (IR.EncodeData IR.TBytes, lit, loc), loc)

(* ---------------------------------------------------------------- *)
(* Elaboration.                                                      *)
(* ---------------------------------------------------------------- *)

let lookup cx n = List.assoc_opt (norm n) cx.scope

let atomic = function
  | IR.EVar _ | IR.EInt _ | IR.EBytes _ | IR.EBool _ -> true
  | _ -> false

let rec elab cx ?expect (e : expr) : value =
  let loc = e.loc in
  match e.e with
  | Int z -> Val (IR.EInt (z, loc), plain IR.TInt)
  | Bool b -> Val (IR.EBool (b, loc), plain IR.TBool)
  | Str _ ->
      fail ~code:"ABAS-E2310" loc
        "a string literal is only valid inside a conversion such as \
         PaymentKeyHash(\"<hex>\"), ByteString(\"<hex>\") or TextBytes(\"..\")"
  | Var n -> elab_var cx e n
  | Field (x, f) -> elab_field cx ?expect e x f
  | Call (n, args) -> elab_call cx ?expect e n args
  | Neg x ->
      let xe = as_int cx "unary minus" x in
      Val (IR.EUnop (IR.Neg, xe, loc), plain IR.TInt)
  | Not x ->
      let xe = as_bool cx "NOT" x in
      Val (IR.EUnop (IR.Not, xe, loc), plain IR.TBool)
  | Binop (op, a, b) -> elab_binop cx loc op a b
  | In (x, c) -> elab_in cx loc x c

and as_val cx ?expect e : IR.expr * vty =
  match elab cx ?expect e with
  | Val (x, t) -> (x, t)
  | ViewV _ ->
      fail ~code:"ABAS-E2317" e.loc
        "a ledger view is not a value: iterate it with FOR EACH, test \
         membership with IN, or pass it to a helper"
  | ValidityV ->
      fail ~code:"ABAS-E2317" e.loc
        "Validity is only an argument of the VALIDITY_* fences"
  | CtxV ->
      fail ~code:"ABAS-E2317" e.loc "the context name must be followed by a field"

and as_int cx what e =
  let x, t = as_val cx e in
  if not (IR.is_int_like t.ir) then
    mismatch e.loc what ~want:IR.TInt ~have:t.ir;
  x

and as_bool cx what e =
  let x, t = as_val cx e in
  if not (IR.equal_ty t.ir IR.TBool) then
    mismatch e.loc what ~want:IR.TBool ~have:t.ir;
  x

and as_bytes cx what e =
  let x, t = as_val cx e in
  if not (IR.is_bytes_like t.ir) then
    mismatch e.loc what ~want:IR.TBytes ~have:t.ir;
  x

and elab_var cx e n =
  let loc = e.loc in
  match lookup cx n with
  | Some (Local { ir; vty; _ }) -> Val (IR.EVar (ir, loc), vty)
  | Some (ViewB (c, v)) -> ViewV (c, v)
  | Some CtxB -> CtxV
  | None -> (
      let k = norm n in
      match Hashtbl.find_opt cx.st.g.consts k with
      | Some (ty, ce, _) ->
          let want = resolve_val cx.st.g ty in
          let x, t = as_val { cx with scope = [] } ~expect:want ce in
          if not (IR.equal_ty t.ir want.ir) then
            mismatch ce.loc (Printf.sprintf "CONST %s" n) ~want:want.ir ~have:t.ir;
          Val (x, want)
      | None -> (
          match Hashtbl.find_opt cx.st.g.ctors k with
          | Some (CArm { variant; arm }) ->
              if arm.arm_fields <> [] then
                fail ~code:"ABAS-E2316" loc
                  (Printf.sprintf "constructor '%s' needs %d argument(s)" n
                     (List.length arm.arm_fields));
              Val (IR.EMakeVariant (variant, arm.arm_tag, [], loc), plain variant)
          | Some (CRecord ty) ->
              Val (IR.EMakeRecord (ty, [], loc), plain ty)
          | None ->
              fail ~code:"ABAS-E2205" loc
                (Printf.sprintf "unknown name '%s'" n)))

and elab_field cx ?expect e x f =
  let loc = e.loc in
  let fk = norm f in
  match x.e with
  | Var v when (match lookup cx v with Some CtxB -> true | _ -> false) ->
      elab_ctx_field cx ?expect loc fk f
  | _ -> (
      let xe, xt = as_val cx x in
      let project record_ty xe' =
        match record_ty with
        | IR.TRecord r -> (
            let rec idx i = function
              | [] -> None
              | (n, t) :: rest -> if norm n = fk then Some (i, t) else idx (i + 1) rest
            in
            match idx 0 r.fields with
            | Some (i, t) -> Val (IR.EProject (xe', i, loc), plain t)
            | None ->
                fail ~code:"ABAS-E2311" loc
                  (Printf.sprintf "%s has no field '%s'" r.name f))
        | _ ->
            fail ~code:"ABAS-E2311" loc
              (Printf.sprintf "'%s' is not a record: no field '%s'"
                 (show_ty xt.ir) f)
      in
      match (xt.tag, xt.ir) with
      | TxOutT, _ -> (
          match fk with
          | "lovelace" ->
              Val (IR.ETxOutProj (IR.OutLovelace, xe, loc), plain IR.TInt)
          | "address" ->
              Val (IR.ETxOutProj (IR.OutAddressData, xe, loc), opaque)
          | _ ->
              fail ~code:"ABAS-E2311" loc
                (Printf.sprintf "TxOut has no field '%s' (.Lovelace, .Address)" f))
      | DataAs t, _ -> project t (IR.EUnop (IR.DecodeData t, xe, loc))
      | Plain, IR.TTuple [ key_ty; val_ty ] -> (
          match fk with
          | "credential" | "key" -> Val (IR.EProject (xe, 0, loc), plain key_ty)
          | "amount" | "value" -> Val (IR.EProject (xe, 1, loc), plain val_ty)
          | _ ->
              fail ~code:"ABAS-E2311" loc
                "pairs have .Key and .Value (withdrawals: .Credential and \
                 .Amount)")
      | Plain, t -> project t xe)

and elab_ctx_field cx ?expect loc fk f =
  let spending what =
    if cx.purpose <> Some SC.Spending then
      fail ~code:"ABAS-E2313" loc
        (Printf.sprintf
           "%s is only available in a SPENDING validator (or a CASE SPENDING \
            arm of a MULTI validator)" what)
  in
  let gated purpose what =
    if cx.purpose <> Some purpose then
      fail ~code:"ABAS-E2313" loc
        (Printf.sprintf "%s is only available %s" what
           (match purpose with
           | SC.Certifying -> "in a CERTIFYING validator (or a CASE CERTIFYING arm)"
           | SC.Proposing -> "in a PROPOSING validator (or a CASE PROPOSING arm)"
           | SC.Voting -> "in a VOTING validator (or a CASE VOTING arm)"
           | SC.Rewarding -> "in a REWARDING validator (or a CASE REWARDING arm)"
           | _ -> "under its own purpose"))
  in
  let view name = (List.assoc name view_kinds) in
  let mk_view name =
    let c, v = view name in
    ViewV (c, v)
  in
  match fk with
  | "datum" -> (
      spending "Ctx.Datum";
      match expect with
      | Some t when t.ir <> IR.TOpaqueData -> Val (IR.EDatum (t.ir, loc), t)
      | Some _ -> Val (IR.EDatum (IR.TOpaqueData, loc), opaque)
      | None ->
          fail ~code:"ABAS-E2312" loc
            "Ctx.Datum needs a declared type: DIM d AS <Type> = Ctx.Datum")
  | "redeemer" -> (
      match expect with
      | Some t when t.ir <> IR.TOpaqueData -> Val (IR.ERedeemer (t.ir, loc), t)
      | Some _ -> Val (IR.ERedeemer (IR.TOpaqueData, loc), opaque)
      | None ->
          fail ~code:"ABAS-E2312" loc
            "Ctx.Redeemer needs a declared type: DIM r AS <Type> = Ctx.Redeemer")
  | "subject" -> (
      match expect with
      | Some t when t.ir <> IR.TOpaqueData ->
          Val (IR.EUnop (IR.DecodeData t.ir, IR.EScriptSubject loc, loc), t)
      | _ -> Val (IR.EScriptSubject loc, opaque))
  | "ownscripthash" ->
      spending "Ctx.OwnScriptHash";
      Val (IR.EOwnScriptHash loc, plain IR.THash28)
  | "ownref" ->
      spending "Ctx.OwnRef";
      Val (IR.EOwnTxOutRef loc, opaque)
  | "validity" -> ValidityV
  | "rawvalidity" ->
      (* The raw validity interval as opaque Data: decode it with
         [DIM V AS <Interval type> = Ctx.RawValidity] to read a bound's
         finite value and closure instead of the effective-bound fences. *)
      Val (IR.EValidTime loc, opaque)
  | "purpose" ->
      fail ~code:"ABAS-E2315" loc
        "Ctx.Purpose is only the selector of SELECT CASE in a MULTI \
         validator; it is not a value"
  | "fee" -> Val (IR.ETxFee loc, plain IR.TInt)
  | "txid" -> Val (IR.ETxId loc, plain IR.THash32)
  | "cert" ->
      gated SC.Certifying "Ctx.Cert";
      Val (IR.EScriptInfoArg (IR.SICert, loc), opaque)
  | "proposal" ->
      gated SC.Proposing "Ctx.Proposal";
      Val (IR.EScriptInfoArg (IR.SIProposal, loc), opaque)
  | "voter" ->
      gated SC.Voting "Ctx.Voter";
      Val (IR.EScriptInfoArg (IR.SIVoter, loc), opaque)
  | "rewardcred" ->
      gated SC.Rewarding "Ctx.RewardCred";
      Val (IR.EScriptInfoArg (IR.SIRewardCred, loc), opaque)
  | "certindex" ->
      gated SC.Certifying "Ctx.CertIndex";
      Val (IR.EScriptInfoArg (IR.SICertIndex, loc), plain IR.TInt)
  | "proposalindex" ->
      gated SC.Proposing "Ctx.ProposalIndex";
      Val (IR.EScriptInfoArg (IR.SIProposalIndex, loc), plain IR.TInt)
  | "votes" ->
      (* voter -> governance-action map: LOOKUP, MAP_KEYS, FOR EACH *)
      Val (IR.ETxVotes loc, plain Basic_v3.votes_ty)
  | "mintdata" -> Val (IR.ETxMintData loc, plain Basic_v3.value_ty)
  | "signers" -> mk_view "signerlist"
  | "outputs" -> mk_view "txoutlist"
  | "inputs" -> mk_view "txinlist"
  | "refinputs" -> mk_view "txrefinlist"
  | "mint" -> mk_view "mintlist"
  | "certs" -> mk_view "certlist"
  | "proposals" -> mk_view "proposallist"
  | "withdrawals" -> mk_view "withdrawallist"
  | _ ->
      fail ~code:"ABAS-E2311" loc
        (Printf.sprintf
           "the context has no field '%s' (Datum, Redeemer, Subject, \
            OwnScriptHash, OwnRef, Fee, TxId, Cert, Proposal, Validity, \
            Signers, Outputs, Inputs, RefInputs, Mint, Certs, Proposals, \
            Withdrawals, Votes, MintData, Voter, RewardCred, CertIndex, \
            ProposalIndex)" f)

and elab_binop cx loc op a b =
  let bin irop ta tb tres what =
    let ae, at_ = as_val cx a in
    let be, bt = as_val cx b in
    if not (ta at_.ir) then mismatch a.loc what ~want:IR.TInt ~have:at_.ir;
    if not (tb bt.ir) then mismatch b.loc what ~want:at_.ir ~have:bt.ir;
    Val (IR.EBinop (irop, ae, be, loc), plain tres)
  in
  match op with
  | "+" -> bin IR.Add IR.is_int_like IR.is_int_like IR.TInt "'+'"
  | "-" -> bin IR.Sub IR.is_int_like IR.is_int_like IR.TInt "'-'"
  | "*" -> bin IR.Mul IR.is_int_like IR.is_int_like IR.TInt "'*'"
  | "\\" -> bin IR.Quot IR.is_int_like IR.is_int_like IR.TInt "'\\'"
  | "mod" -> bin IR.Rem IR.is_int_like IR.is_int_like IR.TInt "MOD"
  | "&" -> bin IR.AppendBytes IR.is_bytes_like IR.is_bytes_like IR.TBytes "'&'"
  | "<" -> bin IR.Lt IR.is_int_like IR.is_int_like IR.TBool "'<'"
  | "<=" -> bin IR.Lte IR.is_int_like IR.is_int_like IR.TBool "'<='"
  | ">" -> bin IR.Gt IR.is_int_like IR.is_int_like IR.TBool "'>'"
  | ">=" -> bin IR.Gte IR.is_int_like IR.is_int_like IR.TBool "'>='"
  | "and" -> bin IR.And (IR.equal_ty IR.TBool) (IR.equal_ty IR.TBool) IR.TBool "AND"
  | "or" -> bin IR.Or (IR.equal_ty IR.TBool) (IR.equal_ty IR.TBool) IR.TBool "OR"
  | "=" | "<>" ->
      let ae, at_ = as_val cx a in
      let be, bt = as_val cx b in
      if not (eq_compat at_.ir bt.ir) then
        mismatch b.loc "comparison" ~want:at_.ir ~have:bt.ir;
      Val
        ( IR.EBinop ((if op = "=" then IR.Eq else IR.Neq), ae, be, loc),
          plain IR.TBool )
  | _ -> fail ~code:"ABAS-E2318" loc ("unknown operator " ^ op)

and elab_in cx loc x c =
  let xe, xt = as_val cx x in
  let coll, elem =
    match elab cx c with
    | ViewV (coll, elem) -> (coll, elem)
    | Val (le, { ir = IR.TList t; _ }) -> (IR.UserList le, plain t)
    | _ ->
        fail ~code:"ABAS-E2319" c.loc
          "IN needs a ledger view (Ctx.Signers, ...) or a LIST on the right"
  in
  if not (eq_compat xt.ir elem.ir) then
    mismatch x.loc "IN membership" ~want:elem.ir ~have:xt.ir;
  let xv = if atomic xe then xe else IR.EVar (fresh cx.st "x", loc) in
  let acc = fresh cx.st "a" and el = fresh cx.st "e" and ix = fresh cx.st "i" in
  let fold =
    IR.EFold
      ( {
          fold_coll = coll;
          fold_acc_ty = IR.TBool;
          fold_acc_init = IR.EBool (false, loc);
          fold_acc = acc;
          fold_elem = el;
          fold_index = ix;
          fold_pred = None;
          fold_body =
            IR.EBinop
              ( IR.Or,
                IR.EVar (acc, loc),
                IR.EBinop (IR.Eq, IR.EVar (el, loc), xv, loc),
                loc );
        },
        loc )
  in
  let e =
    match xv with
    | IR.EVar (n, _) when not (atomic xe) -> IR.ELet (n, xt.ir, xe, fold, loc)
    | _ -> fold
  in
  Val (e, plain IR.TBool)

and elab_call cx ?expect e name args =
  let loc = e.loc in
  let k = norm name in
  let arity n =
    if List.length args <> n then
      fail ~code:"ABAS-E2316" loc
        (Printf.sprintf "%s takes %d argument(s), found %d" name n
           (List.length args))
  in
  let nth i = List.nth args i in
  let bytes_conv ty maxlen exact =
    arity 1;
    match (nth 0).e with
    | Str s ->
        let b = hex_bytes (nth 0).loc s in
        let n = Bytes.length b in
        if exact && n <> maxlen then
          fail ~code:"ABAS-E2314" (nth 0).loc
            (Printf.sprintf "%s needs exactly %d bytes (%d hex digits), found %d"
               name maxlen (2 * maxlen) n);
        if (not exact) && n > maxlen then
          fail ~code:"ABAS-E2314" (nth 0).loc
            (Printf.sprintf "%s takes at most %d bytes" name maxlen);
        Val (typed_bytes loc ty b, plain ty)
    | _ ->
        fail ~code:"ABAS-E2314" (nth 0).loc
          (Printf.sprintf "%s(...) takes a quoted hex literal" name)
  in
  let un op what ty_in ty_out =
    arity 1;
    let x, t = as_val cx (nth 0) in
    if not (ty_in t.ir) then mismatch (nth 0).loc what ~want:IR.TBytes ~have:t.ir;
    Val (IR.EUnop (op, x, loc), plain ty_out)
  in
  let txout_arg i =
    let x, t = as_val cx (nth i) in
    if t.tag <> TxOutT then
      mismatch (nth i).loc (name ^ " argument") ~want:IR.TOpaqueData ~have:t.ir
      |> ignore;
    x
  in
  let txin_arg i =
    let x, t = as_val cx (nth i) in
    if t.tag = TxOutT then
      fail ~code:"ABAS-E2319" (nth i).loc
        (Printf.sprintf
           "%s takes a TxInInfo (an element of Ctx.Inputs or Ctx.RefInputs), \
            not a TxOut (use OUTPUT_* for outputs)" name);
    if t.ir <> IR.TOpaqueData then
      mismatch (nth i).loc (name ^ " argument") ~want:IR.TOpaqueData ~have:t.ir;
    x
  in
  let data_arg i =
    let x, t = as_val cx (nth i) in
    if t.ir <> IR.TOpaqueData then
      mismatch (nth i).loc (name ^ " argument") ~want:IR.TOpaqueData ~have:t.ir;
    x
  in
  let tern op what =
    arity 3;
    let a, ta = as_val cx (nth 0) and b, tb = as_val cx (nth 1) in
    let c, tc = as_val cx (nth 2) in
    ignore (ta, tb, tc, what);
    Val (IR.ETernop (op, a, b, c, loc), plain IR.TBool)
  in
  let ctx_arg i =
    match elab cx (nth i) with
    | CtxV -> ()
    | _ ->
        fail ~code:"ABAS-E2317" (nth i).loc
          (name ^ " takes the context name first")
  in
  let fence f =
    arity 2;
    (match elab cx (nth 0) with
    | ValidityV -> ()
    | _ ->
        fail ~code:"ABAS-E2320" (nth 0).loc
          (name ^ " takes the context validity (Ctx.Validity) first"));
    let d = as_int cx name (nth 1) in
    Val (IR.EFence (f, d, loc), plain IR.TBool)
  in
  match k with
  | "paymentkeyhash" | "scripthash" | "policyid" -> bytes_conv IR.THash28 28 true
  | "txid" -> bytes_conv IR.THash32 32 true
  | "assetname" -> bytes_conv IR.TAssetName 32 false
  | "textbytes" -> (
      arity 1;
      match (nth 0).e with
      | Str s -> Val (IR.EBytes (Bytes.of_string s, loc), plain IR.TBytes)
      | _ ->
          fail ~code:"ABAS-E2314" (nth 0).loc "TextBytes(...) takes a quoted string")
  | "bytestring" -> (
      arity 1;
      match (nth 0).e with
      | Str s -> Val (IR.EBytes (hex_bytes (nth 0).loc s, loc), plain IR.TBytes)
      | _ ->
          let x = as_bytes cx "ByteString" (nth 0) in
          Val
            ( IR.EBinop (IR.AppendBytes, x, IR.EBytes (Bytes.empty, loc), loc),
              plain IR.TBytes ))
  | "output_pays_pkh" ->
      arity 2;
      let o = txout_arg 0 in
      let h = as_bytes cx name (nth 1) in
      Val (IR.ETxOutProj (IR.OutPaysPkh h, o, loc), plain IR.TBool)
  | "output_at_script" ->
      arity 2;
      let o = txout_arg 0 in
      let h = as_bytes cx name (nth 1) in
      Val (IR.ETxOutProj (IR.OutPaysScript h, o, loc), plain IR.TBool)
  | "output_asset" ->
      arity 3;
      let o = txout_arg 0 in
      let policy = as_bytes cx name (nth 1) in
      let token = as_bytes cx name (nth 2) in
      Val (IR.ETxOutProj (IR.OutAsset { policy; token }, o, loc), plain IR.TInt)
  | "output_lovelace" ->
      arity 1;
      Val (IR.ETxOutProj (IR.OutLovelace, txout_arg 0, loc), plain IR.TInt)
  | "output_has_inline_datum" ->
      arity 1;
      Val (IR.ETxOutProj (IR.OutHasInlineDatum, txout_arg 0, loc), plain IR.TBool)
  | "output_payment_pkh" ->
      arity 1;
      Val (IR.ETxOutProj (IR.OutPaymentPkh, txout_arg 0, loc), plain IR.TBytes)
  | "output_script_hash" ->
      arity 1;
      Val
        (IR.ETxOutProj (IR.OutScriptHash, txout_arg 0, loc), plain IR.THash28)
  | "in_ref" | "outref" ->
      arity 1;
      Val (IR.ETxInProj (IR.InOutRef, txin_arg 0, loc), opaque)
  | "in_txid" | "outref_txid" ->
      arity 1;
      Val (IR.ETxInProj (IR.InOutRefTxId, txin_arg 0, loc), plain IR.THash32)
  | "in_index" | "outref_idx" ->
      arity 1;
      Val (IR.ETxInProj (IR.InOutRefIdx, txin_arg 0, loc), plain IR.TInt)
  | "in_output" ->
      arity 1;
      Val
        ( IR.ETxInProj (IR.InOutput, txin_arg 0, loc),
          { ir = IR.TOpaqueData; tag = TxOutT } )
  | "in_lovelace" ->
      arity 1;
      Val
        ( IR.ETxInProj (IR.InTxOut IR.OutLovelace, txin_arg 0, loc),
          plain IR.TInt )
  | "in_asset" ->
      arity 3;
      let i = txin_arg 0 in
      let policy = as_bytes cx name (nth 1) in
      let token = as_bytes cx name (nth 2) in
      Val
        ( IR.ETxInProj (IR.InTxOut (IR.OutAsset { policy; token }), i, loc),
          plain IR.TInt )
  | "in_pays_pkh" ->
      arity 2;
      let i = txin_arg 0 in
      let h = as_bytes cx name (nth 1) in
      Val
        ( IR.ETxInProj (IR.InTxOut (IR.OutPaysPkh h), i, loc), plain IR.TBool )
  | "in_at_script" ->
      arity 2;
      let i = txin_arg 0 in
      let h = as_bytes cx name (nth 1) in
      Val
        ( IR.ETxInProj (IR.InTxOut (IR.OutPaysScript h), i, loc),
          plain IR.TBool )
  | "in_has_inline_datum" ->
      arity 1;
      Val
        ( IR.ETxInProj (IR.InTxOut IR.OutHasInlineDatum, txin_arg 0, loc),
          plain IR.TBool )
  | "in_inline_datum" -> (
      arity 2;
      let i = txin_arg 0 in
      match (nth 1).e with
      | Var tn -> (
          match Hashtbl.find_opt cx.st.g.types (norm tn) with
          | Some t ->
              Val
                ( IR.ETxInProj (IR.InTxOut IR.OutInlineDatum, i, loc),
                  { ir = IR.TOpaqueData; tag = DataAs t.ir } )
          | None ->
              fail ~code:"ABAS-E2202" (nth 1).loc
                (Printf.sprintf "unknown type '%s'" tn))
      | _ ->
          fail ~code:"ABAS-E2202" (nth 1).loc
            "IN_INLINE_DATUM(I, Type) takes a type name second")
  | "withdrawal_of" ->
      arity 1;
      Val (IR.EWithdrawOf (data_arg 0, loc), plain IR.TInt)
  | "mint_qty" ->
      arity 2;
      let policy = as_bytes cx name (nth 0) in
      let token = as_bytes cx name (nth 1) in
      Val (IR.EMintQty (policy, token, loc), plain IR.TInt)
  | "list_len" ->
      arity 1;
      let x, t = as_val cx (nth 0) in
      (match t.ir with
      | IR.TList _ -> ()
      | IR.TOpaqueData when t.tag <> TxOutT -> ()
      | _ ->
          mismatch (nth 0).loc "LIST_LEN argument"
            ~want:(IR.TList IR.TInt)
            ~have:t.ir);
      Val (IR.EListLen (x, loc), plain IR.TInt)
  | "list_mem" -> (
      arity 2;
      let xe, xt = as_val cx (nth 0) in
      let le, lt = as_val cx (nth 1) in
      match lt.ir with
      | IR.TList t ->
          if not (eq_compat xt.ir t) then
            mismatch (nth 0).loc "LIST_MEM element" ~want:t ~have:xt.ir;
          Val (IR.EListMem (xe, le, loc), plain IR.TBool)
      | IR.TOpaqueData when lt.tag <> TxOutT ->
          let xe =
            if xt.ir = IR.TOpaqueData then xe
            else IR.EUnop (IR.EncodeData xt.ir, xe, loc)
          in
          Val (IR.EListMem (xe, le, loc), plain IR.TBool)
      | _ ->
          mismatch (nth 1).loc "LIST_MEM list"
            ~want:(IR.TList xt.ir)
            ~have:lt.ir
          |> ignore;
          assert false)
  | "to_data" ->
      (* [TO_DATA(x)]: the plain [Data] encoding of any typed value (a
         record or CHOICE value encodes as its Constr, a LIST as a list), for
         use where a raw [Data] argument is required, e.g. the ScriptPurpose
         key of [TX_REDEEMER_OF]. A [Data] value is returned unchanged. *)
      arity 1;
      let x, t = as_val cx (nth 0) in
      if t.ir = IR.TOpaqueData then Val (x, opaque)
      else Val (IR.EUnop (IR.EncodeData t.ir, x, loc), opaque)
  | "serialise_data" ->
      arity 1;
      let x, t = as_val cx (nth 0) in
      let x =
        if t.ir = IR.TOpaqueData then x
        else IR.EUnop (IR.EncodeData t.ir, x, loc)
      in
      Val (IR.EUnop (IR.SerialiseData, x, loc), plain IR.TBytes)
  | "output_inline_datum" -> (
      arity 2;
      let o = txout_arg 0 in
      match (nth 1).e with
      | Var tn -> (
          match Hashtbl.find_opt cx.st.g.types (norm tn) with
          | Some t ->
              Val
                ( IR.ETxOutProj (IR.OutInlineDatum, o, loc),
                  { ir = IR.TOpaqueData; tag = DataAs t.ir } )
          | None ->
              fail ~code:"ABAS-E2202" (nth 1).loc
                (Printf.sprintf "unknown type '%s'" tn))
      | _ ->
          fail ~code:"ABAS-E2202" (nth 1).loc
            "OUTPUT_INLINE_DATUM(Out, Type) takes a type name second")
  | "validity_starts_at_or_after" -> fence IR.StartsAtOrAfter
  | "validity_starts_after" -> fence IR.StartsAfter
  | "validity_ends_before" -> fence IR.EndsBefore
  | "validity_ends_at_or_before" -> fence IR.EndsAtOrBefore
  | "sha2_256" -> un IR.Sha2_256 "SHA2_256" IR.is_bytes_like IR.TBytes
  | "sha3_256" -> un IR.Sha3_256 "SHA3_256" IR.is_bytes_like IR.TBytes
  | "blake2b_256" -> un IR.Blake2b_256 "BLAKE2B_256" IR.is_bytes_like IR.TBytes
  | "blake2b_224" -> un IR.Blake2b_224 "BLAKE2B_224" IR.is_bytes_like IR.TBytes
  | "keccak_256" -> un IR.Keccak_256 "KECCAK_256" IR.is_bytes_like IR.TBytes
  | "length" -> un IR.ByteLength "LENGTH" IR.is_bytes_like IR.TInt
  | "byte_len" -> un IR.ByteLength "BYTE_LEN" IR.is_bytes_like IR.TInt
  | "complement" -> un IR.ComplementBytes "COMPLEMENT" IR.is_bytes_like IR.TBytes
  | "complement_bytes" ->
      un IR.ComplementBytes "COMPLEMENT_BYTES" IR.is_bytes_like IR.TBytes
  | "append_bytes" ->
      arity 2;
      let a = as_bytes cx name (nth 0) and b = as_bytes cx name (nth 1) in
      Val (IR.EBinop (IR.AppendBytes, a, b, loc), plain IR.TBytes)
  | "bit_and" | "bit_or" | "bit_xor" ->
      arity 2;
      let op =
        match k with "bit_and" -> IR.BitAnd | "bit_or" -> IR.BitOr | _ -> IR.BitXor
      in
      let a = as_bytes cx name (nth 0) and b = as_bytes cx name (nth 1) in
      Val (IR.EBinop (op, a, b, loc), plain IR.TBytes)
  | "slice_bytes" ->
      arity 3;
      let b = as_bytes cx name (nth 0) in
      let s = as_int cx name (nth 1) and l = as_int cx name (nth 2) in
      Val (IR.ETernop (IR.SliceBytes, s, l, b, loc), plain IR.TBytes)
  | "slice" ->
      arity 3;
      let b = as_bytes cx name (nth 0) in
      let s = as_int cx name (nth 1) and l = as_int cx name (nth 2) in
      Val (IR.ETernop (IR.SliceBytes, s, l, b, loc), plain IR.TBytes)
  | "index_byte" ->
      arity 2;
      let b = as_bytes cx name (nth 0) and i = as_int cx name (nth 1) in
      Val (IR.EBinop (IR.IndexByte, b, i, loc), plain IR.TInt)
  | "cons_byte" ->
      arity 2;
      let n = as_int cx name (nth 0) and b = as_bytes cx name (nth 1) in
      Val (IR.EBinop (IR.ConsByte, n, b, loc), plain IR.TBytes)
  | "floordiv" | "floormod" ->
      arity 2;
      let a = as_int cx name (nth 0) and b = as_int cx name (nth 1) in
      Val
        ( IR.EBinop ((if k = "floordiv" then IR.Div else IR.Mod), a, b, loc),
          plain IR.TInt )
  | "muldiv" ->
      arity 3;
      let a = as_int cx name (nth 0) and b = as_int cx name (nth 1) in
      let c = as_int cx name (nth 2) in
      Val (IR.ETernop (IR.MulDiv, a, b, c, loc), plain IR.TInt)
  | "verify_ed25519" -> tern IR.VerifyEd25519 name
  | "verify_ecdsa_secp256k1" -> tern IR.VerifyEcdsaSecp256k1 name
  | "verify_schnorr_secp256k1" -> tern IR.VerifySchnorrSecp256k1 name
  | "tx_datum_by_hash" ->
      arity 2;
      ctx_arg 0;
      let h = as_bytes cx name (nth 1) in
      Val (IR.ETxDatumLookup (h, loc), plain Basic_v3.data_option_ty)
  | "tx_redeemer_of" ->
      arity 2;
      ctx_arg 0;
      Val (IR.ETxRedeemerLookup (data_arg 1, loc), plain Basic_v3.data_option_ty)
  | "out_datum_hash" ->
      arity 1;
      Val (IR.ETxOutProj (IR.OutDatumHash, txout_arg 0, loc), plain IR.THash32)
  | "out_value_data" ->
      arity 1;
      Val
        ( IR.ETxOutProj (IR.OutValueData, txout_arg 0, loc),
          plain Basic_v3.value_ty )
  | "in_datum_hash" ->
      arity 1;
      Val
        ( IR.ETxInProj (IR.InTxOut IR.OutDatumHash, txin_arg 0, loc),
          plain IR.THash32 )
  | "in_value_data" ->
      arity 1;
      Val
        ( IR.ETxInProj (IR.InTxOut IR.OutValueData, txin_arg 0, loc),
          plain Basic_v3.value_ty )
  | "map_keys" | "map_entries" -> (
      arity 1;
      let m, mt = as_val cx (nth 0) in
      match mt.ir with
      | IR.TMap { key; value } ->
          if k = "map_keys" then
            Val (IR.EMapKeys (m, loc), plain (IR.TList key))
          else
            Val
              ( IR.EMapEntries (m, loc),
                plain (IR.TList (IR.TTuple [ key; value ])) )
      | _ ->
          mismatch (nth 0).loc name
            ~want:(IR.TMap { key = IR.TBytes; value = IR.TInt })
            ~have:mt.ir)
  | _ when Basic_v3.find k <> None -> (
      match Basic_v3.find k with
      | None -> assert false
      | Some sp ->
          arity (List.length sp.args);
          let xs =
            List.mapi
              (fun i a ->
                let x, t = as_val cx (nth i) in
                if not (Basic_v3.arg_ok a t.ir) then
                  mismatch (nth i).loc
                    (Printf.sprintf "%s argument %d" name (i + 1))
                    ~want:(Basic_v3.arg_ty a) ~have:t.ir;
                x)
              sp.args
          in
          Val (sp.build xs loc, sp.res))
  | "lookup" -> (
      arity 2;
      let m, mt = as_val cx (nth 0) in
      match mt.ir with
      | IR.TMap { key; value } ->
          let kx, kt = as_val cx (nth 1) in
          if not (eq_compat kt.ir key) then
            mismatch (nth 1).loc "LOOKUP key" ~want:key ~have:kt.ir;
          Val
            ( IR.EMapLookup (m, kx, loc),
              plain (IR.TOption { some_tag = 0; none_tag = 1; elem = value }) )
      | _ -> mismatch (nth 0).loc "LOOKUP" ~want:(IR.TMap { key = IR.TBytes; value = IR.TInt }) ~have:mt.ir)
  | _ -> (
      match Hashtbl.find_opt cx.st.g.funs k with
      | Some fn -> call_fun cx loc fn args
      | None -> (
          match Hashtbl.find_opt cx.st.g.ctors k with
          | Some (CRecord (IR.TRecord r as ty)) ->
              let es = ctor_args cx loc name r.fields args in
              Val (IR.EMakeRecord (ty, es, loc), plain ty)
          | Some (CArm { variant; arm }) ->
              let es = ctor_args cx loc name arm.arm_fields args in
              Val (IR.EMakeVariant (variant, arm.arm_tag, es, loc), plain variant)
          | _ ->
              ignore expect;
              fail ~code:"ABAS-E2205" loc
                (Printf.sprintf "unknown function or constructor '%s'" name)))

and ctor_args cx loc name fields args =
  if List.length args <> List.length fields then
    fail ~code:"ABAS-E2316" loc
      (Printf.sprintf "%s takes %d argument(s), found %d" name
         (List.length fields) (List.length args));
  List.map2
    (fun (fname, fty) a ->
      let x, t = as_val cx ~expect:(plain fty) a in
      if not (IR.equal_ty t.ir fty) then
        mismatch a.loc (Printf.sprintf "%s field %s" name fname) ~want:fty ~have:t.ir;
      x)
    fields args

(** A call to a user FUNCTION/SUB. View parameters are static: the helper
    is instantiated once per distinct call-site collection. *)
and call_fun cx loc (fn : fn_info) args =
  if List.length args <> List.length fn.fi_params then
    fail ~code:"ABAS-E2316" loc
      (Printf.sprintf "%s takes %d argument(s), found %d" fn.fi_name
         (List.length fn.fi_params) (List.length args));
  let g = cx.st.g in
  let bound =
    List.map2
      (fun (p : param) a ->
        match resolve_type g p.pty with
        | RVal want ->
            let x, t = as_val cx ~expect:want a in
            if not (IR.equal_ty t.ir want.ir) then
              mismatch a.loc
                (Printf.sprintf "%s parameter %s" fn.fi_name p.pname)
                ~want:want.ir ~have:t.ir;
            `Val (p, x, want)
        | RView kind -> (
            match elab cx a with
            | ViewV (c, v) when kind_of_coll c = kind -> `View (p, c, v)
            | _ ->
                fail ~code:"ABAS-E2308" a.loc
                  (Printf.sprintf "%s parameter %s expects a %s view" fn.fi_name
                     p.pname kind)))
      fn.fi_params args
  in
  let suffix =
    String.concat ""
      (List.filter_map
         (function `View (_, c, _) -> Some ("__" ^ kind_of_coll c) | _ -> None)
         bound)
  in
  let irname = norm fn.fi_name ^ suffix in
  let ret =
    match fn.fi_ret with
    | None -> plain IR.TUnit
    | Some t -> resolve_val g t
  in
  if not (Hashtbl.mem cx.st.instances irname) then
    instantiate cx.st fn irname
      (List.map
         (function
           | `Val (p, _, want) -> (p, `V want)
           | `View (p, c, v) -> (p, `W (c, v)))
         bound);
  let arg_es =
    List.filter_map (function `Val (_, x, _) -> Some x | _ -> None) bound
  in
  Val (IR.ECall (irname, arg_es, loc), ret)

and instantiate st (fn : fn_info) irname params =
  Hashtbl.replace st.instances irname ();
  let scope =
    List.map
      (fun ((p : param), kind) ->
        check_name p.ploc p.pname;
        match kind with
        | `V vty ->
            (norm p.pname, Local { ir = norm p.pname; vty; mut_ = false })
        | `W (c, v) -> (norm p.pname, ViewB (c, v)))
      params
  in
  let ret =
    match fn.fi_ret with None -> plain IR.TUnit | Some t -> resolve_val st.g t
  in
  let cx =
    { st; scope; purpose = None; res = ret.ir; mode = MFunction;
      cheap_k = true; ctx_name = None }
  in
  (match unreachable fn.fi_body with
  | Some s ->
      fail ~code:"ABAS-E2411" s.sloc "unreachable statement after a terminator"
  | None -> ());
  let end_k _ =
    if fn.fi_ret = None then IR.EUnit fn.fi_loc
    else
      fail ~code:"ABAS-E2412" fn.fi_loc
        (Printf.sprintf
           "FUNCTION %s can reach END FUNCTION without RETURN on some path"
           fn.fi_name)
  in
  let body = lower_stmts cx fn.fi_body end_k in
  let fn_params =
    List.filter_map
      (fun ((p : param), kind) ->
        match kind with
        | `V vty -> Some (norm p.pname, vty.ir)
        | `W _ -> None)
      params
  in
  st.out_fns <-
    { IR.fn_name = irname; fn_params; fn_return = ret.ir; fn_body = body;
      fn_span = fn.fi_loc }
    :: st.out_fns

(* ---------------------------------------------------------------- *)
(* Statements.                                                       *)
(* ---------------------------------------------------------------- *)

and restrict outer sc =
  List.map (fun (n, _) -> (n, List.assoc n sc)) outer

and outer_mutables cx names =
  List.filter_map
    (fun n ->
      match List.assoc_opt n cx.scope with
      | Some (Local ({ mut_ = true; _ } as l)) -> Some (n, l.ir, l.vty)
      | _ -> None)
    names

(** Join type of the assigned variables and its pack/unpack. *)
and join_shape loc (vars : (string * string * vty) list) =
  match vars with
  | [] -> (IR.TUnit, fun _ -> IR.EUnit loc)
  | [ (_, ir, v) ] -> (v.ir, fun _ -> IR.EVar (ir, loc))
  | _ ->
      let ty =
        IR.TRecord
          {
            name = "LoopState";
            constr_tag = 0;
            arity = IR.Exact_arity;
            fields = List.map (fun (n, _, v) -> (n, v.ir)) vars;
          }
      in
      ( ty,
        fun _ ->
          IR.EMakeRecord
            (ty, List.map (fun (_, ir, _) -> IR.EVar (ir, loc)) vars, loc) )

(** Bind the join value [j] (of type [ty]) back to the assigned variables
    and continue with [rest]. *)
and join_bind st loc vars ty j rest =
  match vars with
  | [] -> IR.ELet (fresh st "u", IR.TUnit, j, rest, loc)
  | [ (_, ir, v) ] -> IR.ELet (ir, v.ir, j, rest, loc)
  | _ ->
      let jn = fresh st "j" in
      let body =
        List.fold_right
          (fun (i, (_, ir, v)) acc ->
            IR.ELet (ir, v.ir, IR.EProject (IR.EVar (jn, loc), i, loc), acc, loc))
          (List.mapi (fun i v -> (i, v)) vars)
          rest
      in
      IR.ELet (jn, ty, j, body, loc)

and lower_stmts cx (ss : stmt list) (k : (string * binding) list -> IR.expr) :
    IR.expr =
  match ss with
  | [] -> k cx.scope
  | s :: rest -> lower_stmt cx s rest k

and visible_check cx loc n =
  check_name loc n;
  let kn = norm n in
  if List.mem_assoc kn cx.scope || Hashtbl.mem cx.st.g.consts kn then
    fail ~code:"ABAS-E2201" loc
      (Printf.sprintf "'%s' is already declared in this scope" n)

and lower_stmt cx (s : stmt) rest k : IR.expr =
  let loc = s.sloc in
  let continue_with scope = lower_stmts { cx with scope } rest k in
  match s.s with
  | Dim (n, ty, init) -> (
      visible_check cx loc n;
      match resolve_type cx.st.g ty with
      | RView kind -> (
          match elab cx init with
          | ViewV (c, v) when kind_of_coll c = kind ->
              continue_with ((norm n, ViewB (c, v)) :: cx.scope)
          | _ ->
              fail ~code:"ABAS-E2308" init.loc
                (Printf.sprintf "DIM %s AS %s needs the matching Ctx view" n kind))
      | RVal want ->
          let e = elab_dim cx want init in
          let b = Local { ir = norm n; vty = want; mut_ = true } in
          IR.ELet (norm n, want.ir, e, continue_with ((norm n, b) :: cx.scope), loc))
  | Assign (n, e) -> (
      match lookup cx n with
      | Some (Local { ir; vty; mut_ = true }) ->
          let x, t = as_val cx ~expect:vty e in
          if not (IR.equal_ty t.ir vty.ir) then
            mismatch e.loc (Printf.sprintf "assignment to %s" n) ~want:vty.ir
              ~have:t.ir;
          IR.ELet (ir, vty.ir, x, continue_with cx.scope, loc)
      | Some _ ->
          fail ~code:"ABAS-E2206" loc
            (Printf.sprintf
               "'%s' cannot be assigned: parameters, loop variables, bindings \
                and views are read-only" n)
      | None ->
          fail ~code:"ABAS-E2205" loc
            (Printf.sprintf "'%s' is not declared (DIM %s AS T = ...)" n n))
  | Require c ->
      let ce = as_bool cx "REQUIRE" c in
      IR.ELet ("_c", IR.TUnit, IR.ERequire (ce, loc), continue_with cx.scope, loc)
  | Accept ->
      if cx.mode <> MValidator then
        fail ~code:"ABAS-E2414" loc
          "ACCEPT is only valid in a VALIDATOR (not in a helper or a loop body)";
      IR.EUnit loc
  | Reject msg ->
      IR.EReject (cx.res, Option.value msg ~default:"reject", loc)
  | Return eo -> (
      if cx.mode <> MFunction then
        fail ~code:"ABAS-E2414" loc
          "RETURN is only valid in a FUNCTION/SUB (not in a VALIDATOR or loop body)";
      match eo with
      | None ->
          if not (IR.equal_ty cx.res IR.TUnit) then
            fail ~code:"ABAS-E2308" loc "RETURN needs a value in a FUNCTION";
          IR.EUnit loc
      | Some e ->
          let x, t = as_val cx ~expect:(plain cx.res) e in
          if not (IR.equal_ty t.ir cx.res) then
            mismatch e.loc "RETURN" ~want:cx.res ~have:t.ir;
          x)
  | CallSub (n, args) -> (
      match Hashtbl.find_opt cx.st.g.funs (norm n) with
      | Some fn when fn.fi_ret = None -> (
          match call_fun cx loc fn args with
          | Val (call, _) ->
              IR.ELet ("_c", IR.TUnit, call, continue_with cx.scope, loc)
          | _ -> assert false)
      | Some _ ->
          fail ~code:"ABAS-E2308" loc
            (Printf.sprintf "'%s' is a FUNCTION: use it in an expression" n)
      | None ->
          fail ~code:"ABAS-E2205" loc (Printf.sprintf "unknown SUB '%s'" n))
  | If (branches, els) -> lower_if cx s branches els rest k
  | Select (scrut, arms) -> lower_select cx s scrut arms rest k
  | For (i, a, b, step, body) -> lower_for cx s i a b step body rest k
  | ForEach (x, at, coll, body) -> lower_foreach cx s x at coll body rest k

(** [DIM] initialiser: an explicit typed decode of opaque [Data] is the
    only conversion ([DIM p AS T = Ctx.Subject], [= Out]-like views). *)
and elab_dim cx (want : vty) init : IR.expr =
  let x, t = as_val cx ~expect:want init in
  if IR.equal_ty t.ir want.ir then x
  else if IR.equal_ty t.ir IR.TOpaqueData then
    IR.EUnop (IR.DecodeData want.ir, x, init.loc)
  else mismatch init.loc "DIM initialiser" ~want:want.ir ~have:t.ir

(** Lower the branches of an [IF]/[SELECT] and combine them with [mk].
    [branches] are [(scope extension, body)] pairs. *)
and lower_branches cx loc branches (mk : IR.expr list -> IR.expr) rest k =
  let bodies = List.map snd branches in
  let exits = List.exists has_exit bodies in
  let direct = exits || (rest = [] && cx.cheap_k) in
  if direct then (
    (* Each falling-through branch runs the rest of the block itself. *)
    let cheap = cx.cheap_k && rest = [] in
    let cont sc = lower_stmts { cx with scope = restrict cx.scope sc; cheap_k = cheap } rest k in
    mk
      (List.map
         (fun (ext, body) ->
           lower_stmts { cx with scope = ext @ cx.scope; cheap_k = cheap } body cont)
         branches))
  else
    let names = List.concat_map assigned_vars bodies in
    let names = List.sort_uniq compare names in
    let names =
      (* keep declaration order of the scope *)
      List.filter (fun n -> List.mem n names) (List.map fst cx.scope)
      |> List.sort_uniq compare
    in
    let vars = outer_mutables cx names in
    let jt, pack = join_shape loc vars in
    let cx' = { cx with res = jt; cheap_k = true } in
    let arms =
      List.map
        (fun (ext, body) ->
          lower_stmts { cx' with scope = ext @ cx.scope } body (fun sc ->
              pack sc))
        branches
    in
    join_bind cx.st loc vars jt (mk arms) (lower_stmts cx rest k)

and lower_if cx s branches els rest k =
  let loc = s.sloc in
  (* IF c1 .. ELSEIF c2 .. ELSE e  ==>  IF c1 .. ELSE (IF c2 .. ELSE e) *)
  match branches with
  | [] -> assert false
  | (c, tb) :: more ->
      let cond = as_bool cx "IF condition" c in
      let eb =
        match more with
        | [] -> Option.value els ~default:[]
        | _ -> [ { s = If (more, els); sloc = (fst (List.hd more)).loc } ]
      in
      lower_branches cx loc
        [ ([], tb); ([], eb) ]
        (function
          | [ t; f ] -> IR.EIf (cond, t, f, loc)
          | _ -> assert false)
        rest k

and lower_select cx s scrut arms rest k =
  let loc = s.sloc in
  let se, st_ = as_val cx scrut in
  let se, sty =
    match st_.tag with
    | DataAs t -> (IR.EUnop (IR.DecodeData t, se, loc), t)
    | _ -> (se, st_.ir)
  in
  let else_body = List.find_opt (fun a -> a.pats = []) arms in
  let case_arms = List.filter (fun a -> a.pats <> []) arms in
  let atom, wrap =
    if atomic se then (se, fun e -> e)
    else
      let n = fresh cx.st "s" in
      (IR.EVar (n, loc), fun e -> IR.ELet (n, sty, se, e, loc))
  in
  match sty with
  | IR.TVariant _ | IR.TOption _ ->
      let tag_arms : IR.variant_arm list =
        match sty with
        | IR.TVariant v -> v.arms
        | IR.TOption o ->
            [ { IR.arm_tag = o.some_tag; arm_name = "Some";
                arm_fields = [ ("value", o.elem) ] };
              { IR.arm_tag = o.none_tag; arm_name = "None"; arm_fields = [] } ]
        | _ -> assert false
      in
      let covered = Hashtbl.create 8 in
      List.iter
        (fun a ->
          List.iter
            (function
              | PCtor (c, binders, ploc) -> (
                  match
                    List.find_opt
                      (fun (x : IR.variant_arm) -> norm x.arm_name = norm c)
                      tag_arms
                  with
                  | None ->
                      fail ~code:"ABAS-E2315" ploc
                        (Printf.sprintf "'%s' is not a constructor of %s" c
                           (show_ty sty))
                  | Some arm ->
                      if List.length binders <> List.length arm.arm_fields then
                        fail ~code:"ABAS-E2316" ploc
                          (Printf.sprintf "%s binds %d value(s), found %d" c
                             (List.length arm.arm_fields) (List.length binders));
                      if Hashtbl.mem covered arm.arm_tag then
                        fail ~code:"ABAS-E2317" ploc
                          (Printf.sprintf "CASE %s is covered twice" c);
                      Hashtbl.replace covered arm.arm_tag (binders, a.body))
              | PInt (_, ploc) ->
                  fail ~code:"ABAS-E2315" ploc
                    "integer CASE on a CHOICE/OPTION value")
            a.pats)
        case_arms;
      let branches =
        List.map
          (fun (arm : IR.variant_arm) ->
            let binders, body =
              match Hashtbl.find_opt covered arm.arm_tag with
              | Some (bs, body) -> (bs, body)
              | None ->
                  ( List.map (fun _ -> "_") arm.arm_fields,
                    match else_body with Some a -> a.body | None -> [] )
            in
            let ext =
              List.map2
                (fun b (_, fty) ->
                  if b = "_" then ("_", CtxB)
                  else (
                    check_name loc b;
                    ( norm b,
                      Local { ir = norm b; vty = plain fty; mut_ = false } )))
                binders arm.arm_fields
            in
            let ext = List.filter (fun (n, _) -> n <> "_") ext in
            let irb =
              List.map2
                (fun b (_, fty) -> ((if b = "_" then fresh cx.st "w" else norm b), fty))
                binders arm.arm_fields
            in
            (arm.arm_tag, irb, (ext, body)))
          tag_arms
      in
      lower_branches cx loc
        (List.map (fun (_, _, b) -> b) branches)
        (fun bodies ->
          wrap
            (IR.EMatchVariant
               ( atom,
                 List.map2
                   (fun (tag, irb, _) body ->
                     { IR.arm_tag = tag; binders = irb; arm_body = body })
                   branches bodies,
                 loc )))
        rest k
  | t when IR.is_int_like t ->
      let rec cmp = function
        | [] -> None
        | PInt (z, ploc) :: more ->
            let eq = IR.EBinop (IR.Eq, atom, IR.EInt (z, ploc), ploc) in
            Some
              (match cmp more with
              | None -> eq
              | Some r -> IR.EBinop (IR.Or, eq, r, ploc))
        | PCtor (c, _, ploc) :: _ ->
            fail ~code:"ABAS-E2315" ploc
              (Printf.sprintf "'%s': CASE on an Integer takes integer literals" c)
      in
      let rec chain = function
        | [] -> []
        | a :: more ->
            (Option.get (cmp a.pats), a.body) :: chain more
      in
      let conds = chain case_arms in
      let default = match else_body with Some a -> a.body | None -> [] in
      (* One branch per CASE plus the default; the ladder of tests is
         built from the already-elaborated conditions. *)
      let bodies = List.map snd conds @ [ default ] in
      lower_branches cx loc
        (List.map (fun b -> ([], b)) bodies)
        (fun es ->
          let rec build cs es =
            match (cs, es) with
            | [], [ d ] -> d
            | (c, _) :: cs', e :: es' -> IR.EIf (c, e, build cs' es', loc)
            | _ -> assert false
          in
          wrap (build conds es))
        rest k
  | _ ->
      fail ~code:"ABAS-E2315" scrut.loc
        "SELECT CASE needs a CHOICE/ENUM, an OPTION or an Integer"

and const_int cx (e : expr) : Z.t =
  match e.e with
  | Int z -> z
  | Neg x -> Z.neg (const_int cx x)
  | Binop ("+", a, b) -> Z.add (const_int cx a) (const_int cx b)
  | Binop ("-", a, b) -> Z.sub (const_int cx a) (const_int cx b)
  | Binop ("*", a, b) -> Z.mul (const_int cx a) (const_int cx b)
  | Var n -> (
      match Hashtbl.find_opt cx.st.g.consts (norm n) with
      | Some (_, ce, _) -> const_int cx ce
      | None ->
          fail ~code:"ABAS-E2430" e.loc
            "FOR bounds must be constants: loops are statically bounded")
  | _ ->
      fail ~code:"ABAS-E2430" e.loc
        "FOR bounds must be constants: loops are statically bounded"

and lower_for cx s i a b step body rest k =
  let loc = s.sloc in
  visible_check cx loc i;
  let lo = const_int cx a and hi = const_int cx b in
  let st = match step with Some e -> const_int cx e | None -> Z.one in
  if Z.equal st Z.zero then
    fail ~code:"ABAS-E2430" loc "FOR STEP must not be zero";
  let count =
    let span = if Z.gt st Z.zero then Z.sub hi lo else Z.sub lo hi in
    if Z.lt span Z.zero then 0
    else Z.to_int (Z.add (Z.div span (Z.abs st)) Z.one)
  in
  if count > 256 then
    fail ~code:"ABAS-E2432" loc
      (Printf.sprintf
         "FOR runs %d times; statically bounded loops are unrolled up to 256 \
          iterations (use FOR EACH over a ledger view for data-dependent bounds)"
         count);
  let outer = cx.scope in
  let after sc = lower_stmts { cx with scope = restrict outer sc } rest k in
  let rec iter j sc =
    if j >= count then after sc
    else
      let v = Z.add lo (Z.mul (Z.of_int j) st) in
      let scope =
        (norm i, Local { ir = norm i; vty = plain IR.TInt; mut_ = false }) :: sc
      in
      IR.ELet
        ( norm i,
          IR.TInt,
          IR.EInt (v, loc),
          lower_stmts { cx with scope; cheap_k = false } body (fun sc' ->
              iter (j + 1) (restrict outer sc')),
          loc )
  in
  iter 0 cx.scope

and lower_foreach cx s x at coll body rest k =
  let loc = s.sloc in
  visible_check cx loc x;
  Option.iter (visible_check cx loc) at;
  if has_exit body then
    fail ~code:"ABAS-E2431" loc
      "ACCEPT/RETURN inside FOR EACH is not allowed: the body is a fold step";
  let fcoll, elem =
    match elab cx coll with
    | ViewV (c, v) -> (c, v)
    | Val (le, { ir = IR.TList t; _ }) -> (IR.UserList le, plain t)
    | Val (le, { ir = IR.TMap { key; value }; _ }) ->
        (IR.UserList le, plain (IR.TTuple [ key; value ]))
    | _ ->
        fail ~code:"ABAS-E2319" coll.loc
          "FOR EACH iterates a ledger view (Ctx.Outputs, ...) or a LIST/MAP"
  in
  let names = List.sort_uniq compare (assigned_vars body) in
  let names =
    List.filter (fun n -> List.mem n names) (List.map fst cx.scope)
    |> List.sort_uniq compare
  in
  let vars = outer_mutables cx names in
  let jt, pack = join_shape loc vars in
  let multi = List.length vars >= 2 in
  let acc = match vars with [ (_, ir, _) ] -> ir | _ -> fresh cx.st "acc" in
  let idx = match at with Some n -> norm n | None -> fresh cx.st "i" in
  let scope =
    (norm x, Local { ir = norm x; vty = elem; mut_ = false })
    :: (match at with
       | Some n ->
           [ (norm n, Local { ir = norm n; vty = plain IR.TInt; mut_ = false }) ]
       | None -> [])
    @ cx.scope
  in
  let cx_body =
    { cx with scope; res = jt; mode = MLoop; cheap_k = true }
  in
  let body_e = lower_stmts cx_body body (fun sc -> pack sc) in
  let body_e =
    if multi then
      List.fold_right
        (fun (i, (_, ir, v)) inner ->
          IR.ELet (ir, v.ir, IR.EProject (IR.EVar (acc, loc), i, loc), inner, loc))
        (List.mapi (fun i v -> (i, v)) vars)
        body_e
    else body_e
  in
  let init = pack cx.scope in
  let fold =
    IR.EFold
      ( {
          fold_coll = fcoll;
          fold_acc_ty = jt;
          fold_acc_init = init;
          fold_acc = acc;
          fold_elem = norm x;
          fold_index = idx;
          fold_pred = None;
          fold_body = body_e;
        },
        loc )
  in
  join_bind cx.st loc vars jt fold (lower_stmts cx rest k)

(* ---------------------------------------------------------------- *)
(* Program assembly.                                                 *)
(* ---------------------------------------------------------------- *)

let default_view kind =
  let c, v = List.assoc kind view_kinds in
  (c, v)

(** Type-check every helper that no validator instantiated (default views
    stand in for view parameters); the result is discarded. *)
let check_unused st =
  List.iter
    (fun key ->
      let fn = Hashtbl.find st.g.funs key in
      let prefix_used =
        Hashtbl.fold
          (fun inst () acc ->
            acc
            || inst = key
            || (String.length inst >= String.length key + 2
               && String.sub inst 0 (String.length key + 2) = key ^ "__"))
          st.instances false
      in
      if not prefix_used then (
        let params =
          List.map
            (fun (p : param) ->
              match resolve_type st.g p.pty with
              | RVal v -> (p, `V v)
              | RView kind ->
                  let c, v = default_view kind in
                  (p, `W (c, v)))
            fn.fi_params
        in
        let suffix =
          String.concat ""
            (List.filter_map
               (function
                 | _, `W (c, _) -> Some ("__" ^ kind_of_coll c) | _ -> None)
               params)
        in
        let saved = st.out_fns in
        instantiate st fn (key ^ suffix) params;
        st.out_fns <- saved))
    st.g.fun_order

(** Purpose named by a [CASE <PURPOSE>] arm of a MULTI dispatch. *)
let purpose_named loc n =
  match norm n with
  | "spending" -> SC.Spending
  | "minting" -> SC.Minting
  | "certifying" -> SC.Certifying
  | "rewarding" -> SC.Rewarding
  | "voting" -> SC.Voting
  | "proposing" -> SC.Proposing
  | _ ->
      fail ~code:"ABAS-E2315" loc
        (Printf.sprintf
           "'%s' is not a purpose: a MULTI dispatch takes CASE SPENDING / \
            MINTING / CERTIFYING / REWARDING / VOTING / PROPOSING" n)

(** Lower a [VALIDATOR N MULTI] body: exactly one top-level
    [SELECT CASE Ctx.Purpose] whose arms lower under their own purpose and
    combine into one [EDispatch]. Unmatched purposes fail closed at runtime,
    so there is no [CASE ELSE]. *)
let lower_multi_dispatch st (v : validator) scope end_k :
    IR.dispatch_arm list * loc =
  let sel =
    match v.vbody with
    | [ s ] -> (
        match s.s with
        | Select _ -> s
        | _ ->
            fail ~code:"ABAS-E2415" s.sloc
              "a MULTI validator body is exactly one SELECT CASE Ctx.Purpose \
               ... END SELECT")
    | s :: _ ->
        fail ~code:"ABAS-E2415" s.sloc
          "a MULTI validator body is exactly one SELECT CASE Ctx.Purpose ... \
           END SELECT (no statements before or after it)"
    | [] ->
        fail ~code:"ABAS-E2415" v.vloc
          "a MULTI validator body is exactly one SELECT CASE Ctx.Purpose ... \
           END SELECT"
  in
  let scrut, case_arms =
    match sel.s with Select (e, arms) -> (e, arms) | _ -> assert false
  in
  let is_purpose_sel =
    match scrut.e with
    | Field ({ e = Var c; _ }, f) ->
        norm c = norm v.vctx && norm f = "purpose"
    | _ -> false
  in
  if not is_purpose_sel then
    fail ~code:"ABAS-E2415" scrut.loc
      (Printf.sprintf
         "a MULTI validator dispatches on SELECT CASE %s.Purpose (found a \
          different selector)" v.vctx);
  if case_arms = [] then
    fail ~code:"ABAS-E2415" sel.sloc
      "a MULTI dispatch needs at least one CASE <PURPOSE> arm";
  let seen = Hashtbl.create 6 in
  let pairs =
    List.concat_map
      (fun (a : case_arm) ->
        if a.pats = [] then
          fail ~code:"ABAS-E2415" a.arm_loc
            "a MULTI dispatch has no CASE ELSE: unmatched purposes fail \
             closed (REJECT) without one";
        List.map
          (fun pat ->
            match pat with
            | PInt (_, ploc) ->
                fail ~code:"ABAS-E2315" ploc
                  "a MULTI dispatch takes purpose names (CASE SPENDING, \
                   ...), not integers"
            | PCtor (c, binders, ploc) ->
                if binders <> [] then
                  fail ~code:"ABAS-E2316" ploc
                    (Printf.sprintf
                       "a MULTI dispatch arm binds no values: write CASE %s \
                        (not %s(...))"
                       (String.uppercase_ascii c) c);
                let p = purpose_named ploc c in
                if Hashtbl.mem seen p then
                  fail ~code:"ABAS-E2417" ploc
                    (Printf.sprintf "CASE %s is covered twice"
                       (String.uppercase_ascii c));
                Hashtbl.replace seen p ();
                (p, a.body))
          a.pats)
      case_arms
  in
  let cx_of p =
    { st; scope; purpose = Some p; res = IR.TUnit; mode = MValidator;
      cheap_k = true; ctx_name = Some v.vctx }
  in
  let arms =
    List.map
      (fun (p, body) ->
        (match unreachable body with
        | Some s ->
            fail ~code:"ABAS-E2411" s.sloc
              "unreachable statement after a terminator"
        | None -> ());
        let b = lower_stmts (cx_of p) body end_k in
        { IR.dispatch_purpose = p; dispatch_body = b })
      pairs
  in
  (arms, sel.sloc)

let lower_validator (g : genv) (v : validator) :
    (IR.program, D.t list) result =
  let st = { g; counter = 0; out_fns = []; instances = Hashtbl.create 8 } in
  try
    let params =
      List.map
        (fun (p : param) ->
          check_name p.ploc p.pname;
          (p, resolve_val g p.pty))
        v.vparams
    in
    let scope =
      List.map
        (fun ((p : param), vty) ->
          (norm p.pname, Local { ir = norm p.pname; vty; mut_ = false }))
        params
      @ [ (norm v.vctx, CtxB) ]
    in
    let end_k _ =
      fail ~code:"ABAS-E2410" v.vloc
        (Printf.sprintf
           "VALIDATOR %s can reach END VALIDATOR without ACCEPT or REJECT on \
            some path (add CASE ELSE / ELSE with REJECT)" v.vname)
    in
    let purpose, body =
      if v.vmulti then (
        if v.vpurpose <> None then
          fail ~code:"ABAS-E2204" v.vloc
            "a MULTI validator carries no single purpose";
        let arms, dloc = lower_multi_dispatch st v scope end_k in
        (None, IR.EDispatch (arms, dloc)))
      else
        let cx =
          { st; scope; purpose = v.vpurpose; res = IR.TUnit; mode = MValidator;
            cheap_k = true; ctx_name = Some v.vctx }
        in
        (match unreachable v.vbody with
        | Some s ->
            fail ~code:"ABAS-E2411" s.sloc
              "unreachable statement after a terminator"
        | None -> ());
        (v.vpurpose, lower_stmts cx v.vbody end_k)
    in
    check_unused st;
    Ok
      {
        IR.prog_name = v.vname;
        purpose;
        script_params =
          List.map (fun ((p : param), vty) -> (norm p.pname, vty.ir)) params;
        check_policy = (if g.lenient then IR.Lenient_lengths else IR.Strict_lengths);
        source_path = g.filename;
        fns = List.rev st.out_fns;
        body;
      }
  with Check_error d -> Error [ d ]
