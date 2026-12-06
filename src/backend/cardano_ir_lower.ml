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

type ctx = {
  prog : IR.program;
  mutable counter : int;
  strict_lengths : bool;
}

let mk_ctx prog =
  {
    prog;
    counter = 0;
    strict_lengths =
      (match prog.IR.check_policy with
      | IR.Strict_lengths -> true
      | IR.Lenient_lengths -> false);
  }

let fresh cx base =
  cx.counter <- cx.counter + 1;
  Printf.sprintf "cir_%s_%d" base cx.counter

let aloc (s : IR.span) : Cabol_common.Ast.loc =
  {
    filename = s.D.filename;
    line_start = s.D.line_start;
    line_end = s.D.line_end;
    col_start = s.D.col_start;
    col_end = s.D.col_end;
  }

(** Environment: IR name → (type, CPS variable). User names map to
    themselves so Source Map v3 [loc_map] names match CPS binders;
    loop-internal binders use fresh names. Script params are implicitly
    [TOpaqueData]-typed leading binders. *)
type env = (string * (IR.ty * string)) list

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
  mutable n_mint : bool;
  mutable n_certs : bool;
  mutable n_wdrl : bool;
  mutable n_votes : bool;
  mutable n_props : bool;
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
    n_mint = false;
    n_certs = false;
    n_wdrl = false;
    n_votes = false;
    n_props = false;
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
  | IR.TxMintFlattened -> nd.n_mint <- true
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
  | IR.EScriptSubject _ -> nd.n_scriptinfo <- true
  | IR.EValidTime _ -> nd.n_range <- true
  | IR.EFence (_, d, _) ->
      nd.n_range <- true;
      mark_expr nd d
  | IR.ETxOutProj (p, e, _) -> (
      mark_expr nd e;
      match p with
      | IR.OutAsset { policy; token } ->
          mark_expr nd policy;
          mark_expr nd token
      | IR.OutPaysPkh x | IR.OutPaysScript x -> mark_expr nd x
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
  add nd.n_mint 4;
  add nd.n_certs 5;
  add nd.n_wdrl 6;
  add nd.n_range 7;
  add nd.n_signatories 8;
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
    (B.if_ sp (B.var sp ok) (next ()) (B.error sp err_msg))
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
              (B.error sp err_msg)))
       (B.prim sp C.PFstPair [ B.var sp pair ] k_tag))
    (B.prim sp C.PUnConstrData [ d ] k_pair)

(** Take exactly [n] fields from list var [lst]; fail closed on short
    lists; when [exact] also fail closed on a non-null tail. *)
let rec take_fields cx sp lst n exact next =
  if n = 0 then
    if exact then
      bind_prim cx sp C.PNullList [ B.var sp lst ] (fresh cx "isnull")
        (fun is_null ->
          B.if_ sp (B.var sp is_null)
            (next [])
            (B.error sp "cir: exact arity mismatch (non-null tail)"))
    else next []
  else
    bind_prim cx sp C.PNullList [ B.var sp lst ] (fresh cx "isnull")
      (fun is_null ->
        B.if_ sp (B.var sp is_null)
          (B.error sp "cir: short field list")
          (bind_prim cx sp C.PHeadList [ B.var sp lst ] (fresh cx "hd")
             (fun hd ->
               bind_prim cx sp C.PTailList [ B.var sp lst ] (fresh cx "tl")
                 (fun tl ->
                   take_fields cx sp tl (n - 1) exact (fun rest ->
                       next (hd :: rest))))))

(** Check [unListData] length: exact [= n] or open [>= n]. *)
let check_list_len cx sp (lst : C.term) n exact err_msg next =
  bind_prim cx sp C.PListLength [ lst ] (fresh cx "len") (fun len ->
      if exact then
        bind_prim cx sp C.PEq [ B.var sp len; B.int sp n ] (fresh cx "eq")
          (fun eq ->
            B.if_ sp (B.var sp eq) (next ()) (B.error sp err_msg))
      else
        bind_prim cx sp C.PLt [ B.var sp len; B.int sp n ] (fresh cx "lt")
          (fun lt ->
            B.if_ sp (B.var sp lt) (B.error sp err_msg) (next ())))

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
                          (B.error sp "cir: byte length check failed"))
                  else
                    bind_prim cx sp C.PLt
                      [ B.int sp n; B.var sp len ]
                      (fresh cx "toolong") (fun toolong ->
                        B.if_ sp (B.var sp toolong)
                          (B.error sp "cir: asset name too long")
                          (B.cont_app sp k [ B.var sp bs ])))))

(** Runtime tag dispatch for a [TVariant] shape check: the tag must be one
    of the declared arm tags with a matching field count. *)
let check_variant_shape cx sp arms tagv fields next =
  let rec go = function
    | [] -> B.error sp "cir: bad variant tag"
    | arm :: rest ->
        let n = List.length arm.IR.arm_fields in
        bind_prim cx sp C.PEq
          [ B.var sp tagv; B.int sp arm.IR.arm_tag ]
          (fresh cx "ism") (fun is_m ->
            B.if_ sp (B.var sp is_m)
              (check_list_len cx sp (B.var sp fields) n true
                 "cir: bad variant arity" next)
              (go rest))
  in
  go arms

(** Decode the [Data] in variable [d] as [ty], targeting [k].
    Data-represented types validate their shape and pass the value
    through; primitives unwrap to native values. *)
let decode_as cx sp ty d k =
  let dv = B.var sp d in
  match ty with
  | IR.TUnit ->
      split_constr cx sp dv 0 "cir: bad unit" (fun fields ->
          take_fields cx sp fields 0 true (fun _ ->
              B.cont_app sp k [ B.unit sp ]))
  | IR.TBool ->
      let k_pair = fresh cx "kpair" in
      let pair = fresh cx "pair" in
      let k_tag = fresh cx "ktag" in
      let tagv = fresh cx "tag" in
      let k_fields = fresh cx "kflds" in
      let fields = fresh cx "fields" in
      B.letcont sp k_pair [ pair ]
        (B.letcont sp k_tag [ tagv ]
           (B.letcont sp k_fields [ fields ]
              (take_fields cx sp fields 0 true (fun _ ->
                   bind_prim cx sp C.PEq
                     [ B.var sp tagv; B.int sp 0 ]
                     (fresh cx "isfalse") (fun is_false ->
                       B.if_ sp (B.var sp is_false)
                         (B.cont_app sp k [ B.bool sp false ])
                         (bind_prim cx sp C.PEq
                            [ B.var sp tagv; B.int sp 1 ]
                            (fresh cx "istrue") (fun is_true ->
                              B.if_ sp (B.var sp is_true)
                                (B.cont_app sp k [ B.bool sp true ])
                                (B.error sp "cir: bad bool tag"))))))
              (B.prim sp C.PSndPair [ B.var sp pair ] k_fields))
           (B.prim sp C.PFstPair [ B.var sp pair ] k_tag))
        (B.prim sp C.PUnConstrData [ dv ] k_pair)
  | IR.TInt | IR.TPosixTime ->
      expect_kind cx sp dv 3 "cir: expected integer Data" (fun () ->
          bind_prim cx sp C.PUnIData [ dv ] (fresh cx "n") (fun n ->
              B.cont_app sp k [ B.var sp n ]))
  | IR.TBytes -> decode_bytes cx sp dv None k
  | IR.THash28 -> decode_bytes cx sp dv (Some (true, 28)) k
  | IR.THash32 -> decode_bytes cx sp dv (Some (true, 32)) k
  | IR.TAssetName -> decode_bytes cx sp dv (Some (false, 32)) k
  | IR.TOption { some_tag; none_tag; _ } ->
      let k_pair = fresh cx "kpair" in
      let pair = fresh cx "pair" in
      let k_tag = fresh cx "ktag" in
      let tagv = fresh cx "tag" in
      let k_fields = fresh cx "kflds" in
      let fields = fresh cx "fields" in
      B.letcont sp k_pair [ pair ]
        (B.letcont sp k_tag [ tagv ]
           (B.letcont sp k_fields [ fields ]
              (bind_prim cx sp C.PEq
                 [ B.var sp tagv; B.int sp some_tag ]
                 (fresh cx "issome") (fun is_some ->
                   B.if_ sp (B.var sp is_some)
                     (check_list_len cx sp (B.var sp fields) 1 true
                        "cir: bad Some arity" (fun () ->
                          B.cont_app sp k [ dv ]))
                     (bind_prim cx sp C.PEq
                        [ B.var sp tagv; B.int sp none_tag ]
                        (fresh cx "isnone") (fun is_none ->
                          B.if_ sp (B.var sp is_none)
                            (check_list_len cx sp (B.var sp fields) 0 true
                               "cir: bad None arity" (fun () ->
                                 B.cont_app sp k [ dv ]))
                            (B.error sp "cir: bad option tag")))))
              (B.prim sp C.PSndPair [ B.var sp pair ] k_fields))
           (B.prim sp C.PFstPair [ B.var sp pair ] k_tag))
        (B.prim sp C.PUnConstrData [ dv ] k_pair)
  | IR.TList _ ->
      expect_kind cx sp dv 2 "cir: expected list Data" (fun () ->
          B.cont_app sp k [ dv ])
  | IR.TMap _ ->
      expect_kind cx sp dv 1 "cir: expected map Data" (fun () ->
          B.cont_app sp k [ dv ])
  | IR.TTuple ts ->
      expect_kind cx sp dv 2 "cir: expected tuple Data" (fun () ->
          bind_prim cx sp C.PUnListData [ dv ] (fresh cx "xs") (fun xs ->
              check_list_len cx sp (B.var sp xs) (List.length ts) true
                "cir: bad tuple arity" (fun () -> B.cont_app sp k [ dv ])))
  | IR.TRecord ({ constr_tag = ctag; fields = rfields; arity = rarr; _ } as _r) ->
      split_constr cx sp dv ctag "cir: bad record tag"
        (fun fields ->
          let n = List.length rfields in
          let exact = rarr = IR.Exact_arity in
          check_list_len cx sp (B.var sp fields) n exact
            "cir: bad record arity" (fun () -> B.cont_app sp k [ dv ]))
  | IR.TVariant ({ arms = varms; _ } as _v) ->
      let k_pair = fresh cx "kpair" in
      let pair = fresh cx "pair" in
      let k_tag = fresh cx "ktag" in
      let tagv = fresh cx "tag" in
      let k_fields = fresh cx "kflds" in
      let fields = fresh cx "fields" in
      B.letcont sp k_pair [ pair ]
        (B.letcont sp k_tag [ tagv ]
           (B.letcont sp k_fields [ fields ]
              (check_variant_shape cx sp varms tagv fields (fun () ->
                   B.cont_app sp k [ dv ]))
              (B.prim sp C.PSndPair [ B.var sp pair ] k_fields))
           (B.prim sp C.PFstPair [ B.var sp pair ] k_tag))
        (B.prim sp C.PUnConstrData [ dv ] k_pair)
  | IR.TOpaqueData -> B.cont_app sp k [ dv ]

(** Encode the value in variable [v] (of type [ty]) to canonical Plutus
    [Data], targeting [k]. Data-represented values pass through. *)
and encode_as cx sp ty v k =
  match ty with
  | IR.TUnit -> constr_data cx sp 0 [] k
  | IR.TBool ->
      B.if_ sp (B.var sp v)
        (constr_data cx sp 1 [] k)
        (constr_data cx sp 0 [] k)
  | IR.TInt | IR.TPosixTime ->
      bind_prim cx sp C.PIData [ B.var sp v ] (fresh cx "d") (fun d ->
          B.cont_app sp k [ B.var sp d ])
  | IR.TBytes | IR.THash28 | IR.THash32 | IR.TAssetName ->
      bind_prim cx sp C.PBData [ B.var sp v ] (fresh cx "d") (fun d ->
          B.cont_app sp k [ B.var sp d ])
  | IR.TOption _ | IR.TList _ | IR.TMap _ | IR.TTuple _ | IR.TRecord _
  | IR.TVariant _ | IR.TOpaqueData ->
      B.cont_app sp k [ B.var sp v ]

(* ------------------------------------------------------------------ *)
(* Expression lowering: calls, control, pure operators.               *)
(* ------------------------------------------------------------------ *)

(** Inline a helper call: lower arguments left to right, then lower the
    helper body with parameters bound. Helpers are acyclic (validated),
    so inlining terminates. *)
let lower_call (lower : lower_fn) (ltv : ltv_fn) cx env sp f args k =
  match IR.find_fn cx.prog f with
  | None -> fail_l sp "CIR-E-LOWER" ("unknown helper '" ^ f ^ "'")
  | Some decl ->
      let rec lower_args params args env_acc next =
        match (params, args) with
        | [], [] -> next env_acc
        | (p, pt) :: ps, a :: rest ->
            ltv cx env a (fun av ->
                B.let_ sp p (B.var sp av)
                  (lower_args ps rest ((p, (pt, p)) :: env_acc) next))
        | _ -> fail_l sp "CIR-E-LOWER" "helper arity drift after validate"
      in
      lower_args decl.IR.fn_params args env (fun env' ->
          lower cx env' decl.IR.fn_body k)

let lower_if (lower : lower_fn) (ltv : ltv_fn) cx env sp c t f k =
  ltv cx env c (fun cv ->
      B.if_ sp (B.var sp cv) (lower cx env t k) (lower cx env f k))

(** Equality targeting [k]: type-directed (Data → equalsData,
    bytes → equalsByteString, int → PEq, bool via case split). *)
let lower_eq cx sp ta a_term tb b_term k =
  if IR.is_data_ty ta && IR.is_data_ty tb then
    bind_prim cx sp C.PEqualsData [ a_term; b_term ] (fresh cx "eq")
      (fun eq -> B.cont_app sp k [ B.var sp eq ])
  else if IR.is_bytes_like ta && IR.is_bytes_like tb then
    bind_prim cx sp C.PEqualsByteString [ a_term; b_term ] (fresh cx "eq")
      (fun eq -> B.cont_app sp k [ B.var sp eq ])
  else if IR.is_int_like ta && IR.is_int_like tb then
    bind_prim cx sp C.PEq [ a_term; b_term ] (fresh cx "eq") (fun eq ->
        B.cont_app sp k [ B.var sp eq ])
  else if ta = IR.TBool && tb = IR.TBool then
    B.if_ sp a_term
      (B.cont_app sp k [ b_term ])
      (bind_prim cx sp C.PEq [ b_term; B.bool sp false ] (fresh cx "n")
         (fun n ->
           B.if_ sp (B.var sp n)
             (B.cont_app sp k [ B.bool sp false ])
             (B.cont_app sp k [ B.bool sp true ])))
  else if ta = IR.TUnit && tb = IR.TUnit then
    B.cont_app sp k [ B.bool sp true ]
  else fail_l sp "CIR-E-LOWER" "equality over mismatched representations"

let lower_unop (_lower : lower_fn) (ltv : ltv_fn) cx env sp op a k =
  match op with
  | IR.Neg ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PSub [ B.int sp 0; B.var sp av ] (fresh cx "n")
            (fun n -> B.cont_app sp k [ B.var sp n ]))
  | IR.Not ->
      ltv cx env a (fun av ->
          B.if_ sp (B.var sp av)
            (B.cont_app sp k [ B.bool sp false ])
            (B.cont_app sp k [ B.bool sp true ]))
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
  | IR.EncodeData ty ->
      ltv cx env a (fun av -> encode_as cx sp ty av k)
  | IR.DecodeData ty ->
      ltv cx env a (fun av -> decode_as cx sp ty av k)
  | IR.SerialiseData ->
      ltv cx env a (fun av ->
          bind_prim cx sp C.PSerialiseData [ B.var sp av ] (fresh cx "s")
            (fun s -> B.cont_app sp k [ B.var sp s ]))

let lower_cmp cx sp op a_term b_term k =
  match op with
  | `Lt ->
      bind_prim cx sp C.PLt [ a_term; b_term ] (fresh cx "c") (fun c ->
          B.cont_app sp k [ B.var sp c ])
  | `Lte ->
      bind_prim cx sp C.PLt [ b_term; a_term ] (fresh cx "gt") (fun gt ->
          B.if_ sp (B.var sp gt)
            (B.cont_app sp k [ B.bool sp false ])
            (B.cont_app sp k [ B.bool sp true ]))
  | `Gt ->
      bind_prim cx sp C.PLt [ b_term; a_term ] (fresh cx "c") (fun c ->
          B.cont_app sp k [ B.var sp c ])
  | `Gte ->
      bind_prim cx sp C.PLt [ a_term; b_term ] (fresh cx "gt") (fun gt ->
          B.if_ sp (B.var sp gt)
            (B.cont_app sp k [ B.bool sp false ])
            (B.cont_app sp k [ B.bool sp true ]))

let lower_binop (lower : lower_fn) (ltv : ltv_fn) cx env sp op a b k =
  match op with
  | IR.And ->
      ltv cx env a (fun av ->
          B.if_ sp (B.var sp av)
            (lower cx env b k)
            (B.cont_app sp k [ B.bool sp false ]))
  | IR.Or ->
      ltv cx env a (fun av ->
          B.if_ sp (B.var sp av)
            (B.cont_app sp k [ B.bool sp true ])
            (lower cx env b k))
  | IR.Eq | IR.Neq ->
      let ta = tyof cx env a in
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              let k_eq = fresh cx "keq" in
              let eqv = fresh cx "eq" in
              B.letcont sp k_eq [ eqv ]
                (if op = IR.Eq then B.cont_app sp k [ B.var sp eqv ]
                 else
                   B.if_ sp (B.var sp eqv)
                     (B.cont_app sp k [ B.bool sp false ])
                     (B.cont_app sp k [ B.bool sp true ]))
                (lower_eq cx sp ta (B.var sp av) (tyof cx env b)
                   (B.var sp bv) k_eq)))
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
      let prim =
        match op with
        | IR.BitAnd -> C.PAndByteString
        | IR.BitOr -> C.POrByteString
        | _ -> C.PXorByteString
      in
      ltv cx env a (fun av ->
          ltv cx env b (fun bv ->
              bind_prim cx sp prim [ B.var sp av; B.var sp bv ]
                (fresh cx "bs") (fun bs -> B.cont_app sp k [ B.var sp bs ])))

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

(* ------------------------------------------------------------------ *)
(* Expression lowering: records and variants.                         *)
(* ------------------------------------------------------------------ *)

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

(** Bind decoded arm fields to their source names, then continue. *)
let rec bind_decoded_fields cx sp fvs tys binders env next =
  match (fvs, tys, binders) with
  | [], [], [] -> next env
  | fv :: fs, (_, ft) :: ts, (bn, _bt) :: bs ->
      let kd = fresh cx "kd" in
      let dv = fresh cx "dv" in
      B.letcont sp kd [ dv ]
        (B.let_ sp bn (B.var sp dv)
           (bind_decoded_fields cx sp fs ts bs ((bn, (ft, bn)) :: env) next))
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
  ltv cx env r (fun rv ->
      match tag_opt with
      | Some tag ->
          split_constr cx sp (B.var sp rv) tag "cir: bad record project"
            (fun fields ->
              take_fields cx sp fields (i + 1) false (fun taken ->
                  match List.rev taken with
                  | fv :: _ ->
                      let kd = fresh cx "kd" in
                      let dv = fresh cx "dv" in
                      B.letcont sp kd [ dv ]
                        (decode_as cx sp ft dv k)
                        (B.cont_app sp kd [ B.var sp fv ])
                  | [] -> fail_l sp "CIR-E-LOWER" "project drift"))
      | None ->
          expect_kind cx sp (B.var sp rv) 2 "cir: bad tuple project"
            (fun () ->
              bind_prim cx sp C.PUnListData [ B.var sp rv ] (fresh cx "xs")
                (fun xs ->
                  take_fields cx sp xs (i + 1) false (fun taken ->
                      match List.rev taken with
                      | fv :: _ ->
                          let kd = fresh cx "kd" in
                          let dv = fresh cx "dv" in
                          B.letcont sp kd [ dv ]
                            (decode_as cx sp ft dv k)
                            (B.cont_app sp kd [ B.var sp fv ])
                      | [] -> fail_l sp "CIR-E-LOWER" "project drift"))))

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

let lower_match (lower : lower_fn) (ltv : ltv_fn) cx env sp s arms k =
  let st = tyof cx env s in
  ltv cx env s (fun sv ->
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
                | [] -> B.error sp "cir: match failure"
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
                           (B.error sp "cir: bad option tag"))))
          | _ -> fail_l sp "CIR-E-LOWER" "match drift after validate"))

(* ------------------------------------------------------------------ *)
(* Expression lowering: single-pass tail-recursive folds.              *)
(* ------------------------------------------------------------------ *)

(** Z-combinator application: [fix (lambda self. lambda x1. ... body)]. *)
let fix_app self params body =
  let lam v b = C.TApp (C.TValue (C.VBuiltin "lambda"), [ C.TVar v; b ]) in
  let rec wrap vs b =
    match vs with
    | [] -> b
    | v :: rest -> lam v (wrap rest b)
  in
  C.TApp (C.TValue (C.VBuiltin "fix"), [ wrap (self :: params) body ])

(** Materialize a collection to a [List Data] variable, then continue.
    [next] receives the bound list variable name. *)
let with_fold_list (lower : lower_fn) (ltv : ltv_fn) cx env sp coll next =
  ignore lower;
  match coll with
  | IR.TxInputs -> next "cir_inputs"
  | IR.TxRefInputs -> next "cir_refinputs"
  | IR.TxOutputs -> next "cir_outputs"
  | IR.TxSignatories -> next "cir_signatories"
  | IR.TxCerts -> next "cir_certs"
  | IR.TxProposals -> next "cir_proposals"
  | IR.TxMintFlattened -> next "cir_mint_flat"
  | IR.TxWithdrawals | IR.TxVotes ->
      let mapv =
        match coll with
        | IR.TxWithdrawals -> "cir_tx_6"
        | _ -> "cir_tx_12"
      in
      expect_kind cx sp (B.var sp mapv) 1 "cir: expected map field"
        (fun () ->
          bind_prim cx sp C.PUnMapData [ B.var sp mapv ] (fresh cx "pairs")
            (fun pairs -> next pairs))
  | IR.UserList e ->
      ltv cx env e (fun dv ->
          expect_kind cx sp (B.var sp dv) 2 "cir: UserList is not a list"
            (fun () ->
              bind_prim cx sp C.PUnListData [ B.var sp dv ] (fresh cx "xs")
                (fun xs -> next xs)))

(** Decode a loop head cell into the element variable [evv]. *)
let bind_fold_elem cx sp coll hdv evv next =
  match coll with
  | IR.TxSignatories ->
      bind_prim cx sp C.PUnBData [ B.var sp hdv ] evv (fun _ -> next ())
  | IR.TxWithdrawals | IR.TxVotes ->
      bind_prim cx sp C.PFstPair [ B.var sp hdv ] evv (fun _ -> next ())
  | _ ->
      B.let_ sp evv (B.var sp hdv) (next ())

let fold_elem_ty cx env coll =
  match coll with
  | IR.UserList e -> (
      match tyof cx env e with
      | IR.TList t -> t
      | IR.TOpaqueData -> IR.TOpaqueData
      | _ -> fail_l (IR.span_of_expr e) "CIR-E-LOWER" "UserList element drift")
  | c -> IR.collection_elem_ty c

let lower_fold (lower : lower_fn) (ltv : ltv_fn) cx env sp
    (s : IR.fold_spec) k =
  let elem_ty = fold_elem_ty cx env s.IR.fold_coll in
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
                       bind_fold_elem cx sp s.IR.fold_coll hdv evv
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
                            (B.error sp "cir: findUnique: no match")
                            (B.error sp "cir: findUnique: not unique")))))
              (bind_prim cx sp C.PHeadList [ B.var sp xsv ] (fresh cx "hd")
                 (fun hdv ->
                   bind_prim cx sp C.PTailList [ B.var sp xsv ]
                     (fresh cx "tl") (fun tlv ->
                       bind_fold_elem cx sp s.IR.find_coll hdv evv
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
    [pol_d]/[tok_d] are [BData] key terms; [next] receives the integer
    quantity as a term. *)
let with_asset_qty cx sp value_var pol_d tok_d next =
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
                            (fresh cx "q") (fun q -> next (B.var sp q)))
                        (fun () -> next (B.int sp 0)))))
            (fun () -> next (B.int sp 0))))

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

let lower_txout_proj (lower : lower_fn) (ltv : ltv_fn) cx env sp proj txout
    k =
  ignore lower;
  ltv cx env txout (fun txv ->
      split_constr cx sp (B.var sp txv) 0 "cir: bad TxOut" (fun fields ->
          take_fields cx sp fields 4 true (fun taken ->
              match taken with
              | [ addr; value; datum; _refscript ] -> (
                  match proj with
                  | IR.OutPaymentPkh ->
                      with_credential_hash cx sp addr 0
                        "cir: not a key address" (fun pkh ->
                          decode_as cx sp IR.TBytes pkh k)
                  | IR.OutScriptHash ->
                      with_credential_hash cx sp addr 1
                        "cir: not a script address" (fun h ->
                          decode_as cx sp IR.THash28 h k)
                  | IR.OutPaysPkh who | IR.OutPaysScript who ->
                      let want =
                        match proj with IR.OutPaysPkh _ -> 0 | _ -> 1
                      in
                      ltv cx env who (fun wv ->
                          split_constr cx sp (B.var sp addr) 0
                            "cir: bad Address" (fun afields ->
                              take_fields cx sp afields 2 true (fun at ->
                                  match at with
                                  | [ cred; _stake ] ->
                                      with_constr_parts cx sp
                                        (B.var sp cred)
                                        (fun ctag cfields ->
                                          bind_prim cx sp C.PEq
                                            [ B.var sp ctag; B.int sp want ]
                                            (fresh cx "kindok")
                                            (fun kind_ok ->
                                              B.if_ sp (B.var sp kind_ok)
                                                (take_fields cx sp cfields
                                                   1 true (fun ct ->
                                                     match ct with
                                                     | [ h ] ->
                                                         let kh =
                                                           fresh cx "kh"
                                                         in
                                                         let hb =
                                                           fresh cx "hb"
                                                         in
                                                         B.letcont sp kh
                                                           [ hb ]
                                                           (bind_prim cx sp
                                                              C.PEqualsByteString
                                                              [
                                                                B.var sp hb;
                                                                B.var sp wv;
                                                              ]
                                                              (fresh cx "heq")
                                                              (fun heq ->
                                                                B.cont_app
                                                                  sp k
                                                                  [
                                                                    B.var sp
                                                                      heq;
                                                                  ]))
                                                           (decode_as cx sp
                                                              IR.TBytes h kh)
                                                     | _ ->
                                                         fail_l sp
                                                           "CIR-E-LOWER"
                                                           "credential drift"))
                                                (B.cont_app sp k
                                                   [ B.bool sp false ])))
                                  | _ ->
                                      fail_l sp "CIR-E-LOWER"
                                        "address drift")))
                  | IR.OutAddressData -> B.cont_app sp k [ B.var sp addr ]
                  | IR.OutLovelace ->
                      with_bdata_const cx sp Bytes.empty (fun ada ->
                          with_asset_qty cx sp value ada ada (fun qty ->
                              B.cont_app sp k [ qty ]))
                  | IR.OutAsset { policy; token } ->
                      ltv cx env policy (fun pv ->
                          ltv cx env token (fun tv ->
                              bind_prim cx sp C.PBData [ B.var sp pv ]
                                (fresh cx "pkd") (fun pkd ->
                                  bind_prim cx sp C.PBData [ B.var sp tv ]
                                    (fresh cx "tkd") (fun tkd ->
                                      with_asset_qty cx sp value
                                        (B.var sp pkd) (B.var sp tkd)
                                        (fun qty ->
                                          B.cont_app sp k [ qty ])))))
                  | IR.OutInlineDatum ->
                      split_constr cx sp (B.var sp datum) 2
                        "cir: no inline datum" (fun dfields ->
                          take_fields cx sp dfields 1 true (fun taken2 ->
                              match taken2 with
                              | [ d ] -> B.cont_app sp k [ B.var sp d ]
                              | _ -> fail_l sp "CIR-E-LOWER" "datum drift"))
                  | IR.OutHasInlineDatum ->
                      with_constr_parts cx sp (B.var sp datum)
                        (fun dtag _dfields ->
                          bind_prim cx sp C.PEq
                            [ B.var sp dtag; B.int sp 2 ]
                            (fresh cx "isinline") (fun is_inline ->
                              B.if_ sp (B.var sp is_inline)
                                (B.cont_app sp k [ B.bool sp true ])
                                (B.cont_app sp k [ B.bool sp false ]))))
              | _ -> fail_l sp "CIR-E-LOWER" "TxOut shape drift")))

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
             (B.error sp "cir: own input not found"))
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
        (B.error sp "cir: require failed"))

(** Exact Plutus V3 interval-bound fence over the hoisted validity range.
    Infinite bounds on the constrained side are [false]; a non-0/1
    closure flag is a hard error (fail closed). *)
let rec lower_fence (lower : lower_fn) (ltv : ltv_fn) cx env sp fence
    deadline k =
  ignore lower;
  ltv cx env deadline (fun dv ->
      split_constr cx sp (B.var sp "cir_tx_7") 0 "cir: bad interval"
        (fun bounds ->
          take_fields cx sp bounds 2 true (fun taken ->
              match taken with
              | [ lb; ub ] ->
                  let bound_var =
                    match fence with
                    | IR.StartsAtOrAfter | IR.StartsAfter -> lb
                    | IR.EndsBefore | IR.EndsAtOrBefore -> ub
                  in
                  with_constr_parts cx sp (B.var sp bound_var)
                    (fun _bext bfields ->
                      take_fields cx sp bfields 2 true (fun btaken ->
                          match btaken with
                          | [ ext; clo ] ->
                              with_constr_parts cx sp (B.var sp clo)
                                (fun clotag clofields ->
                                  take_fields cx sp clofields 0 true
                                    (fun _ ->
                                      bind_prim cx sp C.PEq
                                        [ B.var sp clotag; B.int sp 1 ]
                                        (fresh cx "isclosed")
                                        (fun is_closed ->
                                          B.if_ sp (B.var sp is_closed)
                                            (fence_result cx sp fence
                                               (B.var sp dv) ext true k)
                                            (bind_prim cx sp C.PEq
                                               [ B.var sp clotag; B.int sp 0 ]
                                               (fresh cx "isopen")
                                               (fun is_open ->
                                                 B.if_ sp
                                                   (B.var sp is_open)
                                                   (fence_result cx sp fence
                                                      (B.var sp dv) ext
                                                      false k)
                                                   (B.error sp
                                                      "cir: bad closure \
                                                       flag"))))))
                          | _ -> fail_l sp "CIR-E-LOWER" "bound drift"))
              | _ -> fail_l sp "CIR-E-LOWER" "interval drift")))

(** Fence outcome given the deadline var [dv], the extended-bound Data var
    [ext], and the decoded closure flag. *)
and fence_result cx sp fence dv ext closed k =
  with_constr_parts cx sp (B.var sp ext) (fun exttag extfields ->
      bind_prim cx sp C.PEq [ B.var sp exttag; B.int sp 0 ]
        (fresh cx "isneg") (fun is_neg ->
          B.if_ sp (B.var sp is_neg)
            (B.cont_app sp k [ B.bool sp false ])
            (bind_prim cx sp C.PEq
               [ B.var sp exttag; B.int sp 1 ]
               (fresh cx "isfin") (fun is_fin ->
                 B.if_ sp (B.var sp is_fin)
                   (take_fields cx sp extfields 1 true (fun taken ->
                        match taken with
                        | [ tdv ] ->
                            bind_prim cx sp C.PUnIData [ B.var sp tdv ]
                              (fresh cx "t") (fun tv ->
                                finite_fence cx sp fence dv
                                  (B.var sp tv) closed k)
                        | _ -> fail_l sp "CIR-E-LOWER" "finite drift"))
                   (bind_prim cx sp C.PEq
                      [ B.var sp exttag; B.int sp 2 ]
                      (fresh cx "ispos") (fun is_pos ->
                        B.if_ sp (B.var sp is_pos)
                          (B.cont_app sp k [ B.bool sp false ])
                          (B.error sp "cir: bad extended")))))))

(** Finite-bound comparison for [fence]: [dv] is the deadline integer
    term, [tv] the bound integer term. *)
and finite_fence cx sp fence dv tv closed k =
  let closed_term = B.bool sp closed in
  match fence with
  | IR.StartsAtOrAfter ->
      bind_prim cx sp C.PLt [ dv; tv ] (fresh cx "gt") (fun gt ->
          B.if_ sp (B.var sp gt)
            (B.cont_app sp k [ B.bool sp true ])
            (bind_prim cx sp C.PEq [ tv; dv ] (fresh cx "eq") (fun eq ->
                B.if_ sp (B.var sp eq)
                  (B.cont_app sp k [ closed_term ])
                  (B.cont_app sp k [ B.bool sp false ]))))
  | IR.StartsAfter ->
      bind_prim cx sp C.PLt [ dv; tv ] (fresh cx "gt") (fun gt ->
          B.if_ sp (B.var sp gt)
            (B.cont_app sp k [ B.bool sp true ])
            (bind_prim cx sp C.PEq [ tv; dv ] (fresh cx "eq") (fun eq ->
                B.if_ sp (B.var sp eq)
                  (B.if_ sp closed_term
                     (B.cont_app sp k [ B.bool sp false ])
                     (B.cont_app sp k [ B.bool sp true ]))
                  (B.cont_app sp k [ B.bool sp false ]))))
  | IR.EndsBefore ->
      bind_prim cx sp C.PLt [ tv; dv ] (fresh cx "lt") (fun lt ->
          B.if_ sp (B.var sp lt)
            (B.cont_app sp k [ B.bool sp true ])
            (bind_prim cx sp C.PEq [ tv; dv ] (fresh cx "eq") (fun eq ->
                B.if_ sp (B.var sp eq)
                  (B.if_ sp closed_term
                     (B.cont_app sp k [ B.bool sp false ])
                     (B.cont_app sp k [ B.bool sp true ]))
                  (B.cont_app sp k [ B.bool sp false ]))))
  | IR.EndsAtOrBefore ->
      bind_prim cx sp C.PLt [ tv; dv ] (fresh cx "lt") (fun lt ->
          B.if_ sp (B.var sp lt)
            (B.cont_app sp k [ B.bool sp true ])
            (bind_prim cx sp C.PEq [ tv; dv ] (fresh cx "eq") (fun eq ->
                B.if_ sp (B.var sp eq)
                  (B.cont_app sp k [ closed_term ])
                  (B.cont_app sp k [ B.bool sp false ]))))

(* ------------------------------------------------------------------ *)
(* Decode-once preamble: each needed ScriptContext/TxInfo/ScriptInfo   *)
(* projection is bound once at validator entry.                       *)
(* ------------------------------------------------------------------ *)

let tx_field_var i = Printf.sprintf "cir_tx_%d" i

let any_tx nd =
  nd.n_inputs || nd.n_refinputs || nd.n_outputs || nd.n_signatories
  || nd.n_range || nd.n_mint || nd.n_certs || nd.n_wdrl || nd.n_votes
  || nd.n_props

(** [nth_of fields_var idx x next]: bind [x] to field [idx]. *)
let nth_of cx sp fields_var idx x next =
  take_fields cx sp fields_var (idx + 1) false (fun taken ->
      match List.rev taken with
      | fv :: _ -> B.let_ sp x (B.var sp fv) (next ())
      | [] -> fail_l sp "CIR-E-LOWER" "preamble field drift")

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
                                           let k_in = fresh cx "kin" in
                                           let acc_mid =
                                             fresh cx "accmid"
                                           in
                                           B.letcont sp k_in [ acc_mid ]
                                             (C.TApp
                                                ( C.TVar outer,
                                                  [
                                                    B.var sp otl;
                                                    B.var sp acc_mid;
                                                  ] ))
                                             (C.TApp
                                                ( C.TVar inner_loopv,
                                                  [
                                                    B.var sp ips;
                                                    B.var sp oacc;
                                                    B.var sp polv;
                                                  ] ))))))))))
          in
          let outer_loopv = fresh cx "outer" in
          let nilv = fresh cx "nil" in
          bind_prim cx sp C.PMkNilData [ B.unit sp ] nilv (fun _ ->
              B.let_ sp outer_loopv (fix_app outer [ oxs; oacc ] outer_walk)
                (B.let_ sp inner_loopv
                   (fix_app inner [ ixs; iacc; poli ] inner_walk)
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
                 check_list_len cx sp (B.var sp sifields) arity true
                   "cir: bad purpose payload" (fun () ->
                     B.let_ sp "cir_si_fields" (B.var sp sifields) inner))));
  (* Mint flattening (needs cir_tx_4). *)
  if nd.n_mint then wrap (fun inner -> bind_mint_flat cx sp (fun () -> inner));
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
  (* Raw tx field Datas (need txinfo fields). *)
  let need_field flag idx =
    if flag then
      wrap (fun inner ->
          nth_of cx sp "cir_txinfo_fields" idx (tx_field_var idx)
            (fun () -> inner))
  in
  need_field nd.n_props 13;
  need_field nd.n_votes 12;
  need_field nd.n_signatories 8;
  need_field nd.n_range 7;
  need_field nd.n_wdrl 6;
  need_field nd.n_certs 5;
  need_field nd.n_mint 4;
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
          B.let_ sp x (B.var sp bv)
            (lower_expr cx ((x, (ty, x)) :: env) body k))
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
  | IR.EOwnTxOutRef _ -> B.cont_app sp k [ B.var sp "cir_ownref" ]
  | IR.EOwnScriptHash _ -> lower_own_script_hash cx sp k
  | IR.EDatum (ty, _) -> decode_as cx sp ty "cir_datum_raw" k
  | IR.ERedeemer (ty, _) -> decode_as cx sp ty "cir_redeemer_raw" k
  | IR.EScriptSubject _ -> B.cont_app sp k [ B.var sp "cir_subject" ]
  | IR.EValidTime _ -> B.cont_app sp k [ B.var sp "cir_tx_7" ]
  | IR.EFence (fence, d, _) ->
      lower_fence lower_expr lower_to_var cx env sp fence d k
  | IR.ETxOutProj (p, t, _) ->
      lower_txout_proj lower_expr lower_to_var cx env sp p t k
  | IR.EFold (s, _) -> lower_fold lower_expr lower_to_var cx env sp s k
  | IR.EFindUnique (s, _) ->
      lower_find_unique lower_expr lower_to_var cx env sp s k
  | IR.ERequire (c, _) -> lower_require lower_expr lower_to_var cx env sp c k
  | IR.EReject (_, msg, _) -> B.error sp msg

and lower_to_var cx env e next =
  let sp = IR.span_of_expr e in
  let k = fresh cx "kv" in
  let x = fresh cx "v" in
  B.letcont sp k [ x ] (next x) (lower_expr cx env e k)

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
  List.iter (fun n -> add n start) prog.IR.script_params;
  add "cir_ctx" start;
  let rec go e =
    match e with
    | IR.EInt _ | IR.EBytes _ | IR.EBool _ | IR.EUnit _ | IR.EVar _
    | IR.EOwnTxOutRef _ | IR.EOwnScriptHash _ | IR.EDatum _ | IR.ERedeemer _
    | IR.EScriptSubject _ | IR.EValidTime _ | IR.EReject _ ->
        ()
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
    | IR.ETxOutProj (p, e, _) -> (
        go e;
        match p with
        | IR.OutAsset { policy; token } -> go policy; go token
        | IR.OutPaysPkh x | IR.OutPaysScript x -> go x
        | _ -> ())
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

let source_map_locs_of prog : BI.source_map_locs =
  let binders = collect_binders prog in
  {
    loc_map = binders;
    use_locs = binders;
    use_site_names = List.map fst binders;
    output_file = prog.IR.prog_name ^ ".uplc";
  }

let lower_program prog =
  match IR.validate prog with
  | Error ds -> Error ds
  | Ok () -> (
      try
        let cx = mk_ctx prog in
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
        let env0 =
          List.map
            (fun n -> (n, (IR.TOpaqueData, n)))
            prog.IR.script_params
        in
        let kf = fresh cx "kfinal" in
        let uv = fresh cx "u" in
        let body_cps =
          B.letcont sp0 kf [ uv ]
            (B.halt sp0 (B.unit sp0))
            (lower_expr cx env0 prog.IR.body kf)
        in
        let full = with_preamble cx sp0 nd body_cps in
        let params = prog.IR.script_params @ [ "cir_ctx" ] in
        Ok (B.program ~name:prog.IR.prog_name ~params ~body:full ())
      with Lower_error d -> Error [ d ])

let compile ?requested_optimization ?params config prog =
  match IR.validate prog with
  | Error ds -> Error ds
  | Ok () ->
      let declared = prog.IR.script_params in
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
          (match lower_program prog with
          | Error ds -> Error ds
          | Ok cps ->
              let input : BI.t =
                {
                  program = cps;
                  source_files =
                    [ { path = prog.IR.source_path; content = None } ];
                  field_strategy = BI.No_fields;
                  language_id = "cardano-ir";
                  language_version = "1";
                  purpose = prog.IR.purpose;
                  source_map_locs = Some (source_map_locs_of prog);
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
