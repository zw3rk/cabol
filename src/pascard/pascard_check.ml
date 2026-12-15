(* PasCard checker — name resolution, types and expression elaboration.

   Surface expressions elaborate directly to typed [Cardano_ir] expressions
   (one typing pass, no second representation). Statements and SSA live in
   [Pascard_lower]; this module owns everything an expression needs:

   - surface types → [Cardano_ir.ty] (records, variants, enumerations,
     [list]/[option]/[map], ledger views, the six purpose scripts);
   - values ([v]): ordinary typed IR values plus compile-time-only
     "pseudo" values (the script context, TxInfo, validity range, purpose
     script, collections) and the TxOut views ([Out.Value],
     [Out.PaymentKey], [Out.ScriptHash]) that only exist inside a
     ledger query;
   - [as T] checked Data decoding, record projection, structural [=]/[<>];
   - the builtin vocabulary ([SignedBy], [AssetOf], fences, hashes ...),
     each lowered to compositional IR (folds over ledger collections), never
     to a fixed policy shape.

   Errors are located [Diagnostic.t]s raised as [Fail]; the first one
   aborts the compilation. *)

open Pascard_ast
module IR = Cabol_backend.Cardano_ir
module D = Cabol_backend.Diagnostic
module SC = Cabol_kernel.Script_context
module SMap = Map.Make (String)

let language_id = "pascard"

exception Fail of D.t

let fail_code code at msg =
  raise
    (Fail
       (D.error ~code ~message:msg ~primary:(to_loc at) ~origin:D.Typing
          ~language_id ()))

(** Type error. *)
let fail at msg = fail_code "PASC-EP-E010" at msg

(** Unknown / duplicate name. *)
let fail_name at msg = fail_code "PASC-EP-E011" at msg

(** Refused by design (pointers, recursion, unbounded loops ...). *)
let unsupported at msg = fail_code "PASC-E2401" at msg

(* ------------------------------------------------------------------ *)
(* Values                                                              *)
(* ------------------------------------------------------------------ *)

type pseudo =
  | Ctx
  | TxInfo
  | Validity
  | Validity_start
  | Validity_end
  | ScriptInfo
  | Purpose of SC.purpose
  | OutRef

type view = Key | Script

(** How a loop variable is bound from a ledger collection element. *)
type elem = Raw of IR.ty | Out_elem | Mint_elem

type v =
  | Ir of IR.expr * IR.ty
  | Out of IR.expr  (** a TxOut ([Data]) *)
  | Val of IR.expr  (** [Out.Value]: the TxOut whose value is queried *)
  | View of view * IR.expr  (** [Out.PaymentKey] / [Out.ScriptHash] *)
  | Some_hash of view * IR.expr * IR.ty  (** [SomeKey(x)] / [SomeScript(x)] *)
  | Pseudo of pseudo
  | Redeemer  (** [Ctx.Redeemer], not yet decoded *)
  | Datum  (** [Spend.Datum], not yet decoded *)
  | Coll of IR.collection * elem
  | Fn_ref of fn_ref
      (** A concrete named routine (or specialised callback) used as a
          first-class callback argument; never an IR value. *)
  | Lambda_v of lambda  (** An anonymous [function ... end] expression. *)
  | List_nil  (** [Nil]: element type fixed by coercion to a list type. *)

and fn_ref = {
  fr_name : string;
  fr_params : (string * sty) list;
  fr_ret : sty option;
}

(** Surface (declared) types. *)
and sty =
  | S_ir of IR.ty
  | S_out
  | S_val
  | S_pseudo of pseudo
  | S_fn of sty list * sty option
      (** Callback type [fn(...): R]; specialised at every call site. *)

let rec sty_eq a b =
  match (a, b) with
  | S_ir x, S_ir y -> IR.equal_ty x y
  | S_out, S_out | S_val, S_val -> true
  | S_pseudo p, S_pseudo q -> p = q
  | S_fn (ps, r), S_fn (qs, s) ->
      List.length ps = List.length qs
      && List.for_all2 sty_eq ps qs
      && (match (r, s) with None, None -> true | Some x, Some y -> sty_eq x y | _ -> false)
  | _ -> false

let ir_of_sty at = function
  | S_ir t -> t
  | S_out | S_val -> IR.TOpaqueData
  | S_pseudo _ -> fail at "this type exists only at compile time"
  | S_fn _ -> fail at "a callback type ('fn(...)') has no first-order IR type"

let is_pseudo_sty = function S_pseudo _ -> true | _ -> false

let rec ty_name (t : IR.ty) =
  match t with
  | IR.TUnit -> "Unit"
  | TBool -> "Boolean"
  | TInt -> "Integer"
  | TBytes -> "Bytes"
  | THash28 -> "PaymentKeyHash"
  | THash32 -> "TxId"
  | TAssetName -> "AssetName"
  | TPosixTime -> "PosixTime"
  | TOption { elem; _ } -> "option of " ^ ty_name elem
  | TList e -> "list of " ^ ty_name e
  | TMap { key; value } -> "map of " ^ ty_name key ^ " to " ^ ty_name value
  | TTuple ts -> "(" ^ String.concat ", " (List.map ty_name ts) ^ ")"
  | TRecord r -> r.name
  | TVariant v -> v.name
  | TOpaqueData -> "Data"
  | TBlsG1 -> "BlsG1"
  | TBlsG2 -> "BlsG2"
  | TBlsMlResult -> "BlsMlResult"

let v_name = function
  | Ir (_, t) -> ty_name t
  | Out _ -> "TxOut"
  | Val _ -> "Value"
  | View (Key, _) -> "PaymentKey view"
  | View (Script, _) -> "ScriptHash view"
  | Some_hash _ -> "SomeKey/SomeScript"
  | Pseudo Ctx -> "ScriptContext"
  | Pseudo TxInfo -> "TxInfo"
  | Pseudo Validity -> "ValidityRange"
  | Pseudo Validity_start -> "Validity.Start"
  | Pseudo Validity_end -> "Validity.End"
  | Pseudo ScriptInfo -> "ScriptInfo"
  | Pseudo (Purpose _) -> "purpose script"
  | Pseudo OutRef -> "TxOutRef"
  | Redeemer -> "raw redeemer (cast it with 'as T')"
  | Datum -> "raw datum (cast it with 'as T')"
  | Coll _ -> "ledger collection"
  | Fn_ref _ -> "a named function (callback)"
  | Lambda_v _ -> "an anonymous function (callback)"
  | List_nil -> "Nil (empty list)"

(* ------------------------------------------------------------------ *)
(* Context                                                             *)
(* ------------------------------------------------------------------ *)

type fn_sig = {
  fs_name : string;  (** IR helper name *)
  fs_params : (string * sty) list;
  fs_ret : sty option;
}

type tbind = Ty of sty

(** Variables in scope. [cur = None]: declared, not yet assigned. *)
type binding = { sty : sty; cur : v option; assignable : bool }

type env = binding SMap.t

type ho_entry = {
  ho_routine : routine;
  ho_env : env;
  ho_sig : fn_sig;
}
(** A routine with a callback parameter: its body is lowered afresh at
    every call site with the concrete callback substituted, producing a
    fresh first-order [IR.fn_decl] named [H__spec_<n>]. *)

type ctx = {
  file : string;
  mutable types : tbind SMap.t;
  mutable ctors : (IR.ty * IR.variant_arm) SMap.t;
  mutable fns : fn_sig SMap.t;
  mutable units : string list;  (** names usable as qualifiers *)
  mutable counter : int;
  mutable purpose : SC.purpose option;
  mutable current_fn : string option;
  mutable ho_fns : ho_entry SMap.t;
  mutable spec_fns : IR.fn_decl list;
      (** Specialised/materialised helpers created during lowering;
          drained into [program.fns] at assembly. *)
  mutable spec_cache : string SMap.t;
      (** [(helper key, callback names)] -> specialised IR name.
          Entries are added only once a clone's body has fully lowered. *)
  mutable spec_active : string list;
      (** Cache keys of specialisations currently being lowered
          (ancestors, most recent first). Re-entering a helper whose
          key is here is a specialisation cycle: cloning its body
          would need its own clone, forever. *)
  mutable on_ho_call :
    (ctx -> string -> (string * fn_ref) list -> span -> string) option;
  mutable on_lambda : (ctx -> env -> lambda -> fn_ref) option;
}

let fresh ctx base =
  ctx.counter <- ctx.counter + 1;
  Printf.sprintf "%s_%d" base ctx.counter

let starts_with s p =
  String.length s >= String.length p && String.sub s 0 (String.length p) = p

(** The helper key a specialisation cache key belongs to. *)
let spec_helper_of_key ck =
  match String.split_on_char '|' ck with k :: _ -> k | [] -> ck

(** Is helper [k] (a [spec_cache] key prefix) already being specialised
    by an ancestor clone? Any callback assignment counts: the ancestor
    body statically calls [k] again, so its clone can never finish
    lowering, whatever concrete callback this call site passes. *)
let spec_in_progress ctx k =
  List.exists (fun ck -> starts_with ck (k ^ "|")) ctx.spec_active

(** Ancestor helper keys, outermost first, for cycle diagnostics. *)
let spec_chain ctx = List.rev_map spec_helper_of_key ctx.spec_active

let sp = to_ir_loc

let e_int at n = IR.EInt (Z.of_int n, sp at)
let e_bool at b = IR.EBool (b, sp at)
let e_unit at = IR.EUnit (sp at)
let e_bytes at s = IR.EBytes (Bytes.of_string s, sp at)

(* ------------------------------------------------------------------ *)
(* Ledger structures the builtins decode                               *)
(* ------------------------------------------------------------------ *)

let rec_ty name fields =
  IR.TRecord { name; constr_tag = 0; arity = IR.Exact_arity; fields }

let arm tag name fields = { IR.arm_tag = tag; arm_name = name; arm_fields = fields }

let credential_ty =
  IR.TVariant
    {
      name = "Credential";
      arms =
        [
          arm 0 "PubKeyCredential" [ ("Hash", IR.THash28) ];
          arm 1 "ScriptCredential" [ ("Hash", IR.THash28) ];
        ];
    }

let voter_ty =
  IR.TVariant
    {
      name = "Voter";
      arms =
        [
          arm 0 "CommitteeVoter" [ ("Cred", credential_ty) ];
          arm 1 "DRepVoter" [ ("Cred", credential_ty) ];
          arm 2 "StakePoolVoter" [ ("Hash", IR.THash28) ];
        ];
    }

(** The raw ledger [Value]: policy -> (token -> quantity). *)
let value_map_ty =
  IR.TMap
    {
      key = IR.TBytes;
      value = IR.TMap { key = IR.TBytes; value = IR.TInt };
    }

let mint_entry_ty =
  rec_ty "MintEntry"
    [ ("Policy", IR.THash28); ("Token", IR.TAssetName); ("Quantity", IR.TInt) ]

let txoutref_ty = rec_ty "TxOutRef" [ ("TxId", IR.TBytes); ("Index", IR.TInt) ]

let txin_ty =
  rec_ty "TxInInfo" [ ("OutRef", txoutref_ty); ("Resolved", IR.TOpaqueData) ]

(* ------------------------------------------------------------------ *)
(* Builtin type names                                                  *)
(* ------------------------------------------------------------------ *)

let builtin_types : (string * sty) list =
  [
    ("integer", S_ir IR.TInt);
    ("int", S_ir IR.TInt);
    ("tinteger", S_ir IR.TInt);
    ("lovelace", S_ir IR.TInt);
    ("tlovelace", S_ir IR.TInt);
    ("posixtime", S_ir IR.TPosixTime);
    ("tposixtime", S_ir IR.TPosixTime);
    ("boolean", S_ir IR.TBool);
    ("bool", S_ir IR.TBool);
    ("bytes", S_ir IR.TBytes);
    ("bytestring", S_ir IR.TBytes);
    ("tbytes", S_ir IR.TBytes);
    ("paymentkeyhash", S_ir IR.THash28);
    ("tpubkeyhash", S_ir IR.THash28);
    ("pubkeyhash", S_ir IR.THash28);
    ("keyhash", S_ir IR.THash28);
    ("policyid", S_ir IR.THash28);
    ("tpolicyid", S_ir IR.THash28);
    ("scripthash", S_ir IR.THash28);
    ("tscripthash", S_ir IR.THash28);
    ("assetname", S_ir IR.TAssetName);
    ("tassetname", S_ir IR.TAssetName);
    ("txid", S_ir IR.THash32);
    ("ttxid", S_ir IR.THash32);
    ("data", S_ir IR.TOpaqueData);
    ("tdata", S_ir IR.TOpaqueData);
    ("blsg1", S_ir IR.TBlsG1);
    ("tblsg1", S_ir IR.TBlsG1);
    ("blsg2", S_ir IR.TBlsG2);
    ("tblsg2", S_ir IR.TBlsG2);
    ("blsmlresult", S_ir IR.TBlsMlResult);
    ("tblsmlresult", S_ir IR.TBlsMlResult);
    (* A 'for' loop variable over a map or MapEntries: the (key, value) pair,
       read with .Key / .Value. The empty tuple is the "any pair" marker. *)
    ("entry", S_ir (IR.TTuple []));
    ("credential", S_ir credential_ty);
    ("tcredential", S_ir credential_ty);
    ("voter", S_ir voter_ty);
    ("tvoter", S_ir voter_ty);
    ("scriptcontext", S_pseudo Ctx);
    ("tscriptcontext", S_pseudo Ctx);
    ("txinfo", S_pseudo TxInfo);
    ("ttxinfo", S_pseudo TxInfo);
    ("validityrange", S_pseudo Validity);
    ("tvalidityrange", S_pseudo Validity);
    ("validity", S_pseudo Validity);
    ("tvalidity", S_pseudo Validity);
    ("scriptinfo", S_pseudo ScriptInfo);
    ("tscriptinfo", S_pseudo ScriptInfo);
    ("txout", S_out);
    ("ttxout", S_out);
    ("value", S_val);
    ("tvalue", S_val);
    ("txoutref", S_pseudo OutRef);
    ("ttxoutref", S_pseudo OutRef);
    ("spendingscript", S_pseudo (Purpose SC.Spending));
    ("tspendingscript", S_pseudo (Purpose SC.Spending));
    ("mintingscript", S_pseudo (Purpose SC.Minting));
    ("tmintingscript", S_pseudo (Purpose SC.Minting));
    ("rewardingscript", S_pseudo (Purpose SC.Rewarding));
    ("trewardingscript", S_pseudo (Purpose SC.Rewarding));
    ("certifyingscript", S_pseudo (Purpose SC.Certifying));
    ("tcertifyingscript", S_pseudo (Purpose SC.Certifying));
    ("votingscript", S_pseudo (Purpose SC.Voting));
    ("tvotingscript", S_pseudo (Purpose SC.Voting));
    ("proposingscript", S_pseudo (Purpose SC.Proposing));
    ("tproposingscript", S_pseudo (Purpose SC.Proposing));
  ]

let create ~file : ctx =
  let types =
    List.fold_left
      (fun m (k, t) -> SMap.add k (Ty t) m)
      SMap.empty builtin_types
  in
  (* The prelude variants' constructors resolve like user constructors. *)
  let ctors =
    List.fold_left
      (fun m t ->
        match t with
        | IR.TVariant { arms; _ } ->
            List.fold_left
              (fun m (a : IR.variant_arm) ->
                SMap.add (key a.IR.arm_name) (t, a) m)
              m arms
        | _ -> m)
      SMap.empty [ credential_ty; voter_ty ]
  in
  {
    file;
    types;
    ctors;
    fns = SMap.empty;
    units = [ "plutusv3" ];
    counter = 0;
    purpose = None;
    current_fn = None;
    ho_fns = SMap.empty;
    spec_fns = [];
    spec_cache = SMap.empty;
    spec_active = [];
    on_ho_call = None;
    on_lambda = None;
  }

(* ------------------------------------------------------------------ *)
(* Type resolution                                                     *)
(* ------------------------------------------------------------------ *)

let rec resolve_ty ctx (t : ty_expr) : sty =
  match t with
  | T_fn (ps, ret, _) ->
      S_fn
        ( List.map (fun (_, pt) -> resolve_ty ctx pt) ps,
          Option.map (resolve_ty ctx) ret )
  | T_list (e, _) -> S_ir (IR.TList (data_ty ctx e))
  | T_option (e, _) ->
      S_ir (IR.TOption { some_tag = 0; none_tag = 1; elem = data_ty ctx e })
  | T_map (k, v, _) ->
      S_ir (IR.TMap { key = data_ty ctx k; value = data_ty ctx v })
  | T_name (parts, at) -> (
      let last = List.nth parts (List.length parts - 1) in
      (match parts with
      | [ _ ] -> ()
      | q :: _ when List.mem (key q.text) ctx.units -> ()
      | q :: _ -> fail_name q.at ("unknown unit '" ^ q.text ^ "'")
      | [] -> ());
      match SMap.find_opt (key last.text) ctx.types with
      | Some (Ty t) -> t
      | None -> fail_name at ("unknown type '" ^ last.text ^ "'"))

(** A type usable inside Plutus Data (record fields, list elements ...). *)
and data_ty ctx (t : ty_expr) : IR.ty =
  match resolve_ty ctx t with
  | S_ir ty -> ty
  | _ ->
      fail (match t with
        | T_name (_, at) | T_list (_, at) | T_option (_, at) | T_map (_, _, at)
        | T_fn (_, _, at) -> at)
        "this type exists only at compile time and cannot be a Plutus Data \
         field"

(* ------------------------------------------------------------------ *)
(* Coercion                                                            *)
(* ------------------------------------------------------------------ *)

let is_data_rep t = IR.is_data_ty t && t <> IR.TOpaqueData

(** Re-tag between representations of the same Data (int-like, bytes-like)
    through a Data round trip; the decode re-asserts the FAM-2 length. *)
let retag at (e : IR.expr) ~(from_ : IR.ty) ~(to_ : IR.ty) : IR.expr =
  IR.EUnop
    ( IR.DecodeData to_,
      IR.EUnop (IR.EncodeData from_, e, sp at),
      sp at )

(** Coerce [v] to the declared type [target]. Decoding Data into a typed
    value is never implicit: it needs [as T]. *)
let fence_fail at (v : v) : unit =
  match v with
  | Pseudo (Validity_start | Validity_end) ->
      fail_code "PASC-E2403" at
        "Validity.Start / Validity.End are fence bounds, not plain integers; \
         compare with >=/> (Start) or <=/< (End), or inspect RawValidity \
         explicitly"
  | _ -> ()

let coerce ctx at (v : v) (target : sty) : v =
  ignore ctx;
  fence_fail at v;
  let mismatch () =
    fail at
      (Printf.sprintf "type mismatch: expected %s, found %s"
         (match target with
         | S_ir t -> ty_name t
         | S_out -> "TxOut"
         | S_val -> "Value"
         | S_pseudo _ -> "a compile-time value"
         | S_fn _ -> "a callback type")
         (v_name v))
  in
  match (v, target) with
  | Ir (e, t), S_ir t' ->
      if IR.equal_ty t t' then Ir (e, t')
      else if IR.is_int_like t && IR.is_int_like t' then
        Ir (retag at e ~from_:t ~to_:t', t')
      else if IR.is_bytes_like t && IR.is_bytes_like t' then
        Ir (retag at e ~from_:t ~to_:t', t')
      else if is_data_rep t && t' = IR.TOpaqueData then
        Ir (IR.EUnop (IR.EncodeData t, e, sp at), t')
      else mismatch ()
  | Out _, S_out | Val _, S_val -> v
  | Out e, S_ir IR.TOpaqueData | Val e, S_ir IR.TOpaqueData ->
      Ir (e, IR.TOpaqueData)
  | Pseudo p, S_pseudo p' when p = p' -> v
  | Pseudo TxInfo, S_pseudo Validity -> Pseudo Validity
  | List_nil, S_ir (IR.TList t) -> Ir (IR.EListNil (t, sp at), IR.TList t)
  | List_nil, S_ir IR.TOpaqueData ->
      Ir
        ( IR.EUnop (IR.EncodeData (IR.TList IR.TOpaqueData), IR.EListNil (IR.TOpaqueData, sp at), sp at),
          IR.TOpaqueData )
  | (Fn_ref _ | Lambda_v _), S_fn _ -> v
  | _ -> mismatch ()

(** The [(expr, ty)] of a stored (non-pseudo) value. *)
let to_ir at (v : v) : IR.expr * IR.ty =
  fence_fail at v;
  match v with
  | Ir (e, t) -> (e, t)
  | Out e | Val e -> (e, IR.TOpaqueData)
  | Some_hash _ | View _ ->
      fail at "a PaymentKey/ScriptHash view can only be compared with SomeKey/SomeScript"
  | Pseudo _ | Redeemer | Datum | Coll _ | Fn_ref _ | Lambda_v _ | List_nil ->
      fail at
        (Printf.sprintf "%s is a compile-time value and has no run-time form"
           (v_name v))

let want ctx at (v : v) (t : IR.ty) : IR.expr =
  match coerce ctx at v (S_ir t) with
  | Ir (e, _) -> e
  | _ -> fail at "internal: coerce"

let expr_of_bool ctx at v = want ctx at v IR.TBool

(** Expression of a bytes-like value (any flavour). *)
let bytes_arg at v : IR.expr * IR.ty =
  fence_fail at v;
  match v with
  | Ir (e, t) when IR.is_bytes_like t -> (e, t)
  | _ -> fail at ("expected bytes, found " ^ v_name v)

let int_arg at v : IR.expr =
  fence_fail at v;
  match v with
  | Ir (e, t) when IR.is_int_like t -> e
  | _ -> fail at ("expected Integer, found " ^ v_name v)

(* ------------------------------------------------------------------ *)
(* Defaults for variables with no value yet                            *)
(* ------------------------------------------------------------------ *)

(** A well-formed placeholder for a variable that is assigned on only some
    paths. Reading it before a real assignment is a compile error when
    detectable; the placeholder only keeps the SSA join total. *)
let rec default_ir at (t : IR.ty) : IR.expr option =
  match t with
  | IR.TUnit -> Some (e_unit at)
  | TBool -> Some (e_bool at false)
  | TInt -> Some (e_int at 0)
  | TPosixTime ->
      Some (retag at (e_int at 0) ~from_:IR.TInt ~to_:IR.TPosixTime)
  | TBytes -> Some (e_bytes at "")
  | THash28 ->
      Some
        (retag at (e_bytes at (String.make 28 '\000')) ~from_:IR.TBytes
           ~to_:IR.THash28)
  | THash32 ->
      Some
        (retag at (e_bytes at (String.make 32 '\000')) ~from_:IR.TBytes
           ~to_:IR.THash32)
  | TAssetName ->
      Some (retag at (e_bytes at "") ~from_:IR.TBytes ~to_:IR.TAssetName)
  | TOpaqueData -> Some (IR.EUnop (IR.EncodeData IR.TInt, e_int at 0, sp at))
  | TRecord r ->
      let fs = List.map (fun (_, ft) -> default_ir at ft) r.fields in
      if List.for_all Option.is_some fs then
        Some (IR.EMakeRecord (t, List.map Option.get fs, sp at))
      else None
  | TVariant { arms = a :: _; _ } ->
      let fs = List.map (fun (_, ft) -> default_ir at ft) a.IR.arm_fields in
      if List.for_all Option.is_some fs then
        Some (IR.EMakeVariant (t, a.IR.arm_tag, List.map Option.get fs, sp at))
      else None
  | _ -> None

let default_value at (s : sty) : v option =
  match s with
  | S_ir t -> Option.map (fun e -> Ir (e, t)) (default_ir at t)
  | S_out -> Option.map (fun e -> Out e) (default_ir at IR.TOpaqueData)
  | S_val -> Option.map (fun e -> Val e) (default_ir at IR.TOpaqueData)
  | S_pseudo _ | S_fn _ -> None

(* ------------------------------------------------------------------ *)
(* IR builders                                                         *)
(* ------------------------------------------------------------------ *)

let binop at op a b = IR.EBinop (op, a, b, sp at)

let mk_fold ctx at ~coll ~acc_ty ~init ?pred ~body () =
  let acc = fresh ctx "acc" and el = fresh ctx "el" and ix = fresh ctx "ix" in
  let evar x = IR.EVar (x, sp at) in
  IR.EFold
    ( {
        fold_coll = coll;
        fold_acc_ty = acc_ty;
        fold_acc_init = init;
        fold_acc = acc;
        fold_elem = el;
        fold_index = ix;
        fold_pred = Option.map (fun p -> p (evar el)) pred;
        fold_body = body (evar acc) (evar el);
      },
      sp at )

(** [k in coll]: some element equals [k]. *)
let any_equal ctx at coll (k : IR.expr) =
  mk_fold ctx at ~coll ~acc_ty:IR.TBool ~init:(e_bool at false)
    ~body:(fun acc el -> binop at IR.Or acc (binop at IR.Eq el k))
    ()

let sum_paid ctx at (who : IR.expr) (amount : IR.expr -> IR.expr) =
  mk_fold ctx at ~coll:IR.TxOutputs ~acc_ty:IR.TInt ~init:(e_int at 0)
    ~pred:(fun o -> IR.ETxOutProj (IR.OutPaysPkh who, o, sp at))
    ~body:(fun acc o -> binop at IR.Add acc (amount o))
    ()

let cred_data ctx at (key : v) : IR.expr =
  let k = want ctx at key IR.THash28 in
  IR.EUnop
    ( IR.EncodeData credential_ty,
      IR.EMakeVariant (credential_ty, 0, [ k ], sp at),
      sp at )

let need_purpose ctx at p what =
  match ctx.purpose with
  | Some q when q = p -> ()
  | _ ->
      fail at
        (Printf.sprintf "%s needs the entry cast 'ScriptInfo as T%sScript'" what
           (match p with
           | SC.Spending -> "Spending"
           | Minting -> "Minting"
           | Rewarding -> "Rewarding"
           | Certifying -> "Certifying"
           | Voting -> "Voting"
           | Proposing -> "Proposing"))

(* ------------------------------------------------------------------ *)
(* Hex literals                                                        *)
(* ------------------------------------------------------------------ *)

let hex_decode at (s : string) : string =
  let n = String.length s in
  if n mod 2 <> 0 then fail at "hex literal has an odd number of digits"
  else
    let digit c =
      match c with
      | '0' .. '9' -> Char.code c - 48
      | 'a' .. 'f' -> Char.code c - 87
      | 'A' .. 'F' -> Char.code c - 55
      | _ -> fail at (Printf.sprintf "'%c' is not a hex digit" c)
    in
    String.init (n / 2) (fun i ->
        Char.chr ((digit s.[2 * i] * 16) + digit s.[(2 * i) + 1]))

(* ------------------------------------------------------------------ *)
(* Elaboration                                                         *)
(* ------------------------------------------------------------------ *)

let collection_of_field ctx at name : v option =
  ignore ctx;
  ignore at;
  match key name with
  | "inputs" -> Some (Coll (IR.TxInputs, Raw IR.TOpaqueData))
  | "referenceinputs" -> Some (Coll (IR.TxRefInputs, Raw IR.TOpaqueData))
  | "outputs" -> Some (Coll (IR.TxOutputs, Out_elem))
  | "signatories" -> Some (Coll (IR.TxSignatories, Raw IR.TBytes))
  | "withdrawals" ->
      Some
        (Coll
           (IR.TxWithdrawals, Raw (IR.TTuple [ IR.TOpaqueData; IR.TInt ])))
  | "certificates" -> Some (Coll (IR.TxCerts, Raw IR.TOpaqueData))
  | "votes" ->
      Some
        (Coll
           ( IR.TxVotes,
             Raw
               (IR.TTuple
                  [
                    IR.TOpaqueData;
                    IR.TMap { key = IR.TOpaqueData; value = IR.TOpaqueData };
                  ]) ))
  | "mint" -> Some (Coll (IR.TxMintFlattened, Mint_elem))
  | "redeemers" ->
      Some
        (Coll
           (IR.TxRedeemers, Raw (IR.TTuple [ IR.TOpaqueData; IR.TOpaqueData ])))
  | "datums" ->
      Some (Coll (IR.TxDatums, Raw (IR.TTuple [ IR.THash32; IR.TOpaqueData ])))
  | _ -> None

let find_field_index (fields : (string * IR.ty) list) name =
  let rec go i = function
    | [] -> None
    | (n, t) :: rest -> if key n = key name then Some (i, t) else go (i + 1) rest
  in
  go 0 fields

let rec elab ctx (env : env) (e : expr) : v =
  match e with
  | E_int (n, at) -> Ir (IR.EInt (n, sp at), IR.TInt)
  | E_str (s, at) -> Ir (e_bytes at s, IR.TBytes)
  | E_name id -> elab_name ctx env id
  | E_field (e', f, at) -> elab_field ctx env (elab ctx env e') f at
  | E_call (callee, args, at) -> elab_call ctx env callee args at
  | E_cast (e', ty, at) -> elab_cast ctx env e' ty at
  | E_unop (op, e', at) -> (
      let v = elab ctx env e' in
      fence_fail at v;
      match op with
      | U_not ->
          Ir (IR.EUnop (IR.Not, want ctx at v IR.TBool, sp at), IR.TBool)
      | U_neg ->
          Ir (IR.EUnop (IR.Neg, int_arg at v, sp at), IR.TInt))
  | E_binop (op, a, b, at) -> elab_binop ctx env op a b at
  | E_foldcase (root, ret, arms, at) -> elab_foldcase ctx env root ret arms at
  | E_lambda l -> Lambda_v l

and elab_name ctx env (id : ident) : v =
  match SMap.find_opt (key id.text) env with
  | Some { cur = Some v; _ } -> v
  | Some { cur = None; _ } ->
      fail_name id.at
        (Printf.sprintf "'%s' is read before it is assigned" id.text)
  | None -> (
      match key id.text with
      | "true" -> Ir (e_bool id.at true, IR.TBool)
      | "false" -> Ir (e_bool id.at false, IR.TBool)
      | "validity" -> Pseudo Validity
      | "nil" -> List_nil
      | k -> (
          match SMap.find_opt k ctx.ctors with
          | Some (vty, a) ->
              if a.IR.arm_fields <> [] then
                fail id.at
                  (Printf.sprintf "constructor '%s' needs %d argument(s)"
                     id.text
                     (List.length a.IR.arm_fields))
              else
                Ir
                  ( IR.EMakeVariant (vty, a.IR.arm_tag, [], sp id.at),
                    vty )
          | None ->
              if SMap.mem k ctx.fns then elab_call ctx env (E_name id) [] id.at
              else fail_name id.at (Printf.sprintf "unknown identifier '%s'" id.text)))

and elab_field ctx env (base : v) (f : ident) at : v =
  ignore env;
  let bad () =
    fail f.at
      (Printf.sprintf "%s has no field '%s'" (v_name base) f.text)
  in
  match base with
  | Pseudo Ctx -> (
      match key f.text with
      | "txinfo" -> Pseudo TxInfo
      | "redeemer" -> Redeemer
      | "scriptinfo" -> Pseudo ScriptInfo
      | _ -> bad ())
  | Pseudo TxInfo -> (
      match key f.text with
      | "validity" | "validityrange" -> Pseudo Validity
      | "fee" -> Ir (IR.ETxFee (sp at), IR.TInt)
      | "txid" | "id" -> Ir (IR.ETxId (sp at), IR.THash32)
      | "certs" -> Ir (IR.ETxCerts (sp at), IR.TList IR.TOpaqueData)
      | "proposals" -> Ir (IR.ETxProposals (sp at), IR.TList IR.TOpaqueData)
      | "votemap" ->
          Ir
            ( IR.ETxVotes (sp at),
              IR.TMap { key = IR.TOpaqueData; value = IR.TOpaqueData } )
      | "mintdata" -> Ir (IR.ETxMintData (sp at), value_map_ty)
      | _ -> (
          match collection_of_field ctx at f.text with
          | Some c -> c
          | None -> bad ()))
  | Pseudo Validity -> (
      match key f.text with
      | "start" -> Pseudo Validity_start
      | "end" -> Pseudo Validity_end
      | _ -> bad ())
  | Pseudo (Validity_start | Validity_end) -> fence_fail f.at base; bad ()
  | Pseudo (Purpose p) -> (
      let subject () = IR.EScriptSubject (sp at) in
      match (p, key f.text) with
      | SC.Spending, "txoutref" ->
          need_purpose ctx at SC.Spending "Spend.TxOutRef";
          Ir (IR.EOwnTxOutRef (sp at), IR.TOpaqueData)
      | SC.Spending, "datum" -> need_purpose ctx at SC.Spending "Spend.Datum"; Datum
      | SC.Minting, "policy" ->
          Ir
            ( IR.EUnop (IR.DecodeData IR.THash28, subject (), sp at),
              IR.THash28 )
      | SC.Rewarding, "credential" ->
          Ir (IR.EScriptInfoArg (IR.SIRewardCred, sp at), IR.TOpaqueData)
      | SC.Voting, "voter" ->
          Ir (IR.EScriptInfoArg (IR.SIVoter, sp at), IR.TOpaqueData)
      | SC.Certifying, "index" ->
          Ir (IR.EScriptInfoArg (IR.SICertIndex, sp at), IR.TInt)
      | SC.Proposing, "index" ->
          Ir (IR.EScriptInfoArg (IR.SIProposalIndex, sp at), IR.TInt)
      | SC.Certifying, "certificate" ->
          need_purpose ctx at SC.Certifying "Cert.Certificate";
          Ir (IR.EScriptInfoArg (IR.SICert, sp at), IR.TOpaqueData)
      | SC.Proposing, "proposal" ->
          need_purpose ctx at SC.Proposing "Prop.Proposal";
          Ir (IR.EScriptInfoArg (IR.SIProposal, sp at), IR.TOpaqueData)
      | _ -> bad ())
  | Out o -> (
      let proj p ty = Ir (IR.ETxOutProj (p, o, sp at), ty) in
      match key f.text with
      | "lovelace" -> proj IR.OutLovelace IR.TInt
      | "value" -> Val o
      | "valuedata" -> proj IR.OutValueData value_map_ty
      | "inlinedatum" -> proj IR.OutInlineDatum IR.TOpaqueData
      | "hasinlinedatum" -> proj IR.OutHasInlineDatum IR.TBool
      | "datumhash" -> proj IR.OutDatumHash IR.THash32
      | "address" -> proj IR.OutAddressData IR.TOpaqueData
      | "paymentkey" -> View (Key, o)
      | "scripthash" -> View (Script, o)
      | "paymentkeyhash" -> proj IR.OutPaymentPkh IR.TBytes
      | _ -> bad ())
  | Ir (e, IR.TRecord r) -> (
      match find_field_index r.fields f.text with
      | Some (i, ft) -> Ir (IR.EProject (e, i, sp at), ft)
      | None -> bad ())
  | Ir (e, IR.TTuple [ k; vt ]) -> (
      match key f.text with
      | "key" | "fst" -> Ir (IR.EProject (e, 0, sp at), k)
      | "value" | "snd" -> Ir (IR.EProject (e, 1, sp at), vt)
      | _ -> bad ())
  | Ir (e, IR.TOpaqueData) -> (
      (* TxInInfo projections over a TxInputs/TxRefInputs element (fail
         closed at runtime unless the Data is a TxInInfo). *)
      let inproj p ty = Ir (IR.ETxInProj (p, e, sp at), ty) in
      let out_e = IR.ETxInProj (IR.InOutput, e, sp at) in
      match key f.text with
      | "outref" -> inproj IR.InOutRef IR.TOpaqueData
      | "outreftxid" -> inproj IR.InOutRefTxId IR.THash32
      | "outrefidx" -> inproj IR.InOutRefIdx IR.TInt
      | "output" | "resolved" -> Out out_e
      | "lovelace" -> inproj (IR.InTxOut IR.OutLovelace) IR.TInt
      | "inlinedatum" -> inproj (IR.InTxOut IR.OutInlineDatum) IR.TOpaqueData
      | "hasinlinedatum" -> inproj (IR.InTxOut IR.OutHasInlineDatum) IR.TBool
      | "datumhash" -> inproj (IR.InTxOut IR.OutDatumHash) IR.THash32
      | "valuedata" -> inproj (IR.InTxOut IR.OutValueData) value_map_ty
      | "paymentkeyhash" -> inproj (IR.InTxOut IR.OutPaymentPkh) IR.TBytes
      | "paymentkey" -> View (Key, out_e)
      | "scripthash" -> View (Script, out_e)
      | _ ->
          fail f.at
            (Printf.sprintf
               "Data has no field '%s': decode it first with 'as <record type>'"
               f.text))
  | _ -> bad ()

and elab_cast ctx env e' ty at : v =
  let target = resolve_ty ctx ty in
  let v = elab ctx env e' in
  fence_fail at v;
  match (v, target) with
  | Pseudo ScriptInfo, S_pseudo (Purpose p) ->
      (match ctx.purpose with
      | Some q when q <> p ->
          fail at "the entry is cast to two different script purposes"
      | _ -> ());
      ctx.purpose <- Some p;
      Pseudo (Purpose p)
  | Pseudo ScriptInfo, _ ->
      fail at "ScriptInfo can only be cast to one of the six purpose scripts"
  | Redeemer, S_ir t -> Ir (IR.ERedeemer (t, sp at), t)
  | Datum, S_ir t -> Ir (IR.EDatum (t, sp at), t)
  | (Redeemer | Datum), _ -> fail at "Data decodes only into Plutus Data types"
  | Pseudo Validity, S_ir t ->
      (* Raw validity range (the ledger Interval as Data): the source-shaped
         reading of both bounds with their extended/closure fields, for
         contracts that compare the raw endpoint rather than the effective
         fence (HtlcValidator.scala:57-66). *)
      Ir (IR.EUnop (IR.DecodeData t, IR.EValidTime (sp at), sp at), t)
  | Ir (e, IR.TOpaqueData), S_ir t ->
      Ir (IR.EUnop (IR.DecodeData t, e, sp at), t)
  | Ir (e, IR.TOpaqueData), S_out -> Out e
  | Ir (e, IR.TOpaqueData), S_val -> Val e
  | Out e, S_ir IR.TOpaqueData -> Ir (e, IR.TOpaqueData)
  | _, _ -> coerce ctx at v target

and elab_binop ctx env op a b at : v =
  let va = elab ctx env a and vb = elab ctx env b in
  (* [Validity.Start]/[Validity.End] fence sugar (PASC-E2401..E2403):
     the only legal uses are the eight symmetric fence comparisons,
     lowered directly to [IR.EFence]; every other use is refused. *)
  let fence_kind = function
    | Pseudo Validity_start -> Some true
    | Pseudo Validity_end -> Some false
    | _ -> None
  in
  let e2401 () =
    fail_code "PASC-E2401" at
      "reversed validity fence: Validity.Start < d (or <=) can be bypassed \
       by -Inf or an unbounded upper bound; use Validity.End < d (or <=) to \
       require execution before a deadline"
  in
  let e2402 () =
    fail_code "PASC-E2402" at
      "reversed validity fence: Validity.End > d (or >=) can be bypassed by \
       +Inf or an unbounded lower bound; use Validity.Start > d (or >=) to \
       require execution after a deadline"
  in
  let e2403 () : v option =
    fence_fail at va;
    fence_fail at vb;
    None
  in
  let fence_result f df dv =
    Ir (IR.EFence (f, int_arg df dv, sp at), IR.TBool)
  in
  let fence_v =
    match (fence_kind va, fence_kind vb) with
    | Some _, Some _ -> e2403 ()
    | Some true, None -> (
        match op with
        | B_ge -> Some (fence_result IR.StartsAtOrAfter (span_of_expr b) vb)
        | B_gt -> Some (fence_result IR.StartsAfter (span_of_expr b) vb)
        | B_lt | B_le -> e2401 ()
        | _ -> e2403 ())
    | Some false, None -> (
        match op with
        | B_le -> Some (fence_result IR.EndsAtOrBefore (span_of_expr b) vb)
        | B_lt -> Some (fence_result IR.EndsBefore (span_of_expr b) vb)
        | B_gt | B_ge -> e2402 ()
        | _ -> e2403 ())
    | None, Some true -> (
        match op with
        | B_le -> Some (fence_result IR.StartsAtOrAfter (span_of_expr a) va)
        | B_lt -> Some (fence_result IR.StartsAfter (span_of_expr a) va)
        | B_gt | B_ge -> e2401 ()
        | _ -> e2403 ())
    | None, Some false -> (
        match op with
        | B_ge -> Some (fence_result IR.EndsAtOrBefore (span_of_expr a) va)
        | B_gt -> Some (fence_result IR.EndsBefore (span_of_expr a) va)
        | B_lt | B_le -> e2402 ()
        | _ -> e2403 ())
    | None, None -> None
  in
  let arith irop =
    Ir (binop at irop (int_arg (span_of_expr a) va) (int_arg (span_of_expr b) vb), IR.TInt)
  in
  let cmp irop =
    match (va, vb) with
    | Ir (ea, ta), Ir (eb, tb)
      when IR.is_bytes_like ta && IR.is_bytes_like tb ->
        Ir (binop at irop ea eb, IR.TBool)
    | _ ->
        Ir (binop at irop (int_arg (span_of_expr a) va) (int_arg (span_of_expr b) vb), IR.TBool)
  in
  let logic irop =
    Ir
      ( binop at irop
          (want ctx (span_of_expr a) va IR.TBool)
          (want ctx (span_of_expr b) vb IR.TBool),
        IR.TBool )
  in
  match fence_v with
  | Some fv -> fv
  | None -> (
  match op with
  | B_add -> arith IR.Add
  | B_sub -> arith IR.Sub
  | B_mul -> arith IR.Mul
  | B_div -> arith IR.Quot
  | B_mod -> arith IR.Rem
  | B_lt -> cmp IR.Lt
  | B_le -> cmp IR.Lte
  | B_gt -> cmp IR.Gt
  | B_ge -> cmp IR.Gte
  | B_and -> logic IR.And
  | B_or -> logic IR.Or
  | B_eq -> equality at va vb ~negate:false
  | B_ne -> equality at va vb ~negate:true
  | B_in -> (
      match vb with
      | Coll (c, Raw IR.TBytes) ->
          let k = want ctx (span_of_expr a) va IR.TBytes in
          Ir (any_equal ctx at c k, IR.TBool)
      | Ir (l, IR.TList t) ->
          let k = want ctx (span_of_expr a) va t in
          Ir (any_equal ctx at (IR.UserList l) k, IR.TBool)
      | _ ->
          fail at
            "'in' needs a list or Tx.Signatories on the right (other ledger \
             collections hold Data: loop over them and compare decoded values)")
  )

(** Structural [=]/[<>]: typed values compare as typed Data; a TxOut view
    compares with [SomeKey]/[SomeScript]. *)
and equality at va vb ~negate : v =
  let wrap e = if negate then IR.EUnop (IR.Not, e, sp at) else e in
  let eq x y = Ir (wrap (binop at IR.Eq x y), IR.TBool) in
  match (va, vb) with
  | View (k, o), Some_hash (k', h, _) | Some_hash (k', h, _), View (k, o) ->
      if k <> k' then
        fail at "PaymentKey compares with SomeKey, ScriptHash with SomeScript"
      else
        let p = if k = Key then IR.OutPaysPkh h else IR.OutPaysScript h in
        Ir (wrap (IR.ETxOutProj (p, o, sp at)), IR.TBool)
  | (View _ | Some_hash _), _ | _, (View _ | Some_hash _) ->
      fail at "a PaymentKey/ScriptHash view only compares with SomeKey/SomeScript"
  | Redeemer, other | other, Redeemer -> (
      (* Compare the raw redeemer with a typed value as Data. *)
      match other with
      | Ir (e, t) ->
          let d =
            if t = IR.TOpaqueData then e
            else IR.EUnop (IR.EncodeData t, e, sp at)
          in
          eq (IR.ERedeemer (IR.TOpaqueData, sp at)) d
      | _ -> fail at "cannot compare the raw redeemer with this value")
  | Datum, _ | _, Datum ->
      fail at "cast the datum with 'as T' before comparing it"
  | _ ->
      let ea, ta = to_ir at va and eb, tb = to_ir at vb in
      if IR.equal_ty ta tb
         || (IR.is_int_like ta && IR.is_int_like tb)
         || (IR.is_bytes_like ta && IR.is_bytes_like tb)
      then eq ea eb
      else if IR.is_data_ty ta && IR.is_data_ty tb then (
        (* One side is opaque Data, the other typed: compare as Data. *)
        let enc e t = if t = IR.TOpaqueData then e else IR.EUnop (IR.EncodeData t, e, sp at) in
        if ta = IR.TOpaqueData || tb = IR.TOpaqueData then
          eq (enc ea ta) (enc eb tb)
        else
          fail at
            (Printf.sprintf "cannot compare %s with %s" (ty_name ta) (ty_name tb)))
      else
        fail at
          (Printf.sprintf "cannot compare %s with %s" (ty_name ta) (ty_name tb))

and elab_foldcase ctx env root ret arms at : v =
  let ret_ty =
    match resolve_ty ctx ret with
    | S_ir t -> t
    | _ -> fail at "a 'fold case' result type must be a plain type"
  in
  let root_e =
    match elab ctx env root with
    | Datum -> IR.EDatum (IR.TOpaqueData, sp at)
    | Redeemer -> IR.ERedeemer (IR.TOpaqueData, sp at)
    | Ir (e, IR.TOpaqueData) -> e
    | Ir (e, t) when is_data_rep t -> IR.EUnop (IR.EncodeData t, e, sp at)
    | v -> fail (span_of_expr root) ("'fold case' needs a Data root, found " ^ v_name v)
  in
  if arms = [] then fail at "'fold case' needs at least one arm";
  let seen_tags = ref [] in
  let ir_arms =
    List.map
      (fun (a : fold_arm) ->
        let tag, declared =
          match (a.fa_ctor, a.fa_tag) with
          | _, Some n -> (n, [])
          | Some id, None -> (
              match SMap.find_opt (key id.text) ctx.ctors with
              | Some (_, va) -> (va.IR.arm_tag, va.IR.arm_fields)
              | None ->
                  fail_name id.at
                    (Printf.sprintf
                       "unknown constructor '%s' in 'fold case' (declare the \
                        recursive type, or write 'constr N')" id.text))
          | None, None -> fail a.fa_at "internal: fold arm without a constructor"
        in
        if List.mem tag !seen_tags then
          fail a.fa_at
            (Printf.sprintf "two 'fold case' arms use tag %d" tag);
        seen_tags := tag :: !seen_tags;
        let seen_names = ref [] in
        let specs_binders =
          List.mapi
            (fun i (f : fold_field) ->
              if List.mem (key f.ff_name.text) !seen_names then
                fail_name f.ff_name.at
                  (Printf.sprintf "fold binder '%s' is bound twice" f.ff_name.text);
              seen_names := key f.ff_name.text :: !seen_names;
              let fresh_name = fresh ctx f.ff_name.text in
              match f.ff_kind with
              | F_leaf (Some ty) ->
                  let t = data_ty ctx ty in
                  (IR.TfLeaf (fresh_name, t), (f.ff_name, fresh_name, t))
              | F_leaf None -> (
                  match List.nth_opt declared i with
                  | Some (_, t) ->
                      (IR.TfLeaf (fresh_name, t), (f.ff_name, fresh_name, t))
                  | None ->
                      fail f.ff_at
                        "a leaf fold binder needs a type (write 'x: T')")
              | F_child ->
                  (IR.TfChild fresh_name, (f.ff_name, fresh_name, ret_ty))
              | F_childlist ->
                  ( IR.TfChildList fresh_name,
                    (f.ff_name, fresh_name, IR.TList ret_ty) )
              | F_auto -> (
                  match List.nth_opt declared i with
                  | Some (_, IR.TOpaqueData) ->
                      (IR.TfChild fresh_name, (f.ff_name, fresh_name, ret_ty))
                  | Some (_, IR.TList IR.TOpaqueData) ->
                      ( IR.TfChildList fresh_name,
                        (f.ff_name, fresh_name, IR.TList ret_ty) )
                  | Some (_, t) ->
                      (IR.TfLeaf (fresh_name, t), (f.ff_name, fresh_name, t))
                  | None ->
                      fail f.ff_at
                        "a bare fold binder needs a declared constructor \
                         field (write 'x: T', 'child x' or 'children xs')"))
            a.fa_fields
        in
        let specs = List.map fst specs_binders in
        let env' =
          List.fold_left
            (fun env (id, n, t) ->
              SMap.add (key id.text)
                { sty = S_ir t; cur = Some (Ir (IR.EVar (n, sp id.at), t)); assignable = false }
                env)
            env (List.map snd specs_binders)
        in
        let body_v = elab ctx env' a.fa_body in
        let body_e = fst (to_ir a.fa_at (coerce ctx a.fa_at body_v (S_ir ret_ty))) in
        { IR.ta_tag = tag; ta_arity = IR.Exact_arity; ta_fields = specs; ta_body = body_e })
      arms
  in
  Ir
    ( IR.EFoldTree
        ({ ft_root = root_e; ft_result_ty = ret_ty; ft_arms = ir_arms }, sp at),
      ret_ty )

and elab_call ctx env callee args at : v =
  match callee with
  | E_field (base, f, _)
    when (match base with
         | E_name q -> SMap.mem (key q.text) env
         | _ -> true)
         && List.mem (key f.text) [ "datumbyhash"; "redeemerof" ]
         && (match elab ctx env base with Pseudo TxInfo -> true | _ -> false)
    ->
      (* Method form: [Tx.DatumByHash(h)] is [TxDatumByHash(Tx, h)]. *)
      elab_builtin ctx env f (base :: args) at
  | _ -> elab_call_named ctx env callee args at

and elab_call_named ctx env callee args at : v =
  let name =
    match callee with
    | E_name id -> id
    | E_field (E_name q, f, _)
      when (not (SMap.mem (key q.text) env))
           && List.mem (key q.text) ctx.units ->
        f
    | _ -> unsupported at "only named routines can be called"
  in
  let k = key name.text in
  (* Direct call through a callback parameter: [cb(x)] where [cb] is
     bound (by specialisation) to a concrete named routine. *)
  let env_cb =
    match (callee, SMap.find_opt k env) with
    | E_name _, Some { cur = Some (Fn_ref fr); _ } -> Some fr
    | _ -> None
  in
  match env_cb with
  | Some fr ->
      if List.length args <> List.length fr.fr_params then
        fail at
          (Printf.sprintf "'%s' takes %d argument(s), found %d" name.text
             (List.length fr.fr_params) (List.length args));
      let ir_args =
        List.fold_right2
          (fun a (_, pty) acc ->
            let v = elab ctx env a in
            let v = coerce ctx (span_of_expr a) v pty in
            if is_pseudo_sty pty then acc else fst (to_ir at v) :: acc)
          args fr.fr_params []
      in
      let call = IR.ECall (fr.fr_name, ir_args, sp at) in
      (match fr.fr_ret with
      | Some (S_ir t) -> Ir (call, t)
      | Some S_out -> Out call
      | Some S_val -> Val call
      | Some (S_pseudo _ | S_fn _) | None -> Ir (call, IR.TUnit))
  | None -> (
  match SMap.find_opt k ctx.ho_fns with
  | Some ho ->
      (* Static higher-order specialisation: clone the helper as a fresh
         first-order [H__spec_<n>] with each callback parameter
         substituted by the concrete routine passed here. *)
      if Some k = Option.map key ctx.current_fn then
        unsupported name.at
          "recursion is refused: PasCard routines must have an acyclic call \
           graph";
      if List.length args <> List.length ho.ho_sig.fs_params then
        fail at
          (Printf.sprintf "'%s' takes %d argument(s), found %d" name.text
             (List.length ho.ho_sig.fs_params) (List.length args));
      let materialize l =
        match ctx.on_lambda with
        | Some f -> f ctx env l
        | None -> fail name.at "internal: anonymous functions are not available here"
      in
      let resolve_cb a pty =
        let fr : fn_ref =
          match a with
          | E_name id2 -> (
              match SMap.find_opt (key id2.text) env with
              | Some { cur = Some (Fn_ref fr); _ } -> fr
              | _ -> (
                  match SMap.find_opt (key id2.text) ctx.fns with
                  | Some fs2 ->
                      if SMap.mem (key id2.text) ctx.ho_fns then
                        fail (span_of_expr a)
                          "a higher-order helper cannot itself be passed as \
                           a callback; pass a concrete named function or lambda"
                      else
                        { fr_name = fs2.fs_name; fr_params = fs2.fs_params; fr_ret = fs2.fs_ret }
                  | None ->
                      fail_name id2.at
                        (Printf.sprintf "unknown function '%s'" id2.text)))
          | E_lambda _ -> materialize (match elab ctx env a with Lambda_v l -> l | _ -> fail (span_of_expr a) "internal: lambda")
          | _ -> (
              match elab ctx env a with
              | Fn_ref fr -> fr
              | Lambda_v l -> materialize l
              | v ->
                  fail (span_of_expr a)
                    ("a callback argument must be a named function or an \
                      anonymous 'function', found " ^ v_name v))
        in
        (match pty with
        | S_fn (ps, r) ->
            let ok =
              List.length fr.fr_params = List.length ps
              && List.for_all2 sty_eq (List.map snd fr.fr_params) ps
              && (match (fr.fr_ret, r) with
                  | None, None -> true
                  | Some x, Some y -> sty_eq x y
                  | _ -> false)
            in
            if not ok then
              fail (span_of_expr a)
                (Printf.sprintf
                   "'%s' does not have the callback type expected by '%s'"
                   fr.fr_name name.text)
        | _ -> fail (span_of_expr a) "internal: callback resolution");
        fr
      in
      let ir_args, assigns =
        List.fold_left2
          (fun (acc_args, acc_as) a (pname, pty) ->
            match pty with
            | S_fn _ ->
                (acc_args, (pname, resolve_cb a pty) :: acc_as)
            | _ ->
                let v = elab ctx env a in
                let v = coerce ctx (span_of_expr a) v pty in
                if is_pseudo_sty pty then (acc_args, acc_as)
                else (fst (to_ir at v) :: acc_args, acc_as))
          ([], []) args ho.ho_sig.fs_params
      in
      (* Refuse a specialisation cycle locatedly: an ancestor clone is
         still being lowered and (transitively) calls this helper, so
         neither clone can ever finish. The direct-self case above is
         the one-step instance; this catches mutual cycles. *)
      if spec_in_progress ctx k then
        unsupported name.at
          (Printf.sprintf
             "cyclic higher-order specialisation: '%s' is already being \
              specialised (%s); PasCard routines must have an acyclic \
              specialisation graph"
             name.text
             (String.concat " -> " (spec_chain ctx @ [ name.text ])));
      let spec_name =
        match ctx.on_ho_call with
        | Some f -> f ctx k (List.rev assigns) at
        | None -> fail name.at "internal: higher-order specialisation is not available here"
      in
      let call = IR.ECall (spec_name, List.rev ir_args, sp at) in
      (match ho.ho_sig.fs_ret with
      | Some (S_ir t) -> Ir (call, t)
      | Some S_out -> Out call
      | Some S_val -> Val call
      | Some (S_pseudo _ | S_fn _) | None -> Ir (call, IR.TUnit))
  | None -> (
  match SMap.find_opt k ctx.fns with
  | Some fs ->
      if Some k = Option.map key ctx.current_fn then
        unsupported name.at
          "recursion is refused: PasCard routines must have an acyclic call \
           graph";
      if List.length args <> List.length fs.fs_params then
        fail at
          (Printf.sprintf "'%s' takes %d argument(s), found %d" name.text
             (List.length fs.fs_params) (List.length args));
      let ir_args =
        List.fold_right2
          (fun a (_, pty) acc ->
            let v = elab ctx env a in
            let v = coerce ctx (span_of_expr a) v pty in
            if is_pseudo_sty pty then acc else fst (to_ir at v) :: acc)
          args fs.fs_params []
      in
      let call = IR.ECall (fs.fs_name, ir_args, sp at) in
      (match fs.fs_ret with
      | Some (S_ir t) -> Ir (call, t)
      | Some S_out -> Out call
      | Some S_val -> Val call
      | Some (S_pseudo _ | S_fn _) | None ->
          (* A procedure: only legal as a statement ([Unit]). *)
          Ir (call, IR.TUnit))
  | None -> (
      match SMap.find_opt k ctx.types with
      | Some (Ty (S_ir (IR.TRecord r as rt))) ->
          if List.length args <> List.length r.fields then
            fail at
              (Printf.sprintf "record %s has %d field(s), found %d argument(s)"
                 r.name (List.length r.fields) (List.length args));
          let fs =
            List.map2
              (fun a (_, ft) ->
                want ctx (span_of_expr a) (elab ctx env a) ft)
              args r.fields
          in
          Ir (IR.EMakeRecord (rt, fs, sp at), rt)
      | Some (Ty (S_ir t)) -> type_conversion ctx env name t args at
      | Some _ -> unsupported name.at "this type has no constructor"
      | None -> (
          match SMap.find_opt k ctx.ctors with
          | Some (vty, a) ->
              if List.length args <> List.length a.IR.arm_fields then
                fail at
                  (Printf.sprintf "constructor '%s' takes %d argument(s)"
                     name.text
                     (List.length a.IR.arm_fields));
              let fs =
                List.map2
                  (fun x (_, ft) ->
                    want ctx (span_of_expr x) (elab ctx env x) ft)
                  args a.IR.arm_fields
              in
              Ir (IR.EMakeVariant (vty, a.IR.arm_tag, fs, sp at), vty)
          | None -> elab_builtin ctx env name args at))))

(** [PaymentKeyHash('hex')], [Integer(x)], [AssetName('TKN')] ... *)
and type_conversion ctx env name (t : IR.ty) args at : v =
  match args with
  | [ E_str (s, sat) ] when IR.is_bytes_like t ->
      let raw =
        match t with
        | IR.TAssetName | IR.TBytes -> s
        | _ -> hex_decode sat s
      in
      (match t with
      | IR.THash28 when String.length raw <> 28 ->
          fail sat
            (Printf.sprintf "%s needs exactly 28 bytes (56 hex digits), found %d"
               name.text (String.length raw))
      | IR.THash32 when String.length raw <> 32 ->
          fail sat
            (Printf.sprintf "%s needs exactly 32 bytes (64 hex digits), found %d"
               name.text (String.length raw))
      | IR.TAssetName when String.length raw > 32 ->
          fail sat "an asset name is at most 32 bytes"
      | _ -> ());
      Ir (e_bytes at raw, IR.TBytes)
  | [ a ] ->
      let v = elab ctx env a in
      coerce ctx at v (S_ir t)
  | _ -> fail at (Printf.sprintf "%s takes one argument" name.text)

(* ------------------------------------------------------------------ *)
(* Builtins                                                            *)
(* ------------------------------------------------------------------ *)

and elab_builtin ctx env (name : ident) args at : v =
  let k = key name.text in
  let n = List.length args in
  let arity want_n =
    if n <> want_n then
      fail at
        (Printf.sprintf "%s takes %d argument(s), found %d" name.text want_n n)
  in
  let arg i = List.nth args i in
  let el i = elab ctx env (arg i) in
  let at_arg i = span_of_expr (arg i) in
  let tx i =
    match el i with
    | Pseudo TxInfo -> ()
    | _ -> fail (at_arg i) "expected the transaction (Ctx.TxInfo)"
  in
  let bool_ e = Ir (e, IR.TBool) in
  let bytes i = bytes_arg (at_arg i) (el i) in
  let intv i = int_arg (at_arg i) (el i) in
  let fence f =
    arity 2;
    (match el 0 with
    | Pseudo (Validity | TxInfo) -> ()
    | _ -> fail (at_arg 0) "expected the validity range (Ctx.TxInfo.Validity)");
    bool_ (IR.EFence (f, intv 1, sp at))
  in
  let unop_bytes op ~out =
    arity 1;
    let e, _ = bytes 0 in
    Ir (IR.EUnop (op, e, sp at), out)
  in
  let ternary op ~out check =
    arity 3;
    let a = check 0 and b = check 1 and c = check 2 in
    Ir (IR.ETernop (op, a, b, c, sp at), out)
  in
  let bytes_e i = fst (bytes i) in
  match k with
  | "signedby" ->
      arity 2;
      tx 0;
      let key, _ = bytes 1 in
      bool_ (any_equal ctx at IR.TxSignatories key)
  | "startsatorafter" -> fence IR.StartsAtOrAfter
  | "startsafter" -> fence IR.StartsAfter
  | "endsbefore" -> fence IR.EndsBefore
  | "endsatorbefore" -> fence IR.EndsAtOrBefore
  | "ownscripthash" -> (
      arity 2;
      tx 0;
      (match el 1 with
      | Pseudo OutRef -> ()
      | Ir (_, IR.TOpaqueData) -> ()
      | _ -> fail (at_arg 1) "expected the spent TxOutRef (Spend.TxOutRef)");
      need_purpose ctx at SC.Spending "OwnScriptHash";
      Ir (IR.EOwnScriptHash (sp at), IR.THash28))
  | "valuepaidtoatleast" ->
      arity 3;
      tx 0;
      let who, _ = bytes 1 in
      let total = sum_paid ctx at who (fun o -> IR.ETxOutProj (IR.OutLovelace, o, sp at)) in
      bool_ (binop at IR.Gte total (intv 2))
  | "assetof" -> (
      arity 3;
      match el 0 with
      | Val o ->
          let policy, _ = bytes 1 and token, _ = bytes 2 in
          Ir
            ( IR.ETxOutProj (IR.OutAsset { policy; token }, o, sp at),
              IR.TInt )
      | _ -> fail (at_arg 0) "AssetOf needs a TxOut value (Out.Value)")
  | "lovelaceof" | "adaof" -> (
      arity 1;
      match el 0 with
      | Val o -> Ir (IR.ETxOutProj (IR.OutLovelace, o, sp at), IR.TInt)
      | _ -> fail (at_arg 0) (name.text ^ " needs a TxOut value (Out.Value)"))
  | "valueqtyof" -> (
      arity 3;
      let v =
        match el 0 with
        | Val o -> IR.ETxOutProj (IR.OutValueData, o, sp at)
        | Ir (e, t) when IR.equal_ty t value_map_ty -> e
        | _ ->
            fail (at_arg 0)
              "ValueQtyOf needs a Value map (Out.ValueData, In.ValueData or Tx.MintData)"
      in
      let policy, _ = bytes 1 and token, _ = bytes 2 in
      Ir (IR.EValueQty (v, policy, token, sp at), IR.TInt))
  | "valuelovelaceof" -> (
      arity 1;
      let v =
        match el 0 with
        | Val o -> IR.ETxOutProj (IR.OutValueData, o, sp at)
        | Ir (e, t) when IR.equal_ty t value_map_ty -> e
        | _ ->
            fail (at_arg 0)
              "ValueLovelaceOf needs a Value map (Out.ValueData, In.ValueData or Tx.MintData)"
      in
      Ir (IR.EValueLovelace (v, sp at), IR.TInt))
  | "listat" -> (
      arity 2;
      let idx = intv 1 in
      let elt = fresh ctx "el" and ix = fresh ctx "ix" in
      let evar x = IR.EVar (x, sp at) in
      let find c wrap =
        let ety = IR.collection_elem_ty c in
        wrap
          (IR.EFindUnique
             ( {
                 find_coll = c;
                 find_elem = elt;
                 find_index = ix;
                 find_pred = binop at IR.Eq (evar ix) idx;
                 find_ty = ety;
                 find_body = evar elt;
               },
               sp at ))
      in
      match el 0 with
      | Coll (c, Out_elem) -> find c (fun e -> Out e)
      | Coll (c, _) -> find c (fun e -> Ir (e, IR.collection_elem_ty c))
      | Ir (l, IR.TList t) when IR.equal_ty t IR.TOpaqueData ->
          (* Data lists (UnListData / UnConstrFields results) fold as
             Data: the element type is exact, so positional reads are
             sound. Typed non-Data lists keep the 'for' loop. *)
          find (IR.UserList l) (fun e -> Ir (e, IR.TOpaqueData))
      | Ir (l, IR.TList t) ->
          (* Typed lists: total positional read as [option of T]. *)
          Ir
            ( IR.EListAt (l, idx, sp at),
              IR.TOption { some_tag = 0; none_tag = 1; elem = t } )
      | _ ->
          fail (at_arg 0)
            "ListAt needs a ledger collection (Tx.Inputs, Tx.Outputs, Tx.Mint, ...) or a Data list; loop over a typed list with 'for' instead")
  | "nil" ->
      arity 0;
      List_nil
  | "listrev" -> (
      arity 1;
      match el 0 with
      | Ir (l, IR.TList t) -> Ir (IR.EListRev (l, sp at), IR.TList t)
      | Ir (l, IR.TOpaqueData) ->
          Ir (IR.EListRev (l, sp at), IR.TList IR.TOpaqueData)
      | v ->
          fail (at_arg 0)
            ("ListRev needs a typed list, found " ^ v_name v))
  | "mapat" -> (
      arity 2;
      let idx = intv 1 in
      let opt_tuple k vt =
        IR.TOption { some_tag = 0; none_tag = 1; elem = IR.TTuple [ k; vt] }
      in
      match el 0 with
      | Ir (m, IR.TMap { key; value }) ->
          Ir (IR.EMapAt (m, idx, sp at), opt_tuple key value)
      | Coll (IR.TxWithdrawals, _) ->
          Ir
            ( IR.EMapAt (IR.ETxWithdrawals (sp at), idx, sp at),
              opt_tuple IR.TOpaqueData IR.TInt )
      | Coll (IR.TxRedeemers, _) ->
          Ir
            ( IR.EMapAt (IR.ETxRedeemers (sp at), idx, sp at),
              opt_tuple IR.TOpaqueData IR.TOpaqueData )
      | Coll (IR.TxDatums, _) ->
          Ir
            ( IR.EMapAt (IR.ETxDatums (sp at), idx, sp at),
              opt_tuple IR.THash32 IR.TOpaqueData )
      | v ->
          fail (at_arg 0)
            ("MapAt needs a 'map of K to V' value or Tx.Withdrawals / \
              Tx.Redeemers / Tx.Datums, found " ^ v_name v))
  | "somekey" | "somescript" ->
      arity 1;
      let e, t = bytes 0 in
      Some_hash ((if k = "somekey" then Key else Script), e, t)
  | "sha256of" ->
      arity 3;
      tx 0;
      let pre, _ = bytes 1 and digest, _ = bytes 2 in
      bool_
        (binop at IR.Eq (IR.EUnop (IR.Sha2_256, pre, sp at)) digest)
  | "sha256" | "sha2_256" -> unop_bytes IR.Sha2_256 ~out:IR.TBytes
  | "sha3_256" -> unop_bytes IR.Sha3_256 ~out:IR.TBytes
  | "blake2b_256" -> unop_bytes IR.Blake2b_256 ~out:IR.TBytes
  | "blake2b_224" -> unop_bytes IR.Blake2b_224 ~out:IR.TBytes
  | "keccak_256" -> unop_bytes IR.Keccak_256 ~out:IR.TBytes
  | "length" | "bytelength" -> (
      arity 1;
      match el 0 with
      | Ir (e, t) when IR.is_bytes_like t ->
          Ir (IR.EUnop (IR.ByteLength, e, sp at), IR.TInt)
      | Ir (e, IR.TList _) | Ir (e, IR.TOpaqueData) ->
          Ir (IR.EListLen (e, sp at), IR.TInt)
      | _ -> fail (at_arg 0) "Length needs Bytes or a list")
  | "complementbytes" -> unop_bytes IR.ComplementBytes ~out:IR.TBytes
  | "append" ->
      arity 2;
      Ir (binop at IR.AppendBytes (bytes_e 0) (bytes_e 1), IR.TBytes)
  | "cons" -> (
      arity 2;
      match el 1 with
      | Ir (tl, IR.TList t) ->
          let hd = want ctx (at_arg 0) (el 0) t in
          Ir (IR.EListCons (hd, tl, sp at), IR.TList t)
      | List_nil -> (
          match el 0 with
          | Ir (hd, t) ->
              Ir (IR.EListCons (hd, IR.EListNil (t, sp at), sp at), IR.TList t)
          | v ->
              fail (at_arg 0)
                ("Cons needs a typed head element, found " ^ v_name v))
      | v ->
          (* Reuse the already-elaborated tail: re-elaborating arg 1
             here made nested Cons chains exponential (each level
             elaborated its tail twice), which hung CU-106. *)
          Ir (binop at IR.ConsByte (intv 0) (fst (bytes_arg (at_arg 1) v)), IR.TBytes))
  | "byteat" ->
      arity 2;
      Ir (binop at IR.IndexByte (bytes_e 0) (intv 1), IR.TInt)
  | "slice" -> ternary IR.SliceBytes ~out:IR.TBytes (fun i ->
        if i < 2 then intv i else bytes_e i)
  | "muldiv" -> ternary IR.MulDiv ~out:IR.TInt intv
  | "verifyed25519" -> ternary IR.VerifyEd25519 ~out:IR.TBool bytes_e
  | "verifyecdsasecp256k1" ->
      ternary IR.VerifyEcdsaSecp256k1 ~out:IR.TBool bytes_e
  | "verifyschnorrsecp256k1" ->
      ternary IR.VerifySchnorrSecp256k1 ~out:IR.TBool bytes_e
  | "lookup" -> (
      arity 2;
      match el 0 with
      | Ir (m, IR.TMap { key = kt; value = vt }) ->
          let k = want ctx (at_arg 1) (el 1) kt in
          Ir
            ( IR.EMapLookup (m, k, sp at),
              IR.TOption { some_tag = 0; none_tag = 1; elem = vt } )
      | _ -> fail (at_arg 0) "Lookup needs a 'map of K to V' value")
  | "hex" -> (
      match args with
      | [ E_str (s, sat) ] -> Ir (e_bytes at (hex_decode sat s), IR.TBytes)
      | _ -> fail at "Hex takes one string literal")
  | "mintsexactlyone" ->
      arity 1;
      tx 0;
      need_purpose ctx at SC.Minting "MintsExactlyOne";
      let own () =
        IR.EUnop (IR.DecodeData IR.THash28, IR.EScriptSubject (sp at), sp at)
      in
      let entry el = IR.EUnop (IR.DecodeData mint_entry_ty, el, sp at) in
      let own_pred el =
        binop at IR.Eq (IR.EProject (entry el, 0, sp at)) (own ())
      in
      let count =
        mk_fold ctx at ~coll:IR.TxMintFlattened ~acc_ty:IR.TInt
          ~init:(e_int at 0) ~pred:own_pred
          ~body:(fun acc _ -> binop at IR.Add acc (e_int at 1))
          ()
      in
      let qty =
        mk_fold ctx at ~coll:IR.TxMintFlattened ~acc_ty:IR.TInt
          ~init:(e_int at 0) ~pred:own_pred
          ~body:(fun acc el ->
            binop at IR.Add acc (IR.EProject (entry el, 2, sp at)))
          ()
      in
      bool_
        (binop at IR.And
           (binop at IR.Eq count (e_int at 1))
           (binop at IR.Eq qty (e_int at 1)))
  | "authorityspent" ->
      arity 3;
      tx 0;
      let id =
        match arg 1 with
        | E_str (s, sat) ->
            let raw = hex_decode sat s in
            if String.length raw <> 32 then
              fail sat "a transaction id is exactly 32 bytes (64 hex digits)";
            e_bytes at raw
        | _ -> bytes_e 1
      in
      let idx = intv 2 in
      let entry el = IR.EUnop (IR.DecodeData txin_ty, el, sp at) in
      let outref el = IR.EProject (entry el, 0, sp at) in
      bool_
        (mk_fold ctx at ~coll:IR.TxInputs ~acc_ty:IR.TBool
           ~init:(e_bool at false)
           ~body:(fun acc el ->
             binop at IR.Or acc
               (binop at IR.And
                  (binop at IR.Eq (IR.EProject (outref el, 0, sp at)) id)
                  (binop at IR.Eq (IR.EProject (outref el, 1, sp at)) idx)))
           ())
  | "withdrawsfrom" ->
      arity 2;
      tx 0;
      let cred = cred_data ctx at (el 1) in
      bool_
        (mk_fold ctx at ~coll:IR.TxWithdrawals ~acc_ty:IR.TBool
           ~init:(e_bool at false)
           ~body:(fun acc el ->
             binop at IR.Or acc
               (binop at IR.Eq (IR.EProject (el, 0, sp at)) cred))
           ())
  | "withdrawsatleast" ->
      arity 3;
      tx 0;
      let cred = cred_data ctx at (el 1) in
      let total =
        mk_fold ctx at ~coll:IR.TxWithdrawals ~acc_ty:IR.TInt
          ~init:(e_int at 0)
          ~pred:(fun el -> binop at IR.Eq (IR.EProject (el, 0, sp at)) cred)
          ~body:(fun acc el ->
            binop at IR.Add acc (IR.EProject (el, 1, sp at)))
          ()
      in
      bool_ (binop at IR.Gte total (intv 2))
  | "rewardcredis" ->
      arity 2;
      need_purpose ctx at SC.Rewarding "RewardCredIs";
      bool_
        (binop at IR.Eq (IR.EScriptSubject (sp at)) (cred_data ctx at (el 1)))
  | "txfee" ->
      arity 1;
      tx 0;
      Ir (IR.ETxFee (sp at), IR.TInt)
  (* NOTE: no TxId() function: the TxId type name shadows function position
     (types resolve before builtins in a call), so the id is read as the
     [Ctx.TxInfo.TxId]/[Ctx.TxInfo.Id] field. *)
  | "inoutref" ->
      arity 1;
      (match el 0 with
      | Ir (e, IR.TOpaqueData) -> Ir (IR.ETxInProj (IR.InOutRef, e, sp at), IR.TOpaqueData)
      | _ -> fail (at_arg 0) "InOutRef needs a TxInputs element (Data)")
  | "inoutreftxid" ->
      arity 1;
      (match el 0 with
      | Ir (e, IR.TOpaqueData) -> Ir (IR.ETxInProj (IR.InOutRefTxId, e, sp at), IR.THash32)
      | _ -> fail (at_arg 0) "InOutRefTxId needs a TxInputs element (Data)")
  | "inoutrefidx" ->
      arity 1;
      (match el 0 with
      | Ir (e, IR.TOpaqueData) -> Ir (IR.ETxInProj (IR.InOutRefIdx, e, sp at), IR.TInt)
      | _ -> fail (at_arg 0) "InOutRefIdx needs a TxInputs element (Data)")
  | "inoutput" ->
      arity 1;
      (match el 0 with
      | Ir (e, IR.TOpaqueData) -> Out (IR.ETxInProj (IR.InOutput, e, sp at))
      | _ -> fail (at_arg 0) "InOutput needs a TxInputs element (Data)")
  | "inlovelace" ->
      arity 1;
      (match el 0 with
      | Ir (e, IR.TOpaqueData) ->
          Ir (IR.ETxInProj (IR.InTxOut IR.OutLovelace, e, sp at), IR.TInt)
      | _ -> fail (at_arg 0) "InLovelace needs a TxInputs element (Data)")
  | "inasset" -> (
      arity 3;
      match el 0 with
      | Ir (e, IR.TOpaqueData) ->
          let policy, _ = bytes 1 and token, _ = bytes 2 in
          Ir (IR.ETxInProj (IR.InTxOut (IR.OutAsset { policy; token }), e, sp at), IR.TInt)
      | _ -> fail (at_arg 0) "InAsset needs a TxInputs element (Data)")
  | "ininlinedatum" ->
      arity 1;
      (match el 0 with
      | Ir (e, IR.TOpaqueData) ->
          Ir (IR.ETxInProj (IR.InTxOut IR.OutInlineDatum, e, sp at), IR.TOpaqueData)
      | _ -> fail (at_arg 0) "InInlineDatum needs a TxInputs element (Data)")
  | "inhasinlinedatum" ->
      arity 1;
      (match el 0 with
      | Ir (e, IR.TOpaqueData) ->
          Ir (IR.ETxInProj (IR.InTxOut IR.OutHasInlineDatum, e, sp at), IR.TBool)
      | _ -> fail (at_arg 0) "InHasInlineDatum needs a TxInputs element (Data)")
  | "indatumhash" ->
      arity 1;
      (match el 0 with
      | Ir (e, IR.TOpaqueData) ->
          Ir (IR.ETxInProj (IR.InTxOut IR.OutDatumHash, e, sp at), IR.THash32)
      | _ -> fail (at_arg 0) "InDatumHash needs a TxInputs element (Data)")
  | "invaluedata" ->
      arity 1;
      (match el 0 with
      | Ir (e, IR.TOpaqueData) ->
          Ir (IR.ETxInProj (IR.InTxOut IR.OutValueData, e, sp at), value_map_ty)
      | _ -> fail (at_arg 0) "InValueData needs a TxInputs element (Data)")
  | "inpaymentkeyhash" ->
      arity 1;
      (match el 0 with
      | Ir (e, IR.TOpaqueData) ->
          Ir (IR.ETxInProj (IR.InTxOut IR.OutPaymentPkh, e, sp at), IR.TBytes)
      | _ -> fail (at_arg 0) "InPaymentKeyHash needs a TxInputs element (Data)")
  | "inscripthash" ->
      arity 1;
      (match el 0 with
      | Ir (e, IR.TOpaqueData) ->
          Ir (IR.ETxInProj (IR.InTxOut IR.OutScriptHash, e, sp at), IR.THash28)
      | _ -> fail (at_arg 0) "InScriptHash needs a TxInputs element (Data)")
  | "inpayskey" -> (
      arity 2;
      match el 0 with
      | Ir (e, IR.TOpaqueData) ->
          let who, _ = bytes 1 in
          bool_ (IR.ETxInProj (IR.InTxOut (IR.OutPaysPkh who), e, sp at))
      | _ -> fail (at_arg 0) "InPaysKey needs a TxInputs element (Data)")
  | "inpaysscript" -> (
      arity 2;
      match el 0 with
      | Ir (e, IR.TOpaqueData) ->
          let who, _ = bytes 1 in
          bool_ (IR.ETxInProj (IR.InTxOut (IR.OutPaysScript who), e, sp at))
      | _ -> fail (at_arg 0) "InPaysScript needs a TxInputs element (Data)")
  | "withdrawalof" ->
      arity 2;
      tx 0;
      let cred =
        match el 1 with
        | (Ir (_, IR.THash28) as v) -> cred_data ctx at v
        | Ir (e, IR.TOpaqueData) -> e
        | _ -> fail (at_arg 1) "WithdrawalOf needs a credential (PaymentKeyHash or Data)"
      in
      Ir (IR.EWithdrawOf (cred, sp at), IR.TInt)
  | "mintqty" ->
      arity 3;
      tx 0;
      let policy, _ = bytes 1 and token, _ = bytes 2 in
      Ir (IR.EMintQty (policy, token, sp at), IR.TInt)
  | "serialise" | "serialize" ->
      arity 1;
      (match el 0 with
      | Ir (e, t) when t = IR.TOpaqueData ->
          Ir (IR.EUnop (IR.SerialiseData, e, sp at), IR.TBytes)
      | Ir (e, t) when IR.is_data_ty t ->
          Ir (IR.EUnop (IR.SerialiseData, IR.EUnop (IR.EncodeData t, e, sp at), sp at), IR.TBytes)
      | _ -> fail (at_arg 0) "Serialise needs a Data value")
  | "bitand" ->
      arity 2;
      Ir (binop at IR.BitAnd (bytes_e 0) (bytes_e 1), IR.TBytes)
  | "bitor" ->
      arity 2;
      Ir (binop at IR.BitOr (bytes_e 0) (bytes_e 1), IR.TBytes)
  | "bitxor" ->
      arity 2;
      Ir (binop at IR.BitXor (bytes_e 0) (bytes_e 1), IR.TBytes)
  | "listcontains" | "listmem" -> (
      arity 2;
      match el 1 with
      | Ir (l, IR.TList t) ->
          let k = want ctx (at_arg 0) (el 0) t in
          bool_ (IR.EListMem (k, l, sp at))
      | Ir (l, IR.TOpaqueData) -> (
          match el 0 with
          | Ir (e, t) when t = IR.TOpaqueData ->
              bool_ (IR.EListMem (e, l, sp at))
          | Ir (e, t) when IR.is_data_ty t ->
              bool_ (IR.EListMem (IR.EUnop (IR.EncodeData t, e, sp at), l, sp at))
          | _ -> fail (at_arg 0) "ListContains needs a Data element for a Data list")
      | _ -> fail (at_arg 1) "ListContains needs a list")
  (* ---- Wave 3d-3: TxInfo maps, Data, bytes/bit, BLS builtins ---- *)
  | "datumbyhash" | "txdatumbyhash" ->
      arity 2;
      tx 0;
      let h, _ = bytes 1 in
      Ir
        ( IR.ETxDatumLookup (h, sp at),
          IR.TOption { some_tag = 0; none_tag = 1; elem = IR.TOpaqueData } )
  | "redeemerof" | "txredeemerof" ->
      arity 2;
      tx 0;
      let purpose = want ctx (at_arg 1) (el 1) IR.TOpaqueData in
      Ir
        ( IR.ETxRedeemerLookup (purpose, sp at),
          IR.TOption { some_tag = 0; none_tag = 1; elem = IR.TOpaqueData } )
  | "mapkeys" -> (
      arity 1;
      match el 0 with
      | Ir (m, IR.TMap { key; _ }) ->
          Ir (IR.EMapKeys (m, sp at), IR.TList key)
      | _ -> fail (at_arg 0) "MapKeys needs a 'map of K to V' value")
  | "mapentries" -> (
      arity 1;
      match el 0 with
      | Ir (m, IR.TMap { key; value }) ->
          Ir (IR.EMapEntries (m, sp at), IR.TList (IR.TTuple [ key; value ]))
      | _ -> fail (at_arg 0) "MapEntries needs a 'map of K to V' value")
  | "integertobytestring" ->
      arity 3;
      let be = want ctx (at_arg 0) (el 0) IR.TBool in
      Ir (IR.ETernop (IR.IntegerToByteString, be, intv 1, intv 2, sp at), IR.TBytes)
  | "bytestringtointeger" ->
      arity 2;
      let be = want ctx (at_arg 0) (el 0) IR.TBool in
      Ir (binop at IR.ByteStringToInteger be (bytes_e 1), IR.TInt)
  | "shiftbytes" ->
      arity 2;
      Ir (binop at IR.ShiftBytes (bytes_e 0) (intv 1), IR.TBytes)
  | "rotatebytes" ->
      arity 2;
      Ir (binop at IR.RotateBytes (bytes_e 0) (intv 1), IR.TBytes)
  | "readbit" ->
      arity 2;
      bool_ (binop at IR.ReadBit (bytes_e 0) (intv 1))
  | "writebits" ->
      arity 3;
      let idx = want ctx (at_arg 1) (el 1) (IR.TList IR.TInt) in
      let flag = want ctx (at_arg 2) (el 2) IR.TBool in
      Ir (IR.ETernop (IR.WriteBits, bytes_e 0, idx, flag, sp at), IR.TBytes)
  | "countsetbits" -> unop_bytes IR.CountSetBits ~out:IR.TInt
  | "findfirstsetbit" -> unop_bytes IR.FindFirstSetBit ~out:IR.TInt
  | "replicatebyte" ->
      arity 2;
      Ir (binop at IR.ReplicateByte (intv 0) (intv 1), IR.TBytes)
  | "ripemd160" | "ripemd_160" -> unop_bytes IR.Ripemd160 ~out:IR.TBytes
  | "expmodinteger" -> ternary IR.ExpModInteger ~out:IR.TInt intv
  | "constrdata" ->
      arity 2;
      let fields = want ctx (at_arg 1) (el 1) (IR.TList IR.TOpaqueData) in
      Ir (binop at IR.ConstrData (intv 0) fields, IR.TOpaqueData)
  | "listdata" ->
      arity 1;
      let l = want ctx (at_arg 0) (el 0) (IR.TList IR.TOpaqueData) in
      Ir (IR.EUnop (IR.ListData, l, sp at), IR.TOpaqueData)
  | "mapdata" ->
      arity 1;
      let l =
        want ctx (at_arg 0) (el 0)
          (IR.TList (IR.TTuple [ IR.TOpaqueData; IR.TOpaqueData ]))
      in
      Ir (IR.EUnop (IR.MapData, l, sp at), IR.TOpaqueData)
  | "idata" ->
      arity 1;
      Ir (IR.EUnop (IR.IData, intv 0, sp at), IR.TOpaqueData)
  | "bdata" ->
      arity 1;
      Ir (IR.EUnop (IR.BData, bytes_e 0, sp at), IR.TOpaqueData)
  | "unconstrtag" | "unconstrfields" | "unidata" | "unbdata" | "unlistdata"
  | "unmapdata" ->
      arity 1;
      let d = want ctx (at_arg 0) (el 0) IR.TOpaqueData in
      let op, out =
        match k with
        | "unconstrtag" -> (IR.UnConstrTag, IR.TInt)
        | "unconstrfields" -> (IR.UnConstrFields, IR.TList IR.TOpaqueData)
        | "unidata" -> (IR.UnIData, IR.TInt)
        | "unbdata" -> (IR.UnBData, IR.TBytes)
        | "unlistdata" -> (IR.UnListData, IR.TList IR.TOpaqueData)
        | _ ->
            ( IR.UnMapData,
              IR.TList (IR.TTuple [ IR.TOpaqueData; IR.TOpaqueData ]) )
      in
      Ir (IR.EUnop (op, d, sp at), out)
  | "blsg1add" | "blsg1equal" | "blsg2add" | "blsg2equal" | "blsmillerloop"
  | "blsmulmlresult" | "blsfinalverify" ->
      arity 2;
      let ta, tb, op, out =
        match k with
        | "blsg1add" -> (IR.TBlsG1, IR.TBlsG1, IR.BlsG1Add, IR.TBlsG1)
        | "blsg1equal" -> (IR.TBlsG1, IR.TBlsG1, IR.BlsG1Equal, IR.TBool)
        | "blsg2add" -> (IR.TBlsG2, IR.TBlsG2, IR.BlsG2Add, IR.TBlsG2)
        | "blsg2equal" -> (IR.TBlsG2, IR.TBlsG2, IR.BlsG2Equal, IR.TBool)
        | "blsmillerloop" ->
            (IR.TBlsG1, IR.TBlsG2, IR.BlsMillerLoop, IR.TBlsMlResult)
        | "blsmulmlresult" ->
            (IR.TBlsMlResult, IR.TBlsMlResult, IR.BlsMulMlResult, IR.TBlsMlResult)
        | _ -> (IR.TBlsMlResult, IR.TBlsMlResult, IR.BlsFinalVerify, IR.TBool)
      in
      let a = want ctx (at_arg 0) (el 0) ta
      and b = want ctx (at_arg 1) (el 1) tb in
      Ir (binop at op a b, out)
  | "blsg1scalarmul" | "blsg2scalarmul" ->
      arity 2;
      let g, op = if k = "blsg1scalarmul" then (IR.TBlsG1, IR.BlsG1ScalarMul) else (IR.TBlsG2, IR.BlsG2ScalarMul) in
      Ir (binop at op (intv 0) (want ctx (at_arg 1) (el 1) g), g)
  | "blsg1hashtogroup" | "blsg2hashtogroup" ->
      arity 2;
      let g, op = if k = "blsg1hashtogroup" then (IR.TBlsG1, IR.BlsG1HashToGroup) else (IR.TBlsG2, IR.BlsG2HashToGroup) in
      Ir (binop at op (bytes_e 0) (bytes_e 1), g)
  | "blsg1neg" | "blsg2neg" | "blsg1compress" | "blsg2compress" ->
      arity 1;
      let g, op, out =
        match k with
        | "blsg1neg" -> (IR.TBlsG1, IR.BlsG1Neg, IR.TBlsG1)
        | "blsg2neg" -> (IR.TBlsG2, IR.BlsG2Neg, IR.TBlsG2)
        | "blsg1compress" -> (IR.TBlsG1, IR.BlsG1Compress, IR.TBytes)
        | _ -> (IR.TBlsG2, IR.BlsG2Compress, IR.TBytes)
      in
      Ir (IR.EUnop (op, want ctx (at_arg 0) (el 0) g, sp at), out)
  | "blsg1uncompress" -> unop_bytes IR.BlsG1Uncompress ~out:IR.TBlsG1
  | "blsg2uncompress" -> unop_bytes IR.BlsG2Uncompress ~out:IR.TBlsG2
  | "certkindis" | "certcredis" | "voterkindis" | "votercredis"
  | "proposalactionis" | "proposaldepositatleast" ->
      unsupported name.at
        (Printf.sprintf
           "%s is retired: decode the certificate / voter / proposal with a \
            user type ('as T') instead of a fixed policy predicate"
           name.text)
  | _ -> fail_name name.at (Printf.sprintf "unknown function '%s'" name.text)
