(** AdaBasic declaration checker and static-flow analyses.

    Resolves the declaration part of a parsed [CONTRACT] (types, enums,
    choices, constants, helper signatures, validators) into a global
    environment of [Cardano_ir] types, and provides the structural analyses
    the lowering relies on: termination of blocks, presence of early exits,
    and the set of outer variables a block assigns. Everything is
    compositional: user schemas are arbitrary [TYPE]/[CHOICE]/[ENUM]
    declarations, never fixed policy shapes. *)

open Basic_ast
module IR = Cabol_backend.Cardano_ir
module D = Cabol_backend.Diagnostic
module SC = Cabol_kernel.Script_context

exception Check_error of D.t

let language_id = Basic_lex.language_id

let diag ~code ~message loc =
  D.error ~code ~message ~primary:loc ~origin:D.Typing ~language_id ()

let fail ~code loc message = raise (Check_error (diag ~code ~message loc))

(** Value type: the [Cardano_ir] type plus how the surface sees it. *)
type tag =
  | Plain
  | TxOutT  (** opaque TxOut [Data]; supports [.Lovelace], [OUTPUT_*] *)
  | DataAs of IR.ty
      (** opaque [Data] carrying the type it was announced as
          ([OUTPUT_INLINE_DATUM(Out, T)]); decoded on projection/match *)

type vty = { ir : IR.ty; tag : tag }

let plain ir = { ir; tag = Plain }
let opaque = plain IR.TOpaqueData

(** The mint entry the flattened mint view yields. *)
let mint_entry_ty =
  IR.TRecord
    {
      name = "MintEntry";
      constr_tag = 0;
      arity = IR.Exact_arity;
      fields =
        [ ("Policy", IR.THash28); ("Token", IR.TAssetName);
          ("Quantity", IR.TInt) ];
    }

(** View (ledger collection) types: static, specialised per call. *)
let view_kinds : (string * (IR.collection * vty)) list =
  [
    ("txoutlist", (IR.TxOutputs, { ir = IR.TOpaqueData; tag = TxOutT }));
    ("txinlist", (IR.TxInputs, opaque));
    ("txrefinlist", (IR.TxRefInputs, opaque));
    ("signerlist", (IR.TxSignatories, plain IR.TBytes));
    ("mintlist", (IR.TxMintFlattened,
                  { ir = IR.TOpaqueData; tag = DataAs mint_entry_ty }));
    ("certlist", (IR.TxCerts, opaque));
    ("proposallist", (IR.TxProposals, opaque));
    ("withdrawallist",
     (IR.TxWithdrawals, plain (IR.TTuple [ IR.TOpaqueData; IR.TInt ])));
    ("redeemerlist",
     (IR.TxRedeemers,
      plain (IR.TTuple [ IR.TOpaqueData; IR.TOpaqueData ])));
    ("datumlist",
     (IR.TxDatums, plain (IR.TTuple [ IR.THash32; IR.TOpaqueData ])));
  ]

let kind_of_coll = function
  | IR.TxOutputs -> "txoutlist"
  | IR.TxInputs -> "txinlist"
  | IR.TxRefInputs -> "txrefinlist"
  | IR.TxSignatories -> "signerlist"
  | IR.TxMintFlattened -> "mintlist"
  | IR.TxCerts -> "certlist"
  | IR.TxProposals -> "proposallist"
  | IR.TxWithdrawals -> "withdrawallist"
  | IR.TxVotes -> "votelist"
  | IR.TxRedeemers -> "redeemerlist"
  | IR.TxDatums -> "datumlist"
  | IR.UserList _ -> "userlist"

(** Surface types resolved to a value type or a view type. *)
type resolved =
  | RVal of vty
  | RView of string
  | RCallback of IR.ty list * IR.ty  (** [CALLBACK(args) AS ret] *)

type ctor =
  | CRecord of IR.ty
  | CArm of { variant : IR.ty; arm : IR.variant_arm }

type fn_info = {
  fi_name : string;
  fi_params : param list;
  fi_ret : tyref option;
  fi_body : stmt list;
  fi_loc : loc;
}

type validator = {
  vname : string;
  vpurpose : SC.purpose option;
  vmulti : bool;
  vctx : string;
  vparams : param list;
  vbody : stmt list;
  vloc : loc;
}

type genv = {
  filename : string;
  cname : string;
  lenient : bool;
  checks : Cabol_common.Check_policy.source_directive list;
  types : (string, vty) Hashtbl.t;
  ctors : (string, ctor) Hashtbl.t;
  consts : (string, tyref * expr * loc) Hashtbl.t;
  const_visiting : (string, unit) Hashtbl.t;
  funs : (string, fn_info) Hashtbl.t;
  fun_order : string list;
  validators : validator list;
}

let builtin_types : (string * vty) list =
  let i = plain IR.TInt in
  [
    ("integer", i); ("lovelace", i); ("posixtime", i);
    ("boolean", plain IR.TBool); ("unit", plain IR.TUnit);
    ("bytestring", plain IR.TBytes);
    ("paymentkeyhash", plain IR.THash28); ("scripthash", plain IR.THash28);
    ("policyid", plain IR.THash28); ("assetname", plain IR.TAssetName);
    ("txid", plain IR.THash32); ("txout", { ir = IR.TOpaqueData; tag = TxOutT });
    ("credential", opaque); ("data", opaque);
    ("g1element", plain IR.TBlsG1); ("g2element", plain IR.TBlsG2);
    ("mlresult", plain IR.TBlsMlResult);
    ("mintentry", plain mint_entry_ty);
  ]

let drift_types = [ "variant"; "object" ]

let rec resolve_type (g : genv) (t : tyref) : resolved =
  match t with
  | TyName (n, loc) -> (
      let k = norm n in
      if List.mem k drift_types then
        fail ~code:"ABAS-E2308" loc
          (Printf.sprintf
             "'%s' is an untyped Variant; AdaBasic has no implicit \
              coercions: declare a TYPE/CHOICE/ENUM or a scalar type" n);
      match Hashtbl.find_opt g.types k with
      | Some v -> RVal v
      | None ->
          if List.mem_assoc k view_kinds then RView k
          else
            fail ~code:"ABAS-E2202" loc
              (Printf.sprintf
                 "unknown type '%s' (types must be declared before use)" n))
  | TyList (el, _) ->
      RVal (plain (IR.TList (value_type g el)))
  | TyOption (el, _) ->
      RVal
        (plain (IR.TOption { some_tag = 0; none_tag = 1; elem = value_type g el }))
  | TyMap (k, v, _) ->
      RVal (plain (IR.TMap { key = value_type g k; value = value_type g v }))
  | TyCallback (ats, rt, _) ->
      RCallback (List.map (value_type g) ats, value_type g rt)

and value_type g t =
  match resolve_type g t with
  | RVal v -> v.ir
  | RView k ->
      let loc =
        match t with
        | TyName (_, l)
        | TyList (_, l)
        | TyOption (_, l)
        | TyMap (_, _, l)
        | TyCallback (_, _, l) ->
            l
      in
      fail ~code:"ABAS-E2203" loc
        (Printf.sprintf
           "'%s' is a ledger view type: it can only be a FUNCTION/SUB \
            parameter or a DIM initialised from a Ctx view" k)
  | RCallback _ ->
      let loc =
        match t with
        | TyName (_, l)
        | TyList (_, l)
        | TyOption (_, l)
        | TyMap (_, _, l)
        | TyCallback (_, _, l) ->
            l
      in
      fail ~code:"ABAS-E2203" loc
        "a CALLBACK type is not a value: it can only be a FUNCTION/SUB \
         parameter (pass AddressOf Name or a function name)"

(** Resolve a surface type to a value type (views are an error). *)
let resolve_val g t = { ir = value_type g t; tag = Plain }

let purpose_of = function
  | "SPENDING" -> SC.Spending
  | "MINTING" -> SC.Minting
  | "CERTIFYING" -> SC.Certifying
  | "REWARDING" -> SC.Rewarding
  | "VOTING" -> SC.Voting
  | _ -> SC.Proposing

(* ---------------------------------------------------------------- *)
(* Declarations.                                                     *)
(* ---------------------------------------------------------------- *)

let build ~filename (c : contract) : (genv, D.t list) result =
  let errors = ref [] in
  let g =
    {
      filename;
      cname = c.cname;
      lenient = c.lenient;
      checks = c.checks;
      types = Hashtbl.create 16;
      ctors = Hashtbl.create 16;
      consts = Hashtbl.create 16;
      const_visiting = Hashtbl.create 16;
      funs = Hashtbl.create 16;
      fun_order =
        List.filter_map
          (function Function { name; _ } -> Some (norm name) | _ -> None)
          c.decls;
      validators = [];
    }
  in
  List.iter (fun (n, v) -> Hashtbl.replace g.types n v) builtin_types;
  let guard f = try f () with Check_error d -> errors := d :: !errors in
  let declared = Hashtbl.create 16 in
  let claim name loc =
    let k = norm name in
    if Hashtbl.mem declared k then
      fail ~code:"ABAS-E2201" loc (Printf.sprintf "'%s' is already declared" name);
    Hashtbl.replace declared k ()
  in
  if norm c.target <> "cardano.plutusv3" then
    errors :=
      diag ~code:"ABAS-E2200" ~message:
        (Printf.sprintf "TARGET %s is not supported; use TARGET Cardano.PlutusV3"
           c.target)
        c.contract_loc
      :: !errors;
  let add_ctor name loc ctor =
    let k = norm name in
    if Hashtbl.mem g.ctors k then
      fail ~code:"ABAS-E2201" loc
        (Printf.sprintf "constructor '%s' is already declared" name);
    Hashtbl.replace g.ctors k ctor
  in
  let funs = ref [] and vals = ref [] in
  let fields_of fs =
    List.map (fun f -> (f.fname, value_type g f.fty)) fs
  in
  let dup_fields fs loc =
    let rec go seen = function
      | [] -> ()
      | f :: rest ->
          if List.mem (norm f.fname) seen then
            fail ~code:"ABAS-E2201" f.floc
              (Printf.sprintf "duplicate field '%s'" f.fname);
          go (norm f.fname :: seen) rest
    in
    ignore loc;
    go [] fs
  in
  List.iter
    (fun d ->
      guard (fun () ->
          match d with
          | Const (n, ty, e, loc) ->
              claim n loc;
              ignore (resolve_val g ty);
              Hashtbl.replace g.consts (norm n) (ty, e, loc)
          | Type (n, tag, open_, fs, loc) ->
              claim n loc;
              dup_fields fs loc;
              let rty =
                IR.TRecord
                  { name = n; constr_tag = tag;
                    arity = (if open_ then IR.Open_arity else IR.Exact_arity);
                    fields = fields_of fs }
              in
              Hashtbl.replace g.types (norm n) (plain rty);
              add_ctor n loc (CRecord rty)
          | Enum (n, members, loc) ->
              claim n loc;
              let arms =
                List.map
                  (fun (m, tag, _) ->
                    { IR.arm_tag = tag; arm_name = m; arm_fields = [] })
                  members
              in
              let vty = IR.TVariant { name = n; arms } in
              Hashtbl.replace g.types (norm n) (plain vty);
              List.iter2
                (fun (m, _, mloc) arm -> add_ctor m mloc (CArm { variant = vty; arm }))
                members arms
          | Choice (n, arms, loc) ->
              claim n loc;
              let tags = Hashtbl.create 8 in
              let iarms =
                List.map
                  (fun a ->
                    if Hashtbl.mem tags a.ctag then
                      fail ~code:"ABAS-E2201" a.cloc
                        (Printf.sprintf "duplicate CONSTR %d in CHOICE %s"
                           a.ctag n);
                    Hashtbl.replace tags a.ctag ();
                    dup_fields a.cfields a.cloc;
                    { IR.arm_tag = a.ctag; arm_name = a.cname;
                      arm_fields = fields_of a.cfields })
                  arms
              in
              let vty = IR.TVariant { name = n; arms = iarms } in
              Hashtbl.replace g.types (norm n) (plain vty);
              List.iter2
                (fun (a : choice_arm) arm ->
                  add_ctor a.cname a.cloc (CArm { variant = vty; arm }))
                arms iarms
          | Function { name; params; ret; body; loc } ->
              claim name loc;
              funs :=
                { fi_name = name; fi_params = params; fi_ret = ret;
                  fi_body = body; fi_loc = loc }
                :: !funs
          | Validator { name; purpose; multi; ctx; script_params; body; loc } ->
              claim name loc;
              if multi && purpose <> None then
                fail ~code:"ABAS-E2204" loc
                  "a MULTI validator carries no single purpose";
              vals :=
                {
                  vname = name;
                  vpurpose = Option.map purpose_of purpose;
                  vmulti = multi;
                  vctx = Option.value ctx ~default:"Ctx";
                  vparams = script_params;
                  vbody = body;
                  vloc = loc;
                }
                :: !vals))
    c.decls;
  List.iter (fun f -> Hashtbl.replace g.funs (norm f.fi_name) f) !funs;
  if !vals = [] then
    errors :=
      diag ~code:"ABAS-E2210" ~message:"the CONTRACT declares no VALIDATOR"
        c.contract_loc
      :: !errors;
  match List.rev !errors with
  | [] -> Ok { g with validators = List.rev !vals }
  | errs -> Error errs

(* ---------------------------------------------------------------- *)
(* Static flow analyses.                                             *)
(* ---------------------------------------------------------------- *)

(** Does every path through the block end in ACCEPT/REJECT/RETURN? *)
let rec terminates (ss : stmt list) : bool =
  List.exists
    (fun s ->
      match s.s with
      | Accept | Reject _ | Return _ -> true
      | If (branches, Some els) ->
          List.for_all (fun (_, b) -> terminates b) branches && terminates els
      | Select (_, arms) ->
          List.exists (fun a -> a.pats = []) arms
          && List.for_all (fun a -> terminates a.body) arms
      | MatchList (_, arms) ->
          let has k = List.exists (fun a -> a.la_kind = k) arms in
          ((has `Empty || has `Else) && (has `Cons || has `Else))
          && List.for_all (fun a -> terminates a.la_body) arms
      | _ -> false)
    ss

(** Statements after a terminator are unreachable: return the first one. *)
let rec unreachable (ss : stmt list) : stmt option =
  match ss with
  | [] -> None
  | s :: rest ->
      let inner =
        match s.s with
        | If (branches, els) ->
            List.find_map (fun (_, b) -> unreachable b) branches
            |> fun r ->
            if r <> None then r
            else Option.bind els unreachable
        | Select (_, arms) -> List.find_map (fun a -> unreachable a.body) arms
        | MatchList (_, arms) ->
            List.find_map (fun a -> unreachable a.la_body) arms
        | For (_, _, _, _, b) | ForEach (_, _, _, b) -> unreachable b
        | _ -> None
      in
      if inner <> None then inner
      else if terminates [ s ] && rest <> [] then Some (List.hd rest)
      else unreachable rest

(** Does the block contain ACCEPT/RETURN (an exit that bypasses the
    continuation)? REJECT is a bottom and never needs the continuation. *)
let rec has_exit (ss : stmt list) : bool =
  List.exists
    (fun s ->
      match s.s with
      | Accept | Return _ -> true
      | If (branches, els) ->
          List.exists (fun (_, b) -> has_exit b) branches
          || (match els with Some b -> has_exit b | None -> false)
      | Select (_, arms) -> List.exists (fun a -> has_exit a.body) arms
      | MatchList (_, arms) -> List.exists (fun a -> has_exit a.la_body) arms
      | For (_, _, _, _, b) | ForEach (_, _, _, b) -> has_exit b
      | _ -> false)
    ss

(** Names assigned (not declared) anywhere in the block, in first-use
    order. Names declared by a [DIM] inside the block are excluded when
    they are assigned only there ([locals] tracks them). *)
let assigned_vars (ss : stmt list) : string list =
  let seen = ref [] in
  let add n = if not (List.mem n !seen) then seen := n :: !seen in
  let rec block locals ss =
    ignore
      (List.fold_left
         (fun locals s ->
           match s.s with
           | Dim (n, _, _) -> norm n :: locals
           | Assign (n, _) ->
               if not (List.mem (norm n) locals) then add (norm n);
               locals
           | If (branches, els) ->
               List.iter (fun (_, b) -> block locals b) branches;
               Option.iter (block locals) els;
               locals
           | Select (_, arms) ->
               List.iter (fun a -> block locals a.body) arms;
               locals
           | MatchList (_, arms) ->
               List.iter (fun a -> block locals a.la_body) arms;
               locals
           | For (_, _, _, _, b) | ForEach (_, _, _, b) ->
               block locals b;
               locals
           | _ -> locals)
         locals ss)
  in
  block [] ss;
  List.rev !seen
