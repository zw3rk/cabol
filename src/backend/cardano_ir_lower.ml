(** Wave 1 Phase 1A — lowering [Cardano_ir] to CPS.

    Single lowering path: [Cardano_ir.program] → [Cps_ast.program] →
    [Compile.compile_from_cps] under [Backend_input.No_fields].
    Representations: [TUnit]/[TBool]/[TInt]/[TBytes]/hashes/[TPosixTime]
    lower to native CPS values; every user [Data] schema
    ([TOption]/[TList]/[TMap]/[TTuple]/[TRecord]/[TVariant]/[TOpaqueData])
    is a Plutus [Data] value validated fail-closed on decode. *)

module IR = Cardano_ir
module C = Cabol_cps.Cps_ast
module B = Cps_builder
module BI = Backend_input
module BC = Backend_config
module CC = Compile
module D = Diagnostic
module U = Cabol_uplc.Uplc_ast
module PV3 = Cabol_common.Plutus_v3
module SC = Cabol_kernel.Script_context

exception Lower_error of D.t

let fail_l (sp : IR.span) code msg =
  raise
    (Lower_error
       (D.error ~code ~message:msg ~primary:sp ~origin:D.Lowering
          ~language_id:"cardano-ir" ()))

(** Environment: IR name → (type, CPS variable). Every user binder (let,
    match, helper parameter, script parameter) is alpha-renamed to a fresh
    [cir_<name>_<n>] CPS variable ({!user_var}); [validate] reserves the
    [cir_] prefix, so a user name can never capture a preamble/ledger view
    nor another binder. The source name and span survive in the Source Map
    v3 [loc_map] ({!source_map_locs_of}). *)
type env = (string * (IR.ty * string)) list

type ctx = {
  prog : IR.program;
  mutable counter : int;
  strict_lengths : bool;
  debug_labels : bool;
      (** Emit a [trace "<msg> @file:line"] before each error term (for the
          discriminating-reject battery; never in deployable output). *)
  mutable penv : env;  (** Decoded script parameters (helper/body scope). *)
  mutable bound : (string * Cabol_common.Ast.loc) list;
      (** Renamed CPS binder → source span, newest first. *)
}

let mk_ctx ?(debug_labels = false) prog =
  {
    prog;
    counter = 0;
    strict_lengths =
      (match prog.IR.check_policy with
      | IR.Strict_lengths -> true
      | IR.Lenient_lengths -> false);
    debug_labels;
    penv = [];
    bound = [];
  }

let fresh cx base =
  cx.counter <- cx.counter + 1;
  Printf.sprintf "cir_%s_%d" base cx.counter

(** Join-point continuation name: the [cirjoin_k_] prefix enrolls the
    binding in codegen's emit-once share path (see [Codegen_textual]). *)
let fresh_join cx =
  cx.counter <- cx.counter + 1;
  Printf.sprintf "cirjoin_k_%d" cx.counter

let aloc (s : IR.span) : Cabol_common.Ast.loc =
  {
    filename = s.D.filename;
    line_start = s.D.line_start;
    line_end = s.D.line_end;
    col_start = s.D.col_start;
    col_end = s.D.col_end;
  }

(** Fresh CPS variable for the user binder [x] introduced at [sp]. *)
let user_var cx (sp : IR.span) x =
  let v = fresh cx x in
  cx.bound <- (v, aloc sp) :: cx.bound;
  v

(** [join cx sp k f]: bind [cirjoin_k_<n> [x] = k x] once and hand the
    small join to [f]. Every branch of a multi-use site jumps to the join
    instead of the (large) caller continuation [k], so [k]'s body is
    emitted once, never per branch (BLOCKING-1: the 722x copy blow-up). *)
let join cx sp k f =
  let j = fresh_join cx in
  let x = fresh cx "jx" in
  B.letcont sp j [ x ] (B.cont_app sp k [ B.var sp x ]) (f j)

(** Error term; under [debug_labels] it first traces a stable
    ["<msg> @<file>:<line>"] label so a reject names the check that fired. *)
let cerr cx (sp : IR.span) msg =
  if not cx.debug_labels then B.error sp msg
  else
    let label =
      Printf.sprintf "%s @%s:%d" msg sp.D.filename sp.D.line_start
    in
    (* [trace] is total, so a dead trace is dropped by the optimizer. The
       error is therefore guarded by the trace's own result ([true]), which
       the optimizer cannot evaluate; the else arm is unreachable. *)
    let k = fresh cx "kdbg" in
    let t = fresh cx "dbg" in
    B.letcont sp k [ t ]
      (B.if_ sp (B.var sp t) (B.error sp msg) (B.unit sp))
      (B.prim sp C.PTrace [ B.string sp label; B.bool sp true ] k)

let tenv_of env = List.map (fun (n, (t, _)) -> (n, t)) env

let tyof cx env e =
  match IR.typeof_expr cx.prog (tenv_of env) e with
  | Ok t -> t
  | Error d -> raise (Lower_error d)

let lookup_var _cx sp env x =
  match List.assoc_opt x env with
  | Some (_, cv) -> cv
  | None -> fail_l sp "CIR-E-LOWER" ("unbound variable '" ^ x ^ "'")

(* ------------------------------------------------------------------ *)
(* Needs analysis (decode-once preamble).                             *)
(* ------------------------------------------------------------------ *)

type needs = {
  mutable n_inputs : bool;
  mutable n_refinputs : bool;
  mutable n_outputs : bool;
  mutable n_signatories : bool;
  mutable n_range : bool;
  mutable n_lo : bool;  (** a lower-bound fence is used *)
  mutable n_hi : bool;  (** an upper-bound fence is used *)
  mutable n_mint : bool;
  mutable n_mintflat : bool;
  mutable n_certs : bool;
  mutable n_wdrl : bool;
  mutable n_votes : bool;
  mutable n_props : bool;
  mutable n_fee : bool;
  mutable n_txid : bool;
  mutable n_datums : bool;
  mutable n_redeemers : bool;
  mutable n_redeemer : bool;
  mutable n_scriptinfo : bool;
  mutable n_ownref : bool;
  mutable n_datum : bool;
}

let blank_needs () =
  {
    n_inputs = false;
    n_refinputs = false;
    n_outputs = false;
    n_signatories = false;
    n_range = false;
    n_lo = false;
    n_hi = false;
    n_mint = false;
    n_mintflat = false;
    n_certs = false;
    n_wdrl = false;
    n_votes = false;
    n_props = false;
    n_fee = false;
    n_txid = false;
    n_datums = false;
    n_redeemers = false;
    n_redeemer = false;
    n_scriptinfo = false;
    n_ownref = false;
    n_datum = false;
  }

let need_coll nd = function
  | IR.TxInputs -> nd.n_inputs <- true
  | IR.TxRefInputs -> nd.n_refinputs <- true
  | IR.TxOutputs -> nd.n_outputs <- true
  | IR.TxSignatories -> nd.n_signatories <- true
  | IR.TxMintFlattened ->
      nd.n_mint <- true;
      nd.n_mintflat <- true
  | IR.TxWithdrawals -> nd.n_wdrl <- true
  | IR.TxCerts -> nd.n_certs <- true
  | IR.TxVotes -> nd.n_votes <- true
  | IR.TxProposals -> nd.n_props <- true
  | IR.UserList _ -> ()

let rec mark_expr nd e =
  match e with
  | IR.EInt _ | IR.EBytes _ | IR.EBool _ | IR.EUnit _ | IR.EVar _ -> ()
  | IR.ELet (_, _, b, body, _) ->
      mark_expr nd b;
      mark_expr nd body
  | IR.ECall (_, args, _) -> List.iter (mark_expr nd) args
  | IR.EUnop (_, a, _) -> mark_expr nd a
  | IR.EBinop (_, a, b, _) ->
      mark_expr nd a;
      mark_expr nd b
  | IR.ETernop (_, a, b, c, _) ->
      mark_expr nd a;
      mark_expr nd b;
      mark_expr nd c
  | IR.EIf (c, t, f, _) ->
      mark_expr nd c;
      mark_expr nd t;
      mark_expr nd f
  | IR.EMakeRecord (_, fs, _) -> List.iter (mark_expr nd) fs
  | IR.EProject (e, _, _) -> mark_expr nd e
  | IR.EMakeVariant (_, _, fs, _) -> List.iter (mark_expr nd) fs
  | IR.EMatchVariant (e, arms, _) ->
      mark_expr nd e;
      List.iter (fun a -> mark_expr nd a.IR.arm_body) arms
  | IR.EOwnTxOutRef _ ->
      nd.n_scriptinfo <- true;
      nd.n_ownref <- true
  | IR.EOwnScriptHash _ ->
      nd.n_scriptinfo <- true;
      nd.n_ownref <- true;
      nd.n_inputs <- true
  | IR.EDatum _ ->
      nd.n_scriptinfo <- true;
      nd.n_datum <- true
  | IR.ERedeemer _ -> nd.n_redeemer <- true
  | IR.EScriptSubject _ | IR.EScriptInfoArg _ -> nd.n_scriptinfo <- true
  | IR.ETxFee _ -> nd.n_fee <- true
  | IR.ETxId _ -> nd.n_txid <- true
  | IR.ETxDatumLookup (h, _) ->
      nd.n_datums <- true;
      mark_expr nd h
  | IR.ETxRedeemerLookup (p, _) ->
      nd.n_redeemers <- true;
      mark_expr nd p
  | IR.ETxCerts _ -> nd.n_certs <- true
  | IR.ETxVotes _ -> nd.n_votes <- true
  | IR.ETxProposals _ -> nd.n_props <- true
  | IR.ETxMintData _ -> nd.n_mint <- true
  | IR.EMapKeys (m, _) | IR.EMapEntries (m, _) -> mark_expr nd m
  | IR.EWithdrawOf (c, _) ->
      nd.n_wdrl <- true;
      mark_expr nd c
  | IR.EMintQty (a, b, _) ->
      nd.n_mint <- true;
      mark_expr nd a;
      mark_expr nd b
  | IR.EListLen (e, _) -> mark_expr nd e
  | IR.EListMem (a, b, _) ->
      mark_expr nd a;
      mark_expr nd b
  | IR.EDispatch (arms, _) ->
      nd.n_scriptinfo <- true;
      List.iter (fun (a : IR.dispatch_arm) -> mark_expr nd a.IR.dispatch_body) arms
  | IR.EValidTime _ -> nd.n_range <- true
  | IR.EFence (fence, d, _) ->
      nd.n_range <- true;
      (match fence with
      | IR.StartsAtOrAfter | IR.StartsAfter -> nd.n_lo <- true
      | IR.EndsBefore | IR.EndsAtOrBefore -> nd.n_hi <- true);
      mark_expr nd d
  | IR.ETxOutProj (p, e, _) -> (
      mark_expr nd e;
      List.iter (mark_expr nd) (IR.txout_payloads p))
  | IR.ETxInProj (p, e, _) -> (
      mark_expr nd e;
      match p with
      | IR.InTxOut q -> List.iter (mark_expr nd) (IR.txout_payloads q)
      | _ -> ())
  | IR.EFold (s, _) ->
      need_coll nd s.IR.fold_coll;
      (match s.IR.fold_coll with
      | IR.UserList e -> mark_expr nd e
      | _ -> ());
      mark_expr nd s.IR.fold_acc_init;
      (match s.IR.fold_pred with
      | Some p -> mark_expr nd p
      | None -> ());
      mark_expr nd s.IR.fold_body
  | IR.EFindUnique (s, _) ->
      need_coll nd s.IR.find_coll;
      (match s.IR.find_coll with
      | IR.UserList e -> mark_expr nd e
      | _ -> ());
      mark_expr nd s.IR.find_pred;
      mark_expr nd s.IR.find_body
  | IR.EMapLookup (m, key, _) ->
      mark_expr nd m;
      mark_expr nd key
  | IR.EForRange (s, _) ->
      mark_expr nd s.IR.for_lo;
      mark_expr nd s.IR.for_hi;
      mark_expr nd s.IR.for_acc_init;
      mark_expr nd s.IR.for_body
  | IR.EMapFold (s, _) ->
      mark_expr nd s.IR.map_fold_map;
      mark_expr nd s.IR.map_fold_acc_init;
      mark_expr nd s.IR.map_fold_body
  | IR.EValueQty (v, a, b, _) ->
      mark_expr nd v;
      mark_expr nd a;
      mark_expr nd b
  | IR.EValueLovelace (v, _) -> mark_expr nd v
  | IR.ERequire (e, _) -> mark_expr nd e
  | IR.EReject _ -> ()

let compute_needs prog =
  let nd = blank_needs () in
  (match prog.IR.purpose with
  | Some _ -> nd.n_scriptinfo <- true
  | None -> ());
  List.iter (fun f -> mark_expr nd f.IR.fn_body) prog.IR.fns;
  mark_expr nd prog.IR.body;
  nd

let needed_txinfo_fields prog =
  let nd = compute_needs prog in
  let acc = ref [] in
  let add b i = if b then acc := i :: !acc in
  add nd.n_inputs 0;
  add nd.n_refinputs 1;
  add nd.n_outputs 2;
  add nd.n_fee 3;
  add nd.n_mint 4;
  add nd.n_certs 5;
  add nd.n_wdrl 6;
  add nd.n_range 7;
  add nd.n_signatories 8;
  add nd.n_redeemers 9;
  add nd.n_datums 10;
  add nd.n_txid 11;
  add nd.n_votes 12;
  add nd.n_props 13;
  List.sort compare !acc

(* ------------------------------------------------------------------ *)
(* Small CPS builders (no expression recursion here).                 *)
(* ------------------------------------------------------------------ *)

type lower_fn = ctx -> env -> IR.expr -> C.cont -> C.term
type ltv_fn = ctx -> env -> IR.expr -> (string -> C.term) -> C.term

(** [bind_prim cx sp op args x next]: [letcont k [x] (next x) (op args → k)]. *)
let bind_prim cx sp op (args : C.term list) x next =
  let k = fresh cx "k" in
  B.letcont sp k [ x ] (next x) (B.prim sp op args k)

(** Kind test: [chooseData d] must select branch [want]
    (0 constr, 1 map, 2 list, 3 int, 4 bytes); else [TError]. *)
let expect_kind cx sp (d : C.term) want err_msg next =
  let k = fresh cx "kok" in
  let ok = fresh cx "ok" in
  let branch i = B.bool sp (i = want) in
  B.letcont sp k [ ok ]
    (B.if_ sp (B.var sp ok) (next ()) (cerr cx sp err_msg))
    (B.prim sp C.PChooseData
       [ d; branch 0; branch 1; branch 2; branch 3; branch 4; branch 5 ]
       k)

(** Split a [Data] constr: check the tag equals [want], bind [fields]. *)
let split_constr cx sp (d : C.term) want err_msg next =
  let k_pair = fresh cx "kpair" in
  let pair = fresh cx "pair" in
  let k_tag = fresh cx "ktag" in
  let tagv = fresh cx "tag" in
  let k_fields = fresh cx "kflds" in
  let fields = fresh cx "fields" in
  let eq = fresh cx "eq" in
  B.letcont sp k_pair [ pair ]
    (B.letcont sp k_tag [ tagv ]
       (bind_prim cx sp C.PEq [ B.var sp tagv; B.int sp want ] eq
          (fun _ ->
            B.if_ sp (B.var sp eq)
              (B.letcont sp k_fields [ fields ] (next fields)
                 (B.prim sp C.PSndPair [ B.var sp pair ] k_fields))
              (cerr cx sp err_msg)))
       (B.prim sp C.PFstPair [ B.var sp pair ] k_tag))
    (B.prim sp C.PUnConstrData [ d ] k_pair)

(** Take the first [n] head cells of list var [lst]. Unguarded: [headList]
    / [tailList] fail closed on a short list. When [exact], the tail after
    the [n]-th cell must be null (one [nullList]); otherwise the last tail
    is never computed. *)
let take_fields cx sp lst n exact next =
  let rec go cur i acc =
    if i = n then
      if exact then
        bind_prim cx sp C.PNullList [ B.var sp cur ] (fresh cx "isnull")
          (fun is_null ->
            B.if_ sp (B.var sp is_null)
              (next (List.rev acc))
              (cerr cx sp "cir: exact arity mismatch (non-null tail)"))
      else next (List.rev acc)
    else
      bind_prim cx sp C.PHeadList [ B.var sp cur ] (fresh cx "hd")
        (fun hd ->
          if i = n - 1 && not exact then go cur (i + 1) (hd :: acc)
          else
            bind_prim cx sp C.PTailList [ B.var sp cur ] (fresh cx "tl")
              (fun tl -> go tl (i + 1) (hd :: acc)))
  in
  go lst 0 []

(** Bind the [idx]-th (0-based) head cell of [lst]: an [idx]-long
    [tailList] chain and one [headList] (fails closed on a short list; the
    optimizer folds the chain into [dropList]). [next] gets the cell var. *)
let nth_field cx sp lst idx next =
  let rec go cur i =
    if i = idx then
      bind_prim cx sp C.PHeadList [ B.var sp cur ] (fresh cx "hd") next
    else
      bind_prim cx sp C.PTailList [ B.var sp cur ] (fresh cx "tl")
        (fun tl -> go tl (i + 1))
  in
  go lst 0

(** Arity check on list var [lst]: exact [= n] walks [n] tails and asserts
    [nullList] once; open [>= n] probes [headList] of the [(n-1)]-th tail
    (fails closed without a length loop). *)
let check_arity cx sp lst n exact err_msg next =
  if exact then
    let rec go cur i =
      if i = n then
        bind_prim cx sp C.PNullList [ B.var sp cur ] (fresh cx "isnull")
          (fun z -> B.if_ sp (B.var sp z) (next ()) (cerr cx sp err_msg))
      else
        bind_prim cx sp C.PTailList [ B.var sp cur ] (fresh cx "tl")
          (fun tl -> go tl (i + 1))
    in
    go lst 0
  else if n = 0 then next ()
  else nth_field cx sp lst (n - 1) (fun _probe -> next ())

(** Bool: list var [lst] has exactly [n] cells. Every step is guarded by
    [nullList], so a short list is [false] (never a builtin failure). The
    verdict goes to continuation [jk]. *)
let len_is cx sp lst n jk =
  let rec go cur i =
    bind_prim cx sp C.PNullList [ B.var sp cur ] (fresh cx "isnull")
      (fun z ->
        if i = n then B.cont_app sp jk [ B.var sp z ]
        else
          B.if_ sp (B.var sp z)
            (B.cont_app sp jk [ B.bool sp false ])
            (bind_prim cx sp C.PTailList [ B.var sp cur ] (fresh cx "tl")
               (fun tl -> go tl (i + 1))))
  in
  go lst 0

(** Raw [unConstrData] split without a tag check: [next tagv fields]. *)
let with_constr_parts cx sp (dv : C.term) next =
  let k_pair = fresh cx "kpair" in
  let pair = fresh cx "pair" in
  let k_tag = fresh cx "ktag" in
  let tagv = fresh cx "tag" in
  let k_fields = fresh cx "kflds" in
  let fields = fresh cx "fields" in
  B.letcont sp k_pair [ pair ]
    (B.letcont sp k_tag [ tagv ]
       (B.letcont sp k_fields [ fields ] (next tagv fields)
          (B.prim sp C.PSndPair [ B.var sp pair ] k_fields))
       (B.prim sp C.PFstPair [ B.var sp pair ] k_tag))
    (B.prim sp C.PUnConstrData [ dv ] k_pair)

(** Build a [List Data] value from cell terms, targeting [k]. *)
let rec list_of_terms cx sp (cells : C.term list) k =
  match cells with
  | [] -> B.prim sp C.PMkNilData [ B.unit sp ] k
  | t :: rest ->
      let k_tl = fresh cx "ktl" in
      let tl = fresh cx "tl" in
      let k_c = fresh cx "kcs" in
      let cell = fresh cx "cell" in
      B.letcont sp k_tl [ tl ]
        (B.letcont sp k_c [ cell ]
           (B.cont_app sp k [ B.var sp cell ])
           (B.prim sp C.PMkCons [ t; B.var sp tl ] k_c))
        (list_of_terms cx sp rest k_tl)

(** Build [Constr tag fields] Data, targeting [k]. *)
let constr_data cx sp tag (fields : C.term list) k =
  let k_l = fresh cx "kl" in
  let l = fresh cx "l" in
  let r = fresh cx "r" in
  B.letcont sp k_l [ l ]
    (bind_prim cx sp C.PConstrData [ B.int sp tag; B.var sp l ] r
       (fun _ -> B.cont_app sp k [ B.var sp r ]))
    (list_of_terms cx sp fields k_l)

(** Unwrap a [B] Data cell to bytes, enforcing FAM-2 lengths when strict.
    [len_check] is [Some (true, n)] for exact [= n] and [Some (false, n)]
    for upper bound [<= n]. *)
let decode_bytes cx sp (dv : C.term) len_check k =
  expect_kind cx sp dv 4 "cir: expected bytes Data" (fun () ->
      bind_prim cx sp C.PUnBData [ dv ] (fresh cx "bs") (fun bs ->
          match len_check with
          | None -> B.cont_app sp k [ B.var sp bs ]
          | Some _ when not cx.strict_lengths ->
              B.cont_app sp k [ B.var sp bs ]
          | Some (want_eq, n) ->
              bind_prim cx sp C.PLengthOfByteString [ B.var sp bs ]
                (fresh cx "len") (fun len ->
                  if want_eq then
                    bind_prim cx sp C.PEq
                      [ B.var sp len; B.int sp n ]
                      (fresh cx "ok") (fun ok ->
                        B.if_ sp (B.var sp ok)
                          (B.cont_app sp k [ B.var sp bs ])
                          (cerr cx sp "cir: byte length check failed"))
                  else
                    bind_prim cx sp C.PLt
                      [ B.int sp n; B.var sp len ]
                      (fresh cx "toolong") (fun toolong ->
                        B.if_ sp (B.var sp toolong)
                          (cerr cx sp "cir: asset name too long")
                          (B.cont_app sp k [ B.var sp bs ])))))

(** Single-exit shape validator: [cases] pairs each admissible constructor
    tag with its exact field count. A Bool [ok] is computed through small
    branches into one join and tested once, so [next ()] appears exactly
    once whatever the number of arms. *)
let check_tag_arity cx sp cases tagv fields err_msg next =
  let kok = fresh_join cx in
  let ok = fresh cx "ok" in
  B.letcont sp kok [ ok ]
    (B.if_ sp (B.var sp ok) (next ()) (cerr cx sp err_msg))
    (let rec go = function
       | [] -> B.cont_app sp kok [ B.bool sp false ]
       | (tag, n) :: rest ->
           bind_prim cx sp C.PEq
             [ B.var sp tagv; B.int sp tag ]
             (fresh cx "ism")
             (fun is_m ->
               B.if_ sp (B.var sp is_m)
                 (len_is cx sp fields n kok)
                 (go rest))
     in
     go cases)

(** Decode the [Data] in variable [d] as [ty], targeting [k].
    Data-represented types validate their shape and pass the value
    through; primitives unwrap to native values. Shape checks are shallow
    (nested fields are checked when projected or matched). *)
let decode_as cx sp ty d k =
  let dv = B.var sp d in
  match ty with
  | IR.TUnit ->
      split_constr cx sp dv 0 "cir: bad unit" (fun fields ->
          take_fields cx sp fields 0 true (fun _ ->
              B.cont_app sp k [ B.unit sp ]))
  | IR.TBool ->
      with_constr_parts cx sp dv (fun tagv fields ->
          bind_prim cx sp C.PNullList [ B.var sp fields ] (fresh cx "isnull")
            (fun z ->
              B.if_ sp (B.var sp z)
                (join cx sp k (fun jk ->
                     bind_prim cx sp C.PEq
                       [ B.var sp tagv; B.int sp 1 ]
                       (fresh cx "istrue") (fun is_true ->
                         B.if_ sp (B.var sp is_true)
                           (B.cont_app sp jk [ B.bool sp true ])
                           (bind_prim cx sp C.PEq
                              [ B.var sp tagv; B.int sp 0 ]
                              (fresh cx "isfalse") (fun is_false ->
                                B.if_ sp (B.var sp is_false)
                                  (B.cont_app sp jk [ B.bool sp false ])
                                  (cerr cx sp "cir: bad bool tag"))))))
                (cerr cx sp "cir: bad bool arity")))
  | IR.TInt | IR.TPosixTime ->
      expect_kind cx sp dv 3 "cir: expected integer Data" (fun () ->
          bind_prim cx sp C.PUnIData [ dv ] (fresh cx "n") (fun n ->
              B.cont_app sp k [ B.var sp n ]))
  | IR.TBytes -> decode_bytes cx sp dv None k
  | IR.THash28 -> decode_bytes cx sp dv (Some (true, 28)) k
  | IR.THash32 -> decode_bytes cx sp dv (Some (true, 32)) k
  | IR.TAssetName -> decode_bytes cx sp dv (Some (false, 32)) k
  | IR.TOption { some_tag; none_tag; _ } ->
      with_constr_parts cx sp dv (fun tagv fields ->
          check_tag_arity cx sp
            [ (some_tag, 1); (none_tag, 0) ]
            tagv fields "cir: bad option shape" (fun () ->
              B.cont_app sp k [ dv ]))
  | IR.TList _ ->
      expect_kind cx sp dv 2 "cir: expected list Data" (fun () ->
          B.cont_app sp k [ dv ])
  | IR.TMap _ ->
      expect_kind cx sp dv 1 "cir: expected map Data" (fun () ->
          B.cont_app sp k [ dv ])
  | IR.TTuple ts ->
      expect_kind cx sp dv 2 "cir: expected tuple Data" (fun () ->
          bind_prim cx sp C.PUnListData [ dv ] (fresh cx "xs") (fun xs ->
              check_arity cx sp xs (List.length ts) true
                "cir: bad tuple arity" (fun () -> B.cont_app sp k [ dv ])))
  | IR.TRecord { constr_tag = ctag; fields = rfields; arity = rarr; _ } ->
      split_constr cx sp dv ctag "cir: bad record tag" (fun fields ->
          check_arity cx sp fields (List.length rfields)
            (rarr = IR.Exact_arity) "cir: bad record arity" (fun () ->
              B.cont_app sp k [ dv ]))
  | IR.TVariant { arms = varms; _ } ->
      with_constr_parts cx sp dv (fun tagv fields ->
          check_tag_arity cx sp
            (List.map
               (fun (a : IR.variant_arm) ->
                 (a.arm_tag, List.length a.arm_fields))
               varms)
            tagv fields "cir: bad variant shape" (fun () ->
              B.cont_app sp k [ dv ]))
  | IR.TOpaqueData -> B.cont_app sp k [ dv ]
  | IR.TBlsG1 | IR.TBlsG2 | IR.TBlsMlResult ->
      fail_l sp "CIR-E-LOWER"
        "BLS values have no Data decoding (validate rejects Data \
         conversions over them)"

(** Encode the value in variable [v] (of type [ty]) to canonical Plutus
    [Data], targeting [k]. Data-represented values pass through. *)
and encode_as cx sp ty v k =
  match ty with
  | IR.TUnit -> constr_data cx sp 0 [] k
  | IR.TBool ->
      join cx sp k (fun jk ->
          B.if_ sp (B.var sp v)
            (constr_data cx sp 1 [] jk)
            (constr_data cx sp 0 [] jk))
  | IR.TInt | IR.TPosixTime ->
      bind_prim cx sp C.PIData [ B.var sp v ] (fresh cx "d") (fun d ->
          B.cont_app sp k [ B.var sp d ])
  | IR.TBytes | IR.THash28 | IR.THash32 | IR.TAssetName ->
      bind_prim cx sp C.PBData [ B.var sp v ] (fresh cx "d") (fun d ->
          B.cont_app sp k [ B.var sp d ])
  | IR.TOption _ | IR.TList _ | IR.TMap _ | IR.TTuple _ | IR.TRecord _
  | IR.TVariant _ | IR.TOpaqueData ->
      B.cont_app sp k [ B.var sp v ]
  | IR.TBlsG1 | IR.TBlsG2 | IR.TBlsMlResult ->
      fail_l sp "CIR-E-LOWER"
        "BLS values have no Data encoding (validate rejects Data \
         conversions over them)"

(* ------------------------------------------------------------------ *)
(* Expression lowering: calls, control, pure operators.               *)
(* ------------------------------------------------------------------ *)

(** Inline a helper call. All arguments are lowered to fresh temporaries
    FIRST, in order; only then are the helper parameters bound (to fresh
    CPS names). The helper body sees its parameters and the script
    parameters only, so a caller variable can neither be captured by an
    earlier parameter binding nor leak into the body. Helpers are acyclic
    (validated), so inlining terminates. *)
let lower_call (lower : lower_fn) (ltv : ltv_fn) cx env sp f args k =
  match IR.find_fn cx.prog f with
  | None -> fail_l sp "CIR-E-LOWER" ("unknown helper '" ^ f ^ "'")
  | Some decl ->
      let rec eval_args args acc next =
        match args with
        | [] -> next (List.rev acc)
        | a :: rest ->
            ltv cx env a (fun av -> eval_args rest (av :: acc) next)
      in
      eval_args args [] (fun avs ->
          let rec bind ps avs env_acc =
            match (ps, avs) with
            | [], [] -> lower cx env_acc decl.IR.fn_body k
            | (p, pt) :: ps', av :: avs' ->
                let cv = user_var cx decl.IR.fn_span p in
                B.let_ sp cv (B.var sp av)
                  (bind ps' avs' ((p, (pt, cv)) :: env_acc))
            | _ -> fail_l sp "CIR-E-LOWER" "helper arity drift after validate"
          in
          bind decl.IR.fn_params avs cx.penv)

let lower_if (lower : lower_fn) (ltv : ltv_fn) cx env sp c t f k =
  ltv cx env c (fun cv ->
      join cx sp k (fun jk ->
          B.if_ sp (B.var sp cv) (lower cx env t jk) (lower cx env f jk)))

(** Equality targeting [k]: type-directed (Data → equalsData,
    bytes → equalsByteString, int → PEq, BLS points → their ledger
    equality builtins, bool via case split). *)
let lower_eq cx sp ta a_term tb b_term k =
  if ta = IR.TBlsG1 && tb = IR.TBlsG1 then
    bind_prim cx sp C.PBls12_381_G1_equal [ a_term; b_term ]
      (fresh cx "eq") (fun eq -> B.cont_app sp k [ B.var sp eq ])
  else if ta = IR.TBlsG2 && tb = IR.TBlsG2 then
    bind_prim cx sp C.PBls12_381_G2_equal [ a_term; b_term ]
      (fresh cx "eq") (fun eq -> B.cont_app sp k [ B.var sp eq ])
  else if IR.is_data_ty ta && IR.is_data_ty tb then
    bind_prim cx sp C.PEqualsData [ a_term; b_term ] (fresh cx "eq")
      (fun eq -> B.cont_app sp k [ B.var sp eq ])
  else if IR.is_bytes_like ta && IR.is_bytes_like tb then
    bind_prim cx sp C.PEqualsByteString [ a_term; b_term ] (fresh cx "eq")
      (fun eq -> B.cont_app sp k [ B.var sp eq ])
  else if IR.is_int_like ta && IR.is_int_like tb then
    bind_prim cx sp C.PEq [ a_term; b_term ] (fresh cx "eq") (fun eq ->
        B.cont_app sp k [ B.var sp eq ])
  else if ta = IR.TBool && tb = IR.TBool then
    (* [a = b] is [if a then b else not b]: Bool branches only (Bools are
       not integers, so [EqualsInteger] would fail at runtime). *)
    join cx sp k (fun jk ->
        B.if_ sp a_term
          (B.cont_app sp jk [ b_term ])
          (B.if_ sp b_term
             (B.cont_app sp jk [ B.bool sp false ])
             (B.cont_app sp jk [ B.bool sp true ])))
  else if ta = IR.TUnit && tb = IR.TUnit then
    B.cont_app sp k [ B.bool sp true ]
  else fail_l sp "CIR-E-LOWER" "equality over mismatched representations"

(** Z-combinator application: [fix (lambda self. lambda x1. ... body)]. *)
let fix_app self params body =
  let lam v b = C.TApp (C.TValue (C.VBuiltin "lambda"), [ C.TVar v; b ]) in
  let rec wrap vs b =
    match vs with
    | [] -> b
    | v :: rest -> lam v (wrap rest b)
  in
  C.TApp (C.TValue (C.VBuiltin "fix"), [ wrap (self :: params) body ])

(** [MapData] over a [TList (TTuple [Data; Data])] value: split each
    [k; v] entry list and cons a real pair onto a pair-list base, then
    wrap with [MapData]. Reverse entry order (see [EMapKeys]). *)
let lower_map_data _lower ltv cx env sp arg k =
  ltv cx env arg (fun av ->
      expect_kind cx sp (B.var sp av) 2 "cir: MapData needs a list"
        (fun () ->
          bind_prim cx sp C.PUnListData [ B.var sp av ] (fresh cx "xs")
            (fun xs ->
              let self = fresh cx "self" in
              let xsv = fresh cx "lxs" in
              let accv = fresh cx "acc" in
              let walk =
                bind_prim cx sp C.PNullList [ B.var sp xsv ]
                  (fresh cx "isnil") (fun isnil ->
                    B.if_ sp (B.var sp isnil)
                      (bind_prim cx sp C.PMapData [ B.var sp accv ]
                         (fresh cx "m") (fun m ->
                           B.cont_app sp k [ B.var sp m ]))
                      (bind_prim cx sp C.PHeadList [ B.var sp xsv ]
                         (fresh cx "hd") (fun hdv ->
                           bind_prim cx sp C.PTailList [ B.var sp xsv ]
                             (fresh cx "tl") (fun tlv ->
                               expect_kind cx sp (B.var sp hdv) 2
                                 "cir: bad MapData entry" (fun () ->
                                   bind_prim cx sp C.PUnListData
                                     [ B.var sp hdv ] (fresh cx "kv")
                                     (fun kv ->
                                       take_fields cx sp kv 2 true
                                         (fun taken ->
                                           match taken with
                                           | [ kvk; kvv ] ->
                                               bind_prim cx sp
                                                 C.PMkPairData
                                                 [
                                                   B.var sp kvk;
                                                   B.var sp kvv;
                                                 ]
                                                 (fresh cx "pr")
                                                 (fun pr ->
                                                   bind_prim cx sp
                                                     C.PMkCons
                                                     [
                                                       B.var sp pr;
                                                       B.var sp accv;
                                                     ]
                                                     (fresh cx "acc2")
                                                     (fun acc2 ->
                                                       C.TApp
                                                         ( C.TVar self,
                                                           [
                                                             B.var sp tlv;
                                                             B.var sp acc2;
                                                           ] )))
                                           | _ ->
                                               fail_l sp "CIR-E-LOWER"
                                                 "MapData entry drift")))))))
              in
              let loop_fn = fix_app self [ xsv; accv ] walk in
              let loopv = fresh cx "loop" in
              bind_prim cx sp C.PMkNilPairData [ B.unit sp ]
                (fresh cx "nil") (fun nil ->
                  B.let_ sp loopv loop_fn
                    (C.TApp
                       (C.TVar loopv, [ B.var sp xs; B.var sp nil ]))))))

(** Walk an unmapped ([PUnMapData]) pair list, consing one [List Data]
    element per pair onto a Data-list accumulator: [mk_elem pk pv next]
    builds the element for the pair's key/value vars and continues with
    its variable. The result targets [k]; the order is reverse map
    order (see [EMapKeys]). *)
let walk_pairs_cons cx sp pairs_var mk_elem k =
  let self = fresh cx "self" in
  let xsv = fresh cx "lxs" in
  let accv = fresh cx "acc" in
  let walk =
    bind_prim cx sp C.PNullList [ B.var sp xsv ] (fresh cx "isnil")
      (fun isnil ->
        B.if_ sp (B.var sp isnil)
          (bind_prim cx sp C.PListData [ B.var sp accv ] (fresh cx "d")
             (fun d -> B.cont_app sp k [ B.var sp d ]))
          (bind_prim cx sp C.PHeadList [ B.var sp xsv ] (fresh cx "hd")
             (fun hdv ->
               bind_prim cx sp C.PTailList [ B.var sp xsv ]
                 (fresh cx "tl") (fun tlv ->
                   bind_prim cx sp C.PFstPair [ B.var sp hdv ]
                     (fresh cx "pk") (fun pk ->
                       bind_prim cx sp C.PSndPair [ B.var sp hdv ]
                         (fresh cx "pv") (fun pv ->
                           mk_elem pk pv (fun elem ->
                               bind_prim cx sp C.PMkCons
                                 [ B.var sp elem; B.var sp accv ]
                                 (fresh cx "acc2") (fun acc2 ->
                                   C.TApp
                                     ( C.TVar self,
                                       [ B.var sp tlv; B.var sp acc2 ] )))))))))
  in
  let loop_fn = fix_app self [ xsv; accv ] walk in
  let loopv = fresh cx "loop" in
  bind_prim cx sp C.PMkNilData [ B.unit sp ] (fresh cx "nil") (fun nil ->
      B.let_ sp loopv loop_fn
        (C.TApp (C.TVar loopv, [ B.var sp pairs_var; B.var sp nil ])))

(** [UnMapData]: the pair list as [TList (TTuple [Data; Data])] entry
    lists ([[k; v]] per pair). *)
let lower_unmap_data _lower ltv cx env sp arg k =
  ltv cx env arg (fun av ->
      expect_kind cx sp (B.var sp av) 1 "cir: expected map Data"
        (fun () ->
          bind_prim cx sp C.PUnMapData [ B.var sp av ] (fresh cx "pairs")
            (fun pairs ->
              walk_pairs_cons cx sp pairs
                (fun pk pv next ->
                  let ke = fresh cx "ke" in
                  let cell = fresh cx "cell" in
                  let te = fresh cx "te" in
                  B.letcont sp ke [ cell ]
                    (bind_prim cx sp C.PListData [ B.var sp cell ]
                       te (fun _ -> next te))
                    (list_of_terms cx sp
                       [ B.var sp pk; B.var sp pv ]
                       ke))
                k)))

let lower_unop (lower : lower_fn) (ltv : ltv_fn) cx env sp op a k =
  match op with
  | IR.Neg ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PSub [ B.int sp 0; B.var sp av ] (fresh cx "n")
            (fun n -> B.cont_app sp k [ B.var sp n ]))
  | IR.Not ->
      ltv cx env a (fun av ->
          join cx sp k (fun jk ->
              B.if_ sp (B.var sp av)
                (B.cont_app sp jk [ B.bool sp false ])
                (B.cont_app sp jk [ B.bool sp true ])))
  | IR.ByteLength ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PLengthOfByteString [ B.var sp av ]
            (fresh cx "n") (fun n -> B.cont_app sp k [ B.var sp n ]))
  | IR.ComplementBytes ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PComplementByteString [ B.var sp av ]
            (fresh cx "c") (fun c -> B.cont_app sp k [ B.var sp c ]))
  | IR.Sha2_256 ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PSha256 [ B.var sp av ] (fresh cx "h")
            (fun h -> B.cont_app sp k [ B.var sp h ]))
  | IR.Sha3_256 ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PSha3_256 [ B.var sp av ] (fresh cx "h")
            (fun h -> B.cont_app sp k [ B.var sp h ]))
  | IR.Blake2b_256 ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PBlake2b_256 [ B.var sp av ] (fresh cx "h")
            (fun h -> B.cont_app sp k [ B.var sp h ]))
  | IR.Blake2b_224 ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PBlake2b_224 [ B.var sp av ] (fresh cx "h")
            (fun h -> B.cont_app sp k [ B.var sp h ]))
  | IR.Keccak_256 ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PKeccak_256 [ B.var sp av ] (fresh cx "h")
            (fun h -> B.cont_app sp k [ B.var sp h ]))
  | IR.Ripemd160 ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PRipemd_160 [ B.var sp av ] (fresh cx "h")
            (fun h -> B.cont_app sp k [ B.var sp h ]))
  | IR.CountSetBits ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PCountSetBits [ B.var sp av ] (fresh cx "n")
            (fun n -> B.cont_app sp k [ B.var sp n ]))
  | IR.FindFirstSetBit ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PFindFirstSetBit [ B.var sp av ] (fresh cx "n")
            (fun n -> B.cont_app sp k [ B.var sp n ]))
  | IR.IData ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PIData [ B.var sp av ] (fresh cx "d") (fun d ->
              B.cont_app sp k [ B.var sp d ]))
  | IR.BData ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PBData [ B.var sp av ] (fresh cx "d") (fun d ->
              B.cont_app sp k [ B.var sp d ]))
  | IR.ListData ->
      ltv cx env a (fun av ->
          expect_kind cx sp (B.var sp av) 2 "cir: ListData needs a list"
            (fun () ->
              bind_prim cx sp C.PUnListData [ B.var sp av ]
                (fresh cx "xs") (fun xs ->
                  bind_prim cx sp C.PListData [ B.var sp xs ]
                    (fresh cx "d") (fun d ->
                      B.cont_app sp k [ B.var sp d ]))))
  | IR.MapData -> lower_map_data lower ltv cx env sp a k
  | IR.UnConstrTag ->
      ltv cx env a (fun av ->
          with_constr_parts cx sp (B.var sp av) (fun tagv _ ->
              B.cont_app sp k [ B.var sp tagv ]))
  | IR.UnConstrFields ->
      ltv cx env a (fun av ->
          with_constr_parts cx sp (B.var sp av) (fun _ fields ->
              bind_prim cx sp C.PListData [ B.var sp fields ]
                (fresh cx "d") (fun d -> B.cont_app sp k [ B.var sp d ])))
  | IR.UnIData ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PUnIData [ B.var sp av ] (fresh cx "n")
            (fun n -> B.cont_app sp k [ B.var sp n ]))
  | IR.UnBData ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PUnBData [ B.var sp av ] (fresh cx "bs")
            (fun bs -> B.cont_app sp k [ B.var sp bs ]))
  | IR.UnListData ->
      ltv cx env a (fun av ->
          expect_kind cx sp (B.var sp av) 2 "cir: UnListData needs a list"
            (fun () -> B.cont_app sp k [ B.var sp av ]))
  | IR.UnMapData -> lower_unmap_data lower ltv cx env sp a k
  | IR.BlsG1Neg ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PBls12_381_G1_neg [ B.var sp av ]
            (fresh cx "p") (fun p -> B.cont_app sp k [ B.var sp p ]))
  | IR.BlsG1Compress ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PBls12_381_G1_compress [ B.var sp av ]
            (fresh cx "bs") (fun bs -> B.cont_app sp k [ B.var sp bs ]))
  | IR.BlsG1Uncompress ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PBls12_381_G1_uncompress [ B.var sp av ]
            (fresh cx "p") (fun p -> B.cont_app sp k [ B.var sp p ]))
  | IR.BlsG2Neg ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PBls12_381_G2_neg [ B.var sp av ]
            (fresh cx "p") (fun p -> B.cont_app sp k [ B.var sp p ]))
  | IR.BlsG2Compress ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PBls12_381_G2_compress [ B.var sp av ]
            (fresh cx "bs") (fun bs -> B.cont_app sp k [ B.var sp bs ]))
  | IR.BlsG2Uncompress ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PBls12_381_G2_uncompress [ B.var sp av ]
            (fresh cx "p") (fun p -> B.cont_app sp k [ B.var sp p ]))
  | IR.EncodeData ty ->
      ltv cx env a (fun av -> encode_as cx sp ty av k)
  | IR.DecodeData ty ->
      ltv cx env a (fun av -> decode_as cx sp ty av k)
  | IR.SerialiseData ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PSerialiseData [ B.var sp av ] (fresh cx "s")
            (fun s -> B.cont_app sp k [ B.var sp s ]))

(** Comparisons are single native builtins ([lessThanInteger] /
    [lessThanEqualsInteger]); no branching, one use of [k]. *)
let lower_cmp cx sp op a_term b_term k =
  let prim, args =
    match op with
    | `Lt -> (C.PLt, [ a_term; b_term ])
    | `Lte -> (C.PLte, [ a_term; b_term ])
    | `Gt -> (C.PLt, [ b_term; a_term ])
    | `Gte -> (C.PLte, [ b_term; a_term ])
  in
  bind_prim cx sp prim args (fresh cx "c") (fun c ->
      B.cont_app sp k [ B.var sp c ])

let lower_binop (lower : lower_fn) (ltv : ltv_fn) cx env sp op a b k =
  match op with
  | IR.And ->
      ltv cx env a (fun av ->
          join cx sp k (fun jk ->
              B.if_ sp (B.var sp av)
                (lower cx env b jk)
                (B.cont_app sp jk [ B.bool sp false ])))
  | IR.Or ->
      ltv cx env a (fun av ->
          join cx sp k (fun jk ->
              B.if_ sp (B.var sp av)
                (B.cont_app sp jk [ B.bool sp true ])
                (lower cx env b jk)))
  | IR.Eq ->
      let ta = tyof cx env a in
      let tb = tyof cx env b in
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              lower_eq cx sp ta (B.var sp av) tb (B.var sp bv) k))
  | IR.Neq ->
      let ta = tyof cx env a in
      let tb = tyof cx env b in
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              join cx sp k (fun jk ->
                  let k_eq = fresh cx "keq" in
                  let eqv = fresh cx "eq" in
                  B.letcont sp k_eq [ eqv ]
                    (B.if_ sp (B.var sp eqv)
                       (B.cont_app sp jk [ B.bool sp false ])
                       (B.cont_app sp jk [ B.bool sp true ]))
                    (lower_eq cx sp ta (B.var sp av) tb (B.var sp bv) k_eq))))
  | IR.Lt | IR.Lte | IR.Gt | IR.Gte ->
      let cmp =
        match op with
        | IR.Lt -> `Lt
        | IR.Lte -> `Lte
        | IR.Gt -> `Gt
        | _ -> `Gte
      in
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              lower_cmp cx sp cmp (B.var sp av) (B.var sp bv) k))
  | IR.Add | IR.Sub | IR.Mul | IR.Div | IR.Quot | IR.Rem | IR.Mod ->
      let prim =
        match op with
        | IR.Add -> C.PAdd
        | IR.Sub -> C.PSub
        | IR.Mul -> C.PMul
        | IR.Div -> C.PDiv
        | IR.Quot -> C.PQuotient
        | IR.Rem -> C.PRemainder
        | _ -> C.PMod
      in
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              bind_prim cx sp prim [ B.var sp av; B.var sp bv ]
                (fresh cx "n") (fun n -> B.cont_app sp k [ B.var sp n ])))
  | IR.AppendBytes ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              bind_prim cx sp C.PAppendByteString
                [ B.var sp av; B.var sp bv ]
                (fresh cx "bs") (fun bs -> B.cont_app sp k [ B.var sp bs ])))
  | IR.ConsByte ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              bind_prim cx sp C.PConsByteString
                [ B.var sp av; B.var sp bv ]
                (fresh cx "bs") (fun bs -> B.cont_app sp k [ B.var sp bs ])))
  | IR.IndexByte ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              bind_prim cx sp C.PIndexByteString
                [ B.var sp av; B.var sp bv ]
                (fresh cx "n") (fun n -> B.cont_app sp k [ B.var sp n ])))
  | IR.BitAnd | IR.BitOr | IR.BitXor ->
      (* Plutus V3 bitwise builtins take a leading fill-direction flag:
         [true] extends the result to the longer input (the shorter is
         right-padded with the identity: [0xff] for AND, [0x00] for
         OR/XOR), so equal-length operands — the normal case — are
         unaffected. ([pluc]-verified: [and True #ff00f0 #0f = #0f00f0].) *)
      let prim =
        match op with
        | IR.BitAnd -> C.PAndByteString
        | IR.BitOr -> C.POrByteString
        | _ -> C.PXorByteString
      in
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              bind_prim cx sp prim
                [ B.bool sp true; B.var sp av; B.var sp bv ]
                (fresh cx "bs") (fun bs -> B.cont_app sp k [ B.var sp bs ])))
  | IR.ShiftBytes ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              bind_prim cx sp C.PShiftByteString
                [ B.var sp av; B.var sp bv ]
                (fresh cx "bs") (fun bs -> B.cont_app sp k [ B.var sp bs ])))
  | IR.RotateBytes ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              bind_prim cx sp C.PRotateByteString
                [ B.var sp av; B.var sp bv ]
                (fresh cx "bs") (fun bs -> B.cont_app sp k [ B.var sp bs ])))
  | IR.ReadBit ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              bind_prim cx sp C.PTestBitByteString
                [ B.var sp av; B.var sp bv ]
                (fresh cx "ok") (fun ok -> B.cont_app sp k [ B.var sp ok ])))
  | IR.ByteStringToInteger ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              bind_prim cx sp C.PByteStringToInteger
                [ B.var sp av; B.var sp bv ]
                (fresh cx "n") (fun n -> B.cont_app sp k [ B.var sp n ])))
  | IR.ConstrData ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              expect_kind cx sp (B.var sp bv) 2 "cir: ConstrData needs a list"
                (fun () ->
                  bind_prim cx sp C.PUnListData [ B.var sp bv ]
                    (fresh cx "xs") (fun xs ->
                      bind_prim cx sp C.PConstrData
                        [ B.var sp av; B.var sp xs ]
                        (fresh cx "d") (fun d ->
                          B.cont_app sp k [ B.var sp d ])))))
  | IR.BlsG1Add ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              bind_prim cx sp C.PBls12_381_G1_add
                [ B.var sp av; B.var sp bv ]
                (fresh cx "p") (fun p -> B.cont_app sp k [ B.var sp p ])))
  | IR.BlsG1Equal ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              bind_prim cx sp C.PBls12_381_G1_equal
                [ B.var sp av; B.var sp bv ]
                (fresh cx "ok") (fun ok -> B.cont_app sp k [ B.var sp ok ])))
  | IR.BlsG1ScalarMul ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              bind_prim cx sp C.PBls12_381_G1_scalarMul
                [ B.var sp av; B.var sp bv ]
                (fresh cx "p") (fun p -> B.cont_app sp k [ B.var sp p ])))
  | IR.BlsG1HashToGroup ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              bind_prim cx sp C.PBls12_381_G1_hashToGroup
                [ B.var sp av; B.var sp bv ]
                (fresh cx "p") (fun p -> B.cont_app sp k [ B.var sp p ])))
  | IR.BlsG2Add ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              bind_prim cx sp C.PBls12_381_G2_add
                [ B.var sp av; B.var sp bv ]
                (fresh cx "p") (fun p -> B.cont_app sp k [ B.var sp p ])))
  | IR.BlsG2Equal ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              bind_prim cx sp C.PBls12_381_G2_equal
                [ B.var sp av; B.var sp bv ]
                (fresh cx "ok") (fun ok -> B.cont_app sp k [ B.var sp ok ])))
  | IR.BlsG2ScalarMul ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              bind_prim cx sp C.PBls12_381_G2_scalarMul
                [ B.var sp av; B.var sp bv ]
                (fresh cx "p") (fun p -> B.cont_app sp k [ B.var sp p ])))
  | IR.BlsG2HashToGroup ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              bind_prim cx sp C.PBls12_381_G2_hashToGroup
                [ B.var sp av; B.var sp bv ]
                (fresh cx "p") (fun p -> B.cont_app sp k [ B.var sp p ])))
  | IR.BlsMillerLoop ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              bind_prim cx sp C.PBls12_381_millerLoop
                [ B.var sp av; B.var sp bv ]
                (fresh cx "r") (fun r -> B.cont_app sp k [ B.var sp r ])))
  | IR.BlsMulMlResult ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              bind_prim cx sp C.PBls12_381_mulMlResult
                [ B.var sp av; B.var sp bv ]
                (fresh cx "r") (fun r -> B.cont_app sp k [ B.var sp r ])))
  | IR.BlsFinalVerify ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              bind_prim cx sp C.PBls12_381_finalVerify
                [ B.var sp av; B.var sp bv ]
                (fresh cx "ok") (fun ok -> B.cont_app sp k [ B.var sp ok ])))

(** [WriteBits (bs, indices, flag)]: the ledger [writeBits] takes a native
    [List Integer], not [Data], so the [TList TInt] index list is
    converted elementwise ([unIData], consed onto an empty integer-list
    base). Setting the same flag at several indices commutes, so the
    cons-reversed order is unobservable. *)
let lower_write_bits _lower ltv cx env sp bs indices flag k =
  ltv cx env bs (fun bsv ->
      ltv cx env indices (fun iv ->
          ltv cx env flag (fun fv ->
              expect_kind cx sp (B.var sp iv) 2 "cir: WriteBits needs a list"
                (fun () ->
                  bind_prim cx sp C.PUnListData [ B.var sp iv ]
                    (fresh cx "xs") (fun xs ->
                      let self = fresh cx "self" in
                      let xsv = fresh cx "lxs" in
                      let accv = fresh cx "acc" in
                      let walk =
                        bind_prim cx sp C.PNullList [ B.var sp xsv ]
                          (fresh cx "isnil") (fun isnil ->
                            B.if_ sp (B.var sp isnil)
                              (bind_prim cx sp C.PWriteBitByteString
                                 [
                                   B.var sp bsv;
                                   B.var sp accv;
                                   B.var sp fv;
                                 ]
                                 (fresh cx "bs2") (fun bs2 ->
                                   B.cont_app sp k [ B.var sp bs2 ]))
                              (bind_prim cx sp C.PHeadList
                                 [ B.var sp xsv ] (fresh cx "hd")
                                 (fun hdv ->
                                   bind_prim cx sp C.PTailList
                                     [ B.var sp xsv ] (fresh cx "tl")
                                     (fun tlv ->
                                       bind_prim cx sp C.PUnIData
                                         [ B.var sp hdv ] (fresh cx "i")
                                         (fun i ->
                                           bind_prim cx sp C.PMkCons
                                             [ B.var sp i; B.var sp accv ]
                                             (fresh cx "acc2") (fun acc2 ->
                                               C.TApp
                                                 ( C.TVar self,
                                                   [
                                                     B.var sp tlv;
                                                     B.var sp acc2;
                                                   ] )))))))
                      in
                      let loop_fn = fix_app self [ xsv; accv ] walk in
                      let loopv = fresh cx "loop" in
                      bind_prim cx sp C.PMkNilIntegerList [ B.unit sp ]
                        (fresh cx "nil") (fun nil ->
                          B.let_ sp loopv loop_fn
                            (C.TApp
                               ( C.TVar loopv,
                                 [ B.var sp xs; B.var sp nil ]))))))))

let lower_ternop (lower : lower_fn) (ltv : ltv_fn) cx env sp op a b c k =
  ignore lower;
  match op with
  | IR.MulDiv ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              ltv cx env c (fun cv ->
                  bind_prim cx sp C.PMul
                    [ B.var sp av; B.var sp bv ]
                    (fresh cx "p") (fun p ->
                      bind_prim cx sp C.PDiv
                        [ B.var sp p; B.var sp cv ]
                        (fresh cx "q") (fun q ->
                          B.cont_app sp k [ B.var sp q ])))))
  | IR.SliceBytes ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              ltv cx env c (fun cv ->
                  bind_prim cx sp C.PSliceByteString
                    [ B.var sp av; B.var sp bv; B.var sp cv ]
                    (fresh cx "bs") (fun bs ->
                      B.cont_app sp k [ B.var sp bs ]))))
  | IR.VerifyEd25519 | IR.VerifyEcdsaSecp256k1 | IR.VerifySchnorrSecp256k1
    ->
      let prim =
        match op with
        | IR.VerifyEd25519 -> C.PVerifyEd25519Signature
        | IR.VerifyEcdsaSecp256k1 -> C.PVerifyEcdsaSecp256k1Signature
        | _ -> C.PVerifySchnorrSecp256k1Signature
      in
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              ltv cx env c (fun cv ->
                  bind_prim cx sp prim
                    [ B.var sp av; B.var sp bv; B.var sp cv ]
                    (fresh cx "ok") (fun ok ->
                      B.cont_app sp k [ B.var sp ok ]))))
  | IR.IntegerToByteString ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              ltv cx env c (fun cv ->
                  bind_prim cx sp C.PIntegerToByteString
                    [ B.var sp av; B.var sp bv; B.var sp cv ]
                    (fresh cx "bs") (fun bs ->
                      B.cont_app sp k [ B.var sp bs ]))))
  | IR.WriteBits -> lower_write_bits lower ltv cx env sp a b c k
  | IR.ExpModInteger ->
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              ltv cx env c (fun cv ->
                  bind_prim cx sp C.PExpModInteger
                    [ B.var sp av; B.var sp bv; B.var sp cv ]
                    (fresh cx "n") (fun n ->
                      B.cont_app sp k [ B.var sp n ]))))

(* ------------------------------------------------------------------ *)
(* Expression lowering: records and variants.                         *)
(* ------------------------------------------------------------------ *)

(** Decode each arm field and bind it to a fresh CPS name (the source
    binder name stays in the environment and the source map only). *)
let rec bind_decoded_fields cx sp fvs tys binders env next =
  match (fvs, tys, binders) with
  | [], [], [] -> next env
  | fv :: fs, (_, ft) :: ts, (bn, _bt) :: bs ->
      let kd = fresh cx "kd" in
      let dv = fresh cx "dv" in
      let cv = user_var cx sp bn in
      B.letcont sp kd [ dv ]
        (B.let_ sp cv (B.var sp dv)
           (bind_decoded_fields cx sp fs ts bs ((bn, (ft, cv)) :: env) next))
        (decode_as cx sp ft fv kd)
  | _ -> fail_l sp "CIR-E-LOWER" "arm binder drift after validate"

let lower_make_record (lower : lower_fn) (ltv : ltv_fn) cx env sp ty fields
    k =
  ignore lower;
  match ty with
  | IR.TRecord ({ constr_tag = ctag; fields = rfields; _ } as _r) ->
      let rec go tys exprs acc next =
        match (tys, exprs) with
        | [], [] -> next (List.rev acc)
        | (_, ft) :: ts, e :: es ->
            ltv cx env e (fun ev ->
                let ke = fresh cx "ke" in
                let ed = fresh cx "ed" in
                B.letcont sp ke [ ed ]
                  (go ts es (B.var sp ed :: acc) next)
                  (encode_as cx sp ft ev ke))
        | _ -> fail_l sp "CIR-E-LOWER" "record arity drift after validate"
      in
      go rfields fields []
        (fun cells -> constr_data cx sp ctag cells k)
  | _ -> fail_l sp "CIR-E-LOWER" "EMakeRecord needs a record type"

let lower_project (lower : lower_fn) (ltv : ltv_fn) cx env sp r i k =
  ignore lower;
  let rt = tyof cx env r in
  let field_ty =
    match rt with
    | IR.TRecord { constr_tag = ctag; fields = rfields; _ } -> (
        match List.nth_opt rfields i with
        | Some (_, t) -> (t, Some ctag)
        | None -> fail_l sp "CIR-E-LOWER" "project index drift")
    | IR.TTuple ts -> (
        match List.nth_opt ts i with
        | Some t -> (t, None)
        | None -> fail_l sp "CIR-E-LOWER" "tuple index drift")
    | _ -> fail_l sp "CIR-E-LOWER" "EProject needs a record or tuple"
  in
  let ft, tag_opt = field_ty in
  let decode_field fv =
    let kd = fresh cx "kd" in
    let dv = fresh cx "dv" in
    B.letcont sp kd [ dv ]
      (decode_as cx sp ft dv k)
      (B.cont_app sp kd [ B.var sp fv ])
  in
  ltv cx env r (fun rv ->
      match tag_opt with
      | Some tag ->
          split_constr cx sp (B.var sp rv) tag "cir: bad record project"
            (fun fields -> nth_field cx sp fields i decode_field)
      | None ->
          expect_kind cx sp (B.var sp rv) 2 "cir: bad tuple project"
            (fun () ->
              bind_prim cx sp C.PUnListData [ B.var sp rv ] (fresh cx "xs")
                (fun xs -> nth_field cx sp xs i decode_field)))

let lower_make_variant (lower : lower_fn) (ltv : ltv_fn) cx env sp ty tag
    args k =
  ignore lower;
  match ty with
  | IR.TVariant ({ arms = varms; _ } as _v) -> (
      match
        List.find_opt (fun (a : IR.variant_arm) -> a.arm_tag = tag) varms
      with
      | None -> fail_l sp "CIR-E-LOWER" "variant tag drift after validate"
      | Some arm ->
          let rec go tys exprs acc next =
            match (tys, exprs) with
            | [], [] -> next (List.rev acc)
            | (_, ft) :: ts, e :: es ->
                ltv cx env e (fun ev ->
                    let ke = fresh cx "ke" in
                    let ed = fresh cx "ed" in
                    B.letcont sp ke [ ed ]
                      (go ts es (B.var sp ed :: acc) next)
                      (encode_as cx sp ft ev ke))
            | _ ->
                fail_l sp "CIR-E-LOWER"
                  "variant arity drift after validate"
          in
          go arm.IR.arm_fields args []
            (fun cells -> constr_data cx sp tag cells k))
  | _ -> fail_l sp "CIR-E-LOWER" "EMakeVariant needs a variant type"

let lower_match (lower : lower_fn) (ltv : ltv_fn) cx env sp s arms k0 =
  let st = tyof cx env s in
  ltv cx env s (fun sv ->
      join cx sp k0 (fun k ->
      with_constr_parts cx sp (B.var sp sv) (fun tagv fields ->
          match st with
          | IR.TVariant ({ arms = varms; _ } as _v) ->
              let specs =
                List.map
                  (fun (a : IR.match_arm) ->
                    let fcount =
                      match
                        List.find_opt
                          (fun (spec : IR.variant_arm) ->
                            spec.arm_tag = a.IR.arm_tag)
                          varms
                      with
                      | Some spec -> List.length spec.IR.arm_fields
                      | None ->
                          fail_l sp "CIR-E-LOWER" "match tag drift"
                    in
                    (a.IR.arm_tag, fcount, a))
                  arms
              in
              let rec go_specs = function
                | [] -> cerr cx sp "cir: match failure"
                | (wtag, fcount, arm) :: rest ->
                    bind_prim cx sp C.PEq
                      [ B.var sp tagv; B.int sp wtag ]
                      (fresh cx "ism") (fun is_m ->
                        B.if_ sp (B.var sp is_m)
                          (take_fields cx sp fields fcount false
                             (fun taken ->
                               bind_decoded_fields cx sp taken
                                 (List.map
                                    (fun (n, t) -> (n, t))
                                    arm.IR.binders)
                                 arm.IR.binders env (fun env' ->
                                   lower cx env' arm.IR.arm_body k)))
                          (go_specs rest))
              in
              go_specs specs
          | IR.TOption { some_tag = stag; none_tag = ntag; elem = ety; _ } ->
              let arm_some =
                match
                  List.find_opt
                    (fun (a : IR.match_arm) -> a.IR.arm_tag = stag)
                    arms
                with
                | Some a -> a
                | None -> fail_l sp "CIR-E-LOWER" "option Some arm drift"
              in
              let arm_none =
                match
                  List.find_opt
                    (fun (a : IR.match_arm) -> a.IR.arm_tag = ntag)
                    arms
                with
                | Some a -> a
                | None -> fail_l sp "CIR-E-LOWER" "option None arm drift"
              in
              bind_prim cx sp C.PEq
                [ B.var sp tagv; B.int sp stag ]
                (fresh cx "issome") (fun is_some ->
                  B.if_ sp (B.var sp is_some)
                    (take_fields cx sp fields 1 false (fun taken ->
                         let some_binder =
                           match arm_some.IR.binders with
                           | [ b ] -> b
                           | _ ->
                               fail_l sp "CIR-E-LOWER"
                                 "option Some binder drift"
                         in
                         bind_decoded_fields cx sp taken
                           [ ("some_elem", ety) ]
                           [ some_binder ] env (fun env' ->
                             lower cx env' arm_some.IR.arm_body k)))
                    (bind_prim cx sp C.PEq
                       [ B.var sp tagv; B.int sp ntag ]
                       (fresh cx "isnone") (fun is_none ->
                         B.if_ sp (B.var sp is_none)
                           (take_fields cx sp fields 0 true (fun _ ->
                                lower cx env arm_none.IR.arm_body k))
                           (cerr cx sp "cir: bad option tag"))))
          | _ -> fail_l sp "CIR-E-LOWER" "match drift after validate")))

(* ------------------------------------------------------------------ *)
(* Expression lowering: single-pass tail-recursive folds.              *)
(* ------------------------------------------------------------------ *)

(** How a collection's list cells become the element variable. *)
type elem_shape =
  | Cell  (** the raw [Data] cell is the element *)
  | Bytes_cell  (** [TxSignatories]: [unBData] *)
  | Pair_cell  (** map pair → [List [key; value]] [Data] tuple *)
  | Decoded of IR.ty  (** [UserList (TList t)]: fail-closed [decode_as t] *)

let elem_shape cx env coll =
  match coll with
  | IR.TxSignatories -> Bytes_cell
  | IR.TxWithdrawals | IR.TxVotes -> Pair_cell
  | IR.UserList e -> (
      match tyof cx env e with
      | IR.TMap _ -> Pair_cell
      | IR.TList IR.TOpaqueData | IR.TOpaqueData -> Cell
      | IR.TList t -> Decoded t
      | _ -> fail_l (IR.span_of_expr e) "CIR-E-LOWER" "UserList element drift")
  | _ -> Cell

(** Materialize a collection to a [List Data] (or pair-list) variable, then
    continue. [next] receives the bound list variable name. *)
let with_fold_list (lower : lower_fn) (ltv : ltv_fn) cx env sp coll next =
  ignore lower;
  let unmap mapv =
    expect_kind cx sp (B.var sp mapv) 1 "cir: expected map field" (fun () ->
        bind_prim cx sp C.PUnMapData [ B.var sp mapv ] (fresh cx "pairs")
          (fun pairs -> next pairs))
  in
  match coll with
  | IR.TxInputs -> next "cir_inputs"
  | IR.TxRefInputs -> next "cir_refinputs"
  | IR.TxOutputs -> next "cir_outputs"
  | IR.TxSignatories -> next "cir_signatories"
  | IR.TxCerts -> next "cir_certs"
  | IR.TxProposals -> next "cir_proposals"
  | IR.TxMintFlattened -> next "cir_mint_flat"
  | IR.TxWithdrawals -> unmap "cir_tx_6"
  | IR.TxVotes -> unmap "cir_tx_12"
  | IR.UserList e ->
      let is_map = (match tyof cx env e with IR.TMap _ -> true | _ -> false) in
      ltv cx env e (fun dv ->
          if is_map then unmap dv
          else
            expect_kind cx sp (B.var sp dv) 2 "cir: UserList is not a list"
              (fun () ->
                bind_prim cx sp C.PUnListData [ B.var sp dv ]
                  (fresh cx "xs") (fun xs -> next xs)))

(** Bind the loop head cell [hdv] as the element variable [evv]. *)
let bind_fold_elem cx sp shape hdv evv next =
  match shape with
  | Cell -> B.let_ sp evv (B.var sp hdv) (next ())
  | Bytes_cell ->
      bind_prim cx sp C.PUnBData [ B.var sp hdv ] evv (fun _ -> next ())
  | Pair_cell ->
      bind_prim cx sp C.PFstPair [ B.var sp hdv ] (fresh cx "pk") (fun pk ->
          bind_prim cx sp C.PSndPair [ B.var sp hdv ] (fresh cx "pv")
            (fun pv ->
              let kl = fresh cx "kl" in
              let l = fresh cx "l" in
              B.letcont sp kl [ l ]
                (bind_prim cx sp C.PListData [ B.var sp l ] evv (fun _ ->
                     next ()))
                (list_of_terms cx sp [ B.var sp pk; B.var sp pv ] kl)))
  | Decoded t ->
      let kd = fresh cx "kd" in
      let dv = fresh cx "dv" in
      B.letcont sp kd [ dv ]
        (B.let_ sp evv (B.var sp dv) (next ()))
        (decode_as cx sp t hdv kd)

let fold_elem_ty cx env coll =
  match coll with
  | IR.UserList e -> (
      match tyof cx env e with
      | IR.TList t -> t
      | IR.TMap { key; value } -> IR.TTuple [ key; value ]
      | IR.TOpaqueData -> IR.TOpaqueData
      | _ -> fail_l (IR.span_of_expr e) "CIR-E-LOWER" "UserList element drift")
  | c -> IR.collection_elem_ty c

let lower_fold (lower : lower_fn) (ltv : ltv_fn) cx env sp
    (s : IR.fold_spec) k =
  let elem_ty = fold_elem_ty cx env s.IR.fold_coll in
  let shape = elem_shape cx env s.IR.fold_coll in
  with_fold_list lower ltv cx env sp s.IR.fold_coll (fun xs_list ->
      let self = fresh cx "self" in
      let xsv = fresh cx "lxs" in
      let accv = fresh cx "lacc" in
      let iv = fresh cx "li" in
      let evv = fresh cx "elem" in
      let env' =
        (s.IR.fold_acc, (s.IR.fold_acc_ty, accv))
        :: (s.IR.fold_elem, (elem_ty, evv))
        :: (s.IR.fold_index, (IR.TInt, iv))
        :: env
      in
      let rec_step tl_term acc_term =
        bind_prim cx sp C.PAdd [ B.var sp iv; B.int sp 1 ] (fresh cx "i2")
          (fun i2 ->
            C.TApp
              ( C.TVar self,
                [ B.var sp tl_term; acc_term; B.var sp i2 ] ))
      in
      let walk =
        bind_prim cx sp C.PNullList [ B.var sp xsv ] (fresh cx "isnil")
          (fun isnil ->
            B.if_ sp (B.var sp isnil)
              (B.cont_app sp k [ B.var sp accv ])
              (bind_prim cx sp C.PHeadList [ B.var sp xsv ] (fresh cx "hd")
                 (fun hdv ->
                   bind_prim cx sp C.PTailList [ B.var sp xsv ]
                     (fresh cx "tl") (fun tlv ->
                       bind_fold_elem cx sp shape hdv evv
                         (fun () ->
                           match s.IR.fold_pred with
                           | None ->
                               let kacc = fresh cx "kacc" in
                               let acc2 = fresh cx "acc2" in
                               B.letcont sp kacc [ acc2 ]
                                 (rec_step tlv (B.var sp acc2))
                                 (lower cx env' s.IR.fold_body kacc)
                           | Some p ->
                               let kf = fresh cx "kf" in
                               let flt = fresh cx "flt" in
                               B.letcont sp kf [ flt ]
                                 (B.if_ sp (B.var sp flt)
                                    (let kacc = fresh cx "kacc" in
                                     let acc2 = fresh cx "acc2" in
                                     B.letcont sp kacc [ acc2 ]
                                       (rec_step tlv (B.var sp acc2))
                                       (lower cx env' s.IR.fold_body kacc))
                                    (rec_step tlv (B.var sp accv)))
                                 (lower cx env' p kf))))))
      in
      let loop_fn = fix_app self [ xsv; accv; iv ] walk in
      let loopv = fresh cx "loop" in
      ltv cx env s.IR.fold_acc_init (fun a0 ->
          B.let_ sp loopv loop_fn
            (C.TApp
               ( C.TVar loopv,
                 [
                   B.var sp xs_list;
                   B.var sp a0;
                   B.int sp 0;
                 ] ))))

let lower_find_unique (lower : lower_fn) (ltv : ltv_fn) cx env sp
    (s : IR.find_spec) k =
  let elem_ty = fold_elem_ty cx env s.IR.find_coll in
  let shape = elem_shape cx env s.IR.find_coll in
  with_fold_list lower ltv cx env sp s.IR.find_coll (fun xs_list ->
      let self = fresh cx "self" in
      let xsv = fresh cx "lxs" in
      let cntv = fresh cx "cnt" in
      let fev = fresh cx "felem" in
      let fiv = fresh cx "fidx" in
      let iv = fresh cx "li" in
      let evv = fresh cx "elem" in
      let env_pred =
        (s.IR.find_elem, (elem_ty, evv))
        :: (s.IR.find_index, (IR.TInt, iv))
        :: env
      in
      let env_body =
        (s.IR.find_elem, (elem_ty, fev))
        :: (s.IR.find_index, (IR.TInt, fiv))
        :: env
      in
      let rec_step tl_term cnt_term fe_term fi_term =
        bind_prim cx sp C.PAdd [ B.var sp iv; B.int sp 1 ] (fresh cx "i2")
          (fun i2 ->
            C.TApp
              ( C.TVar self,
                [
                  B.var sp tl_term;
                  cnt_term;
                  fe_term;
                  fi_term;
                  B.var sp i2;
                ] ))
      in
      let walk =
        bind_prim cx sp C.PNullList [ B.var sp xsv ] (fresh cx "isnil")
          (fun isnil ->
            B.if_ sp (B.var sp isnil)
              (bind_prim cx sp C.PEq [ B.var sp cntv; B.int sp 1 ]
                 (fresh cx "one") (fun one ->
                   B.if_ sp (B.var sp one)
                     (lower cx env_body s.IR.find_body k)
                     (bind_prim cx sp C.PEq
                        [ B.var sp cntv; B.int sp 0 ]
                        (fresh cx "zero") (fun zero ->
                          B.if_ sp (B.var sp zero)
                            (cerr cx sp "cir: findUnique: no match")
                            (cerr cx sp "cir: findUnique: not unique")))))
              (bind_prim cx sp C.PHeadList [ B.var sp xsv ] (fresh cx "hd")
                 (fun hdv ->
                   bind_prim cx sp C.PTailList [ B.var sp xsv ]
                     (fresh cx "tl") (fun tlv ->
                       bind_fold_elem cx sp shape hdv evv
                         (fun () ->
                           let kf = fresh cx "kf" in
                           let flt = fresh cx "flt" in
                           B.letcont sp kf [ flt ]
                             (B.if_ sp (B.var sp flt)
                                (bind_prim cx sp C.PAdd
                                   [ B.var sp cntv; B.int sp 1 ]
                                   (fresh cx "cnt2") (fun cnt2 ->
                                     rec_step tlv (B.var sp cnt2)
                                       (B.var sp evv) (B.var sp iv)))
                                (rec_step tlv (B.var sp cntv)
                                   (B.var sp fev) (B.var sp fiv)))
                             (lower cx env_pred s.IR.find_pred kf))))))
      in
      let loop_fn = fix_app self [ xsv; cntv; fev; fiv; iv ] walk in
      let loopv = fresh cx "loop" in
      let kd0 = fresh cx "kd0" in
      let d0 = fresh cx "d0" in
      B.letcont sp kd0 [ d0 ]
        (B.let_ sp loopv loop_fn
           (C.TApp
              ( C.TVar loopv,
                [
                  B.var sp xs_list;
                  B.int sp 0;
                  B.var sp d0;
                  B.int sp 0;
                  B.int sp 0;
                ] )))
        (constr_data cx sp 0 [] kd0))

(* ------------------------------------------------------------------ *)
(* Expression lowering: time fences and ledger projections.            *)
(* ------------------------------------------------------------------ *)

(** Single-pass association lookup over an unMapData pair list.
    [found_k] receives the value Data variable; [absent] runs on miss. *)
let lookup_map cx sp pairs_var key_term found_k absent =
  let self = fresh cx "self" in
  let xsv = fresh cx "lxs" in
  let walk =
    bind_prim cx sp C.PNullList [ B.var sp xsv ] (fresh cx "isnil")
      (fun isnil ->
        B.if_ sp (B.var sp isnil) (absent ())
          (bind_prim cx sp C.PHeadList [ B.var sp xsv ] (fresh cx "hd")
             (fun hdv ->
               bind_prim cx sp C.PTailList [ B.var sp xsv ] (fresh cx "tl")
                 (fun tlv ->
                   bind_prim cx sp C.PFstPair [ B.var sp hdv ]
                     (fresh cx "ky") (fun ky ->
                       bind_prim cx sp C.PEqualsData
                         [ B.var sp ky; key_term ]
                         (fresh cx "eq") (fun eq ->
                           B.if_ sp (B.var sp eq)
                             (bind_prim cx sp C.PSndPair [ B.var sp hdv ]
                                (fresh cx "vl") (fun vl -> found_k vl))
                             (C.TApp
                                ( C.TVar self,
                                  [ B.var sp tlv ] ))))))))
  in
  let loop_fn = fix_app self [ xsv ] walk in
  let loopv = fresh cx "loop" in
  B.let_ sp loopv loop_fn (C.TApp (C.TVar loopv, [ B.var sp pairs_var ]))

(** Build a [BData] constant for a map key, then continue with its term. *)
let with_bdata_const cx sp bytes next =
  bind_prim cx sp C.PBData
    [ B.value sp (C.VByteString bytes) ]
    (fresh cx "kbd") (fun kbd -> next (B.var sp kbd))

(** Quantity of [(policy, token)] in a Value Map Data; missing = 0.
    [pol_d]/[tok_d] are [BData] key terms; the quantity (an integer var or
    the constant 0) goes to join [jk], used on all three paths. *)
let with_asset_qty cx sp value_var pol_d tok_d jk =
  expect_kind cx sp (B.var sp value_var) 1 "cir: bad Value"
    (fun () ->
      bind_prim cx sp C.PUnMapData [ B.var sp value_var ] (fresh cx "ps")
        (fun ps ->
          lookup_map cx sp ps pol_d
            (fun inner ->
              expect_kind cx sp (B.var sp inner) 1 "cir: bad Value inner"
                (fun () ->
                  bind_prim cx sp C.PUnMapData [ B.var sp inner ]
                    (fresh cx "qs") (fun qs ->
                      lookup_map cx sp qs tok_d
                        (fun qty ->
                          bind_prim cx sp C.PUnIData [ B.var sp qty ]
                            (fresh cx "q") (fun q ->
                              B.cont_app sp jk [ B.var sp q ]))
                        (fun () -> B.cont_app sp jk [ B.int sp 0 ]))))
            (fun () -> B.cont_app sp jk [ B.int sp 0 ])))

(** [EMapLookup]: first-match lookup in a user [TMap]. The key is encoded
    to [Data] and compared with [equalsData]; the result is the
    [TOption {some_tag = 0; none_tag = 1}] [Data] value ([Constr 0 [v]] on
    a hit, [Constr 1 []] on a miss). *)
let lower_map_lookup (lower : lower_fn) (ltv : ltv_fn) cx env sp m key k =
  ignore lower;
  let kt =
    match tyof cx env m with
    | IR.TMap { key = kt; _ } -> kt
    | _ -> fail_l sp "CIR-E-LOWER" "EMapLookup needs a TMap"
  in
  ltv cx env m (fun mv ->
      ltv cx env key (fun keyv ->
          let kd = fresh cx "kd" in
          let kdv = fresh cx "kdv" in
          B.letcont sp kd [ kdv ]
            (expect_kind cx sp (B.var sp mv) 1 "cir: expected map Data"
               (fun () ->
                 bind_prim cx sp C.PUnMapData [ B.var sp mv ]
                   (fresh cx "pairs") (fun pairs ->
                     join cx sp k (fun jk ->
                         lookup_map cx sp pairs (B.var sp kdv)
                           (fun vl ->
                             constr_data cx sp 0 [ B.var sp vl ] jk)
                           (fun () -> constr_data cx sp 1 [] jk)))))
            (encode_as cx sp kt keyv kd)))

(** Plutus V3 [Address = Constr 0 [Credential; Maybe StakingCredential]] and
    [Credential = PubKey (Constr 0 [hash]) | Script (Constr 1 [hash])].
    Split [addr] down to the credential hash [Data] (credential constructor
    [cred_tag]; both shapes strict) and continue with its variable. The
    staking part is checked for presence only. *)
let with_credential_hash cx sp addr cred_tag err_msg next =
  split_constr cx sp (B.var sp addr) 0 "cir: bad Address" (fun afields ->
      take_fields cx sp afields 2 true (fun taken ->
          match taken with
          | [ cred; _stake ] ->
              split_constr cx sp (B.var sp cred) cred_tag err_msg
                (fun cfields ->
                  take_fields cx sp cfields 1 true (fun ctaken ->
                      match ctaken with
                      | [ h ] -> next h
                      | _ -> fail_l sp "CIR-E-LOWER" "credential drift"))
          | _ -> fail_l sp "CIR-E-LOWER" "address drift"))

(** [OutPaysPkh]/[OutPaysScript]: total credential test. A credential of
    the other kind is [false]; a malformed address fails closed. *)
let lower_pays cx sp addr want who k =
  join cx sp k (fun jk ->
      split_constr cx sp (B.var sp addr) 0 "cir: bad Address" (fun afields ->
          take_fields cx sp afields 2 true (fun at ->
              match at with
              | [ cred; _stake ] ->
                  with_constr_parts cx sp (B.var sp cred) (fun ctag cfields ->
                      bind_prim cx sp C.PEq
                        [ B.var sp ctag; B.int sp want ]
                        (fresh cx "kindok") (fun kind_ok ->
                          B.if_ sp (B.var sp kind_ok)
                            (take_fields cx sp cfields 1 true (fun ct ->
                                 match ct with
                                 | [ h ] ->
                                     let kh = fresh cx "kh" in
                                     let hb = fresh cx "hb" in
                                     B.letcont sp kh [ hb ]
                                       (bind_prim cx sp C.PEqualsByteString
                                          [ B.var sp hb; B.var sp who ]
                                          (fresh cx "heq") (fun heq ->
                                            B.cont_app sp jk [ B.var sp heq ]))
                                       (decode_as cx sp IR.TBytes h kh)
                                 | _ ->
                                     fail_l sp "CIR-E-LOWER"
                                       "credential drift"))
                            (B.cont_app sp jk [ B.bool sp false ])))
              | _ -> fail_l sp "CIR-E-LOWER" "address drift")))

(** Core [TxOut] projection over an already-bound [TxOut] Data variable
    [txv] (see [lower_txout_proj]); reused by [ETxInProj (InTxOut _)]. *)
let lower_txout_proj_var (lower : lower_fn) (ltv : ltv_fn) cx env sp proj
    txv k =
  ignore lower;
  split_constr cx sp (B.var sp txv) 0 "cir: bad TxOut" (fun fields ->
      take_fields cx sp fields 4 true (fun taken ->
          match taken with
          | [ addr; value; datum; _refscript ] -> (
              match proj with
              | IR.OutPaymentPkh ->
                  with_credential_hash cx sp addr 0 "cir: not a key address"
                    (fun pkh -> decode_as cx sp IR.TBytes pkh k)
              | IR.OutScriptHash ->
                  with_credential_hash cx sp addr 1
                    "cir: not a script address" (fun h ->
                      decode_as cx sp IR.THash28 h k)
              | IR.OutPaysPkh who ->
                  ltv cx env who (fun wv -> lower_pays cx sp addr 0 wv k)
              | IR.OutPaysScript who ->
                  ltv cx env who (fun wv -> lower_pays cx sp addr 1 wv k)
              | IR.OutAddressData -> B.cont_app sp k [ B.var sp addr ]
              | IR.OutLovelace ->
                  with_bdata_const cx sp Bytes.empty (fun ada ->
                      join cx sp k (fun jk ->
                          with_asset_qty cx sp value ada ada jk))
              | IR.OutAsset { policy; token } ->
                  ltv cx env policy (fun pv ->
                      ltv cx env token (fun tv ->
                          bind_prim cx sp C.PBData [ B.var sp pv ]
                            (fresh cx "pkd") (fun pkd ->
                              bind_prim cx sp C.PBData [ B.var sp tv ]
                                (fresh cx "tkd") (fun tkd ->
                                  join cx sp k (fun jk ->
                                      with_asset_qty cx sp value
                                        (B.var sp pkd) (B.var sp tkd)
                                        jk)))))
              | IR.OutInlineDatum ->
                  split_constr cx sp (B.var sp datum) 2 "cir: no inline datum"
                    (fun dfields ->
                      take_fields cx sp dfields 1 true (fun taken2 ->
                          match taken2 with
                          | [ d ] -> B.cont_app sp k [ B.var sp d ]
                          | _ -> fail_l sp "CIR-E-LOWER" "datum drift"))
              | IR.OutDatumHash ->
                  split_constr cx sp (B.var sp datum) 1
                    "cir: no datum hash" (fun hfields ->
                      take_fields cx sp hfields 1 true (fun taken2 ->
                          match taken2 with
                          | [ h ] -> decode_as cx sp IR.THash32 h k
                          | _ -> fail_l sp "CIR-E-LOWER" "datum hash drift"))
              | IR.OutValueData -> B.cont_app sp k [ B.var sp value ]
              | IR.OutHasInlineDatum ->
                  with_constr_parts cx sp (B.var sp datum)
                    (fun dtag _dfields ->
                      bind_prim cx sp C.PEq
                        [ B.var sp dtag; B.int sp 2 ]
                        (fresh cx "isinline") (fun is_inline ->
                          B.cont_app sp k [ B.var sp is_inline ])))
          | _ -> fail_l sp "CIR-E-LOWER" "TxOut shape drift"))

let lower_txout_proj (lower : lower_fn) (ltv : ltv_fn) cx env sp proj txout
    k =
  ltv cx env txout (fun txv ->
      lower_txout_proj_var lower ltv cx env sp proj txv k)

(** [ETxInProj]: split a [TxInInfo] ([Constr 0 [outRef; resolved]]) and
    project the out-ref, its fields, the resolved output, or a [TxOut]
    convenience over the resolved output. *)
let lower_txin_proj (lower : lower_fn) (ltv : ltv_fn) cx env sp proj txin
    k =
  ltv cx env txin (fun tiv ->
      split_constr cx sp (B.var sp tiv) 0 "cir: bad TxInInfo"
        (fun ifields ->
          take_fields cx sp ifields 2 true (fun taken ->
              match taken with
              | [ refv; outv ] -> (
                  match proj with
                  | IR.InOutRef -> B.cont_app sp k [ B.var sp refv ]
                  | IR.InOutRefTxId ->
                      split_constr cx sp (B.var sp refv) 0
                        "cir: bad TxOutRef" (fun rfields ->
                          take_fields cx sp rfields 2 true (fun rtaken ->
                              match rtaken with
                              | [ txid; _ ] ->
                                  decode_as cx sp IR.THash32 txid k
                              | _ ->
                                  fail_l sp "CIR-E-LOWER" "TxOutRef drift"))
                  | IR.InOutRefIdx ->
                      split_constr cx sp (B.var sp refv) 0
                        "cir: bad TxOutRef" (fun rfields ->
                          take_fields cx sp rfields 2 true (fun rtaken ->
                              match rtaken with
                              | [ _; idx ] ->
                                  expect_kind cx sp (B.var sp idx) 3
                                    "cir: bad TxOutRef index" (fun () ->
                                      bind_prim cx sp C.PUnIData
                                        [ B.var sp idx ] (fresh cx "n")
                                        (fun n ->
                                          B.cont_app sp k [ B.var sp n ]))
                              | _ ->
                                  fail_l sp "CIR-E-LOWER" "TxOutRef drift"))
                  | IR.InOutput -> B.cont_app sp k [ B.var sp outv ]
                  | IR.InTxOut q ->
                      lower_txout_proj_var lower ltv cx env sp q outv k)
              | _ -> fail_l sp "CIR-E-LOWER" "TxInInfo shape drift")))

(** [EScriptInfoArg]: fail-closed purpose-payload projection. [SICert]
    ([TxCert]) and [SIProposal] ([ProposalProcedure]) read field 1;
    [SIVoter] ([Voter]) and [SIRewardCred] (staking [Credential]) read
    field 0; [SICertIndex]/[SIProposalIndex] read the integer field 0. *)
let lower_scriptinfo_arg cx sp arg k =
  let tag, arity, field, what, as_int =
    match arg with
    | IR.SICert ->
        (SC.script_info_tag SC.Certifying, 2, 1, "cir: not certifying", false)
    | IR.SIProposal ->
        (SC.script_info_tag SC.Proposing, 2, 1, "cir: not proposing", false)
    | IR.SIVoter ->
        (SC.script_info_tag SC.Voting, 1, 0, "cir: not voting", false)
    | IR.SIRewardCred ->
        (SC.script_info_tag SC.Rewarding, 1, 0, "cir: not rewarding", false)
    | IR.SICertIndex ->
        (SC.script_info_tag SC.Certifying, 2, 0, "cir: not certifying", true)
    | IR.SIProposalIndex ->
        (SC.script_info_tag SC.Proposing, 2, 0, "cir: not proposing", true)
  in
  split_constr cx sp (B.var sp "cir_scriptinfo") tag what (fun sifields ->
      check_arity cx sp sifields arity true "cir: bad purpose payload"
        (fun () ->
          nth_field cx sp sifields field (fun fv ->
              if as_int then
                expect_kind cx sp (B.var sp fv) 3 "cir: bad purpose index"
                  (fun () ->
                    bind_prim cx sp C.PUnIData [ B.var sp fv ]
                      (fresh cx "n") (fun n ->
                        B.cont_app sp k [ B.var sp n ]))
              else B.cont_app sp k [ B.var sp fv ])))

(** [ETxFee]: the [TxInfo] fee (integer [Data] at field 3). *)
let lower_tx_fee cx sp k =
  expect_kind cx sp (B.var sp "cir_tx_3") 3 "cir: bad fee" (fun () ->
      bind_prim cx sp C.PUnIData [ B.var sp "cir_tx_3" ] (fresh cx "fee")
        (fun fee -> B.cont_app sp k [ B.var sp fee ]))

(** [ETxId]: the [TxInfo] transaction id (32-byte [Data] at field 11). *)
let lower_tx_id cx sp k = decode_as cx sp IR.THash32 "cir_tx_11" k

(** [EWithdrawOf]: lovelace withdrawn for a staking credential ([Data]),
    or 0 when the credential is absent from [TxInfo] field 6. *)
let lower_withdraw_of (lower : lower_fn) (ltv : ltv_fn) cx env sp cred k =
  ignore lower;
  ltv cx env cred (fun cv ->
      expect_kind cx sp (B.var sp "cir_tx_6") 1 "cir: bad withdrawals"
        (fun () ->
          bind_prim cx sp C.PUnMapData [ B.var sp "cir_tx_6" ]
            (fresh cx "pairs") (fun pairs ->
              join cx sp k (fun jk ->
                  lookup_map cx sp pairs (B.var sp cv)
                    (fun vl ->
                      bind_prim cx sp C.PUnIData [ B.var sp vl ]
                        (fresh cx "q") (fun q ->
                          B.cont_app sp jk [ B.var sp q ]))
                    (fun () -> B.cont_app sp jk [ B.int sp 0 ])))))

(** [ETxDatumLookup]: first-match lookup of a datum-hash key (wrapped
    to [BData]) in [TxInfo] field 10 ([datums]). The result is the
    [TOption {some_tag = 0; none_tag = 1}] [Data] value. *)
let lower_tx_datum_lookup (lower : lower_fn) (ltv : ltv_fn) cx env sp h k =
  ignore lower;
  ltv cx env h (fun hv ->
      bind_prim cx sp C.PBData [ B.var sp hv ] (fresh cx "kbd")
        (fun kbd ->
          expect_kind cx sp (B.var sp "cir_tx_10") 1 "cir: bad datums"
            (fun () ->
              bind_prim cx sp C.PUnMapData [ B.var sp "cir_tx_10" ]
                (fresh cx "pairs") (fun pairs ->
                  join cx sp k (fun jk ->
                      lookup_map cx sp pairs (B.var sp kbd)
                        (fun vl -> constr_data cx sp 0 [ B.var sp vl ] jk)
                        (fun () -> constr_data cx sp 1 [] jk))))))

(** [ETxRedeemerLookup]: first-match lookup of a script-purpose [Data]
    value in [TxInfo] field 9 ([redeemers]), same option shape. *)
let lower_tx_redeemer_lookup (lower : lower_fn) (ltv : ltv_fn) cx env sp p k
    =
  ignore lower;
  ltv cx env p (fun pv ->
      expect_kind cx sp (B.var sp "cir_tx_9") 1 "cir: bad redeemers"
        (fun () ->
          bind_prim cx sp C.PUnMapData [ B.var sp "cir_tx_9" ]
            (fresh cx "pairs") (fun pairs ->
              join cx sp k (fun jk ->
                  lookup_map cx sp pairs (B.var sp pv)
                    (fun vl -> constr_data cx sp 0 [ B.var sp vl ] jk)
                    (fun () -> constr_data cx sp 1 [] jk)))))

(** [EMapKeys]: the keys of a [TMap] as a [TList], reverse map order
    (see the [EMapKeys] contract). *)
let lower_map_keys (lower : lower_fn) (ltv : ltv_fn) cx env sp m k =
  ignore lower;
  ltv cx env m (fun mv ->
      expect_kind cx sp (B.var sp mv) 1 "cir: EMapKeys needs a map"
        (fun () ->
          bind_prim cx sp C.PUnMapData [ B.var sp mv ] (fresh cx "pairs")
            (fun pairs ->
              walk_pairs_cons cx sp pairs (fun pk _pv next -> next pk) k)))

(** [EMapEntries]: the entries of a [TMap] as [TList (TTuple [k; v])],
    same reverse order — the same pair-list encoding [UnMapData]
    produces (the typechecker, not the bytes, distinguishes them). *)
let lower_map_entries (lower : lower_fn) (ltv : ltv_fn) cx env sp m k =
  lower_unmap_data lower ltv cx env sp m k

(** [EMintQty]: quantity minted for a [(policy, token)] pair (both
    bytes-like), or 0 when absent from [TxInfo] field 4. *)
let lower_mint_qty (lower : lower_fn) (ltv : ltv_fn) cx env sp pol tok k =
  ignore lower;
  ltv cx env pol (fun pv ->
      ltv cx env tok (fun tv ->
          bind_prim cx sp C.PBData [ B.var sp pv ] (fresh cx "pkd")
            (fun pkd ->
              bind_prim cx sp C.PBData [ B.var sp tv ] (fresh cx "tkd")
                (fun tkd ->
                  join cx sp k (fun jk ->
                      with_asset_qty cx sp "cir_tx_4" (B.var sp pkd)
                        (B.var sp tkd) jk)))))

(** [EForRange]: bounded index loop. The range width ([hi - lo],
    clamped at 0 for an empty range) must fit in the static
    [for_bound] (fail closed otherwise), so the loop is statically
    terminating. Lowers to ONE shared recursive step combinator applied
    once — the body is emitted once, never duplicated per iteration —
    with accurate source spans throughout. *)
let lower_for_range (lower : lower_fn) (ltv : ltv_fn) cx env sp
    (s : IR.for_range_spec) k =
  ltv cx env s.IR.for_lo (fun lov ->
      ltv cx env s.IR.for_hi (fun hiv ->
          ltv cx env s.IR.for_acc_init (fun a0 ->
              let raw = fresh cx "raw" in
              let isneg = fresh cx "isneg" in
              let okw = fresh cx "okw" in
              let within = fresh cx "within" in
              B.letcont sp okw [ within ]
                (bind_prim cx sp C.PLte
                   [ B.var sp within; B.int sp s.IR.for_bound ]
                   (fresh cx "fits") (fun fits ->
                     B.if_ sp (B.var sp fits)
                       (let self = fresh cx "self" in
                        let iv = fresh cx "i" in
                        let accv = fresh cx "acc" in
                        let ivv = fresh cx "idx" in
                        let accvv = fresh cx "accv" in
                        let env' =
                          (s.IR.for_acc, (s.IR.for_acc_ty, accvv))
                          :: (s.IR.for_index, (IR.TInt, ivv))
                          :: env
                        in
                        let walk =
                          bind_prim cx sp C.PLte
                            [ B.var sp hiv; B.var sp iv ]
                            (fresh cx "done") (fun done_ ->
                              B.if_ sp (B.var sp done_)
                                (B.cont_app sp k [ B.var sp accv ])
                                (B.let_ sp ivv (B.var sp iv)
                                   (B.let_ sp accvv (B.var sp accv)
                                      (let kacc = fresh cx "kacc" in
                                       let acc2 = fresh cx "acc2" in
                                       B.letcont sp kacc [ acc2 ]
                                         (bind_prim cx sp C.PAdd
                                            [ B.var sp iv; B.int sp 1 ]
                                            (fresh cx "i2") (fun i2 ->
                                              C.TApp
                                                ( C.TVar self,
                                                  [
                                                    B.var sp i2;
                                                    B.var sp acc2;
                                                  ] )))
                                         (lower cx env' s.IR.for_body kacc)))))
                        in
                        let loop_fn = fix_app self [ iv; accv ] walk in
                        let loopv = fresh cx "loop" in
                        B.let_ sp loopv loop_fn
                          (C.TApp
                             ( C.TVar loopv,
                               [ B.var sp lov; B.var sp a0 ] )))
                       (cerr cx sp "cir: for-range exceeds static bound")))
                (bind_prim cx sp C.PSub
                   [ B.var sp hiv; B.var sp lov ]
                   raw (fun _ ->
                     bind_prim cx sp C.PLt
                       [ B.var sp raw; B.int sp 0 ]
                       isneg (fun _ ->
                         B.if_ sp (B.var sp isneg)
                           (B.cont_app sp okw [ B.int sp 0 ])
                           (B.cont_app sp okw [ B.var sp raw ])))))))

(** [EMapFold]: fold directly over the entries of a [TMap] value. The
    map is expected to be map [Data]; each pair cell splits into key
    and value [Data], decoded fail-closed as the map's key/value
    types. One shared recursive combinator (no per-entry
    duplication). *)
let lower_map_fold (lower : lower_fn) (ltv : ltv_fn) cx env sp
    (s : IR.map_fold_spec) k =
  let kt, vt =
    match tyof cx env s.IR.map_fold_map with
    | IR.TMap { key = kt; value = vt } -> (kt, vt)
    | _ -> fail_l sp "CIR-E-LOWER" "EMapFold needs a TMap"
  in
  ltv cx env s.IR.map_fold_map (fun mv ->
      expect_kind cx sp (B.var sp mv) 1 "cir: EMapFold needs a map"
        (fun () ->
          bind_prim cx sp C.PUnMapData [ B.var sp mv ] (fresh cx "pairs")
            (fun pairs ->
              ltv cx env s.IR.map_fold_acc_init (fun a0 ->
                  let self = fresh cx "self" in
                  let xsv = fresh cx "lxs" in
                  let accv = fresh cx "lacc" in
                  let kvv = fresh cx "key" in
                  let vvv = fresh cx "val" in
                  let accvv = fresh cx "accv" in
                  let env' =
                    (s.IR.map_fold_acc, (s.IR.map_fold_acc_ty, accvv))
                    :: (s.IR.map_fold_key, (kt, kvv))
                    :: (s.IR.map_fold_value, (vt, vvv))
                    :: env
                  in
                  let rec_step tl_term acc_term =
                    C.TApp
                      ( C.TVar self,
                        [ B.var sp tl_term; acc_term ] )
                  in
                  let walk =
                    bind_prim cx sp C.PNullList [ B.var sp xsv ]
                      (fresh cx "isnil") (fun isnil ->
                        B.if_ sp (B.var sp isnil)
                          (B.cont_app sp k [ B.var sp accv ])
                          (bind_prim cx sp C.PHeadList [ B.var sp xsv ]
                             (fresh cx "hd") (fun hdv ->
                               bind_prim cx sp C.PTailList [ B.var sp xsv ]
                                 (fresh cx "tl") (fun tlv ->
                                   bind_prim cx sp C.PFstPair
                                     [ B.var sp hdv ]
                                     (fresh cx "ky") (fun ky ->
                                       bind_prim cx sp C.PSndPair
                                         [ B.var sp hdv ]
                                         (fresh cx "vl") (fun vl ->
                                           let kk = fresh cx "kk" in
                                           let kd = fresh cx "kd" in
                                           B.letcont sp kk [ kvv ]
                                             (B.letcont sp kd [ vvv ]
                                                (B.let_ sp accvv
                                                   (B.var sp accv)
                                                   (let kacc =
                                                      fresh cx "kacc"
                                                    in
                                                    let acc2 =
                                                      fresh cx "acc2"
                                                    in
                                                    B.letcont sp kacc
                                                      [ acc2 ]
                                                      (rec_step tlv
                                                         (B.var sp acc2))
                                                      (lower cx env'
                                                         s.IR
                                                          .map_fold_body
                                                         kacc)))
                                                (decode_as cx sp vt vl kd))
                                             (decode_as cx sp kt ky kk)))))))
                  in
                  let loop_fn = fix_app self [ xsv; accv ] walk in
                  let loopv = fresh cx "loop" in
                  B.let_ sp loopv loop_fn
                    (C.TApp
                       ( C.TVar loopv,
                         [ B.var sp pairs; B.var sp a0 ] ))))))

(** [EValueQty]: quantity of [(policy, token)] in an arbitrary [Value]
    map (missing = 0). Shares [with_asset_qty] with [EMintQty]. *)
let lower_value_qty (lower : lower_fn) (ltv : ltv_fn) cx env sp v pol tok k
    =
  ignore lower;
  ltv cx env v (fun vv ->
      ltv cx env pol (fun pv ->
          ltv cx env tok (fun tv ->
              bind_prim cx sp C.PBData [ B.var sp pv ] (fresh cx "pkd")
                (fun pkd ->
                  bind_prim cx sp C.PBData [ B.var sp tv ] (fresh cx "tkd")
                    (fun tkd ->
                      join cx sp k (fun jk ->
                          with_asset_qty cx sp vv (B.var sp pkd)
                            (B.var sp tkd) jk))))))

(** [EValueLovelace]: lovelace in an arbitrary [Value] map
    (missing = 0). *)
let lower_value_lovelace (lower : lower_fn) (ltv : ltv_fn) cx env sp v k =
  ignore lower;
  ltv cx env v (fun vv ->
      with_bdata_const cx sp Bytes.empty (fun pol_d ->
          with_bdata_const cx sp Bytes.empty (fun tok_d ->
              join cx sp k (fun jk ->
                  with_asset_qty cx sp vv pol_d tok_d jk))))

(** [EListLen]: length of a [TList]/[Data] list value (single tail walk). *)
let lower_list_len (lower : lower_fn) (ltv : ltv_fn) cx env sp e k =
  ignore lower;
  ltv cx env e (fun ev ->
      expect_kind cx sp (B.var sp ev) 2 "cir: expected list Data" (fun () ->
          bind_prim cx sp C.PUnListData [ B.var sp ev ] (fresh cx "xs")
            (fun xs ->
              let self = fresh cx "self" in
              let xsv = fresh cx "lxs" in
              let accv = fresh cx "n" in
              let walk =
                bind_prim cx sp C.PNullList [ B.var sp xsv ]
                  (fresh cx "isnil") (fun isnil ->
                    B.if_ sp (B.var sp isnil)
                      (B.cont_app sp k [ B.var sp accv ])
                      (bind_prim cx sp C.PTailList [ B.var sp xsv ]
                         (fresh cx "tl") (fun tlv ->
                           bind_prim cx sp C.PAdd
                             [ B.var sp accv; B.int sp 1 ]
                             (fresh cx "n2") (fun n2 ->
                               C.TApp
                                 ( C.TVar self,
                                   [ B.var sp tlv; B.var sp n2 ] )))))
              in
              let loop_fn = fix_app self [ xsv; accv ] walk in
              let loopv = fresh cx "loop" in
              B.let_ sp loopv loop_fn
                (C.TApp (C.TVar loopv, [ B.var sp xs; B.int sp 0 ])))))

(** [EListMem]: membership of [elem] (encoded to [Data]) in a
    [TList]/[Data] list value by [equalsData] (single walk). *)
let lower_list_mem (lower : lower_fn) (ltv : ltv_fn) cx env sp elem e k =
  ignore lower;
  let te = tyof cx env elem in
  ltv cx env elem (fun evv ->
      ltv cx env e (fun ev ->
          let kd = fresh cx "kd" in
          let dv = fresh cx "ed" in
          B.letcont sp kd [ dv ]
            (expect_kind cx sp (B.var sp ev) 2 "cir: expected list Data"
               (fun () ->
                 bind_prim cx sp C.PUnListData [ B.var sp ev ]
                   (fresh cx "xs") (fun xs ->
                     let self = fresh cx "self" in
                     let xsv = fresh cx "lxs" in
                     let walk =
                       bind_prim cx sp C.PNullList [ B.var sp xsv ]
                         (fresh cx "isnil") (fun isnil ->
                           B.if_ sp (B.var sp isnil)
                             (B.cont_app sp k [ B.bool sp false ])
                             (bind_prim cx sp C.PHeadList [ B.var sp xsv ]
                                (fresh cx "hd") (fun hdv ->
                                  bind_prim cx sp C.PTailList
                                    [ B.var sp xsv ] (fresh cx "tl")
                                    (fun tlv ->
                                      bind_prim cx sp C.PEqualsData
                                        [ B.var sp hdv; B.var sp dv ]
                                        (fresh cx "eq") (fun eq ->
                                          B.if_ sp (B.var sp eq)
                                            (B.cont_app sp k
                                               [ B.bool sp true ])
                                            (C.TApp
                                               ( C.TVar self,
                                                 [ B.var sp tlv ] )))))))
                     in
                     let loop_fn = fix_app self [ xsv ] walk in
                     let loopv = fresh cx "loop" in
                     B.let_ sp loopv loop_fn
                       (C.TApp (C.TVar loopv, [ B.var sp xs ])))))
            (encode_as cx sp te evv kd)))

(** Per-dispatch-arm ledger needs: whether the arm body (through helper
    calls; validated programs are acyclic so the scan terminates) reads
    the own out-ref or the datum. The preamble cannot know this per arm,
    so each arm binds exactly what it uses: the subject binding is total,
    but extracting the datum from a [Nothing] payload fails closed, hence
    it is only extracted when the arm can observe it. *)
let arm_needs prog body =
  let ownref = ref false in
  let datum = ref false in
  let seen = Hashtbl.create 8 in
  let rec go e =
    match e with
    | IR.EOwnTxOutRef _ | IR.EOwnScriptHash _ -> ownref := true
    | IR.EDatum _ -> datum := true
    | IR.EInt _ | IR.EBytes _ | IR.EBool _ | IR.EUnit _ | IR.EVar _
    | IR.EScriptSubject _ | IR.EScriptInfoArg _ | IR.ETxFee _ | IR.ETxId _
    | IR.ETxCerts _ | IR.ETxVotes _ | IR.ETxProposals _ | IR.ETxMintData _
    | IR.EValidTime _ | IR.ERedeemer _ | IR.EReject _ ->
        ()
    | IR.ETxDatumLookup (e, _) | IR.ETxRedeemerLookup (e, _)
    | IR.EMapKeys (e, _) | IR.EMapEntries (e, _) ->
        go e
    | IR.ELet (_, _, b, body, _) -> go b; go body
    | IR.ECall (f, args, _) ->
        List.iter go args;
        if not (Hashtbl.mem seen f) then (
          Hashtbl.add seen f ();
          match IR.find_fn prog f with
          | Some d -> go d.IR.fn_body
          | None -> ())
    | IR.EUnop (_, a, _) -> go a
    | IR.EBinop (_, a, b, _) -> go a; go b
    | IR.ETernop (_, a, b, c, _) -> go a; go b; go c
    | IR.EIf (c, t, f, _) -> go c; go t; go f
    | IR.EDispatch (arms, _) ->
        List.iter (fun (a : IR.dispatch_arm) -> go a.IR.dispatch_body) arms
    | IR.EMakeRecord (_, fs, _) -> List.iter go fs
    | IR.EProject (r, _, _) -> go r
    | IR.EMakeVariant (_, _, fs, _) -> List.iter go fs
    | IR.EMatchVariant (r, arms, _) ->
        go r;
        List.iter (fun a -> go a.IR.arm_body) arms
    | IR.EFence (_, d, _) -> go d
    | IR.ETxOutProj (p, r, _) ->
        go r;
        List.iter go (IR.txout_payloads p)
    | IR.ETxInProj (p, r, _) -> (
        go r;
        match p with
        | IR.InTxOut q -> List.iter go (IR.txout_payloads q)
        | _ -> ())
    | IR.EWithdrawOf (c, _) -> go c
    | IR.EMintQty (a, b, _) -> go a; go b
    | IR.EListLen (r, _) -> go r
    | IR.EListMem (a, b, _) -> go a; go b
    | IR.EFold (s, _) -> (
        (match s.IR.fold_coll with
        | IR.UserList r -> go r
        | _ -> ());
        go s.IR.fold_acc_init;
        (match s.IR.fold_pred with
        | Some p -> go p
        | None -> ());
        go s.IR.fold_body)
    | IR.EFindUnique (s, _) -> (
        (match s.IR.find_coll with
        | IR.UserList r -> go r
        | _ -> ());
        go s.IR.find_pred;
        go s.IR.find_body)
    | IR.EMapLookup (m, key, _) -> go m; go key
    | IR.EForRange (s, _) ->
        go s.IR.for_lo;
        go s.IR.for_hi;
        go s.IR.for_acc_init;
        go s.IR.for_body
    | IR.EMapFold (s, _) ->
        go s.IR.map_fold_map;
        go s.IR.map_fold_acc_init;
        go s.IR.map_fold_body
    | IR.EValueQty (v, a, b, _) -> go v; go a; go b
    | IR.EValueLovelace (v, _) -> go v
    | IR.ERequire (c, _) -> go c
  in
  go body;
  (!ownref, !datum)

(** Bind a dispatch arm's purpose fields, then continue. Every arm rebinds
    [cir_subject] (shadowing the preamble alias); the [Spending] arm also
    rebinds [cir_ownref] and — only when the arm can observe it —
    [cir_datum_raw], mirroring the single-purpose preamble. *)
let bind_arm_fields cx sp purpose sifields need_ownref need_datum next =
  let arity =
    match purpose with
    | SC.Minting | SC.Rewarding | SC.Voting -> 1
    | SC.Spending | SC.Certifying | SC.Proposing -> 2
  in
  let bind_datum f1 inner =
    if not need_datum then inner ()
    else
      split_constr cx sp (B.var sp f1) 0 "cir: missing datum"
        (fun dmfields ->
          take_fields cx sp dmfields 1 true (fun taken ->
              match taken with
              | [ d ] -> B.let_ sp "cir_datum_raw" (B.var sp d) (inner ())
              | _ -> fail_l sp "CIR-E-LOWER" "datum field drift"))
  in
  check_arity cx sp sifields arity true "cir: bad purpose payload"
    (fun () ->
      match purpose with
      | SC.Spending ->
          nth_field cx sp sifields 0 (fun f0 ->
              nth_field cx sp sifields 1 (fun f1 ->
                  B.let_ sp "cir_subject" (B.var sp f0)
                    (if need_ownref then
                       B.let_ sp "cir_ownref" (B.var sp f0)
                         (bind_datum f1 next)
                     else bind_datum f1 next)))
      | _ ->
          nth_field cx sp sifields 0 (fun f0 ->
              B.let_ sp "cir_subject" (B.var sp f0) (next ())))

(** [EDispatch]: match the runtime [ScriptInfo] Constr tag against the
    arms (first match wins; validated arms do not repeat). Each matching
    arm binds its purpose fields and jumps to a shared join of [k]; an
    unmatched tag fails closed ([cerr]). *)
let lower_dispatch (lower : lower_fn) (ltv : ltv_fn) cx env sp arms k =
  ignore ltv;
  join cx sp k (fun jk ->
      with_constr_parts cx sp (B.var sp "cir_scriptinfo")
        (fun tagv sifields ->
          let rec go = function
            | [] -> cerr cx sp "cir: unhandled purpose"
            | (a : IR.dispatch_arm) :: rest ->
                bind_prim cx sp C.PEq
                  [ B.var sp tagv
                  ; B.int sp (SC.script_info_tag a.IR.dispatch_purpose) ]
                  (fresh cx "ism") (fun is_m ->
                    B.if_ sp (B.var sp is_m)
                      (let need_ownref, need_datum =
                         arm_needs cx.prog a.IR.dispatch_body
                       in
                       bind_arm_fields cx sp a.IR.dispatch_purpose sifields
                         need_ownref need_datum (fun () ->
                           lower cx env a.IR.dispatch_body jk))
                      (go rest))
          in
          go arms))

(** Resolve the own script hash: first input whose out-ref equalsData the
    own ref must pay to a script credential (fail closed otherwise). *)
let lower_own_script_hash cx sp k =
  let self = fresh cx "self" in
  let xsv = fresh cx "lxs" in
  let foundv = fresh cx "found" in
  let hashv = fresh cx "hash" in
  let walk =
    bind_prim cx sp C.PNullList [ B.var sp xsv ] (fresh cx "isnil")
      (fun isnil ->
        B.if_ sp (B.var sp isnil)
          (B.if_ sp (B.var sp foundv)
             (B.cont_app sp k [ B.var sp hashv ])
             (cerr cx sp "cir: own input not found"))
          (bind_prim cx sp C.PHeadList [ B.var sp xsv ] (fresh cx "hd")
             (fun hdv ->
               bind_prim cx sp C.PTailList [ B.var sp xsv ] (fresh cx "tl")
                 (fun tlv ->
                   split_constr cx sp (B.var sp hdv) 0 "cir: bad TxInInfo"
                     (fun ifields ->
                       take_fields cx sp ifields 2 true (fun taken ->
                           match taken with
                           | [ ref2; out2 ] ->
                               bind_prim cx sp C.PEqualsData
                                 [ B.var sp ref2; B.var sp "cir_ownref" ]
                                 (fresh cx "eq") (fun eq ->
                                   B.if_ sp (B.var sp eq)
                                     (split_constr cx sp (B.var sp out2) 0
                                        "cir: bad loop TxOut"
                                        (fun ofields ->
                                          take_fields cx sp ofields 4 true
                                            (fun otaken ->
                                              match otaken with
                                              | addr2 :: _ ->
                                                  with_credential_hash cx
                                                    sp addr2 1
                                                    "cir: own output is \
                                                     not script-locked"
                                                    (fun h2 ->
                                                      let kh =
                                                        fresh cx "kh"
                                                      in
                                                      let hv2 =
                                                        fresh cx "hv2"
                                                      in
                                                      B.letcont sp kh [ hv2 ]
                                                        (C.TApp
                                                           ( C.TVar self,
                                                             [
                                                               B.var sp tlv;
                                                               B.bool sp true;
                                                               B.var sp hv2;
                                                             ] ))
                                                        (decode_as cx sp
                                                           IR.THash28 h2 kh))
                                              | [] ->
                                                  fail_l sp "CIR-E-LOWER"
                                                    "TxOut drift")))
                                     (C.TApp
                                        ( C.TVar self,
                                          [
                                            B.var sp tlv;
                                            B.var sp foundv;
                                            B.var sp hashv;
                                          ] )))
                           | _ -> fail_l sp "CIR-E-LOWER" "TxIn drift"))))))
  in
  let loop_fn = fix_app self [ xsv; foundv; hashv ] walk in
  let loopv = fresh cx "loop" in
  let h0 = fresh cx "h0" in
  B.let_ sp loopv loop_fn
    (B.let_ sp h0
       (B.value sp (C.VByteString Bytes.empty))
       (C.TApp
          ( C.TVar loopv,
            [ B.var sp "cir_inputs"; B.bool sp false; B.var sp h0 ] )))

let lower_require (lower : lower_fn) (ltv : ltv_fn) cx env sp c k =
  ignore lower;
  ltv cx env c (fun cv ->
      B.if_ sp (B.var sp cv)
        (B.cont_app sp k [ B.unit sp ])
        (cerr cx sp "cir: require failed"))

let fence_extended cx sp ~lower jn ext is_closed =
  with_constr_parts cx sp (B.var sp ext) (fun etag efields ->
      bind_prim cx sp C.PEq [ B.var sp etag; B.int sp 1 ] (fresh cx "isfin")
        (fun is_fin ->
          B.if_ sp (B.var sp is_fin)
            (take_fields cx sp efields 1 true (fun taken ->
                 match taken with
                 | [ tdv ] ->
                     bind_prim cx sp C.PUnIData [ B.var sp tdv ]
                       (fresh cx "t") (fun t ->
                         B.if_ sp (B.var sp is_closed)
                           (B.cont_app sp jn [ B.bool sp true; B.var sp t ])
                           (bind_prim cx sp
                              (if lower then C.PAdd else C.PSub)
                              [ B.var sp t; B.int sp 1 ]
                              (fresh cx "t1") (fun t1 ->
                                B.cont_app sp jn
                                  [ B.bool sp true; B.var sp t1 ])))
                 | _ -> fail_l sp "CIR-E-LOWER" "finite drift"))
            (bind_prim cx sp C.PEq [ B.var sp etag; B.int sp 0 ]
               (fresh cx "isneg") (fun is_neg ->
                 B.if_ sp (B.var sp is_neg)
                   (B.cont_app sp jn [ B.bool sp false; B.int sp 0 ])
                   (bind_prim cx sp C.PEq [ B.var sp etag; B.int sp 2 ]
                      (fresh cx "ispos") (fun is_pos ->
                        B.if_ sp (B.var sp is_pos)
                          (B.cont_app sp jn [ B.bool sp false; B.int sp 0 ])
                          (cerr cx sp "cir: bad extended")))))))

(** Normalize one side of the validity range once, in the preamble.
    [bound] is the [IntervalBound] [Data] var ([Constr 0 [extended;
    closure]]). Binds [fin_var] (Bool: the bound is finite) and [val_var]
    (Int: the CLOSED integral bound, [L] / [L + 1] for a lower bound and
    [U] / [U - 1] for an upper bound when the flag is open; [0] and unused
    when infinite). A non-0/1 closure flag or unknown extended tag is a
    hard error. All outcomes jump to one [cirjoin_k_] join holding [inner]. *)
let bind_fence_side cx sp ~lower bound fin_var val_var inner =
  let jn = fresh_join cx in
  let fin = fresh cx "fin" in
  let v = fresh cx "bv" in
  B.letcont sp jn [ fin; v ]
    (B.let_ sp fin_var (B.var sp fin) (B.let_ sp val_var (B.var sp v) inner))
    (split_constr cx sp (B.var sp bound) 0 "cir: bad interval bound"
       (fun bf ->
         take_fields cx sp bf 2 true (fun taken ->
             match taken with
             | [ ext; clo ] ->
                 with_constr_parts cx sp (B.var sp clo) (fun ctag cfields ->
                     take_fields cx sp cfields 0 true (fun _ ->
                         (* closure tag must be 0 (open) or 1 (closed). *)
                         bind_prim cx sp C.PLte
                           [ B.var sp ctag; B.int sp 1 ] (fresh cx "le1")
                           (fun le1 ->
                             B.if_ sp (B.var sp le1)
                               (bind_prim cx sp C.PLte
                                  [ B.int sp 0; B.var sp ctag ]
                                  (fresh cx "ge0") (fun ge0 ->
                                    B.if_ sp (B.var sp ge0)
                                      (bind_prim cx sp C.PEq
                                         [ B.var sp ctag; B.int sp 1 ]
                                         (fresh cx "isclosed")
                                         (fun is_closed ->
                                           fence_extended cx sp ~lower jn ext
                                             is_closed))
                                      (cerr cx sp "cir: bad closure flag")))
                               (cerr cx sp "cir: bad closure flag"))))
             | _ -> fail_l sp "CIR-E-LOWER" "bound drift")))

(** Exact Plutus V3 integral fence against the normalized bounds bound by
    the preamble ([cir_lo]/[cir_hi]): one native comparison behind one
    finite-flag test. An infinite constrained side is [false]. *)
let lower_fence (lower : lower_fn) (ltv : ltv_fn) cx env sp fence deadline k
    =
  ignore lower;
  ltv cx env deadline (fun dv ->
      let fin_var, val_var, prim, args =
        let d = B.var sp dv in
        match fence with
        | IR.StartsAtOrAfter ->
            ("cir_lo_fin", "cir_lo", C.PLte, fun b -> [ d; b ])
        | IR.StartsAfter -> ("cir_lo_fin", "cir_lo", C.PLt, fun b -> [ d; b ])
        | IR.EndsBefore -> ("cir_hi_fin", "cir_hi", C.PLt, fun b -> [ b; d ])
        | IR.EndsAtOrBefore ->
            ("cir_hi_fin", "cir_hi", C.PLte, fun b -> [ b; d ])
      in
      join cx sp k (fun jk ->
          B.if_ sp (B.var sp fin_var)
            (bind_prim cx sp prim (args (B.var sp val_var)) (fresh cx "fc")
               (fun r -> B.cont_app sp jk [ B.var sp r ]))
            (B.cont_app sp jk [ B.bool sp false ])))

(* ------------------------------------------------------------------ *)
(* Decode-once preamble: each needed ScriptContext/TxInfo/ScriptInfo   *)
(* projection is bound once at validator entry.                       *)
(* ------------------------------------------------------------------ *)

let tx_field_var i = Printf.sprintf "cir_tx_%d" i

let any_tx nd =
  nd.n_inputs || nd.n_refinputs || nd.n_outputs || nd.n_signatories
  || nd.n_range || nd.n_mint || nd.n_certs || nd.n_wdrl || nd.n_votes
  || nd.n_props || nd.n_fee || nd.n_txid || nd.n_datums || nd.n_redeemers

(** [nth_of fields_var idx x next]: bind [x] to field [idx]. *)
let nth_of cx sp fields_var idx x next =
  nth_field cx sp fields_var idx (fun fv -> B.let_ sp x (B.var sp fv) (next ()))

(** Bind a [List Data] loop variable from an unlisted field.
    The decoded list lands in a [TLet] alias (like [nth_of]) so every
    preamble projection is a uniformly counted single binding. *)
let bind_list_of cx sp field_var list_var next =
  expect_kind cx sp (B.var sp field_var) 2 "cir: expected list field"
    (fun () ->
      let lv = fresh cx "lst" in
      let kd = fresh cx "kd" in
      B.letcont sp kd [ lv ]
        (B.let_ sp list_var (B.var sp lv) (next ()))
        (B.prim sp C.PUnListData [ B.var sp field_var ] kd))

(** Flatten the mint Map into [cir_mint_flat : List Data] of
    [Constr 0 [policy; token; qty]] triples (nested single-pass loops). *)
let bind_mint_flat cx sp next =
  expect_kind cx sp (B.var sp "cir_tx_4") 1 "cir: bad mint" (fun () ->
      bind_prim cx sp C.PUnMapData [ B.var sp "cir_tx_4" ] (fresh cx "mps")
        (fun mps ->
          let outer = fresh cx "self" in
          let oxs = fresh cx "oxs" in
          let oacc = fresh cx "oacc" in
          let inner = fresh cx "self" in
          let ixs = fresh cx "ixs" in
          let iacc = fresh cx "iacc" in
          let poli = fresh cx "pol" in
          let polv = fresh cx "pol" in
          let inner_walk =
            bind_prim cx sp C.PNullList [ B.var sp ixs ] (fresh cx "isnil")
              (fun isnil ->
                B.if_ sp (B.var sp isnil) (C.TVar iacc)
                  (bind_prim cx sp C.PHeadList [ B.var sp ixs ]
                     (fresh cx "hd") (fun ihd ->
                       bind_prim cx sp C.PTailList [ B.var sp ixs ]
                         (fresh cx "tl") (fun itl ->
                           bind_prim cx sp C.PFstPair [ B.var sp ihd ]
                             (fresh cx "tok") (fun tokv ->
                               bind_prim cx sp C.PSndPair [ B.var sp ihd ]
                                 (fresh cx "qty") (fun qtyv ->
                                   let k3 = fresh cx "k3" in
                                   let tr = fresh cx "tr" in
                                   let acc3 = fresh cx "acc3" in
                                   B.letcont sp k3 [ tr ]
                                     (bind_prim cx sp C.PMkCons
                                        [ B.var sp tr; B.var sp iacc ]
                                        acc3 (fun _ ->
                                          C.TApp
                                            ( C.TVar inner,
                                              [
                                                B.var sp itl;
                                                B.var sp acc3;
                                                B.var sp poli;
                                              ] )))
                                     (constr_data cx sp 0
                                        [
                                          B.var sp poli;
                                          B.var sp tokv;
                                          B.var sp qtyv;
                                        ]
                                        k3)))))))
          in
          let inner_loopv = fresh cx "inner" in
          let outer_walk =
            bind_prim cx sp C.PNullList [ B.var sp oxs ] (fresh cx "isnil")
              (fun isnil ->
                B.if_ sp (B.var sp isnil) (C.TVar oacc)
                  (bind_prim cx sp C.PHeadList [ B.var sp oxs ]
                     (fresh cx "hd") (fun ohd ->
                       bind_prim cx sp C.PTailList [ B.var sp oxs ]
                         (fresh cx "tl") (fun otl ->
                           bind_prim cx sp C.PFstPair [ B.var sp ohd ] polv
                             (fun _ ->
                               bind_prim cx sp C.PSndPair [ B.var sp ohd ]
                                 (fresh cx "innermap") (fun innermap ->
                                   expect_kind cx sp (B.var sp innermap) 1
                                     "cir: bad mint inner" (fun () ->
                                       bind_prim cx sp C.PUnMapData
                                         [ B.var sp innermap ]
                                         (fresh cx "ips") (fun ips ->
                                           (* The inner walk RETURNS its
                                              accumulator (a value call, like
                                              [cir_mint_flat] below); bind it
                                              and continue the outer walk. A
                                              [letcont] here is never entered
                                              and silently drops every policy
                                              after the first. *)
                                           let acc_mid =
                                             fresh cx "accmid"
                                           in
                                           B.let_ sp acc_mid
                                             (C.TApp
                                                ( C.TVar inner_loopv,
                                                  [
                                                    B.var sp ips;
                                                    B.var sp oacc;
                                                    B.var sp polv;
                                                  ] ))
                                             (C.TApp
                                                ( C.TVar outer,
                                                  [
                                                    B.var sp otl;
                                                    B.var sp acc_mid;
                                                  ] ))))))))))
          in
          let outer_loopv = fresh cx "outer" in
          let nilv = fresh cx "nil" in
          bind_prim cx sp C.PMkNilData [ B.unit sp ] nilv (fun _ ->
              B.let_ sp inner_loopv
                (fix_app inner [ ixs; iacc; poli ] inner_walk)
                (B.let_ sp outer_loopv
                   (fix_app outer [ oxs; oacc ] outer_walk)
                   (B.let_ sp "cir_mint_flat"
                      (C.TApp
                         ( C.TVar outer_loopv,
                           [ B.var sp mps; B.var sp nilv ] ))
                      (next ()))))))

(** Wrap [body] with the decode-once preamble. *)
let with_preamble cx sp nd body =
  let t = ref body in
  let wrap f = t := f !t in
  (* Innermost: purpose-subject / own-ref / datum (need si fields). *)
  (if nd.n_scriptinfo then
     match cx.prog.IR.purpose with
     | None ->
         wrap (fun inner ->
             B.let_ sp "cir_subject" (B.var sp "cir_scriptinfo") inner)
     | Some _ ->
         if nd.n_datum then
           wrap (fun inner ->
               nth_of cx sp "cir_si_fields" 1 "cir_datum_maybe" (fun () ->
                   split_constr cx sp (B.var sp "cir_datum_maybe") 0
                     "cir: missing datum" (fun dmfields ->
                       take_fields cx sp dmfields 1 true (fun taken ->
                           match taken with
                           | [ d ] ->
                               B.let_ sp "cir_datum_raw" (B.var sp d) inner
                           | _ ->
                               fail_l sp "CIR-E-LOWER" "datum field drift"))));
         if nd.n_ownref then
           wrap (fun inner ->
               nth_of cx sp "cir_si_fields" 0 "cir_ownref" (fun () -> inner));
         wrap (fun inner ->
             nth_of cx sp "cir_si_fields" 0 "cir_subject" (fun () -> inner));
         ());
  (* ScriptInfo tag dispatch + payload arity (needs scriptinfo). *)
  (if nd.n_scriptinfo then
     match cx.prog.IR.purpose with
     | None -> ()
     | Some p ->
         let arity =
           match p with
           | SC.Minting | SC.Rewarding | SC.Voting -> 1
           | SC.Spending | SC.Certifying | SC.Proposing -> 2
         in
         wrap (fun inner ->
             split_constr cx sp (B.var sp "cir_scriptinfo")
               (SC.script_info_tag p) "cir: wrong purpose" (fun sifields ->
                 check_arity cx sp sifields arity true
                   "cir: bad purpose payload" (fun () ->
                     B.let_ sp "cir_si_fields" (B.var sp sifields) inner))));
  (* Mint flattening (needs cir_tx_4). *)
  if nd.n_mintflat then
    wrap (fun inner -> bind_mint_flat cx sp (fun () -> inner));
  (* Unlisted loop collections (need their tx fields). *)
  let maybe_list flag idx name =
    if flag then
      wrap (fun inner ->
          bind_list_of cx sp (tx_field_var idx) name (fun () -> inner))
  in
  maybe_list nd.n_certs 5 "cir_certs";
  maybe_list nd.n_props 13 "cir_proposals";
  maybe_list nd.n_signatories 8 "cir_signatories";
  maybe_list nd.n_refinputs 1 "cir_refinputs";
  maybe_list nd.n_outputs 2 "cir_outputs";
  maybe_list nd.n_inputs 0 "cir_inputs";
  (* Normalized validity-range bounds (need cir_tx_7), bound once. *)
  (if nd.n_lo || nd.n_hi then
     wrap (fun inner ->
         split_constr cx sp (B.var sp "cir_tx_7") 0 "cir: bad interval"
           (fun bounds ->
             take_fields cx sp bounds 2 true (fun taken ->
                 match taken with
                 | [ lb; ub ] ->
                     let inner =
                       if nd.n_hi then
                         bind_fence_side cx sp ~lower:false ub "cir_hi_fin"
                           "cir_hi" inner
                       else inner
                     in
                     if nd.n_lo then
                       bind_fence_side cx sp ~lower:true lb "cir_lo_fin"
                         "cir_lo" inner
                     else inner
                 | _ -> fail_l sp "CIR-E-LOWER" "interval drift"))));
  (* Raw tx field Datas (need txinfo fields). *)
  let need_field flag idx =
    if flag then
      wrap (fun inner ->
          nth_of cx sp "cir_txinfo_fields" idx (tx_field_var idx)
            (fun () -> inner))
  in
  need_field nd.n_props 13;
  need_field nd.n_votes 12;
  need_field nd.n_txid 11;
  need_field nd.n_datums 10;
  need_field nd.n_redeemers 9;
  need_field nd.n_signatories 8;
  need_field nd.n_range 7;
  need_field nd.n_wdrl 6;
  need_field nd.n_certs 5;
  need_field nd.n_mint 4;
  need_field nd.n_fee 3;
  need_field nd.n_outputs 2;
  need_field nd.n_refinputs 1;
  need_field nd.n_inputs 0;
  (* TxInfo split (needs txinfo). *)
  if any_tx nd then
    wrap (fun inner ->
        split_constr cx sp (B.var sp "cir_txinfo") 0 "cir: bad TxInfo"
          (fun txfields ->
            B.let_ sp "cir_txinfo_fields" (B.var sp txfields) inner));
  (* ScriptContext triple (always needed: redeemer/scriptinfo/txinfo). *)
  wrap (fun inner ->
      split_constr cx sp (B.var sp "cir_ctx") 0 "cir: bad ScriptContext"
        (fun ctxfields ->
          take_fields cx sp ctxfields 3 true (fun taken ->
              match taken with
              | [ txinfo; redeemer; scriptinfo ] ->
                  let inner =
                    if nd.n_scriptinfo then
                      B.let_ sp "cir_scriptinfo" (B.var sp scriptinfo) inner
                    else inner
                  in
                  let inner =
                    if nd.n_redeemer then
                      B.let_ sp "cir_redeemer_raw" (B.var sp redeemer) inner
                    else inner
                  in
                  let inner =
                    if any_tx nd || nd.n_scriptinfo then
                      B.let_ sp "cir_txinfo" (B.var sp txinfo) inner
                    else inner
                  in
                  inner
              | _ -> fail_l sp "CIR-E-LOWER" "context shape drift")));
  (* Typed script params: decode each raw leading binder once, outermost
     (fail closed before any ledger view is touched). *)
  List.iter
    (fun (name, ty) ->
      match List.assoc_opt name cx.penv with
      | Some (_, cv) ->
          wrap (fun inner ->
              let kd = fresh cx "kd" in
              let dv = fresh cx "dv" in
              B.letcont sp kd [ dv ]
                (B.let_ sp cv (B.var sp dv) inner)
                (decode_as cx sp ty name kd))
      | None -> fail_l sp "CIR-E-LOWER" "script param drift")
    (List.rev cx.prog.IR.script_params);
  !t

(* ------------------------------------------------------------------ *)
(* Top-level expression dispatch and program assembly.                 *)
(* ------------------------------------------------------------------ *)

let rec lower_expr cx env e k =
  let sp = IR.span_of_expr e in
  match e with
  | IR.EInt (z, _) -> B.cont_app sp k [ B.integer sp z ]
  | IR.EBytes (b, _) -> B.cont_app sp k [ B.value sp (C.VByteString b) ]
  | IR.EBool (b, _) -> B.cont_app sp k [ B.bool sp b ]
  | IR.EUnit _ -> B.cont_app sp k [ B.unit sp ]
  | IR.EVar (x, _) -> B.cont_app sp k [ B.var sp (lookup_var cx sp env x) ]
  | IR.ELet (x, ty, bound, body, _) ->
      lower_to_var cx env bound (fun bv ->
          let cv = user_var cx sp x in
          B.let_ sp cv (B.var sp bv)
            (lower_expr cx ((x, (ty, cv)) :: env) body k))
  | IR.ECall (f, args, _) ->
      lower_call lower_expr lower_to_var cx env sp f args k
  | IR.EUnop (op, a, _) -> lower_unop lower_expr lower_to_var cx env sp op a k
  | IR.EBinop (op, a, b, _) ->
      lower_binop lower_expr lower_to_var cx env sp op a b k
  | IR.ETernop (op, a, b, c, _) ->
      lower_ternop lower_expr lower_to_var cx env sp op a b c k
  | IR.EIf (c, t, f, _) ->
      lower_if lower_expr lower_to_var cx env sp c t f k
  | IR.EMakeRecord (ty, fields, _) ->
      lower_make_record lower_expr lower_to_var cx env sp ty fields k
  | IR.EProject (r, i, _) ->
      lower_project lower_expr lower_to_var cx env sp r i k
  | IR.EMakeVariant (ty, tag, args, _) ->
      lower_make_variant lower_expr lower_to_var cx env sp ty tag args k
  | IR.EMatchVariant (s, arms, _) ->
      lower_match lower_expr lower_to_var cx env sp s arms k
  | IR.EDispatch (arms, _) ->
      lower_dispatch lower_expr lower_to_var cx env sp arms k
  | IR.EOwnTxOutRef _ -> B.cont_app sp k [ B.var sp "cir_ownref" ]
  | IR.EOwnScriptHash _ -> lower_own_script_hash cx sp k
  | IR.EDatum (ty, _) -> decode_as cx sp ty "cir_datum_raw" k
  | IR.ERedeemer (ty, _) -> decode_as cx sp ty "cir_redeemer_raw" k
  | IR.EScriptSubject _ -> B.cont_app sp k [ B.var sp "cir_subject" ]
  | IR.EScriptInfoArg (a, _) -> lower_scriptinfo_arg cx sp a k
  | IR.ETxFee _ -> lower_tx_fee cx sp k
  | IR.ETxId _ -> lower_tx_id cx sp k
  | IR.ETxDatumLookup (h, _) ->
      lower_tx_datum_lookup lower_expr lower_to_var cx env sp h k
  | IR.ETxRedeemerLookup (p, _) ->
      lower_tx_redeemer_lookup lower_expr lower_to_var cx env sp p k
  | IR.ETxCerts _ -> B.cont_app sp k [ B.var sp "cir_tx_5" ]
  | IR.ETxVotes _ -> B.cont_app sp k [ B.var sp "cir_tx_12" ]
  | IR.ETxProposals _ -> B.cont_app sp k [ B.var sp "cir_tx_13" ]
  | IR.ETxMintData _ -> B.cont_app sp k [ B.var sp "cir_tx_4" ]
  | IR.EMapKeys (m, _) ->
      lower_map_keys lower_expr lower_to_var cx env sp m k
  | IR.EMapEntries (m, _) ->
      lower_map_entries lower_expr lower_to_var cx env sp m k
  | IR.EWithdrawOf (c, _) ->
      lower_withdraw_of lower_expr lower_to_var cx env sp c k
  | IR.EMintQty (a, b, _) ->
      lower_mint_qty lower_expr lower_to_var cx env sp a b k
  | IR.EListLen (e, _) -> lower_list_len lower_expr lower_to_var cx env sp e k
  | IR.EListMem (a, b, _) ->
      lower_list_mem lower_expr lower_to_var cx env sp a b k
  | IR.EValidTime _ -> B.cont_app sp k [ B.var sp "cir_tx_7" ]
  | IR.EFence (fence, d, _) ->
      lower_fence lower_expr lower_to_var cx env sp fence d k
  | IR.ETxOutProj (p, t, _) ->
      lower_txout_proj lower_expr lower_to_var cx env sp p t k
  | IR.ETxInProj (p, t, _) ->
      lower_txin_proj lower_expr lower_to_var cx env sp p t k
  | IR.EFold (s, _) -> lower_fold lower_expr lower_to_var cx env sp s k
  | IR.EFindUnique (s, _) ->
      lower_find_unique lower_expr lower_to_var cx env sp s k
  | IR.EMapLookup (m, key, _) ->
      lower_map_lookup lower_expr lower_to_var cx env sp m key k
  | IR.EForRange (s, _) ->
      lower_for_range lower_expr lower_to_var cx env sp s k
  | IR.EMapFold (s, _) ->
      lower_map_fold lower_expr lower_to_var cx env sp s k
  | IR.EValueQty (v, a, b, _) ->
      lower_value_qty lower_expr lower_to_var cx env sp v a b k
  | IR.EValueLovelace (v, _) ->
      lower_value_lovelace lower_expr lower_to_var cx env sp v k
  | IR.ERequire (c, _) -> lower_require lower_expr lower_to_var cx env sp c k
  | IR.EReject (_, msg, _) -> cerr cx sp msg

(** Evaluate [e] to a variable for [next]. A variable reference is its own
    result; anything else binds a continuation [kv] holding [next] (the
    rest of the validator) and lowers [e] against a [cirjoin_k_] join of
    it, so [e]'s branches never copy [next]. *)
and lower_to_var cx env e next =
  let sp = IR.span_of_expr e in
  match e with
  | IR.EVar (x, _) -> next (lookup_var cx sp env x)
  | _ ->
      let k = fresh cx "kv" in
      let x = fresh cx "v" in
      B.letcont sp k [ x ] (next x)
        (join cx sp k (fun jk -> lower_expr cx env e jk))

(** Binder evidence for Source Map v3: every user-level name with the
    span that introduced it. *)
let collect_binders prog =
  let start : D.loc =
    {
      filename = prog.IR.source_path;
      line_start = 1;
      line_end = 1;
      col_start = 0;
      col_end = 0;
    }
  in
  let acc = ref [] in
  let add n (sp : IR.span) =
    if not (List.mem_assoc n !acc) then acc := (n, aloc sp) :: !acc
  in
  List.iter (fun (n, _) -> add n start) prog.IR.script_params;
  add "cir_ctx" start;
  let rec go e =
    match e with
    | IR.EInt _ | IR.EBytes _ | IR.EBool _ | IR.EUnit _ | IR.EVar _
    | IR.EOwnTxOutRef _ | IR.EOwnScriptHash _ | IR.EDatum _ | IR.ERedeemer _
    | IR.EScriptSubject _ | IR.EScriptInfoArg _ | IR.ETxFee _ | IR.ETxId _
    | IR.ETxCerts _ | IR.ETxVotes _ | IR.ETxProposals _ | IR.ETxMintData _
    | IR.EValidTime _ | IR.EReject _ ->
        ()
    | IR.ETxDatumLookup (e, _) | IR.ETxRedeemerLookup (e, _)
    | IR.EMapKeys (e, _) | IR.EMapEntries (e, _) ->
        go e
    | IR.ELet (x, _, b, body, sp) ->
        add x sp;
        go b;
        go body
    | IR.ECall (_, args, _) -> List.iter go args
    | IR.EUnop (_, a, _) -> go a
    | IR.EBinop (_, a, b, _) ->
        go a;
        go b
    | IR.ETernop (_, a, b, c, _) ->
        go a;
        go b;
        go c
    | IR.EIf (c, t, f, _) ->
        go c;
        go t;
        go f
    | IR.EDispatch (arms, _) ->
        List.iter (fun (a : IR.dispatch_arm) -> go a.IR.dispatch_body) arms
    | IR.EMakeRecord (_, fs, _) -> List.iter go fs
    | IR.EProject (e, _, _) -> go e
    | IR.EMakeVariant (_, _, fs, _) -> List.iter go fs
    | IR.EMatchVariant (e, arms, sp) ->
        go e;
        List.iter
          (fun a ->
            List.iter (fun (n, _) -> add n sp) a.IR.binders;
            go a.IR.arm_body)
          arms
    | IR.EFence (_, d, _) -> go d
    | IR.ETxOutProj (p, e, _) ->
        go e;
        List.iter go (IR.txout_payloads p)
    | IR.ETxInProj (p, e, _) -> (
        go e;
        match p with
        | IR.InTxOut q -> List.iter go (IR.txout_payloads q)
        | _ -> ())
    | IR.EWithdrawOf (c, _) -> go c
    | IR.EMintQty (a, b, _) -> go a; go b
    | IR.EListLen (e, _) -> go e
    | IR.EListMem (a, b, _) -> go a; go b
    | IR.EFold (s, sp) ->
        add s.IR.fold_acc sp;
        add s.IR.fold_elem sp;
        add s.IR.fold_index sp;
        (match s.IR.fold_coll with
        | IR.UserList e -> go e
        | _ -> ());
        go s.IR.fold_acc_init;
        (match s.IR.fold_pred with
        | Some p -> go p
        | None -> ());
        go s.IR.fold_body
    | IR.EFindUnique (s, sp) ->
        add s.IR.find_elem sp;
        add s.IR.find_index sp;
        (match s.IR.find_coll with
        | IR.UserList e -> go e
        | _ -> ());
        go s.IR.find_pred;
        go s.IR.find_body
    | IR.EMapLookup (m, key, _) ->
        go m;
        go key
    | IR.EForRange (s, sp) ->
        add s.IR.for_acc sp;
        add s.IR.for_index sp;
        go s.IR.for_lo;
        go s.IR.for_hi;
        go s.IR.for_acc_init;
        go s.IR.for_body
    | IR.EMapFold (s, sp) ->
        add s.IR.map_fold_acc sp;
        add s.IR.map_fold_key sp;
        add s.IR.map_fold_value sp;
        go s.IR.map_fold_map;
        go s.IR.map_fold_acc_init;
        go s.IR.map_fold_body
    | IR.EValueQty (v, a, b, _) -> go v; go a; go b
    | IR.EValueLovelace (v, _) -> go v
    | IR.ERequire (e, _) -> go e
  in
  List.iter (fun f -> go f.IR.fn_body) prog.IR.fns;
  go prog.IR.body;
  List.iter
    (fun f ->
      add f.IR.fn_name f.IR.fn_span;
      List.iter (fun (p, _) -> add p f.IR.fn_span) f.IR.fn_params)
    prog.IR.fns;
  List.rev !acc

(** Source Map v3 evidence: the source-level binder names plus every
    renamed CPS binder ([cx.bound]) with its introducing span. *)
let source_map_locs_of prog renamed : BI.source_map_locs =
  let binders = collect_binders prog @ List.rev renamed in
  {
    loc_map = binders;
    use_locs = binders;
    use_site_names = List.map fst binders;
    output_file = prog.IR.prog_name ^ ".uplc";
  }

let lower_with_locs ?debug_labels prog =
  match IR.validate prog with
  | Error ds -> Error ds
  | Ok () -> (
      try
        let cx = mk_ctx ?debug_labels prog in
        let nd = compute_needs prog in
        let sp0 : D.loc =
          {
            filename = prog.IR.source_path;
            line_start = 1;
            line_end = 1;
            col_start = 0;
            col_end = 0;
          }
        in
        (* Typed params: the raw leading binder keeps the declared name
           (Apply_params contract); the decoded value gets a fresh name. *)
        let env0 =
          List.map
            (fun (n, t) -> (n, (t, user_var cx sp0 n)))
            prog.IR.script_params
        in
        cx.penv <- env0;
        let kf = fresh cx "kfinal" in
        let uv = fresh cx "u" in
        let body_cps =
          B.letcont sp0 kf [ uv ]
            (B.halt sp0 (B.unit sp0))
            (lower_expr cx env0 prog.IR.body kf)
        in
        let full = with_preamble cx sp0 nd body_cps in
        let params = List.map fst prog.IR.script_params @ [ "cir_ctx" ] in
        Ok (B.program ~name:prog.IR.prog_name ~params ~body:full (), cx.bound)
      with Lower_error d -> Error [ d ])

let lower_program ?debug_labels prog =
  match lower_with_locs ?debug_labels prog with
  | Error ds -> Error ds
  | Ok (cps, _) -> Ok cps

let compile ?requested_optimization ?params ?debug_labels config prog =
  match IR.validate prog with
  | Error ds -> Error ds
  | Ok () ->
      let declared = List.map fst prog.IR.script_params in
      let supplied = match params with
        | None -> []
        | Some l -> l
      in
      let unknown =
        List.find_opt
          (fun (n, _) -> not (List.mem n declared))
          supplied
      in
      (match unknown with
      | Some (n, _) ->
          Error
            [
              D.error ~code:"CIR-E-PARAM"
                ~message:("unknown script param '" ^ n ^ "'")
                ~origin:D.Lowering ~language_id:"cardano-ir" ();
            ]
      | None ->
          let script_params_cfg =
            List.map
              (fun n -> { BC.sp_name = n; sp_data = List.assoc_opt n supplied })
              declared
          in
          let config =
            {
              config with
              BC.emit_source_map = true;
              script_params = script_params_cfg;
              language_id = "cardano-ir";
              language_version = "1";
            }
          in
          (match lower_with_locs ?debug_labels prog with
          | Error ds -> Error ds
          | Ok (cps, renamed) ->
              let input : BI.t =
                {
                  program = cps;
                  source_files =
                    [ { path = prog.IR.source_path; content = None } ];
                  field_strategy = BI.No_fields;
                  language_id = "cardano-ir";
                  language_version = "1";
                  purpose = prog.IR.purpose;
                  source_map_locs = Some (source_map_locs_of prog renamed);
                }
              in
              let outcome =
                CC.compile_from_cps ?requested_optimization config input
              in
              let outcome =
                match IR.unconditional_accept_warning prog with
                | None -> outcome
                | Some w ->
                    { outcome with diagnostics = w :: outcome.diagnostics }
              in
              Ok outcome))
